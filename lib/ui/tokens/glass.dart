/// Glass blur and saturation parameters ported from `src/index.css`.
///
/// CSS `backdrop-filter: blur(Npx)` uses radius/diameter conventions roughly
/// equivalent to Flutter `ImageFilter.blur(sigma: N / 2)`.
abstract final class KGlassMetrics {
  /// `.glass` (`blur(28px) saturate(1.8)`).
  static const double standardSigma = 14.0;
  static const double standardSaturation = 1.8;

  /// `.tabbar-glass` (`blur(30px) saturate(2)`).
  static const double tabBarSigma = 15.0;
  static const double tabBarSaturation = 2.0;

  /// Hero gradient angle (`linear-gradient(150deg, ...)`).
  static const double heroGradientDegrees = 150.0;

  /// Exact TabBar geometry from `src/ui.tsx` lines 324–337 (not on 4-pt grid).
  static const double tabBarGap = 10.0; // gap-2.5
  static const double tabBarInnerPad = 6.0; // p-[6px]
  static const double tabIconSize = 22.0; // size={22}
  static const double tabBarBottom = 30.0; // bottom-[30px]
  static const double tabBarAddIconSize = 24.0; // size={24} sw={2}

  /// Exact rendered-spec layout constants (outside 4-pt spacing scale).
  static const double screenTopPad = 54.0; // pt-[54px]
  static const double segmentedVisualHeight = 44.0; // h-11
  static const double segmentedThumbHeight = 36.0; // h-9
  static const double chipVisualHeight = 44.0; // h-11
  static const double searchIconSize = 18.0; // size={18}
  static const double tileIconSize = 20.0; // size={20}
  static const double transferIconSize = 14.0; // size={size - 2}
  static const double hairlineInsetLeft = 58.0; // .hairline-in left:58px
  static const double sheetHeightFraction = 0.88; // height="88%"
  static const double sheetPickerHeightFraction = 0.70; // height="70%"
  static const double addHeroHeight = 72.0; // h-[72px]
  static const double bottomHomePad = 34.0; // pb-[34px]
  static const double headerGap = 10.0; // py-2.5
  static const double activeDotSize = 6.0;
  static const double chipIconGap = 6.0; // gap-1.5
  static const double keypadGapX = 12.0; // gap-x-3
  static const double keypadGapY = 4.0; // gap-y-1
  static const double handleBarHeight = 32.0; // h-8
}
