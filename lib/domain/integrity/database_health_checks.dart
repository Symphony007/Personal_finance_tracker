import 'package:koshya/domain/integrity/database_health.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/domain/reporting/account_balances.dart';
import 'package:koshya/domain/rules/transaction_validator.dart';

/// Maximum sample detail lines stored per failed check so reports stay readable.
const int kMaxHealthDetailsPerCheck = 10;

void _addDetail(List<String> target, String message) {
  if (target.length < kMaxHealthDetailsPerCheck) {
    target.add(message);
  }
}

/// Pure-Dart read-only integrity checks shared by Drift and in-memory checkers.
///
/// Never mutates, repairs, or deletes any record.
List<HealthCheckItem> runLogicalDatabaseHealthChecks({
  required List<Account> accounts,
  required List<Category> categories,
  required List<Transaction> transactions,
  required List<KeywordHint> keywordHints,
}) {
  final accountIds = {for (final a in accounts) a.id};
  final categoriesById = {for (final c in categories) c.id: c};
  final txById = {for (final t in transactions) t.id: t};

  // 1. Amounts above zero.
  final badAmounts = <String>[];
  for (final tx in transactions) {
    if (tx.amount.paise <= 0) {
      _addDetail(badAmounts, 'Record ${tx.id} has amount ${tx.amount.paise}p.');
    }
  }

  // 2. Valid transfers.
  final badTransfers = <String>[];
  for (final tx in transactions) {
    if (tx.type == TransactionType.transfer) {
      if (tx.toAccountId == null || tx.toAccountId!.isEmpty) {
        _addDetail(
          badTransfers,
          'Transfer ${tx.id} is missing a destination account.',
        );
      } else if (tx.toAccountId == tx.accountId) {
        _addDetail(
          badTransfers,
          'Transfer ${tx.id} uses the same source and destination account.',
        );
      }
      if (tx.categoryId != null) {
        _addDetail(
          badTransfers,
          'Transfer ${tx.id} should not have a category.',
        );
      }
    } else if (tx.toAccountId != null) {
      _addDetail(
        badTransfers,
        'Non-transfer ${tx.id} (${tx.type.name}) has a destination account.',
      );
    }
  }

  // 3. Refunds within original expense (BigInt avoids int64 wrap).
  final badRefunds = <String>[];
  final confirmedRefundSums = <String, BigInt>{};
  for (final tx in transactions) {
    if (tx.type != TransactionType.refund) {
      if (tx.refundOfId != null) {
        _addDetail(
          badRefunds,
          'Non-refund ${tx.id} (${tx.type.name}) links to ${tx.refundOfId}.',
        );
      }
      continue;
    }
    final parentId = tx.refundOfId;
    if (parentId == null || parentId.isEmpty) {
      _addDetail(badRefunds, 'Refund ${tx.id} has no original expense link.');
      continue;
    }
    final parent = txById[parentId];
    if (parent == null) {
      _addDetail(
        badRefunds,
        'Refund ${tx.id} points to missing expense $parentId.',
      );
      continue;
    }
    if (parent.type != TransactionType.expense) {
      _addDetail(
        badRefunds,
        'Refund ${tx.id} links to a ${parent.type.name} instead of an expense.',
      );
      continue;
    }
    if (!tx.isDeleted && tx.occurredOn < parent.occurredOn) {
      _addDetail(
        badRefunds,
        'Refund ${tx.id} (${tx.occurredOn.toIsoString()}) is dated before '
        'its expense (${parent.occurredOn.toIsoString()}).',
      );
    }
    if (!tx.isDeleted && tx.isConfirmed) {
      confirmedRefundSums[parentId] =
          (confirmedRefundSums[parentId] ?? BigInt.zero) +
          BigInt.from(tx.amount.paise);
    }
  }
  for (final entry in confirmedRefundSums.entries) {
    final parent = txById[entry.key];
    if (parent != null && entry.value > BigInt.from(parent.amount.paise)) {
      final refunded = entry.value.isValidInt
          ? Money.fromPaise(entry.value.toInt()).format()
          : '${entry.value}p';
      final original = parent.amount.format();
      _addDetail(
        badRefunds,
        'Expense ${parent.id} has $refunded in active refunds (above $original).',
      );
    }
  }

  // 4. No orphaned records.
  final orphans = <String>[];
  for (final tx in transactions) {
    if (!accountIds.contains(tx.accountId)) {
      _addDetail(
        orphans,
        'Record ${tx.id} references missing account ${tx.accountId}.',
      );
    }
    if (tx.toAccountId != null && !accountIds.contains(tx.toAccountId!)) {
      _addDetail(
        orphans,
        'Transfer ${tx.id} references missing destination ${tx.toAccountId}.',
      );
    }
    final catId = tx.categoryId;
    if (catId != null) {
      final cat = categoriesById[catId];
      if (cat == null) {
        _addDetail(
          orphans,
          'Record ${tx.id} references missing category $catId.',
        );
      } else {
        final expectedKind = requiredCategoryKindFor(tx.type);
        if (expectedKind != null && cat.kind != expectedKind) {
          _addDetail(
            orphans,
            'Record ${tx.id} (${tx.type.name}) uses ${cat.kind.name} category '
            '"${cat.name}".',
          );
        }
      }
    }
  }
  for (final hint in keywordHints) {
    if (!categoriesById.containsKey(hint.categoryId)) {
      _addDetail(
        orphans,
        'Hint "${hint.token}" references missing category ${hint.categoryId}.',
      );
    }
  }

  // 5. Account balances match their underlying records (independent recount).
  final balanceIssues = <String>[];
  final overview = computeAccountBalances(
    accounts: accounts,
    transactions: transactions,
  );
  final independent = <String, BigInt>{
    for (final a in accounts) a.id: BigInt.from(a.openingBalance.paise),
  };
  for (final tx in transactions) {
    if (tx.isDeleted || tx.isVoided) continue;
    final p = BigInt.from(tx.amount.paise);
    if (tx.type == TransactionType.income ||
        tx.type == TransactionType.refund) {
      if (independent.containsKey(tx.accountId)) {
        independent[tx.accountId] = independent[tx.accountId]! + p;
      }
    } else if (tx.type == TransactionType.expense) {
      if (independent.containsKey(tx.accountId)) {
        independent[tx.accountId] = independent[tx.accountId]! - p;
      }
    } else if (tx.type == TransactionType.transfer) {
      if (independent.containsKey(tx.accountId)) {
        independent[tx.accountId] = independent[tx.accountId]! - p;
      }
      final toId = tx.toAccountId;
      if (toId != null && independent.containsKey(toId)) {
        independent[toId] = independent[toId]! + p;
      }
    }
  }

  var activeSum = BigInt.zero;
  for (final entry in [...overview.active, ...overview.archived]) {
    final expected = independent[entry.account.id] ?? BigInt.zero;
    if (BigInt.from(entry.balancePaise) != expected) {
      _addDetail(
        balanceIssues,
        'Account "${entry.account.name}" differs from its records.',
      );
    }
    if (!entry.account.isArchived) {
      activeSum += expected;
    }
  }
  if (BigInt.from(overview.totalActiveBalancePaise) != activeSum) {
    _addDetail(
      balanceIssues,
      'Total active balance differs from the sum of active accounts.',
    );
  }

  return [
    HealthCheckItem(
      name: 'Amounts above zero',
      status: badAmounts.isEmpty
          ? HealthCheckStatus.ok
          : HealthCheckStatus.issue,
      summary: badAmounts.isEmpty
          ? 'All ${transactions.length} records have positive amounts.'
          : '${badAmounts.length} record(s) have a zero or negative amount.',
      details: badAmounts,
    ),
    HealthCheckItem(
      name: 'Valid transfers',
      status: badTransfers.isEmpty
          ? HealthCheckStatus.ok
          : HealthCheckStatus.issue,
      summary: badTransfers.isEmpty
          ? 'Every transfer links two distinct accounts with no category.'
          : '${badTransfers.length} transfer issue(s) found.',
      details: badTransfers,
    ),
    HealthCheckItem(
      name: 'Refunds within original',
      status: badRefunds.isEmpty
          ? HealthCheckStatus.ok
          : HealthCheckStatus.issue,
      summary: badRefunds.isEmpty
          ? 'All refunds stay linked to valid expenses within their amounts.'
          : '${badRefunds.length} refund issue(s) found.',
      details: badRefunds,
    ),
    HealthCheckItem(
      name: 'No orphaned records',
      status: orphans.isEmpty ? HealthCheckStatus.ok : HealthCheckStatus.issue,
      summary: orphans.isEmpty
          ? 'All accounts, categories, and hints connect cleanly.'
          : '${orphans.length} orphaned or mismatched link(s) found.',
      details: orphans,
    ),
    HealthCheckItem(
      name: 'Account balances match records',
      status: balanceIssues.isEmpty
          ? HealthCheckStatus.ok
          : HealthCheckStatus.issue,
      summary: balanceIssues.isEmpty
          ? 'All ${accounts.length} account balances match their records.'
          : '${balanceIssues.length} balance mismatch(es) found.',
      details: balanceIssues,
    ),
  ];
}
