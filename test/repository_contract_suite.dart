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

      // Keyword hints updated from transaction notes.
      final hints = await repos.keywordHints.getHintsForTokens(['biryani']);
      expect(hints, hasLength(1));
      expect(hints.single.categoryId, createdCategory.id);
      expect(hints.single.hits, 2);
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

    test('saveTransaction rejectedCategoryId decrements rejected hints atomically and removes row at zero', () async {
      final accounts = await repos.accounts.ensureDefaults();
      final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);

      // Save "chai" twice under Snacks so hits = 2 for "chai".
      for (var i = 0; i < 2; i++) {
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
      }

      final catsAfterSeed = await repos.categories.watchCategories().first;
      final snacksId = catsAfterSeed.single.id;
      var hints = await repos.keywordHints.getHintsForTokens(['chai']);
      expect(hints.single.categoryId, snacksId);
      expect(hints.single.hits, 2);

      // User overrides suggested Snacks -> Food & Dining via saveTransaction(..., rejectedCategoryId: snacksId).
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
      final foodId =
          (overrideResult as SaveTransactionSuccess).resolvedCategory!.id;

      hints = await repos.keywordHints.getHintsForTokens(['chai']);
      final snacksHintAfterFirstReject = hints.singleWhere(
        (h) => h.categoryId == snacksId,
      );
      final foodHint = hints.singleWhere((h) => h.categoryId == foodId);
      expect(snacksHintAfterFirstReject.hits, 1);
      expect(foodHint.hits, 1);

      // User rejects Snacks again while saving as "Needs category" (categoryId: null).
      final needsCatResult = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(15),
          occurredOn: LocalDate(2026, 12, 12),
          accountId: upi.id,
          note: 'Evening chai',
        ),
        rejectedCategoryId: snacksId,
      );
      expect(needsCatResult, isA<SaveTransactionSuccess>());

      // Hits reached 0 so Snacks row is removed cleanly (never negative).
      hints = await repos.keywordHints.getHintsForTokens(['chai']);
      expect(hints.where((h) => h.categoryId == snacksId), isEmpty);

      // Rejecting again when hits are already zero remains a safe no-op.
      final extraReject = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(15),
          occurredOn: LocalDate(2026, 12, 13),
          accountId: upi.id,
          note: 'Evening chai',
        ),
        rejectedCategoryId: snacksId,
      );
      expect(extraReject, isA<SaveTransactionSuccess>());
      hints = await repos.keywordHints.getHintsForTokens(['chai']);
      expect(hints.where((h) => h.categoryId == snacksId), isEmpty);
    });
  });
}
