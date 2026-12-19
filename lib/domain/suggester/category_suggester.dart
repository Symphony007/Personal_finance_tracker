import 'dart:math' as math;

import 'package:koshya/domain/category_name.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/suggester/category_suggestion.dart';
import 'package:koshya/domain/suggester/suggester_config.dart';
import 'package:koshya/domain/suggester/text_normalizer.dart';
import 'package:koshya/domain/suggester/vocabulary.dart';

/// Pluggable contract for suggesting transaction categories from descriptions.
///
/// The current implementation is [KeywordCategorySuggester]; a future provider
/// (for example an opt-in AI categorizer approved by the owner) can implement
/// this interface without changing the Add transaction sheet or controllers.
abstract interface class CategorySuggester {
  /// Suggests an existing category, a new reusable category name, or [NoSuggestion].
  CategorySuggestion suggest({
    required String description,
    required CategoryKind kind,
    required List<Category> categories,
    required List<KeywordHint> hints,
  });

  /// Checks whether a user-entered category [name] matches an existing
  /// non-archived category of [kind] (normalised keys, aliases, near-matches).
  Category? findExistingMatch({
    required String name,
    required CategoryKind kind,
    required List<Category> categories,
  });
}

/// Pure, deterministic, offline keyword-based [CategorySuggester] following HLD 7.3.
class KeywordCategorySuggester implements CategorySuggester {
  const KeywordCategorySuggester(
    this.vocabulary, {
    this.config = const SuggesterConfig(),
  });

  final Vocabulary vocabulary;
  final SuggesterConfig config;

  @override
  CategorySuggestion suggest({
    required String description,
    required CategoryKind kind,
    required List<Category> categories,
    required List<KeywordHint> hints,
  }) {
    final norm = normalizeDescription(
      description,
      minTokenLength: config.minTokenLength,
    );
    if (norm.cleanedText.length < config.minDescriptionLength ||
        norm.tokens.isEmpty) {
      return const NoSuggestion(
        reason: 'Needs at least 3 meaningful characters to suggest a category',
      );
    }

    final eligibleCategories = <Category>[];
    final eligibleById = <String, Category>{};
    for (final c in categories) {
      if (!c.isArchived && c.kind == kind) {
        eligibleCategories.add(c);
        eligibleById[c.id] = c;
      }
    }
    final tokenSet = norm.tokens.toSet();

    // Step 3: Learned keyword hints (strongest signal).
    final learned = _matchLearnedHints(
      tokens: norm.tokens,
      tokenSet: tokenSet,
      eligibleById: eligibleById,
      hints: hints,
    );
    if (learned != null) return learned;

    final tokenizedCategories = <({Category category, Set<String> tokens})>[
      for (final c in eligibleCategories)
        (
          category: c,
          tokens: extractTokenSetFromNameKey(
            c.nameKey,
            minTokenLength: config.minTokenLength,
          ),
        ),
    ];

    // Step 4: Name match against saved non-archived categories of the same kind.
    final nameMatch = _matchExistingCategoryName(
      norm: norm,
      tokenSet: tokenSet,
      tokenizedCategories: tokenizedCategories,
    );
    if (nameMatch != null) return nameMatch;

    // Step 5: Built-in vocabulary lookup guarded by near-duplicate detection.
    final vocabMatch = _matchVocabularyWithDuplicateCheck(
      norm: norm,
      kind: kind,
      tokenizedCategories: tokenizedCategories,
    );
    if (vocabMatch != null) return vocabMatch;

    // Step 6: Honest "Needs category".
    return const NoSuggestion(
      reason: 'No learned hint, saved category, or vocabulary keyword matched',
    );
  }

  @override
  Category? findExistingMatch({
    required String name,
    required CategoryKind kind,
    required List<Category> categories,
  }) {
    final nameKey = normalizeCategoryNameKey(name);
    if (nameKey.isEmpty) return null;

    final eligible = <({Category category, Set<String> tokens})>[];
    for (final c in categories) {
      if (c.isArchived || c.kind != kind) continue;
      if (c.nameKey == nameKey) return c;
      eligible.add((
        category: c,
        tokens: extractTokenSetFromNameKey(
          c.nameKey,
          minTokenLength: config.minTokenLength,
        ),
      ));
    }
    if (eligible.isEmpty) return null;

    final candidateTokens = extractTokenSetFromNameKey(
      nameKey,
      minTokenLength: config.minTokenLength,
    );
    final compactCandidate = nameKey.replaceAll(' ', '');

    // Direct alias lookup via vocabulary entries of matching kind.
    for (final entry in vocabulary.entries) {
      if (entry.kind != kind) continue;
      final matchesEntry =
          entry.nameKey == nameKey ||
          entry.aliasKeys.contains(nameKey) ||
          isNearWordMatch(
            compactCandidate,
            entry.compactNameKey,
            minLength: config.minLongWordEditLength,
            maxDistance: config.maxEditDistanceForLongWords,
          ) ||
          entry.compactAliasKeys.any(
            (alias) => isNearWordMatch(
              compactCandidate,
              alias,
              minLength: config.minLongWordEditLength,
              maxDistance: config.maxEditDistanceForLongWords,
            ),
          );
      if (matchesEntry) {
        final near = _findNearDuplicateExisting(
          proposed: entry,
          tokenizedCategories: eligible,
        );
        if (near != null) return near;
      }
    }

    // Direct long-word edit distance or token match against existing categories.
    for (final existing in eligible) {
      final compactExisting = existing.category.nameKey.replaceAll(' ', '');
      if (isNearWordMatch(
        compactExisting,
        compactCandidate,
        minLength: config.minLongWordEditLength,
        maxDistance: config.maxEditDistanceForLongWords,
      )) {
        return existing.category;
      }
      if (candidateTokens.isNotEmpty &&
          existing.tokens.isNotEmpty &&
          _tokensNearMatch(existing.tokens, candidateTokens)) {
        return existing.category;
      }
    }
    return null;
  }

  ExistingCategorySuggestion? _matchLearnedHints({
    required List<String> tokens,
    required Set<String> tokenSet,
    required Map<String, Category> eligibleById,
    required List<KeywordHint> hints,
  }) {
    if (eligibleById.isEmpty || hints.isEmpty) return null;

    final scores = <String, double>{};
    final matchedTokensByCat = <String, Set<String>>{};

    for (final hint in hints) {
      if (hint.hits <= 0 ||
          !tokenSet.contains(hint.token) ||
          !eligibleById.containsKey(hint.categoryId)) {
        continue;
      }

      final contribution = math.log(1 + hint.hits);
      scores[hint.categoryId] = (scores[hint.categoryId] ?? 0.0) + contribution;
      matchedTokensByCat
          .putIfAbsent(hint.categoryId, () => <String>{})
          .add(hint.token);
    }

    if (scores.isEmpty) return null;

    final ranked = scores.entries.toList()
      ..sort((a, b) {
        final cmp = b.value.compareTo(a.value);
        return cmp != 0 ? cmp : a.key.compareTo(b.key);
      });

    final top = ranked.first;
    final runnerUpScore = ranked.length > 1 ? ranked[1].value : 0.0;

    if (top.value < config.learnedHintMinScore) {
      return null;
    }

    final clearlyBeatsRunnerUp =
        runnerUpScore == 0.0 ||
        (top.value >= runnerUpScore * config.learnedHintClearMarginRatio &&
            (top.value - runnerUpScore) >= config.learnedHintClearMarginDelta);
    if (!clearlyBeatsRunnerUp) {
      return null;
    }

    final confidence =
        (config.learnedHintConfidenceBase +
                config.learnedHintConfidenceSlope *
                    (top.value - config.learnedHintMinScore))
            .clamp(0.0, config.learnedHintMaxConfidence);
    final matchedTokens = tokens
        .where((t) => matchedTokensByCat[top.key]!.contains(t))
        .toList(growable: false);
    final categoryName = eligibleById[top.key]!.name;

    return ExistingCategorySuggestion(
      categoryId: top.key,
      confidence: confidence,
      isClear: confidence >= config.clearPreselectThreshold,
      reason:
          'Learned from past entries for ${matchedTokens.map((t) => '"$t"').join(', ')} -> $categoryName',
    );
  }

  ExistingCategorySuggestion? _matchExistingCategoryName({
    required NormalizedDescription norm,
    required Set<String> tokenSet,
    required List<({Category category, Set<String> tokens})>
    tokenizedCategories,
  }) {
    if (tokenizedCategories.isEmpty) return null;

    final descNormalizedKey = normalizeCategoryNameKey(norm.cleanedText);
    final scored = <({Category category, double score, String reason})>[];

    for (final entry in tokenizedCategories) {
      final cat = entry.category;
      if (descNormalizedKey == cat.nameKey) {
        scored.add((
          category: cat,
          score: config.nameExactMatchConfidence,
          reason: 'Exact match with existing category "${cat.name}"',
        ));
        continue;
      }

      final catTokens = entry.tokens;
      if (catTokens.isEmpty) continue;

      var exactMatches = 0;
      var fuzzyMatches = 0;
      for (final dTok in tokenSet) {
        if (catTokens.contains(dTok)) {
          exactMatches++;
        } else if (dTok.length >= config.minLongWordEditLength &&
            catTokens.any(
              (cTok) => isNearWordMatch(
                dTok,
                cTok,
                minLength: config.minLongWordEditLength,
                maxDistance: config.maxEditDistanceForLongWords,
              ),
            )) {
          fuzzyMatches++;
        }
      }

      final totalMatched = exactMatches + fuzzyMatches;
      if (totalMatched == 0) continue;

      final descCoverage = totalMatched / tokenSet.length;
      final catCoverage = totalMatched / catTokens.length;
      final jaccard =
          totalMatched / (tokenSet.length + catTokens.length - totalMatched);

      double score;
      if (catCoverage == 1.0) {
        score = exactMatches == catTokens.length ? 0.90 : 0.84;
      } else if (descCoverage == 1.0) {
        score = exactMatches == tokenSet.length ? 0.84 : 0.78;
      } else {
        score =
            0.70 +
            0.20 * math.max(jaccard, math.max(descCoverage, catCoverage) * 0.6);
      }
      if (exactMatches == 0 && fuzzyMatches > 0) {
        score -= 0.04;
      }
      score = score.clamp(0.0, 0.94);

      if (score >= config.nameOverlapMinScore) {
        scored.add((
          category: cat,
          score: score,
          reason: 'Matches existing category name "${cat.name}"',
        ));
      }
    }

    if (scored.isEmpty) return null;

    scored.sort((a, b) {
      final cmp = b.score.compareTo(a.score);
      return cmp != 0 ? cmp : a.category.nameKey.compareTo(b.category.nameKey);
    });

    final best = scored.first;
    final secondScore = scored.length > 1 ? scored[1].score : 0.0;
    final isTied =
        scored.length > 1 &&
        (best.score - secondScore) < config.nameMatchClearMargin;

    final effectiveConfidence = isTied
        ? math.min(best.score, 0.55)
        : best.score;
    return ExistingCategorySuggestion(
      categoryId: best.category.id,
      confidence: effectiveConfidence,
      isClear: !isTied && effectiveConfidence >= config.clearPreselectThreshold,
      reason: isTied
          ? '${best.reason} (close match with "${scored[1].category.name}")'
          : best.reason,
    );
  }

  CategorySuggestion? _matchVocabularyWithDuplicateCheck({
    required NormalizedDescription norm,
    required CategoryKind kind,
    required List<({Category category, Set<String> tokens})>
    tokenizedCategories,
  }) {
    final counts = <VocabularyEntry, List<String>>{};
    for (final token in norm.tokens) {
      final entry = vocabulary.lookupToken(token, kind);
      if (entry != null) {
        counts.putIfAbsent(entry, () => <String>[]).add(token);
      }
    }

    if (counts.isEmpty) return null;

    final ranked = counts.entries.toList()
      ..sort((a, b) {
        final cmp = b.value.length.compareTo(a.value.length);
        return cmp != 0 ? cmp : a.key.nameKey.compareTo(b.key.nameKey);
      });

    final top = ranked.first;
    final topHits = top.value.length;
    final isTied = ranked.length > 1 && ranked[1].value.length == topHits;

    final confidence = isTied
        ? config.vocabAmbiguousConfidence
        : (topHits >= 2
              ? config.vocabMultiMatchConfidence
              : config.vocabSingleMatchConfidence);
    final isClear = !isTied && confidence >= config.clearPreselectThreshold;

    final nearMatch = _findNearDuplicateExisting(
      proposed: top.key,
      tokenizedCategories: tokenizedCategories,
    );
    if (nearMatch != null) {
      return ExistingCategorySuggestion(
        categoryId: nearMatch.id,
        confidence: confidence,
        isClear: isClear,
        reason:
            'Vocabulary match "${top.key.name}" maps to existing category "${nearMatch.name}"',
      );
    }

    return NewCategorySuggestion(
      name: top.key.name,
      iconKey: top.key.iconKey,
      confidence: confidence,
      isClear: isClear,
      reason: isTied
          ? 'Keywords match multiple categories; confirm before creating "${top.key.name}"'
          : 'Matches keyword${topHits > 1 ? 's' : ''}: ${top.value.map((k) => '"$k"').join(', ')}',
    );
  }

  /// Checks normalised names, vocabulary aliases, token overlap, and edit
  /// distance `<= 1` (for words `>= 5` letters) to prevent near-duplicates.
  Category? _findNearDuplicateExisting({
    required VocabularyEntry proposed,
    required List<({Category category, Set<String> tokens})>
    tokenizedCategories,
  }) {
    if (tokenizedCategories.isEmpty) return null;

    for (final entry in tokenizedCategories) {
      final existing = entry.category;
      // 1. Exact normalised nameKey match.
      if (existing.nameKey == proposed.nameKey) {
        return existing;
      }

      // 2. Exact match against any configured alias key.
      if (proposed.aliasKeys.contains(existing.nameKey)) {
        return existing;
      }

      // 3. Long-word edit distance <= 1 on full collapsed key (e.g. "Grocrey" vs "Grocery").
      final compactExisting = existing.nameKey.replaceAll(' ', '');
      if (isNearWordMatch(
            compactExisting,
            proposed.compactNameKey,
            minLength: config.minLongWordEditLength,
            maxDistance: config.maxEditDistanceForLongWords,
          ) ||
          proposed.compactAliasKeys.any(
            (compactAlias) => isNearWordMatch(
              compactExisting,
              compactAlias,
              minLength: config.minLongWordEditLength,
              maxDistance: config.maxEditDistanceForLongWords,
            ),
          )) {
        return existing;
      }

      // 4. Meaningful token overlap & long-word edit distance <= 1 per token.
      final existingTokens = entry.tokens;
      if (existingTokens.isEmpty) continue;

      if (_tokensNearMatch(existingTokens, proposed.nameTokens)) {
        return existing;
      }
      for (final aliasTokens in proposed.aliasTokenSets) {
        if (_tokensNearMatch(existingTokens, aliasTokens)) {
          return existing;
        }
      }
    }
    return null;
  }

  bool _tokensNearMatch(
    Set<String> existingTokens,
    Set<String> candidateTokens,
  ) {
    if (existingTokens.isEmpty || candidateTokens.isEmpty) return false;
    var matches = 0;
    for (final eTok in existingTokens) {
      if (candidateTokens.contains(eTok) ||
          candidateTokens.any(
            (cTok) => isNearWordMatch(
              eTok,
              cTok,
              minLength: config.minLongWordEditLength,
              maxDistance: config.maxEditDistanceForLongWords,
            ),
          )) {
        matches++;
      }
    }
    if (matches == 0) return false;

    final existingContained = matches == existingTokens.length;
    final candidateContained = matches >= candidateTokens.length;
    if (existingContained || candidateContained) return true;

    final unionSize = existingTokens.length + candidateTokens.length - matches;
    final jaccard = matches / unionSize;
    return jaccard >= config.duplicateTokenOverlapThreshold;
  }
}
