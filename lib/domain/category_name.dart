/// Normalises a user-entered category [name] into a canonical `nameKey` for
/// duplicate detection within a category kind.
///
/// Rules:
/// - lowercase and trim surrounding whitespace
/// - treat `&` as `and`
/// - strip apostrophes and punctuation (replacing non-alphanumeric separators
///   with spaces)
/// - collapse repeated whitespace to a single space
String normalizeCategoryNameKey(String name) {
  final lowered = name.trim().toLowerCase();
  if (lowered.isEmpty) return '';

  // Remove apostrophes inside contractions/possessives ("Mom's" -> "moms").
  final withoutApostrophes = lowered.replaceAll(RegExp("['’]"), '');
  // Treat '&' as 'and' with spacing so "Food&Dining" matches "Food & Dining".
  final withAnd = withoutApostrophes.replaceAll('&', ' and ');
  // Strip remaining punctuation by turning non-letter/digit runs into spaces.
  final withoutPunctuation = withAnd.replaceAll(
    RegExp(r'[^\p{L}\p{N}\s]+', unicode: true),
    ' ',
  );
  // Collapse whitespace and trim.
  return withoutPunctuation.replaceAll(RegExp(r'\s+'), ' ').trim();
}
