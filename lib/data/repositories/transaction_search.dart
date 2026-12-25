import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';

/// Normalizes raw search text for case-insensitive, trimmed matching shared
/// between in-memory and SQLite repositories.
String normalizeActivitySearchQuery(String? raw) =>
    raw?.trim().toLowerCase() ?? '';

final RegExp _amountStripPattern = RegExp(r'[\u20B9,]+');
final RegExp _leadingSignPattern = RegExp(r'^[+\-\u2212]+');
final RegExp _amountTokenPattern = RegExp(r'^(?:\d+(?:\.\d*)?|\.\d+)$');

/// Extracts a plain numeric amount substring token from [normalizedQuery] when
/// the user searches by amount (for example `"450"`, `"₹450.5"`, or
/// `"1,24,350"`). Returns `null` for non-amount queries (including `"1 2"`).
String? extractAmountSearchToken(String normalizedQuery) {
  if (normalizedQuery.isEmpty) return null;
  var s = normalizedQuery.trim();
  if (s.startsWith(Money.minusSign) || s.startsWith('-') || s.startsWith('+')) {
    s = s.replaceFirst(_leadingSignPattern, '').trimLeft();
  }
  if (s.startsWith(Money.rupeeSymbol)) {
    s = s.substring(Money.rupeeSymbol.length).trimLeft();
  }
  final stripped = s.replaceAll(_amountStripPattern, '');
  if (!_amountTokenPattern.hasMatch(stripped)) return null;
  return stripped;
}

/// Canonical ungrouped decimal text for [amount] using integer paise only.
///
/// Whole rupees omit `.00` (`450`), while non-zero paise retain two digits
/// (`450.50`, `0.05`) so `"450"` matches both `₹450` and `₹450.50` and
/// `"450.5"` matches `₹450.50` only.
String amountSearchText(Money amount) {
  final absPaise = amount.paise.abs();
  final rupees = absPaise ~/ 100;
  final paise = absPaise % 100;
  if (paise == 0) return '$rupees';
  return '$rupees.${paise.toString().padLeft(2, '0')}';
}

/// Full 2-decimal ungrouped text (`450.00`) so searching `"450.00"` matches
/// whole-rupee amounts as well.
String amountSearchTextWithPaise(Money amount) {
  final absPaise = amount.paise.abs();
  final rupees = absPaise ~/ 100;
  final paise = absPaise % 100;
  return '$rupees.${paise.toString().padLeft(2, '0')}';
}

/// Matches [tx] against [normalizedQuery] across description/note, category
/// name, and (when [amountToken] is non-null) integer-derived amount text.
bool matchesActivitySearch({
  required Transaction tx,
  required String? categoryName,
  required String normalizedQuery,
  required String? amountToken,
}) {
  if (normalizedQuery.isEmpty) return true;
  if (tx.note.toLowerCase().contains(normalizedQuery)) return true;
  if (categoryName != null &&
      categoryName.toLowerCase().contains(normalizedQuery)) {
    return true;
  }
  if (amountToken != null) {
    if (amountSearchText(tx.amount).contains(amountToken)) return true;
    if (amountToken.contains('.') &&
        amountSearchTextWithPaise(tx.amount).contains(amountToken)) {
      return true;
    }
  }
  return false;
}
