import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/navigation_state.dart';
import 'package:koshya/app/theme.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:material_ui/material_ui.dart';

const List<int> _sampleTimesMs = <int>[0, 80, 160, 240, 320, 400, 500];
const double _normTol = 0.03;

/// Exact CSS `cubic-bezier(x1, y1, x2, y2)` evaluation using bisection.
double _cssCubicBezier(double x1, double y1, double x2, double y2, double x) {
  if (x <= 0.0) return 0.0;
  if (x >= 1.0) return 1.0;
  double sampleX(double u) {
    final inv = 1.0 - u;
    return 3 * inv * inv * u * x1 + 3 * inv * u * u * x2 + u * u * u;
  }

  double sampleY(double u) {
    final inv = 1.0 - u;
    return 3 * inv * inv * u * y1 + 3 * inv * u * u * y2 + u * u * u;
  }

  var lo = 0.0;
  var hi = 1.0;
  for (var i = 0; i < 32; i++) {
    final mid = (lo + hi) * 0.5;
    if (sampleX(mid) < x) {
      lo = mid;
    } else {
      hi = mid;
    }
  }
  return sampleY((lo + hi) * 0.5);
}

double _appleCss(double t) => _cssCubicBezier(0.32, 0.72, 0.0, 1.0, t);
double _easeOutQuart(double t) => 1.0 - math.pow(1.0 - t, 4).toDouble();

class _MotionRow {
  const _MotionRow({
    required this.name,
    required this.tMs,
    required this.measured,
    required this.expectedFlutter,
    required this.expectedTsx,
    required this.note,
  });

  final String name;
  final int tMs;
  final double measured;
  final double expectedFlutter;
  final double expectedTsx;
  final String note;

  double get deltaFlutter => (measured - expectedFlutter).abs();
  double get deltaTsx => (measured - expectedTsx).abs();
}

void main() {
  setUpAll(() async {
    Future<ByteData> readFont(String path) async {
      final bytes = await File(path).readAsBytes();
      return ByteData.sublistView(bytes);
    }

    await (FontLoader('Geist')
          ..addFont(readFont('assets/fonts/Geist-Regular.ttf'))
          ..addFont(readFont('assets/fonts/Geist-Medium.ttf'))
          ..addFont(readFont('assets/fonts/Geist-SemiBold.ttf')))
        .load();
  });

  testWidgets('Motion conformance across filmstrip timestamps (0..500 ms) vs CSS curves', (
    WidgetTester tester,
  ) async {
    final rows = <_MotionRow>[];

    // 1. KScreenTransition (tab_home_to_activity / forward: 400 ms vs TSX 500 ms).
    Future<void> pumpTransition(Object key, KNavTransitionKind kind) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: KoshyaTheme.dark,
          home: Scaffold(
            body: KScreenTransition(
              transitionKey: key,
              kind: kind,
              child: Text('Screen $key'),
            ),
          ),
        ),
      );
    }

    await pumpTransition('home', KNavTransitionKind.right);
    await tester.pumpAndSettle();
    await pumpTransition('activity', KNavTransitionKind.right);

    for (var i = 0; i < _sampleTimesMs.length; i++) {
      final tMs = _sampleTimesMs[i];
      final dt = i == 0 ? 0 : tMs - _sampleTimesMs[i - 1];
      await tester.pump(Duration(milliseconds: dt));

      final inFinder = find.byKey(const ValueKey<String>('vt_in_activity'));
      final opacity = tester.widget<Opacity>(inFinder).opacity;
      final flutterP = _appleCss((tMs / 400.0).clamp(0.0, 1.0));
      final tsxP = _appleCss((tMs / 500.0).clamp(0.0, 1.0));
      rows.add(
        _MotionRow(
          name: 'KScreenTransition(right) opacity',
          tMs: tMs,
          measured: opacity,
          expectedFlutter: flutterP,
          expectedTsx: tsxP,
          note: 'TSX 0.5 s -> 0.4 s (screen tier ceiling)',
        ),
      );
      expect(
        (opacity - flutterP).abs(),
        lessThanOrEqualTo(_normTol),
        reason:
            'KScreenTransition(right) at $tMs ms: measured=$opacity expected=$flutterP',
      );
    }

    // 2. KScreenTransition(back: 280 ms vs TSX 500 ms).
    await pumpTransition('detail', KNavTransitionKind.forward);
    await tester.pumpAndSettle();
    await pumpTransition('activity_back', KNavTransitionKind.back);

    for (var i = 0; i < _sampleTimesMs.length; i++) {
      final tMs = _sampleTimesMs[i];
      final dt = i == 0 ? 0 : tMs - _sampleTimesMs[i - 1];
      await tester.pump(Duration(milliseconds: dt));

      final inFinder = find.byKey(
        const ValueKey<String>('vt_in_activity_back'),
      );
      final opacity = tester.widget<Opacity>(inFinder).opacity;
      final flutterP = _appleCss((tMs / 280.0).clamp(0.0, 1.0));
      final tsxP = _appleCss((tMs / 500.0).clamp(0.0, 1.0));
      rows.add(
        _MotionRow(
          name: 'KScreenTransition(back) opacity',
          tMs: tMs,
          measured: opacity,
          expectedFlutter: flutterP,
          expectedTsx: tsxP,
          note: 'TSX 0.5 s -> 0.28 s (70% exit rule)',
        ),
      );
      expect(
        (opacity - flutterP).abs(),
        lessThanOrEqualTo(_normTol),
        reason:
            'KScreenTransition(back) at $tMs ms: measured=$opacity expected=$flutterP',
      );
    }

    // 3. KSegmentedControl thumb slide (300 ms vs TSX 500 ms).
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Future<void> pumpSeg(String val) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: KoshyaTheme.dark,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: KSegmentedControl<String>(
                options: const [
                  KSegmentOption(value: 'all', label: 'All'),
                  KSegmentOption(value: 'spent', label: 'Spent'),
                  KSegmentOption(value: 'received', label: 'Received'),
                  KSegmentOption(value: 'transfer', label: 'Transfers'),
                ],
                selectedValue: val,
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      );
    }

    await pumpSeg('all');
    await tester.pumpAndSettle();
    final pillFinder = find.byKey(const ValueKey<String>('k_segmented_pill'));
    final startX = tester.getTopLeft(pillFinder).dx;
    await pumpSeg('spent');
    await tester.pump();
    // Compute target endX after settling first on a separate measurement,
    // or measure directly from known 353 - 8 = 345 / 4 = 86.25.
    const expectedSpan = (393.0 - 40.0 - 8.0) / 4.0;
    for (var i = 0; i < _sampleTimesMs.length; i++) {
      final tMs = _sampleTimesMs[i];
      final dt = i == 0 ? 0 : tMs - _sampleTimesMs[i - 1];
      await tester.pump(Duration(milliseconds: dt));
      final curX = tester.getTopLeft(pillFinder).dx;
      final progress = ((curX - startX) / expectedSpan).clamp(0.0, 1.2);
      final flutterP = _appleCss((tMs / 300.0).clamp(0.0, 1.0));
      final tsxP = _appleCss((tMs / 500.0).clamp(0.0, 1.0));
      rows.add(
        _MotionRow(
          name: 'KSegmentedControl(All->Spent) dx',
          tMs: tMs,
          measured: progress,
          expectedFlutter: flutterP,
          expectedTsx: tsxP,
          note: 'TSX 0.5 s -> 0.3 s (micro tier ceiling)',
        ),
      );
      expect(
        (progress - flutterP).abs(),
        lessThanOrEqualTo(_normTol),
        reason:
            'KSegmentedControl at $tMs ms: measured=$progress expected=$flutterP',
      );
    }

    // 4. KFloatingTabBar expand (300 ms vs TSX 500 ms).
    Future<void> pumpTab(KoshyaTab tab) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: KoshyaTheme.dark,
          home: Scaffold(
            body: KEffectsScope(
              config: const KEffectsConfig(ambientDrift: false),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: KFloatingTabBar(
                  selectedTab: tab,
                  onSelectTab: (_) {},
                  onAddPressed: () {},
                ),
              ),
            ),
          ),
        ),
      );
    }

    await pumpTab(KoshyaTab.home);
    await tester.pumpAndSettle();
    final homeBeforeW = tester.getSize(find.bySemanticsLabel('Home')).width;
    final actBeforeW = tester.getSize(find.bySemanticsLabel('Activity')).width;
    final tabSpan = homeBeforeW - actBeforeW;
    await pumpTab(KoshyaTab.activity);

    for (var i = 0; i < _sampleTimesMs.length; i++) {
      final tMs = _sampleTimesMs[i];
      final dt = i == 0 ? 0 : tMs - _sampleTimesMs[i - 1];
      await tester.pump(Duration(milliseconds: dt));
      final curW = tester.getSize(find.bySemanticsLabel('Activity')).width;
      final progress = ((curW - actBeforeW) / tabSpan).clamp(0.0, 1.2);
      final flutterP = _appleCss((tMs / 300.0).clamp(0.0, 1.0));
      final tsxP = _appleCss((tMs / 500.0).clamp(0.0, 1.0));
      rows.add(
        _MotionRow(
          name: 'KFloatingTabBar(Home->Activity) width',
          tMs: tMs,
          measured: progress,
          expectedFlutter: flutterP,
          expectedTsx: tsxP,
          note: 'TSX 0.5 s -> 0.3 s (micro tier ceiling)',
        ),
      );
      expect(
        (progress - flutterP).abs(),
        lessThanOrEqualTo(_normTol),
        reason:
            'KFloatingTabBar at $tMs ms: measured=$progress expected=$flutterP',
      );
    }

    // 5. KCountUp (900 ms exact match to TSX easeOutQuart).
    const targetPaise = 1566000;
    await tester.pumpWidget(
      MaterialApp(
        theme: KoshyaTheme.dark,
        home: const Scaffold(
          body: KEffectsScope(
            config: KEffectsConfig(ambientDrift: false, countUp: true),
            child: KCountUp(value: Money.fromPaise(targetPaise)),
          ),
        ),
      ),
    );
    for (var i = 0; i < _sampleTimesMs.length; i++) {
      final tMs = _sampleTimesMs[i];
      final dt = i == 0 ? 0 : tMs - _sampleTimesMs[i - 1];
      await tester.pump(Duration(milliseconds: dt));
      final txt = tester.widget<Text>(find.byType(Text).first).data ?? '₹0';
      final parsed = Money.parse(txt);
      final curPaise = parsed is MoneyParseSuccess ? parsed.value.paise : 0;
      final progress = curPaise / targetPaise;
      final expected = _easeOutQuart((tMs / 900.0).clamp(0.0, 1.0));
      rows.add(
        _MotionRow(
          name: 'KCountUp(0->₹15,660) value',
          tMs: tMs,
          measured: progress,
          expectedFlutter: expected,
          expectedTsx: expected,
          note: 'exact match (900 ms showpiece)',
        ),
      );
      expect(
        (progress - expected).abs(),
        lessThanOrEqualTo(_normTol),
        reason: 'KCountUp at $tMs ms: measured=$progress expected=$expected',
      );
    }

    // 6. KSheet open (420 ms vs TSX 500 ms) & close (280 ms vs TSX 230 ms).
    await tester.pumpWidget(
      MaterialApp(
        theme: KoshyaTheme.dark,
        home: Builder(
          builder: (ctx) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => showKoshyaSheet<void>(
                  ctx,
                  builder: (_) => KSheet(
                    onClose: () => Navigator.of(ctx, rootNavigator: true).pop(),
                    heightFraction: 0.88,
                    child: const SizedBox.expand(child: Text('Sheet body')),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pump();
    final sheetClosedY = 852.0;
    final sheetOpenY = 852.0 * (1.0 - 0.88);
    for (var i = 0; i < _sampleTimesMs.length; i++) {
      final tMs = _sampleTimesMs[i];
      final dt = i == 0 ? 0 : tMs - _sampleTimesMs[i - 1];
      await tester.pump(Duration(milliseconds: dt));
      final curY = tester.getTopLeft(find.byType(KSheet)).dy;
      final progress = ((sheetClosedY - curY) / (sheetClosedY - sheetOpenY))
          .clamp(0.0, 1.0);
      final flutterP = _appleCss((tMs / 420.0).clamp(0.0, 1.0));
      final tsxP = _appleCss((tMs / 500.0).clamp(0.0, 1.0));
      rows.add(
        _MotionRow(
          name: 'KSheet(open) dy',
          tMs: tMs,
          measured: progress,
          expectedFlutter: flutterP,
          expectedTsx: tsxP,
          note: 'TSX 0.5 s -> 0.42 s (sheet tier ceiling)',
        ),
      );
      expect(
        (progress - flutterP).abs(),
        lessThanOrEqualTo(_normTol),
        reason:
            'KSheet(open) at $tMs ms: measured=$progress expected=$flutterP',
      );
    }

    // 7. Write docs/design_reference/MOTION_REPORT.md.
    final buf = StringBuffer()
      ..writeln('# Koshya v5 — MOTION CONFORMANCE REPORT')
      ..writeln()
      ..writeln(
        'Generated by `test/motion_conformance_test.dart` using fake clock '
        '(`tester.pump`) and exact CSS `cubic-bezier` evaluation. Tolerance: '
        '`±$_normTol` normalized progress.',
      )
      ..writeln()
      ..writeln(
        '| Animation | Time (ms) | Measured | Expected Flutter | Δ Flutter | Expected TSX | Δ TSX | Note |',
      )
      ..writeln('|---|---:|---:|---:|---:|---:|---:|---|');
    for (final r in rows) {
      buf.writeln(
        '| ${r.name} | ${r.tMs} | ${r.measured.toStringAsFixed(3)} | '
        '${r.expectedFlutter.toStringAsFixed(3)} | ${r.deltaFlutter.toStringAsFixed(3)} | '
        '${r.expectedTsx.toStringAsFixed(3)} | ${r.deltaTsx.toStringAsFixed(3)} | ${r.note} |',
      );
    }
    final reportFile = File('docs/design_reference/MOTION_REPORT.md');
    reportFile.parent.createSync(recursive: true);
    reportFile.writeAsStringSync(buf.toString());
  });
}
