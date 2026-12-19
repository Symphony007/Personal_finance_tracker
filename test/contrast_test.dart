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
        label: 'ink on surfaceMuted',
        fg: KColors.ink,
        bg: KColors.surfaceMuted,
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
        label: 'textSecondary on surfaceMuted',
        fg: KColors.textSecondary,
        bg: KColors.surfaceMuted,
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
        label: 'destructive on canvas',
        fg: KColors.destructive,
        bg: KColors.canvas,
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

    // Worst-case KGlass checks over pure black, mid-grey #808080, and white.
    final worstBackdrops = <String, Color>{
      'black': const Color(0xFF000000),
      'mid-grey': const Color(0xFF808080),
      'white': const Color(0xFFFFFFFF),
      'canvas': KColors.canvas,
    };
    final glassStops = <String, Color>{
      'glassFillTop': KColors.glassFillTop,
      'glassFillBottom': KColors.glassFillBottom,
      'surfaceFloating': KColors.surfaceFloating,
    };
    final glassFgs = <String, Color>{
      'ink': KColors.ink,
      'textSecondary': KColors.textSecondary,
      'received': KColors.received,
      'destructive': KColors.destructive,
    };

    for (final stop in glassStops.entries) {
      for (final backdrop in worstBackdrops.entries) {
        final effectiveBg = Color.alphaBlend(stop.value, backdrop.value);
        for (final fg in glassFgs.entries) {
          final ratio = _contrastRatio(fg.value, effectiveBg);
          // ignore: avoid_print
          print(
            '${fg.key} on ${stop.key} over ${backdrop.key}: '
            '${ratio.toStringAsFixed(2)}:1 (min 4.5:1)',
          );
          expect(
            ratio,
            greaterThanOrEqualTo(4.5),
            reason:
                '${fg.key} on ${stop.key} over ${backdrop.key} failed '
                'WCAG contrast: ${ratio.toStringAsFixed(2)}:1 < 4.5:1',
          );
        }

        // Also check ink on active navBead pill atop glass surface.
        final beadBg = Color.alphaBlend(KColors.navBead, effectiveBg);
        final inkBeadRatio = _contrastRatio(KColors.ink, beadBg);
        expect(
          inkBeadRatio,
          greaterThanOrEqualTo(4.5),
          reason:
              'ink on navBead atop ${stop.key} over ${backdrop.key}: '
              '${inkBeadRatio.toStringAsFixed(2)}:1 < 4.5:1',
        );
      }
    }
  });
}
