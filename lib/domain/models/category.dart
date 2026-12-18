import 'package:koshya/domain/models/local_date.dart';

/// Income and expense categories are strictly separated (HLD 7.2).
enum CategoryKind { expense, income }

/// Immutable category model (`CATEGORY` in HLD section 6).
///
/// Categories start empty on a fresh install and are created only when saving
/// a transaction that uses them.
class Category {
  const Category({
    required this.id,
    required this.kind,
    required this.name,
    required this.nameKey,
    this.iconKey,
    required this.createdAt,
    this.archivedAt,
  });

  final String id;
  final CategoryKind kind;
  final String name;
  final String nameKey;
  final String? iconKey;
  final DateTime createdAt;
  final DateTime? archivedAt;

  bool get isArchived => archivedAt != null;

  Category copyWith({
    String? id,
    CategoryKind? kind,
    String? name,
    String? nameKey,
    String? Function()? iconKey,
    DateTime? createdAt,
    DateTime? Function()? archivedAt,
  }) {
    return Category(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      name: name ?? this.name,
      nameKey: nameKey ?? this.nameKey,
      iconKey: iconKey != null ? iconKey() : this.iconKey,
      createdAt: createdAt ?? this.createdAt,
      archivedAt: archivedAt != null ? archivedAt() : this.archivedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Category &&
          other.id == id &&
          other.kind == kind &&
          other.name == name &&
          other.nameKey == nameKey &&
          other.iconKey == iconKey &&
          other.createdAt == createdAt &&
          other.archivedAt == archivedAt);

  @override
  int get hashCode =>
      Object.hash(id, kind, name, nameKey, iconKey, createdAt, archivedAt);
}

/// Aggregated usage metrics for ordering quick category chips.
class CategoryUsage {
  const CategoryUsage({
    required this.category,
    required this.useCount,
    required this.lastUsedOn,
  });

  final Category category;
  final int useCount;
  final LocalDate? lastUsedOn;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CategoryUsage &&
          other.category == category &&
          other.useCount == useCount &&
          other.lastUsedOn == lastUsedOn);

  @override
  int get hashCode => Object.hash(category, useCount, lastUsedOn);
}
