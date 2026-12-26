import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/drift/drift_repositories.dart';
import 'package:koshya/data/drift/koshya_database.dart';
import 'package:koshya/data/memory/in_memory_repositories.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/id_generator.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/domain/reporting/monthly_summary.dart';
import 'package:koshya/features/transactions/add_transaction_logic.dart';
import 'package:koshya/features/transactions/transaction_detail_screen.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import 'test_helpers.dart';

class _MutableClock implements Clock {
  _MutableClock({required this.currentUtc, required this.currentToday});

  DateTime currentUtc;
  LocalDate currentToday;

  @override
  DateTime nowUtc() => currentUtc;

  @override
  LocalDate today() => currentToday;
}

Future<KoshyaRepositories> _openDriftAt(
  File file, {
  required Clock clock,
  required IdGenerator ids,
}) async {
  final db = KoshyaDatabase(
    NativeDatabase(file),
    clock: clock,
    idGenerator: ids,
  );
  final repos = createDriftRepositories(db);
  await repos.accounts.ensureDefaults();
  return repos;
}

void main() {
  group('Edit, zero keyword hints, & soft delete parity (InMemory vs Drift)', () {
    for (final mode in ['in_memory', 'drift']) {
      test(
        '[$mode] edits each field, updates updatedAt, never writes hints, never creates duplicate/Other',
        () async {
          final clock = _MutableClock(
            currentUtc: DateTime.utc(2026, 11, 14, 9, 0),
            currentToday: LocalDate(2026, 11, 14),
          );
          final ids = RandomUuidGenerator();
          Directory? tempDir;
          final KoshyaRepositories repos;
          if (mode == 'in_memory') {
            repos = await createInMemoryRepositories(
              clock: clock,
              idGenerator: ids,
            );
          } else {
            tempDir = Directory.systemTemp.createTempSync('koshya_step5_');
            repos = await _openDriftAt(
              File(p.join(tempDir.path, 'test.sqlite')),
              clock: clock,
              ids: ids,
            );
          }
          addTearDown(() async {
            await repos.dispose();
            tempDir?.deleteSync(recursive: true);
          });

          final accounts = await repos.accounts.ensureDefaults();
          final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);
          final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);

          final created = await repos.transactions.saveTransaction(
            TransactionDraft(
              type: TransactionType.expense,
              amount: Money.fromRupees(340),
              occurredOn: LocalDate(2026, 11, 14),
              occurredTime: LocalTime(10, 15),
              accountId: upi.id,
              note: 'Blue Tokai coffee',
            ),
            newCategory: const NewCategoryInput(name: 'Food & Dining'),
          ) as SaveTransactionSuccess;
          final foodCat = created.resolvedCategory!;
          final originalCreatedAt = created.transaction.createdAt;

          // Verify initial hint hit = 1 for "coffee".
          var coffeeHints = await repos.keywordHints.getHintsForTokens([
            'coffee',
          ]);
          expect(coffeeHints, isEmpty);

          // Edit amount, date, account, note (SAME category) -> updatedAt advances,
          // createdAt preserved, hints stay empty.
          clock.currentUtc = DateTime.utc(2026, 11, 14, 11, 0);
          final editedSameCat = await repos.transactions.saveTransaction(
            TransactionDraft(
              id: created.transaction.id,
              type: TransactionType.expense,
              amount: Money.fromRupees(425, 50),
              occurredOn: LocalDate(2026, 11, 12),
              occurredTime: LocalTime(10, 15),
              accountId: cash.id,
              categoryId: foodCat.id,
              note: 'Blue Tokai coffee',
            ),
          ) as SaveTransactionSuccess;
          expect(editedSameCat.transaction.id, created.transaction.id);
          expect(editedSameCat.transaction.createdAt, originalCreatedAt);
          expect(editedSameCat.transaction.updatedAt, clock.currentUtc);
          expect(editedSameCat.transaction.amount, Money.fromRupees(425, 50));
          expect(editedSameCat.transaction.occurredOn, LocalDate(2026, 11, 12));
          expect(editedSameCat.transaction.accountId, cash.id);
          expect(editedSameCat.transaction.occurredTime, LocalTime(10, 15));

          coffeeHints = await repos.keywordHints.getHintsForTokens(['coffee']);
          expect(coffeeHints, isEmpty);

          // Edit category to a NEW category ("Cafe") and change note.
          clock.currentUtc = DateTime.utc(2026, 11, 14, 12, 0);
          final editedNewCat = await repos.transactions.saveTransaction(
            TransactionDraft(
              id: created.transaction.id,
              type: TransactionType.expense,
              amount: Money.fromRupees(425, 50),
              occurredOn: LocalDate(2026, 11, 12),
              occurredTime: LocalTime(10, 15),
              accountId: cash.id,
              note: 'Morning espresso roast',
            ),
            newCategory: const NewCategoryInput(name: 'Cafe'),
          ) as SaveTransactionSuccess;
          final cafeCat = editedNewCat.resolvedCategory!;
          expect(cafeCat.name, 'Cafe');
          expect(editedNewCat.transaction.updatedAt, clock.currentUtc);

          final cats = await repos.categories.watchCategories().first;
          expect(cats.any((c) => c.name.toLowerCase() == 'other'), isFalse);
          expect(
            await repos.keywordHints.getHintsForTokens(['coffee']),
            isEmpty,
          );
          expect(
            await repos.keywordHints.getHintsForTokens(['espresso']),
            isEmpty,
          );

          // Switching from Spent -> Received clears category in AddTransactionLogic.
          final logic = AddTransactionLogic(
            transactionRepository: repos.transactions,
            clock: clock,
            initialAccounts: accounts,
            editingTransaction: editedNewCat.transaction,
            editingCategory: cafeCat,
          );
          expect(logic.state.hasUnsavedChanges, isFalse);
          logic.setKind(AddTransactionKind.received);
          expect(logic.state.selectedCategory, const NoCategorySelected());
          expect(logic.state.hasUnsavedChanges, isTrue);

          final switchedRes = await logic.save() as SaveTransactionSuccess;
          expect(switchedRes.transaction.type, TransactionType.income);
          expect(switchedRes.transaction.categoryId, isNull);
          expect(
            await repos.keywordHints.getHintsForTokens(['espresso']),
            isEmpty,
          );
          logic.dispose();
        },
      );
    }

    test('[drift] soft-deleted record stays excluded from getById, lists, search, and totals after DB restart, then Undo restores it', () async {
      final clock = _MutableClock(
        currentUtc: DateTime.utc(2026, 11, 14, 9, 0),
        currentToday: LocalDate(2026, 11, 14),
      );
      final ids = RandomUuidGenerator();
      final tempDir = Directory.systemTemp.createTempSync('koshya_restart_');
      final dbFile = File(p.join(tempDir.path, 'restart.sqlite'));
      addTearDown(() => tempDir.deleteSync(recursive: true));

      var repos = await _openDriftAt(dbFile, clock: clock, ids: ids);
      final accounts = await repos.accounts.ensureDefaults();
      final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);

      final saved = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(999),
          occurredOn: LocalDate(2026, 11, 14),
          accountId: upi.id,
          note: 'Unique lamp purchase',
        ),
      ) as SaveTransactionSuccess;
      final txId = saved.transaction.id;

      final delResult = await repos.transactions.softDelete(txId);
      expect(delResult, isA<TransactionActionSuccess>());
      await repos.dispose();

      // Reopen the DB file simulating a cold app restart.
      repos = await _openDriftAt(dbFile, clock: clock, ids: ids);
      expect(await repos.transactions.getById(txId), isNull);
      expect(await repos.transactions.watchTransactions().first, isEmpty);
      expect(await repos.transactions.watchRecent().first, isEmpty);
      final searchPage = await repos.transactions
          .watchActivity(const ActivityQuery(searchText: 'lamp'), limit: 20)
          .first;
      expect(searchPage.items, isEmpty);

      final activeAfterRestart = await repos.transactions
          .watchTransactions()
          .first;
      final summary = computeMonthlySummary(
        transactions: activeAfterRestart,
        month: YearMonth(2026, 11),
        today: clock.today(),
      );
      expect(summary.spentPaise, 0);

      // Undo restores the exact same record ID.
      final undoRes = await repos.transactions.undoDelete(txId);
      expect(undoRes, isA<TransactionActionSuccess>());
      final restored = await repos.transactions.getById(txId);
      expect(restored, isNotNull);
      expect(restored!.id, txId);
      expect(restored.amount, Money.fromRupees(999));
      expect(restored.deletedAt, isNull);
      await repos.dispose();
    });
  });

  group('TransactionDetailScreen & Edit sheet UI flows', () {
    Future<({KoshyaRepositories repos, _MutableClock clock})> pumpApp(
      WidgetTester tester, {
      String? initialLocation,
    }) async {
      final clock = _MutableClock(
        currentUtc: DateTime.utc(2026, 11, 14, 9, 0),
        currentToday: LocalDate(2026, 11, 14),
      );
      final repos = await createInMemoryRepositories(clock: clock);
      addTearDown(repos.dispose);

      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
            clockProvider.overrideWithValue(clock),
            accountRepositoryProvider.overrideWithValue(repos.accounts),
            categoryRepositoryProvider.overrideWithValue(repos.categories),
            transactionRepositoryProvider.overrideWithValue(repos.transactions),
            keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
          ],
          child: const KoshyaApp(),
        ),
      );
      await tester.pumpAndSettle();
      return (repos: repos, clock: clock);
    }

    testWidgets(
      'opens from Home Recent and Activity, edits with dirty discard guard, creates category only on Save, deletes with Undo',
      (tester) async {
        final ctx = await pumpApp(tester);
        final accounts = await ctx.repos.accounts.ensureDefaults();
        final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);
        final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);

        final saved = await ctx.repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(340),
            occurredOn: LocalDate(2026, 11, 14),
            accountId: upi.id,
            note: 'Blue Tokai Coffee',
          ),
          newCategory: const NewCategoryInput(name: 'Food & Dining'),
        ) as SaveTransactionSuccess;
        final txId = saved.transaction.id;
        await tester.pumpAndSettle();

        // 1) Tap from Home Recent opens detail by ID.
        await tester.tap(find.text('Blue Tokai Coffee'));
        await tester.pumpAndSettle();
        expect(find.text('Transaction'), findsOneWidget);
        expect(find.text('−₹340'), findsOneWidget);
        expect(find.text('UPI'), findsOneWidget);
        expect(find.text('Food & Dining'), findsOneWidget);

        // 2) Open Edit and immediately close -> no discard prompt.
        // Scroll clear of floating tab bar (Ahem test glyphs wrap the chip row).
        await tester.drag(
          find.byType(SingleChildScrollView).first,
          const Offset(0, -160),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Edit'));
        await tester.pumpAndSettle();
        expect(find.text('Edit transaction'), findsOneWidget);
        await tester.tap(find.bySemanticsLabel('Close'));
        await tester.pumpAndSettle();
        expect(find.text('Discard changes?'), findsNothing);
        expect(find.text('Edit transaction'), findsNothing);

        // 3) Open Edit, change note + create pending new category "Cafe", then
        // Cancel/Discard -> neither transaction nor category is mutated!
        await tester.tap(find.text('Edit'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'Latte art');
        await tester.pump();
        await tester.ensureVisible(find.text('New'));
        await tester.tap(find.text('New'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).last, 'Cafe');
        await tester.tap(find.text('Use category'));
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel('Close'));
        await tester.pumpAndSettle();
        expect(find.text('Discard changes?'), findsOneWidget);
        await tester.tap(find.text('Discard'));
        await tester.pumpAndSettle();

        final unchanged = await ctx.repos.transactions.getById(txId);
        expect(unchanged!.note, 'Blue Tokai Coffee');
        final catsAfterCancel =
            await tester.runAsync(
              () => ctx.repos.categories.watchCategories().first,
            ) ??
            const <Category>[];
        expect(catsAfterCancel.any((c) => c.name == 'Cafe'), isFalse);

        // 4) Open Edit, switch account to Cash, change amount 340 -> 500, edit
        // note, create "Cafe" and Save -> updates same ID atomically & updates
        // Detail immediately.
        ctx.clock.currentUtc = DateTime.utc(2026, 11, 14, 15, 0);
        await tester.tap(find.text('Edit'));
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel('delete'));
        await tester.tap(find.bySemanticsLabel('delete'));
        await tester.tap(find.bySemanticsLabel('delete'));
        await tester.tap(find.bySemanticsLabel('five'));
        await tester.tap(find.bySemanticsLabel('zero'));
        await tester.tap(find.bySemanticsLabel('zero'));
        await tester.pump();
        await tester.tap(find.text('Cash'));
        await tester.enterText(find.byType(TextField), 'Evening espresso');
        await tester.pump();
        await tester.ensureVisible(find.text('New'));
        await tester.tap(find.text('New'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).last, 'Cafe');
        await tester.tap(find.text('Use category'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        final afterEdit = await ctx.repos.transactions.getById(txId);
        expect(afterEdit!.id, txId);
        expect(afterEdit.amount, Money.fromRupees(500));
        expect(afterEdit.accountId, cash.id);
        expect(afterEdit.note, 'Evening espresso');
        expect(afterEdit.updatedAt, ctx.clock.currentUtc);
        expect(find.text('−₹500'), findsOneWidget);
        expect(find.text('Cash'), findsOneWidget);
        expect(find.text('Cafe'), findsOneWidget);

        // 4b) Quick-change category chip on Detail back to Food & Dining ->
        // updates category without writing any keyword hints.
        ctx.clock.currentUtc = DateTime.utc(2026, 11, 14, 16, 0);
        await tester.tap(find.text('Cafe'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Food & Dining').last);
        await tester.pumpAndSettle();
        final afterQuickCat = await ctx.repos.transactions.getById(txId);
        expect(afterQuickCat!.updatedAt, ctx.clock.currentUtc);
        expect(afterQuickCat.categoryId, saved.resolvedCategory!.id);
        expect(
          await ctx.repos.keywordHints.getHintsForTokens(['espresso']),
          isEmpty,
        );

        // 5) Go back, open Activity, tap the edited row, then Delete + Undo.
        await tester.tap(find.bySemanticsLabel('Back'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(KFloatingTabBar),
            matching: find.bySemanticsLabel('Activity'),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Evening espresso'));
        await tester.pumpAndSettle();

        await tester.drag(
          find.byType(SingleChildScrollView).first,
          const Offset(0, -160),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();
        // No confirmation dialog; record is already soft-deleted and Undo toast shows.
        expect(find.text('Deleted'), findsOneWidget);
        expect(find.text('Undo'), findsOneWidget);
        expect(await ctx.repos.transactions.getById(txId), isNull);
        expect(find.text('Evening espresso'), findsNothing);

        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
        final restored = await ctx.repos.transactions.getById(txId);
        expect(restored!.id, txId);
        expect(find.text('Evening espresso'), findsOneWidget);
      },
    );

    testWidgets(
      'missing ID shows safe state; transfer detail shows Edit and hides category chip',
      (tester) async {
        final ctx = await pumpApp(tester);
        final accounts = await ctx.repos.accounts.ensureDefaults();
        final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);
        final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);

        // Transfer row now supports Edit (Phase 4 Step 1) and still hides Category.
        await ctx.repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.transfer,
            amount: Money.fromRupees(2000),
            occurredOn: LocalDate(2026, 11, 14),
            accountId: upi.id,
            toAccountId: cash.id,
            note: 'ATM move',
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('ATM move'));
        await tester.pumpAndSettle();
        expect(find.text('Transaction'), findsOneWidget);
        expect(find.text('Edit'), findsOneWidget);
        expect(find.text('Category'), findsNothing);
        expect(find.text('Delete'), findsOneWidget);

        // Verify standalone missing ID state directly.
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
              clockProvider.overrideWithValue(ctx.clock),
              accountRepositoryProvider.overrideWithValue(ctx.repos.accounts),
              categoryRepositoryProvider.overrideWithValue(
                ctx.repos.categories,
              ),
              transactionRepositoryProvider.overrideWithValue(
                ctx.repos.transactions,
              ),
              keywordHintRepositoryProvider.overrideWithValue(
                ctx.repos.keywordHints,
              ),
            ],
            child: const MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: SizedBox(
                    height: 600,
                    child: TransactionDetailScreen(
                      transactionId: 'does-not-exist',
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Transaction not found'), findsOneWidget);
        expect(find.text('This record may have been removed.'), findsOneWidget);
      },
    );

    testWidgets(
      'BUG-10: Undo delete failure toast still shows after Detail pops',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final ctx = await pumpApp(tester);
        final accounts = await ctx.repos.accounts.ensureDefaults();
        await ctx.repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(500),
            occurredOn: LocalDate(2026, 11, 14),
            accountId: accounts.first.id,
            note: 'Big Bazaar',
          ),
        );
        final failingRepo = _FailingUndoTransactionRepo(ctx.repos.transactions);

        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
              clockProvider.overrideWithValue(ctx.clock),
              accountRepositoryProvider.overrideWithValue(ctx.repos.accounts),
              categoryRepositoryProvider.overrideWithValue(
                ctx.repos.categories,
              ),
              transactionRepositoryProvider.overrideWithValue(failingRepo),
              keywordHintRepositoryProvider.overrideWithValue(
                ctx.repos.keywordHints,
              ),
            ],
            child: const KoshyaApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Big Bazaar'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Delete'));
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();

        expect(find.text('Undo'), findsOneWidget);
        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();

        expect(find.text('Undo failed on busy storage'), findsOneWidget);
      },
    );
  });
}

class _FailingUndoTransactionRepo implements TransactionRepository {
  _FailingUndoTransactionRepo(this._inner);

  final TransactionRepository _inner;

  @override
  Future<SaveTransactionResult> saveTransaction(
    TransactionDraft draft, {
    NewCategoryInput? newCategory,
    String? rejectedCategoryId,
  }) => _inner.saveTransaction(
    draft,
    newCategory: newCategory,
    rejectedCategoryId: rejectedCategoryId,
  );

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
  Future<TransactionActionResult> undoDelete(String id) async =>
      const TransactionActionFailure(
        [],
        message: 'Undo failed on busy storage',
      );

  @override
  Future<TransactionActionResult> markVoided(String id) =>
      _inner.markVoided(id);

  @override
  Future<TransactionActionResult> unmarkVoided(String id) =>
      _inner.unmarkVoided(id);
}
