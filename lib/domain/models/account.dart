import 'package:koshya/domain/money.dart';

/// Account funding type (HLD D11).
enum AccountKind { cash, upi }

/// Immutable account model (`ACCOUNT` in HLD section 6).
class Account {
  const Account({
    required this.id,
    required this.name,
    required this.kind,
    this.openingBalance = Money.zero,
    this.archivedAt,
  });

  final String id;
  final String name;
  final AccountKind kind;
  final Money openingBalance;
  final DateTime? archivedAt;

  bool get isArchived => archivedAt != null;

  Account copyWith({
    String? id,
    String? name,
    AccountKind? kind,
    Money? openingBalance,
    DateTime? Function()? archivedAt,
  }) {
    return Account(
      id: id ?? this.id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      openingBalance: openingBalance ?? this.openingBalance,
      archivedAt: archivedAt != null ? archivedAt() : this.archivedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Account &&
          other.id == id &&
          other.name == name &&
          other.kind == kind &&
          other.openingBalance == openingBalance &&
          other.archivedAt == archivedAt);

  @override
  int get hashCode => Object.hash(id, name, kind, openingBalance, archivedAt);
}
