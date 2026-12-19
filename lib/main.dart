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
import 'package:koshya/data/drift/drift_repositories.dart';
import 'package:koshya/data/local/file_appearance_repository.dart';
import 'package:koshya/data/repositories/appearance_repository.dart';
import 'package:koshya/dev/database_check_screen.dart';
import 'package:koshya/dev/shared/effects_debug_screen.dart';
import 'package:koshya/dev/shared/showpiece_screen.dart';
import 'package:koshya/dev/shared/suggester_playground_screen.dart';
import 'package:koshya/domain/appearance.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/design_system_gallery_screen.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LucideIcons.forceCompileTimeTreeShaking();
  final appearanceRepo = FileAppearanceRepository();
  final initialAppearance = await appearanceRepo.load();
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
    runApp(
      _KoshyaDbHost(
        initialDb: openedDb,
        appearanceRepo: appearanceRepo,
        initialAppearance: initialAppearance,
      ),
    );
  } on DatabaseOpenException catch (error) {
    runApp(
      DatabaseErrorApp(message: error.message, isDark: isInitialDark),
    );
  } catch (_) {
    runApp(DatabaseErrorApp(isDark: isInitialDark));
  }
}

class _KoshyaDbHost extends StatefulWidget {
  const _KoshyaDbHost({
    required this.initialDb,
    required this.appearanceRepo,
    required this.initialAppearance,
  });

  final OpenedKoshyaDatabase initialDb;
  final AppearanceRepository appearanceRepo;
  final KAppearanceMode initialAppearance;

  @override
  State<_KoshyaDbHost> createState() => _KoshyaDbHostState();
}

class _KoshyaDbHostState extends State<_KoshyaDbHost> {
  late OpenedKoshyaDatabase _openedDb = widget.initialDb;

  @override
  void dispose() {
    unawaited(_openedDb.repositories.dispose());
    super.dispose();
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
    return ProviderScope(
      key: ValueKey(db),
      overrides: [
        initialAppearanceProvider.overrideWithValue(widget.initialAppearance),
        appearanceRepositoryProvider.overrideWithValue(widget.appearanceRepo),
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
      child: KoshyaApp(devTools: kDebugMode ? _buildDebugTools(db) : const []),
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
                  icon: const Icon(LucideIcons300.lock),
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
