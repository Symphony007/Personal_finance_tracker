import 'package:flutter/widgets.dart';

/// Colour tokens for Koshya (Design refresh v2, light theme).
///
/// Only `lib/ui/tokens/` may hold raw `Color(...)` values. All names are
/// role-based so a dark palette can be swapped in later without screen edits.
abstract final class KColors {
  static const canvas = Color(0xFFF5F5F7);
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

  /// Raised from reference `78% -> 50%` so worst-case contrast passes
  /// `>= 4.5:1` over pure black, mid-grey `#808080`, and white.
  static const glassFillTop = Color(0xF2FFFFFF); // 95% white
  static const glassFillBottom = Color(0xECFFFFFF); // 92.5% white
  static const glassBorder = Color(0xB3FFFFFF); // 70% white
  static const glassShadow = Color(0x24000000); // 14% black
  static const transparent = Color(0x00000000);
}
