/// User preferences stored locally in `koshya_prefs.json` (zero DB schema change).
class AppPrefs {
  const AppPrefs({
    this.profileName = '',
    this.onboardingCompleted = false,
    this.lastBackupAt,
    this.hideInRecents = false,
  });

  final String profileName;
  final bool onboardingCompleted;
  final DateTime? lastBackupAt;

  /// Device-local privacy setting (`FLAG_SECURE`): hides preview in recent apps
  /// and blocks screenshots. Intentionally excluded from `.koshya` backups.
  final bool hideInRecents;

  AppPrefs copyWith({
    String? profileName,
    bool? onboardingCompleted,
    DateTime? Function()? lastBackupAt,
    bool? hideInRecents,
  }) {
    return AppPrefs(
      profileName: profileName ?? this.profileName,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      lastBackupAt: lastBackupAt != null ? lastBackupAt() : this.lastBackupAt,
      hideInRecents: hideInRecents ?? this.hideInRecents,
    );
  }
}
