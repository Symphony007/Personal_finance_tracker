import 'package:flutter_test/flutter_test.dart';

import 'package:koshya/main.dart';

void main() {
  testWidgets('KoshyaApp renders title smoke test', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const KoshyaApp());

    expect(find.text('Koshya'), findsOneWidget);
  });
}
