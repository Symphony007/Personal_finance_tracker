import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/ui/tokens/colors.dart';

double _linearize(double channel) {
  return channel <= 0.04045
      ? channel / 12.92
      : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
}

double _relativeLuminance(Color color) {
  final r = _linearize(color.r);
  final g = _linearize(color.g);
  final b = _linearize(color.b);
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

double _contrastRatio(Color a, Color b) {
  final l1 = _relativeLuminance(a);
  final l2 = _relativeLuminance(b);
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  test('KColors token pairs meet WCAG contrast requirements', () {
    const pairs = <({String label, Color fg, Color bg, double minRatio})>[
      (
        label: 'ink on canvas',
        fg: KColors.ink,
        bg: KColors.canvas,
        minRatio: 4.5,
      ),
      (
        label: 'ink on surface',
        fg: KColors.ink,
        bg: KColors.surface,
        minRatio: 4.5,
      ),
      (
        label: 'onInk on ink',
        fg: KColors.onInk,
        bg: KColors.ink,
        minRatio: 4.5,
      ),
      (
        label: 'textSecondary on canvas',
        fg: KColors.textSecondary,
        bg: KColors.canvas,
        minRatio: 4.5,
      ),
      (
        label: 'textSecondary on surface',
        fg: KColors.textSecondary,
        bg: KColors.surface,
        minRatio: 4.5,
      ),
      (
        label: 'received on surface',
        fg: KColors.received,
        bg: KColors.surface,
        minRatio: 4.5,
      ),
      (
        label: 'received on canvas',
        fg: KColors.received,
        bg: KColors.canvas,
        minRatio: 4.5,
      ),
      (
        label: 'destructive on surface',
        fg: KColors.destructive,
        bg: KColors.surface,
        minRatio: 4.5,
      ),
      (
        label: 'borderStrong on canvas',
        fg: KColors.borderStrong,
        bg: KColors.canvas,
        minRatio: 3.0,
      ),
      (
        label: 'onInk on destructive',
        fg: KColors.onInk,
        bg: KColors.destructive,
        minRatio: 4.5,
      ),
    ];

    for (final pair in pairs) {
      final ratio = _contrastRatio(pair.fg, pair.bg);
      // Printed for phase verification logs.
      // ignore: avoid_print
      print(
        '${pair.label}: ${ratio.toStringAsFixed(2)}:1 (min ${pair.minRatio}:1)',
      );
      expect(
        ratio,
        greaterThanOrEqualTo(pair.minRatio),
        reason:
            '${pair.label} failed WCAG contrast: ${ratio.toStringAsFixed(2)}:1 < ${pair.minRatio}:1',
      );
    }
  });
}
