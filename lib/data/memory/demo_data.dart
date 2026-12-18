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
    iconKey: 'briefcase',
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
    iconKey: 'laptop',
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
    iconKey: 'utensils',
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
          icon: 'shopping-basket',
        ),
        (
          daysAgo: 81,
          rupees: 40,
          paise: 0,
          useCash: true,
          note: 'Morning cutting chai and bun',
          category: 'Coffee & Chai',
          icon: 'coffee',
        ),
        (
          daysAgo: 78,
          rupees: 899,
          paise: 0,
          useCash: false,
          note: 'Broadband fiber bill',
          category: 'Bills & Recharge',
          icon: 'receipt',
        ),
        (
          daysAgo: 73,
          rupees: 145,
          paise: 0,
          useCash: false,
          note: 'Metro card topup',
          category: 'Transport',
          icon: 'train',
        ),
        (
          daysAgo: 69,
          rupees: 360,
          paise: 0,
          useCash: false,
          note: 'Pharmacy vitamins',
          category: 'Health & Care',
          icon: 'heart-pulse',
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
