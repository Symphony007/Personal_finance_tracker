/// Canonical domain-known icon keys supported by the UI icon mapping.
///
/// Every icon key referenced by `assets/data/vocabulary.json` and demo/seed
/// data must appear in [kCategoryIconKeys].
const List<String> kCategoryIconKeys = <String>[
  'utensils',
  'shopping-basket',
  'car',
  'fuel',
  'receipt',
  'home',
  'shopping-bag',
  'film',
  'heart-pulse',
  'graduation-cap',
  'plane',
  'sparkles',
  'repeat',
  'gift',
  'hand-heart',
  'wrench',
  'percent',
  'briefcase',
  'laptop',
  'landmark',
  'coffee',
  'train',
  'coins',
  'wallet',
  'tag',
];

/// Fast lookup set of allowed domain category icon keys.
final Set<String> kCategoryIconKeySet = Set<String>.unmodifiable(
  kCategoryIconKeys,
);

/// Returns `true` when [iconKey] is supported by Koshya's UI icon mapping.
bool isValidCategoryIconKey(String iconKey) =>
    kCategoryIconKeySet.contains(iconKey);
