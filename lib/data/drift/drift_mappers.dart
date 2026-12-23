import 'package:koshya/data/drift/koshya_database.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';

Account accountFromRow(AccountRow row) {
  return Account(
    id: row.id,
    name: row.name,
    kind: AccountKind.values.byName(row.kind),
    openingBalance: Money.fromPaise(row.openingPaise),
    archivedAt: row.archivedAt == null
        ? null
        : DateTime.parse(row.archivedAt!).toUtc(),
  );
}

Category categoryFromRow(CategoryRow row) {
  return Category(
    id: row.id,
    kind: CategoryKind.values.byName(row.kind),
    name: row.name,
    nameKey: row.nameKey,
    iconKey: row.iconKey,
    createdAt: DateTime.parse(row.createdAt).toUtc(),
    archivedAt: row.archivedAt == null
        ? null
        : DateTime.parse(row.archivedAt!).toUtc(),
  );
}

Transaction transactionFromRow(TransactionRow row) {
  return Transaction(
    id: row.id,
    type: TransactionType.values.byName(row.type),
    status: TransactionStatus.values.byName(row.status),
    amount: Money.fromPaise(row.amountPaise),
    occurredOn: LocalDate.parse(row.occurredOn),
    occurredTime: row.occurredTime == null
        ? null
        : LocalTime.parse(row.occurredTime!),
    accountId: row.accountId,
    toAccountId: row.toAccountId,
    categoryId: row.categoryId,
    refundOfId: row.refundOfId,
    note: row.note,
    source: TransactionSource.values.byName(row.source),
    createdAt: DateTime.parse(row.createdAt).toUtc(),
    updatedAt: DateTime.parse(row.updatedAt).toUtc(),
    deletedAt: row.deletedAt == null
        ? null
        : DateTime.parse(row.deletedAt!).toUtc(),
  );
}

KeywordHint keywordHintFromRow(KeywordHintRow row) {
  return KeywordHint(
    token: row.token,
    categoryId: row.categoryId,
    hits: row.hits,
  );
}

PendingDetection pendingDetectionFromRow(PendingDetectionRow row) {
  return PendingDetection(
    id: row.id,
    amount: Money.fromPaise(row.amountPaise),
    direction: PendingDetectionDirection.values.byName(row.direction),
    occurredOn: LocalDate.parse(row.occurredOn),
    counterparty: row.counterparty,
    reference: row.reference,
    state: PendingDetectionState.values.byName(row.state),
  );
}
