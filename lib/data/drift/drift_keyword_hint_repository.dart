import 'package:drift/drift.dart';
import 'package:koshya/data/drift/drift_mappers.dart';
import 'package:koshya/data/drift/koshya_database.dart';
import 'package:koshya/data/repositories/keyword_hint_repository.dart';
import 'package:koshya/domain/models/models.dart';

/// Drift-backed implementation of [KeywordHintRepository].
class DriftKeywordHintRepository implements KeywordHintRepository {
  DriftKeywordHintRepository(this._db);

  final KoshyaDatabase _db;

  @override
  Future<List<KeywordHint>> getHintsForTokens(Iterable<String> tokens) async {
    final normalized = tokens
        .map((t) => t.trim().toLowerCase())
        .where((t) => t.isNotEmpty)
        .toSet()
        .toList();
    if (normalized.isEmpty) return const [];

    final rows =
        await (_db.select(_db.keywordHints)
              ..where(
                (t) => t.token.isIn(normalized) & t.hits.isBiggerThanValue(0),
              )
              ..orderBy([(t) => OrderingTerm.desc(t.hits)]))
            .get();
    return List.unmodifiable(rows.map(keywordHintFromRow));
  }

  @override
  Future<void> updateHints({
    String? categoryId,
    required Iterable<String> tokens,
    String? rejectedCategoryId,
  }) async {
    await _db.transaction(() async {
      await applyHintUpdatesInTransaction(
        _db,
        categoryId: categoryId,
        tokens: tokens,
        rejectedCategoryId: rejectedCategoryId,
      );
    });
  }

  /// Applies hint increments/decrements inside an already-open DB transaction.
  static Future<void> applyHintUpdatesInTransaction(
    KoshyaDatabase db, {
    String? categoryId,
    required Iterable<String> tokens,
    String? rejectedCategoryId,
  }) async {
    for (final rawToken in tokens) {
      final token = rawToken.trim().toLowerCase();
      if (token.length < 3) continue;

      if (categoryId != null) {
        await db.customInsert(
          '''
          INSERT INTO keyword_hint (token, category_id, hits)
          VALUES (?, ?, 1)
          ON CONFLICT (token, category_id)
          DO UPDATE SET hits = hits + 1
          ''',
          variables: [
            Variable.withString(token),
            Variable.withString(categoryId),
          ],
          updates: {db.keywordHints},
        );
      }

      if (rejectedCategoryId != null && rejectedCategoryId != categoryId) {
        final existing =
            await (db.select(db.keywordHints)..where(
                  (t) =>
                      t.token.equals(token) &
                      t.categoryId.equals(rejectedCategoryId),
                ))
                .getSingleOrNull();
        if (existing != null) {
          if (existing.hits <= 1) {
            await (db.delete(db.keywordHints)..where(
                  (t) =>
                      t.token.equals(token) &
                      t.categoryId.equals(rejectedCategoryId),
                ))
                .go();
          } else {
            await (db.update(db.keywordHints)..where(
                  (t) =>
                      t.token.equals(token) &
                      t.categoryId.equals(rejectedCategoryId),
                ))
                .write(KeywordHintsCompanion(hits: Value(existing.hits - 1)));
          }
        }
      }
    }
  }
}
