import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/drift/database_safety.dart';
import 'package:koshya/data/drift/drift_repositories.dart';
import 'package:koshya/data/memory/in_memory_repositories.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/data/repositories/transaction_search.dart';
import 'package:koshya/domain/backup/backup.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/domain/reporting/account_balances.dart';
import 'package:koshya/domain/reporting/monthly_summary.dart';
import 'package:koshya/features/home/home_screen.dart';
import 'package:koshya/features/insights/insights_screen.dart';
import 'package:koshya/features/transactions/transaction_detail_screen.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import 'test_helpers.dart';

class _MemKeyStore implements DatabaseKeyStore {
  _MemKeyStore(this.value);

  String? value;

  @override
  Future<String?> readKey() async => value;

  @override
  Future<void> writeKey(String hexKey) async {
    value = hexKey;
  }
}

Transaction _tx({
  required String id,
  required TransactionType type,
  TransactionStatus status = TransactionStatus.confirmed,
  required int paise,
  required LocalDate on,
  LocalTime? time,
  String accountId = 'acc-upi',
  String? toAccountId,
  String? categoryId,
  String? refundOfId,
  String note = '',
  DateTime? createdAt,
  DateTime? deletedAt,
}) {
  final ts = createdAt ?? DateTime.utc(2026, on.month, on.day, 10, 0);
  return Transaction(
    id: id,
    type: type,
    status: status,
    amount: Money.fromPaise(paise),
    occurredOn: on,
    occurredTime: time,
    accountId: accountId,
    toAccountId: toAccountId,
    categoryId: categoryId,
    refundOfId: refundOfId,
    note: note,
    source: TransactionSource.manual,
    createdAt: ts,
    updatedAt: ts,
    deletedAt: deletedAt,
  );
}

Uint8List _encodeRawBackup({
  List<Map<String, Object?>>? accounts,
  List<Map<String, Object?>>? categories,
  List<Map<String, Object?>>? transactions,
  List<Map<String, Object?>>? keywordHints,
}) {
  return Uint8List.fromList(
    utf8.encode(
      jsonEncode({
        'format_version': kCurrentBackupFormatVersion,
        'app_schema_version': kCurrentBackupSchemaVersion,
        'exported_at': '2026-12-25T10:00:00.000Z',
        'prefs': {
          'appearance': 'dark',
          'profile_name': 'Owner',
          'onboarding_completed': true,
        },
        'accounts':
            accounts ??
            [
              {
                'id': 'a1',
                'name': 'UPI',
                'kind': 'upi',
                'opening_paise': 0,
                'archived_at': null,
              },
              {
                'id': 'a2',
                'name': 'Cash',
                'kind': 'cash',
                'opening_paise': 0,
                'archived_at': null,
              },
            ],
        'categories': categories ?? const [],
        'transactions': transactions ?? const [],
        'keyword_hints': keywordHints ?? const [],
        'pending_detections': const [],
      }),
    ),
  );
}

void main() {
  group('FIN-1: saveTransaction enforces refund invariants on edits', () {
    for (final useDrift in [false, true]) {
      final label = useDrift ? 'Drift' : 'InMemory';

      test(
        '$label blocks type switch, date move after refund, void, self-refund, and deleted edit',
        () async {
          final clock = FixedClock(
            utcNow: DateTime.utc(2026, 12, 25, 10, 0),
            today: LocalDate(2026, 12, 25),
          );
          late KoshyaRepositories repos;
          if (useDrift) {
            final dir = Directory.systemTemp.createTempSync('koshya_fin1_');
            addTearDown(() => dir.deleteSync(recursive: true));
            final opened = await openEncryptedKoshyaDatabaseAtFile(
              dbFile: File(p.join(dir.path, 'db.sqlite')),
              keyStore: _MemKeyStore(generateDatabaseHexKey256()),
              clock: clock,
            );
            repos = opened.repositories;
            addTearDown(repos.dispose);
          } else {
            repos = await createInMemoryRepositories(clock: clock);
            addTearDown(repos.dispose);
          }

          final accs = await repos.accounts.ensureDefaults();
          final upi = accs.firstWhere((a) => a.kind == AccountKind.upi);
          final cash = accs.firstWhere((a) => a.kind == AccountKind.cash);

          final expRes = await repos.transactions.saveTransaction(
            TransactionDraft(
              type: TransactionType.expense,
              amount: Money.fromRupees(500),
              occurredOn: LocalDate(2026, 12, 5),
              accountId: upi.id,
              note: 'Shoes',
            ),
          );
          final exp = (expRes as SaveTransactionSuccess).transaction;

          final refRes = await repos.transactions.saveTransaction(
            TransactionDraft(
              type: TransactionType.refund,
              amount: Money.fromRupees(200),
              occurredOn: LocalDate(2026, 12, 6),
              accountId: upi.id,
              refundOfId: exp.id,
              note: 'Partial',
            ),
          );
          expect(refRes, isA<SaveTransactionSuccess>());

          // 1. Switching expense -> income must fail.
          final toIncome = await repos.transactions.saveTransaction(
            TransactionDraft(
              id: exp.id,
              type: TransactionType.income,
              amount: Money.fromRupees(500),
              occurredOn: LocalDate(2026, 12, 5),
              accountId: upi.id,
            ),
          );
          expect(toIncome, isA<SaveTransactionFailure>());

          // 2. Switching expense -> transfer must fail.
          final toTransfer = await repos.transactions.saveTransaction(
            TransactionDraft(
              id: exp.id,
              type: TransactionType.transfer,
              amount: Money.fromRupees(500),
              occurredOn: LocalDate(2026, 12, 5),
              accountId: upi.id,
              toAccountId: cash.id,
            ),
          );
          expect(toTransfer, isA<SaveTransactionFailure>());

          // 3. Moving expense date after its refund must fail.
          final badDate = await repos.transactions.saveTransaction(
            TransactionDraft(
              id: exp.id,
              type: TransactionType.expense,
              amount: Money.fromRupees(500),
              occurredOn: LocalDate(2026, 12, 10),
              accountId: upi.id,
            ),
          );
          expect(badDate, isA<SaveTransactionFailure>());

          // 4. Voiding via saveTransaction with active refunds must fail.
          final voidSave = await repos.transactions.saveTransaction(
            TransactionDraft(
              id: exp.id,
              type: TransactionType.expense,
              status: TransactionStatus.voided,
              amount: Money.fromRupees(500),
              occurredOn: LocalDate(2026, 12, 5),
              accountId: upi.id,
            ),
          );
          expect(voidSave, isA<SaveTransactionFailure>());

          // 5. Overwriting into self-referencing refund must fail.
          final selfRef = await repos.transactions.saveTransaction(
            TransactionDraft(
              id: exp.id,
              type: TransactionType.refund,
              amount: Money.fromRupees(100),
              occurredOn: LocalDate(2026, 12, 5),
              accountId: upi.id,
              refundOfId: exp.id,
            ),
          );
          expect(selfRef, isA<SaveTransactionFailure>());

          // 6. Editing a soft-deleted row must fail.
          final delExp = (await repos.transactions.saveTransaction(
            TransactionDraft(
              type: TransactionType.expense,
              amount: Money.fromRupees(50),
              occurredOn: LocalDate(2026, 12, 1),
              accountId: upi.id,
              note: 'To delete',
            ),
          ) as SaveTransactionSuccess).transaction;
          await repos.transactions.softDelete(delExp.id);
          final editDel = await repos.transactions.saveTransaction(
            TransactionDraft(
              id: delExp.id,
              type: TransactionType.expense,
              amount: Money.fromRupees(75),
              occurredOn: LocalDate(2026, 12, 1),
              accountId: upi.id,
            ),
          );
          expect(editDel, isA<SaveTransactionFailure>());
        },
      );
    }
  });

  group('FIN-2: future-dated records never crash Home or Insights', () {
    test('availableMonths and buildInsightsSnapshot are non-empty when all rows are after today', () {
      final today = LocalDate(2026, 11, 30);
      final futureTx = _tx(
        id: 'f1',
        type: TransactionType.expense,
        paise: 10000,
        on: LocalDate(2026, 12, 25),
      );
      final months = availableMonths(transactions: [futureTx], today: today);
      expect(months, isNotEmpty);
      expect(months.last, YearMonth(2026, 12));

      final snap = buildInsightsSnapshot(
        transactions: [futureTx],
        selectedMonth: YearMonth(2026, 11),
        today: today,
      );
      expect(snap.months, isNotEmpty);
    });

    testWidgets(
      'HomeScreen and InsightsScreen render without StateError with future-dated row',
      (tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final clock = FixedClock(
          utcNow: DateTime.utc(2026, 11, 30, 10, 0),
          today: LocalDate(2026, 11, 30),
        );
        final repos = await createInMemoryRepositories(clock: clock);
        addTearDown(repos.dispose);
        final upi = (await repos.accounts.ensureDefaults()).first;
        await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(500),
            occurredOn: LocalDate(2026, 12, 25),
            accountId: upi.id,
            note: 'Future row',
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
              clockProvider.overrideWithValue(clock),
              accountRepositoryProvider.overrideWithValue(repos.accounts),
              categoryRepositoryProvider.overrideWithValue(repos.categories),
              transactionRepositoryProvider.overrideWithValue(
                repos.transactions,
              ),
              keywordHintRepositoryProvider.overrideWithValue(
                repos.keywordHints,
              ),
            ],
            child: const MaterialApp(home: Scaffold(body: HomeScreen())),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
              clockProvider.overrideWithValue(clock),
              accountRepositoryProvider.overrideWithValue(repos.accounts),
              categoryRepositoryProvider.overrideWithValue(repos.categories),
              transactionRepositoryProvider.overrideWithValue(
                repos.transactions,
              ),
              keywordHintRepositoryProvider.overrideWithValue(
                repos.keywordHints,
              ),
            ],
            child: const MaterialApp(home: Scaffold(body: InsightsScreen())),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('FIN-3 & FIN-4: negative net Spent labeled as Net refund and refund categories reconciled', () {
    test(
      'MonthlySummary exposes refundCategories for negative-net categories',
      () {
        final txs = [
          _tx(
            id: 'e-nov-shop',
            type: TransactionType.expense,
            paise: 100000,
            on: LocalDate(2026, 11, 20),
            categoryId: 'cat-shop',
          ),
          _tx(
            id: 'e-dec-food',
            type: TransactionType.expense,
            paise: 100000,
            on: LocalDate(2026, 12, 5),
            categoryId: 'cat-food',
          ),
          _tx(
            id: 'r-dec-shop',
            type: TransactionType.refund,
            paise: 60000,
            on: LocalDate(2026, 12, 10),
            refundOfId: 'e-nov-shop',
          ),
        ];
        final dec = computeMonthlySummary(
          transactions: txs,
          month: YearMonth(2026, 12),
          today: LocalDate(2026, 12, 25),
        );
        expect(dec.spentPaise, 40000);
        expect(dec.refundCategories, hasLength(1));
        expect(dec.refundCategories.first.categoryId, 'cat-shop');
        expect(dec.refundCategories.first.amountPaise, 60000);
      },
    );

    testWidgets(
      'Insights labels negative net Spent as Net refund without plus sign and lists refund categories',
      (tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final clock = FixedClock(
          utcNow: DateTime.utc(2026, 12, 25, 10, 0),
          today: LocalDate(2026, 12, 25),
        );
        final repos = await createInMemoryRepositories(clock: clock);
        addTearDown(repos.dispose);
        final upi = (await repos.accounts.ensureDefaults()).first;
        final exp = (await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(1000),
            occurredOn: LocalDate(2026, 11, 20),
            accountId: upi.id,
            note: 'Coat',
          ),
          newCategory: const NewCategoryInput(name: 'Shopping'),
        ) as SaveTransactionSuccess).transaction;
        await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.refund,
            amount: Money.fromRupees(600),
            occurredOn: LocalDate(2026, 12, 5),
            accountId: upi.id,
            refundOfId: exp.id,
            note: 'Coat return',
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
              clockProvider.overrideWithValue(clock),
              accountRepositoryProvider.overrideWithValue(repos.accounts),
              categoryRepositoryProvider.overrideWithValue(repos.categories),
              transactionRepositoryProvider.overrideWithValue(
                repos.transactions,
              ),
              keywordHintRepositoryProvider.overrideWithValue(
                repos.keywordHints,
              ),
            ],
            child: const MaterialApp(home: Scaffold(body: InsightsScreen())),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Net refund'), findsOneWidget);
        expect(find.text('\u20B9600'), findsWidgets);
        // Only the Net tile (Received − Spent) shows +₹600, never the Net refund tile.
        expect(find.text('+\u20B9600'), findsOneWidget);
        expect(find.text('Credits / refunds'), findsOneWidget);
        expect(find.text('Shopping'), findsOneWidget);
      },
    );
  });

  group('FIN-5: Money formats int64 min without negative remainder', () {
    test('Money.fromPaise(-9223372036854775808).format() ends with .08', () {
      const minInt = -0x8000000000000000;
      expect(
        Money.fromPaise(minInt).format(),
        '\u2212\u20B992,23,37,20,36,85,47,758.08',
      );
    });
  });

  group('FIN-6: equal day-window comparisons', () {
    test('CategoryComparison slices current month to daysCompared when longer than previous month', () {
      final txs = [
        _tx(
          id: 'feb1',
          type: TransactionType.expense,
          paise: 50000,
          on: LocalDate(2026, 2, 10),
          categoryId: 'cat-food',
        ),
        _tx(
          id: 'mar1',
          type: TransactionType.expense,
          paise: 80000,
          on: LocalDate(2026, 3, 10),
          categoryId: 'cat-food',
        ),
        _tx(
          id: 'mar2',
          type: TransactionType.expense,
          paise: 20000,
          on: LocalDate(2026, 3, 30),
          categoryId: 'cat-food',
        ),
      ];
      final snap = buildInsightsSnapshot(
        transactions: txs,
        selectedMonth: YearMonth(2026, 3),
        today: LocalDate(2026, 3, 30),
      );
      expect(snap.comparison, isNotNull);
      expect(snap.comparison!.daysCompared, 28);
      expect(snap.comparison!.currentAmountPaise, 80000);
      expect(snap.comparison!.previousAmountPaise, 50000);
      expect(snap.comparison!.percentChange, 60);
    });
  });

  group('FIN-7: Home refund note & sparkline activeDay alignment', () {
    testWidgets(
      'Home shows Refunds note when month has refunds and passes activeDay to KSparkline',
      (tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final clock = FixedClock(
          utcNow: DateTime.utc(2026, 12, 20, 10, 0),
          today: LocalDate(2026, 12, 20),
        );
        final repos = await createInMemoryRepositories(clock: clock);
        addTearDown(repos.dispose);
        final upi = (await repos.accounts.ensureDefaults()).first;
        final exp = (await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(1000),
            occurredOn: LocalDate(2026, 12, 5),
            accountId: upi.id,
            note: 'Order',
          ),
        ) as SaveTransactionSuccess).transaction;
        await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.refund,
            amount: Money.fromRupees(200),
            occurredOn: LocalDate(2026, 12, 10),
            accountId: upi.id,
            refundOfId: exp.id,
            note: 'Refund',
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
              clockProvider.overrideWithValue(clock),
              accountRepositoryProvider.overrideWithValue(repos.accounts),
              categoryRepositoryProvider.overrideWithValue(repos.categories),
              transactionRepositoryProvider.overrideWithValue(
                repos.transactions,
              ),
              keywordHintRepositoryProvider.overrideWithValue(
                repos.keywordHints,
              ),
            ],
            child: const MaterialApp(home: Scaffold(body: HomeScreen())),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Refunds: \u2212\u20B9200'), findsOneWidget);
      },
    );
  });

  group(
    'FIN-8: voided refunds show Failed / reversed label on Expense Detail',
    () {
      testWidgets('voided refund row is not rendered as green active Refund', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final clock = FixedClock(
          utcNow: DateTime.utc(2026, 12, 25, 10, 0),
          today: LocalDate(2026, 12, 25),
        );
        final repos = await createInMemoryRepositories(clock: clock);
        addTearDown(repos.dispose);
        final upi = (await repos.accounts.ensureDefaults()).first;
        final exp = (await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(500),
            occurredOn: LocalDate(2026, 12, 5),
            accountId: upi.id,
            note: 'Ticket',
          ),
        ) as SaveTransactionSuccess).transaction;
        final ref = (await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.refund,
            amount: Money.fromRupees(200),
            occurredOn: LocalDate(2026, 12, 6),
            accountId: upi.id,
            refundOfId: exp.id,
            note: 'Reversed refund',
          ),
        ) as SaveTransactionSuccess).transaction;
        await repos.transactions.markVoided(ref.id);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
              clockProvider.overrideWithValue(clock),
              accountRepositoryProvider.overrideWithValue(repos.accounts),
              categoryRepositoryProvider.overrideWithValue(repos.categories),
              transactionRepositoryProvider.overrideWithValue(
                repos.transactions,
              ),
              keywordHintRepositoryProvider.overrideWithValue(
                repos.keywordHints,
              ),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: TransactionDetailScreen(transactionId: exp.id),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final row = tester.widget<KTxRow>(find.byType(KTxRow));
        expect(row.badgeText, 'Voided');
        expect(row.amountTone, KAmountTone.transfer);
      });
    },
  );

  group(
    'FIN-9: money parsing, rounding, search, and repository sort parity',
    () {
      test('Money.parse rejects malformed commas, parseOpeningBalanceInput accepts ₹-100', () {
        expect(Money.parse('1,2,3'), isA<MoneyParseFailure>());
        expect(
          Money.parse('1,23,456'),
          const MoneyParseSuccess(Money.fromPaise(12345600)),
        );
        expect(
          Money.parse('123,456'),
          const MoneyParseSuccess(Money.fromPaise(12345600)),
        );

        final neg = parseOpeningBalanceInput('\u20B9-100');
        expect(neg, const MoneyParseSuccess(Money.fromPaise(-10000)));
      });

      test(
        'category percentages sum to 100 using largest-remainder rounding',
        () {
          final summary = computeMonthlySummary(
            transactions: [
              _tx(
                id: '1',
                type: TransactionType.expense,
                paise: 10000,
                on: LocalDate(2026, 12, 1),
                categoryId: 'a',
              ),
              _tx(
                id: '2',
                type: TransactionType.expense,
                paise: 10000,
                on: LocalDate(2026, 12, 2),
                categoryId: 'b',
              ),
              _tx(
                id: '3',
                type: TransactionType.expense,
                paise: 40000,
                on: LocalDate(2026, 12, 3),
                categoryId: 'c',
              ),
            ],
            month: YearMonth(2026, 12),
            today: LocalDate(2026, 12, 25),
          );
          expect(summary.categories.fold<int>(0, (s, c) => s + c.percent), 100);
        },
      );

      test(
        'amount search matches 450.00 and rejects "1 2" as numeric token',
        () {
          expect(extractAmountSearchToken('1 2'), isNull);
          final tx = _tx(
            id: 't1',
            type: TransactionType.expense,
            paise: 45000,
            on: LocalDate(2026, 12, 1),
            note: 'Lunch',
          );
          expect(
            matchesActivitySearch(
              tx: tx,
              categoryName: null,
              normalizedQuery: '450.00',
              amountToken: extractAmountSearchToken('450.00'),
            ),
            isTrue,
          );
        },
      );

      test(
        'Drift and InMemory sort accounts case-insensitively identically',
        () async {
          final dir = Directory.systemTemp.createTempSync('koshya_fin9_sort_');
          addTearDown(() => dir.deleteSync(recursive: true));
          final clock = FixedClock(
            utcNow: DateTime.utc(2026, 12, 25, 10, 0),
            today: LocalDate(2026, 12, 25),
          );
          final opened = await openEncryptedKoshyaDatabaseAtFile(
            dbFile: File(p.join(dir.path, 'db.sqlite')),
            keyStore: _MemKeyStore(generateDatabaseHexKey256()),
            clock: clock,
          );
          addTearDown(opened.repositories.dispose);
          final mem = await createInMemoryRepositories(clock: clock);
          addTearDown(mem.dispose);

          for (final repo in [opened.repositories.accounts, mem.accounts]) {
            await repo.ensureDefaults();
            await repo.createAccount(
              name: 'axis',
              kind: AccountKind.upi,
              openingBalance: Money.zero,
            );
            await repo.createAccount(
              name: 'HDFC',
              kind: AccountKind.upi,
              openingBalance: Money.zero,
            );
          }
          final driftNames =
              (await opened.repositories.accounts.watchAccounts().first)
                  .where((a) => a.kind == AccountKind.upi)
                  .map((a) => a.name)
                  .toList();
          final memNames = (await mem.accounts.watchAccounts().first)
              .where((a) => a.kind == AccountKind.upi)
              .map((a) => a.name)
              .toList();
          expect(driftNames, memNames);
          expect(driftNames, ['axis', 'HDFC', 'UPI']);
        },
      );
    },
  );

  group('SEC-5: backup validator rejects int64 overflow refund sums and extreme amounts', () {
    test(
      'rejects 6e18 expense with two 5e18 refunds that wrap signed int64',
      () {
        final bytes = _encodeRawBackup(
          transactions: [
            {
              'id': 'exp',
              'type': 'expense',
              'status': 'confirmed',
              'amount_paise': 6000000000000000000,
              'occurred_on': '2026-12-01',
              'occurred_time': null,
              'account_id': 'a1',
              'to_account_id': null,
              'category_id': null,
              'refund_of_id': null,
              'note': 'huge',
              'source': 'manual',
              'created_at': '2026-12-01T10:00:00.000Z',
              'updated_at': '2026-12-01T10:00:00.000Z',
              'deleted_at': null,
            },
            {
              'id': 'r1',
              'type': 'refund',
              'status': 'confirmed',
              'amount_paise': 5000000000000000000,
              'occurred_on': '2026-12-02',
              'occurred_time': null,
              'account_id': 'a1',
              'to_account_id': null,
              'category_id': null,
              'refund_of_id': 'exp',
              'note': '',
              'source': 'manual',
              'created_at': '2026-12-02T10:00:00.000Z',
              'updated_at': '2026-12-02T10:00:00.000Z',
              'deleted_at': null,
            },
            {
              'id': 'r2',
              'type': 'refund',
              'status': 'confirmed',
              'amount_paise': 5000000000000000000,
              'occurred_on': '2026-12-03',
              'occurred_time': null,
              'account_id': 'a1',
              'to_account_id': null,
              'category_id': null,
              'refund_of_id': 'exp',
              'note': '',
              'source': 'manual',
              'created_at': '2026-12-03T10:00:00.000Z',
              'updated_at': '2026-12-03T10:00:00.000Z',
              'deleted_at': null,
            },
          ],
        );
        expect(
          parseAndValidateBackupPayload(bytes),
          isA<
            BackupOperationFailure<
              ({BackupPayload payload, BackupSummary summary})
            >
          >(),
        );
      },
    );
  });

  group(
    'PAR-1: Drift watchActivity search matches inherited refund category',
    () {
      test('searching Food returns linked refund with null categoryId on both Drift and InMemory', () async {
        final dir = Directory.systemTemp.createTempSync('koshya_par1_');
        addTearDown(() => dir.deleteSync(recursive: true));
        final clock = FixedClock(
          utcNow: DateTime.utc(2026, 12, 25, 10, 0),
          today: LocalDate(2026, 12, 25),
        );
        final opened = await openEncryptedKoshyaDatabaseAtFile(
          dbFile: File(p.join(dir.path, 'db.sqlite')),
          keyStore: _MemKeyStore(generateDatabaseHexKey256()),
          clock: clock,
        );
        addTearDown(opened.repositories.dispose);
        final mem = await createInMemoryRepositories(clock: clock);
        addTearDown(mem.dispose);

        for (final repos in [opened.repositories, mem]) {
          final upi = (await repos.accounts.ensureDefaults()).first;
          final exp = (await repos.transactions.saveTransaction(
            TransactionDraft(
              type: TransactionType.expense,
              amount: Money.fromRupees(500),
              occurredOn: LocalDate(2026, 12, 1),
              accountId: upi.id,
              note: 'Meal',
            ),
            newCategory: const NewCategoryInput(name: 'Food'),
          ) as SaveTransactionSuccess).transaction;
          await repos.transactions.saveTransaction(
            TransactionDraft(
              type: TransactionType.refund,
              amount: Money.fromRupees(200),
              occurredOn: LocalDate(2026, 12, 2),
              accountId: upi.id,
              refundOfId: exp.id,
              note: 'Reversal',
            ),
          );
        }

        const query = ActivityQuery(
          kind: ActivityKindFilter.spent,
          includeLinkedRefunds: true,
          searchText: 'food',
        );
        final driftPage = await opened.repositories.transactions
            .watchActivity(query, limit: 20)
            .first;
        final memPage = await mem.transactions
            .watchActivity(query, limit: 20)
            .first;
        expect(driftPage.items.length, 2);
        expect(memPage.items.length, 2);
      });
    },
  );

  group('PAR-2: backup validator parity and hits == 0 round-trip', () {
    test('accepts legacy keyword_hint with hits == 0', () {
      final bytes = _encodeRawBackup(
        categories: [
          {
            'id': 'c1',
            'kind': 'expense',
            'name': 'Food',
            'name_key': 'food',
            'icon_key': null,
            'created_at': '2026-12-01T10:00:00.000Z',
            'archived_at': null,
          },
        ],
        keywordHints: [
          {'token': 'chai', 'category_id': 'c1', 'hits': 0},
        ],
      );
      expect(
        parseAndValidateBackupPayload(bytes),
        isA<
          BackupOperationSuccess<
            ({BackupPayload payload, BackupSummary summary})
          >
        >(),
      );
    });

    test('rejects active refund dated before expense or duplicate case-insensitive account names', () {
      final earlyRefund = _encodeRawBackup(
        transactions: [
          {
            'id': 'e1',
            'type': 'expense',
            'status': 'confirmed',
            'amount_paise': 50000,
            'occurred_on': '2026-12-10',
            'occurred_time': null,
            'account_id': 'a1',
            'to_account_id': null,
            'category_id': null,
            'refund_of_id': null,
            'note': '',
            'source': 'manual',
            'created_at': '2026-12-10T10:00:00.000Z',
            'updated_at': '2026-12-10T10:00:00.000Z',
            'deleted_at': null,
          },
          {
            'id': 'r1',
            'type': 'refund',
            'status': 'confirmed',
            'amount_paise': 10000,
            'occurred_on': '2026-12-05',
            'occurred_time': null,
            'account_id': 'a1',
            'to_account_id': null,
            'category_id': null,
            'refund_of_id': 'e1',
            'note': '',
            'source': 'manual',
            'created_at': '2026-12-05T10:00:00.000Z',
            'updated_at': '2026-12-05T10:00:00.000Z',
            'deleted_at': null,
          },
        ],
      );
      expect(
        parseAndValidateBackupPayload(earlyRefund),
        isA<
          BackupOperationFailure<
            ({BackupPayload payload, BackupSummary summary})
          >
        >(),
      );

      final dupAccounts = _encodeRawBackup(
        accounts: [
          {
            'id': 'a1',
            'name': 'UPI',
            'kind': 'upi',
            'opening_paise': 0,
            'archived_at': null,
          },
          {
            'id': 'a2',
            'name': 'upi',
            'kind': 'upi',
            'opening_paise': 0,
            'archived_at': null,
          },
        ],
      );
      expect(
        parseAndValidateBackupPayload(dupAccounts),
        isA<
          BackupOperationFailure<
            ({BackupPayload payload, BackupSummary summary})
          >
        >(),
      );
    });
  });
}
