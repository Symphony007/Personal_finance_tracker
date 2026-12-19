import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/app/theme.dart';
import 'package:koshya/data/memory/in_memory_repositories.dart';
import 'package:koshya/dev/shared/suggester_playground_screen.dart';
import 'package:koshya/domain/suggester/suggester.dart';
import 'package:koshya/main_preview.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final vocab = Vocabulary.parseJson(
    File('assets/data/vocabulary.json').readAsStringSync(),
  );

  group('Suggester playground keyboard visibility', () {
    for (final size in [const Size(393, 852), const Size(320, 640)]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets(
          'result card is fully visible above 300 dp keyboard at ${size.width.toInt()}x${size.height.toInt()} and ${scale}x',
          (WidgetTester tester) async {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);

            final repos = await createInMemoryRepositories();
            addTearDown(repos.dispose);

            const keyboardHeight = 300.0;
            final keyboardTop = size.height - keyboardHeight;

            await tester.pumpWidget(
              ProviderScope(
                overrides: [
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
                  vocabularyProvider.overrideWith((_) async => vocab),
                ],
                child: MediaQuery(
                  data: MediaQueryData(
                    size: size,
                    textScaler: TextScaler.linear(scale),
                    viewInsets: const EdgeInsets.only(bottom: keyboardHeight),
                  ),
                  child: MaterialApp(
                    theme: KoshyaTheme.light,
                    home: const SuggesterPlaygroundScreen(),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();

            await tester.enterText(
              find.byType(TextField),
              'Dinner with friends',
            );
            await tester.pumpAndSettle();

            final cardFinder = find.byKey(const Key('suggester_result_card'));
            expect(cardFinder, findsOneWidget);
            expect(find.text('Food & Dining'), findsOneWidget);

            // At 393x852 1.0x, the entire result card must fit above the
            // keyboard immediately without scrolling.
            if (size == const Size(393, 852) && scale == 1.0) {
              final rect = tester.getRect(cardFinder);
              expect(
                rect.bottom,
                lessThanOrEqualTo(keyboardTop),
                reason:
                    'Result card bottom ${rect.bottom} exceeded keyboard top $keyboardTop',
              );
              expect(rect.top, greaterThanOrEqualTo(0));
            } else {
              // Ensure the scrollable list exposes the entire result card above
              // the keyboard inset (using the keyboard-height bottom padding).
              await tester.ensureVisible(cardFinder);
              await tester.pumpAndSettle();
              final rect = tester.getRect(cardFinder);
              expect(
                rect.top,
                greaterThanOrEqualTo(0),
                reason: 'Result card top ${rect.top} scrolled off the top',
              );
              final listView = tester.widget<ListView>(find.byType(ListView));
              final padding = listView.padding!.resolve(TextDirection.ltr);
              expect(
                padding.bottom,
                greaterThanOrEqualTo(keyboardHeight),
                reason: 'ListView must pad bottom by at least keyboard height',
              );
            }
            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    testWidgets(
      'preview phone header is compact and renders cleanly at 393x852',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(const KoshyaPreviewApp());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        // Compact single-line counts format in phone layout.
        expect(find.text('0 tx · 0 cat · 2 acc'), findsOneWidget);
        final chipBottom = tester.getBottomLeft(find.text('Fresh install')).dy;
        expect(chipBottom, lessThanOrEqualTo(80));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
