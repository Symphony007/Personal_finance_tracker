import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/id_generator.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/domain/rules/transaction_validator.dart';

typedef RepositoryBundleFactory = Future<KoshyaRepositories> Function({
  Clock? clock,
  IdGenerator? idGenerator,
});

typedef BeforeCommitHookInstaller = void Function(
  KoshyaRepositories repos,
  void Function()? hook,
);

/// Shared repository behavioral contract suite designed to run against both
/// in-memory (Step 7a) and Drift (Step 7b) repository implementations.
void runRepositoryContractTests({
  required String implementationName,
  required RepositoryBundleFactory createRepositories,
  BeforeCommitHookInstaller? installBeforeCommitHook,
}) {
  group('Repository contract [$implementationName]', () {
    late FixedClock clock;
    late SequentialIdGenerator ids;
    late KoshyaRepositories repos;

    setUp(() async {
      clock = FixedClock(
        utcNow: DateTime.utc(2026, 12, 18, 9, 30),
        today: LocalDate(2026, 12, 18),
      );
      ids = SequentialIdGenerator(prefix: 'id');
      repos = await createRepositories(clock: clock, idGenerator: ids);
    });

    tearDown(() async {
      await repos.dispose();
    });

    test(
      'default Cash & UPI accounts exist while categories start empty',
      () async {
        final accounts = await repos.accounts.watchAccounts().first;
        expect(accounts, hasLength(2));
        expect(
          accounts.map((a) => a.kind),
          containsAll([AccountKind.cash, AccountKind.upi]),
        );
        expect(accounts.map((a) => a.name), containsAll(['Cash', 'UPI']));

        // Calling ensureDefaults again is idempotent.
        final again = await repos.accounts.ensureDefaults();
        expect(again, hasLength(2));

        final categories = await repos.categories.watchCategories().first;
        expect(categories, isEmpty);
      },
    );

    test('first transaction creates category, same nameKey reuses without duplicates, null stores Needs category', () async {
      final accounts = await repos.accounts.ensureDefaults();
      final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);

      // 1) Save expense with new category.
      final firstResult = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(240),
          occurredOn: LocalDate(2026, 12, 10),
          accountId: upi.id,
          note: 'Lunch biryani with friends',
        ),
        newCategory: const NewCategoryInput(
          name: 'Food & Dining',
          iconKey: 'utensils',
        ),
      );

      expect(firstResult, isA<SaveTransactionSuccess>());
      final firstSuccess = firstResult as SaveTransactionSuccess;
      final createdCategory = firstSuccess.resolvedCategory!;
      expect(createdCategory.name, 'Food & Dining');
      expect(createdCategory.nameKey, 'food and dining');
      expect(firstSuccess.transaction.categoryId, createdCategory.id);

      // 2) Same nameKey with punctuation/casing variation reuses existing category.
      final secondResult = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(180),
          occurredOn: LocalDate(2026, 12, 11),
          accountId: upi.id,
          note: 'Swiggy dinner biryani',
        ),
        newCategory: const NewCategoryInput(name: '  food, & dining! '),
      );

      expect(secondResult, isA<SaveTransactionSuccess>());
      final secondSuccess = secondResult as SaveTransactionSuccess;
      expect(secondSuccess.resolvedCategory!.id, createdCategory.id);
      expect(
        await repos.categories
            .watchCategories(kind: CategoryKind.expense)
            .first,
        hasLength(1),
      );

      // Same name under income kind creates an independent income category.
      final incomeResult = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.income,
          amount: Money.fromRupees(500),
          occurredOn: LocalDate(2026, 12, 12),
          accountId: upi.id,
          note: 'Meal allowance',
        ),
        newCategory: const NewCategoryInput(name: 'Food & Dining'),
      );
      expect(incomeResult, isA<SaveTransactionSuccess>());
      final incomeCategory =
          (incomeResult as SaveTransactionSuccess).resolvedCategory!;
      expect(incomeCategory.kind, CategoryKind.income);
      expect(incomeCategory.id, isNot(createdCategory.id));

      // 3) Saving without category stores null ("Needs category").
      final uncategorized = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(90),
          occurredOn: LocalDate(2026, 12, 13),
          accountId: upi.id,
          note: 'Quick cash stop',
        ),
      );
      expect(uncategorized, isA<SaveTransactionSuccess>());
      expect(
        (uncategorized as SaveTransactionSuccess).transaction.categoryId,
        isNull,
      );

      // Keyword-hint learning is removed: hints table remains empty.
      final hints = await repos.keywordHints.getHintsForTokens(['biryani']);
      expect(hints, isEmpty);
    });

    test(
      'validation failures return typed errors and mutate nothing',
      () async {
        final accounts = await repos.accounts.ensureDefaults();
        final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);
        final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);

        final incomeCatSave = await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.income,
            amount: Money.fromRupees(1000),
            occurredOn: LocalDate(2026, 12, 1),
            accountId: upi.id,
            note: 'Salary',
          ),
          newCategory: const NewCategoryInput(name: 'Salary'),
        );
        final salaryCat =
            (incomeCatSave as SaveTransactionSuccess).resolvedCategory!;

        // Amount <= 0.
        final zeroAmount = await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.zero,
            occurredOn: LocalDate(2026, 12, 2),
            accountId: cash.id,
          ),
        );
        expect(
          (zeroAmount as SaveTransactionFailure).errors,
          contains(TransactionValidationError.amountMustBePositive),
        );

        // Transfer to same account & with category.
        final badTransfer = await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.transfer,
            amount: Money.fromRupees(500),
            occurredOn: LocalDate(2026, 12, 2),
            accountId: cash.id,
            toAccountId: cash.id,
            categoryId: salaryCat.id,
          ),
        );
        expect(
          (badTransfer as SaveTransactionFailure).errors,
          containsAll([
            TransactionValidationError
                .transferRequiresDifferentDestinationAccount,
            TransactionValidationError.transferCannotHaveCategory,
          ]),
        );

        // Non-transfer with destination account + category kind mismatch.
        final badExpense = await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(100),
            occurredOn: LocalDate(2026, 12, 2),
            accountId: cash.id,
            toAccountId: upi.id,
            categoryId: salaryCat.id,
          ),
        );
        expect(
          (badExpense as SaveTransactionFailure).errors,
          containsAll([
            TransactionValidationError.nonTransferCannotHaveDestinationAccount,
            TransactionValidationError.categoryKindMismatch,
          ]),
        );

        // Refund without target.
        final badRefund = await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.refund,
            amount: Money.fromRupees(50),
            occurredOn: LocalDate(2026, 12, 2),
            accountId: upi.id,
          ),
        );
        expect(
          (badRefund as SaveTransactionFailure).errors,
          contains(TransactionValidationError.refundRequiresExpenseReference),
        );

        // Only the initial salary transaction should exist.
        expect(
          await repos.transactions.watchTransactions().first,
          hasLength(1),
        );
      },
    );

    test('atomic rollback leaves categories, transactions, and hints unchanged on failure', () async {
      if (installBeforeCommitHook == null) return;
      final accounts = await repos.accounts.ensureDefaults();
      final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);

      installBeforeCommitHook(repos, () {
        throw StateError('Simulated mid-transaction failure');
      });

      await expectLater(
        () => repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(300),
            occurredOn: LocalDate(2026, 12, 14),
            accountId: upi.id,
            note: 'Coffee beans',
          ),
          newCategory: const NewCategoryInput(name: 'Coffee'),
        ),
        throwsStateError,
      );

      installBeforeCommitHook(repos, null);

      expect(await repos.categories.watchCategories().first, isEmpty);
      expect(await repos.transactions.watchTransactions().first, isEmpty);
      expect(await repos.keywordHints.getHintsForTokens(['coffee']), isEmpty);
    });

    test('soft delete excludes from watch/getById and undo restores; no hard delete API', () async {
      final accounts = await repos.accounts.ensureDefaults();
      final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);

      final saved = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(120),
          occurredOn: LocalDate(2026, 12, 15),
          accountId: cash.id,
          note: 'Street snacks',
        ),
        newCategory: const NewCategoryInput(name: 'Snacks'),
      );
      final tx = (saved as SaveTransactionSuccess).transaction;

      final deleted = await repos.transactions.softDelete(tx.id);
      expect(deleted, isA<TransactionActionSuccess>());

      expect(await repos.transactions.watchTransactions().first, isEmpty);
      expect(await repos.transactions.watchRecent(limit: 5).first, isEmpty);
      expect(await repos.transactions.getById(tx.id), isNull);

      final withDeleted = await repos.transactions
          .watchTransactions(const TransactionQueryFilter(includeDeleted: true))
          .first;
      expect(withDeleted, hasLength(1));
      expect(withDeleted.single.isDeleted, isTrue);

      final restored = await repos.transactions.undoDelete(tx.id);
      expect(restored, isA<TransactionActionSuccess>());
      expect(await repos.transactions.watchTransactions().first, hasLength(1));
      expect(await repos.transactions.getById(tx.id), isNotNull);
    });

    test(
      'refund sum limit, transfer rules, and stream emission on change',
      () async {
        final accounts = await repos.accounts.ensureDefaults();
        final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);
        final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);

        final expenseSave = await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(500),
            occurredOn: LocalDate(2026, 12, 5),
            accountId: upi.id,
            note: 'Online order',
          ),
          newCategory: const NewCategoryInput(name: 'Shopping'),
        );
        final expense = (expenseSave as SaveTransactionSuccess).transaction;

        // Partial refund 1: ₹300 succeeds.
        final refund1 = await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.refund,
            amount: Money.fromRupees(300),
            occurredOn: LocalDate(2026, 12, 6),
            accountId: upi.id,
            categoryId: expense.categoryId,
            refundOfId: expense.id,
            note: 'Partial refund',
          ),
        );
        expect(refund1, isA<SaveTransactionSuccess>());

        // Partial refund 2: ₹201 would exceed ₹500 total -> rejected.
        final overRefund = await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.refund,
            amount: Money.fromRupees(201),
            occurredOn: LocalDate(2026, 12, 7),
            accountId: upi.id,
            categoryId: expense.categoryId,
            refundOfId: expense.id,
          ),
        );
        expect(
          (overRefund as SaveTransactionFailure).errors,
          contains(TransactionValidationError.refundSumExceedsOriginalExpense),
        );

        // Exact remaining ₹200 succeeds.
        final refund2 = await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.refund,
            amount: Money.fromRupees(200),
            occurredOn: LocalDate(2026, 12, 7),
            accountId: upi.id,
            categoryId: expense.categoryId,
            refundOfId: expense.id,
          ),
        );
        expect(refund2, isA<SaveTransactionSuccess>());

        // Stream emission check on transfer save.
        final firstReady = Completer<void>();
        final nextReady = Completer<void>();
        final streamEvents = <int>[];
        final sub = repos.transactions.watchTransactions().listen((items) {
          streamEvents.add(items.length);
          if (!firstReady.isCompleted) {
            firstReady.complete();
          } else if (!nextReady.isCompleted && items.length == 4) {
            nextReady.complete();
          }
        });
        await firstReady.future;

        final transfer = await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.transfer,
            amount: Money.fromRupees(1000),
            occurredOn: LocalDate(2026, 12, 8),
            accountId: upi.id,
            toAccountId: cash.id,
            note: 'Cash withdrawal',
          ),
        );
        expect(transfer, isA<SaveTransactionSuccess>());
        expect(
          (transfer as SaveTransactionSuccess).transaction.categoryId,
          isNull,
        );

        await nextReady.future;
        await sub.cancel();
        expect(streamEvents, containsAllInOrder([3, 4]));
      },
    );

    test('category usage stats, month filter, type filter, category filter, and text search', () async {
      final accounts = await repos.accounts.ensureDefaults();
      final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);

      final r1 = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(150),
          occurredOn: LocalDate(2026, 11, 20),
          accountId: upi.id,
          note: 'Masala dosa breakfast',
        ),
        newCategory: const NewCategoryInput(name: 'Food'),
      );
      final foodId = (r1 as SaveTransactionSuccess).resolvedCategory!.id;

      await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(350),
          occurredOn: LocalDate(2026, 12, 4),
          accountId: upi.id,
          categoryId: foodId,
          note: 'Biryani lunch',
        ),
      );

      final voidedSave = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(200),
          occurredOn: LocalDate(2026, 12, 5),
          accountId: upi.id,
          categoryId: foodId,
          note: 'Failed order',
        ),
      );
      await repos.transactions.markVoided(
        (voidedSave as SaveTransactionSuccess).transaction.id,
      );

      await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(75),
          occurredOn: LocalDate(2026, 12, 6),
          accountId: upi.id,
          note: 'Random auto ride',
        ),
      );

      // Usage ignores voided transactions -> count 2, lastUsedOn 2026-12-04.
      final usage = await repos.categories
          .watchUsage(kind: CategoryKind.expense)
          .first;
      expect(usage, hasLength(1));
      expect(usage.single.useCount, 2);
      expect(usage.single.lastUsedOn, LocalDate(2026, 12, 4));

      // Month filter.
      final nov = await repos.transactions
          .watchTransactions(TransactionQueryFilter(month: YearMonth(2026, 11)))
          .first;
      expect(nov, hasLength(1));
      expect(nov.single.note, 'Masala dosa breakfast');

      // Needs category filter.
      final needsCat = await repos.transactions
          .watchTransactions(
            const TransactionQueryFilter(categoryFilter: NeedsCategoryFilter()),
          )
          .first;
      expect(needsCat, hasLength(1));
      expect(needsCat.single.note, 'Random auto ride');

      // Text search (case-insensitive).
      final search = await repos.transactions
          .watchTransactions(
            const TransactionQueryFilter(searchQuery: 'BIRYANI'),
          )
          .first;
      expect(search, hasLength(1));
      expect(search.single.amount, Money.fromRupees(350));
    });

    test('saveTransaction never writes keyword hints even when changing category or saving Needs category', () async {
      final accounts = await repos.accounts.ensureDefaults();
      final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);

      await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(20),
          occurredOn: LocalDate(2026, 12, 10),
          accountId: upi.id,
          note: 'Evening chai',
        ),
        newCategory: const NewCategoryInput(name: 'Snacks'),
      );
      final cats = await repos.categories.watchCategories().first;
      final snacksId = cats.single.id;

      final overrideResult = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(180),
          occurredOn: LocalDate(2026, 12, 11),
          accountId: upi.id,
          note: 'Evening chai',
        ),
        newCategory: const NewCategoryInput(name: 'Food & Dining'),
        rejectedCategoryId: snacksId,
      );
      expect(overrideResult, isA<SaveTransactionSuccess>());
      expect(await repos.keywordHints.getHintsForTokens(['chai']), isEmpty);
    });

    test('watchActivity supports kind, category, date range, search (note/category/amount), stable ordering, paging, and soft-delete exclusion', () async {
      final accounts = await repos.accounts.ensureDefaults();
      final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);
      final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);

      // Day 2026-12-18: test tie-breaking (time desc, null time last, createdAt desc).
      final txNoTimeOlder = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(450),
          occurredOn: LocalDate(2026, 12, 18),
          accountId: cash.id,
          note: 'Local market misc',
        ),
      );
      final txMorning = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(450, 50),
          occurredOn: LocalDate(2026, 12, 18),
          occurredTime: LocalTime(9, 15),
          accountId: upi.id,
          note: 'Breakfast cafe',
        ),
        newCategory: const NewCategoryInput(name: 'Food & Dining'),
      );
      final foodId = (txMorning as SaveTransactionSuccess).resolvedCategory!.id;

      final txEvening = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(124350, 50),
          occurredOn: LocalDate(2026, 12, 18),
          occurredTime: LocalTime(20, 30),
          accountId: upi.id,
          categoryId: foodId,
          note: 'Team dinner invoice',
        ),
      );
      final txNoTimeNewer = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.income,
          amount: Money.fromRupees(50000),
          occurredOn: LocalDate(2026, 12, 18),
          accountId: upi.id,
          note: 'Freelance bonus',
        ),
        newCategory: const NewCategoryInput(name: 'Freelance'),
      );

      // Earlier dates, transfer, refund, voided, soft-deleted.
      final txRefund = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.refund,
          amount: Money.fromRupees(100),
          occurredOn: LocalDate(2026, 12, 18),
          occurredTime: LocalTime(12, 0),
          accountId: upi.id,
          categoryId: foodId,
          refundOfId: txMorning.transaction.id,
          note: 'Cafe refund',
        ),
      );
      expect(txRefund, isA<SaveTransactionSuccess>());
      final txTransfer = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.transfer,
          amount: Money.fromRupees(2000),
          occurredOn: LocalDate(2026, 12, 16),
          occurredTime: LocalTime(15, 0),
          accountId: upi.id,
          toAccountId: cash.id,
          note: 'ATM withdrawal',
        ),
      );
      final txVoided = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(600),
          occurredOn: LocalDate(2026, 11, 20),
          occurredTime: LocalTime(18, 0),
          accountId: upi.id,
          categoryId: foodId,
          note: 'Failed order',
        ),
      );
      await repos.transactions.markVoided(
        (txVoided as SaveTransactionSuccess).transaction.id,
      );

      final txDeleted = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(450),
          occurredOn: LocalDate(2026, 12, 18),
          occurredTime: LocalTime(22, 0),
          accountId: upi.id,
          note: 'Deleted 450 test',
        ),
      );
      await repos.transactions.softDelete(
        (txDeleted as SaveTransactionSuccess).transaction.id,
      );

      // 1) Ordering + soft-deleted excluded + voided/refund kept + paging.
      final page1 = await repos.transactions
          .watchActivity(const ActivityQuery(), limit: 5)
          .first;
      expect(page1.hasMore, isTrue);
      expect(page1.items.map((t) => t.id).toList(), [
        (txEvening as SaveTransactionSuccess).transaction.id,
        (txRefund as SaveTransactionSuccess).transaction.id,
        txMorning.transaction.id,
        (txNoTimeNewer as SaveTransactionSuccess).transaction.id,
        (txNoTimeOlder as SaveTransactionSuccess).transaction.id,
      ]);

      final allActive = await repos.transactions
          .watchActivity(const ActivityQuery(), limit: 50)
          .first;
      expect(allActive.hasMore, isFalse);
      expect(allActive.items, hasLength(7));
      expect(
        allActive.items.map((t) => t.id),
        containsAll([
          txRefund.transaction.id,
          (txTransfer as SaveTransactionSuccess).transaction.id,
          txVoided.transaction.id,
        ]),
      );
      expect(
        allActive.items.any((t) => t.id == txDeleted.transaction.id),
        isFalse,
      );

      // 2) Kind filter: spent / received.
      final spent = await repos.transactions
          .watchActivity(
            const ActivityQuery(kind: ActivityKindFilter.spent),
            limit: 50,
          )
          .first;
      expect(
        spent.items.every((t) => t.type == TransactionType.expense),
        isTrue,
      );
      expect(spent.items, hasLength(4));

      final received = await repos.transactions
          .watchActivity(
            const ActivityQuery(kind: ActivityKindFilter.received),
            limit: 50,
          )
          .first;
      expect(
        received.items.every((t) => t.type == TransactionType.income),
        isTrue,
      );
      expect(received.items, hasLength(1));

      // 3) Category filter: NeedsCategory / Specific.
      final needsCat = await repos.transactions
          .watchActivity(
            const ActivityQuery(categoryFilter: NeedsCategoryFilter()),
            limit: 50,
          )
          .first;
      expect(
        needsCat.items.map((t) => t.id).toSet(),
        equals({txNoTimeOlder.transaction.id, txTransfer.transaction.id}),
      );

      final foodOnly = await repos.transactions
          .watchActivity(
            ActivityQuery(categoryFilter: SpecificCategoryFilter(foodId)),
            limit: 50,
          )
          .first;
      expect(foodOnly.items, hasLength(4));

      // 4) Date range filter (November only).
      final novOnly = await repos.transactions
          .watchActivity(
            ActivityQuery(
              dateRange: DateRange(
                start: LocalDate(2026, 11, 1),
                end: LocalDate(2026, 11, 30),
              ),
            ),
            limit: 50,
          )
          .first;
      expect(novOnly.items, hasLength(1));
      expect(novOnly.items.single.id, txVoided.transaction.id);

      // 5) Search by note/description, category name, and exact amount rules.
      final byNote = await repos.transactions
          .watchActivity(
            const ActivityQuery(searchText: '  DINNER  '),
            limit: 50,
          )
          .first;
      expect(byNote.items.map((t) => t.id), [txEvening.transaction.id]);

      final byCat = await repos.transactions
          .watchActivity(
            const ActivityQuery(searchText: 'freelance'),
            limit: 50,
          )
          .first;
      expect(byCat.items.map((t) => t.id), [txNoTimeNewer.transaction.id]);

      // "450" matches ₹450 AND ₹450.50 (excluding soft-deleted ₹450).
      final by450 = await repos.transactions
          .watchActivity(const ActivityQuery(searchText: '450'), limit: 50)
          .first;
      expect(by450.items.map((t) => t.id).toList(), [
        txMorning.transaction.id,
        txNoTimeOlder.transaction.id,
      ]);

      // "450.5" matches ONLY ₹450.50.
      final by4505 = await repos.transactions
          .watchActivity(const ActivityQuery(searchText: '450.5'), limit: 50)
          .first;
      expect(by4505.items.map((t) => t.id), [txMorning.transaction.id]);

      // Formatted rupee + commas query matches integer paise cleanly.
      final byGrouped = await repos.transactions
          .watchActivity(
            const ActivityQuery(searchText: '₹1,24,350.5'),
            limit: 50,
          )
          .first;
      expect(byGrouped.items.map((t) => t.id), [txEvening.transaction.id]);
    });

    test('category management: rename preserves icon, detects active & archived duplicates, icon update, archive/restore', () async {
      final accounts = await repos.accounts.ensureDefaults();
      final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);

      final foodRes = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(200),
          occurredOn: LocalDate(2026, 12, 10),
          accountId: upi.id,
          note: 'Lunch',
        ),
        newCategory: const NewCategoryInput(
          name: 'Food',
          iconKey: 'food_dining',
        ),
      ) as SaveTransactionSuccess;
      final food = foodRes.resolvedCategory!;

      final snacksRes = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(80),
          occurredOn: LocalDate(2026, 12, 11),
          accountId: upi.id,
          note: 'Samosa',
        ),
        newCategory: const NewCategoryInput(name: 'Snacks', iconKey: 'tag'),
      ) as SaveTransactionSuccess;
      final snacks = snacksRes.resolvedCategory!;

      // Same name under income is independent (no collision across kinds).
      final incomeFoodRes = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.income,
          amount: Money.fromRupees(500),
          occurredOn: LocalDate(2026, 12, 12),
          accountId: upi.id,
          note: 'Meal stipend',
        ),
        newCategory: const NewCategoryInput(name: 'Food', iconKey: 'coin'),
      ) as SaveTransactionSuccess;
      expect(incomeFoodRes.resolvedCategory!.kind, CategoryKind.income);

      // Rename preserves iconKey and updates nameKey.
      final renamed = await repos.categories.renameCategory(
        id: food.id,
        newName: '  Meals & Dining! ',
      ) as CategoryActionSuccess;
      expect(renamed.category!.name, 'Meals & Dining!');
      expect(renamed.category!.nameKey, 'meals and dining');
      expect(renamed.category!.iconKey, 'food_dining');

      // Empty rename fails.
      final emptyRename = await repos.categories.renameCategory(
        id: food.id,
        newName: '  ! ',
      ) as CategoryActionFailure;
      expect(emptyRename.kind, CategoryErrorKind.emptyName);

      // Duplicate rename (active same-kind) returns conflictingCategory.
      final dupActive = await repos.categories.renameCategory(
        id: snacks.id,
        newName: 'meals & dining',
      ) as CategoryActionFailure;
      expect(dupActive.kind, CategoryErrorKind.duplicateName);
      expect(dupActive.conflictingCategory?.id, food.id);

      // Change icon updates iconKey only.
      final iconUpdated = await repos.categories.updateCategoryIcon(
        id: snacks.id,
        iconKey: 'games',
      ) as CategoryActionSuccess;
      expect(iconUpdated.category!.iconKey, 'games');
      expect(iconUpdated.category!.name, 'Snacks');

      // Archive hides from default watchCategories / watchUsage but keeps in includeArchived.
      await repos.categories.archiveCategory(food.id);
      final activeCats = await repos.categories
          .watchCategories(kind: CategoryKind.expense)
          .first;
      expect(activeCats.map((c) => c.id), [snacks.id]);
      final allCats = await repos.categories
          .watchCategories(kind: CategoryKind.expense, includeArchived: true)
          .first;
      expect(allCats.map((c) => c.id).toSet(), {food.id, snacks.id});
      final activeUsage = await repos.categories
          .watchUsage(kind: CategoryKind.expense)
          .first;
      expect(activeUsage.map((u) => u.category.id), [snacks.id]);

      // Duplicate rename against an ARCHIVED same-kind category is also caught.
      final dupArchived = await repos.categories.renameCategory(
        id: snacks.id,
        newName: 'Meals and Dining',
      ) as CategoryActionFailure;
      expect(dupArchived.kind, CategoryErrorKind.duplicateName);
      expect(dupArchived.conflictingCategory?.id, food.id);
      expect(dupArchived.conflictingCategory?.isArchived, isTrue);

      // Restore brings it back to active lists.
      await repos.categories.unarchiveCategory(food.id);
      final restoredCats = await repos.categories
          .watchCategories(kind: CategoryKind.expense)
          .first;
      expect(restoredCats.map((c) => c.id).toSet(), {food.id, snacks.id});
    });

    test('category merge and delete move ALL rows (active, voided, soft-deleted, refunds) atomically with rollback', () async {
      final accounts = await repos.accounts.ensureDefaults();
      final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);

      final srcRes = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(300),
          occurredOn: LocalDate(2026, 12, 10),
          accountId: upi.id,
          note: 'Active expense',
        ),
        newCategory: const NewCategoryInput(name: 'SrcCat'),
      ) as SaveTransactionSuccess;
      final src = srcRes.resolvedCategory!;

      final dstRes = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(100),
          occurredOn: LocalDate(2026, 12, 11),
          accountId: upi.id,
          note: 'Target expense',
        ),
        newCategory: const NewCategoryInput(name: 'DstCat'),
      ) as SaveTransactionSuccess;
      final dst = dstRes.resolvedCategory!;

      final incomeRes = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.income,
          amount: Money.fromRupees(1000),
          occurredOn: LocalDate(2026, 12, 11),
          accountId: upi.id,
          note: 'Pay',
        ),
        newCategory: const NewCategoryInput(name: 'Salary'),
      ) as SaveTransactionSuccess;
      final salary = incomeRes.resolvedCategory!;

      // Add refund (with explicit categoryId), voided, and soft-deleted rows in src.
      await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.refund,
          amount: Money.fromRupees(50),
          occurredOn: LocalDate(2026, 12, 12),
          accountId: upi.id,
          categoryId: src.id,
          refundOfId: srcRes.transaction.id,
          note: 'Partial refund',
        ),
      );
      final voidedTx = (await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(40),
          occurredOn: LocalDate(2026, 12, 12),
          accountId: upi.id,
          categoryId: src.id,
          note: 'Voided',
        ),
      ) as SaveTransactionSuccess).transaction;
      await repos.transactions.markVoided(voidedTx.id);

      final deletedTx = (await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(60),
          occurredOn: LocalDate(2026, 12, 12),
          accountId: upi.id,
          categoryId: src.id,
          note: 'Deleted',
        ),
      ) as SaveTransactionSuccess).transaction;
      await repos.transactions.softDelete(deletedTx.id);

      // countAllTransactions counts ALL 4 rows in src (active, refund, voided, deleted).
      expect(await repos.categories.countAllTransactions(src.id), 4);

      // Cross-kind and self merge rejected.
      expect(
        ((await repos.categories.mergeCategories(
          sourceId: src.id,
          targetId: src.id,
        )) as CategoryActionFailure).kind,
        CategoryErrorKind.invalidMergeTarget,
      );
      expect(
        ((await repos.categories.mergeCategories(
          sourceId: src.id,
          targetId: salary.id,
        )) as CategoryActionFailure).kind,
        CategoryErrorKind.kindMismatch,
      );

      // Rollback proof on merge if hook is available.
      if (installBeforeCommitHook != null) {
        installBeforeCommitHook(repos, () {
          throw StateError('Simulated merge failure');
        });
        await expectLater(
          () => repos.categories.mergeCategories(
            sourceId: src.id,
            targetId: dst.id,
          ),
          throwsStateError,
        );
        installBeforeCommitHook(repos, null);
        expect(await repos.categories.getById(src.id), isNotNull);
        expect(await repos.categories.countAllTransactions(src.id), 4);
      }

      // Real atomic merge moves all 4 rows and removes src.
      final mergeRes = await repos.categories.mergeCategories(
        sourceId: src.id,
        targetId: dst.id,
      ) as CategoryActionSuccess;
      expect(mergeRes.movedCount, 4);
      expect(await repos.categories.getById(src.id), isNull);
      expect(await repos.categories.countAllTransactions(dst.id), 5);

      final allIncludingDeleted = await repos.transactions
          .watchTransactions(const TransactionQueryFilter(includeDeleted: true))
          .first;
      expect(
        allIncludingDeleted.where((t) => t.categoryId == dst.id),
        hasLength(5),
      );

      // Delete with move to "Needs category" (null) moves all 5 rows and rolls back cleanly.
      if (installBeforeCommitHook != null) {
        installBeforeCommitHook(repos, () {
          throw StateError('Simulated delete failure');
        });
        await expectLater(
          () => repos.categories.deleteCategory(id: dst.id),
          throwsStateError,
        );
        installBeforeCommitHook(repos, null);
        expect(await repos.categories.getById(dst.id), isNotNull);
        expect(await repos.categories.countAllTransactions(dst.id), 5);
      }

      final delRes = await repos.categories.deleteCategory(
        id: dst.id,
      ) as CategoryActionSuccess;
      expect(delRes.movedCount, 5);
      expect(await repos.categories.getById(dst.id), isNull);

      final afterDelete = await repos.transactions
          .watchTransactions(const TransactionQueryFilter(includeDeleted: true))
          .first;
      expect(
        afterDelete.where((t) => t.type != TransactionType.income),
        everyElement(
          isA<Transaction>().having((t) => t.categoryId, 'categoryId', isNull),
        ),
      );
    });

    test(
      'category management: rename preserves icon, detects active & archived duplicates, icon update, archive/restore',
      () async {
        final accounts = await repos.accounts.ensureDefaults();
        final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);

        final foodRes =
            await repos.transactions.saveTransaction(
                  TransactionDraft(
                    type: TransactionType.expense,
                    amount: Money.fromRupees(200),
                    occurredOn: LocalDate(2026, 12, 10),
                    accountId: upi.id,
                    note: 'Lunch',
                  ),
                  newCategory: const NewCategoryInput(
                    name: 'Food',
                    iconKey: 'food_dining',
                  ),
                )
                as SaveTransactionSuccess;
        final food = foodRes.resolvedCategory!;

        final snacksRes =
            await repos.transactions.saveTransaction(
                  TransactionDraft(
                    type: TransactionType.expense,
                    amount: Money.fromRupees(80),
                    occurredOn: LocalDate(2026, 12, 11),
                    accountId: upi.id,
                    note: 'Samosa',
                  ),
                  newCategory: const NewCategoryInput(
                    name: 'Snacks',
                    iconKey: 'tag',
                  ),
                )
                as SaveTransactionSuccess;
        final snacks = snacksRes.resolvedCategory!;

        // Same name under income is independent (no collision across kinds).
        final incomeFoodRes =
            await repos.transactions.saveTransaction(
                  TransactionDraft(
                    type: TransactionType.income,
                    amount: Money.fromRupees(500),
                    occurredOn: LocalDate(2026, 12, 12),
                    accountId: upi.id,
                    note: 'Meal stipend',
                  ),
                  newCategory: const NewCategoryInput(
                    name: 'Food',
                    iconKey: 'coin',
                  ),
                )
                as SaveTransactionSuccess;
        expect(incomeFoodRes.resolvedCategory!.kind, CategoryKind.income);

        // Rename preserves iconKey and updates nameKey.
        final renamed =
            await repos.categories.renameCategory(
                  id: food.id,
                  newName: '  Meals & Dining! ',
                )
                as CategoryActionSuccess;
        expect(renamed.category!.name, 'Meals & Dining!');
        expect(renamed.category!.nameKey, 'meals and dining');
        expect(renamed.category!.iconKey, 'food_dining');

        // Empty rename fails.
        final emptyRename =
            await repos.categories.renameCategory(id: food.id, newName: '  ! ')
                as CategoryActionFailure;
        expect(emptyRename.kind, CategoryErrorKind.emptyName);

        // Duplicate rename (active same-kind) returns conflictingCategory.
        final dupActive =
            await repos.categories.renameCategory(
                  id: snacks.id,
                  newName: 'meals & dining',
                )
                as CategoryActionFailure;
        expect(dupActive.kind, CategoryErrorKind.duplicateName);
        expect(dupActive.conflictingCategory?.id, food.id);

        // Change icon updates iconKey only.
        final iconUpdated =
            await repos.categories.updateCategoryIcon(
                  id: snacks.id,
                  iconKey: 'games',
                )
                as CategoryActionSuccess;
        expect(iconUpdated.category!.iconKey, 'games');
        expect(iconUpdated.category!.name, 'Snacks');

        // Archive hides from default watchCategories / watchUsage but keeps in includeArchived.
        await repos.categories.archiveCategory(food.id);
        final activeCats = await repos.categories
            .watchCategories(kind: CategoryKind.expense)
            .first;
        expect(activeCats.map((c) => c.id), [snacks.id]);
        final allCats = await repos.categories
            .watchCategories(kind: CategoryKind.expense, includeArchived: true)
            .first;
        expect(allCats.map((c) => c.id).toSet(), {food.id, snacks.id});
        final activeUsage = await repos.categories
            .watchUsage(kind: CategoryKind.expense)
            .first;
        expect(activeUsage.map((u) => u.category.id), [snacks.id]);

        // Duplicate rename against an ARCHIVED same-kind category is also caught.
        final dupArchived =
            await repos.categories.renameCategory(
                  id: snacks.id,
                  newName: 'Meals and Dining',
                )
                as CategoryActionFailure;
        expect(dupArchived.kind, CategoryErrorKind.duplicateName);
        expect(dupArchived.conflictingCategory?.id, food.id);
        expect(dupArchived.conflictingCategory?.isArchived, isTrue);

        // Restore brings it back to active lists.
        await repos.categories.unarchiveCategory(food.id);
        final restoredCats = await repos.categories
            .watchCategories(kind: CategoryKind.expense)
            .first;
        expect(restoredCats.map((c) => c.id).toSet(), {food.id, snacks.id});
      },
    );

    test(
      'category merge and delete move ALL rows (active, voided, soft-deleted, refunds) atomically with rollback',
      () async {
        final accounts = await repos.accounts.ensureDefaults();
        final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);

        final srcRes =
            await repos.transactions.saveTransaction(
                  TransactionDraft(
                    type: TransactionType.expense,
                    amount: Money.fromRupees(300),
                    occurredOn: LocalDate(2026, 12, 10),
                    accountId: upi.id,
                    note: 'Active expense',
                  ),
                  newCategory: const NewCategoryInput(name: 'SrcCat'),
                )
                as SaveTransactionSuccess;
        final src = srcRes.resolvedCategory!;

        final dstRes =
            await repos.transactions.saveTransaction(
                  TransactionDraft(
                    type: TransactionType.expense,
                    amount: Money.fromRupees(100),
                    occurredOn: LocalDate(2026, 12, 11),
                    accountId: upi.id,
                    note: 'Target expense',
                  ),
                  newCategory: const NewCategoryInput(name: 'DstCat'),
                )
                as SaveTransactionSuccess;
        final dst = dstRes.resolvedCategory!;

        final incomeRes =
            await repos.transactions.saveTransaction(
                  TransactionDraft(
                    type: TransactionType.income,
                    amount: Money.fromRupees(1000),
                    occurredOn: LocalDate(2026, 12, 11),
                    accountId: upi.id,
                    note: 'Pay',
                  ),
                  newCategory: const NewCategoryInput(name: 'Salary'),
                )
                as SaveTransactionSuccess;
        final salary = incomeRes.resolvedCategory!;

        // Add refund (with explicit categoryId), voided, and soft-deleted rows in src.
        await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.refund,
            amount: Money.fromRupees(50),
            occurredOn: LocalDate(2026, 12, 12),
            accountId: upi.id,
            categoryId: src.id,
            refundOfId: srcRes.transaction.id,
            note: 'Partial refund',
          ),
        );
        final voidedTx =
            (await repos.transactions.saveTransaction(
                      TransactionDraft(
                        type: TransactionType.expense,
                        amount: Money.fromRupees(40),
                        occurredOn: LocalDate(2026, 12, 12),
                        accountId: upi.id,
                        categoryId: src.id,
                        note: 'Voided',
                      ),
                    )
                    as SaveTransactionSuccess)
                .transaction;
        await repos.transactions.markVoided(voidedTx.id);

        final deletedTx =
            (await repos.transactions.saveTransaction(
                      TransactionDraft(
                        type: TransactionType.expense,
                        amount: Money.fromRupees(60),
                        occurredOn: LocalDate(2026, 12, 12),
                        accountId: upi.id,
                        categoryId: src.id,
                        note: 'Deleted',
                      ),
                    )
                    as SaveTransactionSuccess)
                .transaction;
        await repos.transactions.softDelete(deletedTx.id);

        // countAllTransactions counts ALL 4 rows in src (active, refund, voided, deleted).
        expect(await repos.categories.countAllTransactions(src.id), 4);

        // Cross-kind and self merge rejected.
        expect(
          ((await repos.categories.mergeCategories(
                    sourceId: src.id,
                    targetId: src.id,
                  ))
                  as CategoryActionFailure)
              .kind,
          CategoryErrorKind.invalidMergeTarget,
        );
        expect(
          ((await repos.categories.mergeCategories(
                    sourceId: src.id,
                    targetId: salary.id,
                  ))
                  as CategoryActionFailure)
              .kind,
          CategoryErrorKind.kindMismatch,
        );

        // Rollback proof on merge if hook is available.
        if (installBeforeCommitHook != null) {
          installBeforeCommitHook(repos, () {
            throw StateError('Simulated merge failure');
          });
          await expectLater(
            () => repos.categories.mergeCategories(
              sourceId: src.id,
              targetId: dst.id,
            ),
            throwsStateError,
          );
          installBeforeCommitHook(repos, null);
          expect(await repos.categories.getById(src.id), isNotNull);
          expect(await repos.categories.countAllTransactions(src.id), 4);
        }

        // Real atomic merge moves all 4 rows and removes src.
        final mergeRes =
            await repos.categories.mergeCategories(
                  sourceId: src.id,
                  targetId: dst.id,
                )
                as CategoryActionSuccess;
        expect(mergeRes.movedCount, 4);
        expect(await repos.categories.getById(src.id), isNull);
        expect(await repos.categories.countAllTransactions(dst.id), 5);

        final allIncludingDeleted = await repos.transactions
            .watchTransactions(
              const TransactionQueryFilter(includeDeleted: true),
            )
            .first;
        expect(
          allIncludingDeleted.where((t) => t.categoryId == dst.id),
          hasLength(5),
        );

        // Delete with move to "Needs category" (null) moves all 5 rows and rolls back cleanly.
        if (installBeforeCommitHook != null) {
          installBeforeCommitHook(repos, () {
            throw StateError('Simulated delete failure');
          });
          await expectLater(
            () => repos.categories.deleteCategory(id: dst.id),
            throwsStateError,
          );
          installBeforeCommitHook(repos, null);
          expect(await repos.categories.getById(dst.id), isNotNull);
          expect(await repos.categories.countAllTransactions(dst.id), 5);
        }

        final delRes =
            await repos.categories.deleteCategory(id: dst.id)
                as CategoryActionSuccess;
        expect(delRes.movedCount, 5);
        expect(await repos.categories.getById(dst.id), isNull);

        final afterDelete = await repos.transactions
            .watchTransactions(
              const TransactionQueryFilter(includeDeleted: true),
            )
            .first;
        expect(
          afterDelete.where((t) => t.type != TransactionType.income),
          everyElement(
            isA<Transaction>().having((t) => t.categoryId, 'categoryId', isNull),
          ),
        );
      },
    );
  });
}
