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
}
