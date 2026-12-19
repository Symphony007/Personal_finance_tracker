import 'package:flutter/widgets.dart';

/// Typography tokens for Koshya.
///
/// Font families `Geist` and `InstrumentSerif` are bundled in `assets/fonts/`.
/// Serif styles are restricted to splash wordmark, onboarding headlines, and
/// month titles (never money amounts) and fall back to `Geist`.
abstract final class KText {
  static const _tabular = [FontFeature.tabularFigures()];
  static const _serifFallback = ['Geist'];

  /// Maximum text scale factor permitted for the large hero amount (T4).
  static const heroMaxScale = 1.3;

  static const hero = TextStyle(
    fontFamily: 'Geist',
    fontSize: 48,
    height: 56 / 48,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.72,
    fontFeatures: _tabular,
  );

  /// Debug-only Showpiece comparison token (owner visual evaluation only;
  /// production screens use [hero] until decided).
  static const serifHeroComparison = TextStyle(
    fontFamily: 'InstrumentSerif',
    fontFamilyFallback: _serifFallback,
    fontSize: 64,
    height: 68 / 64,
  );
  static const serifDisplay = TextStyle(
    fontFamily: 'InstrumentSerif',
    fontFamilyFallback: _serifFallback,
    fontSize: 40,
    height: 44 / 40,
  );
  static const serifMonth = TextStyle(
    fontFamily: 'InstrumentSerif',
    fontFamilyFallback: _serifFallback,
    fontSize: 30,
    height: 34 / 30,
  );
  static const title = TextStyle(
    fontFamily: 'Geist',
    fontSize: 34,
    height: 40 / 34,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.85,
  );
  static const sectionTitle = TextStyle(
    fontFamily: 'Geist',
    fontSize: 20,
    height: 26 / 20,
    fontWeight: FontWeight.w600,
  );
  static const rowTitle = TextStyle(
    fontFamily: 'Geist',
    fontSize: 16,
    height: 22 / 16,
    fontWeight: FontWeight.w500,
  );
  static const rowAmount = TextStyle(
    fontFamily: 'Geist',
    fontSize: 16,
    height: 22 / 16,
    fontWeight: FontWeight.w600,
    fontFeatures: _tabular,
  );
  static const keypadKey = TextStyle(
    fontFamily: 'Geist',
    fontSize: 22,
    height: 28 / 22,
    fontWeight: FontWeight.w500,
    fontFeatures: _tabular,
  );
  static const body = TextStyle(
    fontFamily: 'Geist',
    fontSize: 15,
    height: 22 / 15,
  );
  static const secondary = TextStyle(
    fontFamily: 'Geist',
    fontSize: 13,
    height: 18 / 13,
  );
  static const caption = TextStyle(
    fontFamily: 'Geist',
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
  );

  /// Active tab bar pill label (`text-[13px] font-semibold` in `src/ui.tsx` line 499).
  static const tabLabel = TextStyle(
    fontFamily: 'Geist',
    fontSize: 13,
    height: 16 / 13,
    fontWeight: FontWeight.w600,
  );

  /// Empty-state headline (`text-[18px] font-semibold` in `src/ui.tsx` line 404).
  static const emptyTitle = TextStyle(
    fontFamily: 'Geist',
    fontSize: 18,
    height: 24 / 18,
    fontWeight: FontWeight.w600,
  );
}
