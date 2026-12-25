import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';

/// Calculated integer-paise balance for one [Account] (HLD section 7.1).
class AccountBalance {
  const AccountBalance({
    required this.account,
    required this.balancePaise,
    required this.transactionCount,
  });

  final Account account;
  final int balancePaise;

  /// Count of all transaction rows referencing this account (as source or
  /// destination, including soft-deleted and voided rows) to prevent unsafe
  /// deletion that would orphan or damage history.
  final int transactionCount;

  Money get balance => Money.fromPaise(balancePaise);

  bool get canDelete => transactionCount == 0;
}

/// Aggregated active and archived account balances (integer paise only).
class AccountsOverview {
  const AccountsOverview({
    required this.active,
    required this.archived,
    required this.totalActiveBalancePaise,
  });

  final List<AccountBalance> active;
  final List<AccountBalance> archived;
  final int totalActiveBalancePaise;

  Money get totalActiveBalance => Money.fromPaise(totalActiveBalancePaise);
}

/// Pure-Dart balance calculation across all accounts:
/// `opening + income - expenses + refunds + transfers_in - transfers_out`.
///
/// Voided and soft-deleted transactions are excluded from balances, while
/// `transactionCount` counts every non-hard-deleted row referencing an account
/// so accounts with history can only be archived (never deleted).
AccountsOverview computeAccountBalances({
  required List<Account> accounts,
  required List<Transaction> transactions,
}) {
  final balances = <String, int>{
    for (final a in accounts) a.id: a.openingBalance.paise,
  };
  final counts = <String, int>{for (final a in accounts) a.id: 0};

  for (final tx in transactions) {
    if (counts.containsKey(tx.accountId)) {
      counts[tx.accountId] = counts[tx.accountId]! + 1;
    }
    if (tx.toAccountId != null && counts.containsKey(tx.toAccountId!)) {
      counts[tx.toAccountId!] = counts[tx.toAccountId!]! + 1;
    }

    if (tx.isDeleted || tx.isVoided) continue;

    final amount = tx.amount.paise;
    switch (tx.type) {
      case TransactionType.income:
        if (balances.containsKey(tx.accountId)) {
          balances[tx.accountId] = balances[tx.accountId]! + amount;
        }
      case TransactionType.expense:
        if (balances.containsKey(tx.accountId)) {
          balances[tx.accountId] = balances[tx.accountId]! - amount;
        }
      case TransactionType.refund:
        if (balances.containsKey(tx.accountId)) {
          balances[tx.accountId] = balances[tx.accountId]! + amount;
        }
      case TransactionType.transfer:
        if (balances.containsKey(tx.accountId)) {
          balances[tx.accountId] = balances[tx.accountId]! - amount;
        }
        final toId = tx.toAccountId;
        if (toId != null && balances.containsKey(toId)) {
          balances[toId] = balances[toId]! + amount;
        }
    }
  }

  final active = <AccountBalance>[];
  final archived = <AccountBalance>[];
  var totalActive = 0;

  for (final account in accounts) {
    final entry = AccountBalance(
      account: account,
      balancePaise: balances[account.id] ?? account.openingBalance.paise,
      transactionCount: counts[account.id] ?? 0,
    );
    if (account.isArchived) {
      archived.add(entry);
    } else {
      active.add(entry);
      totalActive += entry.balancePaise;
    }
  }

  return AccountsOverview(
    active: List.unmodifiable(active),
    archived: List.unmodifiable(archived),
    totalActiveBalancePaise: totalActive,
  );
}

/// Parses an account opening balance string allowing `0`, positive, or
/// negative (`-` or true minus `−`) amounts strictly via [Money.parse].
MoneyParseResult parseOpeningBalanceInput(String raw) {
  var trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return const MoneyParseSuccess(Money.zero);
  }
  if (trimmed.startsWith(Money.rupeeSymbol)) {
    trimmed = trimmed.substring(Money.rupeeSymbol.length).trimLeft();
  }
  if (trimmed.isEmpty) {
    return const MoneyParseSuccess(Money.zero);
  }
  final isNeg = trimmed.startsWith('-') || trimmed.startsWith(Money.minusSign);
  final unsigned = isNeg ? trimmed.substring(1).trimLeft() : trimmed;
  final parsed = Money.parse(unsigned);
  if (parsed is MoneyParseFailure) return parsed;
  final value = (parsed as MoneyParseSuccess).value;
  return MoneyParseSuccess(isNeg && value.paise > 0 ? -value : value);
}
