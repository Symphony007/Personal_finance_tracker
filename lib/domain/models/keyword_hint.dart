/// Legacy learned token -> category record kept solely for DB schema v1 and
/// `.koshya` v1 backup compatibility. Automatic hint learning was removed.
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
