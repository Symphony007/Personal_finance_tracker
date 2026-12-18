import 'package:drift/drift.dart';

/// Account table (`ACCOUNT` in HLD section 6).
@DataClassName('AccountRow')
class Accounts extends Table {
  @override
  String get tableName => 'account';

  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get kind => text()();
  IntColumn get openingPaise => integer().named('opening_paise')();
  TextColumn get archivedAt => text().named('archived_at').nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => ["CHECK (kind IN ('cash', 'upi'))"];
}

/// Category table (`CATEGORY` in HLD section 6).
@DataClassName('CategoryRow')
class Categories extends Table {
  @override
  String get tableName => 'category';

  TextColumn get id => text()();
  TextColumn get kind => text()();
  TextColumn get name => text()();
  TextColumn get nameKey => text().named('name_key')();
  TextColumn get iconKey => text().named('icon_key').nullable()();
  TextColumn get createdAt => text().named('created_at')();
  TextColumn get archivedAt => text().named('archived_at').nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {kind, nameKey},
  ];

  @override
  List<String> get customConstraints => [
    "CHECK (kind IN ('expense', 'income'))",
  ];
}

/// Transactions table (`TRANSACTION` in HLD section 6; named `transactions`
/// to avoid clashing with SQL's `TRANSACTION` keyword).
@DataClassName('TransactionRow')
@TableIndex(name: 'idx_transactions_occurred_on', columns: {#occurredOn})
@TableIndex(
  name: 'idx_transactions_active_occurred_on',
  columns: {#deletedAt, #occurredOn},
)
@TableIndex(name: 'idx_transactions_category_id', columns: {#categoryId})
@TableIndex(
  name: 'idx_transactions_active_category_id',
  columns: {#deletedAt, #categoryId},
)
@TableIndex(name: 'idx_transactions_account_id', columns: {#accountId})
@TableIndex(name: 'idx_transactions_deleted_at', columns: {#deletedAt})
@TableIndex(name: 'idx_transactions_refund_of_id', columns: {#refundOfId})
@TableIndex(
  name: 'idx_transactions_type_status_occurred',
  columns: {#type, #status, #occurredOn},
)
class Transactions extends Table {
  @override
  String get tableName => 'transactions';

  TextColumn get id => text()();
  TextColumn get type => text()();
  TextColumn get status => text()();
  IntColumn get amountPaise => integer().named('amount_paise')();
  TextColumn get occurredOn => text().named('occurred_on')();
  TextColumn get occurredTime => text().named('occurred_time').nullable()();
  @ReferenceName('outgoingTransactions')
  TextColumn get accountId =>
      text().named('account_id').references(Accounts, #id)();
  @ReferenceName('incomingTransfers')
  TextColumn get toAccountId =>
      text().named('to_account_id').nullable().references(Accounts, #id)();
  TextColumn get categoryId =>
      text().named('category_id').nullable().references(Categories, #id)();
  TextColumn get refundOfId =>
      text().named('refund_of_id').nullable().references(Transactions, #id)();
  TextColumn get note => text().withDefault(const Constant(''))();
  TextColumn get source => text()();
  TextColumn get createdAt => text().named('created_at')();
  TextColumn get updatedAt => text().named('updated_at')();
  TextColumn get deletedAt => text().named('deleted_at').nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'CHECK (amount_paise > 0)',
    "CHECK (type IN ('expense', 'income', 'transfer', 'refund'))",
    "CHECK (status IN ('confirmed', 'voided'))",
    "CHECK (source IN ('manual', 'detected'))",
    "CHECK ((type = 'transfer' AND to_account_id IS NOT NULL AND to_account_id != account_id AND category_id IS NULL) OR (type != 'transfer' AND to_account_id IS NULL))",
    "CHECK ((type = 'refund' AND refund_of_id IS NOT NULL) OR (type != 'refund' AND refund_of_id IS NULL))",
  ];
}

/// Keyword hint table (`KEYWORD_HINT` in HLD section 6).
@DataClassName('KeywordHintRow')
class KeywordHints extends Table {
  @override
  String get tableName => 'keyword_hint';

  TextColumn get token => text()();
  TextColumn get categoryId => text()
      .named('category_id')
      .references(Categories, #id, onDelete: KeyAction.cascade)();
  IntColumn get hits => integer()();

  @override
  Set<Column<Object>> get primaryKey => {token, categoryId};

  @override
  List<String> get customConstraints => ['CHECK (hits >= 0)'];
}

/// Pending detections table (`PENDING_DETECTION` in HLD section 6).
///
/// Table schema is created in v1; repository/UI come in Phase 6.
@DataClassName('PendingDetectionRow')
class PendingDetections extends Table {
  @override
  String get tableName => 'pending_detection';

  TextColumn get id => text()();
  IntColumn get amountPaise => integer().named('amount_paise')();
  TextColumn get direction => text()();
  TextColumn get occurredOn => text().named('occurred_on')();
  TextColumn get counterparty => text()();
  TextColumn get reference => text()();
  TextColumn get state => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'CHECK (amount_paise > 0)',
    "CHECK (direction IN ('debit', 'credit'))",
    "CHECK (state IN ('pending', 'postponed', 'dismissed'))",
  ];
}
