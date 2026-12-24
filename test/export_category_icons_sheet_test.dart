import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/theme.dart';
import 'package:koshya/domain/category_presets.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _loadBundledFonts() async {
  final regular = await rootBundle.load('assets/fonts/Geist-Regular.ttf');
  final medium = await rootBundle.load('assets/fonts/Geist-Medium.ttf');
  final semiBold = await rootBundle.load('assets/fonts/Geist-SemiBold.ttf');
  final loader = FontLoader('Geist')
    ..addFont(Future.value(regular))
    ..addFont(Future.value(medium))
    ..addFont(Future.value(semiBold));
  await loader.load();
}

void main() {
  const runExport = bool.fromEnvironment('RUN_ICON_SHEET');

  testWidgets(
    'Exports docs/design_reference/compare/icons.png at real app sizes (dark-only)',
    skip: !runExport,
    (WidgetTester tester) async {
      await _loadBundledFonts();
      tester.view.physicalSize = const Size(920, 2360);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final boundaryKey = GlobalKey();
      const p = KColors.dark;

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: KoshyaTheme.dark,
          home: Scaffold(
            backgroundColor: p.canvas,
            body: RepaintBoundary(
              key: boundaryKey,
              child: Container(
                color: p.canvas,
                padding: const EdgeInsets.all(KSpace.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Custom category icons (dark-only)',
                      style: KText.sectionTitle.copyWith(color: p.ink),
                    ),
                    const SizedBox(height: KSpace.xs),
                    Text(
                      'Real app sizes: 44x44 tile (20 px icon) on canvas and 40x40 tile (18 px icon) on surface. Light mode permanently removed (4c6e499).',
                      style: KText.caption.copyWith(color: p.textSecondary),
                    ),
                    const SizedBox(height: KSpace.lg),
                    for (final preset in kSpentCategoryPresets) ...[
                      Builder(
                        builder: (context) {
                          final hue = categoryHueForNameOrId(
                            categoryName: preset.name,
                            categoryId: preset.iconKey,
                            palette: p,
                          );
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: KSpace.sm,
                            ),
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  color: p.hairline,
                                  width: KStroke.thin,
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: KSize.txTile,
                                  height: KSize.txTile,
                                  decoration: BoxDecoration(
                                    color: hue.withValues(
                                      alpha: KPalette.categoryTileFillAlpha,
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      KRadius.tile,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: KIcon(
                                    preset.iconKey,
                                    size: KGlassMetrics.tileIconSize,
                                    color: hue,
                                  ),
                                ),
                                const SizedBox(width: KSpace.md),
                                Container(
                                  color: p.surface,
                                  padding: const EdgeInsets.all(KSpace.xs),
                                  child: Container(
                                    width: KSize.iconCircle,
                                    height: KSize.iconCircle,
                                    decoration: BoxDecoration(
                                      color: hue.withValues(
                                        alpha: KPalette.categoryTileFillAlpha,
                                      ),
                                      borderRadius: BorderRadius.circular(
                                        KRadius.tile,
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: KIcon(
                                      preset.iconKey,
                                      size: KGlassMetrics.searchIconSize,
                                      color: hue,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: KSpace.lg),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        preset.name,
                                        style: KText.rowTitle.copyWith(
                                          color: p.ink,
                                        ),
                                      ),
                                      Text(
                                        preset.iconKey,
                                        style: KText.caption.copyWith(
                                          color: p.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                KIcon(
                                  preset.iconKey,
                                  size: KGlassMetrics.tileIconSize,
                                  color: p.ink,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      // Allow Image.asset PNG decoding to complete.
      await tester.runAsync(() async {
        final ctx = tester.element(find.byType(Scaffold));
        for (final preset in kSpentCategoryPresets) {
          await precacheImage(
            AssetImage('assets/category_icons/${preset.iconKey}.png'),
            ctx,
          );
        }
      });
      await tester.pumpAndSettle();

      final boundary =
          boundaryKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final image = await tester.runAsync(
        () => boundary.toImage(pixelRatio: 2.0),
      );
      final byteData = await tester.runAsync(
        () => image!.toByteData(format: ui.ImageByteFormat.png),
      );
      final outFile = File('docs/design_reference/compare/icons.png');
      outFile.parent.createSync(recursive: true);
      outFile.writeAsBytesSync(byteData!.buffer.asUint8List());
      image!.dispose();
      expect(outFile.existsSync(), isTrue);
    },
  );
}
