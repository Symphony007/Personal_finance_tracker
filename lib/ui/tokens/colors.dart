import 'package:flutter/widgets.dart';

/// Colour tokens for Koshya ("quiet paper and silver").
///
/// Only `lib/ui/tokens/` may hold raw `Color(...)` values.
abstract final class KColors {
  static const canvas = Color(0xFFF3F3F1);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceFloating = Color(0xEBFFFFFF); // surface at 92%
  static const surfaceMuted = Color(0xFFE9E9E7);
  static const silver = Color(0xFFC9CCD1);
  static const borderStrong = Color(0xFF888C93);
  static const hairline = Color(0x140B0B0C); // 8% ink
  static const ink = Color(0xFF0B0B0C);
  static const onInk = Color(0xFFFFFFFF);
  static const textSecondary = Color(0xFF62666D);
  static const received = Color(0xFF14724A);
  static const destructive = Color(0xFFC23B2E);
  static const scrim = Color(0x660B0B0C); // 40% ink
  static const shadow = Color(0x1A0B0B0C); // 10% ink (tab bar & sheets)
  static const transparent = Color(0x00000000);
}
