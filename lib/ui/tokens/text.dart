import 'package:flutter/widgets.dart';

/// Typography tokens for Koshya.
///
/// `Geist` (weights 400, 500, 600) is the sole bundled font family in
/// `assets/fonts/`. Hero amounts, names, headings, splash wordmark, and month
/// titles use `Geist` SemiBold (`w600`). All amount styles use tabular figures,
/// and slightly tight negative letter spacing is applied only on large sizes
/// (`>= 28 dp`).
abstract final class KText {
  static const _tabular = [FontFeature.tabularFigures()];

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

  /// Add sheet hero amount (`48px / 72px w600 ls=-1.2` tabular).
  static const addHero = TextStyle(
    fontFamily: 'Geist',
    fontSize: 48,
    height: 1.5,
    fontWeight: FontWeight.w600,
    letterSpacing: -1.2,
    fontFeatures: _tabular,
  );

  /// Home hero amount (`Geist` SemiBold `56px`, tabular, tight tracking).
  static const displayHero = TextStyle(
    fontFamily: 'Geist',
    fontSize: 56,
    height: 1.05,
    fontWeight: FontWeight.w600,
    letterSpacing: -1.68,
    fontFeatures: _tabular,
  );

  /// Splash wordmark (`Geist` SemiBold `52px`, tight tracking).
  static const splashWordmark = TextStyle(
    fontFamily: 'Geist',
    fontSize: 52,
    height: 1.05,
    fontWeight: FontWeight.w600,
    letterSpacing: -1.3,
  );

  /// Onboarding / Profile headline (`Geist` SemiBold `38px`, tight tracking).
  static const onboardingTitle = TextStyle(
    fontFamily: 'Geist',
    fontSize: 38,
    height: 1.1,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.95,
  );

  /// Home greeting name (`Geist` SemiBold `30px`, tight tracking).
  static const greetingName = TextStyle(
    fontFamily: 'Geist',
    fontSize: 30,
    height: 1.1,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.75,
  );

  /// About wordmark / display headline (`Geist` SemiBold `40px`, tight tracking).
  static const display = TextStyle(
    fontFamily: 'Geist',
    fontSize: 40,
    height: 44 / 40,
    fontWeight: FontWeight.w600,
    letterSpacing: -1.0,
  );

  /// Insights month switcher title (`Geist` SemiBold `30px`, tight tracking).
  static const monthTitle = TextStyle(
    fontFamily: 'Geist',
    fontSize: 30,
    height: 1.1,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.75,
  );

  static const title = TextStyle(
    fontFamily: 'Geist',
    fontSize: 34,
    height: 40 / 34,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.85,
  );

  /// Large title-scale amount (for example Insights selected-day figure).
  static const titleAmount = TextStyle(
    fontFamily: 'Geist',
    fontSize: 34,
    height: 40 / 34,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.85,
    fontFeatures: _tabular,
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

  /// Active tab bar pill label (`text-[13px] font-semibold` lh 19.5).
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

  /// Detail hero amount (`size=48 font-semibold tnum`, tight tracking).
  static const detailAmount = TextStyle(
    fontFamily: 'Geist',
    fontSize: 48,
    height: 1.5,
    fontWeight: FontWeight.w600,
    letterSpacing: -1.2,
    fontFeatures: _tabular,
  );

  /// Empty-state headline (`text-[18px] font-semibold`).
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

  /// All declared text styles for token-hygiene tests.
  static const values = <TextStyle>[
    hero,
    addHero,
    displayHero,
    splashWordmark,
    onboardingTitle,
    greetingName,
    display,
    monthTitle,
    title,
    titleAmount,
    sectionTitle,
    rowTitle,
    rowAmount,
    keypadKey,
    input,
    button,
    chip,
    segment,
    dateHeader,
    body,
    secondary,
    caption,
    tabLabel,
    homeStat,
    quickAction,
    detailAmount,
    emptyTitle,
    tooltip,
    badge,
  ];
}
