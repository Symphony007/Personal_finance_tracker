import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/drift/database_safety.dart';
import 'package:koshya/data/drift/drift_repositories.dart';
import 'package:koshya/data/memory/in_memory_repositories.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/category_presets.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/id_generator.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/features/transactions/add_transaction_logic.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import 'test_helpers.dart';

class _TestKeyStore implements DatabaseKeyStore {
  String? _key;

  @override
  Future<String?> readKey() async => _key;

  @override
  Future<void> writeKey(String hexKey) async {
    _key = hexKey;
  }
}

Future<Widget> _buildApp({
  required KoshyaRepositories repos,
  Clock? clock,
}) async {
  return ProviderScope(
    overrides: [
      kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
      if (clock != null) clockProvider.overrideWithValue(clock),
      accountRepositoryProvider.overrideWithValue(repos.accounts),
      categoryRepositoryProvider.overrideWithValue(repos.categories),
      transactionRepositoryProvider.overrideWithValue(repos.transactions),
      keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
    ],
    child: const KoshyaApp(),
  );
}

Future<void> _tapKeypad(WidgetTester tester, String digits) async {
  for (var i = 0; i < digits.length; i++) {
    final label = switch (digits[i]) {
      '0' => 'zero',
      '1' => 'one',
      '2' => 'two',
      '3' => 'three',
      '4' => 'four',
      '5' => 'five',
      '6' => 'six',
      '7' => 'seven',
      '8' => 'eight',
      '9' => 'nine',
      '.' => 'decimal point',
      _ => throw ArgumentError('Bad key ${digits[i]}'),
    };
    final finder = find.descendant(
      of: find.byType(KAmountKeypad),
      matching: find.bySemanticsLabel(label),
    );
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await tester.pump();
  }
}

void main() {
  final fixedClock = FixedClock(
    utcNow: DateTime.utc(2026, 12, 24, 10, 0),
    today: LocalDate(2026, 12, 24),
  );

  group(
    'Manual categories & presets (15 Spent + 4 Received, no suggestions)',
    () {
      test('presets list has exact 15 Spent + 4 Received choices, no Other, and deduplicates aliases', () {
        expect(kSpentCategoryPresets, hasLength(15));
        expect(
          kSpentCategoryPresets.any((p) => p.name.toLowerCase() == 'other'),
          isFalse,
        );
        expect(kReceivedCategoryPresets, hasLength(4));
        expect(kReceivedCategoryPresets.map((p) => p.name).toList(), [
          'Salary',
          'Freelance',
          'Pocket Money',
          'Repayment',
        ]);
        expect(
          kReceivedCategoryPresets.any((p) => p.name.toLowerCase() == 'other'),
          isFalse,
        );
        expect(kCustomCategoryIconKeys, hasLength(19));
        expect(kSystemCustomIconKeys, ['self_transfer', 'needs_category']);
        expect(kCustomIconAssetFileMap, {
          'pocket_money': 'pocket money.png',
          'self_transfer': 'self transfer.png',
        });

        final existingShopping = Category(
          id: 'c1',
          kind: CategoryKind.expense,
          name: 'Shopping',
          nameKey: 'shopping',
          createdAt: fixedClock.nowUtc(),
        );
        final remaining = availableSpentPresets([existingShopping]);
        expect(remaining, hasLength(14));
        expect(remaining.any((p) => p.name == 'Shopping & Clothing'), isFalse);

        final existingSalary = Category(
          id: 'r1',
          kind: CategoryKind.income,
          name: 'Salary',
          nameKey: 'salary',
          createdAt: fixedClock.nowUtc(),
        );
        final existingDebtReturn = Category(
          id: 'r2',
          kind: CategoryKind.income,
          name: 'Debt Return',
          nameKey: 'debt return',
          createdAt: fixedClock.nowUtc(),
        );
        final remainingReceived = availableReceivedPresets([
          existingSalary,
          existingDebtReturn,
        ]);
        expect(remainingReceived.map((p) => p.name).toList(), [
          'Freelance',
          'Pocket Money',
        ]);
        expect(
          findDuplicateCategoryForName(
            rawName: 'Repayment',
            kind: CategoryKind.income,
            categories: [existingDebtReturn],
            includeArchived: true,
          )?.id,
          'r2',
        );
        // Icon lookup resolves equivalent existing category without renaming.
        expect(
          iconNameForCategoryKey(null, name: 'Shopping'),
          'shopping_clothing',
        );
        expect(iconNameForCategoryKey(null, name: 'Salary'), 'salary');
        expect(iconNameForCategoryKey(null, name: 'Freelance'), 'freelance');
        expect(
          iconNameForCategoryKey(null, name: 'Pocket Money'),
          'pocket_money',
        );
        expect(iconNameForCategoryKey(null, name: 'Repayment'), 'debt_return');
        // User's own icon choice always wins over category name lookup.
        expect(iconNameForCategoryKey('plane', name: 'Shopping'), 'plane');
        expect(iconNameForCategoryKey('games', name: 'Food & Dining'), 'games');
        // Custom categories default to 'tag'.
        expect(iconNameForCategoryKey(null, name: 'Pet Care'), 'tag');
        // All custom PNG keys including spaced filenames resolve cleanly.
        expect(
          kAllCustomPngIconKeySet.containsAll([
            'salary',
            'freelance',
            'pocket_money',
            'debt_return',
            'self_transfer',
            'needs_category',
          ]),
          isTrue,
        );
      });

      test(
        'typing a note never preselects a category or creates keyword hints',
        () async {
          final repos = await createInMemoryRepositories(clock: fixedClock);
          addTearDown(repos.dispose);
          final accounts = await repos.accounts.ensureDefaults();

          final logic = AddTransactionLogic(
            transactionRepository: repos.transactions,
            clock: fixedClock,
            initialAccounts: accounts,
          );
          logic.pressKey(AmountKeypadKey.digit(4));
          logic.pressKey(AmountKeypadKey.digit(5));
          logic.pressKey(AmountKeypadKey.digit(0));
          logic.setNote('dinner with friends at zomato');

          expect(logic.state.selectedCategory, const NoCategorySelected());
          final saved = await logic.save() as SaveTransactionSuccess;
          expect(saved.transaction.categoryId, isNull);
          expect(await repos.categories.watchCategories().first, isEmpty);
          expect(
            await repos.keywordHints.getHintsForTokens(['dinner']),
            isEmpty,
          );
        },
      );

      test('selecting a Spent preset creates the row only on Save with icon_key (Drift)', () async {
        final tempDir = Directory.systemTemp.createTempSync('koshya_presets_');
        final dbFile = File(p.join(tempDir.path, 'koshya_debug.sqlite'));
        final opened = await openEncryptedKoshyaDatabaseAtFile(
          dbFile: dbFile,
          keyStore: _TestKeyStore(),
          clock: fixedClock,
          idGenerator: SequentialIdGenerator(prefix: 'pr'),
        );
        try {
          final accounts = await opened.repositories.accounts.ensureDefaults();
          final logic = AddTransactionLogic(
            transactionRepository: opened.repositories.transactions,
            clock: fixedClock,
            initialAccounts: accounts,
          );

          final repairs = kSpentCategoryPresets.firstWhere(
            (p) => p.name == 'Repairs & Services',
          );
          logic.pressKey(AmountKeypadKey.digit(6));
          logic.pressKey(AmountKeypadKey.digit(0));
          logic.pressKey(AmountKeypadKey.digit(0));
          logic.setNote('AC servicing');
          logic.selectPresetCategory(repairs, categories: const []);

          // Still nothing created before Save!
          expect(
            await opened.repositories.categories.watchCategories().first,
            isEmpty,
          );

          final res = await logic.save() as SaveTransactionSuccess;
          final cats = await opened.repositories.categories
              .watchCategories()
              .first;
          expect(cats, hasLength(1));
          expect(cats.single.name, 'Repairs & Services');
          expect(cats.single.iconKey, 'repairs_services');
          expect(res.transaction.categoryId, cats.single.id);
          expect(
            await opened.repositories.keywordHints.getHintsForTokens([
              'servicing',
            ]),
            isEmpty,
          );
        } finally {
          await opened.database.close();
          if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
        }
      });

      testWidgets(
        'Add sheet shows no sparkle/suggestions, shows 15 Spent presets only on Spent, creates on Save only, and + New opens icon picker defaulting to tag',
        (WidgetTester tester) async {
          tester.view.physicalSize = const Size(393, 852);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final repos = await createInMemoryRepositories(clock: fixedClock);
          addTearDown(repos.dispose);
          await repos.accounts.ensureDefaults();

          await tester.pumpWidget(
            await _buildApp(repos: repos, clock: fixedClock),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.bySemanticsLabel('Add transaction'));
          await tester.pumpAndSettle();

          // Typing a food note shows NO "Suggested:" chip and NO sparkle icon.
          await tester.enterText(find.byType(TextField), 'dinner with friends');
          await tester.pumpAndSettle();
          expect(find.textContaining('Suggested:'), findsNothing);
          expect(
            find.byWidgetPredicate((w) => w is KIcon && w.name == 'sparkle'),
            findsNothing,
          );

          // Ready-made Spent preset is available, and picking + discarding creates nothing.
          expect(find.text('Food & Dining'), findsOneWidget);
          expect(find.text('All categories'), findsOneWidget);
          await tester.tap(find.text('Food & Dining'));
          await tester.pumpAndSettle();
          await tester.tap(find.bySemanticsLabel('Close'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Discard'));
          await tester.pumpAndSettle();
          expect(
            await tester.runAsync(
              () => repos.categories.watchCategories().first,
            ),
            isEmpty,
          );

          // Open again, verify Received does NOT show Spent presets.
          await tester.tap(find.bySemanticsLabel('Add transaction'));
          await tester.pumpAndSettle();
          final sheet = find.byType(BottomSheet).last;
          await tester.tap(
            find.descendant(of: sheet, matching: find.text('Received')),
          );
          await tester.pumpAndSettle();
          expect(find.text('Food & Dining'), findsNothing);
          expect(find.text('Groceries'), findsNothing);

          // Switch back to Spent, open + New -> defaults to Tag icon, icon picker shows custom first.
          await tester.tap(
            find.descendant(of: sheet, matching: find.text('Spent')),
          );
          await tester.pumpAndSettle();
          await _tapKeypad(tester, '250');
          final newChip = find.text('New');
          await tester.ensureVisible(newChip);
          await tester.pumpAndSettle();
          await tester.tap(newChip);
          await tester.pumpAndSettle();
          expect(find.text('Icon: Tag'), findsOneWidget);

          await tester.tap(find.text('Icon: Tag'));
          await tester.pumpAndSettle();
          expect(find.text('Category icons'), findsOneWidget);
          expect(find.text('More icons'), findsOneWidget);
          await tester.tap(
            find.descendant(
              of: find.byType(BottomSheet).last,
              matching: find.bySemanticsLabel('Games'),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Icon: Games'), findsOneWidget);

          await tester.enterText(
            find.descendant(
              of: find.byType(BottomSheet).last,
              matching: find.byType(TextField),
            ),
            'Board Club',
          );
          await tester.tap(find.text('Use category'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Save'));
          await tester.pumpAndSettle();

          final savedCats = (await tester.runAsync(
            () => repos.categories.watchCategories().first,
          ))!;
          expect(savedCats, hasLength(1));
          expect(savedCats.single.name, 'Board Club');
          expect(savedCats.single.iconKey, 'games');
        },
      );

      testWidgets(
        'All categories hides duplicates of existing aliases and shows Ready-made section',
        (WidgetTester tester) async {
          tester.view.physicalSize = const Size(393, 852);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final repos = await createInMemoryRepositories(clock: fixedClock);
          addTearDown(repos.dispose);
          final accounts = await repos.accounts.ensureDefaults();
          final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);
          await repos.transactions.saveTransaction(
            TransactionDraft(
              type: TransactionType.expense,
              amount: Money.fromRupees(200),
              occurredOn: fixedClock.today(),
              accountId: cash.id,
              note: 'Old bills',
            ),
            newCategory: const NewCategoryInput(name: 'Bills'),
          );

          await tester.pumpWidget(
            await _buildApp(repos: repos, clock: fixedClock),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.bySemanticsLabel('Add transaction'));
          await tester.pumpAndSettle();

          final allChip = find.text('All categories');
          await tester.ensureVisible(allChip);
          await tester.pumpAndSettle();
          await tester.tap(allChip);
          await tester.pumpAndSettle();

          final pickerSheet = find.byType(BottomSheet).last;
          expect(
            find.descendant(of: pickerSheet, matching: find.text('Ready-made')),
            findsOneWidget,
          );
          expect(
            find.descendant(of: pickerSheet, matching: find.text('Bills')),
            findsOneWidget,
          );
          // Duplicate alias "Bills & Utilities" must be hidden!
          expect(
            find.descendant(
              of: pickerSheet,
              matching: find.text('Bills & Utilities'),
            ),
            findsNothing,
          );
        },
      );
    },
  );

  group('Add sheet responsive matrix (no overflow / Save pinned / no mid-word wrap)', () {
    for (final size in [
      const Size(320, 640),
      const Size(360, 800),
      const Size(393, 852),
    ]) {
      for (final scale in [1.0, 1.3, 2.0]) {
        for (final keyboardOpen in [false, true]) {
          final kbLabel = keyboardOpen ? 'kb open' : 'kb closed';
          testWidgets(
            'renders cleanly at ${size.width.toInt()}x${size.height.toInt()}, ${scale}x, $kbLabel',
            (WidgetTester tester) async {
              tester.view.physicalSize = size;
              tester.view.devicePixelRatio = 1.0;
              addTearDown(tester.view.resetPhysicalSize);
              addTearDown(tester.view.resetDevicePixelRatio);

              final repos = await createInMemoryRepositories(clock: fixedClock);
              addTearDown(repos.dispose);
              await repos.accounts.ensureDefaults();

              final kbHeight = keyboardOpen ? 280.0 : 0.0;
              await tester.pumpWidget(
                MediaQuery(
                  data: MediaQueryData(
                    size: size,
                    textScaler: TextScaler.linear(scale),
                    viewInsets: EdgeInsets.only(bottom: kbHeight),
                  ),
                  child: await _buildApp(repos: repos, clock: fixedClock),
                ),
              );
              await tester.pumpAndSettle();

              await tester.tap(find.bySemanticsLabel('Add transaction'));
              await tester.pumpAndSettle();

              expect(tester.takeException(), isNull);
              final saveRect = tester.getRect(find.text('Save'));
              expect(
                saveRect.bottom,
                lessThanOrEqualTo(size.height - kbHeight),
              );
              expect(saveRect.top, greaterThanOrEqualTo(0));

              for (final singleWord in [
                'Save',
                'Cash',
                'UPI',
                'Spent',
                'Received',
              ]) {
                final finder = find.descendant(
                  of: find.byType(BottomSheet),
                  matching: find.text(singleWord),
                );
                if (finder.evaluate().isEmpty) continue;
                final rp = tester.renderObject<RenderParagraph>(finder.first);
                final painter = TextPainter(
                  text: rp.text,
                  textDirection: TextDirection.ltr,
                  textScaler: rp.textScaler,
                )..layout(maxWidth: rp.constraints.maxWidth);
                expect(
                  painter.computeLineMetrics().length,
                  lessThanOrEqualTo(1),
                  reason: '"$singleWord" wrapped mid-word',
                );
              }
            },
          );
        }
      }
    }

    testWidgets(
      'Received presets show Salary/Freelance/Pocket Money/Repayment, never seed, and save only on commit',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repos = await createInMemoryRepositories(clock: fixedClock);
        addTearDown(repos.dispose);
        await repos.accounts.ensureDefaults();

        await tester.pumpWidget(
          await _buildApp(repos: repos, clock: fixedClock),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel('Add transaction'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.text('Received'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Salary'), findsOneWidget);
        expect(find.text('Freelance'), findsOneWidget);
        expect(find.text('Pocket Money'), findsOneWidget);
        expect(find.text('Repayment'), findsOneWidget);

        // Categories table stays empty before Save.
        expect(
          await tester.runAsync(() => repos.categories.watchCategories().first),
          isEmpty,
        );

        // Larger circular glass icons (>= 40 dp circle) inside >= 48 dp chip targets.
        final salaryChip = find.ancestor(
          of: find.text('Salary'),
          matching: find.byType(KChip),
        );
        expect(tester.getSize(salaryChip).height, greaterThanOrEqualTo(48.0));
        final tileFinder = find.descendant(
          of: salaryChip,
          matching: find.byType(KCategoryTile),
        );
        expect(tileFinder, findsOneWidget);
        expect(tester.getSize(tileFinder).width, greaterThanOrEqualTo(40.0));

        // Save with Pocket Money -> creates only Pocket Money (no other seeded rows).
        await _tapKeypad(tester, '500');
        await tester.ensureVisible(find.text('Pocket Money'));
        await tester.tap(find.text('Pocket Money'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        final cats = await tester.runAsync(
          () => repos.categories.watchCategories().first,
        );
        expect(cats, hasLength(1));
        expect(cats!.first.name, 'Pocket Money');
        expect(cats.first.iconKey, 'pocket_money');
        expect(cats.first.kind, CategoryKind.income);
      },
    );

    test('all 6 new category/system PNG assets exist on disk including spaced filenames', () {
      for (final key in [
        'salary',
        'freelance',
        'pocket_money',
        'debt_return',
        'self_transfer',
        'needs_category',
      ]) {
        final fileName = kCustomIconAssetFileMap[key] ?? '$key.png';
        final file = File('assets/category_icons/$fileName');
        expect(
          file.existsSync(),
          isTrue,
          reason: 'Missing asset file: ${file.path}',
        );
      }
    });
  });
}
