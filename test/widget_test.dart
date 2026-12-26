import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

void main() {
  testWidgets(
    'KoshyaApp starts on Home and reaches Database health under About',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
          ],
          child: const KoshyaApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsAtLeastNWidgets(1));
      expect(find.text('No transactions yet'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('More'));
      await tester.pumpAndSettle();

      // Dev items and Replay introduction are removed.
      expect(find.text('Developer'), findsNothing);
      expect(find.text('Design system gallery'), findsNothing);
      expect(find.text('Effects'), findsNothing);
      expect(find.text('Showpiece'), findsNothing);
      expect(find.text('Database check'), findsNothing);
      expect(find.text('Replay introduction'), findsNothing);

      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await tester.pumpAndSettle();
      await tester.tap(find.text('About Koshya'));
      await tester.pumpAndSettle();

      expect(find.text('Database health'), findsOneWidget);
    },
  );
}
