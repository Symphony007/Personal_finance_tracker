import 'dart:convert';

import 'package:koshya/domain/category_name.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/suggester/category_icons.dart';
import 'package:koshya/domain/suggester/text_normalizer.dart';

/// Error thrown when a vocabulary JSON document violates schema or uniqueness rules.
class VocabularyFormatException extends FormatException {
  const VocabularyFormatException(super.message);
}

/// A single built-in vocabulary entry mapping keywords to a suggested name.
class VocabularyEntry {
  VocabularyEntry({
    required this.name,
    required this.kind,
    required this.iconKey,
    required List<String> keywords,
    List<String> aliases = const [],
  }) : nameKey = normalizeCategoryNameKey(name),
       compactNameKey = normalizeCategoryNameKey(name).replaceAll(' ', ''),
       nameTokens = Set<String>.unmodifiable(
         normalizedCategoryNameTokens(name),
       ),
       keywords = List<String>.unmodifiable(keywords),
       normalizedKeywords = List<String>.unmodifiable(
         keywords.expand((k) => normalizeDescription(k).tokens).toSet(),
       ),
       aliases = List<String>.unmodifiable(aliases),
       aliasKeys = Set<String>.unmodifiable(
         aliases.map(normalizeCategoryNameKey).where((k) => k.isNotEmpty),
       ),
       compactAliasKeys = List<String>.unmodifiable(
         aliases
             .map((a) => normalizeCategoryNameKey(a).replaceAll(' ', ''))
             .where((k) => k.isNotEmpty),
       ),
       aliasTokenSets = List<Set<String>>.unmodifiable(
         aliases
             .map(
               (a) => Set<String>.unmodifiable(normalizedCategoryNameTokens(a)),
             )
             .where((s) => s.isNotEmpty),
       );

  final String name;
  final String nameKey;
  final String compactNameKey;
  final Set<String> nameTokens;
  final CategoryKind kind;
  final String iconKey;
  final List<String> keywords;
  final List<String> normalizedKeywords;
  final List<String> aliases;
  final Set<String> aliasKeys;
  final List<String> compactAliasKeys;
  final List<Set<String>> aliasTokenSets;
}

/// Parsed, validated starter vocabulary with fast lookup indices.
class Vocabulary {
  Vocabulary._(this.entries, this._expenseByToken, this._incomeByToken);

  /// Parses and validates a JSON vocabulary string (`assets/data/vocabulary.json`).
  factory Vocabulary.parseJson(String jsonSource) {
    final decoded = json.decode(jsonSource);
    if (decoded is! Map<String, dynamic>) {
      throw const VocabularyFormatException(
        'Vocabulary root must be a JSON object.',
      );
    }
    final rawEntries = decoded['entries'];
    if (rawEntries is! List<dynamic>) {
      throw const VocabularyFormatException(
        'Vocabulary "entries" must be a list.',
      );
    }

    final parsedEntries = <VocabularyEntry>[];
    final seenNamesByKind = <CategoryKind, Set<String>>{
      CategoryKind.expense: <String>{},
      CategoryKind.income: <String>{},
    };
    final keywordToSuggestedName = <String, String>{};
    final expenseByToken = <String, VocabularyEntry>{};
    final incomeByToken = <String, VocabularyEntry>{};

    for (var i = 0; i < rawEntries.length; i++) {
      final raw = rawEntries[i];
      if (raw is! Map<String, dynamic>) {
        throw VocabularyFormatException('Entry at index $i must be an object.');
      }

      final name = (raw['name'] as String?)?.trim() ?? '';
      if (name.isEmpty) {
        throw VocabularyFormatException(
          'Entry $i is missing a non-empty name.',
        );
      }
      final nameKey = normalizeCategoryNameKey(name);
      if (nameKey.isEmpty || nameKey.split(' ').contains('other')) {
        throw VocabularyFormatException(
          'Entry "$name" violates the no-"Other" rule.',
        );
      }

      final rawKind = (raw['kind'] as String?)?.trim();
      final CategoryKind kind;
      if (rawKind == 'expense') {
        kind = CategoryKind.expense;
      } else if (rawKind == 'income') {
        kind = CategoryKind.income;
      } else {
        throw VocabularyFormatException(
          'Entry "$name" has invalid kind "$rawKind".',
        );
      }

      if (!seenNamesByKind[kind]!.add(nameKey)) {
        throw VocabularyFormatException(
          'Duplicate entry "$name" for kind ${kind.name}.',
        );
      }

      final iconKey = (raw['iconKey'] as String?)?.trim() ?? '';
      if (!isValidCategoryIconKey(iconKey)) {
        throw VocabularyFormatException(
          'Entry "$name" references unknown iconKey "$iconKey".',
        );
      }

      final rawKeywords = raw['keywords'];
      if (rawKeywords is! List<dynamic> || rawKeywords.isEmpty) {
        throw VocabularyFormatException(
          'Entry "$name" must provide at least one keyword.',
        );
      }
      final keywords = rawKeywords.cast<String>();

      final rawAliases = raw['aliases'];
      final aliases = rawAliases == null
          ? const <String>[]
          : (rawAliases as List<dynamic>).cast<String>();

      final entry = VocabularyEntry(
        name: name,
        kind: kind,
        iconKey: iconKey,
        keywords: keywords,
        aliases: aliases,
      );

      for (final token in entry.normalizedKeywords) {
        final existingName = keywordToSuggestedName[token];
        if (existingName != null && existingName != entry.name) {
          throw VocabularyFormatException(
            'Keyword token "$token" maps to both "$existingName" and "${entry.name}".',
          );
        }
        keywordToSuggestedName[token] = entry.name;
        final kindMap = kind == CategoryKind.expense
            ? expenseByToken
            : incomeByToken;
        kindMap[token] = entry;
      }

      parsedEntries.add(entry);
    }

    return Vocabulary._(
      List<VocabularyEntry>.unmodifiable(parsedEntries),
      Map<String, VocabularyEntry>.unmodifiable(expenseByToken),
      Map<String, VocabularyEntry>.unmodifiable(incomeByToken),
    );
  }

  /// Creates an empty vocabulary (useful in isolated unit tests).
  factory Vocabulary.empty() => Vocabulary._(const [], const {}, const {});

  final List<VocabularyEntry> entries;
  final Map<String, VocabularyEntry> _expenseByToken;
  final Map<String, VocabularyEntry> _incomeByToken;

  /// Looks up the [VocabularyEntry] mapped to normalised [token] for [kind].
  VocabularyEntry? lookupToken(String token, CategoryKind kind) {
    return switch (kind) {
      CategoryKind.expense => _expenseByToken[token],
      CategoryKind.income => _incomeByToken[token],
    };
  }
}
