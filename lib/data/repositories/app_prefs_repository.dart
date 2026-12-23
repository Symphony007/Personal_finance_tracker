import 'package:koshya/domain/app_prefs.dart';
import 'package:koshya/domain/appearance.dart';

/// Persistence contract for non-financial local preferences (`koshya_prefs.json`).
abstract interface class AppPrefsRepository {
  Future<AppPrefs> load();
  Future<void> saveAppearance(KAppearanceMode mode);
  Future<void> saveProfileName(String name);
  Future<void> markOnboardingCompleted({String? profileName});
}
