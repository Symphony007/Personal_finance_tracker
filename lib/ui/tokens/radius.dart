/// Corner radius and stroke width tokens for Koshya.
abstract final class KRadius {
  /// Concentric with `KRadius.card` (24) minus `KSpace.md` (12) row padding (S8).
  static const tile = 12.0;
  static const input = 16.0;
  static const card = 24.0;
  static const sheet = 32.0;
  static const pill = 999.0;
}

/// Stroke width tokens for hairlines and focus outlines.
abstract final class KStroke {
  static const hairline = 1.0;
  static const focus = 2.0;
}
