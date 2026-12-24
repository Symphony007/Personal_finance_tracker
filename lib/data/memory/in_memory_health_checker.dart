import 'dart:async';

import 'package:koshya/data/repositories/account_repository.dart';
import 'package:koshya/data/repositories/category_repository.dart';
import 'package:koshya/data/repositories/database_health_repository.dart';
import 'package:koshya/data/repositories/transaction_filters.dart';
import 'package:koshya/data/repositories/transaction_repository.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/integrity/database_health.dart';
import 'package:koshya/domain/integrity/database_health_checks.dart';
import 'package:koshya/domain/models/models.dart';

Future<T> _firstEvent<T>(Stream<T> stream) {
  final completer = Completer<T>();
  StreamSubscription<T>? sub;
  sub = stream.listen(
    (value) {
      if (!completer.isCompleted) {
        completer.complete(value);
      }
      unawaited(sub?.cancel() ?? Future<void>.value());
    },
    onError: (Object error, StackTrace stack) {
      if (!completer.isCompleted) {
        completer.completeError(error, stack);
      }
      unawaited(sub?.cancel() ?? Future<void>.value());
    },
  );
  return completer.future;
}

/// In-memory read-only implementation used by `main_preview.dart` and widget
/// tests (zero SQLite / Drift imports).
class InMemoryDatabaseHealthChecker implements DatabaseHealthChecker {
  const InMemoryDatabaseHealthChecker({
    required this.accounts,
    required this.categories,
    required this.transactions,
    required this.clock,
  });

  final AccountRepository accounts;
  final CategoryRepository categories;
  final TransactionRepository transactions;
  final Clock clock;

  @override
  Future<DatabaseHealthReport> runReadOnlyCheck() async {
    final accList = await _firstEvent(
      accounts.watchAccounts(includeArchived: true),
    );
    final catList = await _firstEvent(
      categories.watchCategories(includeArchived: true),
    );
    final txList = await _firstEvent(
      transactions.watchTransactions(
        const TransactionQueryFilter(includeDeleted: true),
      ),
    );

    final checks = <HealthCheckItem>[
      const HealthCheckItem(
        name: 'Database encryption',
        status: HealthCheckStatus.skipped,
        summary: 'Preview uses in-memory demo data (not SQLite).',
      ),
      const HealthCheckItem(
        name: 'Database file integrity',
        status: HealthCheckStatus.skipped,
        summary: 'Not applicable to in-memory preview data.',
      ),
      const HealthCheckItem(
        name: 'Foreign key references',
        status: HealthCheckStatus.skipped,
        summary: 'Logical link checks run below.',
      ),
      ...runLogicalDatabaseHealthChecks(
        accounts: accList,
        categories: catList,
        transactions: txList,
        keywordHints: const <KeywordHint>[],
      ),
    ];

    return DatabaseHealthReport(
      checkedAtUtc: clock.nowUtc(),
      checks: List.unmodifiable(checks),
      accountCount: accList.length,
      categoryCount: catList.length,
      transactionCount: txList.length,
    );
  }
}
