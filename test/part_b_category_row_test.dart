import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/drift/database_safety.dart';
import 'package:koshya/data/drift/drift_repositories.dart';
import 'package:koshya/data/memory/in_memory_repositories.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/id_generator.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/domain/suggester/suggester.dart';
import 'package:koshya/features/transactions/add_transaction_logic.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:koshya/ui/effects/k_effects.dart';

import 'test_helpers.dart';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

class _TestKeyStore implements DatabaseKeyStore {
  String? _key;

  @override
  Future<String?> readKey() async => _key;

  @override
  Future<void> writeKey(String hexKey) async {
    _key = hexKey;
  }
}

class _StubSuggester implements CategorySuggester {
  _StubSuggester(this.onSuggest);

  final CategorySuggestion Function(String description, CategoryKind kind)
  onSuggest;

  @override
  CategorySuggestion suggest({
    required String description,
    required CategoryKind kind,
    required List<Category> categories,
    required List<KeywordHint> hints,
  }) => onSuggest(description, kind);

  @override
  Category? findExistingMatch({
    required String name,
    required CategoryKind kind,
    required List<Category> categories,
  }) => null;
}

Future<Widget> _buildApp({
  required KoshyaRepositories repos,
  required CategorySuggester suggester,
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
      categorySuggesterProvider.overrideWith((_) async => suggester),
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

bool _isChipSelected(WidgetTester tester, Finder chipFinder) {
  final data = tester.getSemantics(chipFinder).getSemanticsData();
  return data.flagsCollection.isSelected == ui.Tristate.isTrue;
}

void main() {
  final vocab = Vocabulary.parseJson(
    File('assets/data/vocabulary.json').readAsStringSync(),
  );
  final fixedClock = FixedClock(
    utcNow: DateTime.utc(2026, 12, 19, 10, 0),
    today: LocalDate(2026, 12, 19),
  );

  group('Part B: Category row logic & rules', () {
    test('preselects only when isClear and manual choice locks auto-changes', () async {
      final repos = await createInMemoryRepositories(clock: fixedClock);
      addTearDown(repos.dispose);
      final accounts = await repos.accounts.ensureDefaults();
      final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);

      final seed1 = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(200),
          occurredOn: fixedClock.today(),
          accountId: cash.id,
          note: 'Lunch',
        ),
        newCategory: const NewCategoryInput(
          name: 'Food & Dining',
          iconKey: 'utensils',
        ),
      );
      final foodCat = (seed1 as SaveTransactionSuccess).resolvedCategory!;

      final seed2 = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(50),
          occurredOn: fixedClock.today(),
          accountId: cash.id,
          note: 'Cab',
        ),
        newCategory: const NewCategoryInput(name: 'Transport', iconKey: 'car'),
      );
      final transCat = (seed2 as SaveTransactionSuccess).resolvedCategory!;

      final logic = AddTransactionLogic(
        transactionRepository: repos.transactions,
        clock: fixedClock,
        initialAccounts: accounts,
      );

      // Unclear suggestion must NOT preselect.
      logic.applySuggestion(
        suggestion: ExistingCategorySuggestion(
          categoryId: foodCat.id,
          confidence: 0.45,
          reason: 'Ambiguous',
          isClear: false,
        ),
        categories: [foodCat, transCat],
      );
      expect(logic.state.selectedCategory, const NoCategorySelected());
      expect(logic.state.autoPreselectedCategoryId, isNull);

      // Clear suggestion DOES preselect and records autoPreselectedCategoryId.
      logic.applySuggestion(
        suggestion: ExistingCategorySuggestion(
          categoryId: foodCat.id,
          confidence: 0.90,
          reason: 'Clear match',
          isClear: true,
        ),
        categories: [foodCat, transCat],
      );
      expect(
        logic.state.selectedCategory,
        isA<ExistingCategorySelected>().having(
          (s) => s.categoryId,
          'categoryId',
          foodCat.id,
        ),
      );
      expect(logic.state.autoPreselectedCategoryId, foodCat.id);
      expect(logic.state.rejectedCategoryIdForSave, isNull);

      // User changes selection to Transport -> locks auto-changes and flags rejection.
      logic.selectExistingCategory(transCat);
      expect(logic.state.userLockedCategory, isTrue);
      expect(logic.state.rejectedCategoryIdForSave, foodCat.id);

      // Later auto-suggestion must NOT change user's selection.
      logic.applySuggestion(
        suggestion: ExistingCategorySuggestion(
          categoryId: foodCat.id,
          confidence: 0.95,
          reason: 'Strong match',
          isClear: true,
        ),
        categories: [foodCat, transCat],
      );
      expect(
        (logic.state.selectedCategory as ExistingCategorySelected).categoryId,
        transCat.id,
      );
    });

    test('rejectedCategoryId is passed when preselected category is cleared to Needs category', () async {
      final repos = await createInMemoryRepositories(clock: fixedClock);
      addTearDown(repos.dispose);
      final accounts = await repos.accounts.ensureDefaults();
      final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);

      late Category snacksCat;
      for (var i = 0; i < 3; i++) {
        final res = await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(20),
            occurredOn: fixedClock.today(),
            accountId: cash.id,
            note: 'Evening chai',
          ),
          newCategory: const NewCategoryInput(
            name: 'Snacks',
            iconKey: 'coffee',
          ),
        );
        snacksCat = (res as SaveTransactionSuccess).resolvedCategory!;
      }

      final logic = AddTransactionLogic(
        transactionRepository: repos.transactions,
        clock: fixedClock,
        initialAccounts: accounts,
      );
      logic.pressKey(AmountKeypadKey.digit(3));
      logic.pressKey(AmountKeypadKey.digit(0));
      logic.setNote('Evening chai');
      logic.applySuggestion(
        suggestion: ExistingCategorySuggestion(
          categoryId: snacksCat.id,
          confidence: 0.85,
          reason: 'Learned',
          isClear: true,
        ),
        categories: [snacksCat],
      );

      // Clear selection to Needs category -> rejectedCategoryId still points to Snacks!
      logic.clearCategorySelection();
      expect(logic.state.selectedCategory, const NoCategorySelected());
      expect(logic.state.rejectedCategoryIdForSave, snacksCat.id);

      final result = await logic.save();
      expect(result, isA<SaveTransactionSuccess>());
      final saved = (result as SaveTransactionSuccess).transaction;
      expect(saved.categoryId, isNull);

      final hints = await repos.keywordHints.getHintsForTokens(['chai']);
      expect(
        hints.singleWhere((h) => h.categoryId == snacksCat.id).hits,
        2, // Decremented from 3 -> 2 even though saved as Needs category!
      );
    });

    test('kind switch clears category of the other kind', () async {
      final repos = await createInMemoryRepositories(clock: fixedClock);
      addTearDown(repos.dispose);
      final accounts = await repos.accounts.ensureDefaults();
      final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);

      final res = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(100),
          occurredOn: fixedClock.today(),
          accountId: cash.id,
          note: 'Dinner',
        ),
        newCategory: const NewCategoryInput(name: 'Food & Dining'),
      );
      final foodCat = (res as SaveTransactionSuccess).resolvedCategory!;

      final logic = AddTransactionLogic(
        transactionRepository: repos.transactions,
        clock: fixedClock,
        initialAccounts: accounts,
      );
      logic.selectExistingCategory(foodCat);
      expect(logic.state.selectedCategory, isA<ExistingCategorySelected>());

      logic.setKind(AddTransactionKind.received);
      expect(logic.state.selectedCategory, const NoCategorySelected());
      expect(logic.state.autoPreselectedCategoryId, isNull);
    });
  });

  group('Part B: UI flows (in-memory preview path & Drift path)', () {
    testWidgets(
      'empty app State A -> type "dinner with friends" -> State C NewCategorySuggestion -> discard creates nothing -> Save creates atomically -> Undo keeps category -> Activity shows icon/name or single Needs category badge',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repos = await createInMemoryRepositories(clock: fixedClock);
        addTearDown(repos.dispose);
        await repos.accounts.ensureDefaults();
        final suggester = KeywordCategorySuggester(vocab);

        await tester.pumpWidget(
          await _buildApp(
            repos: repos,
            suggester: suggester,
            clock: fixedClock,
          ),
        );
        await tester.pumpAndSettle();

        // 1. Open sheet with empty categories -> State A.
        await tester.tap(find.bySemanticsLabel('Add transaction'));
        await tester.pumpAndSettle();
        expect(
          find.text('Categories appear as you add expenses'),
          findsOneWidget,
        );
        expect(find.text('New'), findsOneWidget);
        expect(find.text('All categories'), findsNothing);

        // 2. Type "dinner with friends" -> wait 150 ms debounce -> State C new suggestion.
        await tester.enterText(find.byType(TextField), 'dinner with friends');
        await tester.pump(KMotion.fastIn);
        await tester.pumpAndSettle();
        expect(find.text('Suggested: Food & Dining'), findsOneWidget);
        expect(
          find.bySemanticsLabel('Edit suggested category name'),
          findsOneWidget,
        );

        // 3. Discard sheet -> zero categories created!
        await tester.tap(find.bySemanticsLabel('Close'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Discard'));
        await tester.pumpAndSettle();
        final catsAfterDiscard = (await tester.runAsync(
          () => repos.categories.watchCategories().first,
        ))!;
        expect(catsAfterDiscard, isEmpty);

        // 4. Open again, type 450 & "dinner with friends", edit suggestion name to "Dining Out", Save!
        await tester.tap(find.bySemanticsLabel('Add transaction'));
        await tester.pumpAndSettle();
        await _tapKeypad(tester, '450');
        await tester.enterText(find.byType(TextField), 'dinner with friends');
        await tester.pump(KMotion.fastIn);
        await tester.pumpAndSettle();
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        final editBtn = find.bySemanticsLabel('Edit suggested category name');
        await tester.ensureVisible(editBtn);
        await tester.pumpAndSettle();
        await tester.tap(editBtn);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.descendant(
            of: find.byType(BottomSheet).last,
            matching: find.byType(TextField),
          ),
          'Dining Out',
        );
        await tester.pump();
        await tester.tap(find.text('Use category'));
        await tester.pumpAndSettle();
        expect(find.text('Suggested: Dining Out'), findsOneWidget);

        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        final catsAfterSave = (await tester.runAsync(
          () => repos.categories.watchCategories().first,
        ))!;
        expect(catsAfterSave, hasLength(1));
        expect(catsAfterSave.single.name, 'Dining Out');

        final txs = (await tester.runAsync(
          () => repos.transactions.watchRecent().first,
        ))!;
        expect(txs, hasLength(1));
        expect(txs.single.categoryId, catsAfterSave.single.id);

        // Undo keeps the created category while soft-deleting the transaction.
        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
        final txsAfterUndo = (await tester.runAsync(
          () => repos.transactions.watchRecent().first,
        ))!;
        final catsAfterUndo = (await tester.runAsync(
          () => repos.categories.watchCategories().first,
        ))!;
        expect(txsAfterUndo, isEmpty);
        expect(catsAfterUndo, hasLength(1));

        // Save one categorised and one uncategorised transaction, then inspect Activity.
        final accounts = (await tester.runAsync(
          () => repos.accounts.ensureDefaults(),
        ))!;
        final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);
        await tester.runAsync(() async {
          await repos.transactions.saveTransaction(
            TransactionDraft(
              type: TransactionType.expense,
              amount: Money.fromRupees(300),
              occurredOn: fixedClock.today(),
              accountId: cash.id,
              categoryId: catsAfterSave.single.id,
              note: 'Biryani night',
            ),
          );
          await repos.transactions.saveTransaction(
            TransactionDraft(
              type: TransactionType.expense,
              amount: Money.fromRupees(90),
              occurredOn: fixedClock.today(),
              accountId: cash.id,
              note: 'Misc cash',
            ),
          );
        });

        await tester.tap(
          find.descendant(
            of: find.byType(KFloatingTabBar),
            matching: find.bySemanticsLabel('Activity'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Today'), findsOneWidget);
        expect(find.text('Biryani night'), findsOneWidget);
        expect(find.text('Dining Out · Cash'), findsOneWidget);
        expect(
          find.byWidgetPredicate((w) => w is KIcon && w.name == 'utensils'),
          findsOneWidget,
        );
        // Exactly ONE "Needs category" badge for the uncategorised row.
        expect(find.text('Needs category'), findsOneWidget);
        expect(find.text('Cash'), findsOneWidget);
      },
    );

    testWidgets(
      'State B shows up to 5 chips + All + + New, duplicate name reuses existing, All picker supports search & None',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repos = await createInMemoryRepositories(clock: fixedClock);
        addTearDown(repos.dispose);
        final accounts = await repos.accounts.ensureDefaults();
        final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);

        // Seed 6 expense categories.
        for (final name in [
          'Food',
          'Groceries',
          'Transport',
          'Bills',
          'Health',
          'Travel',
        ]) {
          await repos.transactions.saveTransaction(
            TransactionDraft(
              type: TransactionType.expense,
              amount: Money.fromRupees(100),
              occurredOn: fixedClock.today(),
              accountId: cash.id,
              note: 'Seed $name',
            ),
            newCategory: NewCategoryInput(name: name),
          );
        }

        final suggester = KeywordCategorySuggester(vocab);
        await tester.pumpWidget(
          await _buildApp(
            repos: repos,
            suggester: suggester,
            clock: fixedClock,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel('Add transaction'));
        await tester.pumpAndSettle();

        // State B: All categories & New are shown; 5 quick chips (alphabetical tie-break -> 6th 'Travel' tucked into All categories).
        expect(find.text('All categories'), findsOneWidget);
        expect(find.text('New'), findsOneWidget);
        expect(find.text('Bills'), findsOneWidget);
        expect(find.text('Food'), findsOneWidget);
        expect(find.text('Travel'), findsNothing);

        // Tap New and enter alias "Food & Dining" -> reuses existing "Food"!
        final newChip = find.text('New');
        await tester.ensureVisible(newChip);
        await tester.pumpAndSettle();
        await tester.tap(newChip);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.descendant(
            of: find.byType(BottomSheet).last,
            matching: find.byType(TextField),
          ),
          'Food & Dining',
        );
        await tester.pump();
        expect(find.text("Using existing 'Food'"), findsWidgets);
        await tester.tap(find.text('Use existing'));
        await tester.pumpAndSettle();
        expect(find.text("Using existing 'Food'"), findsOneWidget);

        // Tap All categories, search "Travel", select Travel.
        final allChip1 = find.text('All categories');
        await tester.ensureVisible(allChip1);
        await tester.pumpAndSettle();
        await tester.tap(allChip1);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.descendant(
            of: find.byType(BottomSheet).last,
            matching: find.byType(TextField),
          ),
          'trav',
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Travel'));
        await tester.pumpAndSettle();
        expect(find.text('Travel'), findsOneWidget);

        // Open All categories again and select "None (Needs category)".
        final allChip2 = find.text('All categories');
        await tester.ensureVisible(allChip2);
        await tester.pumpAndSettle();
        await tester.tap(allChip2);
        await tester.pumpAndSettle();
        await tester.tap(find.text('None (Needs category)'));
        await tester.pumpAndSettle();
        expect(find.text('CATEGORY'), findsOneWidget);
      },
    );

    testWidgets(
      'unclear suggestion renders unselected via CategorySuggester interface',
      (WidgetTester tester) async {
        final semantics = tester.ensureSemantics();
        try {
          tester.view.physicalSize = const Size(393, 852);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final repos = await createInMemoryRepositories(clock: fixedClock);
          addTearDown(repos.dispose);
          final accounts = await repos.accounts.ensureDefaults();
          final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);
          final res = await repos.transactions.saveTransaction(
            TransactionDraft(
              type: TransactionType.expense,
              amount: Money.fromRupees(50),
              occurredOn: fixedClock.today(),
              accountId: cash.id,
              note: 'Coffee',
            ),
            newCategory: const NewCategoryInput(name: 'Cafe'),
          );
          final cafe = (res as SaveTransactionSuccess).resolvedCategory!;

          final stub = _StubSuggester((description, kind) {
            if (description.contains('maybe')) {
              return ExistingCategorySuggestion(
                categoryId: cafe.id,
                confidence: 0.45,
                reason: 'Uncertain pluggable suggestion',
                isClear: false,
              );
            }
            return const NoSuggestion();
          });

          await tester.pumpWidget(
            await _buildApp(repos: repos, suggester: stub, clock: fixedClock),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.bySemanticsLabel('Add transaction'));
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField), 'maybe coffee');
          await tester.pump(KMotion.fastIn);
          await tester.pumpAndSettle();

          final suggestedFinder = find.bySemanticsLabel('Suggested: Cafe');
          expect(suggestedFinder, findsOneWidget);
          expect(_isChipSelected(tester, suggestedFinder), isFalse);
        } finally {
          semantics.dispose();
        }
      },
    );

    test('empty-app flow against real encrypted Drift (sqlite3mc) creates category atomically only on Save', () async {
      final tempDir = Directory.systemTemp.createTempSync('koshya_part_b_');
      final dbFile = File(p.join(tempDir.path, 'koshya_debug.sqlite'));
      final opened = await openEncryptedKoshyaDatabaseAtFile(
        dbFile: dbFile,
        keyStore: _TestKeyStore(),
        clock: fixedClock,
        idGenerator: SequentialIdGenerator(prefix: 'pb'),
      );
      try {
        final accounts = await opened.repositories.accounts.ensureDefaults();
        final suggester = KeywordCategorySuggester(vocab);
        final logic = AddTransactionLogic(
          transactionRepository: opened.repositories.transactions,
          clock: fixedClock,
          initialAccounts: accounts,
        );

        // Categories start empty.
        expect(
          await opened.repositories.categories.watchCategories().first,
          isEmpty,
        );

        logic.pressKey(AmountKeypadKey.digit(3));
        logic.pressKey(AmountKeypadKey.digit(2));
        logic.pressKey(AmountKeypadKey.digit(0));
        logic.setNote('dinner with friends');

        final suggestion = suggester.suggest(
          description: logic.state.note,
          kind: logic.state.kind.categoryKind!,
          categories: const [],
          hints: const [],
        );
        expect(suggestion, isA<NewCategorySuggestion>());
        logic.applySuggestion(suggestion: suggestion, categories: const []);

        // Still not persisted before Save!
        expect(
          await opened.repositories.categories.watchCategories().first,
          isEmpty,
        );

        final saved = await logic.save();
        expect(saved, isA<SaveTransactionSuccess>());
        final savedSuccess = saved as SaveTransactionSuccess;

        final cats = await opened.repositories.categories
            .watchCategories()
            .first;
        expect(cats, hasLength(1));
        expect(cats.single.name, 'Food & Dining');
        expect(savedSuccess.transaction.categoryId, cats.single.id);
      } finally {
        await opened.database.close();
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      }
    });
  });

  group('Part B responsive matrix (320x640, 360x800, 393x852 x 1.0/1.3/2.0 x keyboard closed/open)', () {
    for (final size in [
      const Size(320, 640),
      const Size(360, 800),
      const Size(393, 852),
    ]) {
      for (final scale in [1.0, 1.3, 2.0]) {
        for (final keyboardOpen in [false, true]) {
          final kbLabel = keyboardOpen ? 'kb open' : 'kb closed';
          testWidgets(
            'State C renders cleanly without overflow, Save pinned, no mid-word wrap at ${size.width.toInt()}x${size.height.toInt()}, ${scale}x, $kbLabel',
            (WidgetTester tester) async {
              tester.view.physicalSize = size;
              tester.view.devicePixelRatio = 1.0;
              addTearDown(tester.view.resetPhysicalSize);
              addTearDown(tester.view.resetDevicePixelRatio);

              final repos = await createInMemoryRepositories(clock: fixedClock);
              addTearDown(repos.dispose);
              final accounts = await repos.accounts.ensureDefaults();
              final cash = accounts.firstWhere(
                (a) => a.kind == AccountKind.cash,
              );
              await repos.transactions.saveTransaction(
                TransactionDraft(
                  type: TransactionType.expense,
                  amount: Money.fromRupees(80),
                  occurredOn: fixedClock.today(),
                  accountId: cash.id,
                  note: 'Tea',
                ),
                newCategory: const NewCategoryInput(name: 'Groceries'),
              );

              final kbHeight = keyboardOpen ? 280.0 : 0.0;
              final suggester = KeywordCategorySuggester(vocab);

              await tester.pumpWidget(
                MediaQuery(
                  data: MediaQueryData(
                    size: size,
                    textScaler: TextScaler.linear(scale),
                    viewInsets: EdgeInsets.only(bottom: kbHeight),
                  ),
                  child: await _buildApp(
                    repos: repos,
                    suggester: suggester,
                    clock: fixedClock,
                  ),
                ),
              );
              await tester.pumpAndSettle();

              await tester.tap(find.bySemanticsLabel('Add transaction'));
              await tester.pumpAndSettle();

              await tester.enterText(
                find.byType(TextField),
                'dinner with friends',
              );
              await tester.pump(KMotion.fastIn);
              await tester.pumpAndSettle();

              expect(tester.takeException(), isNull);

              // Save button must stay pinned and visible above the keyboard!
              final saveRect = tester.getRect(find.text('Save'));
              expect(
                saveRect.bottom,
                lessThanOrEqualTo(size.height - kbHeight),
              );
              expect(saveRect.top, greaterThanOrEqualTo(0));

              // Ensure single-word labels never break mid-word.
              for (final singleWord in [
                'All',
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
                  textDirection: ui.TextDirection.ltr,
                  textScaler: rp.textScaler,
                )..layout(maxWidth: rp.constraints.maxWidth);
                expect(
                  painter.computeLineMetrics().length,
                  lessThanOrEqualTo(1),
                  reason:
                      '"$singleWord" broke mid-word at ${size.width.toInt()}x${size.height.toInt()}, ${scale}x, $kbLabel',
                );
              }
            },
          );
        }
      }
    }
  });
}
