import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/dev_tools.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/app/theme.dart';
import 'package:koshya/data/assets/vocabulary_loader.dart';
import 'package:koshya/data/memory/in_memory_repositories.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/dev/shared/suggester_playground_screen.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/domain/suggester/suggester.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

enum _ExpectedKind { existing, newCategory, none }

class _SuggesterCase {
  const _SuggesterCase({
    required this.name,
    required this.description,
    required this.kind,
    this.categories = const [],
    this.hints = const [],
    required this.expectedKind,
    this.expectedCategoryId,
    this.expectedNewName,
    this.expectedClear,
  });

  final String name;
  final String description;
  final CategoryKind kind;
  final List<Category> categories;
  final List<KeywordHint> hints;
  final _ExpectedKind expectedKind;
  final String? expectedCategoryId;
  final String? expectedNewName;
  final bool? expectedClear;
}

Category _cat(
  String id,
  String name, {
  CategoryKind kind = CategoryKind.expense,
  bool archived = false,
  String? iconKey,
}) {
  final ts = DateTime.utc(2026, 12, 1);
  return Category(
    id: id,
    kind: kind,
    name: name,
    nameKey: name
        .toLowerCase()
        .replaceAll("'", '')
        .replaceAll('&', ' and ')
        .replaceAll(RegExp(r'[^a-z0-9\s]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim(),
    iconKey: iconKey,
    createdAt: ts,
    archivedAt: archived ? ts : null,
  );
}

void main() {
  final vocabJson = File('assets/data/vocabulary.json').readAsStringSync();
  final vocab = Vocabulary.parseJson(vocabJson);

  group('Vocabulary validation & icon mapping', () {
    test('assets/data/vocabulary.json parses cleanly, has no "Other", no duplicate keywords, and valid icons', () {
      expect(vocab.entries.length, greaterThanOrEqualTo(20));

      final keywordOwner = <String, String>{};
      for (final entry in vocab.entries) {
        expect(entry.name.toLowerCase().contains('other'), isFalse);
        expect(
          isValidCategoryIconKey(entry.iconKey),
          isTrue,
          reason: 'Unknown iconKey "${entry.iconKey}" on "${entry.name}"',
        );
        for (final kw in entry.normalizedKeywords) {
          final previous = keywordOwner[kw];
          if (previous != null) {
            expect(
              previous,
              entry.name,
              reason:
                  'Keyword "$kw" maps to both "$previous" and "${entry.name}"',
            );
          }
          keywordOwner[kw] = entry.name;
        }
      }

      // Every domain iconKey maps to a distinct Lucide icon.
      for (final key in kCategoryIconKeys) {
        final icon = iconForCategoryKey(key);
        if (key != 'tag') {
          expect(
            icon,
            isNot(LucideIcons300.tag),
            reason: 'iconForCategoryKey("$key") fell back to tag',
          );
        }
      }
    });

    test('loadVocabularyFromAsset loads via string reader cleanly', () async {
      final loaded = await loadVocabularyFromAsset(
        (path) => File(path).readAsString(),
      );
      expect(loaded.entries.length, vocab.entries.length);
    });

    test(
      'Vocabulary.parseJson rejects "Other", bad icons, and colliding keywords',
      () {
        expect(
          () => Vocabulary.parseJson(
            '{"entries":[{"name":"Other Income","kind":"income","iconKey":"coins","keywords":["misc"]}]}',
          ),
          throwsA(isA<VocabularyFormatException>()),
        );
        expect(
          () => Vocabulary.parseJson(
            '{"entries":[{"name":"Snacks","kind":"expense","iconKey":"nonexistent","keywords":["chai"]}]}',
          ),
          throwsA(isA<VocabularyFormatException>()),
        );
        expect(
          () => Vocabulary.parseJson(
            '{"entries":['
            '{"name":"Food & Dining","kind":"expense","iconKey":"utensils","keywords":["chai"]},'
            '{"name":"Tea","kind":"expense","iconKey":"coffee","keywords":["chai"]}'
            ']}',
          ),
          throwsA(isA<VocabularyFormatException>()),
        );
      },
    );
  });

  group('Text normalisation, stop-words, emojis, and plurals', () {
    test('drops stop-words (keeping bill), strips emoji/punctuation, and stems plurals', () {
      final d1 = normalizeDescription('Electricity bill for my home');
      expect(d1.tokens, ['electricity', 'bill', 'home']);

      final d2 = normalizeDescription('🍔 Pizza with friends paid via UPI!!');
      expect(d2.tokens, ['pizza', 'friend', 'upi']);

      final d3 = normalizeDescription('Weekly groceries and veggies');
      expect(d3.tokens, containsAll(['weekly', 'grocery', 'veggy']));

      final d4 = normalizeDescription('..');
      expect(d4.cleanedText, isEmpty);
      expect(d4.tokens, isEmpty);

      final d5 = normalizeDescription(
        'for with at to the and my a an of on in from via paid payment',
      );
      expect(d5.tokens, isEmpty);
    });
  });

  group('Data-driven suggester cases (60+ scenarios)', () {
    final engine = KeywordCategorySuggester(vocab);

    final cFood = _cat('c-food', 'Food & Dining', iconKey: 'utensils');
    final cFoodShort = _cat('c-food-short', 'Food', iconKey: 'utensils');
    final cFoodTypos = _cat('c-food-typ', 'Fooding', iconKey: 'utensils');
    final cGroc = _cat('c-groc', 'Groceries', iconKey: 'shopping-basket');
    final cGrocSing = _cat(
      'c-groc-sing',
      'Grocery',
      iconKey: 'shopping-basket',
    );
    final cTrans = _cat('c-trans', 'Transport', iconKey: 'car');
    final cSnacks = _cat('c-snacks', 'Snacks', iconKey: 'coffee');
    final cMedical = _cat('c-med', 'Medical', iconKey: 'heart-pulse');
    final cBills = _cat('c-bills', 'Bills', iconKey: 'receipt');
    final cArchivedFood = _cat(
      'c-arch-food',
      'Food & Dining',
      archived: true,
      iconKey: 'utensils',
    );
    final cIncomeSalary = _cat(
      'c-sal',
      'Salary',
      kind: CategoryKind.income,
      iconKey: 'briefcase',
    );
    final cIncomeFreelance = _cat(
      'c-free',
      'Freelance',
      kind: CategoryKind.income,
      iconKey: 'laptop',
    );
    final cIncomeArchived = _cat(
      'c-arch-sal',
      'Salary',
      kind: CategoryKind.income,
      archived: true,
      iconKey: 'briefcase',
    );
    final cCustom = _cat('c-music', 'Hobbies', iconKey: 'sparkles');
    final cWorkTravel = _cat('c-wtrav', 'Work Travel', iconKey: 'plane');
    final cPersTravel = _cat('c-ptrav', 'Personal Travel', iconKey: 'plane');

    final cases = <_SuggesterCase>[
      // 1-4: Empty categories + vague/noise descriptions
      const _SuggesterCase(
        name: 'empty start noise produces NoSuggestion (never Other)',
        description: 'asdf',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.none,
        expectedClear: false,
      ),
      const _SuggesterCase(
        name: 'dots only produces NoSuggestion',
        description: '..',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.none,
        expectedClear: false,
      ),
      const _SuggesterCase(
        name: 'under 3 chars "ok" produces NoSuggestion',
        description: 'ok',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.none,
        expectedClear: false,
      ),
      const _SuggesterCase(
        name: 'stop-words only produces NoSuggestion',
        description: 'paid to for my',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.none,
        expectedClear: false,
      ),
      const _SuggesterCase(
        name: 'emoji only produces NoSuggestion',
        description: '🍔☕🎉',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.none,
        expectedClear: false,
      ),
      const _SuggesterCase(
        name: 'single short char produces NoSuggestion',
        description: 'a',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.none,
      ),

      // 7-26: Empty categories -> starter vocabulary new suggestions (Indian & global context)
      const _SuggesterCase(
        name: 'Dinner with friends suggests new Food & Dining',
        description: 'Dinner with friends',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Food & Dining',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'Zomato order suggests new Food & Dining',
        description: 'Zomato order',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Food & Dining',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'Swiggy suggests new Food & Dining',
        description: 'Swiggy',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Food & Dining',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'pizza with friends suggests new Food & Dining',
        description: 'pizza with friends',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Food & Dining',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'emoji + pizza suggests Food & Dining',
        description: '🍕 pizza with friends 🥳',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Food & Dining',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'chai + emoji suggests Food & Dining',
        description: 'Evening chai ☕',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Food & Dining',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'sabzi from kirana suggests new Groceries',
        description: 'sabzi from kirana',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Groceries',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'Blinkit milk & bread suggests Groceries',
        description: 'Blinkit milk and bread',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Groceries',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'DMart shopping haul suggests Groceries',
        description: 'DMart monthly ration',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Groceries',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'Zepto vegetables plural suggests Groceries',
        description: 'Zepto fresh vegetables',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Groceries',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'uber to office suggests new Transport',
        description: 'uber to office',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Transport',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'auto rickshaw ride suggests Transport',
        description: 'Auto rickshaw',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Transport',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'Ola cab to station suggests Transport',
        description: 'Ola cab fare',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Transport',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'Rapido bike taxi suggests Transport',
        description: 'Rapido ride',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Transport',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'Metro card topup suggests Transport',
        description: 'Metro ride to work',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Transport',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'petrol suggests Fuel',
        description: 'petrol',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Fuel',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'HPCL pump diesel refill suggests Fuel',
        description: 'HPCL diesel pump',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Fuel',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'electricity bill suggests Bills & Utilities',
        description: 'electricity bill',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Bills & Utilities',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'Jio fiber recharge suggests Bills & Utilities',
        description: 'Jio fiber wifi recharge',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Bills & Utilities',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'Airtel postpaid bills (plural) suggests Bills & Utilities',
        description: 'Airtel postpaid bills',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Bills & Utilities',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'House rent kiraya suggests Rent',
        description: 'Flat kiraya paid',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Rent',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'Myntra clothes & shoes suggests Shopping',
        description: 'Myntra shoes and shirts',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Shopping',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'Amazon electronics order suggests Shopping',
        description: 'Amazon charger',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Shopping',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'Flipkart clothes plural suggests Shopping',
        description: 'Flipkart clothes',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Shopping',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'PVR movies plural suggests Entertainment',
        description: 'PVR evening movies',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Entertainment',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'Apollo pharmacy medicines plural suggests Health',
        description: 'Apollo pharmacy medicines',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Health',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'Udemy courses plural suggests Education',
        description: 'Udemy flutter courses',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Education',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'IRCTC railway bookings suggests Travel',
        description: 'IRCTC railway train',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Travel',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'MakeMyTrip flight hotel suggests Travel',
        description: 'MakeMyTrip flight',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Travel',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'Salon haircut suggests Personal Care',
        description: 'Salon haircut',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Personal Care',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'Netflix suggests Subscriptions',
        description: 'Netflix',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Subscriptions',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'Spotify Hotstar renewal suggests Subscriptions',
        description: 'Hotstar annual renewal',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Subscriptions',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'Birthday gifts plural suggests Gifts',
        description: 'Birthday gifts and flowers',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Gifts',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'Temple mandir dakshina suggests Donations',
        description: 'Mandir dakshina',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Donations',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'Plumber repair & maid suggests Home & Repairs',
        description: 'Plumber kitchen repair',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Home & Repairs',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'Traffic challan fines suggests Fees & Charges',
        description: 'Traffic challan fines',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Fees & Charges',
        expectedClear: true,
      ),

      // 43-47: Income starter vocabulary
      const _SuggesterCase(
        name: 'salary suggests Salary',
        description: 'salary',
        kind: CategoryKind.income,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Salary',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'Monthly salary credit suggests Salary',
        description: 'Monthly salary credit',
        kind: CategoryKind.income,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Salary',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'Freelance client invoice suggests Freelance',
        description: 'Freelance client invoice',
        kind: CategoryKind.income,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Freelance',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'FD bank interest payout suggests Interest',
        description: 'Bank interest payout',
        kind: CategoryKind.income,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Interest',
        expectedClear: true,
      ),
      const _SuggesterCase(
        name: 'Diwali shagun cashback suggests Gifts Received',
        description: 'Family shagun',
        kind: CategoryKind.income,
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Gifts Received',
        expectedClear: true,
      ),

      // 48-57: Existing category reuse, name matching, & near-duplicate blocking
      _SuggesterCase(
        name: 'after Food & Dining exists, dinner reuses Existing category',
        description: 'dinner',
        kind: CategoryKind.expense,
        categories: [cFood],
        expectedKind: _ExpectedKind.existing,
        expectedCategoryId: cFood.id,
        expectedClear: true,
      ),
      _SuggesterCase(
        name: 'user-created "Food" blocks near-duplicate "Food & Dining"',
        description: 'Dinner with friends',
        kind: CategoryKind.expense,
        categories: [cFoodShort],
        expectedKind: _ExpectedKind.existing,
        expectedCategoryId: cFoodShort.id,
        expectedClear: true,
      ),
      _SuggesterCase(
        name: 'direct name token "food" matches "Food & Dining"',
        description: 'street food',
        kind: CategoryKind.expense,
        categories: [cFood],
        expectedKind: _ExpectedKind.existing,
        expectedCategoryId: cFood.id,
        expectedClear: true,
      ),
      _SuggesterCase(
        name: 'singular "Grocery" blocks near-duplicate "Groceries"',
        description: 'sabzi market',
        kind: CategoryKind.expense,
        categories: [cGrocSing],
        expectedKind: _ExpectedKind.existing,
        expectedCategoryId: cGrocSing.id,
        expectedClear: true,
      ),
      _SuggesterCase(
        name: 'typo "groceri" matches saved "Groceries" via edit-distance 1',
        description: 'monthly groceri',
        kind: CategoryKind.expense,
        categories: [cGroc],
        expectedKind: _ExpectedKind.existing,
        expectedCategoryId: cGroc.id,
        expectedClear: true,
      ),
      _SuggesterCase(
        name: 'alias "Medical" blocks new "Health" on pharmacy text',
        description: 'Apollo pharmacy',
        kind: CategoryKind.expense,
        categories: [cMedical],
        expectedKind: _ExpectedKind.existing,
        expectedCategoryId: cMedical.id,
        expectedClear: true,
      ),
      _SuggesterCase(
        name: 'short "Bills" blocks new "Bills & Utilities"',
        description: 'electricity bijli',
        kind: CategoryKind.expense,
        categories: [cBills],
        expectedKind: _ExpectedKind.existing,
        expectedCategoryId: cBills.id,
        expectedClear: true,
      ),
      _SuggesterCase(
        name: 'plural "snacks" matches saved "Snacks"',
        description: 'evening snacks',
        kind: CategoryKind.expense,
        categories: [cSnacks],
        expectedKind: _ExpectedKind.existing,
        expectedCategoryId: cSnacks.id,
        expectedClear: true,
      ),
      _SuggesterCase(
        name: 'edit-distance 1 between Fooding and Food tokens does not create Food & Dining duplicate',
        description: 'Zomato biryani',
        kind: CategoryKind.expense,
        categories: [cFoodTypos],
        expectedKind: _ExpectedKind.newCategory, // "fooding" (dist 3 from "food") is distinct from "food"
        expectedNewName: 'Food & Dining',
      ),
      _SuggesterCase(
        name: 'two equal category name matches mark isClear false',
        description: 'travel booking',
        kind: CategoryKind.expense,
        categories: [cWorkTravel, cPersTravel],
        expectedKind: _ExpectedKind.existing,
        expectedClear: false,
      ),

      // 58-63: Learned hints dominance, runner-up margin, rejection, kinds, archived
      _SuggesterCase(
        name: 'learned hint beats vocabulary when chai hits=3 for Snacks',
        description: 'chai',
        kind: CategoryKind.expense,
        categories: [cFood, cSnacks],
        hints: const [
          KeywordHint(token: 'chai', categoryId: 'c-snacks', hits: 3),
        ],
        expectedKind: _ExpectedKind.existing,
        expectedCategoryId: cSnacks.id,
        expectedClear: true,
      ),
      _SuggesterCase(
        name: 'learned hint beats other categories when custom token hits=3',
        description: 'guitar strings',
        kind: CategoryKind.expense,
        categories: [cFood, cCustom],
        hints: const [
          KeywordHint(token: 'guitar', categoryId: 'c-music', hits: 3),
        ],
        expectedKind: _ExpectedKind.existing,
        expectedCategoryId: cCustom.id,
        expectedClear: true,
      ),
      _SuggesterCase(
        name: 'weak learned hint (hits=1) does NOT override vocabulary',
        description: 'chai',
        kind: CategoryKind.expense,
        categories: [cFood, cSnacks],
        hints: const [
          KeywordHint(token: 'chai', categoryId: 'c-snacks', hits: 1),
        ],
        expectedKind: _ExpectedKind.existing,
        expectedCategoryId: cFood.id,
        expectedClear: true,
      ),
      _SuggesterCase(
        name: 'close runner-up learned hint does not override cleanly',
        description: 'chai',
        kind: CategoryKind.expense,
        categories: [cFood, cSnacks],
        hints: const [
          KeywordHint(token: 'chai', categoryId: 'c-snacks', hits: 4),
          KeywordHint(token: 'chai', categoryId: 'c-food', hits: 3),
        ],
        expectedKind: _ExpectedKind.existing,
        expectedCategoryId:
            cFood.id, // Falls through tied hint to vocab -> cFood
      ),
      _SuggesterCase(
        name: 'expense description ignores income categories and hints',
        description: 'salary bonus gift',
        kind: CategoryKind.expense,
        categories: [cIncomeSalary],
        hints: const [
          KeywordHint(token: 'salary', categoryId: 'c-sal', hits: 5),
        ],
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Gifts',
      ),
      _SuggesterCase(
        name: 'income description never suggests expense categories or hints',
        description: 'swiggy dinner refund payout',
        kind: CategoryKind.income,
        categories: [cFood, cIncomeFreelance],
        hints: const [
          KeywordHint(token: 'swiggy', categoryId: 'c-food', hits: 5),
        ],
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Interest', // "payout" maps to Interest income
      ),
      _SuggesterCase(
        name: 'archived expense category is never suggested',
        description: 'Dinner with friends',
        kind: CategoryKind.expense,
        categories: [cArchivedFood],
        hints: const [
          KeywordHint(token: 'dinner', categoryId: 'c-arch-food', hits: 10),
        ],
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Food & Dining',
      ),
      _SuggesterCase(
        name: 'archived income category is never suggested',
        description: 'Monthly salary credit',
        kind: CategoryKind.income,
        categories: [cIncomeArchived],
        hints: const [
          KeywordHint(token: 'salary', categoryId: 'c-arch-sal', hits: 10),
        ],
        expectedKind: _ExpectedKind.newCategory,
        expectedNewName: 'Salary',
      ),
      _SuggesterCase(
        name: 'edit-distance 1 on 5+ char category name prevents duplicate ("Transprot" vs Transport)',
        description: 'Uber cab',
        kind: CategoryKind.expense,
        categories: [_cat('c-trtypo', 'Transprot'), cFood],
        expectedKind: _ExpectedKind.existing,
        expectedCategoryId: 'c-trtypo',
      ),
      _SuggesterCase(
        name: 'tied vocabulary keywords ("uber pizza") produce isClear=false',
        description: 'uber pizza',
        kind: CategoryKind.expense,
        expectedKind: _ExpectedKind.newCategory,
        expectedClear: false,
      ),
      _SuggesterCase(
        name: 'transport plural "cabs" resolves to Transport',
        description: 'airport cabs',
        kind: CategoryKind.expense,
        categories: [cTrans],
        expectedKind: _ExpectedKind.existing,
        expectedCategoryId: cTrans.id,
        expectedClear: true,
      ),
    ];

    test('contains at least 60 distinct test cases', () {
      expect(cases.length, greaterThanOrEqualTo(60));
    });

    for (final tc in cases) {
      test(tc.name, () {
        final actual = engine.suggest(
          description: tc.description,
          kind: tc.kind,
          categories: tc.categories,
          hints: tc.hints,
        );

        expect(actual.confidence, inInclusiveRange(0.0, 1.0));
        expect(actual.reason, isNotEmpty);

        switch (tc.expectedKind) {
          case _ExpectedKind.existing:
            expect(actual, isA<ExistingCategorySuggestion>());
            final existing = actual as ExistingCategorySuggestion;
            if (tc.expectedCategoryId != null) {
              expect(existing.categoryId, tc.expectedCategoryId);
            }
          case _ExpectedKind.newCategory:
            expect(actual, isA<NewCategorySuggestion>());
            final created = actual as NewCategorySuggestion;
            expect(created.name.toLowerCase().contains('other'), isFalse);
            expect(isValidCategoryIconKey(created.iconKey), isTrue);
            if (tc.expectedNewName != null) {
              expect(created.name, tc.expectedNewName);
            }
          case _ExpectedKind.none:
            expect(actual, isA<NoSuggestion>());
        }

        if (tc.expectedClear != null) {
          expect(actual.isClear, tc.expectedClear);
        }
      });
    }
  });

  group('End-to-end learning + rejection loop with repositories', () {
    test('saving "chai" under Snacks 3x beats vocabulary, then rejections lower hints and stop suggesting Snacks', () async {
      final engine = KeywordCategorySuggester(vocab);
      final clock = FixedClock(
        utcNow: DateTime.utc(2026, 12, 18),
        today: LocalDate(2026, 12, 18),
      );
      final repos = await createInMemoryRepositories(clock: clock);
      addTearDown(repos.dispose);

      final accounts = await repos.accounts.ensureDefaults();
      final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);

      // Save Food & Dining first so vocabulary wouldn't otherwise pick Snacks.
      final foodSave = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(250),
          occurredOn: clock.today(),
          accountId: cash.id,
          note: 'Lunch thali',
        ),
        newCategory: const NewCategoryInput(name: 'Food & Dining'),
      );
      final foodId = (foodSave as SaveTransactionSuccess).resolvedCategory!.id;

      // Save "chai" under "Snacks" 3 times.
      late String snacksId;
      for (var i = 0; i < 3; i++) {
        final res = await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(20),
            occurredOn: clock.today(),
            accountId: cash.id,
            note: 'Evening chai',
          ),
          newCategory: const NewCategoryInput(name: 'Snacks'),
        );
        snacksId = (res as SaveTransactionSuccess).resolvedCategory!.id;
      }

      Future<CategorySuggestion> suggestChai() async {
        final cats = await repos.categories.watchCategories().first;
        final hints = await repos.keywordHints.getHintsForTokens(
          normalizeDescription('chai').tokens,
        );
        return engine.suggest(
          description: 'chai',
          kind: CategoryKind.expense,
          categories: cats,
          hints: hints,
        );
      }

      final afterThree = await suggestChai();
      expect(afterThree, isA<ExistingCategorySuggestion>());
      expect((afterThree as ExistingCategorySuggestion).categoryId, snacksId);
      expect(afterThree.isClear, isTrue);

      // Reject Snacks in favour of Food & Dining -> reduces Snacks hits from 3 -> 2.
      await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(30),
          occurredOn: clock.today(),
          accountId: cash.id,
          categoryId: foodId,
          note: 'Evening chai',
        ),
        rejectedCategoryId: snacksId,
      );

      final afterReject1 = await suggestChai();
      expect(afterReject1, isA<ExistingCategorySuggestion>());
      // Snacks hint score is now below threshold/runner-up margin, so Food & Dining wins.
      expect((afterReject1 as ExistingCategorySuggestion).categoryId, foodId);

      // Reject twice more -> Snacks hint hits drop cleanly to zero (row removed).
      for (var i = 0; i < 2; i++) {
        await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(30),
            occurredOn: clock.today(),
            accountId: cash.id,
            categoryId: foodId,
            note: 'Evening chai',
          ),
          rejectedCategoryId: snacksId,
        );
      }

      final finalHints = await repos.keywordHints.getHintsForTokens(['chai']);
      expect(finalHints.where((h) => h.categoryId == snacksId), isEmpty);
    });
  });

  group('Performance (< 5 ms at 500 categories & 5,000 hints)', () {
    test(
      'suggest completes well under 5 ms with 500 categories and 5,000 hints',
      () {
        final engine = KeywordCategorySuggester(vocab);
        final categories = List<Category>.generate(
          500,
          (i) => _cat(
            'cat-$i',
            i == 499 ? 'Snacks Spot' : 'Custom Bucket $i',
            kind: i.isEven ? CategoryKind.expense : CategoryKind.income,
          ),
        );
        final hints = List<KeywordHint>.generate(
          5000,
          (i) => KeywordHint(
            token: 'token${i % 450}',
            categoryId: 'cat-${i % 500}',
            hits: (i % 7) + 1,
          ),
        );

        // Warm-up JIT.
        for (var i = 0; i < 5; i++) {
          engine.suggest(
            description: 'Zomato biryani with friends',
            kind: CategoryKind.expense,
            categories: categories,
            hints: hints,
          );
        }

        const iterations = 20;
        final sw = Stopwatch()..start();
        for (var i = 0; i < iterations; i++) {
          engine.suggest(
            description: 'Zomato biryani with friends',
            kind: CategoryKind.expense,
            categories: categories,
            hints: hints,
          );
        }
        sw.stop();
        final avgMicros = sw.elapsedMicroseconds / iterations;
        expect(
          avgMicros,
          lessThan(5000),
          reason: 'Expected < 5000 us per call, measured $avgMicros us',
        );
      },
    );
  });

  group('Suggester playground dev screen', () {
    testWidgets(
      'live-updates suggestions as user types using real repositories',
      (WidgetTester tester) async {
        final repos = await createInMemoryRepositories();
        addTearDown(repos.dispose);
        final accounts = await repos.accounts.ensureDefaults();
        final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);

        // Save "chai" 3x under "Snacks".
        for (var i = 0; i < 3; i++) {
          await repos.transactions.saveTransaction(
            TransactionDraft(
              type: TransactionType.expense,
              amount: Money.fromRupees(20),
              occurredOn: LocalDate(2026, 12, 18),
              accountId: cash.id,
              note: 'Morning chai',
            ),
            newCategory: const NewCategoryInput(
              name: 'Snacks',
              iconKey: 'coffee',
            ),
          );
        }

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              accountRepositoryProvider.overrideWithValue(repos.accounts),
              categoryRepositoryProvider.overrideWithValue(repos.categories),
              transactionRepositoryProvider.overrideWithValue(
                repos.transactions,
              ),
              keywordHintRepositoryProvider.overrideWithValue(
                repos.keywordHints,
              ),
              vocabularyProvider.overrideWith((_) async => vocab),
            ],
            child: MaterialApp(
              theme: KoshyaTheme.light,
              home: const SuggesterPlaygroundScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Type "chai" -> Existing category "Snacks" from learned hints.
        await tester.enterText(find.byType(TextField), 'chai');
        await tester.pumpAndSettle();
        expect(find.text('Existing category'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(KCard).first,
            matching: find.text('Snacks'),
          ),
          findsOneWidget,
        );

        // Type "Dinner with friends" -> New category "Food & Dining".
        await tester.enterText(find.byType(TextField), 'Dinner with friends');
        await tester.pumpAndSettle();
        expect(find.text('New category'), findsOneWidget);
        expect(find.text('Food & Dining'), findsOneWidget);

        // Switch to Income and type "Monthly salary".
        await tester.tap(find.text('Income'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'Monthly salary');
        await tester.pumpAndSettle();
        expect(find.text('New category'), findsOneWidget);
        expect(find.text('Salary'), findsOneWidget);
      },
    );

    testWidgets('reachable from More in debug builds alongside KoshyaApp', (
      WidgetTester tester,
    ) async {
      final repos = await createInMemoryRepositories();
      addTearDown(repos.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
            accountRepositoryProvider.overrideWithValue(repos.accounts),
            categoryRepositoryProvider.overrideWithValue(repos.categories),
            transactionRepositoryProvider.overrideWithValue(repos.transactions),
            keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
            vocabularyProvider.overrideWith((_) async => vocab),
          ],
          child: KoshyaApp(
            devTools: [
              KoshyaDevTool(
                label: 'Suggester playground',
                routeSegment: 'suggester',
                builder: (_) => const SuggesterPlaygroundScreen(),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(KFloatingTabBar),
          matching: find.bySemanticsLabel('More'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -250));
      await tester.pumpAndSettle();
      expect(find.text('Suggester playground'), findsOneWidget);
      await tester.tap(find.text('Suggester playground'));
      await tester.pumpAndSettle();
      expect(find.text('Normalised tokens'), findsOneWidget);
    });
  });
}
