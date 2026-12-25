import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/ui/tokens/colors.dart';
import 'package:material_ui/material_ui.dart';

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

void _verifyPalette(
  String themeName,
  KPalette p,
  Map<String, Color> glassBackdrops,
) {
  final pairs = <({String label, Color fg, Color bg, double minRatio})>[
    (label: 'ink on canvas', fg: p.ink, bg: p.canvas, minRatio: 4.5),
    (label: 'ink on surface', fg: p.ink, bg: p.surface, minRatio: 4.5),
    (
      label: 'ink on surfaceMuted',
      fg: p.ink,
      bg: p.surfaceMuted,
      minRatio: 4.5,
    ),
    (label: 'onInk on ink', fg: p.onInk, bg: p.ink, minRatio: 4.5),
    (
      label: 'textSecondary on canvas',
      fg: p.textSecondary,
      bg: p.canvas,
      minRatio: 4.5,
    ),
    (
      label: 'textSecondary on surface',
      fg: p.textSecondary,
      bg: p.surface,
      minRatio: 4.5,
    ),
    (
      label: 'textSecondary on surfaceMuted',
      fg: p.textSecondary,
      bg: p.surfaceMuted,
      minRatio: 4.5,
    ),
    (
      label: 'received on surface',
      fg: p.received,
      bg: p.surface,
      minRatio: 4.5,
    ),
    (label: 'received on canvas', fg: p.received, bg: p.canvas, minRatio: 4.5),
    (
      label: 'destructive on surface',
      fg: p.destructive,
      bg: p.surface,
      minRatio: 4.5,
    ),
    (
      label: 'destructive on canvas',
      fg: p.destructive,
      bg: p.canvas,
      minRatio: 4.5,
    ),
    (
      label: 'borderStrong on canvas',
      fg: p.borderStrong,
      bg: p.canvas,
      minRatio: 3.0,
    ),
    (
      label: 'onInk on destructive',
      fg: p.onInk,
      bg: p.destructive,
      minRatio: 4.5,
    ),
    (
      label: 'textSecondary on canvasSticky over ink',
      fg: p.textSecondary,
      bg: Color.alphaBlend(p.canvasSticky, p.ink),
      minRatio: 4.5,
    ),
  ];

  for (final pair in pairs) {
    final ratio = _contrastRatio(pair.fg, pair.bg);
    // Printed for phase verification logs.
    // ignore: avoid_print
    print(
      '[$themeName] ${pair.label}: ${ratio.toStringAsFixed(2)}:1 (min ${pair.minRatio}:1)',
    );
    expect(
      ratio,
      greaterThanOrEqualTo(pair.minRatio),
      reason:
          '[$themeName] ${pair.label} failed WCAG contrast: '
          '${ratio.toStringAsFixed(2)}:1 < ${pair.minRatio}:1',
    );
  }

  // Floating chrome (tab bar & Add button): ink >= 4.5:1 and ink on navBead >= 4.5:1.
  final chromeStops = <String, Color>{
    'glassFillTop': p.glassFillTop,
    'glassFillBottom': p.glassFillBottom,
    'surfaceFloating': p.surfaceFloating,
  };
  for (final stop in chromeStops.entries) {
    for (final backdrop in glassBackdrops.entries) {
      final effectiveBg = Color.alphaBlend(stop.value, backdrop.value);
      final inkRatio = _contrastRatio(p.ink, effectiveBg);
      // ignore: avoid_print
      print(
        '[$themeName] ink on ${stop.key} over ${backdrop.key}: '
        '${inkRatio.toStringAsFixed(2)}:1 (min 4.5:1)',
      );
      expect(
        inkRatio,
        greaterThanOrEqualTo(4.5),
        reason:
            '[$themeName] ink on ${stop.key} over ${backdrop.key}: '
            '${inkRatio.toStringAsFixed(2)}:1 < 4.5:1',
      );

      final beadBg = Color.alphaBlend(p.navBead, effectiveBg);
      final inkBeadRatio = _contrastRatio(p.ink, beadBg);
      // ignore: avoid_print
      print(
        '[$themeName] ink on navBead atop ${stop.key} over ${backdrop.key}: '
        '${inkBeadRatio.toStringAsFixed(2)}:1 (min 4.5:1)',
      );
      expect(
        inkBeadRatio,
        greaterThanOrEqualTo(4.5),
        reason:
            '[$themeName] ink on navBead atop ${stop.key} over ${backdrop.key}: '
            '${inkBeadRatio.toStringAsFixed(2)}:1 < 4.5:1',
      );
    }
  }

  // Modal sheets: all body/label/semantic tones >= 4.5:1.
  final sheetStops = <String, Color>{
    'glassSheetFillTop': p.glassSheetFillTop,
    'glassSheetFillBottom': p.glassSheetFillBottom,
  };
  final sheetFgs = <String, Color>{
    'ink': p.ink,
    'textSecondary': p.textSecondary,
    'received': p.received,
    'destructive': p.destructive,
  };
  for (final stop in sheetStops.entries) {
    expect(
      stop.value.a,
      greaterThanOrEqualTo(0.88),
      reason: '[$themeName] ${stop.key} opacity must stay >= 88%',
    );
    for (final backdrop in glassBackdrops.entries) {
      final effectiveBg = Color.alphaBlend(stop.value, backdrop.value);
      for (final fg in sheetFgs.entries) {
        final ratio = _contrastRatio(fg.value, effectiveBg);
        // ignore: avoid_print
        print(
          '[$themeName] ${fg.key} on ${stop.key} over ${backdrop.key}: '
          '${ratio.toStringAsFixed(2)}:1 (min 4.5:1)',
        );
        expect(
          ratio,
          greaterThanOrEqualTo(4.5),
          reason:
              '[$themeName] ${fg.key} on ${stop.key} over ${backdrop.key}: '
              '${ratio.toStringAsFixed(2)}:1 < 4.5:1',
        );
      }
    }
  }

  // Monochrome circular glass category tile: ink (>= 4.5:1) and muted
  // textSecondary icon (>= 3.0:1 UI contrast) over tab-bar glass fills.
  for (final backdrop in glassBackdrops.entries) {
    for (final stop in <String, Color>{
      'glassFillTop': p.glassFillTop,
      'glassFillBottom': p.glassFillBottom,
    }.entries) {
      final effectiveBg = Color.alphaBlend(stop.value, backdrop.value);
      final inkRatio = _contrastRatio(p.ink, effectiveBg);
      final mutedRatio = _contrastRatio(p.textSecondary, effectiveBg);
      // ignore: avoid_print
      print(
        '[$themeName] tile ink/muted on ${stop.key} over ${backdrop.key}: '
        '${inkRatio.toStringAsFixed(2)}:1 / ${mutedRatio.toStringAsFixed(2)}:1',
      );
      expect(
        inkRatio,
        greaterThanOrEqualTo(4.5),
        reason:
            '[$themeName] tile ink on ${stop.key} over ${backdrop.key}: '
            '${inkRatio.toStringAsFixed(2)}:1 < 4.5:1',
      );
      expect(
        mutedRatio,
        greaterThanOrEqualTo(3.0),
        reason:
            '[$themeName] tile muted icon on ${stop.key} over ${backdrop.key}: '
            '${mutedRatio.toStringAsFixed(2)}:1 < 3.0:1',
      );
    }
  }

  // Unified non-blurred glass controls (inputs, chips, settings groups) over
  // canvas + brightest ambient glow, plus selected navBead inside glass sheets.
  for (final backdrop in <String, Color>{
    'black': const Color(0xFF000000),
    'ambient1': glassBackdrops['ambient1']!,
  }.entries) {
    final controlTop = Color.alphaBlend(p.glassFillTop, backdrop.value);
    final controlBottom = Color.alphaBlend(p.glassFillBottom, backdrop.value);
    final secTop = _contrastRatio(p.textSecondary, controlTop);
    final secBottom = _contrastRatio(p.textSecondary, controlBottom);
    final inkTop = _contrastRatio(p.ink, controlTop);
    // ignore: avoid_print
    print(
      '[$themeName] control textSecondary top/bottom over ${backdrop.key}: '
      '${secTop.toStringAsFixed(2)}:1 / ${secBottom.toStringAsFixed(2)}:1 (ink ${inkTop.toStringAsFixed(2)}:1)',
    );
    expect(secTop, greaterThanOrEqualTo(4.5));
    expect(secBottom, greaterThanOrEqualTo(4.5));
    expect(inkTop, greaterThanOrEqualTo(4.5));
  }
  for (final backdrop in glassBackdrops.entries) {
    final sheetTop = Color.alphaBlend(p.glassSheetFillTop, backdrop.value);
    final controlInSheet = Color.alphaBlend(p.glassFillTop, sheetTop);
    final beadInSheet = Color.alphaBlend(p.navBead, sheetTop);
    final inkCtrl = _contrastRatio(p.ink, controlInSheet);
    final inkBead = _contrastRatio(p.ink, beadInSheet);
    final secCtrl = _contrastRatio(p.textSecondary, controlInSheet);
    // ignore: avoid_print
    print(
      '[$themeName] sheet control ink/sec & selected bead ink over ${backdrop.key}: '
      '${inkCtrl.toStringAsFixed(2)}:1 / ${secCtrl.toStringAsFixed(2)}:1 / ${inkBead.toStringAsFixed(2)}:1',
    );
    expect(inkCtrl, greaterThanOrEqualTo(4.5));
    expect(secCtrl, greaterThanOrEqualTo(4.5));
    expect(inkBead, greaterThanOrEqualTo(4.5));
  }
}

void main() {
  test('Dark KPalette meets WCAG contrast requirements', () {
    final brightestAmbient = Color.alphaBlend(
      KColors.dark.ambient1,
      KColors.dark.canvas,
    );
    _verifyPalette('DARK', KColors.dark, <String, Color>{
      'black': const Color(0xFF000000),
      'surface2': KColors.dark.surfaceMuted,
      'silver': KColors.dark.silver,
      'ambient1': brightestAmbient,
    });
  });
}
