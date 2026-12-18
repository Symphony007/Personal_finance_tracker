import 'package:koshya/domain/models/models.dart';

/// Contract for reading and updating learned category keyword hints.
abstract class KeywordHintRepository {
  Future<List<KeywordHint>> getHintsForTokens(Iterable<String> tokens);

  /// Increments hints for [categoryId] (when non-null) across [tokens] and
  /// optionally decrements hints for [rejectedCategoryId].
  Future<void> updateHints({
    String? categoryId,
    required Iterable<String> tokens,
    String? rejectedCategoryId,
  });
}
