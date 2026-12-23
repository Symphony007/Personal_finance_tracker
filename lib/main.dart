import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/dev_tools.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/app/theme.dart';
import 'package:koshya/data/drift/database_safety.dart';
import 'package:koshya/data/drift/drift_backup_service.dart';
import 'package:koshya/data/drift/drift_repositories.dart';
import 'package:koshya/data/local/file_app_prefs_repository.dart';
import 'package:koshya/data/platform/file_picker_backup_io.dart';
import 'package:koshya/data/repositories/app_prefs_repository.dart';
import 'package:koshya/data/repositories/appearance_repository.dart';
import 'package:koshya/data/repositories/backup_service.dart';
import 'package:koshya/dev/database_check_screen.dart';
import 'package:koshya/dev/shared/effects_debug_screen.dart';
import 'package:koshya/dev/shared/showpiece_screen.dart';
import 'package:koshya/dev/shared/suggester_playground_screen.dart';
import 'package:koshya/domain/app_prefs.dart';
import 'package:koshya/domain/appearance.dart';
import 'package:koshya/domain/backup/backup.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/design_system_gallery_screen.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefsRepo = FileAppPrefsRepository();
  final loadedPrefs = await prefsRepo.load();
  final appearanceRepo = AppearanceFromAppPrefsRepository(prefsRepo);
  final initialAppearance = loadedPrefs.appearance;
  final isInitialDark =
      initialAppearance == KAppearanceMode.dark ||
      (initialAppearance == KAppearanceMode.system &&
          WidgetsBinding.instance.platformDispatcher.platformBrightness ==
              Brightness.dark);

  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle(
      statusBarColor: KColors.transparent,
      statusBarIconBrightness: isInitialDark
          ? Brightness.light
          : Brightness.dark,
      systemNavigationBarColor: KColors.transparent,
      systemNavigationBarDividerColor: KColors.transparent,
      systemNavigationBarIconBrightness: isInitialDark
          ? Brightness.light
          : Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    ),
  );

  try {
    final openedDb = await openDefaultKoshyaDatabase(
      isReleaseMode: kReleaseMode,
    );
    final effectivePrefs = await resolveInitialAppPrefs(
      loadedPrefs: loadedPrefs,
      prefsRepo: prefsRepo,
      hasExistingTransactions: () async =>
          (await openedDb.repositories.transactions.watchRecent(limit: 1).first)
              .isNotEmpty,
    );
    runApp(
      _KoshyaDbHost(
        initialDb: openedDb,
        prefsRepo: prefsRepo,
        appearanceRepo: appearanceRepo,
        initialPrefs: effectivePrefs,
      ),
    );
  } on DatabaseOpenException catch (error) {
    runApp(DatabaseErrorApp(message: error.message, isDark: isInitialDark));
  } catch (_) {
    runApp(DatabaseErrorApp(isDark: isInitialDark));
  }
}

class _KoshyaDbHost extends StatefulWidget {
  const _KoshyaDbHost({
    required this.initialDb,
    required this.prefsRepo,
    required this.appearanceRepo,
    required this.initialPrefs,
  });

  final OpenedKoshyaDatabase initialDb;
  final AppPrefsRepository prefsRepo;
  final AppearanceRepository appearanceRepo;
  final AppPrefs initialPrefs;

  @override
  State<_KoshyaDbHost> createState() => _KoshyaDbHostState();
}

class _KoshyaDbHostState extends State<_KoshyaDbHost> {
  late OpenedKoshyaDatabase _openedDb = widget.initialDb;
  late AppPrefs _currentPrefs = widget.initialPrefs;
  final DatabaseKeyStore _keyStore = SecureDatabaseKeyStore();
  final BackupFilePicker _backupFilePicker = const NativeBackupFilePicker();
  String? _postRestoreInitialLocation;

  @override
  void dispose() {
    unawaited(_openedDb.repositories.dispose());
    super.dispose();
  }

  Future<BackupOperationResult<void>> _swapDatabase({
    required File stagingFile,
    required BackupPrefs restoredPrefs,
  }) async {
    final swapped = await swapEncryptedDatabaseAtomically(
      currentDb: _openedDb,
      stagingFile: stagingFile,
      keyStore: _keyStore,
      prefsRepo: widget.prefsRepo,
      restoredPrefs: restoredPrefs,
    );
    final refreshedPrefs = await widget.prefsRepo.load();
    if (!mounted) {
      await swapped.opened.repositories.dispose();
      return swapped.result;
    }
    setState(() {
      _openedDb = swapped.opened;
      _currentPrefs = refreshedPrefs;
      if (swapped.result is BackupOperationSuccess<void>) {
        _postRestoreInitialLocation = '/home';
      }
    });
    return swapped.result;
  }

  BackupService _buildBackupService(OpenedKoshyaDatabase db) {
    return DriftBackupService(
      databaseProvider: () => _openedDb.database,
      databasePath: db.databasePath,
      keyStore: _keyStore,
      prefsRepo: widget.prefsRepo,
      clock: const SystemClock(),
      onSwapDatabase: _swapDatabase,
    );
  }

  Future<void> _resetDebugDatabase() async {
    final current = _openedDb;
    final dbFile = File(current.databasePath);
    await current.repositories.dispose();
    await deleteDebugDatabaseFiles(dbFile);
    final reopened = await openDefaultKoshyaDatabase(isReleaseMode: false);
    if (!mounted) {
      await reopened.repositories.dispose();
      return;
    }
    setState(() {
      _openedDb = reopened;
      _postRestoreInitialLocation = null;
    });
  }

  List<KoshyaDevTool> _buildDebugTools(OpenedKoshyaDatabase db) {
    return [
      KoshyaDevTool(
        label: 'Design system gallery',
        routeSegment: 'gallery',
        builder: (_) => const DesignSystemGalleryScreen(),
      ),
      KoshyaDevTool(
        label: 'Suggester playground',
        routeSegment: 'suggester',
        builder: (_) => const SuggesterPlaygroundScreen(),
      ),
      KoshyaDevTool(
        label: 'Effects',
        routeSegment: 'effects',
        builder: (_) => const EffectsDebugScreen(),
      ),
      KoshyaDevTool(
        label: 'Showpiece',
        routeSegment: 'showpiece',
        builder: (_) => const ShowpieceScreen(),
      ),
      KoshyaDevTool(
        label: 'Database check',
        routeSegment: 'db-check',
        builder: (_) => DatabaseCheckScreen(
          database: db.database,
          onResetDebugDatabase: _resetDebugDatabase,
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final db = _openedDb;
    final backupService = _buildBackupService(db);
    final startLocation =
        _postRestoreInitialLocation ??
        (_currentPrefs.onboardingCompleted ? null : '/onboarding');
    return ProviderScope(
      key: ValueKey(db),
      overrides: [
        initialAppearanceProvider.overrideWithValue(_currentPrefs.appearance),
        initialProfileNameProvider.overrideWithValue(_currentPrefs.profileName),
        initialOnboardingCompletedProvider.overrideWithValue(
          _currentPrefs.onboardingCompleted,
        ),
        initialLastBackupAtProvider.overrideWithValue(
          _currentPrefs.lastBackupAt,
        ),
        appPrefsRepositoryProvider.overrideWithValue(widget.prefsRepo),
        appearanceRepositoryProvider.overrideWithValue(widget.appearanceRepo),
        backupServiceProvider.overrideWithValue(backupService),
        backupFilePickerProvider.overrideWithValue(_backupFilePicker),
        accountRepositoryProvider.overrideWithValue(db.repositories.accounts),
        categoryRepositoryProvider.overrideWithValue(
          db.repositories.categories,
        ),
        transactionRepositoryProvider.overrideWithValue(
          db.repositories.transactions,
        ),
        keywordHintRepositoryProvider.overrideWithValue(
          db.repositories.keywordHints,
        ),
        databaseStatusProvider.overrideWithValue(
          DatabaseStatusInfo(
            openElapsedMs: db.openElapsedMs,
            activeCipher: db.activeCipher,
            databasePath: db.databasePath,
          ),
        ),
      ],
      child: KoshyaApp(
        devTools: kDebugMode ? _buildDebugTools(db) : const [],
        initialLocation: startLocation,
      ),
    );
  }
}

/// Plain full-screen error state shown when the encrypted database cannot be
/// unlocked. Contains no destructive reset or wipe button.
class DatabaseErrorApp extends StatelessWidget {
  const DatabaseErrorApp({
    super.key,
    this.message = 'Cannot open your data',
    this.isDark = true,
  });

  final String message;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final p = isDark ? KColors.dark : KColors.light;
    return MaterialApp(
      title: 'Koshya',
      debugShowCheckedModeBanner: false,
      theme: KoshyaTheme.light,
      darkTheme: KoshyaTheme.dark,
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      home: Scaffold(
        backgroundColor: p.canvas,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(KSpace.xl),
              child: KCard(
                child: KEmptyState(
                  icon: const KIcon('lock', size: KSpace.xxl),
                  title: message,
                  message:
                      'Your encryption key is missing or could not be read from '
                      'Android Keystore. Your existing database file was left '
                      'untouched. Restore from your encrypted backup file if '
                      'app data was cleared.',
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
