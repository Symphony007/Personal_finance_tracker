import 'dart:math';

import 'package:koshya/app/providers.dart';
import 'package:koshya/data/memory/in_memory_repositories.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/id_generator.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';

/// Builds the "Fresh install" dataset: default Cash & UPI accounts, zero
/// categories, and zero transactions.
Future<KoshyaRepositories> buildFreshInstallRepositories({
  Clock? clock,
  int seed = 701,
}) {
  return createInMemoryRepositories(
    clock: clock,
    idGenerator: RandomUuidGenerator(random: Random(seed)),
  );
}

/// Builds the deterministic "Lived-in" dataset covering ~3 months relative to
/// [clock] (`today`), with ~8 categories created strictly via saved
/// transactions, spends under ₹50, a refund, a Cash/UPI transfer, a voided
/// payment, "Needs category" records, and one soft-deleted transaction.
Future<KoshyaRepositories> buildLivedInRepositories({
  Clock? clock,
  int seed = 20261218,
}) async {
  final activeClock = clock ?? const SystemClock();
  final rng = Random(seed);
  final repos = await createInMemoryRepositories(
    clock: activeClock,
    idGenerator: RandomUuidGenerator(random: rng),
  );

  final accounts = await repos.accounts.ensureDefaults();
  final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);
  final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);
  final today = activeClock.today();

  Future<Transaction> save(
    TransactionDraft draft, {
    String? newCategoryName,
    String? iconKey,
  }) async {
    final result = await repos.transactions.saveTransaction(
      draft,
      newCategory: newCategoryName == null
          ? null
          : NewCategoryInput(name: newCategoryName, iconKey: iconKey),
    );
    return switch (result) {
      SaveTransactionSuccess(:final transaction) => transaction,
      SaveTransactionFailure(:final message) => throw StateError(
        'Demo data seed failed: $message',
      ),
    };
  }

  // Month offsets relative to today (~3 months: -85 .. 0 days).
  // 1) Income (~2 categories created via real saved transactions).
  await save(
    TransactionDraft(
      type: TransactionType.income,
      amount: Money.fromRupees(68500),
      occurredOn: today.addDays(-62),
      occurredTime: LocalTime(10, 15),
      accountId: upi.id,
      note: 'Monthly salary credit',
    ),
    newCategoryName: 'Salary',
    iconKey: 'wallet',
  );
  await save(
    TransactionDraft(
      type: TransactionType.income,
      amount: Money.fromRupees(68500),
      occurredOn: today.addDays(-31),
      occurredTime: LocalTime(10, 20),
      accountId: upi.id,
      note: 'Monthly salary credit',
    ),
    newCategoryName: 'Salary',
  );
  await save(
    TransactionDraft(
      type: TransactionType.income,
      amount: Money.fromRupees(68500),
      occurredOn: today.addDays(-3),
      occurredTime: LocalTime(10, 10),
      accountId: upi.id,
      note: 'Monthly salary credit',
    ),
    newCategoryName: 'Salary',
  );
  await save(
    TransactionDraft(
      type: TransactionType.income,
      amount: Money.fromRupees(12500),
      occurredOn: today.addDays(-18),
      occurredTime: LocalTime(16, 40),
      accountId: upi.id,
      note: 'UI design consultation invoice',
    ),
    newCategoryName: 'Freelance',
    iconKey: 'tech_gadgets',
  );

  // 2) Core daily expenses (~6 expense categories = 8 total categories).
  final refundableLunch = await save(
    TransactionDraft(
      type: TransactionType.expense,
      amount: Money.fromRupees(480),
      occurredOn: today.addDays(-12),
      occurredTime: LocalTime(13, 35),
      accountId: upi.id,
      note: 'Swiggy lunch order',
    ),
    newCategoryName: 'Food & Dining',
    iconKey: 'food_dining',
  );

  // Partial refund on the Swiggy lunch order, reusing Food & Dining.
  await save(
    TransactionDraft(
      type: TransactionType.refund,
      amount: Money.fromRupees(120),
      occurredOn: today.addDays(-10),
      occurredTime: LocalTime(18, 05),
      accountId: upi.id,
      categoryId: refundableLunch.categoryId,
      refundOfId: refundableLunch.id,
      note: 'Swiggy missing item refund',
    ),
  );

  const scheduledExpenses =
      <
        ({
          int daysAgo,
          int rupees,
          int paise,
          bool useCash,
          String note,
          String? category,
          String? icon,
        })
      >[
        (
          daysAgo: 85,
          rupees: 1420,
          paise: 50,
          useCash: false,
          note: 'DMart monthly groceries',
          category: 'Groceries',
          icon: 'groceries',
        ),
        (
          daysAgo: 81,
          rupees: 40,
          paise: 0,
          useCash: true,
          note: 'Morning cutting chai and bun',
          category: 'Coffee & Chai',
          icon: 'food_dining',
        ),
        (
          daysAgo: 78,
          rupees: 899,
          paise: 0,
          useCash: false,
          note: 'Broadband fiber bill',
          category: 'Bills & Recharge',
          icon: 'bills_utilities',
        ),
        (
          daysAgo: 73,
          rupees: 145,
          paise: 0,
          useCash: false,
          note: 'Metro card topup',
          category: 'Transport',
          icon: 'transport',
        ),
        (
          daysAgo: 69,
          rupees: 360,
          paise: 0,
          useCash: false,
          note: 'Pharmacy vitamins',
          category: 'Health & Care',
          icon: 'health',
        ),
        (
          daysAgo: 64,
          rupees: 25,
          paise: 0,
          useCash: true,
          note: 'BMTC bus ticket',
          category: 'Transport',
          icon: null,
        ),
        (
          daysAgo: 58,
          rupees: 640,
          paise: 0,
          useCash: false,
          note: 'Dinner with friends at darshini',
          category: 'Food & Dining',
          icon: null,
        ),
        (
          daysAgo: 53,
          rupees: 1180,
          paise: 75,
          useCash: false,
          note: 'Zepto fresh vegetables',
          category: 'Groceries',
          icon: null,
        ),
        (
          daysAgo: 47,
          rupees: 15,
          paise: 0,
          useCash: true,
          note: 'Evening masala chai',
          category: 'Coffee & Chai',
          icon: null,
        ),
        (
          daysAgo: 42,
          rupees: 719,
          paise: 0,
          useCash: false,
          note: 'Prepaid mobile recharge',
          category: 'Bills & Recharge',
          icon: null,
        ),
        (
          daysAgo: 37,
          rupees: 220,
          paise: 0,
          useCash: false,
          note: 'Auto ride from station',
          category: 'Transport',
          icon: null,
        ),
        (
          daysAgo: 33,
          rupees: 35,
          paise: 0,
          useCash: true,
          note: 'Tender coconut stall',
          category: 'Coffee & Chai',
          icon: null,
        ),
        (
          daysAgo: 28,
          rupees: 1650,
          paise: 0,
          useCash: false,
          note: 'BigBasket pantry restock',
          category: 'Groceries',
          icon: null,
        ),
        (
          daysAgo: 24,
          rupees: 490,
          paise: 0,
          useCash: false,
          note: 'Clinic consultation',
          category: 'Health & Care',
          icon: null,
        ),
        (
          daysAgo: 21,
          rupees: 45,
          paise: 0,
          useCash: true,
          note: 'Bakery veg puff',
          category: 'Food & Dining',
          icon: null,
        ),
        (
          daysAgo: 15,
          rupees: 1340,
          paise: 0,
          useCash: false,
          note: 'Electricity BESCOM bill',
          category: 'Bills & Recharge',
          icon: null,
        ),
        (
          daysAgo: 9,
          rupees: 185,
          paise: 50,
          useCash: false,
          note: 'Rapido auto commute',
          category: 'Transport',
          icon: null,
        ),
        (
          daysAgo: 6,
          rupees: 30,
          paise: 0,
          useCash: true,
          note: 'Filter coffee',
          category: 'Coffee & Chai',
          icon: null,
        ),
        (
          daysAgo: 2,
          rupees: 780,
          paise: 0,
          useCash: false,
          note: 'Fresh fruit and dairy',
          category: 'Groceries',
          icon: null,
        ),
        (
          daysAgo: 1,
          rupees: 295,
          paise: 0,
          useCash: false,
          note: 'South Indian tiffin',
          category: 'Food & Dining',
          icon: null,
        ),
        // Needs category records (categoryId == null).
        (
          daysAgo: 19,
          rupees: 350,
          paise: 0,
          useCash: false,
          note: 'UPI paid to Ramesh',
          category: null,
          icon: null,
        ),
        (
          daysAgo: 7,
          rupees: 180,
          paise: 0,
          useCash: true,
          note: 'Local market misc',
          category: null,
          icon: null,
        ),
        (
          daysAgo: 0,
          rupees: 48,
          paise: 0,
          useCash: true,
          note: 'Corner store change',
          category: null,
          icon: null,
        ),
      ];

  for (var i = 0; i < scheduledExpenses.length; i++) {
    final item = scheduledExpenses[i];
    final minute = (15 + rng.nextInt(45)) % 60;
    final hour = 8 + (i % 13);
    await save(
      TransactionDraft(
        type: TransactionType.expense,
        amount: Money.fromRupees(item.rupees, item.paise),
        occurredOn: today.addDays(-item.daysAgo),
        occurredTime: LocalTime(hour, minute),
        accountId: item.useCash ? cash.id : upi.id,
        note: item.note,
      ),
      newCategoryName: item.category,
      iconKey: item.icon,
    );
  }

  // 3) Transfer between UPI and Cash.
  await save(
    TransactionDraft(
      type: TransactionType.transfer,
      amount: Money.fromRupees(2000),
      occurredOn: today.addDays(-14),
      occurredTime: LocalTime(17, 20),
      accountId: upi.id,
      toAccountId: cash.id,
      note: 'ATM cash withdrawal',
    ),
  );

  // 4) Voided payment (kept visible & labelled, excluded from totals).
  final toVoid = await save(
    TransactionDraft(
      type: TransactionType.expense,
      amount: Money.fromRupees(650),
      occurredOn: today.addDays(-5),
      occurredTime: LocalTime(19, 45),
      accountId: upi.id,
      note: 'Failed ticket checkout',
    ),
    newCategoryName: 'Transport',
  );
  await repos.transactions.markVoided(toVoid.id);

  // 5) Soft-deleted transaction (excluded from default watch queries).
  final toDelete = await save(
    TransactionDraft(
      type: TransactionType.expense,
      amount: Money.fromRupees(95),
      occurredOn: today.addDays(-4),
      occurredTime: LocalTime(14, 10),
      accountId: upi.id,
      note: 'Duplicate entry removed',
    ),
    newCategoryName: 'Food & Dining',
  );
  await repos.transactions.softDelete(toDelete.id);

  return repos;
}

/// Builds a deterministic "Heavy (5,000)" dataset spanning ~12 months relative
/// to [clock] (`today`), with a realistic mix of Spent, Received, Transfer,
/// Refund, voided, and "Needs category" entries for scrolling/filter tests.
Future<KoshyaRepositories> buildHeavyRepositories({
  Clock? clock,
  int count = 5000,
  int seed = 20261219,
}) async {
  final activeClock = clock ?? const SystemClock();
  final rng = Random(seed);
  final repos = await createInMemoryRepositories(
    clock: activeClock,
    idGenerator: RandomUuidGenerator(random: rng),
  );

  final accounts = await repos.accounts.ensureDefaults();
  final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);
  final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);
  final today = activeClock.today();

  Future<Transaction> save(
    TransactionDraft draft, {
    String? newCategoryName,
    String? iconKey,
  }) async {
    final result = await repos.transactions.saveTransaction(
      draft,
      newCategory: newCategoryName == null
          ? null
          : NewCategoryInput(name: newCategoryName, iconKey: iconKey),
    );
    return switch (result) {
      SaveTransactionSuccess(:final transaction) => transaction,
      SaveTransactionFailure(:final message) => throw StateError(
        'Heavy demo data seed failed: $message',
      ),
    };
  }

  const expenseCategories = <({String name, String icon, List<String> notes})>[
    (
      name: 'Food & Dining',
      icon: 'food_dining',
      notes: [
        'Swiggy lunch order',
        'Dinner with friends',
        'South Indian tiffin',
        'Zomato dinner bowl',
        'Bakery veg puff',
      ],
    ),
    (
      name: 'Groceries',
      icon: 'groceries',
      notes: [
        'DMart groceries',
        'Zepto vegetables',
        'BigBasket pantry',
        'Local kirana store',
        'Fresh fruit and dairy',
      ],
    ),
    (
      name: 'Coffee & Chai',
      icon: 'food_dining',
      notes: [
        'Morning cutting chai',
        'Evening masala chai',
        'Filter coffee',
        'Cold brew stop',
      ],
    ),
    (
      name: 'Transport',
      icon: 'transport',
      notes: [
        'Metro card topup',
        'Rapido auto commute',
        'Auto ride home',
        'BMTC bus pass',
        'Uber to office',
      ],
    ),
    (
      name: 'Bills & Recharge',
      icon: 'bills_utilities',
      notes: [
        'Broadband fiber bill',
        'Prepaid mobile recharge',
        'Electricity BESCOM bill',
        'Water utility bill',
      ],
    ),
    (
      name: 'Health & Care',
      icon: 'health',
      notes: [
        'Pharmacy medicines',
        'Clinic consultation',
        'Dental checkup',
        'Personal care essentials',
      ],
    ),
    (
      name: 'Shopping',
      icon: 'shopping_clothing',
      notes: [
        'Amazon household item',
        'Flipkart cables',
        'Myntra essentials',
        'Bookstore purchase',
      ],
    ),
    (
      name: 'Entertainment',
      icon: 'social',
      notes: [
        'Movie tickets',
        'Streaming subscription',
        'Weekend bowling',
        'Concert pass',
      ],
    ),
  ];

  const incomeCategories = <({String name, String icon, List<String> notes})>[
    (
      name: 'Salary',
      icon: 'wallet',
      notes: ['Monthly salary credit', 'Performance bonus'],
    ),
    (
      name: 'Freelance',
      icon: 'tech_gadgets',
      notes: ['Design consultation invoice', 'Website audit fee'],
    ),
    (
      name: 'Interest',
      icon: 'coin',
      notes: ['Savings interest credit', 'FD quarterly payout'],
    ),
  ];

  // Track resolved category IDs once created via saveTransaction so subsequent
  // rows reuse IDs directly without scanning by key every time.
  final expenseCategoryIds = <String, String>{};
  final incomeCategoryIds = <String, String>{};
  final refundableExpenses = <Transaction>[];

  for (var i = 0; i < count; i++) {
    final daysAgo = i < 12 ? (i ~/ 4) : (i * 364) ~/ count;
    final occurredOn = today.addDays(-daysAgo);
    final hasTime = i % 9 != 0;
    final occurredTime = hasTime
        ? LocalTime(7 + (rng.nextInt(15)), rng.nextInt(60))
        : null;
    final useCash = rng.nextInt(5) == 0;
    final account = useCash ? cash : upi;

    final bucket = i % 100;
    if (bucket < 5 && refundableExpenses.isNotEmpty) {
      // Transfer between UPI and Cash.
      final fromUpi = i % 2 == 0;
      await save(
        TransactionDraft(
          type: TransactionType.transfer,
          amount: Money.fromRupees(500 + (rng.nextInt(10) * 500)),
          occurredOn: occurredOn,
          occurredTime: occurredTime,
          accountId: fromUpi ? upi.id : cash.id,
          toAccountId: fromUpi ? cash.id : upi.id,
          note: fromUpi ? 'ATM cash withdrawal' : 'Cash deposit to bank',
        ),
      );
    } else if (bucket < 10) {
      // Income entry.
      final spec = incomeCategories[rng.nextInt(incomeCategories.length)];
      final existingId = incomeCategoryIds[spec.name];
      final note = spec.notes[rng.nextInt(spec.notes.length)];
      final rupees = spec.name == 'Salary'
          ? 68500
          : (spec.name == 'Freelance'
                ? 8000 + rng.nextInt(18) * 1000
                : 120 + rng.nextInt(900));
      final saved = await save(
        TransactionDraft(
          type: TransactionType.income,
          amount: Money.fromRupees(rupees, i % 7 == 0 ? 50 : 0),
          occurredOn: occurredOn,
          occurredTime: occurredTime,
          accountId: upi.id,
          categoryId: existingId,
          note: note,
        ),
        newCategoryName: existingId == null ? spec.name : null,
        iconKey: existingId == null ? spec.icon : null,
      );
      if (existingId == null && saved.categoryId != null) {
        incomeCategoryIds[spec.name] = saved.categoryId!;
      }
    } else if (bucket < 13 && refundableExpenses.isNotEmpty) {
      // Refund linked to an earlier confirmed expense (never exceeds amount).
      final target = refundableExpenses.removeLast();
      final refundPaise = target.amount.paise > 200
          ? target.amount.paise ~/ 2
          : target.amount.paise;
      await save(
        TransactionDraft(
          type: TransactionType.refund,
          amount: Money.fromPaise(refundPaise),
          occurredOn: occurredOn >= target.occurredOn
              ? occurredOn
              : target.occurredOn,
          occurredTime: occurredTime,
          accountId: target.accountId,
          categoryId: target.categoryId,
          refundOfId: target.id,
          note: 'Refund for ${target.note}',
        ),
      );
    } else {
      // Expense entry: ~6% left uncategorised ("Needs category").
      final uncategorised = i % 17 == 0;
      final spec = expenseCategories[rng.nextInt(expenseCategories.length)];
      final existingId = uncategorised ? null : expenseCategoryIds[spec.name];
      final note = uncategorised
          ? 'Misc merchant #${i + 1}'
          : spec.notes[rng.nextInt(spec.notes.length)];
      final rupees = switch (spec.name) {
        'Coffee & Chai' => 15 + rng.nextInt(140),
        'Transport' => 20 + rng.nextInt(380),
        'Bills & Recharge' => 299 + rng.nextInt(2400),
        'Groceries' => 120 + rng.nextInt(2800),
        _ => 45 + rng.nextInt(1800),
      };
      final paise = i % 6 == 0 ? 50 : (i % 11 == 0 ? 75 : 0);
      final amount = i == 0
          ? Money.fromRupees(450)
          : (i == 1
                ? Money.fromRupees(450, 50)
                : Money.fromRupees(rupees, paise));
      final saved = await save(
        TransactionDraft(
          type: TransactionType.expense,
          amount: amount,
          occurredOn: occurredOn,
          occurredTime: occurredTime,
          accountId: account.id,
          categoryId: existingId,
          note: note,
        ),
        newCategoryName: !uncategorised && existingId == null
            ? spec.name
            : null,
        iconKey: !uncategorised && existingId == null ? spec.icon : null,
      );
      if (!uncategorised && existingId == null && saved.categoryId != null) {
        expenseCategoryIds[spec.name] = saved.categoryId!;
      }
      if (i % 40 == 0 && refundableExpenses.length < 40) {
        refundableExpenses.add(saved);
      } else if (i % 97 == 0) {
        await repos.transactions.markVoided(saved.id);
      }
    }
  }

  return repos;
}

/// TSX reference constants matching `docs/design_reference/figma_make_original/src/ui.tsx`.
const List<String> kFigmaReferenceSavedCategories = <String>[
  'Food & Dining',
  'Groceries',
  'Transport',
  'Shopping',
  'Bills',
];
const List<String> kFigmaReferenceAccounts = <String>[
  'HDFC Savings',
  'Cash wallet',
  'SBI Salary',
];

/// Builds the "Figma reference" dataset mirroring `INITIAL_TX` and
/// `DEFAULT_SAVED` from `figma_make_original/src/ui.tsx` relative to [clock]
/// (defaulting to `2026-11-14` when pinned by conformance tests).
///
/// Uses the app's default `Cash` and `UPI` accounts so the Add sheet chips
/// match the rendered reference (`Today`, `Cash`, `UPI`) without altering
/// domain rules; `ACCOUNTS` (`HDFC Savings`, `Cash wallet`, `SBI Salary`) are
/// documented as a deviation until multi-account management arrives.
///
/// Categories are created strictly via saved transactions (no seeded rows,
/// no `"Other"`). `Amazon refund` links to an earlier `Amazon order` on
/// `today - 9 days` so domain refund invariants hold.
Future<KoshyaRepositories> buildFigmaReferenceRepositories({
  Clock? clock,
  int seed = 20261114,
}) async {
  final activeClock = clock ?? const SystemClock();
  final rng = Random(seed);
  final repos = await createInMemoryRepositories(
    clock: activeClock,
    idGenerator: RandomUuidGenerator(random: rng),
  );

  final accounts = await repos.accounts.ensureDefaults();
  final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);
  final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);
  final today = activeClock.today();

  Future<Transaction> save(
    TransactionDraft draft, {
    String? newCategoryName,
    String? iconKey,
  }) async {
    final result = await repos.transactions.saveTransaction(
      draft,
      newCategory: newCategoryName == null
          ? null
          : NewCategoryInput(name: newCategoryName, iconKey: iconKey),
    );
    return switch (result) {
      SaveTransactionSuccess(:final transaction) => transaction,
      SaveTransactionFailure(:final message) => throw StateError(
        'Figma reference seed failed: $message',
      ),
    };
  }

  // Off-screen prior expense so `Amazon refund` satisfies domain refund rules.
  final amazonOrder = await save(
    TransactionDraft(
      type: TransactionType.expense,
      amount: Money.fromRupees(1299),
      occurredOn: today.addDays(-9),
      occurredTime: LocalTime(11, 0),
      accountId: upi.id,
      note: 'Amazon order',
    ),
    newCategoryName: 'Shopping',
    iconKey: 'shopping_clothing',
  );

  // 10 Nov (today - 4 days)
  await save(
    TransactionDraft(
      type: TransactionType.expense,
      amount: Money.fromRupees(3240),
      occurredOn: today.addDays(-4),
      occurredTime: LocalTime(20, 15),
      accountId: upi.id,
      note: 'Dinner at Barbeque Nation',
    ),
    newCategoryName: 'Food & Dining',
    iconKey: 'food_dining',
  );

  // 12 Nov (today - 2 days) — order reversed by time DESC: refund, Jio, Auto
  await save(
    TransactionDraft(
      type: TransactionType.expense,
      amount: Money.fromRupees(40),
      occurredOn: today.addDays(-2),
      occurredTime: LocalTime(9, 10),
      accountId: cash.id,
      note: 'Auto rickshaw',
    ),
    newCategoryName: 'Transport',
    iconKey: 'transport',
  );
  await save(
    TransactionDraft(
      type: TransactionType.expense,
      amount: Money.fromRupees(799),
      occurredOn: today.addDays(-2),
      occurredTime: LocalTime(12, 30),
      accountId: upi.id,
      note: 'Jio recharge',
    ),
    newCategoryName: 'Bills',
    iconKey: 'bills_utilities',
  );
  await save(
    TransactionDraft(
      type: TransactionType.refund,
      amount: Money.fromRupees(1299),
      occurredOn: today.addDays(-2),
      occurredTime: LocalTime(16, 45),
      accountId: upi.id,
      categoryId: amazonOrder.categoryId,
      refundOfId: amazonOrder.id,
      note: 'Amazon refund',
    ),
  );

  // Yesterday (today - 1 day) — Salary, BigBasket, Move to cash
  await save(
    TransactionDraft(
      type: TransactionType.transfer,
      amount: Money.fromRupees(5000),
      occurredOn: today.addDays(-1),
      occurredTime: LocalTime(10, 0),
      accountId: upi.id,
      toAccountId: cash.id,
      note: 'Move to cash',
    ),
  );
  await save(
    TransactionDraft(
      type: TransactionType.expense,
      amount: Money.fromRupees(2486, 50),
      occurredOn: today.addDays(-1),
      occurredTime: LocalTime(14, 20),
      accountId: upi.id,
      note: 'BigBasket order',
    ),
    newCategoryName: 'Groceries',
    iconKey: 'groceries',
  );
  await save(
    TransactionDraft(
      type: TransactionType.income,
      amount: Money.fromRupees(85000),
      occurredOn: today.addDays(-1),
      occurredTime: LocalTime(18, 0),
      accountId: upi.id,
      note: 'Salary, Acme Pvt Ltd',
    ),
    newCategoryName: 'Salary',
    iconKey: 'coin',
  );

  // Today — Blue Tokai Coffee, Uber to office, Paid to R. Menon
  await save(
    TransactionDraft(
      type: TransactionType.expense,
      amount: Money.fromRupees(1150),
      occurredOn: today,
      occurredTime: LocalTime(9, 15),
      accountId: upi.id,
      note: 'Paid to R. Menon',
    ),
  );
  await save(
    TransactionDraft(
      type: TransactionType.expense,
      amount: Money.fromRupees(218),
      occurredOn: today,
      occurredTime: LocalTime(10, 30),
      accountId: upi.id,
      note: 'Uber to office',
    ),
    newCategoryName: 'Transport',
  );
  await save(
    TransactionDraft(
      type: TransactionType.expense,
      amount: Money.fromRupees(340),
      occurredOn: today,
      occurredTime: LocalTime(11, 45),
      accountId: upi.id,
      note: 'Blue Tokai Coffee',
    ),
    newCategoryName: 'Food & Dining',
  );

  return repos;
}

/// Preview-only pending detection items matching `DETECTED` in
/// `docs/design_reference/figma_src/App.tsx` lines 8–11. Never used by the
/// real app or Fresh/Lived-in presets.
const List<ReviewPreviewItem> kFigmaReferenceReviewItems = <ReviewPreviewItem>[
  ReviewPreviewItem(
    id: 1,
    title: 'Swiggy Instamart',
    amountPaise: 34900,
    sourceLabel: 'Detected from a bank message · Today',
    suggestedCategory: 'Groceries',
  ),
  ReviewPreviewItem(
    id: 2,
    title: 'Paid to Ravi K',
    amountPaise: 120000,
    sourceLabel: 'Detected from a UPI alert · Yesterday',
    suggestedCategory: 'Food & Dining',
  ),
];

/// Preview-only monthly series replicating `MONTHS` / `monthData` from
/// `docs/design_reference/figma_src/screens.tsx` lines 5–16 in integer paise.
List<ReferenceMonthSeries> buildFigmaReferenceMonthSeries() {
  ReferenceMonthSeries make(
    int year,
    int month,
    int days,
    int start,
    int today,
    int mi,
  ) {
    final spent = List<int>.generate(days, (i) {
      final d = i + 1;
      if (d < start || d > today) return 0;
      final rupees =
          ((180 + 1100 * sin(d * 1.7 + mi).abs()) / 10).round() * 10 +
          (d % 5 == 0 ? 1800 : 0);
      return rupees * 100;
    });
    final received = List<int>.generate(days, (i) {
      final d = i + 1;
      if (d < start || d > today) return 0;
      final rupees = mi == 0
          ? (d == 28 ? 82000 : (d == 12 ? 1500 : 0))
          : (d == 13 ? 85000 : (d == 12 ? 1299 : 0));
      return rupees * 100;
    });
    return ReferenceMonthSeries(
      month: YearMonth(year, month),
      dailySpentPaise: spent,
      dailyReceivedPaise: received,
      activeDay: today,
    );
  }

  return [make(2026, 10, 31, 3, 31, 0), make(2026, 11, 30, 1, 14, 1)];
}
