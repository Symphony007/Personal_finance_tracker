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

const Set<String> _stopWords = {
  'for',
  'with',
  'at',
  'to',
  'the',
  'and',
  'my',
  'on',
  'in',
  'of',
  'from',
  'via',
  'by',
  'rs',
  'inr',
};

/// Normalises a transaction description into distinct meaningful hint tokens
/// per HLD section 7.3 (step 1).
List<String> extractHintTokens(String text) {
  final cleaned = text
      .toLowerCase()
      .replaceAll(RegExp("['’]"), '')
      .replaceAll(RegExp(r'[^\p{L}\p{N}\s]+', unicode: true), ' ');
  final seen = <String>{};
  final result = <String>[];
  for (final raw in cleaned.split(RegExp(r'\s+'))) {
    if (raw.length < 3 || _stopWords.contains(raw)) continue;
    var token = raw;
    if (token.length > 3 && token.endsWith('s') && !token.endsWith('ss')) {
      token = token.substring(0, token.length - 1);
    }
    if (token.length < 3 || _stopWords.contains(token)) continue;
    if (seen.add(token)) {
      result.add(token);
    }
  }
  return List.unmodifiable(result);
}
