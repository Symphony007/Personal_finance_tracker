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

    // Realistic light-theme worst-case backdrop set (no pure black behind
    // floating chrome or sheets in the light theme).
    final worstBackdrops = <String, Color>{
      'mid-grey': const Color(0xFF808080),
      'white': const Color(0xFFFFFFFF),
      'canvas': KColors.canvas,
    };

    // Floating chrome (tab bar & Add button): ink text >= 4.5:1, icons >= 3:1
    // (checked at 4.5:1 for both), plus ink on active navBead pill >= 4.5:1.
    final chromeStops = <String, Color>{
      'glassFillTop': KColors.glassFillTop,
      'glassFillBottom': KColors.glassFillBottom,
      'surfaceFloating': KColors.surfaceFloating,
    };
    for (final stop in chromeStops.entries) {
      for (final backdrop in worstBackdrops.entries) {
        final effectiveBg = Color.alphaBlend(stop.value, backdrop.value);
        final inkRatio = _contrastRatio(KColors.ink, effectiveBg);
        // ignore: avoid_print
        print(
          'ink on ${stop.key} over ${backdrop.key}: '
          '${inkRatio.toStringAsFixed(2)}:1 (min 4.5:1)',
        );
        expect(
          inkRatio,
          greaterThanOrEqualTo(4.5),
          reason:
              'ink on ${stop.key} over ${backdrop.key} failed '
              'WCAG contrast: ${inkRatio.toStringAsFixed(2)}:1 < 4.5:1',
        );

        final beadBg = Color.alphaBlend(KColors.navBead, effectiveBg);
        final inkBeadRatio = _contrastRatio(KColors.ink, beadBg);
        // ignore: avoid_print
        print(
          'ink on navBead atop ${stop.key} over ${backdrop.key}: '
          '${inkBeadRatio.toStringAsFixed(2)}:1 (min 4.5:1)',
        );
        expect(
          inkBeadRatio,
          greaterThanOrEqualTo(4.5),
          reason:
              'ink on navBead atop ${stop.key} over ${backdrop.key}: '
              '${inkBeadRatio.toStringAsFixed(2)}:1 < 4.5:1',
        );
      }
    }

    // Modal sheets (>= 88% white): all body/label/semantic tones >= 4.5:1.
    final sheetStops = <String, Color>{
      'glassSheetFillTop': KColors.glassSheetFillTop,
      'glassSheetFillBottom': KColors.glassSheetFillBottom,
    };
    final sheetFgs = <String, Color>{
      'ink': KColors.ink,
      'textSecondary': KColors.textSecondary,
      'received': KColors.received,
      'destructive': KColors.destructive,
    };
    for (final stop in sheetStops.entries) {
      expect(
        stop.value.a,
        greaterThanOrEqualTo(0.88),
        reason: '${stop.key} opacity must stay >= 88%',
      );
      for (final backdrop in worstBackdrops.entries) {
        final effectiveBg = Color.alphaBlend(stop.value, backdrop.value);
        for (final fg in sheetFgs.entries) {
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
      }
    }
  });
}
