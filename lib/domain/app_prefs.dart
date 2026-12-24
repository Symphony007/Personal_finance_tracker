/// User preferences stored locally in `koshya_prefs.json` (zero DB schema change).
class AppPrefs {
  const AppPrefs({
    this.profileName = '',
    this.onboardingCompleted = false,
    this.lastBackupAt,
  });

  final String profileName;
  final bool onboardingCompleted;
  final DateTime? lastBackupAt;

  AppPrefs copyWith({
    String? profileName,
    bool? onboardingCompleted,
    DateTime? Function()? lastBackupAt,
  }) {
    return AppPrefs(
      profileName: profileName ?? this.profileName,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      lastBackupAt: lastBackupAt != null ? lastBackupAt() : this.lastBackupAt,
    );
  }
}
