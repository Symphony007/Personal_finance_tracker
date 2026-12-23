import 'package:koshya/domain/app_prefs.dart';
import 'package:koshya/domain/appearance.dart';

/// Persistence contract for non-financial local preferences (`koshya_prefs.json`).
abstract interface class AppPrefsRepository {
  Future<AppPrefs> load();
  Future<void> saveAppearance(KAppearanceMode mode);
  Future<void> saveProfileName(String name);
  Future<void> markOnboardingCompleted({String? profileName});
  Future<void> saveLastBackupAt(DateTime timestampUtc);
  Future<void> applyRestoredPrefs({
    required KAppearanceMode appearance,
    required String profileName,
    required bool onboardingCompleted,
  });
}

/// Resolves startup preferences so existing installs with transactions skip
/// onboarding permanently without overwriting any saved profile name.
Future<AppPrefs> resolveInitialAppPrefs({
  required AppPrefs loadedPrefs,
  required AppPrefsRepository prefsRepo,
  required Future<bool> Function() hasExistingTransactions,
}) async {
  if (loadedPrefs.onboardingCompleted) return loadedPrefs;
  final hasExisting = await hasExistingTransactions();
  if (!hasExisting) return loadedPrefs;
  await prefsRepo.markOnboardingCompleted();
  return loadedPrefs.copyWith(onboardingCompleted: true);
}
