import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:koshya/app/app.dart';

void main() {
  testWidgets('KoshyaApp starts on Home and reaches Design system from More', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: KoshyaApp()));
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsAtLeastNWidgets(1));
    expect(
      find.text('No transactions yet. Your first record will appear here.'),
      findsOneWidget,
    );

    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();

    expect(find.text('Design system gallery'), findsOneWidget);
    await tester.tap(find.text('Design system gallery'));
    await tester.pumpAndSettle();

    expect(find.text('Design system'), findsOneWidget);
    expect(find.text('Colour tokens'), findsOneWidget);
  });
}
