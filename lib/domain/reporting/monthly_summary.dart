import 'dart:math' as math;

import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';

/// Category spend summary row (integer paise only).
class CategorySpendSummary {
  const CategorySpendSummary({
    required this.categoryId,
    required this.amountPaise,
    required this.percent,
  });

  /// `null` represents `"Needs category"`.
  final String? categoryId;
  final int amountPaise;
  final int percent;
}

/// Pure-Dart monthly financial summary enforcing HLD section 7.1 reporting
/// rules (integer paise only, never `double` for money).
///
/// - Confirmed expenses add to `spentPaise`.
/// - Confirmed refunds **reduce** `spentPaise` in the month of the refund
///   (never added to `receivedPaise`).
/// - Confirmed income adds to `receivedPaise`.
/// - Transfers, voided rows, and soft-deleted rows are excluded from totals.
class MonthlySummary {
  const MonthlySummary({
    required this.month,
    required this.spentPaise,
    required this.receivedPaise,
    required this.grossExpensesPaise,
    required this.refundsPaise,
    required this.activeDays,
    required this.dailySpentPaise,
    required this.dailyReceivedPaise,
    required this.categories,
    required this.smallSpendsCount,
    required this.smallSpendsTotalPaise,
    required this.earliestDate,
  });

  final YearMonth month;
  final int spentPaise;
  final int receivedPaise;
  final int grossExpensesPaise;
  final int refundsPaise;
  final int activeDays;
  final List<int> dailySpentPaise;
  final List<int> dailyReceivedPaise;
  final List<CategorySpendSummary> categories;
  final int smallSpendsCount;
  final int smallSpendsTotalPaise;
  final LocalDate? earliestDate;

  int get netPaise => receivedPaise - spentPaise;

  Money get spent => Money.fromPaise(spentPaise);
  Money get received => Money.fromPaise(receivedPaise);
  Money get net => Money.fromPaise(netPaise);
  Money get dailyAverage =>
      Money.fromPaise(activeDays <= 0 ? 0 : spentPaise ~/ activeDays);
  Money get smallSpendsTotal => Money.fromPaise(smallSpendsTotalPaise);

  /// Computes spent for days `1..upToDay` (inclusive) for month-over-month
  /// same-day comparison badges (e.g. `"8% vs Oct"`).
  int spentThroughDay(int upToDay) {
    final limit = math.min(upToDay, dailySpentPaise.length);
    var total = 0;
    for (var i = 0; i < limit; i++) {
      total += dailySpentPaise[i];
    }
    return total;
  }
}

/// Computes [MonthlySummary] from active transactions using integer paise.
MonthlySummary computeMonthlySummary({
  required List<Transaction> transactions,
  required YearMonth month,
  required LocalDate today,
}) {
  final daysInMonth = LocalDate.daysInMonth(month.year, month.month);
  final dailySpent = List<int>.filled(daysInMonth, 0);
  final dailyReceived = List<int>.filled(daysInMonth, 0);
  final byCategory = <String?, int>{};

  var grossExpenses = 0;
  var refunds = 0;
  var received = 0;
  var smallCount = 0;
  var smallTotal = 0;
  LocalDate? earliest;

  for (final tx in transactions) {
    if (tx.isDeleted || tx.isVoided) continue;
    if (earliest == null || tx.occurredOn.compareTo(earliest) < 0) {
      earliest = tx.occurredOn;
    }
    if (tx.occurredOn.year != month.year ||
        tx.occurredOn.month != month.month) {
      continue;
    }
    final dayIdx = (tx.occurredOn.day - 1).clamp(0, daysInMonth - 1);
    switch (tx.type) {
      case TransactionType.expense:
        grossExpenses += tx.amount.paise;
        dailySpent[dayIdx] += tx.amount.paise;
        byCategory[tx.categoryId] =
            (byCategory[tx.categoryId] ?? 0) + tx.amount.paise;
        if (tx.amount.paise < 5000) {
          smallCount++;
          smallTotal += tx.amount.paise;
        }
      case TransactionType.refund:
        refunds += tx.amount.paise;
        byCategory[tx.categoryId] =
            (byCategory[tx.categoryId] ?? 0) - tx.amount.paise;
      case TransactionType.income:
        received += tx.amount.paise;
        dailyReceived[dayIdx] += tx.amount.paise;
      case TransactionType.transfer:
        break;
    }
  }

  final netSpent = grossExpenses - refunds;
  final activeDays = month.year == today.year && month.month == today.month
      ? today.day.clamp(1, daysInMonth)
      : daysInMonth;

  final positiveCats =
      byCategory.entries.where((e) => e.value > 0).toList(growable: false)
        ..sort((a, b) => b.value.compareTo(a.value));
  final catTotal = positiveCats.fold<int>(0, (s, e) => s + e.value);
  final categories = [
    for (final entry in positiveCats)
      CategorySpendSummary(
        categoryId: entry.key,
        amountPaise: entry.value,
        percent: catTotal <= 0 ? 0 : ((entry.value * 100) / catTotal).round(),
      ),
  ];

  return MonthlySummary(
    month: month,
    spentPaise: netSpent,
    receivedPaise: received,
    grossExpensesPaise: grossExpenses,
    refundsPaise: refunds,
    activeDays: activeDays,
    dailySpentPaise: dailySpent,
    dailyReceivedPaise: dailyReceived,
    categories: categories,
    smallSpendsCount: smallCount,
    smallSpendsTotalPaise: smallTotal,
    earliestDate: earliest,
  );
}

/// Returns the list of months available from earliest record up to [today].
List<YearMonth> availableMonths({
  required List<Transaction> transactions,
  required LocalDate today,
}) {
  final current = YearMonth.fromLocalDate(today);
  var earliest = current;
  for (final tx in transactions) {
    if (tx.isDeleted || tx.isVoided) continue;
    final ym = YearMonth.fromLocalDate(tx.occurredOn);
    if (ym.compareTo(earliest) < 0) earliest = ym;
  }
  final months = <YearMonth>[];
  var cursor = earliest;
  while (cursor.compareTo(current) <= 0) {
    months.add(cursor);
    cursor = cursor.nextMonth();
  }
  return months;
}

/// Helper to add days / get month names cleanly without intl dependency.
const List<String> kMonthsShort = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const List<String> kMonthsFull = <String>[
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

String monthShortName(int month) => kMonthsShort[(month - 1).clamp(0, 11)];

String monthFullName(int month) => kMonthsFull[(month - 1).clamp(0, 11)];
