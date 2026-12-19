/// Corner radius and stroke width tokens for Koshya (ported from `src/index.css` & `ui.tsx`).
abstract final class KRadius {
  /// `TxRow` category tile (`rounded-[14px]`, literal from `src/ui.tsx` line 386).
  static const tile = 14.0;
  static const input = 16.0;

  /// `Card` radius (`22` from `figma_design_system.md` line 31).
  static const card = 22.0;
  static const sheet = 32.0;
  static const pill = 999.0;
}

/// Stroke width tokens for hairlines and focus outlines.
abstract final class KStroke {
  static const thin = 0.5;
  static const hairline = 1.0;
  static const focus = 2.0;
}
