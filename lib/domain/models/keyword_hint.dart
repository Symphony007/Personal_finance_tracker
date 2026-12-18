import 'package:koshya/domain/suggester/text_normalizer.dart';

/// Learned token -> category frequency (`KEYWORD_HINT` in HLD section 6).
class KeywordHint {
  const KeywordHint({
    required this.token,
    required this.categoryId,
    required this.hits,
  });

  final String token;
  final String categoryId;
  final int hits;

  KeywordHint copyWith({String? token, String? categoryId, int? hits}) {
    return KeywordHint(
      token: token ?? this.token,
      categoryId: categoryId ?? this.categoryId,
      hits: hits ?? this.hits,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KeywordHint &&
          other.token == token &&
          other.categoryId == categoryId &&
          other.hits == hits);

  @override
  int get hashCode => Object.hash(token, categoryId, hits);
}

/// Normalises a transaction description into distinct meaningful hint tokens
/// per HLD section 7.3 (step 1), sharing exact tokenisation with the suggester.
List<String> extractHintTokens(String text) =>
    normalizeDescription(text).tokens;
