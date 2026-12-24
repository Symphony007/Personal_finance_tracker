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
import 'package:koshya/features/about/app_info_client.dart';
import 'package:koshya/features/app_lock/android_screen_privacy_client.dart';
import 'package:koshya/data/platform/file_picker_backup_io.dart';
import 'package:koshya/data/platform/local_auth_biometric_client.dart';
import 'package:koshya/data/platform/secure_app_lock_store.dart';
import 'package:koshya/data/repositories/app_lock_repository.dart';
import 'package:koshya/data/repositories/app_prefs_repository.dart';
import 'package:koshya/data/repositories/backup_service.dart';
import 'package:koshya/dev/database_check_screen.dart';
import 'package:koshya/dev/shared/effects_debug_screen.dart';
import 'package:koshya/dev/shared/showpiece_screen.dart';
import 'package:koshya/domain/app_lock/app_lock.dart';
import 'package:koshya/domain/app_prefs.dart';
import 'package:koshya/domain/backup/backup.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/features/app_lock/app_lock_controller.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/design_system_gallery_screen.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefsRepo = FileAppPrefsRepository();
  final appLockStore = SecureAppLockStore();
  final biometricClient = LocalAuthBiometricClient();
  const screenPrivacyClient = AndroidScreenPrivacyClient();

  final loadedPrefs = await prefsRepo.load();
  await screenPrivacyClient.setHideInRecents(loadedPrefs.hideInRecents);

  // Load app lock config + persistent wrong-PIN cooldown BEFORE runApp() so
  // locked cold starts never flash financial data.
  final lockConfig = await appLockStore.loadConfig();
  final lockAttempts = await appLockStore.loadAttempts();
  final bioAvailable = await biometricClient.canUseBiometrics();
  final initialAppLock = AppLockStartupSnapshot(
    config: lockConfig,
    attempts: lockAttempts,
    biometricAvailable: bioAvailable,
  );

  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: KColors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: KColors.transparent,
      systemNavigationBarDividerColor: KColors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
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
        initialPrefs: effectivePrefs,
        appLockStore: appLockStore,
        biometricClient: biometricClient,
        screenPrivacyClient: screenPrivacyClient,
        initialAppLock: initialAppLock,
      ),
    );
  } on DatabaseOpenException catch (error) {
    runApp(DatabaseErrorApp(message: error.message));
  } catch (_) {
    runApp(const DatabaseErrorApp());
  }
}

class _KoshyaDbHost extends StatefulWidget {
  const _KoshyaDbHost({
    required this.initialDb,
    required this.prefsRepo,
    required this.initialPrefs,
    required this.appLockStore,
    required this.biometricClient,
    required this.screenPrivacyClient,
    required this.initialAppLock,
  });

  final OpenedKoshyaDatabase initialDb;
  final AppPrefsRepository prefsRepo;
  final AppPrefs initialPrefs;
  final AppLockStore appLockStore;
  final BiometricAuthClient biometricClient;
  final ScreenPrivacyClient screenPrivacyClient;
  final AppLockStartupSnapshot initialAppLock;

  @override
  State<_KoshyaDbHost> createState() => _KoshyaDbHostState();
}

class _KoshyaDbHostState extends State<_KoshyaDbHost> {
  late OpenedKoshyaDatabase _openedDb = widget.initialDb;
  late AppPrefs _currentPrefs = widget.initialPrefs;
  late AppLockStartupSnapshot _appLockSnapshot = widget.initialAppLock;
  bool _unlockedAfterSwap = false;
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
    // Preserve the device-local app lock exactly as set on this phone.
    final lockConfig = await widget.appLockStore.loadConfig();
    final lockAttempts = await widget.appLockStore.loadAttempts();
    final bioAvailable = await widget.biometricClient.canUseBiometrics();
    if (!mounted) {
      await swapped.opened.repositories.dispose();
      return swapped.result;
    }
    setState(() {
      _openedDb = swapped.opened;
      _currentPrefs = refreshedPrefs;
      _appLockSnapshot = AppLockStartupSnapshot(
        config: lockConfig,
        attempts: lockAttempts,
        biometricAvailable: bioAvailable,
      );
      _unlockedAfterSwap = true;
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
      _unlockedAfterSwap = true;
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
        initialProfileNameProvider.overrideWithValue(_currentPrefs.profileName),
        initialOnboardingCompletedProvider.overrideWithValue(
          _currentPrefs.onboardingCompleted,
        ),
        initialLastBackupAtProvider.overrideWithValue(
          _currentPrefs.lastBackupAt,
        ),
        initialHideInRecentsProvider.overrideWithValue(
          _currentPrefs.hideInRecents,
        ),
        appLockStoreProvider.overrideWithValue(widget.appLockStore),
        biometricAuthClientProvider.overrideWithValue(widget.biometricClient),
        screenPrivacyClientProvider.overrideWithValue(
          widget.screenPrivacyClient,
        ),
        appInfoClientProvider.overrideWithValue(const AndroidAppInfoClient()),
        initialAppLockSnapshotProvider.overrideWithValue(_appLockSnapshot),
        initialAppLockUnlockedAfterSwapProvider.overrideWithValue(
          _unlockedAfterSwap,
        ),
        appPrefsRepositoryProvider.overrideWithValue(widget.prefsRepo),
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
  const DatabaseErrorApp({super.key, this.message = 'Cannot open your data'});

  final String message;

  @override
  Widget build(BuildContext context) {
    const p = KColors.dark;
    return MaterialApp(
      title: 'Koshya',
      debugShowCheckedModeBanner: false,
      theme: KoshyaTheme.dark,
      darkTheme: KoshyaTheme.dark,
      themeMode: ThemeMode.dark,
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
