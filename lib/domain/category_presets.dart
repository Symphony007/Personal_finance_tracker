import 'package:koshya/domain/category_name.dart';
import 'package:koshya/domain/models/category.dart';

/// Custom monochrome PNG category icons stored under `assets/category_icons/`.
///
/// Each file is a 512x512 RGBA white alpha mask tinted at runtime and decoded
/// at display pixel size. Includes the 15 Spent icons and 4 Received icons.
const List<String> kCustomCategoryIconKeys = <String>[
  'food_dining',
  'groceries',
  'transport',
  'shopping_clothing',
  'household',
  'bills_utilities',
  'internet_subscriptions',
  'health',
  'personal_care',
  'fitness_sports',
  'social',
  'games',
  'education',
  'tech_gadgets',
  'repairs_services',
  'salary',
  'freelance',
  'pocket_money',
  'debt_return',
];

/// System-only custom monochrome PNG icons (used for Transfers and
/// `"Needs category"`, not offered in the custom category icon picker).
const List<String> kSystemCustomIconKeys = <String>[
  'self_transfer',
  'needs_category',
];

/// Exact filename overrides for PNG assets whose owner-provided filenames
/// contain spaces.
const Map<String, String> kCustomIconAssetFileMap = <String, String>{
  'pocket_money': 'pocket money.png',
  'self_transfer': 'self transfer.png',
};

/// Fast lookup set for all custom PNG icons (19 category + 2 system).
final Set<String> kAllCustomPngIconKeySet = Set<String>.unmodifiable(<String>[
  ...kCustomCategoryIconKeys,
  ...kSystemCustomIconKeys,
]);

/// Fast lookup set for the 19 custom PNG category icon keys.
final Set<String> kCustomCategoryIconKeySet = Set<String>.unmodifiable(
  kCustomCategoryIconKeys,
);

/// Existing vector design icon keys shown after the 15 custom icons in the
/// category icon picker. Custom categories default to `'tag'`.
const List<String> kDesignCategoryIconKeys = <String>[
  'tag',
  'utensils',
  'cart',
  'car',
  'bag',
  'bolt',
  'play',
  'heart',
  'home',
  'book',
  'plane',
  'gift',
  'repeat',
  'bank',
  'coin',
  'wallet',
  'sparkle',
  'lock',
  'calendar',
  'inbox',
  'user',
  'shield',
  'list',
  'chart',
];

/// Ordered list of icon keys displayed by the icon picker (15 custom first,
/// followed by the existing design vector icons).
const List<String> kPickerCategoryIconKeys = <String>[
  ...kCustomCategoryIconKeys,
  ...kDesignCategoryIconKeys,
];

/// Legacy domain icon keys preserved for compatibility with older records or
/// backups, mapped to the closest current [KIcon] vector name.
const Map<String, String> kLegacyDomainIconKeyMap = <String, String>{
  'utensils': 'utensils',
  'coffee': 'utensils',
  'shopping-basket': 'cart',
  'car': 'car',
  'train': 'car',
  'fuel': 'car',
  'receipt': 'bolt',
  'home': 'home',
  'shopping-bag': 'bag',
  'film': 'play',
  'heart-pulse': 'heart',
  'hand-heart': 'heart',
  'graduation-cap': 'book',
  'plane': 'plane',
  'sparkles': 'sparkle',
  'repeat': 'repeat',
  'gift': 'gift',
  'landmark': 'bank',
  'coins': 'coin',
  'wallet': 'wallet',
  'tag': 'tag',
  'wrench': 'repairs_services',
  'briefcase': 'wallet',
  'laptop': 'tech_gadgets',
  'percent': 'tag',
};

/// Canonical domain-known icon keys accepted for category icons.
const List<String> kCategoryIconKeys = <String>[
  ...kCustomCategoryIconKeys,
  ...kDesignCategoryIconKeys,
  'shopping-basket',
  'train',
  'fuel',
  'receipt',
  'shopping-bag',
  'film',
  'heart-pulse',
  'hand-heart',
  'graduation-cap',
  'sparkles',
  'landmark',
  'coins',
  'coffee',
  'wrench',
  'briefcase',
  'laptop',
  'percent',
];

/// Fast lookup set of allowed domain category icon keys.
final Set<String> kCategoryIconKeySet = Set<String>.unmodifiable(
  kCategoryIconKeys,
);

/// Returns `true` when [iconKey] is supported by Koshya's icon mapping.
bool isValidCategoryIconKey(String iconKey) =>
    kCategoryIconKeySet.contains(iconKey);

/// Default icon key for newly created custom categories.
const String kDefaultCustomCategoryIconKey = 'tag';

/// Ready-made expense category choice (never seeded; written to the database
/// only when a transaction using it is saved).
class CategoryPreset {
  const CategoryPreset({
    required this.name,
    required this.iconKey,
    this.aliases = const <String>[],
  });

  final String name;
  final String iconKey;
  final List<String> aliases;

  /// Normalized primary `nameKey` for duplicate checks.
  String get nameKey => normalizeCategoryNameKey(name);

  /// Normalized set of primary name + clearly equivalent alias keys.
  Set<String> get allNormalizedKeys => <String>{
    nameKey,
    for (final alias in aliases) normalizeCategoryNameKey(alias),
  };

  /// Returns `true` when [normalizedKey] matches this preset or one of its
  /// clearly equivalent aliases.
  bool matchesNormalizedKey(String normalizedKey) {
    if (normalizedKey.isEmpty) return false;
    if (normalizedKey == nameKey) return true;
    for (final alias in aliases) {
      if (normalizeCategoryNameKey(alias) == normalizedKey) return true;
    }
    return false;
  }
}

/// The 15 ready-made choices offered for **Spent** entries only (never seeded
/// and never containing `"Other"`).
const List<CategoryPreset> kSpentCategoryPresets = <CategoryPreset>[
  CategoryPreset(
    name: 'Food & Dining',
    iconKey: 'food_dining',
    aliases: <String>['food', 'dining', 'food dining'],
  ),
  CategoryPreset(
    name: 'Groceries',
    iconKey: 'groceries',
    aliases: <String>['grocery'],
  ),
  CategoryPreset(
    name: 'Transport',
    iconKey: 'transport',
    aliases: <String>['transportation', 'commute'],
  ),
  CategoryPreset(
    name: 'Shopping & Clothing',
    iconKey: 'shopping_clothing',
    aliases: <String>['shopping', 'clothing', 'clothes'],
  ),
  CategoryPreset(
    name: 'Household',
    iconKey: 'household',
    aliases: <String>['home', 'home & household'],
  ),
  CategoryPreset(
    name: 'Bills & Utilities',
    iconKey: 'bills_utilities',
    aliases: <String>['bills', 'utilities', 'utility'],
  ),
  CategoryPreset(
    name: 'Internet & Subscriptions',
    iconKey: 'internet_subscriptions',
    aliases: <String>['internet', 'subscriptions', 'subscription', 'wifi'],
  ),
  CategoryPreset(
    name: 'Health (Medicines)',
    iconKey: 'health',
    aliases: <String>[
      'health',
      'healthcare',
      'medical',
      'medicines',
      'medicine',
    ],
  ),
  CategoryPreset(
    name: 'Personal Care',
    iconKey: 'personal_care',
    aliases: <String>['grooming', 'skincare'],
  ),
  CategoryPreset(
    name: 'Fitness & Sports',
    iconKey: 'fitness_sports',
    aliases: <String>['fitness', 'sports', 'gym'],
  ),
  CategoryPreset(
    name: 'Social',
    iconKey: 'social',
    aliases: <String>['socials', 'hangouts'],
  ),
  CategoryPreset(
    name: 'Games',
    iconKey: 'games',
    aliases: <String>['game', 'gaming'],
  ),
  CategoryPreset(
    name: 'Education',
    iconKey: 'education',
    aliases: <String>['study', 'learning'],
  ),
  CategoryPreset(
    name: 'Tech & Gadgets',
    iconKey: 'tech_gadgets',
    aliases: <String>['tech', 'gadgets', 'electronics'],
  ),
  CategoryPreset(
    name: 'Repairs & Services',
    iconKey: 'repairs_services',
    aliases: <String>[
      'repairs',
      'repair',
      'services',
      'service',
      'maintenance',
    ],
  ),
];

/// The 4 ready-made choices offered for **Received** entries only (never
/// seeded; created only when a transaction using one is saved).
const List<CategoryPreset> kReceivedCategoryPresets = <CategoryPreset>[
  CategoryPreset(
    name: 'Salary',
    iconKey: 'salary',
    aliases: <String>['salaries'],
  ),
  CategoryPreset(
    name: 'Freelance',
    iconKey: 'freelance',
    aliases: <String>['freelancing'],
  ),
  CategoryPreset(
    name: 'Pocket Money',
    iconKey: 'pocket_money',
    aliases: <String>['pocketmoney'],
  ),
  CategoryPreset(
    name: 'Repayment',
    iconKey: 'debt_return',
    aliases: <String>['debt return', 'repayments'],
  ),
];

/// Finds the matching [CategoryPreset] for an exact or clearly equivalent
/// category [name], without modifying the user's stored category name.
CategoryPreset? matchCategoryPresetByName(String? name, {CategoryKind? kind}) {
  if (name == null) return null;
  final key = normalizeCategoryNameKey(name);
  if (key.isEmpty) return null;
  if (kind == null || kind == CategoryKind.expense) {
    for (final preset in kSpentCategoryPresets) {
      if (preset.matchesNormalizedKey(key)) return preset;
    }
  }
  if (kind == null || kind == CategoryKind.income) {
    for (final preset in kReceivedCategoryPresets) {
      if (preset.matchesNormalizedKey(key)) return preset;
    }
  }
  return null;
}

/// Returns the matching custom PNG `icon_key` for an existing category [name]
/// (exact or clearly equivalent name), or `null` if none matches.
String? resolveCustomCategoryIconForName(String? name, {CategoryKind? kind}) =>
    matchCategoryPresetByName(name, kind: kind)?.iconKey;

/// Returns the ready-made Spent choices that are not already represented by an
/// existing expense category (active OR archived) in [existingCategories].
List<CategoryPreset> availableSpentPresets(List<Category> existingCategories) {
  final existingExpenseKeys = <String>{
    for (final c in existingCategories)
      if (c.kind == CategoryKind.expense) c.nameKey,
  };
  return kSpentCategoryPresets
      .where((preset) {
        for (final key in preset.allNormalizedKeys) {
          if (existingExpenseKeys.contains(key)) return false;
        }
        return true;
      })
      .toList(growable: false);
}

/// Returns the ready-made Received choices that are not already represented by
/// an existing income category (active OR archived) in [existingCategories].
List<CategoryPreset> availableReceivedPresets(
  List<Category> existingCategories,
) {
  final existingIncomeKeys = <String>{
    for (final c in existingCategories)
      if (c.kind == CategoryKind.income) c.nameKey,
  };
  return kReceivedCategoryPresets
      .where((preset) {
        for (final key in preset.allNormalizedKeys) {
          if (existingIncomeKeys.contains(key)) return false;
        }
        return true;
      })
      .toList(growable: false);
}

/// Checks whether [rawName] duplicates an existing category of [kind] by exact
/// normalized `nameKey` or by matching the same ready-made preset/alias group.
///
/// When [includeArchived] is `true`, archived categories are checked too
/// (used by rename/merge duplicate detection and preset suppression).
/// When [excludeCategoryId] is supplied, that category is ignored.
Category? findDuplicateCategoryForName({
  required String rawName,
  required CategoryKind kind,
  required List<Category> categories,
  bool includeArchived = false,
  String? excludeCategoryId,
}) {
  final nameKey = normalizeCategoryNameKey(rawName);
  if (nameKey.isEmpty) return null;

  for (final c in categories) {
    if (c.id == excludeCategoryId) continue;
    if (!includeArchived && c.isArchived) continue;
    if (c.kind == kind && c.nameKey == nameKey) {
      return c;
    }
  }
  final targetPreset = matchCategoryPresetByName(rawName, kind: kind);
  if (targetPreset != null) {
    for (final c in categories) {
      if (c.id == excludeCategoryId) continue;
      if (!includeArchived && c.isArchived) continue;
      if (c.kind != kind) continue;
      if (targetPreset.matchesNormalizedKey(c.nameKey)) {
        return c;
      }
    }
  }
  return null;
}

/// Checks for an exact normalized `nameKey` collision within [kind] (including
/// archived rows), optionally excluding [excludeCategoryId].
Category? findExactCategoryByNameKey({
  required String rawName,
  required CategoryKind kind,
  required List<Category> categories,
  String? excludeCategoryId,
}) {
  final nameKey = normalizeCategoryNameKey(rawName);
  if (nameKey.isEmpty) return null;
  for (final c in categories) {
    if (c.id == excludeCategoryId) continue;
    if (c.kind == kind && c.nameKey == nameKey) {
      return c;
    }
  }
  return null;
}
