import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Converts a CSS `linear-gradient(<angle>deg, ...)` angle into Flutter
/// `begin` and `end` [Alignment] points.
///
/// CSS defines `0deg` as pointing straight upward (bottom -> top) and angles
/// increasing clockwise (`90deg` = left -> right, `180deg` = top -> bottom).
({Alignment begin, Alignment end}) cssLinearGradientAlignment(double degrees) {
  final radians = degrees * math.pi / 180.0;
  final dx = math.sin(radians);
  final dy = -math.cos(radians);
  return (begin: Alignment(-dx, -dy), end: Alignment(dx, dy));
}

/// Builds a 4x5 color matrix that scales saturation by [saturation] using
/// Rec.709 luminance weights (`1.0` = unchanged).
List<double> cssSaturationColorMatrix(double saturation) {
  const rw = 0.2126;
  const gw = 0.7152;
  const bw = 0.0722;
  final inv = 1.0 - saturation;
  final r = inv * rw;
  final g = inv * gw;
  final b = inv * bw;
  return <double>[
    r + saturation,
    g,
    b,
    0,
    0,
    r,
    g + saturation,
    b,
    0,
    0,
    r,
    g,
    b + saturation,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
  ];
}
