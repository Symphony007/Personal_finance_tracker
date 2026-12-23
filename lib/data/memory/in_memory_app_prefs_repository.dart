import 'package:koshya/data/repositories/app_prefs_repository.dart';
import 'package:koshya/domain/app_prefs.dart';
import 'package:koshya/domain/appearance.dart';

/// In-memory [AppPrefsRepository] used by `main_preview.dart` and tests.
class InMemoryAppPrefsRepository implements AppPrefsRepository {
  InMemoryAppPrefsRepository({
    AppPrefs initial = const AppPrefs(onboardingCompleted: true),
  }) : _prefs = initial;

  AppPrefs _prefs;

  @override
  Future<AppPrefs> load() async => _prefs;

  @override
  Future<void> saveAppearance(KAppearanceMode mode) async {
    _prefs = _prefs.copyWith(appearance: mode);
  }

  @override
  Future<void> saveProfileName(String name) async {
    _prefs = _prefs.copyWith(profileName: name.trim());
  }

  @override
  Future<void> markOnboardingCompleted({String? profileName}) async {
    _prefs = _prefs.copyWith(
      profileName: profileName?.trim() ?? _prefs.profileName,
      onboardingCompleted: true,
    );
  }

  @override
  Future<void> saveLastBackupAt(DateTime timestampUtc) async {
    _prefs = _prefs.copyWith(lastBackupAt: () => timestampUtc.toUtc());
  }

  @override
  Future<void> applyRestoredPrefs({
    required KAppearanceMode appearance,
    required String profileName,
    required bool onboardingCompleted,
  }) async {
    _prefs = _prefs.copyWith(
      appearance: appearance,
      profileName: profileName.trim(),
      onboardingCompleted: onboardingCompleted,
    );
  }
}
