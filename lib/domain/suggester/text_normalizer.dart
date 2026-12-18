import 'dart:math' as math;

import 'package:koshya/domain/category_name.dart';

/// Stop-words dropped during transaction description normalisation (HLD 7.3).
///
/// Notice `bill` is intentionally NOT a stop-word so descriptions like
/// `"electricity bill"` retain their domain signal.
const Set<String> kSuggesterStopWords = <String>{
  'for',
  'with',
  'at',
  'to',
  'the',
  'and',
  'my',
  'a',
  'an',
  'of',
  'on',
  'in',
  'from',
  'via',
  'paid',
  'payment',
  'by',
  'rs',
  'inr',
};

/// Result of normalising a raw transaction description.
class NormalizedDescription {
  const NormalizedDescription({
    required this.cleanedText,
    required this.tokens,
  });

  /// Lowercased description with punctuation and emoji stripped and spaces collapsed.
  final String cleanedText;

  /// Distinct meaningful stemmed tokens in order of first appearance.
  final List<String> tokens;
}

final RegExp _apostrophesPattern = RegExp("['’]");
final RegExp _nonAlnumUnicodePattern = RegExp(
  r'[^\p{L}\p{N}\s]+',
  unicode: true,
);
final RegExp _whitespacePattern = RegExp(r'\s+');
final RegExp _consonantIesPattern = RegExp(r'[^aeiou]ies$');
final RegExp _esSuffixPattern = RegExp(r'(ss|sh|ch|x|z)es$');

/// Strips simple regular English plural endings from a lowercased token.
String stemSimplePlural(String token) {
  if (token.length <= 3 ||
      token.endsWith('ss') ||
      token.endsWith('us') ||
      token.endsWith('is')) {
    return token;
  }
  if (token.length > 4 && _consonantIesPattern.hasMatch(token)) {
    return '${token.substring(0, token.length - 3)}y';
  }
  if (token.length > 4 && _esSuffixPattern.hasMatch(token)) {
    return token.substring(0, token.length - 2);
  }
  if (token.endsWith('s')) {
    return token.substring(0, token.length - 1);
  }
  return token;
}

/// Cleans text by lowercasing, removing apostrophes, stripping punctuation and
/// emoji, and collapsing whitespace.
String cleanSuggesterText(String text) {
  return text
      .toLowerCase()
      .replaceAll(_apostrophesPattern, '')
      .replaceAll(_nonAlnumUnicodePattern, ' ')
      .replaceAll(_whitespacePattern, ' ')
      .trim();
}

/// Normalises a transaction [description] per HLD 7.3 step 1.
NormalizedDescription normalizeDescription(
  String description, {
  int minTokenLength = 3,
}) {
  final cleaned = cleanSuggesterText(description);
  if (cleaned.isEmpty) {
    return const NormalizedDescription(cleanedText: '', tokens: []);
  }

  final seen = <String>{};
  final tokens = <String>[];
  for (final raw in cleaned.split(' ')) {
    if (raw.length < minTokenLength || kSuggesterStopWords.contains(raw)) {
      continue;
    }
    final stemmed = stemSimplePlural(raw);
    if (stemmed.length < minTokenLength ||
        kSuggesterStopWords.contains(stemmed)) {
      continue;
    }
    if (seen.add(stemmed)) {
      tokens.add(stemmed);
    }
  }
  return NormalizedDescription(
    cleanedText: cleaned,
    tokens: List<String>.unmodifiable(tokens),
  );
}

/// Fast path returning a mutable [Set] of stemmed meaningful tokens directly
/// from a pre-normalised [nameKey], avoiding intermediate list allocations.
Set<String> extractTokenSetFromNameKey(
  String nameKey, {
  int minTokenLength = 3,
}) {
  if (nameKey.isEmpty) return const <String>{};
  if (!nameKey.contains(' ')) {
    if (nameKey.length < minTokenLength ||
        kSuggesterStopWords.contains(nameKey)) {
      return const <String>{};
    }
    final stemmed = stemSimplePlural(nameKey);
    if (stemmed.length < minTokenLength ||
        kSuggesterStopWords.contains(stemmed)) {
      return const <String>{};
    }
    return <String>{stemmed};
  }
  final tokens = <String>{};
  for (final raw in nameKey.split(' ')) {
    if (raw.length < minTokenLength || kSuggesterStopWords.contains(raw)) {
      continue;
    }
    final stemmed = stemSimplePlural(raw);
    if (stemmed.length < minTokenLength ||
        kSuggesterStopWords.contains(stemmed)) {
      continue;
    }
    tokens.add(stemmed);
  }
  return tokens;
}

/// Extracts stemmed meaningful tokens from a pre-normalised [nameKey].
///
/// Avoids regex work when [Category.nameKey] is already normalised cleanly.
List<String> normalizedTokensFromNameKey(
  String nameKey, {
  int minTokenLength = 3,
}) {
  if (nameKey.isEmpty) return const [];
  final seen = <String>{};
  final tokens = <String>[];
  for (final raw in nameKey.split(' ')) {
    if (raw.length < minTokenLength || kSuggesterStopWords.contains(raw)) {
      continue;
    }
    final stemmed = stemSimplePlural(raw);
    if (stemmed.length < minTokenLength ||
        kSuggesterStopWords.contains(stemmed)) {
      continue;
    }
    if (seen.add(stemmed)) {
      tokens.add(stemmed);
    }
  }
  return List<String>.unmodifiable(tokens);
}

/// Extracts stemmed meaningful tokens from a category name or alias.
List<String> normalizedCategoryNameTokens(
  String name, {
  int minTokenLength = 3,
}) => normalizedTokensFromNameKey(
  normalizeCategoryNameKey(name),
  minTokenLength: minTokenLength,
);

/// Computes Optimal String Alignment (Damerau-Levenshtein) edit distance
/// between [a] and [b], counting a single adjacent character swap as 1 edit.
int levenshteinDistance(String a, String b) {
  if (a == b) return 0;
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;

  final lenA = a.length;
  final lenB = b.length;
  var twoBack = List<int>.filled(lenB + 1, 0);
  var prev = List<int>.generate(lenB + 1, (i) => i);
  var curr = List<int>.filled(lenB + 1, 0);

  for (var i = 0; i < lenA; i++) {
    curr[0] = i + 1;
    final ca = a.codeUnitAt(i);
    for (var j = 0; j < lenB; j++) {
      final cb = b.codeUnitAt(j);
      final cost = ca == cb ? 0 : 1;
      var best = math.min(
        math.min(curr[j] + 1, prev[j + 1] + 1),
        prev[j] + cost,
      );
      if (i > 0 &&
          j > 0 &&
          ca == b.codeUnitAt(j - 1) &&
          a.codeUnitAt(i - 1) == cb) {
        best = math.min(best, twoBack[j - 1] + cost);
      }
      curr[j + 1] = best;
    }
    final temp = twoBack;
    twoBack = prev;
    prev = curr;
    curr = temp;
  }
  return prev[lenB];
}

/// Fast, zero-allocation check for OSA/Damerau-Levenshtein distance `<= 1`
/// between two strings (counting 1 substitution, insertion, deletion, or
/// adjacent character transposition).
bool isEditDistanceAtMostOne(String a, String b) {
  if (a == b) return true;
  final lenA = a.length;
  final lenB = b.length;
  final diff = lenA - lenB;
  if (diff > 1 || diff < -1) return false;

  if (diff == 0) {
    var firstMismatch = -1;
    for (var i = 0; i < lenA; i++) {
      if (a.codeUnitAt(i) != b.codeUnitAt(i)) {
        if (firstMismatch == -1) {
          firstMismatch = i;
        } else if (i == firstMismatch + 1 &&
            a.codeUnitAt(firstMismatch) == b.codeUnitAt(i) &&
            a.codeUnitAt(i) == b.codeUnitAt(firstMismatch)) {
          // Single adjacent transposition; rest must match identically.
          for (var k = i + 1; k < lenA; k++) {
            if (a.codeUnitAt(k) != b.codeUnitAt(k)) return false;
          }
          return true;
        } else {
          // Substitution: check remaining characters match after firstMismatch?
          // Not adjacent swap, and this is a 2nd mismatch -> distance >= 2.
          return false;
        }
      }
    }
    return true;
  }

  // Insertion / deletion of 1 character.
  final shorter = lenA < lenB ? a : b;
  final longer = lenA < lenB ? b : a;
  var i = 0;
  var j = 0;
  var skipped = false;
  while (i < shorter.length && j < longer.length) {
    if (shorter.codeUnitAt(i) == longer.codeUnitAt(j)) {
      i++;
      j++;
    } else if (!skipped) {
      skipped = true;
      j++;
    } else {
      return false;
    }
  }
  return true;
}

/// Returns `true` when [a] and [b] are both at least [minLength] characters and
/// differ by at most [maxDistance] single-character edits.
bool isNearWordMatch(
  String a,
  String b, {
  int minLength = 5,
  int maxDistance = 1,
}) {
  if (a == b) return true;
  if (a.length < minLength || b.length < minLength) return false;
  if ((a.length - b.length).abs() > maxDistance) return false;
  if (maxDistance == 1) {
    return isEditDistanceAtMostOne(a, b);
  }
  return levenshteinDistance(a, b) <= maxDistance;
}
