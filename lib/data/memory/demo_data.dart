import 'dart:math';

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
    iconKey: 'salary',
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
    iconKey: 'freelance',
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
          category: 'Food & Dining',
          icon: null,
        ),
        (
          daysAgo: 78,
          rupees: 899,
          paise: 0,
          useCash: false,
          note: 'Broadband fiber bill',
          category: 'Internet & Subscriptions',
          icon: 'internet_subscriptions',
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
          category: 'Health (Medicines)',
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
          category: 'Food & Dining',
          icon: null,
        ),
        (
          daysAgo: 42,
          rupees: 719,
          paise: 0,
          useCash: false,
          note: 'Prepaid mobile recharge',
          category: 'Bills & Utilities',
          icon: 'bills_utilities',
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
          category: 'Food & Dining',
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
          category: 'Health (Medicines)',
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
          category: 'Bills & Utilities',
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
          category: 'Food & Dining',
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
      name: 'Personal Care',
      icon: 'personal_care',
      notes: [
        'Haircut and grooming',
        'Face wash and sunscreen',
        'Soaps and shampoo',
        'Grooming essentials',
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
      name: 'Bills & Utilities',
      icon: 'bills_utilities',
      notes: [
        'Electricity BESCOM bill',
        'Prepaid mobile recharge',
        'Gas cylinder refill',
        'Water utility bill',
      ],
    ),
    (
      name: 'Health (Medicines)',
      icon: 'health',
      notes: [
        'Pharmacy medicines',
        'Clinic consultation',
        'Vitamins refill',
        'First-aid essentials',
      ],
    ),
    (
      name: 'Shopping & Clothing',
      icon: 'shopping_clothing',
      notes: [
        'Amazon household item',
        'Cotton shirts',
        'Myntra essentials',
        'Everyday footwear',
      ],
    ),
    (
      name: 'Social',
      icon: 'social',
      notes: ['Movie tickets', 'Weekend outing', 'Team lunch', 'Concert pass'],
    ),
  ];

  const incomeCategories = <({String name, String icon, List<String> notes})>[
    (
      name: 'Salary',
      icon: 'salary',
      notes: ['Monthly salary credit', 'Performance bonus'],
    ),
    (
      name: 'Freelance',
      icon: 'freelance',
      notes: ['Design consultation invoice', 'Website audit fee'],
    ),
    (
      name: 'Pocket Money',
      icon: 'pocket_money',
      notes: ['Monthly allowance', 'Family pocket money'],
    ),
    (
      name: 'Repayment',
      icon: 'debt_return',
      notes: ['Friend repaid dinner split', 'Shared trip repayment'],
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
        'Personal Care' => 90 + rng.nextInt(550),
        'Transport' => 20 + rng.nextInt(380),
        'Bills & Utilities' => 299 + rng.nextInt(2400),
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
