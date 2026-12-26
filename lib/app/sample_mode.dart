import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/memory/in_memory_app_prefs_repository.dart';
import 'package:koshya/data/memory/in_memory_health_checker.dart';
import 'package:koshya/data/repositories/app_lock_repository.dart';
import 'package:koshya/data/repositories/backup_service.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/app_lock/app_lock.dart';
import 'package:koshya/domain/backup/backup.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/features/app_lock/app_lock_controller.dart';
import 'package:koshya/features/integrity/database_health_screen.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Shared plain-language explanation shown when backup, restore, or changing
/// app lock settings is disabled during sample-data exploration.
const String kSampleModeDisabledMessage =
    'Backup, restore and changing app lock settings are disabled in sample mode. Your app lock stays active, and your own data stays untouched.';

/// Whether the active app subtree is running inside isolated in-memory sample
/// data mode. Always `false` for the real app.
final isSampleModeProvider = Provider<bool>((ref) => false);

/// Entry/exit callbacks provided by `KoshyaApp` so screens stay decoupled from
/// host state.
class SampleModeActions {
  const SampleModeActions({required this.enter, required this.exit});

  final Future<void> Function() enter;
  final VoidCallback exit;
}

final sampleModeActionsProvider = Provider<SampleModeActions?>((ref) => null);

/// Builds the complete `ProviderContainer` override list for isolated sample
/// mode. Used with a standalone root `ProviderContainer` (no parent container)
/// so no derived stream, controller, or screen can ever read or write real
/// storage, preferences, keys, or app lock state.
List<dynamic> buildSampleModeOverrides({
  required KoshyaRepositories sampleRepos,
  required Clock clock,
  required VoidCallback onExit,
  KEffectsConfig effectsConfig = const KEffectsConfig(),
}) {
  final samplePrefs = InMemoryAppPrefsRepository();
  return [
    isSampleModeProvider.overrideWithValue(true),
    kEffectsProvider.overrideWith(
      () => _SampleEffectsController(effectsConfig),
    ),
    sampleModeActionsProvider.overrideWithValue(
      SampleModeActions(enter: () async {}, exit: onExit),
    ),
    clockProvider.overrideWithValue(clock),
    initialOnboardingCompletedProvider.overrideWithValue(true),
    initialProfileNameProvider.overrideWithValue('Aarav'),
    initialLastBackupAtProvider.overrideWithValue(null),
    initialHideInRecentsProvider.overrideWithValue(false),
    initialAppLockSnapshotProvider.overrideWithValue(
      const AppLockStartupSnapshot(),
    ),
    initialAppLockUnlockedAfterSwapProvider.overrideWithValue(false),
    appPrefsRepositoryProvider.overrideWithValue(samplePrefs),
    appLockStoreProvider.overrideWithValue(const _SampleAppLockStore()),
    biometricAuthClientProvider.overrideWithValue(
      const _SampleBiometricAuthClient(),
    ),
    screenPrivacyClientProvider.overrideWithValue(
      const _SampleScreenPrivacyClient(),
    ),
    backupServiceProvider.overrideWithValue(const _SampleBackupService()),
    backupFilePickerProvider.overrideWithValue(const _SampleBackupFilePicker()),
    accountRepositoryProvider.overrideWithValue(sampleRepos.accounts),
    categoryRepositoryProvider.overrideWithValue(sampleRepos.categories),
    transactionRepositoryProvider.overrideWithValue(sampleRepos.transactions),
    keywordHintRepositoryProvider.overrideWithValue(sampleRepos.keywordHints),
    initialPendingReviewItemsProvider.overrideWithValue(const []),
    databaseHealthCheckerProvider.overrideWithValue(
      InMemoryDatabaseHealthChecker(
        accounts: sampleRepos.accounts,
        categories: sampleRepos.categories,
        transactions: sampleRepos.transactions,
        clock: clock,
      ),
    ),
  ];
}

class _SampleEffectsController extends KEffectsController {
  _SampleEffectsController(this._initial);

  final KEffectsConfig _initial;

  @override
  KEffectsConfig build() => _initial;
}

class _SampleAppLockStore implements AppLockStore {
  const _SampleAppLockStore();

  @override
  Future<AppLockConfig> loadConfig() async => AppLockConfig.disabled;

  @override
  Future<void> saveConfig(AppLockConfig config) async {
    throw UnsupportedError(kSampleModeDisabledMessage);
  }

  @override
  Future<void> clearConfig() async {
    throw UnsupportedError(kSampleModeDisabledMessage);
  }

  @override
  Future<AppLockAttemptState> loadAttempts() async => AppLockAttemptState.clean;

  @override
  Future<void> saveAttempts(AppLockAttemptState attempts) async {
    throw UnsupportedError(kSampleModeDisabledMessage);
  }
}

class _SampleBiometricAuthClient implements BiometricAuthClient {
  const _SampleBiometricAuthClient();

  @override
  Future<bool> canUseBiometrics() async => false;

  @override
  Future<BiometricAuthOutcome> authenticate({required String reason}) async =>
      BiometricAuthOutcome.unavailable;
}

class _SampleScreenPrivacyClient implements ScreenPrivacyClient {
  const _SampleScreenPrivacyClient();

  @override
  Future<void> setHideInRecents(bool enabled) async {}
}

class _SampleBackupService implements BackupService {
  const _SampleBackupService();

  @override
  Future<BackupOperationResult<ExportBackupArtifact>> createEncryptedBackup({
    required String passphrase,
  }) async => const BackupOperationFailure(
    BackupErrorKind.ioFailed,
    kSampleModeDisabledMessage,
  );

  @override
  Future<BackupOperationResult<PreparedRestore>> prepareRestore({
    required Uint8List fileBytes,
    required String passphrase,
  }) async => const BackupOperationFailure(
    BackupErrorKind.ioFailed,
    kSampleModeDisabledMessage,
  );

  @override
  Future<BackupOperationResult<void>> applyRestore(
    PreparedRestore prepared,
  ) async => const BackupOperationFailure(
    BackupErrorKind.ioFailed,
    kSampleModeDisabledMessage,
  );
}

class _SampleBackupFilePicker implements BackupFilePicker {
  const _SampleBackupFilePicker();

  @override
  Future<Uint8List?> pickEncryptedFile() async => null;

  @override
  Future<bool> saveEncryptedFile({
    required String fileName,
    required Uint8List bytes,
  }) async => false;
}

/// Compact persistent indicator shown across all screens in sample mode, with
/// an accessible **Exit** button returning to the user's original app.
class KSampleDataBanner extends StatelessWidget {
  const KSampleDataBanner({super.key, required this.onExit});

  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    return Material(
      color: p.surfaceMuted,
      child: Container(
        constraints: const BoxConstraints(minHeight: KSize.touchMin),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: p.hairline, width: KStroke.thin),
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: KSpace.lg),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: KSpace.sm,
                    height: KSpace.sm,
                    decoration: BoxDecoration(
                      color: p.ink,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: KSpace.sm),
                Expanded(
                  child: Text(
                    'Sample data',
                    style: KText.dateHeader.copyWith(color: p.ink),
                  ),
                ),
                const SizedBox(width: KSpace.sm),
                Semantics(
                  button: true,
                  label: 'Exit sample data',
                  excludeSemantics: true,
                  child: KInteractiveSurface(
                    onTap: onExit,
                    minWidth: KSize.touchMin,
                    minHeight: KSize.touchMin,
                    borderRadius: BorderRadius.circular(KRadius.pill),
                    builder: (context, state) => Center(
                      widthFactor: 1.0,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: KSpace.md,
                        ),
                        child: Text(
                          'Exit',
                          maxLines: 1,
                          softWrap: false,
                          style: KText.dateHeader.copyWith(
                            color: state.pressed ? p.textSecondary : p.ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
