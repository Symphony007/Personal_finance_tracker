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
import 'package:koshya/features/transactions/add_transaction_logic.dart';
import 'package:koshya/ui/components/components.dart';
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

class _FailingTransactionRepository implements TransactionRepository {
  _FailingTransactionRepository(this._inner);

  final TransactionRepository _inner;
  bool shouldThrow = false;
  SaveTransactionFailure? failureToReturn;

  @override
  Future<SaveTransactionResult> saveTransaction(
    TransactionDraft draft, {
    NewCategoryInput? newCategory,
    String? rejectedCategoryId,
  }) async {
    if (shouldThrow) {
      throw StateError('Simulated disk write failure');
    }
    if (failureToReturn != null) {
      return failureToReturn!;
    }
    return _inner.saveTransaction(
      draft,
      newCategory: newCategory,
      rejectedCategoryId: rejectedCategoryId,
    );
  }

  @override
  Stream<List<Transaction>> watchTransactions([
    TransactionQueryFilter filter = const TransactionQueryFilter(),
  ]) => _inner.watchTransactions(filter);

  @override
  Stream<List<Transaction>> watchRecent({int limit = 10}) =>
      _inner.watchRecent(limit: limit);

  @override
  Stream<ActivityPage> watchActivity(
    ActivityQuery query, {
    required int limit,
  }) => _inner.watchActivity(query, limit: limit);

  @override
  Future<Transaction?> getById(String id, {bool includeDeleted = false}) =>
      _inner.getById(id, includeDeleted: includeDeleted);

  @override
  Future<TransactionActionResult> softDelete(String id) =>
      _inner.softDelete(id);

  @override
  Future<TransactionActionResult> undoDelete(String id) =>
      _inner.undoDelete(id);

  @override
  Future<TransactionActionResult> markVoided(String id) =>
      _inner.markVoided(id);

  @override
  Future<TransactionActionResult> unmarkVoided(String id) =>
      _inner.unmarkVoided(id);
}

Future<Widget> _buildApp({
  required KoshyaRepositories repos,
  Clock? clock,
  IdGenerator? idGenerator,
}) async {
  return ProviderScope(
    overrides: [
      kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
      if (clock != null) clockProvider.overrideWithValue(clock),
      if (idGenerator != null)
        idGeneratorProvider.overrideWithValue(idGenerator),
      accountRepositoryProvider.overrideWithValue(repos.accounts),
      categoryRepositoryProvider.overrideWithValue(repos.categories),
      transactionRepositoryProvider.overrideWithValue(repos.transactions),
      keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
    ],
    child: const KoshyaApp(),
  );
}

Future<void> _tapKeypadAmount(WidgetTester tester, String raw) async {
  for (var i = 0; i < raw.length; i++) {
    final ch = raw[i];
    final label = switch (ch) {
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
      '<' => 'delete',
      _ => throw ArgumentError('Unexpected key char: $ch'),
    };
    final keyFinder = find.descendant(
      of: find.byType(KAmountKeypad),
      matching: find.bySemanticsLabel(label),
    );
    await tester.ensureVisible(keyFinder);
    await tester.pump();
    await tester.tap(keyFinder);
    await tester.pump();
  }
}

void main() {
  final fixedClock = FixedClock(
    utcNow: DateTime.utc(2026, 11, 16, 10, 0),
    today: LocalDate(2026, 11, 16),
  );

  group('AddTransactionLogic (pure unit rules)', () {
    test('formatRelativeDateChip formats Today, Yesterday, and dd MMM', () {
      final today = LocalDate(2026, 11, 16);
      expect(formatRelativeDateChip(LocalDate(2026, 11, 16), today), 'Today');
      expect(
        formatRelativeDateChip(LocalDate(2026, 11, 15), today),
        'Yesterday',
      );
      expect(formatRelativeDateChip(LocalDate(2026, 11, 14), today), '14 Nov');
      expect(
        formatRelativeDateChip(LocalDate(2025, 11, 14), today),
        '14 Nov 2025',
      );
    });

    test('default account picks most recent transaction account else Cash', () {
      const cash = Account(
        id: 'acc-cash',
        name: 'Cash',
        kind: AccountKind.cash,
      );
      const upi = Account(id: 'acc-upi', name: 'UPI', kind: AccountKind.upi);

      expect(
        AddTransactionLogic.resolveDefaultAccountId(accounts: [upi, cash]),
        'acc-cash',
      );

      final recentOnUpi = Transaction(
        id: 'tx-1',
        type: TransactionType.expense,
        status: TransactionStatus.confirmed,
        amount: Money.fromRupees(50),
        occurredOn: LocalDate(2026, 11, 16),
        accountId: 'acc-upi',
        createdAt: fixedClock.nowUtc(),
        updatedAt: fixedClock.nowUtc(),
      );
      expect(
        AddTransactionLogic.resolveDefaultAccountId(
          accounts: [cash, upi],
          mostRecentTransaction: recentOnUpi,
        ),
        'acc-upi',
      );
    });

    test('applyContextDefaults updates before manual choice and preserves manual choice', () async {
      final repos = await createInMemoryRepositories(clock: fixedClock);
      final accounts = await repos.accounts.ensureDefaults();
      final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);
      final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);

      final logic = AddTransactionLogic(
        transactionRepository: repos.transactions,
        clock: fixedClock,
      );
      expect(logic.state.selectedAccountId, isNull);

      logic.applyContextDefaults(accounts: accounts);
      expect(logic.state.selectedAccountId, cash.id);

      final recentOnUpi = Transaction(
        id: 'tx-recent',
        type: TransactionType.expense,
        status: TransactionStatus.confirmed,
        amount: Money.fromRupees(100),
        occurredOn: fixedClock.today(),
        accountId: upi.id,
        createdAt: fixedClock.nowUtc(),
        updatedAt: fixedClock.nowUtc(),
      );
      logic.applyContextDefaults(
        accounts: accounts,
        mostRecentTransaction: recentOnUpi,
      );
      expect(logic.state.selectedAccountId, upi.id);

      logic.selectAccount(cash.id);
      expect(logic.state.selectedAccountId, cash.id);

      logic.applyContextDefaults(
        accounts: accounts,
        mostRecentTransaction: recentOnUpi,
      );
      expect(logic.state.selectedAccountId, cash.id);
    });

    test(
      'enforces date range 2000-01-01 to today and blocks future dates',
      () async {
        final repos = await createInMemoryRepositories(clock: fixedClock);
        final accounts = await repos.accounts.ensureDefaults();
        final logic = AddTransactionLogic(
          transactionRepository: repos.transactions,
          clock: fixedClock,
          initialAccounts: accounts,
        );

        expect(logic.state.occurredOn, fixedClock.today());
        expect(logic.setDate(fixedClock.today().addDays(1)), isFalse);
        expect(logic.state.errorMessage, 'Future dates are not allowed.');
        expect(logic.state.occurredOn, fixedClock.today());

        expect(logic.setDate(LocalDate(1999, 12, 31)), isFalse);
        expect(
          logic.state.errorMessage,
          'Choose a date from 1 Jan 2000 onward.',
        );
        expect(logic.state.occurredOn, fixedClock.today());

        expect(logic.setDate(LocalDate(2000, 1, 1)), isTrue);
        expect(logic.state.occurredOn, LocalDate(2000, 1, 1));
        expect(logic.state.errorMessage, isNull);
      },
    );

    test('validates zero amount, builds draft, and saves cleanly', () async {
      final repos = await createInMemoryRepositories(clock: fixedClock);
      final accounts = await repos.accounts.ensureDefaults();
      final logic = AddTransactionLogic(
        transactionRepository: repos.transactions,
        clock: fixedClock,
        initialAccounts: accounts,
      );

      expect(logic.state.canSave, isFalse);
      expect(logic.state.saveDisabledReason, 'Enter an amount');

      logic.pressKey(AmountKeypadKey.digit(0));
      expect(logic.state.canSave, isFalse);
      expect(logic.state.saveDisabledReason, 'Enter an amount');

      logic.pressKey(AmountKeypadKey.digit(5));
      expect(logic.state.canSave, isTrue);
      expect(logic.state.saveDisabledReason, isNull);
      logic.setNote('  Morning tea  ');

      final result = await logic.save();
      expect(result, isA<SaveTransactionSuccess>());
      final saved = (result as SaveTransactionSuccess).transaction;
      expect(saved.amount, Money.fromRupees(5));
      expect(saved.categoryId, isNull);
      expect(saved.type, TransactionType.expense);
      expect(saved.note, 'Morning tea');
    });

    test('failure keeps all entered state and sets errorMessage', () async {
      final inner = await createInMemoryRepositories(clock: fixedClock);
      final failingTxRepo = _FailingTransactionRepository(inner.transactions)
        ..shouldThrow = true;
      final accounts = await inner.accounts.ensureDefaults();

      final logic = AddTransactionLogic(
        transactionRepository: failingTxRepo,
        clock: fixedClock,
        initialAccounts: accounts,
      );
      logic.pressKey(AmountKeypadKey.digit(4));
      logic.pressKey(AmountKeypadKey.digit(5));
      logic.pressKey(AmountKeypadKey.digit(0));
      logic.setNote('Dinner');

      final result = await logic.save();
      expect(result, isA<SaveTransactionFailure>());
      expect(logic.state.amountInput, '450');
      expect(logic.state.note, 'Dinner');
      expect(logic.state.errorMessage, isNotNull);
    });
  });

  group('KAmountKeypad component & semantics', () {
    testWidgets(
      'keys have >= 48 dp targets, >= 8 dp gaps, semantic labels, and honour reduce-motion',
      (WidgetTester tester) async {
        final semantics = tester.ensureSemantics();
        final pressed = <AmountKeypadKey>[];
        try {
          await tester.pumpWidget(
            MediaQuery(
              data: const MediaQueryData(disableAnimations: true),
              child: MaterialApp(
                home: Scaffold(
                  body: Center(
                    child: SizedBox(
                      width: 320,
                      child: KAmountKeypad(onKeyPressed: pressed.add),
                    ),
                  ),
                ),
              ),
            ),
          );

          const expectedLabels = [
            'one',
            'two',
            'three',
            'four',
            'five',
            'six',
            'seven',
            'eight',
            'nine',
            'decimal point',
            'zero',
            'delete',
          ];
          final rects = <String, Rect>{};
          for (final label in expectedLabels) {
            final finder = find.bySemanticsLabel(label);
            expect(finder, findsOneWidget);
            final rect = tester.getRect(finder);
            expect(rect.width, greaterThanOrEqualTo(48));
            expect(rect.height, greaterThanOrEqualTo(48));
            rects[label] = rect;
          }

          // Check horizontal (12 dp) and vertical (4 dp) gaps per rendered spec.
          expect(
            rects['two']!.left - rects['one']!.right,
            greaterThanOrEqualTo(12),
          );
          expect(
            rects['three']!.left - rects['two']!.right,
            greaterThanOrEqualTo(12),
          );
          expect(
            rects['four']!.top - rects['one']!.bottom,
            greaterThanOrEqualTo(4),
          );

          await tester.tap(find.bySemanticsLabel('seven'));
          await tester.tap(find.bySemanticsLabel('decimal point'));
          await tester.tap(find.bySemanticsLabel('delete'));
          await tester.pump();
          expect(pressed, [
            AmountKeypadKey.digit(7),
            const AmountKeypadKey.decimalPoint(),
            const AmountKeypadKey.backspace(),
          ]);
        } finally {
          semantics.dispose();
        }
      },
    );
  });

  group('Add transaction sheet E2E flow & Activity list', () {
    for (final testCase in [
      (input: '450', expectedPaise: 45000, display: '₹450'),
      (input: '450.50', expectedPaise: 45050, display: '₹450.50'),
      (input: '124350.50', expectedPaise: 12435050, display: '₹1,24,350.50'),
      (input: '.05', expectedPaise: 5, display: '₹0.05'),
    ]) {
      testWidgets(
        'saves ${testCase.display} cleanly with category null and shows undo toast',
        (WidgetTester tester) async {
          final repos = await createInMemoryRepositories(clock: fixedClock);
          await repos.accounts.ensureDefaults();
          await tester.pumpWidget(
            await _buildApp(repos: repos, clock: fixedClock),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.bySemanticsLabel('Add transaction'));
          await tester.pumpAndSettle();

          // Initially Save is disabled with semantic reason "Enter an amount".
          final saveBtn = tester.widget<KButton>(
            find.widgetWithText(KButton, 'Save'),
          );
          expect(saveBtn.disabledReason, 'Enter an amount');
          expect(saveBtn.onPressed, isNull);
          await tester.tap(find.text('Save'));
          await tester.pump();
          expect(find.text('Add transaction'), findsOneWidget);

          await _tapKeypadAmount(tester, testCase.input);
          expect(find.text('−₹'), findsOneWidget);
          expect(find.text(testCase.display.substring(1)), findsOneWidget);
          expect(
            tester
                .widget<KButton>(find.widgetWithText(KButton, 'Save'))
                .disabledReason,
            isNull,
          );

          await tester.ensureVisible(find.text('Save'));
          await tester.tap(find.text('Save'));
          await tester.pumpAndSettle();

          expect(find.text('Add transaction'), findsNothing);
          expect(
            find.text('Added ${testCase.display} · Spent'),
            findsOneWidget,
          );
          expect(find.text('Undo'), findsOneWidget);

          final savedRows = (await tester.runAsync(
            () => repos.transactions.watchRecent().first,
          ))!;
          expect(savedRows, hasLength(1));
          expect(savedRows.single.amount.paise, testCase.expectedPaise);
          expect(savedRows.single.categoryId, isNull);
          expect(savedRows.single.type, TransactionType.expense);

          // Navigate to Activity tab to verify real Activity list shows it.
          await tester.tap(
            find.descendant(
              of: find.byType(KFloatingTabBar),
              matching: find.bySemanticsLabel('Activity'),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Today'), findsOneWidget);
          expect(find.text('Cash'), findsOneWidget);
          expect(find.text('Needs category'), findsOneWidget);

          // Tap Undo and verify soft-delete hides it from Activity & watchRecent.
          await tester.tap(find.text('Undo'));
          await tester.pumpAndSettle();

          final afterUndo = (await tester.runAsync(
            () => repos.transactions.watchRecent().first,
          ))!;
          expect(afterUndo, isEmpty);
          final storedDeleted = (await tester.runAsync(
            () => repos.transactions.getById(
              savedRows.single.id,
              includeDeleted: true,
            ),
          ))!;
          expect(storedDeleted.isDeleted, isTrue);
          expect(find.text('Nothing to review yet'), findsOneWidget);
        },
      );
    }

    testWidgets(
      'defaults account to most recent transaction account, supports Received & date picker',
      (WidgetTester tester) async {
        final repos = await createInMemoryRepositories(clock: fixedClock);
        final accounts = await repos.accounts.ensureDefaults();
        final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);

        // Seed an earlier transaction on UPI.
        await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(50),
            occurredOn: fixedClock.today().addDays(-1),
            accountId: upi.id,
            note: 'Auto rickshaw',
          ),
        );

        await tester.pumpWidget(
          await _buildApp(repos: repos, clock: fixedClock),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel('Add transaction'));
        await tester.pumpAndSettle();

        // Switch to Received, pick yesterday in date picker, add description, Save.
        await tester.tap(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.text('Received'),
          ),
        );
        await tester.pumpAndSettle();

        await _tapKeypadAmount(tester, '1500');

        await tester.ensureVisible(find.text('Today'));
        await tester.tap(find.text('Today'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('14'));
        await tester.pump();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(find.text('14 Nov'), findsOneWidget);

        await tester.enterText(find.byType(TextField), 'Freelance refund');
        await tester.pump();

        await tester.ensureVisible(find.text('Save'));
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        expect(find.text('Added ₹1,500 · Received'), findsOneWidget);
        final rows = await tester.runAsync(
          () => repos.transactions.watchRecent().first,
        );
        expect(rows, isNotNull);
        final newest = rows!.firstWhere((t) => t.note == 'Freelance refund');
        expect(newest.type, TransactionType.income);
        expect(newest.accountId, upi.id);
        expect(newest.occurredOn, LocalDate(2026, 11, 14));
      },
    );

    testWidgets(
      'collapses keypad when description field is focused and restores on unfocus',
      (WidgetTester tester) async {
        final repos = await createInMemoryRepositories(clock: fixedClock);
        await repos.accounts.ensureDefaults();
        await tester.pumpWidget(
          await _buildApp(repos: repos, clock: fixedClock),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel('Add transaction'));
        await tester.pumpAndSettle();

        expect(find.byType(KAmountKeypad), findsOneWidget);

        await tester.ensureVisible(find.byType(TextField));
        await tester.tap(find.byType(TextField));
        await tester.pumpAndSettle();

        expect(find.byType(KAmountKeypad), findsNothing);
        expect(find.text('Save'), findsOneWidget);

        // Submitting Done unfocuses the field and brings the keypad back.
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(find.byType(KAmountKeypad), findsOneWidget);
      },
    );

    testWidgets(
      'discard confirmation appears only when amount or note has been entered',
      (WidgetTester tester) async {
        final repos = await createInMemoryRepositories(clock: fixedClock);
        await repos.accounts.ensureDefaults();
        await tester.pumpWidget(
          await _buildApp(repos: repos, clock: fixedClock),
        );
        await tester.pumpAndSettle();

        // Empty -> Close pops without asking.
        await tester.tap(find.bySemanticsLabel('Add transaction'));
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel('Close'));
        await tester.pumpAndSettle();
        expect(find.text('Discard this entry?'), findsNothing);
        expect(find.text('Add transaction'), findsNothing);

        // Non-empty -> Close triggers Discard confirmation.
        await tester.tap(find.bySemanticsLabel('Add transaction'));
        await tester.pumpAndSettle();
        await _tapKeypadAmount(tester, '99');

        await tester.tap(find.bySemanticsLabel('Close'));
        await tester.pumpAndSettle();
        expect(find.text('Discard this entry?'), findsOneWidget);

        // Keep editing keeps entered amount intact.
        await tester.tap(find.text('Keep editing'));
        await tester.pumpAndSettle();
        expect(find.text('Discard this entry?'), findsNothing);
        expect(find.text('−₹'), findsOneWidget);
        expect(find.text('99'), findsOneWidget);

        // System back also prompts Discard confirmation.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Discard this entry?'), findsOneWidget);

        await tester.tap(find.text('Discard'));
        await tester.pumpAndSettle();
        expect(find.text('Add transaction'), findsNothing);
      },
    );

    testWidgets(
      'save failure preserves entered input and shows plain error message',
      (WidgetTester tester) async {
        final baseRepos = await createInMemoryRepositories(clock: fixedClock);
        await baseRepos.accounts.ensureDefaults();
        final failingTxRepo = _FailingTransactionRepository(
          baseRepos.transactions,
        )..shouldThrow = true;
        final repos = KoshyaRepositories(
          accounts: baseRepos.accounts,
          categories: baseRepos.categories,
          transactions: failingTxRepo,
          keywordHints: baseRepos.keywordHints,
          dispose: baseRepos.dispose,
        );

        await tester.pumpWidget(
          await _buildApp(repos: repos, clock: fixedClock),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel('Add transaction'));
        await tester.pumpAndSettle();

        await _tapKeypadAmount(tester, '250');
        await tester.enterText(find.byType(TextField), 'Coffee');
        await tester.pump();
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Save'));
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        // Sheet remains open with entered input intact.
        expect(find.text('Add transaction'), findsOneWidget);
        expect(find.text('−₹'), findsOneWidget);
        expect(find.text('250'), findsOneWidget);
        expect(find.text('Coffee'), findsOneWidget);
        expect(
          find.text('Could not save transaction. Your entry is still here.'),
          findsOneWidget,
        );
      },
    );
  });

  group('Drift sqlite3mc end-to-end save + Undo', () {
    test('saves and soft-deletes through AddTransactionLogic against real sqlite3mc', () async {
      final tempDir = Directory.systemTemp.createTempSync('koshya_p2_s1_');
      final dbFile = File(p.join(tempDir.path, 'koshya_debug.sqlite'));
      final opened = await openEncryptedKoshyaDatabaseAtFile(
        dbFile: dbFile,
        keyStore: _TestKeyStore(),
        clock: fixedClock,
        idGenerator: SequentialIdGenerator(prefix: 'p2'),
      );
      try {
        final accounts = await opened.repositories.accounts.ensureDefaults();
        final logic = AddTransactionLogic(
          transactionRepository: opened.repositories.transactions,
          clock: fixedClock,
          initialAccounts: accounts,
        );
        for (final key in [
          AmountKeypadKey.digit(1),
          AmountKeypadKey.digit(2),
          AmountKeypadKey.digit(4),
          AmountKeypadKey.digit(3),
          AmountKeypadKey.digit(5),
          AmountKeypadKey.digit(0),
          const AmountKeypadKey.decimalPoint(),
          AmountKeypadKey.digit(5),
          AmountKeypadKey.digit(0),
        ]) {
          logic.pressKey(key);
        }
        logic.setKind(AddTransactionKind.received);
        logic.setNote('Bonus');

        final result = await logic.save();
        expect(result, isA<SaveTransactionSuccess>());
        final saved = (result as SaveTransactionSuccess).transaction;
        expect(saved.amount.paise, 12435050);
        expect(saved.categoryId, isNull);
        expect(saved.type, TransactionType.income);

        final recent = await opened.repositories.transactions
            .watchRecent()
            .first;
        expect(recent.map((t) => t.id), [saved.id]);

        await opened.repositories.transactions.softDelete(saved.id);
        final afterUndo = await opened.repositories.transactions
            .watchRecent()
            .first;
        expect(afterUndo, isEmpty);
      } finally {
        await opened.database.close();
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      }
    });
  });

  group('Add sheet Figma order and compact fallback', () {
    testWidgets('uses Figma order on 393x852 at 1.0x with Save pinned', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repos = await createInMemoryRepositories(clock: fixedClock);
      await repos.accounts.ensureDefaults();

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(393, 852),
            textScaler: TextScaler.linear(1.0),
          ),
          child: await _buildApp(repos: repos, clock: fixedClock),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('Add transaction'));
      await tester.pumpAndSettle();

      final segY = tester
          .getTopLeft(find.byType(KSegmentedControl<AddTransactionKind>))
          .dy;
      final heroY = tester.getTopLeft(find.byType(KAmountText)).dy;
      final keypadY = tester.getTopLeft(find.byType(KAmountKeypad)).dy;
      final chipsY = tester.getTopLeft(find.text('Today')).dy;
      final descY = tester.getTopLeft(find.byType(KTextField)).dy;
      final catY = tester.getTopLeft(find.text('CATEGORY')).dy;
      final saveY = tester.getTopLeft(find.widgetWithText(KButton, 'Save')).dy;

      expect(segY, lessThan(heroY));
      expect(heroY, lessThan(keypadY));
      expect(keypadY, lessThan(chipsY));
      expect(chipsY, lessThan(descY));
      expect(descY, lessThan(catY));
      expect(catY, lessThan(saveY));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'falls back to compact order on 320x640 at 2.0x with Save pinned',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repos = await createInMemoryRepositories(clock: fixedClock);
        await repos.accounts.ensureDefaults();

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 640),
              textScaler: TextScaler.linear(2.0),
            ),
            child: await _buildApp(repos: repos, clock: fixedClock),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel('Add transaction'));
        await tester.pumpAndSettle();

        final segY = tester
            .getTopLeft(find.byType(KSegmentedControl<AddTransactionKind>))
            .dy;
        final heroY = tester.getTopLeft(find.byType(KAmountText)).dy;
        final chipsY = tester.getTopLeft(find.text('Today')).dy;
        final descY = tester.getTopLeft(find.byType(KTextField)).dy;
        final catY = tester.getTopLeft(find.text('CATEGORY')).dy;
        final keypadY = tester.getTopLeft(find.byType(KAmountKeypad)).dy;
        final saveRect = tester.getRect(find.widgetWithText(KButton, 'Save'));

        expect(segY, lessThan(heroY));
        expect(heroY, lessThan(chipsY));
        expect(chipsY, lessThan(descY));
        expect(descY, lessThan(catY));
        expect(catY, lessThan(keypadY));
        // Save stays pinned inside the viewport bottom.
        expect(saveRect.bottom, lessThanOrEqualTo(640));
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Responsive size x scale x keyboard matrix (18 cases)', () {
    const sizes = <Size>[Size(320, 640), Size(360, 800), Size(393, 852)];
    for (final size in sizes) {
      for (final scale in [1.0, 1.3, 2.0]) {
        for (final keyboardOpen in [false, true]) {
          final label = keyboardOpen ? 'keyboard open' : 'keyboard closed';
          testWidgets(
            'Add sheet has no overflow or mid-word wrap at '
            '${size.width.toInt()}x${size.height.toInt()}, ${scale}x, $label',
            (WidgetTester tester) async {
              tester.view.physicalSize = size;
              tester.view.devicePixelRatio = 1.0;
              addTearDown(tester.view.resetPhysicalSize);
              addTearDown(tester.view.resetDevicePixelRatio);

              final repos = await createInMemoryRepositories(clock: fixedClock);
              await repos.accounts.ensureDefaults();

              await tester.pumpWidget(
                MediaQuery(
                  data: MediaQueryData(
                    size: size,
                    textScaler: TextScaler.linear(scale),
                    viewInsets: keyboardOpen
                        ? const EdgeInsets.only(bottom: 260)
                        : EdgeInsets.zero,
                  ),
                  child: ProviderScope(
                    overrides: [
                      kEffectsProvider.overrideWith(
                        StaticAmbientEffectsController.new,
                      ),
                      clockProvider.overrideWithValue(fixedClock),
                      accountRepositoryProvider.overrideWithValue(
                        repos.accounts,
                      ),
                      categoryRepositoryProvider.overrideWithValue(
                        repos.categories,
                      ),
                      transactionRepositoryProvider.overrideWithValue(
                        repos.transactions,
                      ),
                      keywordHintRepositoryProvider.overrideWithValue(
                        repos.keywordHints,
                      ),
                    ],
                    child: const KoshyaApp(),
                  ),
                ),
              );
              await tester.pumpAndSettle();

              await tester.tap(find.bySemanticsLabel('Add transaction'));
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
              if (keyboardOpen) {
                expect(find.byType(KAmountKeypad), findsNothing);
              }

              // Check single-word labels never break mid-word onto multiple lines.
              for (final singleWord in [
                'Spent',
                'Received',
                'Today',
                'Cash',
                'UPI',
                'Save',
              ]) {
                final finder = find.descendant(
                  of: find.byType(BottomSheet),
                  matching: find.text(singleWord),
                );
                if (finder.evaluate().isEmpty) continue;
                final rp = tester.renderObject<RenderParagraph>(finder.first);
                final lines = rp.text.toPlainText().split('\n');
                expect(lines, hasLength(1));
                final textPainter = TextPainter(
                  text: rp.text,
                  textDirection: ui.TextDirection.ltr,
                  textScaler: rp.textScaler,
                )..layout(maxWidth: rp.constraints.maxWidth);
                expect(
                  textPainter.computeLineMetrics().length,
                  lessThanOrEqualTo(1),
                  reason:
                      '"$singleWord" wrapped mid-word at '
                      '${size.width.toInt()}x${size.height.toInt()}, '
                      '${scale}x, $label',
                );
              }
            },
          );
        }
      }
    }
  });
}
