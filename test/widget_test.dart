import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/dev_tools.dart';
import 'package:koshya/ui/design_system_gallery_screen.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

void main() {
  testWidgets(
    'KoshyaApp starts on Home and reaches entry-registered Design system from More',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
          ],
          child: KoshyaApp(
            devTools: [
              KoshyaDevTool(
                label: 'Design system gallery',
                routeSegment: 'gallery',
                builder: (_) => const DesignSystemGalleryScreen(),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsAtLeastNWidgets(1));
      expect(
        find.text('No transactions yet. Your first record will appear here.'),
        findsOneWidget,
      );

      await tester.tap(find.bySemanticsLabel('More'));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(find.text('Design system gallery'), findsOneWidget);
      await tester.tap(find.text('Design system gallery'));
      await tester.pumpAndSettle();

      expect(find.text('Design system'), findsOneWidget);
      expect(find.text('Colour tokens'), findsOneWidget);
    },
  );
}
