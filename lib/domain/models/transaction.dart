import 'package:koshya/domain/models/local_date.dart';
import 'package:koshya/domain/money.dart';

/// Transaction direction/kind (`TRANSACTION.type` in HLD section 6).
enum TransactionType { expense, income, transfer, refund }

/// Confirmation state (`TRANSACTION.status` in HLD section 6).
enum TransactionStatus { confirmed, voided }

/// Origin of the record (`TRANSACTION.source` in HLD section 6).
enum TransactionSource { manual, detected }

/// Immutable transaction model (`TRANSACTION` in HLD section 6).
class Transaction {
  const Transaction({
    required this.id,
    required this.type,
    required this.status,
    required this.amount,
    required this.occurredOn,
    this.occurredTime,
    required this.accountId,
    this.toAccountId,
    this.categoryId,
    this.refundOfId,
    this.note = '',
    this.source = TransactionSource.manual,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  final String id;
  final TransactionType type;
  final TransactionStatus status;

  /// Always strictly greater than zero (`amount.paise > 0`).
  final Money amount;

  /// Date-only local calendar date (`YYYY-MM-DD`).
  final LocalDate occurredOn;
  final LocalTime? occurredTime;
  final String accountId;
  final String? toAccountId;

  /// Null means "Needs category" for expense/income/refund; always null for transfers.
  final String? categoryId;
  final String? refundOfId;
  final String note;
  final TransactionSource source;

  /// UTC timestamp of creation.
  final DateTime createdAt;

  /// UTC timestamp of last modification.
  final DateTime updatedAt;

  /// UTC timestamp of soft deletion, or null if active.
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;
  bool get isVoided => status == TransactionStatus.voided;
  bool get isConfirmed => status == TransactionStatus.confirmed;

  Transaction copyWith({
    String? id,
    TransactionType? type,
    TransactionStatus? status,
    Money? amount,
    LocalDate? occurredOn,
    LocalTime? Function()? occurredTime,
    String? accountId,
    String? Function()? toAccountId,
    String? Function()? categoryId,
    String? Function()? refundOfId,
    String? note,
    TransactionSource? source,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? Function()? deletedAt,
  }) {
    return Transaction(
      id: id ?? this.id,
      type: type ?? this.type,
      status: status ?? this.status,
      amount: amount ?? this.amount,
      occurredOn: occurredOn ?? this.occurredOn,
      occurredTime: occurredTime != null ? occurredTime() : this.occurredTime,
      accountId: accountId ?? this.accountId,
      toAccountId: toAccountId != null ? toAccountId() : this.toAccountId,
      categoryId: categoryId != null ? categoryId() : this.categoryId,
      refundOfId: refundOfId != null ? refundOfId() : this.refundOfId,
      note: note ?? this.note,
      source: source ?? this.source,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt != null ? deletedAt() : this.deletedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Transaction &&
          other.id == id &&
          other.type == type &&
          other.status == status &&
          other.amount == amount &&
          other.occurredOn == occurredOn &&
          other.occurredTime == occurredTime &&
          other.accountId == accountId &&
          other.toAccountId == toAccountId &&
          other.categoryId == categoryId &&
          other.refundOfId == refundOfId &&
          other.note == note &&
          other.source == source &&
          other.createdAt == createdAt &&
          other.updatedAt == updatedAt &&
          other.deletedAt == deletedAt);

  @override
  int get hashCode => Object.hash(
    id,
    type,
    status,
    amount,
    occurredOn,
    occurredTime,
    accountId,
    toAccountId,
    categoryId,
    refundOfId,
    note,
    source,
    createdAt,
    updatedAt,
    deletedAt,
  );
}

/// Unsaved or edited transaction payload passed into `saveTransaction`.
class TransactionDraft {
  const TransactionDraft({
    this.id,
    required this.type,
    this.status = TransactionStatus.confirmed,
    required this.amount,
    required this.occurredOn,
    this.occurredTime,
    required this.accountId,
    this.toAccountId,
    this.categoryId,
    this.refundOfId,
    this.note = '',
    this.source = TransactionSource.manual,
    this.rejectedCategoryId,
  });

  /// Existing transaction ID when updating, or null when inserting a new row.
  final String? id;
  final TransactionType type;
  final TransactionStatus status;
  final Money amount;
  final LocalDate occurredOn;
  final LocalTime? occurredTime;
  final String accountId;
  final String? toAccountId;
  final String? categoryId;
  final String? refundOfId;
  final String note;
  final TransactionSource source;

  /// Optional category ID that the user rejected from a suggestion (HLD 7.3).
  final String? rejectedCategoryId;
}
