/// User-selectable app appearance preference (default: [dark]).
enum KAppearanceMode {
  dark('dark', 'Dark'),
  light('light', 'Light'),
  system('system', 'System');

  const KAppearanceMode(this.storageKey, this.label);

  final String storageKey;
  final String label;

  /// Parses a stored preference string, defaulting to [dark] when absent or
  /// unrecognised.
  static KAppearanceMode fromStorageKey(String? raw) {
    return switch (raw) {
      'light' => KAppearanceMode.light,
      'system' => KAppearanceMode.system,
      _ => KAppearanceMode.dark,
    };
  }
}
