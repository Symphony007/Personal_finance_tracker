import 'dart:math' as math;

import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';

/// Threshold below which a confirmed expense counts as a "Small spend" (`₹50`).
const int kSmallSpendThresholdPaise = 5000;

/// Category summary row (integer paise only).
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

/// Factual, non-judgmental month-over-month category spend comparison
/// computed strictly in integer paise.
class CategoryComparison {
  const CategoryComparison({
    required this.categoryId,
    required this.previousMonth,
    required this.currentAmountPaise,
    required this.previousAmountPaise,
    required this.percentChange,
    required this.daysCompared,
    required this.isFullMonthComparison,
  });

  final String? categoryId;
  final YearMonth previousMonth;
  final int currentAmountPaise;
  final int previousAmountPaise;
  final int percentChange;
  final int daysCompared;
  final bool isFullMonthComparison;
}

/// Single-pass snapshot consumed by Insights so tapping day bars or toggling
/// Spent / Received never re-scans all transactions.
class InsightsSnapshot {
  const InsightsSnapshot({
    required this.months,
    required this.selectedMonth,
    required this.summary,
    required this.previousSummary,
    required this.comparison,
  });

  final List<YearMonth> months;
  final YearMonth selectedMonth;
  final MonthlySummary summary;
  final MonthlySummary? previousSummary;
  final CategoryComparison? comparison;
}

/// Pure-Dart monthly financial summary enforcing HLD section 7.1 reporting
/// rules (integer paise only, never `double` for money).
///
/// - Confirmed expenses add to `spentPaise` and `dailySpentPaise` (gross).
/// - Confirmed refunds **reduce** `spentPaise` in the month of the refund
///   (never added to `receivedPaise`), tracked separately in `refundsPaise` and
///   `dailyRefundsPaise` so the daily chart stays gross (HLD D12) while
///   [spentThroughDay] computes exact net spent through day `N`.
/// - Confirmed income adds to `receivedPaise` and `receivedCategories`.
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
    this.receivedCategories = const [],
    this.refundCategories = const [],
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
      receivedCategories: const [],
      refundCategories: const [],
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
  final List<CategorySpendSummary> receivedCategories;

  /// Categories whose net monthly spend is negative (refunds > expenses in
  /// that category), stored with positive magnitude so UI can display them
  /// separately under "Credits / refunds".
  final List<CategorySpendSummary> refundCategories;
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
  final daysCompared = math.min(
    current.activeDays,
    previous.dailySpentPaise.length,
  );
  if (daysCompared <= 0) return null;
  final curSameDays = current.spentThroughDay(daysCompared);
  final prevSameDays = previous.spentThroughDay(daysCompared);
  if (curSameDays < 0 || prevSameDays <= 0) return null;
  final diff = curSameDays - prevSameDays;
  return _roundHalfAwayFromZero(diff * 100, prevSameDays);
}

int _roundHalfAwayFromZero(int numerator, int denominator) {
  final sign = (numerator < 0) ^ (denominator < 0) ? -1 : 1;
  final absNum = numerator.abs();
  final absDen = denominator.abs();
  return sign * ((absNum + absDen ~/ 2) ~/ absDen);
}

class _MonthAccumulator {
  _MonthAccumulator(this.month, this.today)
    : daysInMonth = LocalDate.daysInMonth(month.year, month.month),
      dailySpent = List<int>.filled(
        LocalDate.daysInMonth(month.year, month.month),
        0,
      ),
      dailyRefunds = List<int>.filled(
        LocalDate.daysInMonth(month.year, month.month),
        0,
      ),
      dailyReceived = List<int>.filled(
        LocalDate.daysInMonth(month.year, month.month),
        0,
      );

  final YearMonth month;
  final LocalDate today;
  final int daysInMonth;
  final List<int> dailySpent;
  final List<int> dailyRefunds;
  final List<int> dailyReceived;
  final Map<String?, int> spentByCategory = <String?, int>{};
  final Map<String?, int> receivedByCategory = <String?, int>{};
  int grossExpenses = 0;
  int refunds = 0;
  int received = 0;
  int smallCount = 0;
  int smallTotal = 0;

  int maxDayInMonth = 0;

  void addExpense(int dayIdx, int amountPaise, String? categoryId) {
    if (dayIdx + 1 > maxDayInMonth) maxDayInMonth = dayIdx + 1;
    grossExpenses += amountPaise;
    dailySpent[dayIdx] += amountPaise;
    spentByCategory[categoryId] =
        (spentByCategory[categoryId] ?? 0) + amountPaise;
    if (amountPaise < kSmallSpendThresholdPaise) {
      smallCount++;
      smallTotal += amountPaise;
    }
  }

  void addRefund(int dayIdx, int amountPaise, String? resolvedCategoryId) {
    if (dayIdx + 1 > maxDayInMonth) maxDayInMonth = dayIdx + 1;
    refunds += amountPaise;
    dailyRefunds[dayIdx] += amountPaise;
    spentByCategory[resolvedCategoryId] =
        (spentByCategory[resolvedCategoryId] ?? 0) - amountPaise;
  }

  void addIncome(int dayIdx, int amountPaise, String? categoryId) {
    if (dayIdx + 1 > maxDayInMonth) maxDayInMonth = dayIdx + 1;
    received += amountPaise;
    dailyReceived[dayIdx] += amountPaise;
    receivedByCategory[categoryId] =
        (receivedByCategory[categoryId] ?? 0) + amountPaise;
  }

  MonthlySummary build(LocalDate? earliestDate) {
    final baseActiveDays =
        month.year == today.year && month.month == today.month
        ? today.day.clamp(1, daysInMonth)
        : daysInMonth;
    final activeDays = math
        .max(baseActiveDays, maxDayInMonth)
        .clamp(1, daysInMonth);
    return MonthlySummary(
      month: month,
      spentPaise: grossExpenses - refunds,
      receivedPaise: received,
      grossExpensesPaise: grossExpenses,
      refundsPaise: refunds,
      activeDays: activeDays,
      dailySpentPaise: dailySpent,
      dailyRefundsPaise: dailyRefunds,
      dailyReceivedPaise: dailyReceived,
      categories: _buildCategoryList(spentByCategory),
      receivedCategories: _buildCategoryList(receivedByCategory),
      refundCategories: _buildRefundCategoryList(spentByCategory),
      smallSpendsCount: smallCount,
      smallSpendsTotalPaise: smallTotal,
      earliestDate: earliestDate,
    );
  }
}

List<CategorySpendSummary> _buildCategoryList(Map<String?, int> raw) {
  final positive = raw.entries.where((e) => e.value > 0).toList(growable: false)
    ..sort((a, b) => b.value.compareTo(a.value));
  return _largestRemainderPercentages(positive);
}

List<CategorySpendSummary> _buildRefundCategoryList(Map<String?, int> raw) {
  final credits = raw.entries.where((e) => e.value < 0).toList(growable: false)
    ..sort((a, b) => a.value.compareTo(b.value)); // most negative first
  final positive = [
    for (final entry in credits) MapEntry(entry.key, -entry.value),
  ];
  return _largestRemainderPercentages(positive);
}

/// Distributes integer percentages across [entries] using largest-remainder
/// rounding (Hamilton method) so non-empty shares always sum to exactly 100%.
List<CategorySpendSummary> _largestRemainderPercentages(
  List<MapEntry<String?, int>> entries,
) {
  if (entries.isEmpty) return const [];
  final total = entries.fold<int>(0, (s, e) => s + e.value);
  if (total <= 0) {
    return [
      for (final e in entries)
        CategorySpendSummary(
          categoryId: e.key,
          amountPaise: e.value,
          percent: 0,
        ),
    ];
  }
  final floors = List<int>.filled(entries.length, 0);
  final remainders = <({int index, int rem})>[];
  var sum = 0;
  for (var i = 0; i < entries.length; i++) {
    final scaled = entries[i].value * 100;
    final f = scaled ~/ total;
    floors[i] = f;
    sum += f;
    remainders.add((index: i, rem: scaled % total));
  }
  var left = 100 - sum;
  remainders.sort((a, b) {
    final rc = b.rem.compareTo(a.rem);
    return rc != 0 ? rc : a.index.compareTo(b.index);
  });
  for (var i = 0; i < left && i < remainders.length; i++) {
    floors[remainders[i].index] += 1;
  }
  return [
    for (var i = 0; i < entries.length; i++)
      CategorySpendSummary(
        categoryId: entries[i].key,
        amountPaise: entries[i].value,
        percent: floors[i],
      ),
  ];
}

List<YearMonth> _monthsFromRange(YearMonth earliest, YearMonth latest) {
  if (earliest.compareTo(latest) > 0) return [latest];
  final months = <YearMonth>[];
  var cursor = earliest;
  while (cursor.compareTo(latest) <= 0) {
    months.add(cursor);
    cursor = cursor.nextMonth();
  }
  return months;
}

/// Computes [MonthlySummary] from active transactions using integer paise.
MonthlySummary computeMonthlySummary({
  required List<Transaction> transactions,
  required YearMonth month,
  required LocalDate today,
}) {
  final acc = _MonthAccumulator(month, today);
  final txById = <String, Transaction>{
    for (final tx in transactions) tx.id: tx,
  };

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
    final dayIdx = (tx.occurredOn.day - 1).clamp(0, acc.daysInMonth - 1);
    switch (tx.type) {
      case TransactionType.expense:
        acc.addExpense(dayIdx, tx.amount.paise, tx.categoryId);
      case TransactionType.refund:
        final originalExpense = tx.refundOfId == null
            ? null
            : txById[tx.refundOfId!];
        final resolvedCategoryId = tx.categoryId ?? originalExpense?.categoryId;
        acc.addRefund(dayIdx, tx.amount.paise, resolvedCategoryId);
      case TransactionType.income:
        acc.addIncome(dayIdx, tx.amount.paise, tx.categoryId);
      case TransactionType.transfer:
        break;
    }
  }
  return acc.build(earliest);
}

/// Aggregates [InsightsSnapshot] (available months, current summary, previous
/// month summary, and same-day neutral category comparison) efficiently in a
/// minimal pass over [transactions].
InsightsSnapshot buildInsightsSnapshot({
  required List<Transaction> transactions,
  required YearMonth selectedMonth,
  required LocalDate today,
  List<YearMonth> extraMonths = const [],
}) {
  final currentMonth = YearMonth.fromLocalDate(today);
  var earliestDate = null as LocalDate?;
  var earliestMonth = currentMonth;
  var latestMonth = currentMonth;

  final txById = <String, Transaction>{};
  for (final tx in transactions) {
    txById[tx.id] = tx;
    if (tx.isDeleted || tx.isVoided) continue;
    final ym = YearMonth.fromLocalDate(tx.occurredOn);
    if (earliestDate == null || tx.occurredOn.compareTo(earliestDate) < 0) {
      earliestDate = tx.occurredOn;
    }
    if (ym.compareTo(earliestMonth) < 0) {
      earliestMonth = ym;
    }
    if (ym.compareTo(latestMonth) > 0) {
      latestMonth = ym;
    }
  }

  final baseMonths = _monthsFromRange(earliestMonth, latestMonth);
  final months = extraMonths.isEmpty
      ? baseMonths
      : (<YearMonth>{...baseMonths, ...extraMonths}.toList()..sort());
  final effectiveMonth = months.contains(selectedMonth)
      ? selectedMonth
      : months.last;
  final monthIdx = months.indexOf(effectiveMonth);
  final prevMonth = monthIdx > 0 ? months[monthIdx - 1] : null;

  final curAcc = _MonthAccumulator(effectiveMonth, today);
  final prevAcc = prevMonth == null
      ? null
      : _MonthAccumulator(prevMonth, today);
  final curActiveDays =
      effectiveMonth.year == today.year && effectiveMonth.month == today.month
      ? today.day.clamp(1, curAcc.daysInMonth)
      : curAcc.daysInMonth;
  final daysCompared = prevAcc == null
      ? curActiveDays
      : math.min(curActiveDays, prevAcc.daysInMonth);
  final curSameDaysByCat = <String?, int>{};
  final prevSameDaysByCat = <String?, int>{};

  for (final tx in transactions) {
    if (tx.isDeleted || tx.isVoided) continue;
    final txYear = tx.occurredOn.year;
    final txMonth = tx.occurredOn.month;

    final isCur =
        txYear == effectiveMonth.year && txMonth == effectiveMonth.month;
    final isPrev =
        prevAcc != null &&
        txYear == prevMonth!.year &&
        txMonth == prevMonth.month;
    if (!isCur && !isPrev) continue;

    final acc = isCur ? curAcc : prevAcc!;
    final dayIdx = (tx.occurredOn.day - 1).clamp(0, acc.daysInMonth - 1);
    switch (tx.type) {
      case TransactionType.expense:
        acc.addExpense(dayIdx, tx.amount.paise, tx.categoryId);
        if (tx.occurredOn.day <= daysCompared) {
          final targetMap = isCur ? curSameDaysByCat : prevSameDaysByCat;
          targetMap[tx.categoryId] =
              (targetMap[tx.categoryId] ?? 0) + tx.amount.paise;
        }
      case TransactionType.refund:
        final originalExpense = tx.refundOfId == null
            ? null
            : txById[tx.refundOfId!];
        final resolvedCategoryId = tx.categoryId ?? originalExpense?.categoryId;
        acc.addRefund(dayIdx, tx.amount.paise, resolvedCategoryId);
        if (tx.occurredOn.day <= daysCompared) {
          final targetMap = isCur ? curSameDaysByCat : prevSameDaysByCat;
          targetMap[resolvedCategoryId] =
              (targetMap[resolvedCategoryId] ?? 0) - tx.amount.paise;
        }
      case TransactionType.income:
        acc.addIncome(dayIdx, tx.amount.paise, tx.categoryId);
      case TransactionType.transfer:
        break;
    }
  }

  final curSummary = curAcc.build(earliestDate);
  final prevSummary = prevAcc?.build(earliestDate);
  CategoryComparison? comparison;
  if (prevSummary != null &&
      curSummary.activeDays > 0 &&
      curSummary.categories.isNotEmpty) {
    final topCat = curSummary.categories.first;
    final curAmount = curSameDaysByCat[topCat.categoryId] ?? 0;
    final prevAmount = prevSameDaysByCat[topCat.categoryId];
    if (curAmount >= 0 &&
        prevAmount != null &&
        prevAmount > 0 &&
        curAmount != prevAmount) {
      final pctChange = _roundHalfAwayFromZero(
        (curAmount - prevAmount) * 100,
        prevAmount,
      );
      if (pctChange != 0) {
        comparison = CategoryComparison(
          categoryId: topCat.categoryId,
          previousMonth: prevSummary.month,
          currentAmountPaise: curAmount,
          previousAmountPaise: prevAmount,
          percentChange: pctChange,
          daysCompared: daysCompared,
          isFullMonthComparison:
              daysCompared >= curSummary.dailySpentPaise.length &&
              daysCompared >= prevSummary.dailySpentPaise.length,
        );
      }
    }
  }

  return InsightsSnapshot(
    months: months,
    selectedMonth: effectiveMonth,
    summary: curSummary,
    previousSummary: prevSummary,
    comparison: comparison,
  );
}

/// Returns the list of months available from earliest record up to [today].
List<YearMonth> availableMonths({
  required List<Transaction> transactions,
  required LocalDate today,
}) {
  final current = YearMonth.fromLocalDate(today);
  var earliest = current;
  var latest = current;
  for (final tx in transactions) {
    if (tx.isDeleted || tx.isVoided) continue;
    final ym = YearMonth.fromLocalDate(tx.occurredOn);
    if (ym.compareTo(earliest) < 0) earliest = ym;
    if (ym.compareTo(latest) > 0) latest = ym;
  }
  return _monthsFromRange(earliest, latest);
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

/// Returns month title with year appended only when it differs from [today]'s year.
String formatMonthTitle(YearMonth month, LocalDate today) {
  final name = monthFullName(month.month);
  return month.year == today.year ? name : '$name ${month.year}';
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
