import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Motion duration and easing curve tokens for Koshya (tiered M1, v2).
abstract final class KMotion {
  // Tier ceilings (guideline M1, amended 2026-12-19).
  static const microCeiling = Duration(milliseconds: 300);
  static const transitionCeiling = Duration(milliseconds: 500);
  static const showpieceCeiling = Duration(milliseconds: 900);

  // Micro-interaction tier (<= 300 ms).
  static const fastIn = Duration(milliseconds: 150);
  static const fastOut = Duration(milliseconds: 100);
  static const baseIn = Duration(milliseconds: 220);
  static const baseOut = Duration(milliseconds: 160);

  // Screen, tab, and sheet transition tier (<= 500 ms).
  static const screenIn = Duration(milliseconds: 400);
  static const screenOut = Duration(milliseconds: 280);
  static const sheetIn = Duration(milliseconds: 420);
  static const sheetOut = Duration(milliseconds: 280);
  static const tabExpand = Duration(milliseconds: 300);
  static const tabIconPop = Duration(milliseconds: 300);
  static const segmentSlide = Duration(milliseconds: 300);
  static const onboardingSlide = Duration(milliseconds: 500);
  static const onboardingDot = Duration(milliseconds: 300);
  static const chipToggle = Duration(milliseconds: 200);
  static const rowLift = Duration(milliseconds: 250);
  static const tooltipIn = Duration(milliseconds: 200);

  // One-time showpiece tier (<= 900 ms).
  static const showpiece = Duration(milliseconds: 900);
  static const dailyBarGrow = Duration(milliseconds: 550);
  static const dailyBarStep = Duration(milliseconds: 12);
  static const categoryBarGrow = Duration(milliseconds: 700);
  static const sparklineDraw = Duration(milliseconds: 900);
  static const sparklineScrub = Duration(milliseconds: 120);
  static const logoReveal = Duration(milliseconds: 900);
  static const introFade = Duration(milliseconds: 250);

  static const reduceMotion = Duration(milliseconds: 100);

  /// Auto-dismiss and intro watchdog lifetimes (not animation durations).
  static const toastDisplay = Duration(seconds: 4);
  static const toastUndoDisplay = Duration(seconds: 6);
  static const appLockCooldownTick = Duration(seconds: 1);
  static const introInitTimeout = Duration(milliseconds: 2500);
  static const introStallTimeout = Duration(milliseconds: 1500);
  static const introHardMaxDuration = Duration(milliseconds: 4500);
  static const sheetDragSettle = Duration(milliseconds: 250);

  /// Slow transform/opacity loop periods for opt-in ambient effects only.
  /// Excluded from [durations] (not transition/interaction animations; gated
  /// by `KEffects.ambient`, `TickerMode`, and `MediaQuery.disableAnimations`).
  static const ambientDrift = Duration(seconds: 14);
  static const ambientDriftStep = Duration(milliseconds: 250);
  static const ambientResumeDelay = Duration(milliseconds: 1000);
  static const liveDotPing = Duration(milliseconds: 2200);
  static const liveDotStep = Duration(milliseconds: 66);
  static const int liveDotMaxPulses = 3;
  static const liveDotDelay = Duration(milliseconds: 1200);

  static const enter = Cubic(0.05, 0.7, 0.1, 1);
  static const exit = Cubic(0.3, 0, 0.8, 0.15);
  static const standard = Cubic(0.2, 0, 0, 1);
  static const apple = Cubic(0.32, 0.72, 0, 1);

  /// Source CSS `.a-screen/.a-sheet/.a-bar` easing (`cubic-bezier(.2,.8,.2,1)`).
  static const snap = Cubic(0.2, 0.8, 0.2, 1);

  /// Overshoot curve permitted for micro pops (`<= 300 ms`) only.
  static const pop = Cubic(0.34, 1.56, 0.64, 1);

  /// Exact CSS/JS quartic ease-out (`1 - (1 - t)^4`) matching `CountUp` in `ui.tsx`.
  static const Curve easeOutQuart = _EaseOutQuartCurve();

  /// Entry/exit duration pairs with their tier ceilings for rule validation.
  static const pairs =
      <({String name, Duration enter, Duration exit, Duration ceiling})>[
        (name: 'fast', enter: fastIn, exit: fastOut, ceiling: microCeiling),
        (name: 'base', enter: baseIn, exit: baseOut, ceiling: microCeiling),
        (
          name: 'screen',
          enter: screenIn,
          exit: screenOut,
          ceiling: transitionCeiling,
        ),
        (
          name: 'sheet',
          enter: sheetIn,
          exit: sheetOut,
          ceiling: transitionCeiling,
        ),
      ];

  /// All duration tokens for ceiling validation.
  static const durations = <Duration>[
    fastIn,
    fastOut,
    baseIn,
    baseOut,
    screenIn,
    screenOut,
    sheetIn,
    sheetOut,
    tabExpand,
    tabIconPop,
    segmentSlide,
    onboardingSlide,
    onboardingDot,
    chipToggle,
    rowLift,
    tooltipIn,
    showpiece,
    dailyBarGrow,
    dailyBarStep,
    categoryBarGrow,
    sparklineDraw,
    sparklineScrub,
    logoReveal,
    introFade,
    reduceMotion,
  ];
}

class _EaseOutQuartCurve extends Curve {
  const _EaseOutQuartCurve();

  @override
  double transformInternal(double t) => 1.0 - math.pow(1.0 - t, 4).toDouble();
}
