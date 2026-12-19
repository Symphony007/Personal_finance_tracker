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
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/suggester/suggester.dart';
import 'package:koshya/features/transactions/category_picker_sheets.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

const bool _exportEnabled = bool.fromEnvironment('EXPORT_SCREENSHOTS');
const String _outDir = 'docs/design_reference/flutter_screens';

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
    'Export dark and light PNG screenshots at 393x852 @ 2.75x',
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
        final suffix = mode.storageKey;

        Future<void> pumpApp(KoshyaRepositories repos, GlobalKey key) async {
          await tester.pumpWidget(
            RepaintBoundary(
              key: key,
              child: ProviderScope(
                overrides: [
                  kEffectsProvider.overrideWith(
                    StaticAmbientEffectsController.new,
                  ),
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

        // Lived-in: Activity, More, TabBar, Add State B, Add State C, Category Picker
        final livedIn = await buildLivedInRepositories();
        final livedKey = GlobalKey();
        await pumpApp(livedIn, livedKey);

        // Activity
        await tester.tap(
          find.descendant(
            of: find.byType(KFloatingTabBar),
            matching: find.bySemanticsLabel('Activity'),
          ),
        );
        await tester.pumpAndSettle();
        await _savePng(tester, livedKey, 'activity_$suffix.png');

        // TabBar standalone crop capture via RepaintBoundary around full view
        await tester.tap(
          find.descendant(
            of: find.byType(KFloatingTabBar),
            matching: find.bySemanticsLabel('More'),
          ),
        );
        await tester.pumpAndSettle();
        await _savePng(tester, livedKey, 'more_$suffix.png');

        // Standalone TabBar shot on themed canvas + ambient glow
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
        await _savePng(tester, tabKey, 'tab_bar_$suffix.png');

        // Add sheet State B (lived-in categories, no description)
        await pumpApp(livedIn, livedKey);
        await tester.tap(find.bySemanticsLabel('Add transaction'));
        await tester.pumpAndSettle();
        await _savePng(tester, livedKey, 'add_state_b_$suffix.png');

        // Add sheet State C (vague/matched description triggers suggestion)
        await tester.enterText(find.byType(TextField), 'Dinner with friends');
        await tester.pump(const Duration(milliseconds: 220));
        await tester.pumpAndSettle();
        await _savePng(tester, livedKey, 'add_state_c_$suffix.png');

        // Category picker sheet
        final allChip = find.widgetWithText(KChip, 'All');
        if (allChip.evaluate().isNotEmpty) {
          await tester.ensureVisible(allChip);
          await tester.tap(allChip);
          await tester.pumpAndSettle();
          await _savePng(tester, livedKey, 'category_picker_$suffix.png');
        } else {
          final catKey = GlobalKey();
          final cats = await livedIn.categories.watchCategories().first;
          await tester.pumpWidget(
            RepaintBoundary(
              key: catKey,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: mode == KAppearanceMode.dark
                    ? KoshyaTheme.dark
                    : KoshyaTheme.light,
                home: Builder(
                  builder: (ctx) => Scaffold(
                    body: Center(
                      child: KButton(
                        label: 'Open',
                        onPressed: () => showAllCategoriesPickerSheet(
                          ctx,
                          categories: cats,
                          selectedCategoryId: cats.first.id,
                          kind: CategoryKind.expense,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.tap(find.text('Open'));
          await tester.pumpAndSettle();
          await _savePng(tester, catKey, 'category_picker_$suffix.png');
        }
        await livedIn.dispose();

        // Add sheet State A (fresh install, zero categories)
        final fresh = await buildFreshInstallRepositories();
        final freshKey = GlobalKey();
        await pumpApp(fresh, freshKey);
        await tester.tap(find.bySemanticsLabel('Add transaction'));
        await tester.pumpAndSettle();
        await _savePng(tester, freshKey, 'add_state_a_$suffix.png');
        await fresh.dispose();
      }
    },
  );
}
