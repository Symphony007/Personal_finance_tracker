import 'package:flutter_test/flutter_test.dart';

import 'package:koshya/app/app.dart';

void main() {
  testWidgets('KoshyaApp opens Design system gallery in debug/test mode', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const KoshyaApp());

    expect(find.text('Koshya'), findsOneWidget);
    expect(find.text('Design system gallery'), findsOneWidget);

    await tester.tap(find.text('Design system gallery'));
    await tester.pumpAndSettle();

    expect(find.text('Design system'), findsOneWidget);
    expect(find.text('Colour tokens'), findsOneWidget);
  });
}
