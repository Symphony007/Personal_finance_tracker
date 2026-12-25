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
    'Exports docs/design_reference/compare/icons.png showing all 15 in rows, picker, and selected states',
    skip: !runExport,
    (WidgetTester tester) async {
      await _loadBundledFonts();
      tester.view.physicalSize = const Size(1240, 2900);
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
                      'Circular glass monochrome category icons',
                      style: KText.sectionTitle.copyWith(color: p.ink),
                    ),
                    const SizedBox(height: KSpace.xs),
                    Text(
                      'Columns: Row (44 dp circle, 28 dp icon) · Picker (40 dp circle) · Selected row (ring + check) · Selected icon grid (48 dp circle, ring + check)',
                      style: KText.caption.copyWith(color: p.textSecondary),
                    ),
                    const SizedBox(height: KSpace.lg),
                    for (final preset in kSpentCategoryPresets)
                      Container(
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
                            // Row state (44 dp circle, 28 dp white icon)
                            KCategoryTile(
                              iconName: preset.iconKey,
                              size: KSize.txTile,
                            ),
                            const SizedBox(width: KSpace.lg),
                            // Picker state (40 dp circle on surface backdrop)
                            Container(
                              color: p.surface,
                              padding: const EdgeInsets.all(KSpace.xs),
                              child: KCategoryTile(
                                iconName: preset.iconKey,
                                size: KSize.iconCircle,
                              ),
                            ),
                            const SizedBox(width: KSpace.lg),
                            // Selected row state (40 dp ring + trailing check)
                            KCategoryTile(
                              iconName: preset.iconKey,
                              size: KSize.iconCircle,
                              selected: true,
                            ),
                            const SizedBox(width: KSpace.xs),
                            KIcon('check', size: KSpace.lg, color: p.ink),
                            const SizedBox(width: KSpace.lg),
                            // Selected icon grid state (48 dp ring + check badge)
                            KCategoryTile(
                              iconName: preset.iconKey,
                              size: KSize.touchMin,
                              selected: true,
                              showCheckBadge: true,
                            ),
                            const SizedBox(width: KSpace.lg),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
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
                          ],
                        ),
                      ),
                    const SizedBox(height: KSpace.lg),
                    Text(
                      'States & vector weight parity',
                      style: KText.dateHeader.copyWith(color: p.textSecondary),
                    ),
                    const SizedBox(height: KSpace.sm),
                    Row(
                      children: [
                        const KCategoryTile(
                          iconName: 'tag',
                          size: KSize.txTile,
                          isMuted: true,
                        ),
                        const SizedBox(width: KSpace.sm),
                        Text(
                          'Needs category (muted)',
                          style: KText.secondary.copyWith(
                            color: p.textSecondary,
                          ),
                        ),
                        const SizedBox(width: KSpace.xl),
                        for (final vec in ['plane', 'gift', 'repeat', 'swap'])
                          Padding(
                            padding: const EdgeInsets.only(right: KSpace.sm),
                            child: KCategoryTile(
                              iconName: vec,
                              size: KSize.txTile,
                            ),
                          ),
                        Text(
                          'Design vectors',
                          style: KText.secondary.copyWith(
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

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
