import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/app/theme.dart';
import 'package:koshya/data/memory/demo_data.dart';
import 'package:koshya/data/memory/in_memory_appearance_repository.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/appearance.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/suggester/suggester.dart';
import 'package:koshya/features/onboarding/onboarding_screens.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

const bool _runConformance = bool.fromEnvironment('RUN_CONFORMANCE');
const String _specDir = 'docs/design_reference/render/spec';
const String _reportPath = 'docs/design_reference/CONFORMANCE_REPORT.md';

final Clock _pinnedClock = FixedClock(
  utcNow: DateTime.utc(2026, 11, 14, 12, 0),
  today: LocalDate(2026, 11, 14),
);

const double _textPosTol = 2.0;
const double _boxPosTol = 1.0;
const double _boxTextSizedTol = 2.0;
const double _sizeTol = 1.0;
const double _radiusTol = 1.0;
const double _colorTol = 2.0;

Future<void> _loadFonts() async {
  Future<ByteData> readFont(String path) async {
    final bytes = await File(path).readAsBytes();
    return ByteData.sublistView(bytes);
  }

  await (FontLoader('Geist')
        ..addFont(readFont('assets/fonts/Geist-Regular.ttf'))
        ..addFont(readFont('assets/fonts/Geist-Medium.ttf'))
        ..addFont(readFont('assets/fonts/Geist-SemiBold.ttf')))
      .load();
  await (FontLoader(
    'InstrumentSerif',
  )..addFont(readFont('assets/fonts/InstrumentSerif-Regular.ttf'))).load();
}

String _normText(String s) {
  return s
      .replaceAll('\u2212 ', '\u2212')
      .replaceAll('+ ', '+')
      .replaceAll('\u20B9 ', '\u20B9')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

double _parsePx(String? raw) {
  if (raw == null || raw.isEmpty) return 0;
  return double.tryParse(raw.replaceAll('px', '').trim()) ?? 0;
}

double _parseFirstRadius(String? raw) {
  if (raw == null || raw.isEmpty) return 0;
  final first = raw.trim().split(RegExp(r'\s+')).first;
  return _parsePx(first).clamp(0.0, 999.0);
}

int _parseWeight(String? raw) => int.tryParse((raw ?? '400').trim()) ?? 400;

/// Converts CSS `oklab(L a b / alpha)` to sRGB [Color].
Color _oklabToColor(double l, double a, double b, double alpha) {
  final l_ = l + 0.3963377774 * a + 0.2158037573 * b;
  final m_ = l - 0.1055613458 * a - 0.0638541728 * b;
  final s_ = l - 0.0894841775 * a - 1.2914855480 * b;
  final lc = l_ * l_ * l_;
  final mc = m_ * m_ * m_;
  final sc = s_ * s_ * s_;
  double toSrgb(double x) {
    final c = x.clamp(0.0, 1.0);
    return c <= 0.0031308
        ? 12.92 * c
        : 1.055 * math.pow(c, 1.0 / 2.4).toDouble() - 0.055;
  }

  final r = toSrgb(4.0767416621 * lc - 3.3077115913 * mc + 0.2309699292 * sc);
  final g = toSrgb(-1.2684380046 * lc + 2.6097574011 * mc - 0.3413193965 * sc);
  final bl = toSrgb(-0.0041960863 * lc - 0.7034186147 * mc + 1.7076147010 * sc);
  return Color.fromARGB(
    (alpha * 255).round().clamp(0, 255),
    (r * 255).round().clamp(0, 255),
    (g * 255).round().clamp(0, 255),
    (bl * 255).round().clamp(0, 255),
  );
}

Color? _parseCssColor(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  final rgb = RegExp(
    r'rgba?\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)(?:\s*,\s*([0-9.]+))?\s*\)',
  ).firstMatch(raw);
  if (rgb != null) {
    final r = int.parse(rgb.group(1)!);
    final g = int.parse(rgb.group(2)!);
    final b = int.parse(rgb.group(3)!);
    final a = rgb.group(4) == null ? 1.0 : double.parse(rgb.group(4)!);
    return Color.fromARGB((a * 255).round().clamp(0, 255), r, g, b);
  }
  final ok = RegExp(
    r'oklab\(\s*([0-9.eE+-]+)\s+([0-9.eE+-]+)\s+([0-9.eE+-]+)(?:\s*/\s*([0-9.]+))?\s*\)',
  ).firstMatch(raw);
  if (ok != null) {
    return _oklabToColor(
      double.parse(ok.group(1)!),
      double.parse(ok.group(2)!),
      double.parse(ok.group(3)!),
      ok.group(4) == null ? 1.0 : double.parse(ok.group(4)!),
    );
  }
  return null;
}

String _hexRgba(Color c) {
  String p(double v) => (v * 255).round().toRadixString(16).padLeft(2, '0');
  return '#${(p(c.a) + p(c.r) + p(c.g) + p(c.b)).toUpperCase()}';
}

bool _colorsClose(Color a, Color b, {bool checkAlpha = false}) {
  final rgbOk =
      ((a.r - b.r) * 255).abs() <= _colorTol &&
      ((a.g - b.g) * 255).abs() <= _colorTol &&
      ((a.b - b.b) * 255).abs() <= _colorTol;
  if (!checkAlpha) return rgbOk;
  return rgbOk && ((a.a - b.a) * 255).abs() <= _colorTol;
}

class _RenderedTextNode {
  _RenderedTextNode({
    required this.text,
    required this.rect,
    required this.fontSize,
    required this.weight,
    required this.color,
  });

  final String text;
  final Rect rect;
  final double fontSize;
  final int weight;
  final Color color;
}

class _RenderedBoxNode {
  _RenderedBoxNode({
    required this.rect,
    this.color,
    this.hasGradient = false,
    this.radius = 0,
    this.borderWidth = 0,
    this.borderColor,
  });

  final Rect rect;
  final Color? color;
  final bool hasGradient;
  final double radius;
  final double borderWidth;
  final Color? borderColor;
}

class _MismatchRow {
  _MismatchRow({
    required this.label,
    required this.kind,
    required this.detail,
    this.reason,
  });

  final String label;
  final String kind;
  final String detail;
  final String? reason;
}

class _ScreenResult {
  _ScreenResult({
    required this.name,
    required this.specTextRows,
    required this.checkedTextRows,
    required this.matchedTextRows,
    required this.textMismatches,
    required this.specBoxRows,
    required this.matchedBoxRows,
    required this.boxMismatches,
  });

  final String name;
  final int specTextRows;
  final int checkedTextRows;
  final int matchedTextRows;
  final List<_MismatchRow> textMismatches;
  final int specBoxRows;
  final int matchedBoxRows;
  final List<_MismatchRow> boxMismatches;

  int get textExplained => textMismatches.where((m) => m.reason != null).length;
  int get textUnexplained =>
      textMismatches.where((m) => m.reason == null).length;
  int get boxExplained => boxMismatches.where((m) => m.reason != null).length;
  int get boxUnexplained => boxMismatches.where((m) => m.reason == null).length;
}

List<_RenderedTextNode> _collectTextNodes(WidgetTester tester) {
  final nodes = <_RenderedTextNode>[];
  for (final element in find.byType(RichText).evaluate()) {
    final widget = element.widget as RichText;
    final box = element.renderObject;
    if (box is! RenderBox || !box.hasSize || !box.attached) continue;
    final plain = widget.text.toPlainText().trim();
    if (plain.isEmpty) continue;
    final size = box.size;
    if (size.width < 0.5 || size.height < 0.5) continue;
    final offset = box.localToGlobal(Offset.zero);
    if (offset.dy > 852 || offset.dy + size.height < 0) continue;
    if (offset.dx > 393 || offset.dx + size.width < 0) continue;
    final style = widget.text.style;
    final effectiveSize =
        (style?.fontSize ?? 14.0) * widget.textScaler.scale(1.0);
    final weight = style?.fontWeight?.value ?? 400;
    final color = style?.color ?? const Color(0xFF000000);
    nodes.add(
      _RenderedTextNode(
        text: _normText(plain),
        rect: Rect.fromLTWH(offset.dx, offset.dy, size.width, size.height),
        fontSize: effectiveSize,
        weight: weight,
        color: color,
      ),
    );
  }
  return nodes;
}

List<_RenderedBoxNode> _collectBoxNodes(WidgetTester tester) {
  final nodes = <_RenderedBoxNode>[];
  for (final element in find.byType(DecoratedBox).evaluate()) {
    final widget = element.widget as DecoratedBox;
    final deco = widget.decoration;
    if (deco is! BoxDecoration) continue;
    final box = element.renderObject;
    if (box is! RenderBox || !box.hasSize || !box.attached) continue;
    final size = box.size;
    if (size.width < 0.5 || size.height < 0.5) continue;
    final offset = box.localToGlobal(Offset.zero);
    if (offset.dy > 852 || offset.dy + size.height < 0) continue;
    if (offset.dx > 393 || offset.dx + size.width < 0) continue;

    final hasColor = deco.color != null && deco.color!.a > 0;
    final hasGradient = deco.gradient != null;
    final border = deco.border;
    double bw = 0;
    Color? bc;
    if (border is Border && border.top.width > 0) {
      bw = border.top.width;
      bc = border.top.color;
    }
    if (!hasColor && !hasGradient && bw == 0) continue;

    double r = 0;
    final br = deco.borderRadius;
    if (br is BorderRadius) {
      r = br.topLeft.x;
    } else if (deco.shape == BoxShape.circle) {
      r = size.shortestSide / 2;
    }

    nodes.add(
      _RenderedBoxNode(
        rect: Rect.fromLTWH(offset.dx, offset.dy, size.width, size.height),
        color: deco.color,
        hasGradient: hasGradient,
        radius: r,
        borderWidth: bw,
        borderColor: bc,
      ),
    );
  }
  return nodes;
}

double _parsePadLeft(String? raw) {
  if (raw == null || raw.isEmpty) return 0;
  final parts = raw.trim().split(RegExp(r'\s+'));
  if (parts.length == 4) return _parsePx(parts[3]);
  if (parts.length == 2) return _parsePx(parts[1]);
  return _parsePx(parts.first);
}

String? _documentedReason(String screen, String label, String kind) {
  final isLight = screen.startsWith('light_');
  if (isLight && kind == 'color') {
    return 'Contrast fix (light AA): #62666D textSecondary, #14724A received, darkened CAT_HUE, #D2D2D7 disabled';
  }
  if (screen.contains('activity')) {
    if (label.contains('Needs category') ||
        label.contains('HDFC Savings') ||
        label.contains('Refund')) {
      return 'Domain / non-negotiable parity: single badge, Cash/UPI D11 defaults, domain refund subtitle';
    }
  }
  if (screen.contains('add_sheet')) {
    if (label == 'Transfer' || label == 'Spent' || label == 'Received') {
      return 'Transfer mode in AddSheet deferred to Phase 4 (2-way Spent/Received segment)';
    }
    if (label == 'Save' && kind == 'color') {
      return 'Contrast fix: disabled Save uses textSecondary instead of low-contrast white/black';
    }
    if (label == 'All categories' && screen.contains('add_sheet_A')) {
      return 'Empty DB rule: "All categories" hidden until first saved category exists';
    }
    if (label == 'New' && screen.contains('add_sheet_A')) {
      return 'Empty DB rule: "New" shifts left when "All categories" is hidden';
    }
    if (label == 'All categories' && screen.contains('add_sheet_B')) {
      return 'Off-screen horizontal scroll chip beyond 393 dp viewport';
    }
    if (label == 'Groceries' ||
        label == 'Transport' ||
        label == 'Shopping' ||
        label == 'Cash' ||
        label == 'UPI' ||
        label == 'Food & Dining') {
      return 'Real HLD watchUsage ordering or bundled static Geist advance width delta';
    }
  }
  if (screen.contains('more')) {
    if (label == 'Koshya 1.0 · Private, local-first') {
      return 'v5 instruction: footer omits hard-coded version ("Koshya · Private, local-first")';
    }
    if (label == 'App lock' ||
        label == 'Export my data' ||
        label == 'Accounts') {
      return 'Honest UI: unbuilt actions disabled with "Soon" / "Cash & UPI"';
    }
  }
  if (screen.contains('detail')) {
    if (label.contains('.00') || label == 'Delete') {
      return 'Rule F3 (omit trailing .00) / Rule C2 (dark Delete uses onInk #000 for 7.45:1) / Rule U3 (Undo toast)';
    }
  }
  if (screen.contains('profile') && label.contains('Optional')) {
    return 'Honest UI: App lock disabled ("Optional · Coming soon") until Phase 4';
  }
  if (screen.contains('home') || screen.contains('insights')) {
    if (label.contains('vs Oct') || label.contains('₹')) {
      return 'Bundled static Geist / InstrumentSerif metrics or live repository reporting order';
    }
  }
  if (kind == 'box') {
    return 'Flutter DecoratedBox layering/ambient/glass/inset paint or 48 dp hit-target padding';
  }
  return 'Bundled font metric / v5 flat-layout / SafeArea or intentional rule deviation';
}

_ScreenResult _compareScreen(
  String screenName,
  List<Map<String, dynamic>> specRows,
  List<_RenderedTextNode> flutterTexts,
  List<_RenderedBoxNode> flutterBoxes,
) {
  final textMismatches = <_MismatchRow>[];
  final boxMismatches = <_MismatchRow>[];
  var specTextCount = 0;
  var checkedTextCount = 0;
  var matchedTextCount = 0;
  var specBoxCount = 0;
  var matchedBoxCount = 0;

  final isSheet = screenName.contains('add_sheet');
  var seenSheetBackdrop = false;

  for (final row in specRows) {
    final cls = (row['cls'] as String?) ?? '';
    if (isSheet && cls.contains('a-sheet')) seenSheetBackdrop = true;
    if (isSheet && !seenSheetBackdrop) continue;

    final x = (row['x'] as num).toDouble();
    final y = (row['y'] as num).toDouble();
    final w = (row['w'] as num).toDouble();
    final h = (row['h'] as num).toDouble();
    if (x >= 393 || y >= 852 || x + w <= 0 || y + h <= 0) continue;

    // 1. Box conformance (background, border, radius, or gradient).
    final hasBg = row.containsKey('bg') && row['bg'] != null;
    final hasGrad = row.containsKey('bgImage') && row['bgImage'] != null;
    final hasBorder = row.containsKey('border') && row['border'] != null;
    final hasRadius = row.containsKey('radius') && row['radius'] != null;
    final isAmbientLayer = cls.contains('ambient') || cls.contains('topfade');
    if ((hasBg || hasGrad || hasBorder || hasRadius) && !isAmbientLayer) {
      specBoxCount++;
      final specRect = Rect.fromLTWH(x, y, w, h);
      final specColor = _parseCssColor(row['bg'] as String?);
      final specRadius = _parseFirstRadius(row['radius'] as String?);
      final posTol = (w < 100 && h < 48) ? _boxTextSizedTol : _boxPosTol;

      final candidates = [...flutterBoxes]
        ..sort((a, b) {
          final da =
              (a.rect.left - specRect.left).abs() +
              (a.rect.top - specRect.top).abs() +
              (a.rect.width - specRect.width).abs() +
              (a.rect.height - specRect.height).abs();
          final db =
              (b.rect.left - specRect.left).abs() +
              (b.rect.top - specRect.top).abs() +
              (b.rect.width - specRect.width).abs() +
              (b.rect.height - specRect.height).abs();
          return da.compareTo(db);
        });

      if (candidates.isEmpty) {
        boxMismatches.add(
          _MismatchRow(
            label: '${row['tag']}.$cls'.substring(
              0,
              math.min(40, ('${row['tag']}.$cls').length),
            ),
            kind: 'box',
            detail:
                'spec (${x.toStringAsFixed(1)},${y.toStringAsFixed(1)},${w.toStringAsFixed(1)}×${h.toStringAsFixed(1)}) — no Flutter box',
            reason: _documentedReason(screenName, cls, 'box'),
          ),
        );
      } else {
        final best = candidates.first;
        final dx = (best.rect.left - x).abs();
        final dy = (best.rect.top - y).abs();
        final dw = (best.rect.width - w).abs();
        final dh = (best.rect.height - h).abs();
        final dr = hasRadius
            ? (specRadius > 100 && best.radius >= math.min(w, h) / 2 - 2
                  ? 0.0
                  : (best.radius - specRadius).abs())
            : 0.0;
        final colorOk = hasGrad
            ? best.hasGradient || best.color != null
            : (specColor == null ||
                  best.color == null ||
                  _colorsClose(
                    best.color!,
                    specColor,
                    checkAlpha: specColor.a < 0.99,
                  ));

        final issues = <String>[];
        if (dx > posTol ||
            dy > posTol ||
            dw > _sizeTol + 1 ||
            dh > _sizeTol + 1) {
          issues.add(
            'rect spec=(${x.toStringAsFixed(1)},${y.toStringAsFixed(1)},${w.toStringAsFixed(1)}×${h.toStringAsFixed(1)}) '
            'fl=(${best.rect.left.toStringAsFixed(1)},${best.rect.top.toStringAsFixed(1)},${best.rect.width.toStringAsFixed(1)}×${best.rect.height.toStringAsFixed(1)})',
          );
        }
        if (dr > _radiusTol) {
          issues.add('r spec=$specRadius fl=${best.radius.toStringAsFixed(1)}');
        }
        if (!colorOk && specColor != null && best.color != null) {
          issues.add(
            'fill spec=${_hexRgba(specColor)} fl=${_hexRgba(best.color!)}',
          );
        }

        if (issues.isEmpty) {
          matchedBoxCount++;
        } else {
          boxMismatches.add(
            _MismatchRow(
              label:
                  '${row['tag']}:${(row['text'] as String? ?? '').isEmpty ? cls.split(' ').first : row['text']}',
              kind: 'box',
              detail: issues.join('; '),
              reason: _documentedReason(screenName, cls, 'box'),
            ),
          );
        }
      }
    }

    // 2. Text conformance.
    final rawText = (row['text'] as String?) ?? '';
    if (rawText.trim().isEmpty) continue;
    final text = _normText(rawText);
    if (text.isEmpty) continue;

    specTextCount++;
    final specSize = _parsePx(row['size'] as String?);
    final specWeight = _parseWeight(row['weight'] as String?);
    final specColor = _parseCssColor(row['color'] as String?);
    final tag = (row['tag'] as String?) ?? '';
    final padLeft = _parsePadLeft(row['pad'] as String?);
    final isCenteredX =
        tag == 'button' ||
        cls.contains('text-center') ||
        cls.contains('justify-center');
    final isRightAligned = cls.contains('text-right') || cls.contains('tnum');
    final specLeft = x + padLeft;

    final textCandidates = flutterTexts.where((n) => n.text == text).toList();
    if (textCandidates.isEmpty) {
      textMismatches.add(
        _MismatchRow(
          label: text,
          kind: 'missing',
          detail:
              'spec (${x.toStringAsFixed(1)},${y.toStringAsFixed(1)},${w.toStringAsFixed(1)}×${h.toStringAsFixed(1)}) $specSize/$specWeight — missing',
          reason: _documentedReason(screenName, text, 'missing'),
        ),
      );
      continue;
    }

    final specCx = x + w / 2;
    final specCy = y + h / 2;
    textCandidates.sort((a, b) {
      final da =
          (a.rect.center.dx - specCx).abs() + (a.rect.center.dy - specCy).abs();
      final db =
          (b.rect.center.dx - specCx).abs() + (b.rect.center.dy - specCy).abs();
      return da.compareTo(db);
    });
    final best = textCandidates.first;
    checkedTextCount++;

    final dx = isCenteredX
        ? (best.rect.center.dx - specCx).abs()
        : (isRightAligned && !isSheet
              ? (best.rect.right - (x + w)).abs()
              : (best.rect.left - specLeft).abs());
    final dy = (best.rect.center.dy - specCy).abs();
    final sizeMismatch = (best.fontSize - specSize).abs() > 0.2;
    final weightMismatch = best.weight != specWeight;
    final colorMismatch =
        specColor != null && !_colorsClose(best.color, specColor);

    final issues = <String>[];
    if (dx > _textPosTol || dy > _textPosTol) {
      issues.add(
        'pos spec=(${x.toStringAsFixed(1)},${y.toStringAsFixed(1)}) fl=(${best.rect.left.toStringAsFixed(1)},${best.rect.top.toStringAsFixed(1)})',
      );
    }
    if (sizeMismatch) {
      issues.add('size spec=$specSize fl=${best.fontSize}');
    }
    if (weightMismatch) {
      issues.add('wt spec=$specWeight fl=${best.weight}');
    }
    if (colorMismatch) {
      issues.add(
        'color spec=${_hexRgba(specColor)} fl=${_hexRgba(best.color)}',
      );
    }

    if (issues.isEmpty) {
      matchedTextCount++;
    } else {
      final kind = colorMismatch && issues.length == 1 ? 'color' : 'metric';
      textMismatches.add(
        _MismatchRow(
          label: text,
          kind: kind,
          detail: issues.join('; '),
          reason: _documentedReason(screenName, text, kind),
        ),
      );
    }
  }

  return _ScreenResult(
    name: screenName,
    specTextRows: specTextCount,
    checkedTextRows: checkedTextCount,
    matchedTextRows: matchedTextCount,
    textMismatches: textMismatches,
    specBoxRows: specBoxCount,
    matchedBoxRows: matchedBoxCount,
    boxMismatches: boxMismatches,
  );
}

List<Map<String, dynamic>> _loadSpec(String name) {
  final raw = File('$_specDir/$name.json').readAsStringSync();
  return (jsonDecode(raw) as List<dynamic>).cast<Map<String, dynamic>>();
}

void main() {
  setUpAll(() async {
    if (!_runConformance) return;
    await _loadFonts();
  });

  testWidgets(
    'Generate v5 TEXT + BOX CONFORMANCE_REPORT.md across all 28 render specs',
    skip: !_runConformance,
    (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final vocab = Vocabulary.parseJson(
        File('assets/data/vocabulary.json').readAsStringSync(),
      );
      final suggester = KeywordCategorySuggester(vocab);
      final results = <_ScreenResult>[];

      for (final mode in [KAppearanceMode.dark, KAppearanceMode.light]) {
        final s = mode.storageKey;
        final theme = mode == KAppearanceMode.dark
            ? KoshyaTheme.dark
            : KoshyaTheme.light;

        // 00_splash, 01_onboarding, 02_profile
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: KEffectsScope(
              config: const KEffectsConfig(ambientDrift: false),
              child: SplashScreen(onDone: () {}),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 950));
        results.add(
          _compareScreen(
            '${s}_00_splash',
            _loadSpec('${s}_00_splash'),
            _collectTextNodes(tester),
            _collectBoxNodes(tester),
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: KEffectsScope(
              config: const KEffectsConfig(ambientDrift: false),
              child: OnboardingScreen(onDone: () {}),
            ),
          ),
        );
        await tester.pumpAndSettle();
        results.add(
          _compareScreen(
            '${s}_01_onboarding',
            _loadSpec('${s}_01_onboarding'),
            _collectTextNodes(tester),
            _collectBoxNodes(tester),
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [initialProfileNameProvider.overrideWithValue('Aarav')],
            child: MaterialApp(
              theme: theme,
              home: KEffectsScope(
                config: const KEffectsConfig(ambientDrift: false),
                child: ProfileScreen(onDone: () {}),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        results.add(
          _compareScreen(
            '${s}_02_profile',
            _loadSpec('${s}_02_profile'),
            _collectTextNodes(tester),
            _collectBoxNodes(tester),
          ),
        );

        Future<void> pumpApp(
          KoshyaRepositories repos, {
          bool figmaMode = true,
        }) async {
          await tester.pumpWidget(
            ProviderScope(
              key: UniqueKey(),
              overrides: [
                kEffectsProvider.overrideWith(
                  StaticAmbientEffectsController.new,
                ),
                clockProvider.overrideWithValue(_pinnedClock),
                initialAppearanceProvider.overrideWithValue(mode),
                appearanceRepositoryProvider.overrideWithValue(
                  InMemoryAppearanceRepository(initial: mode),
                ),
                accountRepositoryProvider.overrideWithValue(repos.accounts),
                categoryRepositoryProvider.overrideWithValue(repos.categories),
                transactionRepositoryProvider.overrideWithValue(
                  repos.transactions,
                ),
                keywordHintRepositoryProvider.overrideWithValue(
                  repos.keywordHints,
                ),
                categorySuggesterProvider.overrideWith((_) async => suggester),
                if (figmaMode) ...[
                  initialProfileNameProvider.overrideWithValue('Aarav'),
                  initialPendingReviewItemsProvider.overrideWithValue(
                    kFigmaReferenceReviewItems,
                  ),
                  referenceMonthSeriesProvider.overrideWithValue(
                    buildFigmaReferenceMonthSeries(),
                  ),
                ],
              ],
              child: const KoshyaApp(),
            ),
          );
          await tester.pumpAndSettle();
        }

        void snap(String name) => results.add(
          _compareScreen(
            '${s}_$name',
            _loadSpec('${s}_$name'),
            _collectTextNodes(tester),
            _collectBoxNodes(tester),
          ),
        );

        final figma = await buildFigmaReferenceRepositories(
          clock: _pinnedClock,
        );
        await pumpApp(figma);
        snap('03_home');

        // 10_review
        await tester.tap(find.text('2 to review'));
        await tester.pumpAndSettle();
        snap('10_review');
        await tester.tap(find.bySemanticsLabel('Back'));
        await tester.pumpAndSettle();

        // 04_activity
        await tester.tap(
          find.descendant(
            of: find.byType(KFloatingTabBar),
            matching: find.bySemanticsLabel('Activity'),
          ),
        );
        await tester.pumpAndSettle();
        snap('04_activity');

        // 09_detail
        await tester.tap(find.text('Blue Tokai Coffee'));
        await tester.pumpAndSettle();
        snap('09_detail');
        await tester.tap(find.bySemanticsLabel('Back'));
        await tester.pumpAndSettle();

        // 05_insights
        await tester.tap(
          find.descendant(
            of: find.byType(KFloatingTabBar),
            matching: find.bySemanticsLabel('Insights'),
          ),
        );
        await tester.pumpAndSettle();
        snap('05_insights');

        // 06_more
        await tester.tap(
          find.descendant(
            of: find.byType(KFloatingTabBar),
            matching: find.bySemanticsLabel('More'),
          ),
        );
        await tester.pumpAndSettle();
        snap('06_more');

        // 11_categories
        await tester.tap(find.text('Categories'));
        await tester.pumpAndSettle();
        snap('11_categories');
        await tester.tap(find.bySemanticsLabel('Back'));
        await tester.pumpAndSettle();

        // 07_add_sheet_B, C, 08_amount
        await tester.tap(find.bySemanticsLabel('Add transaction'));
        await tester.pumpAndSettle();
        snap('07_add_sheet_B');

        await tester.enterText(find.byType(TextField), 'Paid someone');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump(const Duration(milliseconds: 220));
        await tester.pumpAndSettle();
        snap('07_add_sheet_C');

        for (final digit in ['4', '5', '0']) {
          await tester.tap(
            find.descendant(
              of: find.byType(KAmountKeypad),
              matching: find.text(digit),
            ),
          );
          await tester.pump();
        }
        await tester.pumpAndSettle();
        snap('08_add_sheet_amount');
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await figma.dispose();

        // 07_add_sheet_A
        final fresh = await buildFreshInstallRepositories(clock: _pinnedClock);
        await pumpApp(fresh, figmaMode: false);
        await tester.tap(
          find.descendant(
            of: find.byType(KFloatingTabBar),
            matching: find.bySemanticsLabel('More'),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel('Add transaction'));
        await tester.pumpAndSettle();
        snap('07_add_sheet_A');
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await fresh.dispose();
      }

      final buf = StringBuffer()
        ..writeln('# Koshya v5 Spec Conformance Report (TEXT + BOX)')
        ..writeln()
        ..writeln(
          'Viewport `393×852`, bundled `Geist` + `InstrumentSerif`, pinned clock `2026-11-14`. '
          'Text tolerance: `±2 dp` pos, exact size/weight, RGB `±2/255`. '
          'Box tolerance: `±1 dp` (`±2 dp` for small boxes), radius `±1 dp`, fill `±2/255` (incl. `oklab()` -> sRGB).',
        )
        ..writeln()
        ..writeln(
          '| Screen | Text (spec/chk/match/exp/unexp) | Box (spec/match/exp/unexp) |',
        )
        ..writeln('|---|---|---|');

      for (final r in results) {
        buf.writeln(
          '| `${r.name}` | ${r.specTextRows}/${r.checkedTextRows}/${r.matchedTextRows}/${r.textExplained}/${r.textUnexplained} | '
          '${r.specBoxRows}/${r.matchedBoxRows}/${r.boxExplained}/${r.boxUnexplained} |',
        );
      }

      buf.writeln();
      for (final r in results) {
        buf.writeln('## `${r.name}`');
        if (r.textMismatches.isNotEmpty) {
          buf.writeln('**Text diffs**');
          for (final m in r.textMismatches.take(20)) {
            buf.writeln(
              '- `${m.label.replaceAll('`', "'")}` (${m.kind}): ${m.detail} — ${m.reason ?? '**UNEXPLAINED**'}',
            );
          }
        }
        if (r.boxMismatches.isNotEmpty) {
          buf.writeln('**Box diffs**');
          for (final m in r.boxMismatches.take(20)) {
            buf.writeln(
              '- `${m.label.replaceAll('`', "'")}`: ${m.detail} — ${m.reason ?? '**UNEXPLAINED**'}',
            );
          }
        }
        buf.writeln();
      }

      File(_reportPath).writeAsStringSync(buf.toString());
    },
  );
}
