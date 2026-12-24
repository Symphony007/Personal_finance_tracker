import 'package:koshya/data/drift/database_safety.dart';
import 'package:koshya/data/drift/drift_mappers.dart';
import 'package:koshya/data/drift/koshya_database.dart';
import 'package:koshya/data/repositories/database_health_repository.dart';
import 'package:koshya/domain/integrity/database_health.dart';
import 'package:koshya/domain/integrity/database_health_checks.dart';
import 'package:koshya/domain/models/models.dart';

/// Read-only encrypted Drift implementation of [DatabaseHealthChecker].
///
/// Runs `PRAGMA cipher`, `PRAGMA integrity_check`, `PRAGMA foreign_key_check`,
/// and `SELECT` queries only — never inserts, updates, repairs, or deletes any
/// row or file.
class DriftDatabaseHealthChecker implements DatabaseHealthChecker {
  const DriftDatabaseHealthChecker(this._db);

  final KoshyaDatabase _db;

  @override
  Future<DatabaseHealthReport> runReadOnlyCheck() async {
    final checks = <HealthCheckItem>[];
    String? activeCipher;

    try {
      final cipherRow = await _db.customSelect('PRAGMA cipher;').getSingle();
      activeCipher = cipherRow.data.values.first?.toString();
      final cipherOk = activeCipher == kKoshyaCipherName;
      checks.add(
        HealthCheckItem(
          name: 'Database encryption',
          status: cipherOk ? HealthCheckStatus.ok : HealthCheckStatus.issue,
          summary: cipherOk
              ? 'Encrypted with $kKoshyaCipherName.'
              : 'Expected cipher $kKoshyaCipherName, found ${activeCipher ?? 'none'}.',
        ),
      );
    } catch (error) {
      checks.add(
        HealthCheckItem(
          name: 'Database encryption',
          status: HealthCheckStatus.issue,
          summary: 'Could not verify database encryption.',
          details: [error.toString()],
        ),
      );
    }

    try {
      final integrityRows = await _db
          .customSelect('PRAGMA integrity_check;')
          .get();
      final messages = integrityRows
          .map((r) => r.data.values.first?.toString() ?? '')
          .where((m) => m.isNotEmpty)
          .toList(growable: false);
      final ok = messages.length == 1 && messages.first.toLowerCase() == 'ok';
      checks.add(
        HealthCheckItem(
          name: 'Database file integrity',
          status: ok ? HealthCheckStatus.ok : HealthCheckStatus.issue,
          summary: ok
              ? 'SQLite structure passed integrity_check.'
              : 'SQLite reported ${messages.length} integrity issue(s).',
          details: ok ? const [] : messages.take(10).toList(growable: false),
        ),
      );
    } catch (error) {
      checks.add(
        HealthCheckItem(
          name: 'Database file integrity',
          status: HealthCheckStatus.issue,
          summary: 'Could not complete integrity_check.',
          details: [error.toString()],
        ),
      );
    }

    try {
      final fkRows = await _db.customSelect('PRAGMA foreign_key_check;').get();
      checks.add(
        HealthCheckItem(
          name: 'Foreign key references',
          status: fkRows.isEmpty
              ? HealthCheckStatus.ok
              : HealthCheckStatus.issue,
          summary: fkRows.isEmpty
              ? 'No broken database references found.'
              : '${fkRows.length} broken foreign key reference(s) found.',
          details: fkRows
              .take(10)
              .map((r) => r.data.toString())
              .toList(growable: false),
        ),
      );
    } catch (error) {
      checks.add(
        HealthCheckItem(
          name: 'Foreign key references',
          status: HealthCheckStatus.issue,
          summary: 'Could not complete foreign_key_check.',
          details: [error.toString()],
        ),
      );
    }

    final snapshot = await _db.transaction(() async {
      final accountRows = await _db.select(_db.accounts).get();
      final categoryRows = await _db.select(_db.categories).get();
      final txRows = await _db.select(_db.transactions).get();
      final hintRows = await _db.select(_db.keywordHints).get();
      return (
        accounts: accountRows.map(accountFromRow).toList(growable: false),
        categories: categoryRows.map(categoryFromRow).toList(growable: false),
        transactions: txRows.map(transactionFromRow).toList(growable: false),
        hints: hintRows
            .map(
              (r) => KeywordHint(
                token: r.token,
                categoryId: r.categoryId,
                hits: r.hits,
              ),
            )
            .toList(growable: false),
      );
    });

    checks.addAll(
      runLogicalDatabaseHealthChecks(
        accounts: snapshot.accounts,
        categories: snapshot.categories,
        transactions: snapshot.transactions,
        keywordHints: snapshot.hints,
      ),
    );

    return DatabaseHealthReport(
      checkedAtUtc: _db.clock.nowUtc(),
      checks: List.unmodifiable(checks),
      accountCount: snapshot.accounts.length,
      categoryCount: snapshot.categories.length,
      transactionCount: snapshot.transactions.length,
      activeCipher: activeCipher,
    );
  }
}
