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
/// - Confirmed expenses add to `spentPaise` and `dailySpentPaise` (gross).
/// - Confirmed refunds **reduce** `spentPaise` in the month of the refund
///   (never added to `receivedPaise`), tracked separately in `refundsPaise` and
///   `dailyRefundsPaise` so the daily chart stays gross (HLD D12) while
///   [spentThroughDay] computes exact net spent through day `N`.
/// - Confirmed income adds to `receivedPaise`.
/// - Transfers, voided rows, and soft-deleted rows are excluded from totals.
/// - Pending detections live in a separate table and never enter summaries.
class MonthlySummary {
  const MonthlySummary({
    required this.month,
    required this.spentPaise,
    required this.receivedPaise,
    required this.grossExpensesPaise,
    required this.refundsPaise,
    required this.activeDays,
    required this.dailySpentPaise,
    required this.dailyRefundsPaise,
    required this.dailyReceivedPaise,
    required this.categories,
    required this.smallSpendsCount,
    required this.smallSpendsTotalPaise,
    required this.earliestDate,
  });

  /// Builds a summary from pre-computed daily arrays (used only by the
  /// preview-only `Figma reference` preset so screens still share one model).
  factory MonthlySummary.fromDailySeries({
    required YearMonth month,
    required List<int> dailySpentPaise,
    required List<int> dailyReceivedPaise,
    required int activeDay,
    List<int>? dailyRefundsPaise,
  }) {
    final gross = dailySpentPaise.fold<int>(0, (s, v) => s + v);
    final refundsList =
        dailyRefundsPaise ?? List<int>.filled(dailySpentPaise.length, 0);
    final refunds = refundsList.fold<int>(0, (s, v) => s + v);
    final received = dailyReceivedPaise.fold<int>(0, (s, v) => s + v);
    return MonthlySummary(
      month: month,
      spentPaise: gross - refunds,
      receivedPaise: received,
      grossExpensesPaise: gross,
      refundsPaise: refunds,
      activeDays: activeDay.clamp(0, dailySpentPaise.length),
      dailySpentPaise: dailySpentPaise,
      dailyRefundsPaise: refundsList,
      dailyReceivedPaise: dailyReceivedPaise,
      categories: const [],
      smallSpendsCount: 0,
      smallSpendsTotalPaise: 0,
      earliestDate: null,
    );
  }

  final YearMonth month;
  final int spentPaise;
  final int receivedPaise;
  final int grossExpensesPaise;
  final int refundsPaise;
  final int activeDays;
  final List<int> dailySpentPaise;
  final List<int> dailyRefundsPaise;
  final List<int> dailyReceivedPaise;
  final List<CategorySpendSummary> categories;
  final int smallSpendsCount;
  final int smallSpendsTotalPaise;
  final LocalDate? earliestDate;

  int get netPaise => receivedPaise - spentPaise;

  Money get spent => Money.fromPaise(spentPaise);
  Money get received => Money.fromPaise(receivedPaise);
  Money get net => Money.fromPaise(netPaise);
  Money get refunds => Money.fromPaise(refundsPaise);
  Money get smallSpendsTotal => Money.fromPaise(smallSpendsTotalPaise);

  /// Average daily net spent in integer paise, or `null` when undefined
  /// (`activeDays <= 0`) or non-positive (`spentPaise <= 0`).
  int? get dailyAveragePaise =>
      activeDays <= 0 || spentPaise <= 0 ? null : spentPaise ~/ activeDays;

  /// Average daily net spent formatted via [Money], or `null` to hide it.
  Money? get dailyAverage =>
      dailyAveragePaise == null ? null : Money.fromPaise(dailyAveragePaise!);

  /// Computes net spent (gross expenses minus refunds) for days `1..upToDay`
  /// (inclusive) for month-over-month same-day comparisons.
  int spentThroughDay(int upToDay) {
    if (upToDay <= 0) return 0;
    final grossLimit = math.min(upToDay, dailySpentPaise.length);
    var total = 0;
    for (var i = 0; i < grossLimit; i++) {
      total += dailySpentPaise[i];
    }
    final refundLimit = math.min(upToDay, dailyRefundsPaise.length);
    for (var i = 0; i < refundLimit; i++) {
      total -= dailyRefundsPaise[i];
    }
    return total;
  }

  /// Projected end-of-month net spent in integer paise, or `null` when there
  /// is not enough data (`activeDays < 2`, already at/past month end, or
  /// non-positive `spentPaise`).
  int? get projectedMonthEndPaise => computeProjectedMonthEndPaise(
    spentPaise: spentPaise,
    activeDay: activeDays,
    daysInMonth: dailySpentPaise.length,
  );
}

/// Computes projected month-end spend in integer paise, returning `null` on
/// day 1 (avoiding wild 30x spikes), on the last day, or for non-positive spend.
int? computeProjectedMonthEndPaise({
  required int spentPaise,
  required int activeDay,
  required int daysInMonth,
}) {
  if (activeDay < 2 || activeDay >= daysInMonth || spentPaise <= 0) {
    return null;
  }
  return (spentPaise * daysInMonth) ~/ activeDay;
}

/// Computes the rounded integer percentage change in net spent compared with
/// the same day window of [previous], returning `null` if [previous] is absent
/// or its same-day net spent is zero or negative (never divides by zero).
int? computeMonthOverMonthDeltaPercent({
  required MonthlySummary current,
  required MonthlySummary? previous,
}) {
  if (previous == null || current.activeDays <= 0) return null;
  final prevSameDays = previous.spentThroughDay(current.activeDays);
  if (prevSameDays <= 0) return null;
  final diff = current.spentPaise - prevSameDays;
  return _roundHalfAwayFromZero(diff * 100, prevSameDays);
}

int _roundHalfAwayFromZero(int numerator, int denominator) {
  final sign = (numerator < 0) ^ (denominator < 0) ? -1 : 1;
  final absNum = numerator.abs();
  final absDen = denominator.abs();
  return sign * ((absNum + absDen ~/ 2) ~/ absDen);
}

/// Computes [MonthlySummary] from active transactions using integer paise.
MonthlySummary computeMonthlySummary({
  required List<Transaction> transactions,
  required YearMonth month,
  required LocalDate today,
}) {
  final daysInMonth = LocalDate.daysInMonth(month.year, month.month);
  final dailySpent = List<int>.filled(daysInMonth, 0);
  final dailyRefunds = List<int>.filled(daysInMonth, 0);
  final dailyReceived = List<int>.filled(daysInMonth, 0);
  final byCategory = <String?, int>{};

  // Lookup map lets refunds resolve their original expense's category across
  // months (HLD 7.1 & D12).
  final txById = <String, Transaction>{
    for (final tx in transactions) tx.id: tx,
  };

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
        dailyRefunds[dayIdx] += tx.amount.paise;
        final originalExpense = tx.refundOfId == null
            ? null
            : txById[tx.refundOfId!];
        final resolvedCategoryId = tx.categoryId ?? originalExpense?.categoryId;
        byCategory[resolvedCategoryId] =
            (byCategory[resolvedCategoryId] ?? 0) - tx.amount.paise;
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
        percent: catTotal <= 0
            ? 0
            : _roundHalfAwayFromZero(entry.value * 100, catTotal),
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
    dailyRefundsPaise: dailyRefunds,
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

/// Whether navigating to an earlier month is allowed (stops at first record).
bool canNavigatePreviousMonth(List<YearMonth> months, YearMonth selected) {
  final idx = months.indexOf(selected);
  return idx > 0;
}

/// Whether navigating to a later month is allowed (stops at current month).
bool canNavigateNextMonth(List<YearMonth> months, YearMonth selected) {
  final idx = months.indexOf(selected);
  return idx >= 0 && idx < months.length - 1;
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
