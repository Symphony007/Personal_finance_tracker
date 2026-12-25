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
import 'package:koshya/data/drift/drift_health_checker.dart';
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
import 'package:koshya/features/backup/backup_sheets.dart';
import 'package:koshya/features/integrity/database_health_screen.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/design_system_gallery_screen.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _bootstrap();
}

Future<void> _bootstrap() async {
  final prefsRepo = FileAppPrefsRepository();
  final appLockStore = SecureAppLockStore();
  final biometricClient = LocalAuthBiometricClient();
  const screenPrivacyClient = AndroidScreenPrivacyClient();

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

  // Load app lock config + persistent wrong-PIN cooldown BEFORE opening the DB
  // or calling runApp() so read/parse errors fail closed without exposing
  // financial data or deleting/overwriting keys.
  final AppLockConfig lockConfig;
  final AppLockAttemptState lockAttempts;
  try {
    lockConfig = await appLockStore.loadConfig();
    lockAttempts = await appLockStore.loadAttempts();
  } catch (error) {
    final msg = error is AppLockStorageException
        ? error.message
        : 'Could not read app lock settings safely.';
    runApp(AppLockErrorApp(message: msg, onRetry: _bootstrap));
    return;
  }

  final loadedPrefs = await prefsRepo.load();
  await screenPrivacyClient.setHideInRecents(loadedPrefs.hideInRecents);

  final bioAvailable = await biometricClient.canUseBiometrics();
  final initialAppLock = AppLockStartupSnapshot(
    config: lockConfig,
    attempts: lockAttempts,
    biometricAvailable: bioAvailable,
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
    final dir = await getApplicationDocumentsDirectory();
    final dbPath = p.join(
      dir.path,
      databaseFileNameForBuild(isReleaseMode: kReleaseMode),
    );
    runApp(
      DatabaseErrorApp(
        message: error.message,
        databasePath: dbPath,
        prefsRepo: prefsRepo,
        appLockStore: appLockStore,
        biometricClient: biometricClient,
        screenPrivacyClient: screenPrivacyClient,
        initialAppLock: initialAppLock,
      ),
    );
  } catch (_) {
    final dir = await getApplicationDocumentsDirectory();
    final dbPath = p.join(
      dir.path,
      databaseFileNameForBuild(isReleaseMode: kReleaseMode),
    );
    runApp(
      DatabaseErrorApp(
        databasePath: dbPath,
        prefsRepo: prefsRepo,
        appLockStore: appLockStore,
        biometricClient: biometricClient,
        screenPrivacyClient: screenPrivacyClient,
        initialAppLock: initialAppLock,
      ),
    );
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
  bool _swapReopenFailed = false;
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
    final nextOpened = swapped.opened;
    if (nextOpened == null) {
      if (mounted) {
        setState(() {
          _swapReopenFailed = true;
        });
      }
      return swapped.result;
    }
    final refreshedPrefs = await widget.prefsRepo.load();
    // Preserve the device-local app lock exactly as set on this phone.
    AppLockStartupSnapshot nextLockSnapshot = _appLockSnapshot;
    var keepUnlocked = true;
    try {
      final lockConfig = await widget.appLockStore.loadConfig();
      final lockAttempts = await widget.appLockStore.loadAttempts();
      final bioAvailable = await widget.biometricClient.canUseBiometrics();
      nextLockSnapshot = AppLockStartupSnapshot(
        config: lockConfig,
        attempts: lockAttempts,
        biometricAvailable: bioAvailable,
      );
    } catch (_) {
      // Fail closed on lock-storage read error: preserve prior snapshot and
      // re-engage the lock gate if app lock was previously enabled.
      keepUnlocked = !_appLockSnapshot.config.enabled;
    }
    if (!mounted) {
      await nextOpened.repositories.dispose();
      return swapped.result;
    }
    setState(() {
      _openedDb = nextOpened;
      _currentPrefs = refreshedPrefs;
      _appLockSnapshot = nextLockSnapshot;
      _unlockedAfterSwap = keepUnlocked;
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
    if (_swapReopenFailed) {
      return DatabaseErrorApp(
        databasePath: db.databasePath,
        prefsRepo: widget.prefsRepo,
        appLockStore: widget.appLockStore,
        biometricClient: widget.biometricClient,
        screenPrivacyClient: widget.screenPrivacyClient,
        initialAppLock: _appLockSnapshot,
      );
    }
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
        databaseHealthCheckerProvider.overrideWithValue(
          DriftDatabaseHealthChecker(db.database),
        ),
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

/// Fail-closed screen shown when stored app lock settings or cooldown state
/// cannot be read safely on startup. Displays no financial data and never
/// deletes, resets, or overwrites any key or config automatically.
class AppLockErrorApp extends StatelessWidget {
  const AppLockErrorApp({
    super.key,
    required this.onRetry,
    this.message = 'Could not read app lock settings safely.',
  });

  final Future<void> Function() onRetry;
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
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(KSpace.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  KEmptyState(
                    icon: const KIcon('lock', size: KSpace.xxl),
                    title: 'App lock unavailable',
                    message:
                        '$message Your keys and data were left untouched. '
                        'Please try again.',
                  ),
                  const SizedBox(height: KSpace.xl),
                  KButton(
                    label: 'Retry',
                    fullWidth: true,
                    onPressed: () => unawaited(onRetry()),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Plain full-screen recovery state shown when the encrypted database cannot be
/// unlocked (missing/wrong key or damaged file). Contains no wipe/reset button
/// and never creates an empty database; offers **Restore backup** preserving
/// the unreadable file as `.unreadable.bak.<timestamp>`.
class DatabaseErrorApp extends StatefulWidget {
  const DatabaseErrorApp({
    super.key,
    this.message = 'Cannot open your data',
    this.databasePath,
    this.prefsRepo,
    this.appLockStore,
    this.biometricClient,
    this.screenPrivacyClient,
    this.initialAppLock,
    this.backupFilePicker,
  });

  final String message;
  final String? databasePath;
  final AppPrefsRepository? prefsRepo;
  final AppLockStore? appLockStore;
  final BiometricAuthClient? biometricClient;
  final ScreenPrivacyClient? screenPrivacyClient;
  final AppLockStartupSnapshot? initialAppLock;
  final BackupFilePicker? backupFilePicker;

  @override
  State<DatabaseErrorApp> createState() => _DatabaseErrorAppState();
}

class _DatabaseErrorAppState extends State<DatabaseErrorApp> {
  OpenedKoshyaDatabase? _recoveredDb;
  AppPrefs? _recoveredPrefs;

  @override
  Widget build(BuildContext context) {
    final recoveredDb = _recoveredDb;
    final recoveredPrefs = _recoveredPrefs;
    if (recoveredDb != null &&
        recoveredPrefs != null &&
        widget.prefsRepo != null &&
        widget.appLockStore != null &&
        widget.biometricClient != null &&
        widget.screenPrivacyClient != null &&
        widget.initialAppLock != null) {
      return _KoshyaDbHost(
        initialDb: recoveredDb,
        prefsRepo: widget.prefsRepo!,
        initialPrefs: recoveredPrefs,
        appLockStore: widget.appLockStore!,
        biometricClient: widget.biometricClient!,
        screenPrivacyClient: widget.screenPrivacyClient!,
        initialAppLock: widget.initialAppLock!,
      );
    }

    final dbPath = widget.databasePath;
    final prefsRepo = widget.prefsRepo;
    final canRestore = dbPath != null && prefsRepo != null;
    final recoveryService = canRestore
        ? _RecoveryBackupService(
            dbFile: File(dbPath),
            keyStore: SecureDatabaseKeyStore(),
            prefsRepo: prefsRepo,
            clock: const SystemClock(),
            onRecovered: (opened) async {
              final refreshed = await prefsRepo.load();
              if (!mounted) {
                await opened.repositories.dispose();
                return;
              }
              setState(() {
                _recoveredDb = opened;
                _recoveredPrefs = refreshed;
              });
            },
          )
        : null;

    const p = KColors.dark;
    return ProviderScope(
      overrides: [
        if (recoveryService != null)
          backupServiceProvider.overrideWithValue(recoveryService),
        backupFilePickerProvider.overrideWithValue(
          widget.backupFilePicker ?? const NativeBackupFilePicker(),
        ),
      ],
      child: MaterialApp(
        title: 'Koshya',
        debugShowCheckedModeBanner: false,
        theme: KoshyaTheme.dark,
        darkTheme: KoshyaTheme.dark,
        themeMode: ThemeMode.dark,
        home: _DatabaseErrorScaffold(
          message: widget.message,
          canRestore: canRestore,
          palette: p,
        ),
      ),
    );
  }
}

class _DatabaseErrorScaffold extends ConsumerWidget {
  const _DatabaseErrorScaffold({
    required this.message,
    required this.canRestore,
    required this.palette,
  });

  final String message;
  final bool canRestore;
  final KPalette palette;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: palette.canvas,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(KSpace.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KEmptyState(
                  icon: const KIcon('lock', size: KSpace.xxl),
                  title: message,
                  message:
                      'Your existing database file could not be opened safely '
                      'and was left untouched. Koshya did not create a new '
                      'empty file. If you have an encrypted .koshya backup, '
                      'you can restore it below (the unreadable file will be '
                      'kept aside as a backup copy).',
                ),
                if (canRestore) ...[
                  const SizedBox(height: KSpace.xl),
                  KButton(
                    label: 'Restore backup',
                    fullWidth: true,
                    leadingIcon: const KIcon('shield', size: KSpace.lg),
                    onPressed: () => unawaited(
                      showRestoreBackupFlow(context, ref, fromOnboarding: true),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RecoveryBackupService implements BackupService {
  const _RecoveryBackupService({
    required this.dbFile,
    required this.keyStore,
    required this.prefsRepo,
    required this.clock,
    required this.onRecovered,
  });

  final File dbFile;
  final DatabaseKeyStore keyStore;
  final AppPrefsRepository prefsRepo;
  final Clock clock;
  final Future<void> Function(OpenedKoshyaDatabase opened) onRecovered;

  @override
  Future<BackupOperationResult<ExportBackupArtifact>> createEncryptedBackup({
    required String passphrase,
  }) async {
    return const BackupOperationFailure(
      BackupErrorKind.ioFailed,
      'Cannot export while the database cannot be opened.',
    );
  }

  @override
  Future<BackupOperationResult<PreparedRestore>> prepareRestore({
    required Uint8List fileBytes,
    required String passphrase,
  }) async {
    final decrypted = await decryptBackupBytes(
      fileBytes: fileBytes,
      passphrase: passphrase,
    );
    if (decrypted is BackupOperationFailure<Uint8List>) {
      return BackupOperationFailure(decrypted.kind, decrypted.message);
    }
    final okBytes = decrypted as BackupOperationSuccess<Uint8List>;
    final validated = parseAndValidateBackupPayload(okBytes.value);
    if (validated
        is BackupOperationFailure<
          ({BackupPayload payload, BackupSummary summary})
        >) {
      return BackupOperationFailure(validated.kind, validated.message);
    }
    final okPayload =
        validated
            as BackupOperationSuccess<
              ({BackupPayload payload, BackupSummary summary})
            >;
    return BackupOperationSuccess(
      PreparedRestore(
        payload: okPayload.value.payload,
        summary: okPayload.value.summary,
        elapsedMs: okBytes.elapsedMs,
      ),
      elapsedMs: okBytes.elapsedMs,
    );
  }

  @override
  Future<BackupOperationResult<void>> applyRestore(
    PreparedRestore prepared,
  ) async {
    final recovered = await recoverFromUnreadableDatabase(
      dbFile: dbFile,
      prepared: prepared,
      keyStore: keyStore,
      prefsRepo: prefsRepo,
      clock: clock,
    );
    if (recovered.opened != null &&
        recovered.result is BackupOperationSuccess<void>) {
      await onRecovered(recovered.opened!);
    }
    return recovered.result;
  }
}
