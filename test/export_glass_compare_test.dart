import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/memory/demo_data.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/category_presets.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

const bool _enabled = bool.fromEnvironment('EXPORT_GLASS_COMPARE');
const String _phase = String.fromEnvironment('PHASE', defaultValue: 'after');

final Clock _pinnedClock = FixedClock(
  utcNow: DateTime.utc(2026, 11, 14, 12, 0),
  today: LocalDate(2026, 11, 14),
);

Future<void> _loadFonts() async {
  Future<ByteData> readFont(String path) => rootBundle.load(path);

  await (FontLoader('Geist')
        ..addFont(readFont('assets/fonts/Geist-Regular.ttf'))
        ..addFont(readFont('assets/fonts/Geist-Medium.ttf'))
        ..addFont(readFont('assets/fonts/Geist-SemiBold.ttf')))
      .load();
  await (FontLoader(
    'InstrumentSerif',
  )..addFont(readFont('assets/fonts/InstrumentSerif-Regular.ttf'))).load();
}

Future<void> _savePng(
  WidgetTester tester,
  GlobalKey key,
  String dir,
  String fileName,
) async {
  // Let ResizeImage-keyed asset icons finish decoding off the FakeAsync clock.
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 120)),
  );
  await tester.pump();
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await boundary.toImage(pixelRatio: 2.0);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(dir).createSync(recursive: true);
    File('$dir/$fileName').writeAsBytesSync(bytes!.buffer.asUint8List());
    img.dispose();
  });
}

void main() {
  testWidgets(
    'Export before/after screenshots for unified glass pass',
    skip: !_enabled,
    (WidgetTester tester) async {
      await _loadFonts();
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      tester.view.padding = const FakeViewPadding(top: 44, bottom: 24);
      tester.view.viewPadding = const FakeViewPadding(top: 44, bottom: 24);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      addTearDown(tester.view.resetViewInsets);

      final outDir = 'docs/design_reference/compare/$_phase';
      late KoshyaRepositories livedIn;
      late List<Transaction> allTxs;
      await tester.runAsync(() async {
        livedIn = await buildLivedInRepositories(clock: _pinnedClock);
        allTxs = await livedIn.transactions.watchTransactions().first;
      });
      addTearDown(livedIn.dispose);
      final firstExpense = allTxs.firstWhere(
        (t) =>
            t.type == TransactionType.expense &&
            !t.isDeleted &&
            !t.isVoided &&
            t.categoryId != null,
      );

      Future<void> pumpRoute(
        GlobalKey key, {
        String initialLocation = '/home',
        double keyboardBottom = 0,
      }) async {
        tester.view.viewInsets = FakeViewPadding(bottom: keyboardBottom);
        await tester.pumpWidget(
          RepaintBoundary(
            key: key,
            child: ProviderScope(
              key: UniqueKey(),
              overrides: [
                kEffectsProvider.overrideWith(
                  StaticAmbientEffectsController.new,
                ),
                clockProvider.overrideWithValue(_pinnedClock),
                initialProfileNameProvider.overrideWithValue('Aarav'),
                accountRepositoryProvider.overrideWithValue(livedIn.accounts),
                categoryRepositoryProvider.overrideWithValue(
                  livedIn.categories,
                ),
                transactionRepositoryProvider.overrideWithValue(
                  livedIn.transactions,
                ),
                keywordHintRepositoryProvider.overrideWithValue(
                  livedIn.keywordHints,
                ),
                initialPendingReviewItemsProvider.overrideWithValue(
                  kFigmaReferenceReviewItems,
                ),
              ],
              child: KoshyaApp(initialLocation: initialLocation),
            ),
          ),
        );
        await tester.pump();
        final ctx = key.currentContext;
        if (ctx != null) {
          await tester.runAsync(() async {
            for (final iconKey in kCustomCategoryIconKeys) {
              await precacheImage(
                AssetImage('assets/category_icons/$iconKey.png'),
                ctx,
              );
            }
          });
        }
        await tester.pump(const Duration(milliseconds: 950));
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      // Capture screens
      final key = GlobalKey();
      await pumpRoute(key, initialLocation: '/home');
      await _savePng(tester, key, outDir, '01_home.png');

      // Add sheet (keyboard closed)
      await tester.tap(find.bySemanticsLabel('Add transaction'));
      await tester.pumpAndSettle();
      await _savePng(tester, key, outDir, '05_add_sheet.png');

      // Add sheet with amount entered (enabled solid-white Save)
      await tester.tap(find.bySemanticsLabel('four'));
      await tester.tap(find.bySemanticsLabel('five'));
      await tester.tap(find.bySemanticsLabel('zero'));
      await tester.pumpAndSettle();
      await _savePng(tester, key, outDir, '05b_add_sheet_enabled.png');

      // Category picker sheet
      if (find.text('All categories').evaluate().isNotEmpty) {
        await tester.ensureVisible(find.text('All categories'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('All categories'));
        await tester.pumpAndSettle();
        await _savePng(tester, key, outDir, '07_category_picker.png');
        await tester.tapAt(const Offset(196, 80));
        await tester.pumpAndSettle();
      }

      // Add sheet with simulated keyboard open (300 dp)
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await pumpRoute(key, initialLocation: '/home', keyboardBottom: 300);
      await tester.tap(find.bySemanticsLabel('Add transaction'));
      await tester.pumpAndSettle();
      await _savePng(tester, key, outDir, '06_add_sheet_keyboard.png');

      // Activity (tap tab so KoshyaShell selects Activity cleanly)
      await pumpRoute(key, initialLocation: '/home');
      await tester.tap(find.bySemanticsLabel('Activity'));
      await tester.pumpAndSettle();
      await _savePng(tester, key, outDir, '02_activity.png');
      final scroll = find.byType(CustomScrollView).first;
      await tester.drag(scroll, const Offset(0, -420));
      await tester.pumpAndSettle();
      await _savePng(tester, key, outDir, '02b_activity_scrolled.png');

      // Activity filters sheet
      await tester.drag(scroll, const Offset(0, 420));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Filters'));
      await tester.pumpAndSettle();
      await _savePng(tester, key, outDir, '15_filters_sheet.png');
      await tester.tapAt(const Offset(196, 80));
      await tester.pumpAndSettle();

      // Insights & More (via tab taps so selectedTabProvider stays in sync)
      await tester.tap(find.bySemanticsLabel('Insights'));
      await tester.pumpAndSettle();
      await _savePng(tester, key, outDir, '03_insights.png');

      await tester.tap(find.bySemanticsLabel('More'));
      await tester.pumpAndSettle();
      await _savePng(tester, key, outDir, '04_more.png');

      // Sub-routes
      final routes = <(String, String)>[
        ('/activity/detail/${firstExpense.id}', '08_detail.png'),
        ('/more/categories', '09_categories.png'),
        ('/more/accounts', '10_accounts.png'),
        ('/more/app-lock', '11_app_lock.png'),
        ('/more/database-health', '12_database_health.png'),
        ('/more/privacy', '13_privacy.png'),
        ('/more/about', '14_about.png'),
        ('/home/review', '17_review.png'),
      ];
      for (final (route, file) in routes) {
        await pumpRoute(key, initialLocation: route);
        await _savePng(tester, key, outDir, file);
      }

      // Build side-by-side comparison PNGs automatically when PHASE=after
      if (_phase == 'after' &&
          Directory('docs/design_reference/compare/before').existsSync()) {
        await tester.runAsync(() async {
          final beforeFiles =
              Directory('docs/design_reference/compare/before')
                  .listSync()
                  .whereType<File>()
                  .where((f) => f.path.endsWith('.png'))
                  .toList()
                ..sort((a, b) => a.path.compareTo(b.path));
          final sideDir = Directory(
            'docs/design_reference/compare/side_by_side',
          )..createSync(recursive: true);
          for (final bf in beforeFiles) {
            final name = bf.uri.pathSegments.last;
            final af = File('$outDir/$name');
            if (!af.existsSync()) continue;
            final bCodec = await ui.instantiateImageCodec(bf.readAsBytesSync());
            final aCodec = await ui.instantiateImageCodec(af.readAsBytesSync());
            final bImg = (await bCodec.getNextFrame()).image;
            final aImg = (await aCodec.getNextFrame()).image;
            const gap = 16.0;
            const labelH = 28.0;
            final totalW = bImg.width + gap + aImg.width;
            final totalH =
                labelH +
                (bImg.height > aImg.height ? bImg.height : aImg.height);
            final recorder = ui.PictureRecorder();
            final canvas = Canvas(recorder);
            canvas.drawRect(
              Rect.fromLTWH(0, 0, totalW, totalH),
              Paint()..color = const Color(0xFF18181A),
            );
            void drawLbl(String text, double x) {
              final tp = TextPainter(
                text: TextSpan(
                  text: text,
                  style: const TextStyle(
                    fontFamily: 'Geist',
                    color: Color(0xFFF5F5F7),
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                textDirection: TextDirection.ltr,
              )..layout();
              tp.paint(canvas, Offset(x, 4));
              tp.dispose();
            }

            drawLbl('BEFORE · $name', 8);
            drawLbl('AFTER · $name', bImg.width + gap + 8);
            canvas.drawImage(bImg, const Offset(0, labelH), Paint());
            canvas.drawImage(aImg, Offset(bImg.width + gap, labelH), Paint());
            final pic = recorder.endRecording();
            final out = await pic.toImage(totalW.round(), totalH.round());
            final bytes = await out.toByteData(format: ui.ImageByteFormat.png);
            File('${sideDir.path}/$name')
                .writeAsBytesSync(bytes!.buffer.asUint8List());
            out.dispose();
            pic.dispose();
            bImg.dispose();
            aImg.dispose();
            bCodec.dispose();
            aCodec.dispose();
          }
        });
      }
    },
  );
}
