import 'dart:convert';
import 'dart:typed_data';

import 'package:koshya/domain/backup/backup_models.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';

/// Generous payload size cap (50 MiB) guarding against DoS/OOM files while
/// easily fitting decades of personal finance records.
const int kMaxBackupJsonBytes = 50 * 1024 * 1024;

/// Generous record-count safety cap per section in a backup payload.
const int kMaxBackupRecordsPerSection = 500000;

/// Generous single-string length cap in a backup payload.
const int kMaxBackupStringLength = 10000;

/// Upper bound for individual amounts in a backup payload (₹1 lakh crore),
/// giving ample headroom above [Money.maxParsePaise] while blocking int64-wrap
/// attack payloads such as `5e18`.
const int kMaxBackupAmountPaise = 100000000000000;

/// Upper bound for legacy keyword-hint `hits` in a backup payload.
const int kMaxBackupKeywordHits = 1000000000;

/// Serializes a validated [BackupPayload] to canonical UTF-8 JSON bytes.
Uint8List encodeBackupPayload(BackupPayload payload) {
  final map = <String, Object?>{
    'format_version': payload.formatVersion,
    'app_schema_version': payload.appSchemaVersion,
    'exported_at': payload.exportedAt.toUtc().toIso8601String(),
    'prefs': <String, Object?>{
      // Kept as "dark" for v1 backup format compatibility.
      'appearance': 'dark',
      'profile_name': payload.prefs.profileName,
      'onboarding_completed': payload.prefs.onboardingCompleted,
    },
    'accounts': [
      for (final a in payload.accounts)
        <String, Object?>{
          'id': a.id,
          'name': a.name,
          'kind': a.kind.name,
          'opening_paise': a.openingBalance.paise,
          'archived_at': a.archivedAt?.toUtc().toIso8601String(),
        },
    ],
    'categories': [
      for (final c in payload.categories)
        <String, Object?>{
          'id': c.id,
          'kind': c.kind.name,
          'name': c.name,
          'name_key': c.nameKey,
          'icon_key': c.iconKey,
          'created_at': c.createdAt.toUtc().toIso8601String(),
          'archived_at': c.archivedAt?.toUtc().toIso8601String(),
        },
    ],
    'transactions': [
      for (final t in payload.transactions)
        <String, Object?>{
          'id': t.id,
          'type': t.type.name,
          'status': t.status.name,
          'amount_paise': t.amount.paise,
          'occurred_on': t.occurredOn.toIsoString(),
          'occurred_time': t.occurredTime?.toIsoString(),
          'account_id': t.accountId,
          'to_account_id': t.toAccountId,
          'category_id': t.categoryId,
          'refund_of_id': t.refundOfId,
          'note': t.note,
          'source': t.source.name,
          'created_at': t.createdAt.toUtc().toIso8601String(),
          'updated_at': t.updatedAt.toUtc().toIso8601String(),
          'deleted_at': t.deletedAt?.toUtc().toIso8601String(),
        },
    ],
    'keyword_hints': [
      for (final h in payload.keywordHints)
        <String, Object?>{
          'token': h.token,
          'category_id': h.categoryId,
          'hits': h.hits,
        },
    ],
    'pending_detections': [
      for (final d in payload.pendingDetections)
        <String, Object?>{
          'id': d.id,
          'amount_paise': d.amount.paise,
          'direction': d.direction.name,
          'occurred_on': d.occurredOn.toIsoString(),
          'counterparty': d.counterparty,
          'reference': d.reference,
          'state': d.state.name,
        },
    ],
  };
  return Uint8List.fromList(utf8.encode(jsonEncode(map)));
}

/// Strictly decodes and validates every version, field, invariant, and foreign
/// key inside decrypted backup JSON bytes before touching any database.
BackupOperationResult<({BackupPayload payload, BackupSummary summary})>
parseAndValidateBackupPayload(Uint8List jsonBytes) {
  if (jsonBytes.length > kMaxBackupJsonBytes) {
    return const BackupOperationFailure(
      BackupErrorKind.invalidPayload,
      'Backup data is too large to restore safely.',
    );
  }
  final Object? decoded;
  try {
    decoded = jsonDecode(utf8.decode(jsonBytes));
  } catch (_) {
    return const BackupOperationFailure(
      BackupErrorKind.invalidPayload,
      'Backup data is corrupted and cannot be read.',
    );
  }
  if (decoded is! Map<String, dynamic>) {
    return const BackupOperationFailure(
      BackupErrorKind.invalidPayload,
      'Backup data has an unexpected structure.',
    );
  }

  final formatVersion = decoded['format_version'];
  if (formatVersion is! int) {
    return const BackupOperationFailure(
      BackupErrorKind.invalidPayload,
      'Backup data is missing its format version.',
    );
  }
  if (formatVersion != kCurrentBackupFormatVersion) {
    return BackupOperationFailure(
      BackupErrorKind.unsupportedVersion,
      'This backup uses format version $formatVersion, which this app cannot open.',
    );
  }

  final schemaVersion = decoded['app_schema_version'];
  if (schemaVersion is! int ||
      schemaVersion < 1 ||
      schemaVersion > kCurrentBackupSchemaVersion) {
    return BackupOperationFailure(
      BackupErrorKind.unsupportedVersion,
      'This backup was created by a newer version of Koshya.',
    );
  }

  // Defensive check: reject any payload attempting to smuggle a DB key field.
  if (decoded.containsKey('db_key') || decoded.containsKey('database_key')) {
    return const BackupOperationFailure(
      BackupErrorKind.invalidPayload,
      'Backup data contains unexpected key fields.',
    );
  }

  final exportedAt = _parseUtcDateTime(decoded['exported_at']);
  if (exportedAt == null) {
    return const BackupOperationFailure(
      BackupErrorKind.invalidPayload,
      'Backup export timestamp is invalid.',
    );
  }

  final rawPrefs = decoded['prefs'];
  if (rawPrefs is! Map<String, dynamic>) {
    return const BackupOperationFailure(
      BackupErrorKind.invalidPayload,
      'Backup preferences section is missing or invalid.',
    );
  }
  final appearanceRaw = rawPrefs['appearance'];
  final profileNameRaw = rawPrefs['profile_name'];
  final onboardingRaw = rawPrefs['onboarding_completed'];
  if ((appearanceRaw != null && appearanceRaw is! String) ||
      profileNameRaw is! String ||
      profileNameRaw.length > kMaxBackupStringLength ||
      onboardingRaw is! bool) {
    return const BackupOperationFailure(
      BackupErrorKind.invalidPayload,
      'Backup preferences are damaged.',
    );
  }
  final prefs = BackupPrefs(
    profileName: profileNameRaw.trim(),
    onboardingCompleted: onboardingRaw,
  );

  // Accounts
  final rawAccounts = decoded['accounts'];
  if (rawAccounts is! List) {
    return const BackupOperationFailure(
      BackupErrorKind.invalidPayload,
      'Backup accounts list is missing.',
    );
  }
  if (rawAccounts.length > kMaxBackupRecordsPerSection) {
    return const BackupOperationFailure(
      BackupErrorKind.invalidPayload,
      'Backup contains too many accounts to restore safely.',
    );
  }
  final accounts = <Account>[];
  final accountIds = <String>{};
  final accountNamesLower = <String>{};
  for (final item in rawAccounts) {
    if (item is! Map<String, dynamic>) {
      return const BackupOperationFailure(
        BackupErrorKind.invalidPayload,
        'An account record in the backup is damaged.',
      );
    }
    final id = _nonEmptyString(item['id']);
    final name = _nonEmptyString(item['name']);
    final kind = _enumByName(AccountKind.values, item['kind']);
    final openingPaise = item['opening_paise'];
    final archivedAt = _parseOptionalUtcDateTime(item['archived_at']);
    if (id == null ||
        name == null ||
        kind == null ||
        openingPaise is! int ||
        openingPaise < -kMaxBackupAmountPaise ||
        openingPaise > kMaxBackupAmountPaise ||
        !archivedAt.ok ||
        !accountIds.add(id) ||
        !accountNamesLower.add(name.trim().toLowerCase())) {
      return const BackupOperationFailure(
        BackupErrorKind.invalidPayload,
        'An account record in the backup failed validation.',
      );
    }
    accounts.add(
      Account(
        id: id,
        name: name,
        kind: kind,
        openingBalance: Money.fromPaise(openingPaise),
        archivedAt: archivedAt.value,
      ),
    );
  }

  // Categories
  final rawCategories = decoded['categories'];
  if (rawCategories is! List) {
    return const BackupOperationFailure(
      BackupErrorKind.invalidPayload,
      'Backup categories list is missing.',
    );
  }
  if (rawCategories.length > kMaxBackupRecordsPerSection) {
    return const BackupOperationFailure(
      BackupErrorKind.invalidPayload,
      'Backup contains too many categories to restore safely.',
    );
  }
  final categories = <Category>[];
  final categoriesById = <String, Category>{};
  final categoryKindKeys = <String>{};
  for (final item in rawCategories) {
    if (item is! Map<String, dynamic>) {
      return const BackupOperationFailure(
        BackupErrorKind.invalidPayload,
        'A category record in the backup is damaged.',
      );
    }
    final id = _nonEmptyString(item['id']);
    final kind = _enumByName(CategoryKind.values, item['kind']);
    final name = _nonEmptyString(item['name']);
    final nameKey = _nonEmptyString(item['name_key']);
    final iconKeyRaw = item['icon_key'];
    final createdAt = _parseUtcDateTime(item['created_at']);
    final archivedAt = _parseOptionalUtcDateTime(item['archived_at']);
    if (id == null ||
        kind == null ||
        name == null ||
        nameKey == null ||
        (iconKeyRaw != null &&
            (iconKeyRaw is! String ||
                iconKeyRaw.length > kMaxBackupStringLength)) ||
        createdAt == null ||
        !archivedAt.ok ||
        categoriesById.containsKey(id) ||
        !categoryKindKeys.add('${kind.name}:$nameKey')) {
      return const BackupOperationFailure(
        BackupErrorKind.invalidPayload,
        'A category record in the backup failed validation.',
      );
    }
    final cat = Category(
      id: id,
      kind: kind,
      name: name,
      nameKey: nameKey,
      iconKey: iconKeyRaw as String?,
      createdAt: createdAt,
      archivedAt: archivedAt.value,
    );
    categories.add(cat);
    categoriesById[id] = cat;
  }

  // Transactions (including soft-deleted & voided)
  final rawTxs = decoded['transactions'];
  if (rawTxs is! List) {
    return const BackupOperationFailure(
      BackupErrorKind.invalidPayload,
      'Backup transactions list is missing.',
    );
  }
  if (rawTxs.length > kMaxBackupRecordsPerSection) {
    return const BackupOperationFailure(
      BackupErrorKind.invalidPayload,
      'Backup contains too many transactions to restore safely.',
    );
  }
  final transactions = <Transaction>[];
  final txById = <String, Transaction>{};
  for (final item in rawTxs) {
    if (item is! Map<String, dynamic>) {
      return const BackupOperationFailure(
        BackupErrorKind.invalidPayload,
        'A transaction record in the backup is damaged.',
      );
    }
    final id = _nonEmptyString(item['id']);
    final type = _enumByName(TransactionType.values, item['type']);
    final status = _enumByName(TransactionStatus.values, item['status']);
    final amountPaise = item['amount_paise'];
    final occurredOn = _parseLocalDate(item['occurred_on']);
    final occurredTime = _parseOptionalLocalTime(item['occurred_time']);
    final accountId = _nonEmptyString(item['account_id']);
    final toAccountIdRaw = item['to_account_id'];
    final categoryIdRaw = item['category_id'];
    final refundOfIdRaw = item['refund_of_id'];
    final note = item['note'];
    final source = _enumByName(TransactionSource.values, item['source']);
    final createdAt = _parseUtcDateTime(item['created_at']);
    final updatedAt = _parseUtcDateTime(item['updated_at']);
    final deletedAt = _parseOptionalUtcDateTime(item['deleted_at']);

    if (id == null ||
        type == null ||
        status == null ||
        amountPaise is! int ||
        amountPaise <= 0 ||
        amountPaise > kMaxBackupAmountPaise ||
        occurredOn == null ||
        !occurredTime.ok ||
        accountId == null ||
        !accountIds.contains(accountId) ||
        (toAccountIdRaw != null && toAccountIdRaw is! String) ||
        (categoryIdRaw != null && categoryIdRaw is! String) ||
        (refundOfIdRaw != null && refundOfIdRaw is! String) ||
        note is! String ||
        note.length > kMaxBackupStringLength ||
        source == null ||
        createdAt == null ||
        updatedAt == null ||
        !deletedAt.ok ||
        txById.containsKey(id)) {
      return const BackupOperationFailure(
        BackupErrorKind.invalidPayload,
        'A transaction record in the backup failed validation.',
      );
    }

    final toAccountId = toAccountIdRaw as String?;
    final categoryId = categoryIdRaw as String?;
    final refundOfId = refundOfIdRaw as String?;

    if (type == TransactionType.transfer) {
      if (toAccountId == null ||
          toAccountId == accountId ||
          !accountIds.contains(toAccountId) ||
          categoryId != null ||
          refundOfId != null) {
        return const BackupOperationFailure(
          BackupErrorKind.invalidPayload,
          'A transfer record in the backup is inconsistent.',
        );
      }
    } else {
      if (toAccountId != null) {
        return const BackupOperationFailure(
          BackupErrorKind.invalidPayload,
          'A non-transfer record in the backup has a destination account.',
        );
      }
      if (categoryId != null) {
        final cat = categoriesById[categoryId];
        final expectedKind = type == TransactionType.income
            ? CategoryKind.income
            : CategoryKind.expense;
        if (cat == null || cat.kind != expectedKind) {
          return const BackupOperationFailure(
            BackupErrorKind.invalidPayload,
            'A transaction references a missing or mismatched category.',
          );
        }
      }
    }
    if (type == TransactionType.refund && refundOfId == null) {
      return const BackupOperationFailure(
        BackupErrorKind.invalidPayload,
        'A refund record in the backup is missing its original expense.',
      );
    }
    if (type != TransactionType.refund && refundOfId != null) {
      return const BackupOperationFailure(
        BackupErrorKind.invalidPayload,
        'A non-refund record in the backup links to another transaction.',
      );
    }

    final tx = Transaction(
      id: id,
      type: type,
      status: status,
      amount: Money.fromPaise(amountPaise),
      occurredOn: occurredOn,
      occurredTime: occurredTime.value,
      accountId: accountId,
      toAccountId: toAccountId,
      categoryId: categoryId,
      refundOfId: refundOfId,
      note: note,
      source: source,
      createdAt: createdAt,
      updatedAt: updatedAt,
      deletedAt: deletedAt.value,
    );
    transactions.add(tx);
    txById[id] = tx;
  }

  // Second pass: validate refund links and per-expense confirmed refund sums
  // using BigInt so sums can never wrap signed int64.
  final confirmedRefundSums = <String, BigInt>{};
  for (final tx in transactions) {
    if (tx.type != TransactionType.refund) continue;
    final target = txById[tx.refundOfId!];
    if (target == null || target.type != TransactionType.expense) {
      return const BackupOperationFailure(
        BackupErrorKind.invalidPayload,
        'A refund record points to a missing or non-expense transaction.',
      );
    }
    if (!tx.isDeleted) {
      if (target.isDeleted || target.isVoided) {
        return const BackupOperationFailure(
          BackupErrorKind.invalidPayload,
          'An active refund points to a deleted or voided expense.',
        );
      }
      if (tx.occurredOn < target.occurredOn) {
        return const BackupOperationFailure(
          BackupErrorKind.invalidPayload,
          'A refund date is earlier than its original expense.',
        );
      }
    }
    if (!tx.isDeleted && tx.isConfirmed) {
      final nextSum =
          (confirmedRefundSums[target.id] ?? BigInt.zero) +
          BigInt.from(tx.amount.paise);
      if (nextSum > BigInt.from(target.amount.paise)) {
        return const BackupOperationFailure(
          BackupErrorKind.invalidPayload,
          'Confirmed refunds exceed the original expense amount.',
        );
      }
      confirmedRefundSums[target.id] = nextSum;
    }
  }

  // Keyword hints
  final rawHints = decoded['keyword_hints'];
  if (rawHints is! List) {
    return const BackupOperationFailure(
      BackupErrorKind.invalidPayload,
      'Backup keyword hints list is missing.',
    );
  }
  if (rawHints.length > kMaxBackupRecordsPerSection) {
    return const BackupOperationFailure(
      BackupErrorKind.invalidPayload,
      'Backup contains too many keyword hints to restore safely.',
    );
  }
  final hints = <KeywordHint>[];
  final hintKeys = <String>{};
  for (final item in rawHints) {
    if (item is! Map<String, dynamic>) {
      return const BackupOperationFailure(
        BackupErrorKind.invalidPayload,
        'A keyword hint in the backup is damaged.',
      );
    }
    final token = _nonEmptyString(item['token']);
    final categoryId = _nonEmptyString(item['category_id']);
    final hits = item['hits'];
    if (token == null ||
        categoryId == null ||
        !categoriesById.containsKey(categoryId) ||
        hits is! int ||
        hits < 0 ||
        hits > kMaxBackupKeywordHits ||
        !hintKeys.add('$token\u0000$categoryId')) {
      return const BackupOperationFailure(
        BackupErrorKind.invalidPayload,
        'A keyword hint in the backup failed validation.',
      );
    }
    hints.add(KeywordHint(token: token, categoryId: categoryId, hits: hits));
  }

  // Pending detections (optional empty list if not present, validated if present)
  final rawPending = decoded['pending_detections'];
  final pending = <PendingDetection>[];
  final pendingIds = <String>{};
  if (rawPending != null) {
    if (rawPending is! List) {
      return const BackupOperationFailure(
        BackupErrorKind.invalidPayload,
        'Backup pending detections section is invalid.',
      );
    }
    if (rawPending.length > kMaxBackupRecordsPerSection) {
      return const BackupOperationFailure(
        BackupErrorKind.invalidPayload,
        'Backup contains too many pending detections to restore safely.',
      );
    }
    for (final item in rawPending) {
      if (item is! Map<String, dynamic>) {
        return const BackupOperationFailure(
          BackupErrorKind.invalidPayload,
          'A pending detection in the backup is damaged.',
        );
      }
      final id = _nonEmptyString(item['id']);
      final amountPaise = item['amount_paise'];
      final direction = _enumByName(
        PendingDetectionDirection.values,
        item['direction'],
      );
      final occurredOn = _parseLocalDate(item['occurred_on']);
      final counterparty = item['counterparty'];
      final reference = item['reference'];
      final state = _enumByName(PendingDetectionState.values, item['state']);
      if (id == null ||
          amountPaise is! int ||
          amountPaise <= 0 ||
          amountPaise > kMaxBackupAmountPaise ||
          direction == null ||
          occurredOn == null ||
          counterparty is! String ||
          counterparty.length > kMaxBackupStringLength ||
          reference is! String ||
          reference.length > kMaxBackupStringLength ||
          state == null ||
          !pendingIds.add(id)) {
        return const BackupOperationFailure(
          BackupErrorKind.invalidPayload,
          'A pending detection in the backup failed validation.',
        );
      }
      pending.add(
        PendingDetection(
          id: id,
          amount: Money.fromPaise(amountPaise),
          direction: direction,
          occurredOn: occurredOn,
          counterparty: counterparty,
          reference: reference,
          state: state,
        ),
      );
    }
  }

  var activeCount = 0;
  var deletedCount = 0;
  var voidedCount = 0;
  LocalDate? earliest;
  LocalDate? latest;
  for (final tx in transactions) {
    if (tx.isDeleted) {
      deletedCount++;
    } else {
      activeCount++;
      if (tx.isVoided) voidedCount++;
    }
    if (earliest == null || tx.occurredOn < earliest) earliest = tx.occurredOn;
    if (latest == null || tx.occurredOn > latest) latest = tx.occurredOn;
  }

  return BackupOperationSuccess((
    payload: BackupPayload(
      formatVersion: formatVersion,
      appSchemaVersion: schemaVersion,
      exportedAt: exportedAt,
      prefs: prefs,
      accounts: accounts,
      categories: categories,
      transactions: transactions,
      keywordHints: hints,
      pendingDetections: pending,
    ),
    summary: BackupSummary(
      formatVersion: formatVersion,
      exportedAt: exportedAt,
      accountCount: accounts.length,
      categoryCount: categories.length,
      transactionCount: transactions.length,
      activeTransactionCount: activeCount,
      deletedTransactionCount: deletedCount,
      voidedTransactionCount: voidedCount,
      keywordHintCount: hints.length,
      pendingDetectionCount: pending.length,
      earliestDate: earliest,
      latestDate: latest,
    ),
  ));
}

String? _nonEmptyString(Object? value) {
  if (value is! String) return null;
  if (value.length > kMaxBackupStringLength) return null;
  return value.trim().isEmpty ? null : value;
}

T? _enumByName<T extends Enum>(List<T> values, Object? raw) {
  if (raw is! String) return null;
  for (final v in values) {
    if (v.name == raw) return v;
  }
  return null;
}

DateTime? _parseUtcDateTime(Object? raw) {
  if (raw is! String || raw.isEmpty) return null;
  final parsed = DateTime.tryParse(raw);
  return parsed?.toUtc();
}

({bool ok, DateTime? value}) _parseOptionalUtcDateTime(Object? raw) {
  if (raw == null) return (ok: true, value: null);
  final dt = _parseUtcDateTime(raw);
  return (ok: dt != null, value: dt);
}

LocalDate? _parseLocalDate(Object? raw) {
  if (raw is! String) return null;
  try {
    return LocalDate.parse(raw);
  } catch (_) {
    return null;
  }
}

({bool ok, LocalTime? value}) _parseOptionalLocalTime(Object? raw) {
  if (raw == null) return (ok: true, value: null);
  if (raw is! String) return (ok: false, value: null);
  try {
    return (ok: true, value: LocalTime.parse(raw));
  } catch (_) {
    return (ok: false, value: null);
  }
}
