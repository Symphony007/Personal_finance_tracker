import 'dart:io';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/memory/demo_data.dart';
import 'package:koshya/data/memory/in_memory_account_repository.dart';
import 'package:koshya/data/memory/in_memory_category_repository.dart';
import 'package:koshya/data/memory/in_memory_keyword_hint_repository.dart';
import 'package:koshya/data/memory/in_memory_store.dart';
import 'package:koshya/data/memory/in_memory_transaction_repository.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/category_name.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/id_generator.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/main_preview.dart';
import 'package:koshya/ui/effects/k_effects.dart';

import 'repository_contract_suite.dart';
import 'test_helpers.dart';

void main() {
  final storeByBundle = <KoshyaRepositories, InMemoryDataStore>{};

  Future<KoshyaRepositories> createTrackedInMemory({
    Clock? clock,
    IdGenerator? idGenerator,
  }) async {
    final store = InMemoryDataStore(clock: clock, idGenerator: idGenerator);
    final accounts = InMemoryAccountRepository(store);
    final categories = InMemoryCategoryRepository(store);
    final transactions = InMemoryTransactionRepository(store);
    final keywordHints = InMemoryKeywordHintRepository(store);
    await accounts.ensureDefaults();

    final bundle = KoshyaRepositories(
      accounts: accounts,
      categories: categories,
      transactions: transactions,
      keywordHints: keywordHints,
      dispose: () async {
        await store.dispose();
      },
    );
    storeByBundle[bundle] = store;
    return bundle;
  }

  // Run the shared contract suite against the in-memory repositories.
  runRepositoryContractTests(
    implementationName: 'InMemory',
    createRepositories: createTrackedInMemory,
    installBeforeCommitHook: (repos, hook) {
      storeByBundle[repos]!.beforeCommitHookForTesting = hook;
    },
  );

  group('Layering & boundary checks', () {
    test(
      'lib/domain is pure Dart and lib/data imports zero Flutter UI packages',
      () {
        for (final entity in Directory(
          'lib/domain',
        ).listSync(recursive: true)) {
          if (entity is! File || !entity.path.endsWith('.dart')) continue;
          final content = entity.readAsStringSync();
          expect(
            content.contains('package:flutter'),
            isFalse,
            reason:
                '${entity.path} must be pure Dart without any Flutter import',
          );
          expect(
            content.contains('package:material_ui'),
            isFalse,
            reason: '${entity.path} must not import material_ui',
          );
          expect(
            content.contains('dart:ui'),
            isFalse,
            reason: '${entity.path} must not import dart:ui',
          );
        }

        for (final entity in Directory('lib/data').listSync(recursive: true)) {
          if (entity is! File || !entity.path.endsWith('.dart')) continue;
          final content = entity.readAsStringSync();
          expect(
            content.contains('package:flutter/'),
            isFalse,
            reason: '${entity.path} must not import Flutter framework/UI',
          );
          expect(
            content.contains('package:material_ui'),
            isFalse,
            reason: '${entity.path} must not import material_ui',
          );
          expect(
            content.contains('dart:ui'),
            isFalse,
            reason: '${entity.path} must not import dart:ui',
          );
        }
      },
    );

    test('TransactionRepository interface has no hard-delete method', () {
      final source = File('lib/data/repositories/transaction_repository.dart')
          .readAsStringSync();
      expect(source.toLowerCase().contains('harddelete'), isFalse);
      expect(source.toLowerCase().contains('purge'), isFalse);
    });

    test('main_preview.dart never imports drift, dart:io, native plugins, or non-shared dev files', () {
      final preview = File('lib/main_preview.dart').readAsStringSync();
      expect(preview.contains('package:drift'), isFalse);
      expect(preview.contains('package:sqlite3'), isFalse);
      expect(preview.contains('dart:io'), isFalse);
      expect(preview.contains('flutter_secure_storage'), isFalse);
      expect(preview.contains('path_provider'), isFalse);

      final devImports = RegExp(r'''package:koshya/dev/([^\s;'"]+)''')
          .allMatches(preview)
          .map((m) => m.group(1)!)
          .toList();
      for (final rel in devImports) {
        expect(
          rel.startsWith('shared/'),
          isTrue,
          reason: 'main_preview.dart may only import from lib/dev/shared/',
        );
      }

      final sharedDir = Directory('lib/dev/shared');
      if (sharedDir.existsSync()) {
        for (final entity in sharedDir.listSync(recursive: true)) {
          if (entity is! File || !entity.path.endsWith('.dart')) continue;
          final content = entity.readAsStringSync();
          expect(content.contains('package:drift'), isFalse);
          expect(content.contains('package:sqlite3'), isFalse);
          expect(content.contains('package:koshya/data/drift'), isFalse);
          expect(
            RegExp(
              r'''^\s*import\s+['"]dart:io['"]''',
              multiLine: true,
            ).hasMatch(content),
            isFalse,
          );
          expect(content.contains('flutter_secure_storage'), isFalse);
          expect(content.contains('path_provider'), isFalse);
        }
      }
    });
  });

  group('Category name normalisation, dates, clock, and UUIDs', () {
    test(
      'normalizeCategoryNameKey handles case, punctuation, whitespace, and &',
      () {
        expect(normalizeCategoryNameKey('Food & Dining'), 'food and dining');
        expect(normalizeCategoryNameKey('  food&dining '), 'food and dining');
        expect(
          normalizeCategoryNameKey('FOOD,  &   Dining!!'),
          'food and dining',
        );
        expect(normalizeCategoryNameKey("Mom's Kitchen"), 'moms kitchen');
        expect(normalizeCategoryNameKey('Auto / Cab'), 'auto cab');
        expect(normalizeCategoryNameKey('   ---   '), '');
      },
    );

    test(
      'LocalDate and YearMonth are date-only and handle leap years cleanly',
      () {
        final date = LocalDate.parse('2026-12-18');
        expect(date.toIsoString(), '2026-12-18');
        expect(date.yearMonth, YearMonth(2026, 12));
        expect(date.addDays(14), LocalDate(2027, 1, 1));
        expect(LocalDate(2024, 2, 29).addDays(1), LocalDate(2024, 3, 1));
        expect(() => LocalDate(2026, 2, 29), throwsRangeError);
        expect(YearMonth(2026, 1).previousMonth(), YearMonth(2025, 12));
        expect(YearMonth(2026, 12).nextMonth(), YearMonth(2027, 1));
      },
    );

    test('RandomUuidGenerator emits valid unique RFC 4122 v4 UUIDs', () {
      final gen = RandomUuidGenerator(random: Random(1234));
      final pattern = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      );
      final seen = <String>{};
      for (var i = 0; i < 100; i++) {
        final id = gen.nextId();
        expect(pattern.hasMatch(id), isTrue, reason: 'Invalid UUID v4: $id');
        expect(seen.add(id), isTrue);
      }
    });
  });

  group('Demo data (Fresh install & Lived-in)', () {
    test('Fresh install has only default accounts and zero categories/transactions', () async {
      final repos = await buildFreshInstallRepositories(
        clock: FixedClock(
          utcNow: DateTime.utc(2026, 12, 18, 9),
          today: LocalDate(2026, 12, 18),
        ),
      );
      addTearDown(repos.dispose);

      expect(await repos.accounts.watchAccounts().first, hasLength(2));
      expect(await repos.categories.watchCategories().first, isEmpty);
      expect(
        await repos.transactions
            .watchTransactions(
              const TransactionQueryFilter(includeDeleted: true),
            )
            .first,
        isEmpty,
      );
    });

    test('Lived-in is deterministic and covers all HLD scenarios', () async {
      final clock = FixedClock(
        utcNow: DateTime.utc(2026, 12, 18, 9),
        today: LocalDate(2026, 12, 18),
      );
      final reposA = await buildLivedInRepositories(clock: clock);
      final reposB = await buildLivedInRepositories(clock: clock);
      addTearDown(reposA.dispose);
      addTearDown(reposB.dispose);

      final cats = await reposA.categories.watchCategories().first;
      expect(cats.length, 8);
      expect(cats.where((c) => c.kind == CategoryKind.expense), hasLength(6));
      expect(cats.where((c) => c.kind == CategoryKind.income), hasLength(2));

      final activeTx = await reposA.transactions.watchTransactions().first;
      final activeTxB = await reposB.transactions.watchTransactions().first;
      expect(activeTx, equals(activeTxB)); // Fixed seed determinism.

      final allTx = await reposA.transactions
          .watchTransactions(const TransactionQueryFilter(includeDeleted: true))
          .first;
      expect(allTx.length - activeTx.length, 1); // 1 soft-deleted row.

      // Verify required scenarios inside Lived-in dataset.
      expect(
        activeTx.any(
          (t) =>
              t.type == TransactionType.expense &&
              t.isConfirmed &&
              t.amount < Money.fromRupees(50),
        ),
        isTrue,
      );
      expect(activeTx.any((t) => t.type == TransactionType.refund), isTrue);
      expect(activeTx.any((t) => t.type == TransactionType.transfer), isTrue);
      expect(activeTx.any((t) => t.isVoided), isTrue);
      expect(
        activeTx.any(
          (t) => t.type == TransactionType.expense && t.categoryId == null,
        ),
        isTrue,
      );

      // Spans ~3 months relative to clock.today().
      final dates = activeTx.map((t) => t.occurredOn).toList()..sort();
      expect(dates.first, lessThan(LocalDate(2026, 10, 1)));
      expect(dates.last, LocalDate(2026, 12, 18));
    });
  });

  group('Riverpod provider placeholders & app startup', () {
    test(
      'unoverridden repository providers throw UnimplementedError clearly',
      () {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        Matcher throwsProviderUnimplemented() => throwsA(
          predicate<Object>(
            (e) =>
                e is UnimplementedError ||
                e.toString().contains('UnimplementedError'),
            'throws or wraps UnimplementedError',
          ),
        );

        expect(
          () => container.read(accountRepositoryProvider),
          throwsProviderUnimplemented(),
        );
        expect(
          () => container.read(categoryRepositoryProvider),
          throwsProviderUnimplemented(),
        );
        expect(
          () => container.read(transactionRepositoryProvider),
          throwsProviderUnimplemented(),
        );
        expect(
          () => container.read(keywordHintRepositoryProvider),
          throwsProviderUnimplemented(),
        );
      },
    );

    testWidgets(
      'real KoshyaApp starts cleanly without hitting unimplemented providers',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
            ],
            child: const KoshyaApp(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Home'), findsAtLeastNWidgets(1));
      },
    );

    testWidgets(
      'KoshyaPreviewApp swaps live counts when toggling Fresh install and Lived-in',
      (tester) async {
        await tester.pumpWidget(const KoshyaPreviewApp());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(
          find.text(
            'Preview store: 0 transactions · 0 categories · 2 accounts',
          ),
          findsOneWidget,
        );

        await tester.tap(find.text('Lived-in'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(
          find.text(
            'Preview store: 31 transactions · 8 categories · 2 accounts',
          ),
          findsOneWidget,
        );

        await tester.tap(find.text('Fresh install'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(
          find.text(
            'Preview store: 0 transactions · 0 categories · 2 accounts',
          ),
          findsOneWidget,
        );
      },
    );
  });
}
