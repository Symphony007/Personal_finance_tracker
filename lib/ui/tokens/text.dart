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

  /// Add sheet hero amount (`48px / 72px w600 ls=-1.2` tabular in spec).
  static const addHero = TextStyle(
    fontFamily: 'Geist',
    fontSize: 48,
    height: 1.5,
    fontWeight: FontWeight.w600,
    letterSpacing: -1.2,
    fontFeatures: _tabular,
  );

  /// Home hero amount (`font-serif text-[76px] leading-none tracking-[-0.03em]`).
  /// Uses `InstrumentSerif` with `Geist` fallback so `₹` always renders cleanly.
  static const serifHero = TextStyle(
    fontFamily: 'InstrumentSerif',
    fontFamilyFallback: _serifFallback,
    fontSize: 76,
    height: 1.0,
    fontWeight: FontWeight.w400,
    letterSpacing: -2.28,
    fontFeatures: _tabular,
  );

  /// Splash wordmark (`font-serif text-[60px] leading-none tracking-[-0.01em]`).
  static const serifSplash = TextStyle(
    fontFamily: 'InstrumentSerif',
    fontFamilyFallback: _serifFallback,
    fontSize: 60,
    height: 1.0,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.6,
  );

  /// Onboarding / Profile headline (`font-serif text-[44px] leading-[1.05]`).
  static const serifOnboarding = TextStyle(
    fontFamily: 'InstrumentSerif',
    fontFamilyFallback: _serifFallback,
    fontSize: 44,
    height: 1.05,
    fontWeight: FontWeight.w400,
  );

  /// Home greeting name (`font-serif text-[32px] leading-[1.05]`).
  static const serifGreeting = TextStyle(
    fontFamily: 'InstrumentSerif',
    fontFamilyFallback: _serifFallback,
    fontSize: 32,
    height: 1.05,
    fontWeight: FontWeight.w400,
  );

  /// Debug-only Showpiece comparison token (owner visual evaluation only;
  /// production screens use [serifHero] or [hero]).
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
    fontSize: 34,
    height: 1.0,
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
    height: 1.5,
    fontWeight: FontWeight.w600,
  );
  static const rowTitle = TextStyle(
    fontFamily: 'Geist',
    fontSize: 16,
    height: 20 / 16,
    fontWeight: FontWeight.w500,
  );
  static const rowAmount = TextStyle(
    fontFamily: 'Geist',
    fontSize: 16,
    height: 1.5,
    fontWeight: FontWeight.w600,
    fontFeatures: _tabular,
  );
  static const keypadKey = TextStyle(
    fontFamily: 'Geist',
    fontSize: 24,
    height: 1.5,
    fontWeight: FontWeight.w500,
    fontFeatures: _tabular,
  );
  static const input = TextStyle(
    fontFamily: 'Geist',
    fontSize: 16,
    height: 1.5,
    fontWeight: FontWeight.w400,
  );
  static const button = TextStyle(
    fontFamily: 'Geist',
    fontSize: 16,
    height: 1.5,
    fontWeight: FontWeight.w500,
  );
  static const chip = TextStyle(
    fontFamily: 'Geist',
    fontSize: 15,
    height: 1.5,
    fontWeight: FontWeight.w500,
  );
  static const segment = TextStyle(
    fontFamily: 'Geist',
    fontSize: 14,
    height: 1.5,
    fontWeight: FontWeight.w500,
  );
  static const dateHeader = TextStyle(
    fontFamily: 'Geist',
    fontSize: 13,
    height: 1.5,
    fontWeight: FontWeight.w500,
  );
  static const body = TextStyle(
    fontFamily: 'Geist',
    fontSize: 15,
    height: 22 / 15,
  );
  static const secondary = TextStyle(
    fontFamily: 'Geist',
    fontSize: 13,
    height: 1.5,
  );
  static const caption = TextStyle(
    fontFamily: 'Geist',
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
  );

  /// Active tab bar pill label (`text-[13px] font-semibold` lh 19.5 in spec).
  static const tabLabel = TextStyle(
    fontFamily: 'Geist',
    fontSize: 13,
    height: 1.5,
    fontWeight: FontWeight.w600,
  );

  /// Home `Received` / `Net` stat value (`text-[18px] font-medium tnum`).
  static const homeStat = TextStyle(
    fontFamily: 'Geist',
    fontSize: 18,
    height: 1.5,
    fontWeight: FontWeight.w500,
    fontFeatures: _tabular,
  );

  /// Quick action pill label (`text-[14px] font-medium`).
  static const quickAction = TextStyle(
    fontFamily: 'Geist',
    fontSize: 14,
    height: 1.5,
    fontWeight: FontWeight.w500,
  );

  /// Detail hero amount (`size=48 font-semibold tnum`).
  static const detailAmount = TextStyle(
    fontFamily: 'Geist',
    fontSize: 48,
    height: 1.5,
    fontWeight: FontWeight.w600,
    fontFeatures: _tabular,
  );

  /// Empty-state headline (`text-[18px] font-semibold` in `src/ui.tsx` line 404).
  static const emptyTitle = TextStyle(
    fontFamily: 'Geist',
    fontSize: 18,
    height: 24 / 18,
    fontWeight: FontWeight.w600,
  );

  /// Chart tooltip / sparkline scrub readout (`text-[12px] font-medium tnum`).
  static const tooltip = TextStyle(
    fontFamily: 'Geist',
    fontSize: 12,
    height: 1.5,
    fontWeight: FontWeight.w500,
    fontFeatures: _tabular,
  );

  /// Compact badge inside `TxRow` (`text-xs font-medium`).
  static const badge = TextStyle(
    fontFamily: 'Geist',
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
  );
}
