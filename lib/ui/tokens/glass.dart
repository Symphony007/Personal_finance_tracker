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
}
