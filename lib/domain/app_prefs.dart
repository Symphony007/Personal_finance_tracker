import 'package:koshya/domain/appearance.dart';

/// User preferences stored locally in `koshya_prefs.json` (zero DB schema change).
class AppPrefs {
  const AppPrefs({
    this.appearance = KAppearanceMode.dark,
    this.profileName = '',
    this.onboardingCompleted = false,
    this.lastBackupAt,
  });

  final KAppearanceMode appearance;
  final String profileName;
  final bool onboardingCompleted;
  final DateTime? lastBackupAt;

  AppPrefs copyWith({
    KAppearanceMode? appearance,
    String? profileName,
    bool? onboardingCompleted,
    DateTime? Function()? lastBackupAt,
  }) {
    return AppPrefs(
      appearance: appearance ?? this.appearance,
      profileName: profileName ?? this.profileName,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      lastBackupAt: lastBackupAt != null ? lastBackupAt() : this.lastBackupAt,
    );
  }
}
