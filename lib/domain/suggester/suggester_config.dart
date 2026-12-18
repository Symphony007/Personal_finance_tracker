/// Tunable thresholds and scoring constants for [CategorySuggester].
///
/// Keeping all thresholds in one place makes scoring transparent and easy to
/// calibrate without changing matching logic.
class SuggesterConfig {
  const SuggesterConfig({
    this.minDescriptionLength = 3,
    this.minTokenLength = 3,
    this.minLongWordEditLength = 5,
    this.maxEditDistanceForLongWords = 1,
    this.clearPreselectThreshold = 0.75,
    this.learnedHintMinScore = 1.15,
    this.learnedHintClearMarginRatio = 1.35,
    this.learnedHintClearMarginDelta = 0.35,
    this.learnedHintConfidenceBase = 0.78,
    this.learnedHintConfidenceSlope = 0.12,
    this.learnedHintMaxConfidence = 0.98,
    this.nameExactMatchConfidence = 0.95,
    this.nameOverlapMinScore = 0.65,
    this.nameMatchClearMargin = 0.08,
    this.vocabSingleMatchConfidence = 0.78,
    this.vocabMultiMatchConfidence = 0.90,
    this.vocabAmbiguousConfidence = 0.45,
    this.duplicateTokenOverlapThreshold = 0.50,
  });

  /// Minimum cleaned character count required before suggesting anything.
  final int minDescriptionLength;

  /// Minimum length of an individual token after stop-word removal.
  final int minTokenLength;

  /// Minimum word length before edit-distance-1 typo/near-match tolerance applies.
  final int minLongWordEditLength;

  /// Maximum edit distance permitted for long words (>= [minLongWordEditLength]).
  final int maxEditDistanceForLongWords;

  /// Confidence required to mark a suggestion `isClear == true` (safe to preselect).
  final double clearPreselectThreshold;

  /// Minimum `sum(log(1 + hits))` required for learned keyword hints to fire.
  ///
  /// Chosen so a single token with 3 saves (`ln(4) ≈ 1.386`) or 2 tokens with
  /// 1 save each (`2 * ln(2) ≈ 1.386`) beats the static vocabulary while a lone
  /// accidental save (`ln(2) ≈ 0.693`) or twice-rejected hint does not hijack it.
  final double learnedHintMinScore;

  /// Winner score must be at least this multiple of runner-up learned score.
  final double learnedHintClearMarginRatio;

  /// Winner score must also lead runner-up learned score by at least this delta.
  final double learnedHintClearMarginDelta;

  /// Base confidence assigned when learned hints cross [learnedHintMinScore].
  final double learnedHintConfidenceBase;

  /// Additional confidence per score unit above [learnedHintMinScore].
  final double learnedHintConfidenceSlope;

  /// Maximum confidence reported for learned hints.
  final double learnedHintMaxConfidence;

  /// Confidence when the cleaned description equals an existing `nameKey`.
  final double nameExactMatchConfidence;

  /// Minimum score for direct saved-category name matching.
  final double nameOverlapMinScore;

  /// Score lead required over a competing category name match to stay clear.
  final double nameMatchClearMargin;

  /// Confidence when a single vocabulary keyword clearly matches one entry.
  final double vocabSingleMatchConfidence;

  /// Confidence when two or more distinct vocabulary keywords match one entry.
  final double vocabMultiMatchConfidence;

  /// Lower confidence returned when multiple vocabulary entries tie (not clear).
  final double vocabAmbiguousConfidence;

  /// Minimum Jaccard token overlap considered a near-duplicate in the duplicate check.
  final double duplicateTokenOverlapThreshold;
}
