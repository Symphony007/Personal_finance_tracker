import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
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

const bool _exportEnabled = bool.fromEnvironment('EXPORT_SCREENSHOTS');
const String _outDir = 'docs/design_reference/flutter_screens';
const String _refPngDir = 'docs/design_reference/render/png';
const String _refMotionDir = 'docs/design_reference/render/motion';
const String _compareDir = 'docs/design_reference/compare';
const String _compareMotionDir = 'docs/design_reference/compare/motion';

final Clock _pinnedClock = FixedClock(
  utcNow: DateTime.utc(2026, 11, 14, 12, 0),
  today: LocalDate(2026, 11, 14),
);

Future<void> _loadBundledFonts() async {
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

Future<ui.Image> _captureBoundary(
  WidgetTester tester,
  GlobalKey key, {
  double pixelRatio = 2.75,
}) async {
  late ui.Image img;
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    img = await boundary.toImage(pixelRatio: pixelRatio);
  });
  return img;
}

Future<ui.Image?> _decodeFileImage(String path) async {
  final file = File(path);
  if (!file.existsSync()) return null;
  final bytes = file.readAsBytesSync();
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  codec.dispose();
  return frame.image;
}

Future<void> _savePngAndCompare(
  WidgetTester tester,
  GlobalKey key,
  String fileName,
) async {
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final flImg = await boundary.toImage(pixelRatio: 2.75);
    final flBytes = await flImg.toByteData(format: ui.ImageByteFormat.png);
    Directory(_outDir).createSync(recursive: true);
    File('$_outDir/$fileName').writeAsBytesSync(flBytes!.buffer.asUint8List());

    final refImg = await _decodeFileImage('$_refPngDir/$fileName');
    if (refImg != null) {
      const gap = 22.0; // 8 dp * 2.75x
      final totalW = refImg.width + gap + flImg.width;
      final totalH = refImg.height > flImg.height
          ? refImg.height.toDouble()
          : flImg.height.toDouble();
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawRect(
        Rect.fromLTWH(0, 0, totalW, totalH),
        Paint()..color = const Color(0xFF222224),
      );
      canvas.drawImage(refImg, Offset.zero, Paint());
      canvas.drawImage(flImg, Offset(refImg.width + gap, 0), Paint());
      final pic = recorder.endRecording();
      final composed = await pic.toImage(totalW.round(), totalH.round());
      final bytes = await composed.toByteData(format: ui.ImageByteFormat.png);
      Directory(_compareDir).createSync(recursive: true);
      File('$_compareDir/$fileName')
          .writeAsBytesSync(bytes!.buffer.asUint8List());
      composed.dispose();
      pic.dispose();
      refImg.dispose();
    }
    flImg.dispose();
  });
}

Future<void> _saveMotionComparison(
  WidgetTester tester,
  String name,
  List<ui.Image> flFrames,
  List<int> timesMs,
) async {
  await tester.runAsync(() async {
    const fw = 196.0;
    const fh = 426.0;
    const pad = 6.0;
    final stripW = pad + flFrames.length * (fw + pad);
    const labelH = 22.0;
    final flRowH = labelH + fh + pad;

    final refStrip = await _decodeFileImage(
      '$_refMotionDir/${name}_filmstrip.png',
    );
    final refH = refStrip?.height.toDouble() ?? 0.0;
    final totalW = refStrip != null && refStrip.width > stripW
        ? refStrip.width.toDouble()
        : stripW;
    final totalH = refH + flRowH + (refStrip != null ? 8.0 : 0.0);

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, totalW, totalH),
      Paint()..color = const Color(0xFF222224),
    );
    var yOff = 0.0;
    if (refStrip != null) {
      canvas.drawImage(refStrip, Offset.zero, Paint());
      yOff = refH + 8.0;
    }

    for (var i = 0; i < flFrames.length; i++) {
      final x = pad + i * (fw + pad);
      final tp = TextPainter(
        text: TextSpan(
          text: '${timesMs[i]} ms (Flutter)',
          style: const TextStyle(
            fontFamily: 'Geist',
            color: Color(0xFFFFFFFF),
            fontSize: 12,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x, yOff + 2));
      tp.dispose();

      final src = Rect.fromLTWH(
        0,
        0,
        flFrames[i].width.toDouble(),
        flFrames[i].height.toDouble(),
      );
      final dst = Rect.fromLTWH(x, yOff + labelH, fw, fh);
      canvas.drawImageRect(flFrames[i], src, dst, Paint());
      flFrames[i].dispose();
    }

    final pic = recorder.endRecording();
    final composed = await pic.toImage(totalW.round(), totalH.round());
    final bytes = await composed.toByteData(format: ui.ImageByteFormat.png);
    Directory(_compareMotionDir).createSync(recursive: true);
    File('$_compareMotionDir/$name.png')
        .writeAsBytesSync(bytes!.buffer.asUint8List());
    composed.dispose();
    pic.dispose();
    refStrip?.dispose();
  });
}

void main() {
  setUpAll(() async {
    if (!_exportEnabled) return;
    await _loadBundledFonts();
  });

  testWidgets(
    'Export all 28 Flutter screens, side-by-side comparisons, and motion filmstrip comparisons',
    skip: !_exportEnabled,
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      final prevDisableShadows = debugDisableShadows;
      debugDisableShadows = false;
      addTearDown(() => debugDisableShadows = prevDisableShadows);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final vocab = Vocabulary.parseJson(
        File('assets/data/vocabulary.json').readAsStringSync(),
      );
      final suggester = KeywordCategorySuggester(vocab);

      for (final mode in [KAppearanceMode.dark, KAppearanceMode.light]) {
        final s = mode.storageKey;
        final theme = mode == KAppearanceMode.dark
            ? KoshyaTheme.dark
            : KoshyaTheme.light;

        // 00_splash, 01_onboarding, 02_profile
        final introKey = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: introKey,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: theme,
              home: KEffectsScope(
                config: const KEffectsConfig(ambientDrift: false),
                child: SplashScreen(onDone: () {}),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 950));
        await _savePngAndCompare(tester, introKey, '${s}_00_splash.png');

        await tester.pumpWidget(
          RepaintBoundary(
            key: introKey,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: theme,
              home: KEffectsScope(
                config: const KEffectsConfig(ambientDrift: false),
                child: OnboardingScreen(onDone: () {}),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await _savePngAndCompare(tester, introKey, '${s}_01_onboarding.png');

        await tester.pumpWidget(
          RepaintBoundary(
            key: introKey,
            child: ProviderScope(
              key: UniqueKey(),
              overrides: [
                initialProfileNameProvider.overrideWithValue('Aarav'),
              ],
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: theme,
                home: KEffectsScope(
                  config: const KEffectsConfig(ambientDrift: false),
                  child: ProfileScreen(onDone: () {}),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await _savePngAndCompare(tester, introKey, '${s}_02_profile.png');

        Future<void> pumpApp(
          KoshyaRepositories repos,
          GlobalKey key, {
          bool figmaMode = true,
        }) async {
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
                  initialAppearanceProvider.overrideWithValue(mode),
                  appearanceRepositoryProvider.overrideWithValue(
                    InMemoryAppearanceRepository(initial: mode),
                  ),
                  accountRepositoryProvider.overrideWithValue(repos.accounts),
                  categoryRepositoryProvider.overrideWithValue(
                    repos.categories,
                  ),
                  transactionRepositoryProvider.overrideWithValue(
                    repos.transactions,
                  ),
                  keywordHintRepositoryProvider.overrideWithValue(
                    repos.keywordHints,
                  ),
                  categorySuggesterProvider.overrideWith(
                    (_) async => suggester,
                  ),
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
            ),
          );
          await tester.pumpAndSettle();
        }

        final figma = await buildFigmaReferenceRepositories(
          clock: _pinnedClock,
        );
        final key = GlobalKey();
        await pumpApp(figma, key);
        await _savePngAndCompare(tester, key, '${s}_03_home.png');

        // Motion filmstrips (dark only, matching capture_motion.cjs).
        if (mode == KAppearanceMode.dark) {
          const times = [0, 40, 80, 120, 160, 200, 260, 320, 400, 500, 600];
          Future<void> recordFilm(
            String name,
            Future<void> Function() trigger,
          ) async {
            final imgs = <ui.Image>[];
            await trigger();
            var prev = 0;
            for (final t in times) {
              await tester.pump(Duration(milliseconds: t - prev));
              prev = t;
              imgs.add(await _captureBoundary(tester, key, pixelRatio: 0.5));
            }
            await tester.pumpAndSettle();
            await _saveMotionComparison(tester, name, imgs, times);
          }

          await recordFilm(
            'tab_home_to_activity',
            () => tester.tap(
              find.descendant(
                of: find.byType(KFloatingTabBar),
                matching: find.bySemanticsLabel('Activity'),
              ),
            ),
          );
          await recordFilm(
            'tab_activity_to_home',
            () => tester.tap(
              find.descendant(
                of: find.byType(KFloatingTabBar),
                matching: find.bySemanticsLabel('Home'),
              ),
            ),
          );
          await recordFilm(
            'sheet_open',
            () => tester.tap(find.bySemanticsLabel('Add transaction')),
          );
          await recordFilm(
            'sheet_close',
            () => tester.tap(find.bySemanticsLabel('Close')),
          );
        }

        // 10_review
        await tester.tap(find.text('2 to review'));
        await tester.pumpAndSettle();
        await _savePngAndCompare(tester, key, '${s}_10_review.png');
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
        await _savePngAndCompare(tester, key, '${s}_04_activity.png');

        // 09_detail
        await tester.tap(find.text('Blue Tokai Coffee'));
        await tester.pumpAndSettle();
        await _savePngAndCompare(tester, key, '${s}_09_detail.png');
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
        await _savePngAndCompare(tester, key, '${s}_05_insights.png');

        // 06_more
        await tester.tap(
          find.descendant(
            of: find.byType(KFloatingTabBar),
            matching: find.bySemanticsLabel('More'),
          ),
        );
        await tester.pumpAndSettle();
        await _savePngAndCompare(tester, key, '${s}_06_more.png');

        // 11_categories
        await tester.tap(find.text('Categories'));
        await tester.pumpAndSettle();
        await _savePngAndCompare(tester, key, '${s}_11_categories.png');
        await tester.tap(find.bySemanticsLabel('Back'));
        await tester.pumpAndSettle();

        // 07_add_sheet_B, C, 08_amount
        await tester.tap(find.bySemanticsLabel('Add transaction'));
        await tester.pumpAndSettle();
        await _savePngAndCompare(tester, key, '${s}_07_add_sheet_B.png');

        await tester.enterText(find.byType(TextField), 'Paid someone');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump(const Duration(milliseconds: 220));
        await tester.pumpAndSettle();
        await _savePngAndCompare(tester, key, '${s}_07_add_sheet_C.png');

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
        await _savePngAndCompare(tester, key, '${s}_08_add_sheet_amount.png');

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await figma.dispose();

        // 07_add_sheet_A
        final fresh = await buildFreshInstallRepositories(clock: _pinnedClock);
        final freshKey = GlobalKey();
        await pumpApp(fresh, freshKey, figmaMode: false);
        await tester.tap(
          find.descendant(
            of: find.byType(KFloatingTabBar),
            matching: find.bySemanticsLabel('More'),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel('Add transaction'));
        await tester.pumpAndSettle();
        await _savePngAndCompare(tester, freshKey, '${s}_07_add_sheet_A.png');
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await fresh.dispose();
      }
    },
  );
}
