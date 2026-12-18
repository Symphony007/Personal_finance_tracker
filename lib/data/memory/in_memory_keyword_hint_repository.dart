import 'package:koshya/data/memory/in_memory_store.dart';
import 'package:koshya/data/repositories/keyword_hint_repository.dart';
import 'package:koshya/domain/models/models.dart';

/// In-memory implementation of [KeywordHintRepository].
class InMemoryKeywordHintRepository implements KeywordHintRepository {
  InMemoryKeywordHintRepository(this._store);

  final InMemoryDataStore _store;

  @override
  Future<List<KeywordHint>> getHintsForTokens(Iterable<String> tokens) async {
    final tokenSet = tokens.map((t) => t.trim().toLowerCase()).toSet();
    if (tokenSet.isEmpty) return const [];
    final results =
        _store.keywordHints.values
            .where((hint) => tokenSet.contains(hint.token) && hint.hits > 0)
            .toList()
          ..sort((a, b) => b.hits.compareTo(a.hits));
    return List.unmodifiable(results);
  }

  @override
  Future<void> updateHints({
    String? categoryId,
    required Iterable<String> tokens,
    String? rejectedCategoryId,
  }) async {
    _store.runInTransaction(() {
      applyHintUpdates(
        _store.keywordHints,
        categoryId: categoryId,
        tokens: tokens,
        rejectedCategoryId: rejectedCategoryId,
      );
    });
  }

  /// Applies hint increments/decrements directly inside an active transaction.
  static void applyHintUpdates(
    Map<(String, String), KeywordHint> hintMap, {
    String? categoryId,
    required Iterable<String> tokens,
    String? rejectedCategoryId,
  }) {
    for (final rawToken in tokens) {
      final token = rawToken.trim().toLowerCase();
      if (token.length < 3) continue;

      if (categoryId != null) {
        final chosenKey = (token, categoryId);
        final current = hintMap[chosenKey];
        hintMap[chosenKey] = KeywordHint(
          token: token,
          categoryId: categoryId,
          hits: (current?.hits ?? 0) + 1,
        );
      }

      if (rejectedCategoryId != null && rejectedCategoryId != categoryId) {
        final rejectedKey = (token, rejectedCategoryId);
        final rejected = hintMap[rejectedKey];
        if (rejected != null) {
          if (rejected.hits <= 1) {
            hintMap.remove(rejectedKey);
          } else {
            hintMap[rejectedKey] = rejected.copyWith(hits: rejected.hits - 1);
          }
        }
      }
    }
  }
}
