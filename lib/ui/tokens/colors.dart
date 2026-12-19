import 'package:flutter/widgets.dart';

/// Colour tokens for Koshya (Design refresh v2, light theme).
///
/// Only `lib/ui/tokens/` may hold raw `Color(...)` values. All names are
/// role-based so a dark palette can be swapped in later without screen edits.
abstract final class KColors {
  static const canvas = Color(0xFFF5F5F7);

  /// Sticky date-header fill on Activity (~92% `canvas`, no blur).
  static const canvasSticky = Color(0xEBF5F5F7);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceFloating = Color(0xEBFFFFFF); // solid fallback at 92%
  static const surfaceMuted = Color(0xFFE8E8ED);
  static const silver = Color(0xFFD2D2D7);
  static const borderStrong = Color(0xFF888C93);
  static const hairline = Color(0x141D1D1F); // 8% ink
  static const ink = Color(0xFF1D1D1F);
  static const onInk = Color(0xFFFFFFFF);

  /// Kept over reference `#6E6E73` to pass WCAG AA on `surfaceMuted`.
  static const textSecondary = Color(0xFF62666D);

  /// Kept over reference `#1D8348` to pass WCAG AA on `canvas`.
  static const received = Color(0xFF14724A);
  static const destructive = Color(0xFFD70015);
  static const scrim = Color(0x661D1D1F); // 40% ink
  static const shadow = Color(0x1A1D1D1F); // 10% ink (floating overlays)
  static const navBead = Color(0x29787880); // 16% slate (active tab pill)

  /// Frosted-glass fill for floating chrome (tab bar, Add button).
  /// Tuned from reference `78% -> 50%` to `78% -> 60%` white so `ink` passes
  /// `>= 4.5:1` over realistic light-theme backdrops (`#808080`, `#FFFFFF`, `canvas`).
  static const glassFillTop = Color(0xC7FFFFFF); // 78% white
  static const glassFillBottom = Color(0x99FFFFFF); // 60% white

  /// More opaque frosted-glass fill for modal sheets (`>= 88%`), because
  /// sheets contain `textSecondary` labels and form fields.
  static const glassSheetFillTop = Color(0xE6FFFFFF); // 90.2% white
  static const glassSheetFillBottom = Color(0xE1FFFFFF); // 88.2% white

  static const glassBorder = Color(0xB3FFFFFF); // 70% white
  static const glassShadow = Color(0x24000000); // 14% black
  static const transparent = Color(0x00000000);

  /// Pre-rendered ambient radial glow blobs (reference `--amb1..3`).
  static const ambient1 = Color(0x8096AAD2); // rgba(150, 170, 210, 0.50)
  static const ambient2 = Color(0x73E1CDB4); // rgba(225, 205, 180, 0.45)
  static const ambient3 = Color(0x66AAB9D7); // rgba(170, 185, 215, 0.40)

  /// Fill opacity for rounded-square category icon tiles.
  static const double categoryTileFillAlpha = 0.15;

  /// 12-hue category palette (no pure green or red; those mean received /
  /// destructive). Every hue passes `>= 3.0:1` over its 15% tint on `surface`
  /// and `canvas`. Phase 4 category management will let users pick a hue.
  static const List<Color> categoryHues = <Color>[
    Color(0xFFC84E1D), // terracotta
    Color(0xFF9B6F00), // ochre
    Color(0xFF8A6238), // bronze
    Color(0xFF6D7A1F), // olive
    Color(0xFF0B7B7E), // teal
    Color(0xFF0A7898), // cyan
    Color(0xFF2563C9), // blue
    Color(0xFF4F46C5), // indigo
    Color(0xFF7340D6), // violet
    Color(0xFF9A3586), // plum
    Color(0xFFB83276), // rose
    Color(0xFF5A6270), // slate
  ];
}
