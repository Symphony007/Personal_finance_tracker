import 'package:flutter/widgets.dart';

/// Motion duration and easing curve tokens for Koshya.
abstract final class KMotion {
  static const fastIn = Duration(milliseconds: 150);
  static const fastOut = Duration(milliseconds: 100);
  static const baseIn = Duration(milliseconds: 220);
  static const baseOut = Duration(milliseconds: 160);
  static const sheetIn = Duration(milliseconds: 280);
  static const sheetOut = Duration(milliseconds: 200);
  static const reduceMotion = Duration(milliseconds: 100);

  /// Auto-dismiss display lifetimes for [KToast] (not animation durations).
  static const toastDisplay = Duration(seconds: 4);
  static const toastUndoDisplay = Duration(seconds: 6);

  static const enter = Cubic(0.05, 0.7, 0.1, 1);
  static const exit = Cubic(0.3, 0, 0.8, 0.15);
  static const standard = Cubic(0.2, 0, 0, 1);

  /// Entry/exit duration pairs for rule validation.
  static const pairs = <({String name, Duration enter, Duration exit})>[
    (name: 'fast', enter: fastIn, exit: fastOut),
    (name: 'base', enter: baseIn, exit: baseOut),
    (name: 'sheet', enter: sheetIn, exit: sheetOut),
  ];

  /// All duration tokens for ceiling validation.
  static const durations = <Duration>[
    fastIn,
    fastOut,
    baseIn,
    baseOut,
    sheetIn,
    sheetOut,
    reduceMotion,
  ];
}
