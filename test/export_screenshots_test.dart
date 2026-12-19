import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/navigation_state.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/app/theme.dart';
import 'package:koshya/data/memory/demo_data.dart';
import 'package:koshya/data/memory/in_memory_appearance_repository.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/appearance.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/suggester/suggester.dart';
import 'package:koshya/features/transactions/category_picker_sheets.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

const bool _exportEnabled = bool.fromEnvironment('EXPORT_SCREENSHOTS');
const String _outDir = 'docs/design_reference/flutter_screens';

final Clock _pinnedClock = FixedClock(
  utcNow: DateTime.utc(2026, 11, 14, 12, 0),
  today: LocalDate(2026, 11, 14),
);

Future<void> _loadBundledFonts() async {
  Future<ByteData> readFont(String path) async {
    final bytes = await File(path).readAsBytes();
    return ByteData.sublistView(bytes);
  }

  final geist = FontLoader('Geist')
    ..addFont(readFont('assets/fonts/Geist-Regular.ttf'))
    ..addFont(readFont('assets/fonts/Geist-Medium.ttf'))
    ..addFont(readFont('assets/fonts/Geist-SemiBold.ttf'));
  await geist.load();

  final serif = FontLoader('InstrumentSerif')
    ..addFont(readFont('assets/fonts/InstrumentSerif-Regular.ttf'));
  await serif.load();

  Future<ByteData> readPackageFont(String assetKey) =>
      rootBundle.load(assetKey);

  final lucide300 = FontLoader('packages/lucide_icons_flutter/Lucide300')
    ..addFont(
      readPackageFont(
        'packages/lucide_icons_flutter/assets/build_font/LucideVariable-w300.ttf',
      ),
    );
  await lucide300.load();

  final lucide400 = FontLoader('packages/lucide_icons_flutter/Lucide400')
    ..addFont(
      readPackageFont(
        'packages/lucide_icons_flutter/assets/build_font/LucideVariable-w400.ttf',
      ),
    );
  await lucide400.load();
}

Future<void> _savePng(
  WidgetTester tester,
  GlobalKey boundaryKey,
  String fileName,
) async {
  await tester.runAsync(() async {
    final boundary =
        boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2.75);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final dir = Directory(_outDir);
    if (!dir.existsSync()) dir.createSync(recursive: true);
    File('${dir.path}/$fileName')
        .writeAsBytesSync(byteData!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(() async {
    if (!_exportEnabled) return;
    await _loadBundledFonts();
  });

  testWidgets(
    'Export dark and light PNG screenshots matching render/png filenames at 393x852 @ 2.75x',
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

        Future<void> pumpApp(KoshyaRepositories repos, GlobalKey key) async {
          await tester.pumpWidget(
            RepaintBoundary(
              key: key,
              child: ProviderScope(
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
                ],
                child: const KoshyaApp(),
              ),
            ),
          );
          await tester.pumpAndSettle();
        }

        // Figma reference dataset: Activity, More, Add B, Add C, Add Amount, Category Picker
        final figma = await buildFigmaReferenceRepositories(
          clock: _pinnedClock,
        );
        final figmaKey = GlobalKey();
        await pumpApp(figma, figmaKey);

        // 04_activity
        await tester.tap(
          find.descendant(
            of: find.byType(KFloatingTabBar),
            matching: find.bySemanticsLabel('Activity'),
          ),
        );
        await tester.pumpAndSettle();
        await _savePng(tester, figmaKey, '${s}_04_activity.png');

        // 06_more
        await tester.tap(
          find.descendant(
            of: find.byType(KFloatingTabBar),
            matching: find.bySemanticsLabel('More'),
          ),
        );
        await tester.pumpAndSettle();
        await _savePng(tester, figmaKey, '${s}_06_more.png');

        // 07_add_sheet_B (saved categories, no note)
        await tester.tap(find.bySemanticsLabel('Add transaction'));
        await tester.pumpAndSettle();
        await _savePng(tester, figmaKey, '${s}_07_add_sheet_B.png');

        // 07_add_sheet_C ("Paid someone" -> Needs category dashed chip + helper)
        await tester.enterText(find.byType(TextField), 'Paid someone');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump(const Duration(milliseconds: 220));
        await tester.pumpAndSettle();
        await _savePng(tester, figmaKey, '${s}_07_add_sheet_C.png');

        // 08_add_sheet_amount ("450" entered, active Save)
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
        await _savePng(tester, figmaKey, '${s}_08_add_sheet_amount.png');

        // Category picker sheet (opened cleanly over the real More screen)
        final cats = await tester.runAsync(
          () => figma.categories.watchCategories().first,
        );
        Navigator.of(tester.element(find.byType(KFloatingTabBar))).pop();
        await tester.pumpAndSettle();
        final hostContext = tester.element(find.byType(KFloatingTabBar));
        showAllCategoriesPickerSheet(
          hostContext,
          categories: cats ?? const [],
          selectedCategoryId: cats?.firstOrNull?.id,
          kind: CategoryKind.expense,
        );
        await tester.pumpAndSettle();
        await _savePng(tester, figmaKey, 'category_picker_$s.png');
        Navigator.of(hostContext, rootNavigator: true).pop();
        await tester.pumpAndSettle();

        // Standalone TabBar capture
        final tabKey = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: tabKey,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: mode == KAppearanceMode.dark
                  ? KoshyaTheme.dark
                  : KoshyaTheme.light,
              home: Scaffold(
                body: KEffectsScope(
                  config: const KEffectsConfig(ambientDrift: false),
                  child: KAmbientGlow(
                    paused: true,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: KFloatingTabBar(
                        selectedTab: KoshyaTab.activity,
                        onSelectTab: (_) {},
                        onAddPressed: () {},
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await _savePng(tester, tabKey, 'tab_bar_$s.png');

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await figma.dispose();

        // 07_add_sheet_A (fresh install, zero categories)
        final fresh = await buildFreshInstallRepositories(clock: _pinnedClock);
        final freshKey = GlobalKey();
        await pumpApp(fresh, freshKey);
        await tester.tap(
          find.descendant(
            of: find.byType(KFloatingTabBar),
            matching: find.bySemanticsLabel('More'),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel('Add transaction'));
        await tester.pumpAndSettle();
        await _savePng(tester, freshKey, '${s}_07_add_sheet_A.png');
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await fresh.dispose();
      }
    },
  );
}
