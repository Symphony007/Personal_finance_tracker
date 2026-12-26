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

/// Builds the deterministic "Sample mode" dataset covering ~2.5–3 months
/// relative to [clock] (`today`), using **every** ready-made category and icon
/// (all 15 Spent presets + all 4 Received presets), both account types (`Cash`
/// and `UPI`), transfers in both directions, partial refunds, `"Needs category"`
/// entries, a voided payment, spends under ₹50, and one soft-deleted entry.
Future<KoshyaRepositories> buildSampleModeRepositories({
  Clock? clock,
  int seed = 20261226,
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

  final categoryIds = <String, String>{};

  Future<Transaction> save(
    TransactionDraft draft, {
    String? categoryName,
    String? iconKey,
  }) async {
    final existingId = categoryName == null ? null : categoryIds[categoryName];
    final effectiveDraft = existingId == null
        ? draft
        : TransactionDraft(
            id: draft.id,
            type: draft.type,
            status: draft.status,
            amount: draft.amount,
            occurredOn: draft.occurredOn,
            occurredTime: draft.occurredTime,
            accountId: draft.accountId,
            toAccountId: draft.toAccountId,
            categoryId: existingId,
            refundOfId: draft.refundOfId,
            note: draft.note,
            source: draft.source,
          );
    final result = await repos.transactions.saveTransaction(
      effectiveDraft,
      newCategory: (categoryName == null || existingId != null)
          ? null
          : NewCategoryInput(name: categoryName, iconKey: iconKey),
    );
    return switch (result) {
      SaveTransactionSuccess(:final transaction) => () {
        if (categoryName != null &&
            existingId == null &&
            transaction.categoryId != null) {
          categoryIds[categoryName] = transaction.categoryId!;
        }
        return transaction;
      }(),
      SaveTransactionFailure(:final message) => throw StateError(
        'Sample mode seed failed: $message',
      ),
    };
  }

  // 1) All 4 Received ready-made categories & icons.
  const receivedEntries =
      <
        ({
          int daysAgo,
          int rupees,
          int paise,
          bool useCash,
          String note,
          String category,
          String icon,
        })
      >[
        (
          daysAgo: 63,
          rupees: 68500,
          paise: 0,
          useCash: false,
          note: 'Monthly salary credit',
          category: 'Salary',
          icon: 'salary',
        ),
        (
          daysAgo: 32,
          rupees: 68500,
          paise: 0,
          useCash: false,
          note: 'Monthly salary credit',
          category: 'Salary',
          icon: 'salary',
        ),
        (
          daysAgo: 3,
          rupees: 68500,
          paise: 0,
          useCash: false,
          note: 'Monthly salary credit',
          category: 'Salary',
          icon: 'salary',
        ),
        (
          daysAgo: 19,
          rupees: 12500,
          paise: 0,
          useCash: false,
          note: 'UI design consultation invoice',
          category: 'Freelance',
          icon: 'freelance',
        ),
        (
          daysAgo: 48,
          rupees: 3000,
          paise: 0,
          useCash: true,
          note: 'Monthly pocket money',
          category: 'Pocket Money',
          icon: 'pocket_money',
        ),
        (
          daysAgo: 8,
          rupees: 1400,
          paise: 0,
          useCash: false,
          note: 'Friend repaid dinner split',
          category: 'Repayment',
          icon: 'debt_return',
        ),
      ];

  for (var i = 0; i < receivedEntries.length; i++) {
    final item = receivedEntries[i];
    await save(
      TransactionDraft(
        type: TransactionType.income,
        amount: Money.fromRupees(item.rupees, item.paise),
        occurredOn: today.addDays(-item.daysAgo),
        occurredTime: LocalTime(10 + (i % 7), (10 + i * 11) % 60),
        accountId: item.useCash ? cash.id : upi.id,
        note: item.note,
      ),
      categoryName: item.category,
      iconKey: item.icon,
    );
  }

  // 2) Two refundable expenses (Food & Dining + Shopping & Clothing).
  final refundableLunch = await save(
    TransactionDraft(
      type: TransactionType.expense,
      amount: Money.fromRupees(480),
      occurredOn: today.addDays(-12),
      occurredTime: LocalTime(13, 35),
      accountId: upi.id,
      note: 'Swiggy lunch order',
    ),
    categoryName: 'Food & Dining',
    iconKey: 'food_dining',
  );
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

  final refundableShirts = await save(
    TransactionDraft(
      type: TransactionType.expense,
      amount: Money.fromRupees(1899),
      occurredOn: today.addDays(-44),
      occurredTime: LocalTime(15, 10),
      accountId: upi.id,
      note: 'Myntra cotton shirts',
    ),
    categoryName: 'Shopping & Clothing',
    iconKey: 'shopping_clothing',
  );
  await save(
    TransactionDraft(
      type: TransactionType.refund,
      amount: Money.fromRupees(450),
      occurredOn: today.addDays(-38),
      occurredTime: LocalTime(11, 25),
      accountId: upi.id,
      categoryId: refundableShirts.categoryId,
      refundOfId: refundableShirts.id,
      note: 'Returned one shirt size mismatch',
    ),
  );

  // 3) All 15 Spent ready-made categories & icons + "Needs category" entries.
  const expenseEntries =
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
          daysAgo: 82,
          rupees: 40,
          paise: 0,
          useCash: true,
          note: 'Morning cutting chai and bun',
          category: 'Food & Dining',
          icon: 'food_dining',
        ),
        (
          daysAgo: 79,
          rupees: 1420,
          paise: 50,
          useCash: false,
          note: 'DMart monthly groceries',
          category: 'Groceries',
          icon: 'groceries',
        ),
        (
          daysAgo: 76,
          rupees: 899,
          paise: 0,
          useCash: false,
          note: 'Broadband fiber bill',
          category: 'Internet & Subscriptions',
          icon: 'internet_subscriptions',
        ),
        (
          daysAgo: 74,
          rupees: 145,
          paise: 0,
          useCash: false,
          note: 'Metro card topup',
          category: 'Transport',
          icon: 'transport',
        ),
        (
          daysAgo: 71,
          rupees: 649,
          paise: 0,
          useCash: false,
          note: 'Dart programming book',
          category: 'Education',
          icon: 'education',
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
          daysAgo: 67,
          rupees: 780,
          paise: 0,
          useCash: false,
          note: 'Kitchen jars and detergent',
          category: 'Household',
          icon: 'household',
        ),
        (
          daysAgo: 64,
          rupees: 25,
          paise: 0,
          useCash: true,
          note: 'BMTC bus ticket',
          category: 'Transport',
          icon: 'transport',
        ),
        (
          daysAgo: 61,
          rupees: 1200,
          paise: 0,
          useCash: false,
          note: 'Monthly gym membership',
          category: 'Fitness & Sports',
          icon: 'fitness_sports',
        ),
        (
          daysAgo: 59,
          rupees: 640,
          paise: 0,
          useCash: false,
          note: 'Dinner at darshini',
          category: 'Food & Dining',
          icon: 'food_dining',
        ),
        (
          daysAgo: 55,
          rupees: 320,
          paise: 0,
          useCash: true,
          note: 'Haircut and grooming',
          category: 'Personal Care',
          icon: 'personal_care',
        ),
        (
          daysAgo: 52,
          rupees: 1180,
          paise: 75,
          useCash: false,
          note: 'Zepto fresh vegetables',
          category: 'Groceries',
          icon: 'groceries',
        ),
        (
          daysAgo: 50,
          rupees: 499,
          paise: 0,
          useCash: false,
          note: 'Indie PC game sale',
          category: 'Games',
          icon: 'games',
        ),
        (
          daysAgo: 46,
          rupees: 119,
          paise: 0,
          useCash: false,
          note: 'Music streaming plan',
          category: 'Internet & Subscriptions',
          icon: 'internet_subscriptions',
        ),
        (
          daysAgo: 41,
          rupees: 719,
          paise: 0,
          useCash: false,
          note: 'Prepaid mobile recharge',
          category: 'Bills & Utilities',
          icon: 'bills_utilities',
        ),
        (
          daysAgo: 39,
          rupees: 899,
          paise: 0,
          useCash: false,
          note: 'USB-C fast charging cable',
          category: 'Tech & Gadgets',
          icon: 'tech_gadgets',
        ),
        (
          daysAgo: 37,
          rupees: 220,
          paise: 0,
          useCash: false,
          note: 'Auto ride from station',
          category: 'Transport',
          icon: 'transport',
        ),
        (
          daysAgo: 35,
          rupees: 720,
          paise: 0,
          useCash: false,
          note: 'Movie tickets with friends',
          category: 'Social',
          icon: 'social',
        ),
        (
          daysAgo: 30,
          rupees: 400,
          paise: 0,
          useCash: false,
          note: 'Badminton court booking',
          category: 'Fitness & Sports',
          icon: 'fitness_sports',
        ),
        (
          daysAgo: 28,
          rupees: 1650,
          paise: 0,
          useCash: false,
          note: 'BigBasket pantry restock',
          category: 'Groceries',
          icon: 'groceries',
        ),
        (
          daysAgo: 27,
          rupees: 999,
          paise: 0,
          useCash: false,
          note: 'Design course module',
          category: 'Education',
          icon: 'education',
        ),
        (
          daysAgo: 26,
          rupees: 460,
          paise: 0,
          useCash: true,
          note: 'Cleaning supplies refill',
          category: 'Household',
          icon: 'household',
        ),
        (
          daysAgo: 24,
          rupees: 490,
          paise: 0,
          useCash: false,
          note: 'Clinic consultation',
          category: 'Health (Medicines)',
          icon: 'health',
        ),
        (
          daysAgo: 22,
          rupees: 45,
          paise: 0,
          useCash: true,
          note: 'Bakery veg puff',
          category: 'Food & Dining',
          icon: 'food_dining',
        ),
        (
          daysAgo: 20,
          rupees: 540,
          paise: 0,
          useCash: false,
          note: 'Face wash and sunscreen',
          category: 'Personal Care',
          icon: 'personal_care',
        ),
        (
          daysAgo: 17,
          rupees: 350,
          paise: 0,
          useCash: true,
          note: 'Shoe repair and tailoring',
          category: 'Repairs & Services',
          icon: 'repairs_services',
        ),
        (
          daysAgo: 16,
          rupees: 899,
          paise: 0,
          useCash: false,
          note: 'Broadband fiber bill',
          category: 'Internet & Subscriptions',
          icon: 'internet_subscriptions',
        ),
        (
          daysAgo: 15,
          rupees: 1340,
          paise: 0,
          useCash: false,
          note: 'Electricity BESCOM bill',
          category: 'Bills & Utilities',
          icon: 'bills_utilities',
        ),
        (
          daysAgo: 14,
          rupees: 1299,
          paise: 0,
          useCash: false,
          note: 'Everyday footwear',
          category: 'Shopping & Clothing',
          icon: 'shopping_clothing',
        ),
        (
          daysAgo: 11,
          rupees: 580,
          paise: 0,
          useCash: false,
          note: 'Weekend cafe hangout',
          category: 'Social',
          icon: 'social',
        ),
        (
          daysAgo: 9,
          rupees: 185,
          paise: 50,
          useCash: false,
          note: 'Rapido auto commute',
          category: 'Transport',
          icon: 'transport',
        ),
        (
          daysAgo: 6,
          rupees: 40,
          paise: 0,
          useCash: true,
          note: 'Umbrella repair shop',
          category: 'Repairs & Services',
          icon: 'repairs_services',
        ),
        (
          daysAgo: 2,
          rupees: 780,
          paise: 0,
          useCash: false,
          note: 'Fresh fruit and dairy',
          category: 'Groceries',
          icon: 'groceries',
        ),
        (
          daysAgo: 1,
          rupees: 295,
          paise: 0,
          useCash: false,
          note: 'South Indian tiffin',
          category: 'Food & Dining',
          icon: 'food_dining',
        ),
        // Needs category entries (categoryId == null).
        (
          daysAgo: 18,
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

  for (var i = 0; i < expenseEntries.length; i++) {
    final item = expenseEntries[i];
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
      categoryName: item.category,
      iconKey: item.icon,
    );
  }

  // 4) Transfers in both directions.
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
  await save(
    TransactionDraft(
      type: TransactionType.transfer,
      amount: Money.fromRupees(500),
      occurredOn: today.addDays(-4),
      occurredTime: LocalTime(11, 45),
      accountId: cash.id,
      toAccountId: upi.id,
      note: 'Cash deposit to bank',
    ),
  );

  // 5) Voided payment (kept visible & labelled, excluded from totals).
  final toVoid = await save(
    TransactionDraft(
      type: TransactionType.expense,
      amount: Money.fromRupees(650),
      occurredOn: today.addDays(-5),
      occurredTime: LocalTime(19, 45),
      accountId: upi.id,
      note: 'Failed ticket checkout',
    ),
    categoryName: 'Transport',
    iconKey: 'transport',
  );
  await repos.transactions.markVoided(toVoid.id);

  // 6) Soft-deleted entry (excluded from default lists).
  final toDelete = await save(
    TransactionDraft(
      type: TransactionType.expense,
      amount: Money.fromRupees(95),
      occurredOn: today.addDays(-4),
      occurredTime: LocalTime(14, 10),
      accountId: upi.id,
      note: 'Duplicate entry removed',
    ),
    categoryName: 'Food & Dining',
    iconKey: 'food_dining',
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
