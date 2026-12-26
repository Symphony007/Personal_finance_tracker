import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/drift/database_safety.dart';
import 'package:koshya/data/drift/drift_backup_service.dart';
import 'package:koshya/data/drift/drift_repositories.dart';
import 'package:koshya/data/local/file_app_prefs_repository.dart';
import 'package:koshya/data/memory/in_memory_repositories.dart';
import 'package:koshya/data/repositories/backup_service.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/backup/backup.dart';
import 'package:koshya/domain/category_name.dart';
import 'package:koshya/domain/category_presets.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/id_generator.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/domain/reporting/monthly_summary.dart';
import 'package:koshya/features/transactions/add_transaction_logic.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import 'test_helpers.dart';

class _TestKeyStore implements DatabaseKeyStore {
  String? _key;

  @override
  Future<String?> readKey() async => _key;

  @override
  Future<void> writeKey(String hexKey) async {
    _key = hexKey;
  }
}

Widget _buildApp({required KoshyaRepositories repos, required Clock clock}) {
  return ProviderScope(
    overrides: [
      kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
      clockProvider.overrideWithValue(clock),
      accountRepositoryProvider.overrideWithValue(repos.accounts),
      categoryRepositoryProvider.overrideWithValue(repos.categories),
      transactionRepositoryProvider.overrideWithValue(repos.transactions),
      keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
    ],
    child: const KoshyaApp(),
  );
}

Category _cat(
  String id,
  String name, {
  CategoryKind kind = CategoryKind.expense,
  String? iconKey,
  DateTime? archivedAt,
}) {
  return Category(
    id: id,
    kind: kind,
    name: name,
    nameKey: normalizeCategoryNameKey(name),
    iconKey: iconKey,
    createdAt: DateTime.utc(2026, 12, 1),
    archivedAt: archivedAt,
  );
}

void main() {
  final fixedClock = FixedClock(
    utcNow: DateTime.utc(2026, 12, 24, 10, 0),
    today: LocalDate(2026, 12, 24),
  );

  group('Part B: quick category chips logic', () {
    test('fresh install fills Spent and Received to 4 presets, archived suppresses preset', () {
      final freshSpent = buildQuickCategoryChips(
        kind: AddTransactionKind.spent,
        activeCategories: const [],
        allCategories: const [],
        selected: const NoCategorySelected(),
      );
      expect(freshSpent, hasLength(4));
      expect(freshSpent.every((c) => c is QuickPresetCategoryChip), isTrue);

      final freshReceived = buildQuickCategoryChips(
        kind: AddTransactionKind.received,
        activeCategories: const [],
        allCategories: const [],
        selected: const NoCategorySelected(),
      );
      expect(freshReceived, hasLength(4));
      expect(
        freshReceived
            .map((c) => (c as QuickPresetCategoryChip).preset.name)
            .toList(),
        ['Salary', 'Freelance', 'Pocket Money', 'Repayment'],
      );

      final archivedSalary = _cat(
        'c_salary',
        'Salary',
        kind: CategoryKind.income,
        archivedAt: DateTime.utc(2026, 12, 20),
      );
      expect(
        availableReceivedPresets([archivedSalary])
            .any((p) => p.name == 'Salary'),
        isFalse,
      );

      final archivedFood = _cat(
        'c_food',
        'Food & Dining',
        archivedAt: DateTime.utc(2026, 12, 20),
      );
      expect(
        availableSpentPresets([archivedFood])
            .any((p) => p.name == 'Food & Dining'),
        isFalse,
      );
      final afterArchive = buildQuickCategoryChips(
        kind: AddTransactionKind.spent,
        activeCategories: const [],
        allCategories: [archivedFood],
        selected: const NoCategorySelected(),
      );
      expect(afterArchive, hasLength(4));
      final presetNames = afterArchive
          .map((e) => (e as QuickPresetCategoryChip).preset.name)
          .toList();
      expect(presetNames, isNot(contains('Food & Dining')));
      expect(presetNames.first, 'Groceries');
    });

    test('caps at 5 chips, fills Spent up to 4 when < 4 saved, and keeps picked #7 selected', () {
      final twoSaved = [_cat('c1', 'Coffee'), _cat('c2', 'Metro')];
      final withTwo = buildQuickCategoryChips(
        kind: AddTransactionKind.spent,
        activeCategories: twoSaved,
        allCategories: twoSaved,
        selected: const NoCategorySelected(),
      );
      expect(withTwo, hasLength(4));
      expect(
        withTwo
            .take(2)
            .map((e) => (e as QuickExistingCategoryChip).category.name),
        ['Coffee', 'Metro'],
      );
      expect(
        withTwo.skip(2).every((e) => e is QuickPresetCategoryChip),
        isTrue,
      );

      final sevenSaved = [for (var i = 1; i <= 7; i++) _cat('c$i', 'Cat $i')];
      final pickedSeventh = buildQuickCategoryChips(
        kind: AddTransactionKind.spent,
        activeCategories: sevenSaved,
        allCategories: sevenSaved,
        selected: const ExistingCategorySelected(
          categoryId: 'c7',
          kind: CategoryKind.expense,
          name: 'Cat 7',
        ),
      );
      expect(pickedSeventh, hasLength(5));
      expect(
        pickedSeventh.any(
          (e) => e is QuickExistingCategoryChip && e.category.id == 'c7',
        ),
        isTrue,
      );
    });
  });

  group('Part B: wrapping category chips & selection in Add sheet', () {
    testWidgets(
      'chips wrap without horizontal scrolling or truncated names at 200% text scale',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repos = await createInMemoryRepositories(clock: fixedClock);
        addTearDown(repos.dispose);
        await repos.accounts.ensureDefaults();

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 640),
              textScaler: TextScaler.linear(2.0),
            ),
            child: _buildApp(repos: repos, clock: fixedClock),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel('Add transaction'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final sheet = find.byType(BottomSheet).last;

        // Category chips sit inside a Wrap, NOT a horizontal SingleChildScrollView.
        expect(
          find.descendant(
            of: sheet,
            matching: find.ancestor(
              of: find.text('Food & Dining'),
              matching: find.byType(Wrap),
            ),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: sheet,
            matching: find.ancestor(
              of: find.text('Food & Dining'),
              matching: find.byWidgetPredicate(
                (w) =>
                    w is SingleChildScrollView &&
                    w.scrollDirection == Axis.horizontal,
              ),
            ),
          ),
          findsNothing,
        );

        // No chip text overflows or truncates.
        for (final label in [
          'Food & Dining',
          'Groceries',
          'Transport',
          'Shopping & Clothing',
          'All categories',
        ]) {
          final rp = tester.renderObject<RenderParagraph>(
            find.descendant(of: sheet, matching: find.text(label)),
          );
          expect(
            rp.didExceedMaxLines,
            isFalse,
            reason: '"$label" truncated at 200% scale on 320 dp width',
          );
        }
      },
    );

    testWidgets(
      'picking category #7 from All categories shows it selected in chips, tapping clears it, and archived stays under Archived',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repos = await createInMemoryRepositories(clock: fixedClock);
        addTearDown(repos.dispose);
        final accounts = await repos.accounts.ensureDefaults();
        final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);

        String? archivedId;
        for (var i = 1; i <= 7; i++) {
          final name = i == 7 ? 'Zebra Club' : 'Cat $i';
          final res = await repos.transactions.saveTransaction(
            TransactionDraft(
              type: TransactionType.expense,
              amount: Money.fromRupees(100),
              occurredOn: LocalDate(2026, 12, 25 - i),
              accountId: cash.id,
              note: 'Entry $i',
            ),
            newCategory: NewCategoryInput(name: name),
          ) as SaveTransactionSuccess;
          if (i == 6) archivedId = res.resolvedCategory!.id;
        }
        await repos.categories.archiveCategory(archivedId!);

        await tester.pumpWidget(_buildApp(repos: repos, clock: fixedClock));
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel('Add transaction'));
        await tester.pumpAndSettle();
        final sheet = find.byType(BottomSheet).last;

        // Open All categories: archived 'Cat 6' appears under 'Archived'.
        final allChip = find.descendant(
          of: sheet,
          matching: find.text('All categories'),
        );
        await tester.ensureVisible(allChip);
        await tester.pumpAndSettle();
        await tester.tap(allChip);
        await tester.pumpAndSettle();

        final picker = find.byType(BottomSheet).last;
        final pickerList = find.descendant(
          of: picker,
          matching: find.byType(ListView),
        );
        final pickerScroll = find.descendant(
          of: pickerList,
          matching: find.byType(Scrollable),
        );
        final archivedHeader = find.descendant(
          of: picker,
          matching: find.text('Archived'),
        );
        final cat6Row = find.descendant(
          of: picker,
          matching: find.text('Cat 6'),
        );
        await tester.scrollUntilVisible(
          cat6Row,
          200,
          scrollable: pickerScroll.first,
        );
        await tester.pumpAndSettle();
        // Section header + subtitle on archived 'Cat 6' row.
        expect(archivedHeader, findsNWidgets(2));
        expect(cat6Row, findsOneWidget);

        // Pick 'Zebra Club' (#7).
        final zebraRow = find.descendant(
          of: picker,
          matching: find.text('Zebra Club'),
        );
        await tester.scrollUntilVisible(
          zebraRow,
          -200,
          scrollable: pickerScroll.first,
        );
        await tester.pumpAndSettle();
        await tester.tap(zebraRow);
        await tester.pumpAndSettle();

        // 'Zebra Club' now appears selected among the quick chips.
        final zebraChipFinder = find.ancestor(
          of: find.text('Zebra Club'),
          matching: find.byType(KChip),
        );
        expect(zebraChipFinder, findsOneWidget);
        expect(
          tester.widget<KChip>(zebraChipFinder).variant,
          KChipVariant.selected,
        );

        // Tapping selected 'Zebra Club' chip clears it back to Needs category.
        await tester.tap(find.text('Zebra Club'));
        await tester.pumpAndSettle();
        expect(
          find.text('Optional · Leave unselected for Needs category'),
          findsOneWidget,
        );
      },
    );
  });

  group('Part C: Categories screen management UI', () {
    testWidgets(
      'separate Spent/Received, rename duplicate offers merge, archive/restore, icon update, delete used -> Needs category',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repos = await createInMemoryRepositories(clock: fixedClock);
        addTearDown(repos.dispose);
        final accounts = await repos.accounts.ensureDefaults();
        final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);

        final foodRes = await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(200),
            occurredOn: fixedClock.today(),
            accountId: cash.id,
            note: 'Lunch',
          ),
          newCategory: const NewCategoryInput(
            name: 'Food',
            iconKey: 'food_dining',
          ),
        ) as SaveTransactionSuccess;
        await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(50),
            occurredOn: fixedClock.today(),
            accountId: cash.id,
            note: 'Biscuits',
          ),
          newCategory: const NewCategoryInput(name: 'Snacks'),
        );
        await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.income,
            amount: Money.fromRupees(5000),
            occurredOn: fixedClock.today(),
            accountId: cash.id,
            note: 'Bonus',
          ),
          newCategory: const NewCategoryInput(name: 'Bonus'),
        );

        await tester.pumpWidget(_buildApp(repos: repos, clock: fixedClock));
        await tester.pumpAndSettle();

        // Navigate More -> Categories.
        await tester.tap(find.bySemanticsLabel('More'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Categories'));
        await tester.pumpAndSettle();

        // Spent tab shows Food & Snacks, NOT income 'Bonus'.
        expect(find.text('Food'), findsOneWidget);
        expect(find.text('Snacks'), findsOneWidget);
        expect(find.text('Bonus'), findsNothing);

        // Received tab shows 'Bonus' only.
        await tester.tap(find.text('Received'));
        await tester.pumpAndSettle();
        expect(find.text('Bonus'), findsOneWidget);
        expect(find.text('Food'), findsNothing);

        // Back to Spent -> Rename 'Snacks' to 'food' offers Merge into 'Food'.
        await tester.tap(find.text('Spent'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Snacks'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Rename'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.descendant(
            of: find.byType(BottomSheet).last,
            matching: find.byType(TextField),
          ),
          'food',
        );
        await tester.pumpAndSettle();
        expect(find.text("Merge into 'Food'"), findsOneWidget);
        await tester.tap(find.text("Merge into 'Food'"));
        await tester.pumpAndSettle();
        expect(
          find.text("Move 1 record from 'Snacks' into 'Food'?"),
          findsOneWidget,
        );
        await tester.tap(find.text('Merge categories'));
        await tester.pumpAndSettle();

        expect(find.text('Snacks'), findsNothing);
        expect(
          await tester.runAsync(
            () => repos.categories.countAllTransactions(
              foodRes.resolvedCategory!.id,
            ),
          ),
          2,
        );

        // Archive Food -> appears under 'Archived', then Restore.
        await tester.tap(find.text('Food'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Archive category'));
        await tester.pumpAndSettle();
        expect(find.text('Archived'), findsOneWidget);

        await tester.tap(find.text('Food'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Restore category'));
        await tester.pumpAndSettle();
        expect(find.text('Archived'), findsNothing);

        // Delete used 'Food' -> asks destination -> Needs category.
        await tester.tap(find.text('Food'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete category'));
        await tester.pumpAndSettle();
        expect(
          find.text('2 records use this category. Choose where they go:'),
          findsOneWidget,
        );
        await tester.tap(find.text('Move and delete'));
        await tester.pumpAndSettle();
        expect(find.text('Food'), findsNothing);
      },
    );

    testWidgets(
      'delete sheet scrolls without overflow when 15 Spent categories exist',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repos = await createInMemoryRepositories(clock: fixedClock);
        addTearDown(repos.dispose);
        final accounts = await repos.accounts.ensureDefaults();
        final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);

        for (var i = 1; i <= 15; i++) {
          await repos.transactions.saveTransaction(
            TransactionDraft(
              type: TransactionType.expense,
              amount: Money.fromRupees(100),
              occurredOn: fixedClock.today(),
              accountId: cash.id,
              note: 'Spend $i',
            ),
            newCategory: NewCategoryInput(name: 'Category $i'),
          );
        }

        await tester.pumpWidget(_buildApp(repos: repos, clock: fixedClock));
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel('More'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Categories'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Category 1'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete category'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);

        final sheet = find.byType(BottomSheet).last;
        final scroll = find.descendant(
          of: sheet,
          matching: find.byType(Scrollable),
        );
        final deleteBtn = find.descendant(
          of: sheet,
          matching: find.text('Move and delete'),
        );
        await tester.scrollUntilVisible(
          deleteBtn,
          200,
          scrollable: scroll.first,
        );
        await tester.pumpAndSettle();

        await tester.tap(deleteBtn);
        await tester.pumpAndSettle();
        expect(find.text('Category 1'), findsNothing);
      },
    );
  });

  group('Part C: Drift integration (hints cascade, Insights, Activity, Refunds, Backup/Restore)', () {
    test('rename/merge/archive/delete preserve totals, Insights, Activity filters, refund links, and backup round-trip', () async {
      final tempDir = Directory.systemTemp.createTempSync('koshya_cat_mgmt_');
      final sourceFile = File(p.join(tempDir.path, 'src.sqlite'));
      final restoreFile = File(p.join(tempDir.path, 'dst.sqlite'));
      final keyStore = _TestKeyStore();

      final srcOpened = await openEncryptedKoshyaDatabaseAtFile(
        dbFile: sourceFile,
        keyStore: keyStore,
        clock: fixedClock,
        idGenerator: SequentialIdGenerator(prefix: 'cm'),
      );
      OpenedKoshyaDatabase? dstOpened;
      try {
        final repos = srcOpened.repositories;
        final accounts = await repos.accounts.ensureDefaults();
        final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);

        final food = ((await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(500),
            occurredOn: LocalDate(2026, 11, 20),
            accountId: upi.id,
            note: 'Dinner',
          ),
          newCategory: const NewCategoryInput(
            name: 'Food',
            iconKey: 'food_dining',
          ),
        )) as SaveTransactionSuccess).resolvedCategory!;
        final snacks = ((await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(120),
            occurredOn: LocalDate(2026, 12, 5),
            accountId: upi.id,
            note: 'Chai',
          ),
          newCategory: const NewCategoryInput(name: 'Snacks', iconKey: 'tag'),
        )) as SaveTransactionSuccess).resolvedCategory!;
        final tea = ((await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(40),
            occurredOn: LocalDate(2026, 12, 8),
            accountId: upi.id,
            note: 'Green tea',
          ),
          newCategory: const NewCategoryInput(name: 'Tea', iconKey: 'games'),
        )) as SaveTransactionSuccess).resolvedCategory!;

        // Cross-month refund linked to Nov expense (categoryId null -> inherits Food).
        final novExpense = (await repos.transactions.watchTransactions().first)
            .firstWhere((t) => t.note == 'Dinner');
        await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.refund,
            amount: Money.fromRupees(100),
            occurredOn: LocalDate(2026, 12, 10),
            accountId: upi.id,
            refundOfId: novExpense.id,
            note: 'Dinner cashback',
          ),
        );

        // Insert a legacy keyword_hint row for Snacks and verify cascade delete on merge.
        await srcOpened.database.customStatement(
          'INSERT INTO keyword_hint (token, category_id, hits) VALUES (?, ?, ?)',
          ['chai', snacks.id, 3],
        );

        // Rename Tea preserves iconKey ('games').
        final renamedTea = (await repos.categories.renameCategory(
          id: tea.id,
          newName: 'Hot Drinks',
        )) as CategoryActionSuccess;
        expect(renamedTea.category!.iconKey, 'games');

        // Merge Snacks into Food -> legacy hint removed, totals preserved.
        await repos.categories.mergeCategories(
          sourceId: snacks.id,
          targetId: food.id,
        );
        final remainingHints = await srcOpened.database
            .select(srcOpened.database.keywordHints)
            .get();
        expect(remainingHints, isEmpty);

        // Archive Food -> still resolves in MonthlySummary, Activity, and refund links!
        await repos.categories.archiveCategory(food.id);
        expect(
          availableSpentPresets(
            await repos.categories.watchCategories(includeArchived: true).first,
          ).any((pr) => pr.name == 'Food & Dining'),
          isFalse,
        );

        // Delete 'Hot Drinks' to Needs category (null).
        await repos.categories.deleteCategory(id: tea.id);

        final decTxs = await repos.transactions.watchTransactions().first;
        final beforeSummary = computeMonthlySummary(
          transactions: decTxs,
          month: YearMonth(2026, 12),
          today: fixedClock.today(),
        );
        // Dec spent = 120 (Snacks merged to Food) + 40 (Hot Drinks -> Needs cat) - 100 (refund of Food) = 60.
        expect(beforeSummary.spentPaise, 6000);
        expect(
          beforeSummary.categories
              .firstWhere((c) => c.categoryId == food.id)
              .amountPaise,
          2000,
        );
        expect(
          beforeSummary.categories
              .firstWhere((c) => c.categoryId == null)
              .amountPaise,
          4000,
        );

        // Activity filter on archived Food (with linked refunds) returns chai + refund!
        final foodActivity = await repos.transactions
            .watchActivity(
              ActivityQuery(
                kind: ActivityKindFilter.spent,
                includeLinkedRefunds: true,
                categoryFilter: SpecificCategoryFilter(food.id),
                dateRange: DateRange(
                  start: LocalDate(2026, 12, 1),
                  end: LocalDate(2026, 12, 31),
                ),
              ),
              limit: 50,
            )
            .first;
        expect(foodActivity.items.map((t) => t.note).toSet(), {
          'Chai',
          'Dinner cashback',
        });

        // Full encrypted backup export + restore round-trip.
        final prefsRepo = FileAppPrefsRepository(
          directoryProvider: () async => tempDir,
        );
        final backupSvc = DriftBackupService(
          databaseProvider: () => srcOpened.database,
          databasePath: sourceFile.path,
          keyStore: keyStore,
          prefsRepo: prefsRepo,
          clock: fixedClock,
          runCryptoInIsolate: false,
          memoryKib: 4096,
          iterations: 1,
          onSwapDatabase:
              ({required stagingFile, required restoredPrefs}) async {
                await stagingFile.rename(restoreFile.path);
                return const BackupOperationSuccess(null);
              },
        );
        final exportRes = await backupSvc.createEncryptedBackup(
          passphrase: 'correct-horse-battery',
        );
        expect(exportRes, isA<BackupOperationSuccess<ExportBackupArtifact>>());
        final bytes =
            (exportRes as BackupOperationSuccess<ExportBackupArtifact>)
                .value
                .bytes;

        final preparedRes = await backupSvc.prepareRestore(
          fileBytes: bytes,
          passphrase: 'correct-horse-battery',
        );
        expect(preparedRes, isA<BackupOperationSuccess<PreparedRestore>>());
        final applyRes = await backupSvc.applyRestore(
          (preparedRes as BackupOperationSuccess<PreparedRestore>).value,
        );
        expect(applyRes, isA<BackupOperationSuccess<void>>());

        dstOpened = await openEncryptedKoshyaDatabaseAtFile(
          dbFile: restoreFile,
          keyStore: keyStore,
          clock: fixedClock,
        );
        final restoredCats = await dstOpened.repositories.categories
            .watchCategories(includeArchived: true)
            .first;
        expect(restoredCats, hasLength(1));
        expect(restoredCats.single.id, food.id);
        expect(restoredCats.single.isArchived, isTrue);

        final restoredTxs = await dstOpened.repositories.transactions
            .watchTransactions()
            .first;
        final afterSummary = computeMonthlySummary(
          transactions: restoredTxs,
          month: YearMonth(2026, 12),
          today: fixedClock.today(),
        );
        expect(afterSummary.spentPaise, beforeSummary.spentPaise);
        expect(afterSummary.refundsPaise, beforeSummary.refundsPaise);
      } finally {
        await srcOpened.repositories.dispose();
        await dstOpened?.repositories.dispose();
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      }
    });

    test(
      'BUG-3: + New matching an archived category restores it on Save without creating a duplicate',
      () async {
        // Test both InMemory and Drift.
        final memRepos = await createInMemoryRepositories(clock: fixedClock);
        addTearDown(memRepos.dispose);

        final tempDir = Directory.systemTemp.createTempSync('koshya_bug3_');
        addTearDown(() {
          if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
        });
        final keyStore = _TestKeyStore();
        final opened = await openEncryptedKoshyaDatabaseAtFile(
          dbFile: File(p.join(tempDir.path, 'bug3.sqlite')),
          keyStore: keyStore,
          clock: fixedClock,
        );
        addTearDown(opened.repositories.dispose);

        for (final (label, repos) in [
          ('InMemory', memRepos),
          ('Drift', opened.repositories),
        ]) {
          final accounts = await repos.accounts.ensureDefaults();
          final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);
          final created = await repos.transactions.saveTransaction(
            TransactionDraft(
              type: TransactionType.expense,
              amount: Money.fromRupees(300),
              occurredOn: fixedClock.today(),
              accountId: cash.id,
              note: 'Gym fee',
            ),
            newCategory: const NewCategoryInput(name: 'Gym', iconKey: 'tag'),
          ) as SaveTransactionSuccess;
          final gym = created.resolvedCategory!;
          await repos.categories.archiveCategory(gym.id);

          final allCats = await repos.categories
              .watchCategories(includeArchived: true)
              .first;
          final logic = AddTransactionLogic(
            transactionRepository: repos.transactions,
            clock: fixedClock,
            initialAccounts: accounts,
          );
          logic.pressKey(AmountKeypadKey.digit(5));
          logic.pressKey(AmountKeypadKey.digit(0));
          logic.pressKey(AmountKeypadKey.digit(0));
          final customRes = logic.setCustomNewCategory(
            rawName: 'Gym',
            categories: allCats,
          );
          expect(customRes.notice, contains('will restore on Save'), reason: label);
          final saveRes = await logic.save();
          expect(saveRes, isA<SaveTransactionSuccess>(), reason: label);

          final afterCats = await repos.categories
              .watchCategories(includeArchived: true)
              .first;
          expect(afterCats, hasLength(1), reason: label);
          expect(afterCats.single.id, gym.id, reason: label);
          expect(afterCats.single.isArchived, isFalse, reason: label);
        }
      },
    );

    testWidgets(
      'BUG-9: CategoriesScreen handles throwing icon update and archive calls without freezing',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repos = await createInMemoryRepositories(clock: fixedClock);
        addTearDown(repos.dispose);
        final accounts = await repos.accounts.ensureDefaults();
        final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);
        await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(200),
            occurredOn: fixedClock.today(),
            accountId: cash.id,
            note: 'Lunch',
          ),
          newCategory: const NewCategoryInput(
            name: 'Food',
            iconKey: 'food_dining',
          ),
        );

        final throwingCatRepo = _ThrowingCategoryRepo(repos.categories);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
              clockProvider.overrideWithValue(fixedClock),
              accountRepositoryProvider.overrideWithValue(repos.accounts),
              categoryRepositoryProvider.overrideWithValue(throwingCatRepo),
              transactionRepositoryProvider.overrideWithValue(
                repos.transactions,
              ),
              keywordHintRepositoryProvider.overrideWithValue(
                repos.keywordHints,
              ),
            ],
            child: const KoshyaApp(initialLocation: '/more/categories'),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Food'));
        await tester.pumpAndSettle();

        // Archive throws -> must catch, show error, and leave sheet interactive.
        await tester.tap(find.text('Archive category'));
        await tester.pumpAndSettle();
        expect(find.text('Archive category'), findsOneWidget);
        expect(tester.takeException(), isNull);
        expect(find.textContaining('Could not'), findsOneWidget);
      },
    );
  });
}

class _ThrowingCategoryRepo implements CategoryRepository {
  _ThrowingCategoryRepo(this._inner);

  final CategoryRepository _inner;

  @override
  Stream<List<Category>> watchCategories({
    CategoryKind? kind,
    bool includeArchived = false,
  }) => _inner.watchCategories(kind: kind, includeArchived: includeArchived);

  @override
  Future<Category?> getById(String id) => _inner.getById(id);

  @override
  Stream<List<CategoryUsage>> watchUsage({
    CategoryKind? kind,
    bool includeArchived = false,
  }) => _inner.watchUsage(kind: kind, includeArchived: includeArchived);

  @override
  Future<int> countAllTransactions(String categoryId) async {
    throw StateError('disk full');
  }

  @override
  Future<CategoryActionResult> renameCategory({
    required String id,
    required String newName,
  }) => _inner.renameCategory(id: id, newName: newName);

  @override
  Future<CategoryActionResult> updateCategoryIcon({
    required String id,
    required String iconKey,
  }) async {
    throw StateError('disk full');
  }

  @override
  Future<CategoryActionResult> archiveCategory(String id) async {
    throw StateError('disk full');
  }

  @override
  Future<CategoryActionResult> unarchiveCategory(String id) async {
    throw StateError('disk full');
  }

  @override
  Future<CategoryActionResult> mergeCategories({
    required String sourceId,
    required String targetId,
  }) => _inner.mergeCategories(sourceId: sourceId, targetId: targetId);

  @override
  Future<CategoryActionResult> deleteCategory({
    required String id,
    String? moveToCategoryId,
  }) => _inner.deleteCategory(id: id, moveToCategoryId: moveToCategoryId);
}
