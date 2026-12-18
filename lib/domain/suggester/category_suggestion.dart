/// Result produced by [CategorySuggester] for a transaction description.
sealed class CategorySuggestion {
  const CategorySuggestion({
    required this.confidence,
    required this.reason,
    required this.isClear,
  });

  /// Numeric confidence score in `[0.0, 1.0]`.
  final double confidence;

  /// Human-readable explanation of how this suggestion was chosen.
  final String reason;

  /// Whether confidence and separation are strong enough to preselect cleanly.
  final bool isClear;
}

/// Suggests an existing saved, non-archived category (`HLD 7.3` existing).
final class ExistingCategorySuggestion extends CategorySuggestion {
  const ExistingCategorySuggestion({
    required this.categoryId,
    required super.confidence,
    required super.reason,
    required super.isClear,
  });

  final String categoryId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ExistingCategorySuggestion &&
          other.categoryId == categoryId &&
          other.confidence == confidence &&
          other.reason == reason &&
          other.isClear == isClear);

  @override
  int get hashCode => Object.hash(categoryId, confidence, reason, isClear);
}

/// Suggests creating a reusable new category from the built-in vocabulary.
final class NewCategorySuggestion extends CategorySuggestion {
  const NewCategorySuggestion({
    required this.name,
    required this.iconKey,
    required super.confidence,
    required super.reason,
    required super.isClear,
  });

  final String name;
  final String iconKey;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NewCategorySuggestion &&
          other.name == name &&
          other.iconKey == iconKey &&
          other.confidence == confidence &&
          other.reason == reason &&
          other.isClear == isClear);

  @override
  int get hashCode => Object.hash(name, iconKey, confidence, reason, isClear);
}

/// Indicates there is not enough signal to suggest any category (`Needs category`).
final class NoSuggestion extends CategorySuggestion {
  const NoSuggestion({
    super.reason = 'Not enough details to suggest a category',
  }) : super(confidence: 0.0, isClear: false);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NoSuggestion && other.reason == reason);

  @override
  int get hashCode => reason.hashCode;
}
