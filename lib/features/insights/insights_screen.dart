import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/navigation_state.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/domain/reporting/monthly_summary.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

enum _InsightKind { spent, received }

/// Insights screen ported from `Insights` in `figma_src/screens.tsx`
/// lines 245–276 using live repository reporting (integer paise only).
class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key});

  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  _InsightKind _kind = _InsightKind.spent;
  int? _selectedDayIndex;
  YearMonth? _lastMonth;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final today = ref.watch(clockProvider).today();
    final txs =
        ref.watch(transactionsStreamProvider).asData?.value ??
        const <Transaction>[];
    final categories =
        ref.watch(categoriesStreamProvider).asData?.value ?? const <Category>[];
    final categoriesById = {for (final c in categories) c.id: c};
    final selectedMonth = ref.watch(selectedMonthProvider);
    final refSeries = ref.watch(referenceMonthSeriesProvider);

    final txMonths = availableMonths(transactions: txs, today: today);
    final months = refSeries == null
        ? txMonths
        : (<YearMonth>{...txMonths, ...refSeries.map((s) => s.month)}.toList()
            ..sort());
    final effectiveMonth = months.contains(selectedMonth)
        ? selectedMonth
        : months.last;
    final monthIdx = months.indexOf(effectiveMonth);

    final summary = computeMonthlySummary(
      transactions: txs,
      month: effectiveMonth,
      today: today,
    );
    final prevMonth = monthIdx > 0 ? months[monthIdx - 1] : null;
    final prevSummary = prevMonth == null
        ? null
        : computeMonthlySummary(
            transactions: txs,
            month: prevMonth,
            today: today,
          );

    final refMatch = refSeries
        ?.where((s) => s.month == effectiveMonth)
        .firstOrNull;
    final effectiveSummary = refMatch != null
        ? MonthlySummary.fromDailySeries(
            month: effectiveMonth,
            dailySpentPaise: refMatch.dailySpentPaise,
            dailyReceivedPaise: refMatch.dailyReceivedPaise,
            activeDay: refMatch.activeDay,
          )
        : summary;
    final dailyValues = _kind == _InsightKind.spent
        ? effectiveSummary.dailySpentPaise
        : effectiveSummary.dailyReceivedPaise;
    final activeDay = effectiveSummary.activeDays;
    final spentPaise = effectiveSummary.spentPaise;
    final receivedPaise = effectiveSummary.receivedPaise;
    final netPaise = effectiveSummary.netPaise;
    final prevEnabled = canNavigatePreviousMonth(months, effectiveMonth);
    final nextEnabled = canNavigateNextMonth(months, effectiveMonth);

    if (_lastMonth != effectiveMonth) {
      _lastMonth = effectiveMonth;
      _selectedDayIndex = (activeDay - 1).clamp(
        0,
        math.max<int>(0, dailyValues.length - 1),
      );
    }
    final safeSel = (_selectedDayIndex ?? (activeDay - 1))
        .clamp(0, math.max<int>(0, dailyValues.length - 1))
        .toInt();
    final dayVal = dailyValues.isEmpty ? 0 : dailyValues[safeSel];
    final dayAmountText = dayVal == 0
        ? Money.zero.format()
        : (_kind == _InsightKind.received
              ? Money.fromPaise(dayVal).formatSigned()
              : Money.fromPaise(-dayVal).formatSigned());

    // Honest category breakdown from real records (or reference percentages
    // only when `referenceMonthSeriesProvider` is active in preview).
    final categoryRows = refMatch != null && spentPaise > 0
        ? <({String name, String iconName, Money amount, int pct})>[
            for (final pair in const <(String, int)>[
              ('Food & Dining', 32),
              ('Groceries', 24),
              ('Transport', 14),
              ('Shopping', 12),
              ('Bills', 10),
              ('Health', 8),
            ])
              (
                name: pair.$1,
                iconName: kIconNameForCategory(name: pair.$1),
                amount: Money.fromPaise((spentPaise * pair.$2) ~/ 100),
                pct: pair.$2,
              ),
          ]
        : <({String name, String iconName, Money amount, int pct})>[
            for (final row in summary.categories)
              (
                name: row.categoryId == null
                    ? 'Needs category'
                    : (categoriesById[row.categoryId!]?.name ??
                          'Needs category'),
                iconName: row.categoryId == null
                    ? 'tag'
                    : iconNameForCategoryKey(
                        categoriesById[row.categoryId!]?.iconKey,
                        name: categoriesById[row.categoryId!]?.name,
                      ),
                amount: Money.fromPaise(row.amountPaise),
                pct: row.percent,
              ),
          ];

    // Honest comparison observation (only shown when previous month has data).
    ({String title, String body})? comparisonCard;
    if (prevSummary != null && summary.categories.isNotEmpty) {
      final topCat = summary.categories.first;
      final prevAmount = prevSummary.categories
          .where((c) => c.categoryId == topCat.categoryId)
          .firstOrNull
          ?.amountPaise;
      if (prevAmount != null &&
          prevAmount > 0 &&
          topCat.amountPaise != prevAmount) {
        final pctChange =
            (((topCat.amountPaise - prevAmount) * 100) / prevAmount).round();
        final catLabel = topCat.categoryId == null
            ? 'Needs category'
            : (categoriesById[topCat.categoryId!]?.name ?? 'Needs category');
        final verb = pctChange > 0 ? 'up' : 'down';
        comparisonCard = (
          title:
              '$catLabel is $verb ${pctChange.abs()}% on ${monthFullName(prevSummary.month.month)}',
          body:
              'Compared with ${monthFullName(prevSummary.month.month)} records.',
        );
      }
    }

    final media = MediaQuery.of(context);
    final topPad = math.max(
      KGlassMetrics.screenTopPad,
      media.padding.top + KSpace.md,
    );
    final bottomPad =
        KGlassMetrics.scrollBottomPadTsx + media.viewPadding.bottom;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(KSpace.xl, topPad, KSpace.xl, bottomPad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KStaggerItem(
            index: 0,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: KSize.input),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Semantics(
                  header: true,
                  child: Text(
                    'Insights',
                    style: KText.title.copyWith(color: p.ink),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: KSpace.sm),
          KStaggerItem(
            index: 1,
            child: KMonthSwitcher(
              title: monthFullName(effectiveMonth.month),
              previousEnabled: prevEnabled,
              nextEnabled: nextEnabled,
              onPrevious: () => ref
                  .read(selectedMonthProvider.notifier)
                  .setMonth(months[monthIdx - 1]),
              onNext: () => ref
                  .read(selectedMonthProvider.notifier)
                  .setMonth(months[monthIdx + 1]),
            ),
          ),
          if (monthIdx == 0 && summary.earliestDate != null) ...[
            const SizedBox(height: KSpace.sm),
            Text(
              'Your first record: ${summary.earliestDate!.day} ${monthShortName(summary.earliestDate!.month)}',
              textAlign: TextAlign.center,
              style: KText.secondary.copyWith(color: p.textSecondary),
            ),
          ],
          const SizedBox(height: KSpace.lg),
          KStaggerItem(
            index: 2,
            child: KSegmentedControl<_InsightKind>(
              options: const [
                KSegmentOption(value: _InsightKind.spent, label: 'Spent'),
                KSegmentOption(value: _InsightKind.received, label: 'Received'),
              ],
              selectedValue: _kind,
              onChanged: (next) => setState(() => _kind = next),
            ),
          ),
          const SizedBox(height: KSpace.xxl),
          KStaggerItem(
            index: 3,
            child: Container(
              padding: const EdgeInsets.only(top: KSpace.xl),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: p.hairline, width: KStroke.thin),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${safeSel + 1} ${monthShortName(effectiveMonth.month)} · ${_kind == _InsightKind.spent ? 'Spent' : 'Received'}',
                    style: KText.secondary.copyWith(color: p.textSecondary),
                  ),
                  const SizedBox(height: KSpace.xs),
                  Text(
                    dayAmountText,
                    style: KText.title.copyWith(
                      color: _kind == _InsightKind.received && dayVal > 0
                          ? p.received
                          : p.ink,
                      fontFeatures: KText.rowAmount.fontFeatures,
                    ),
                  ),
                  KDailyBars(
                    valuesPaise: dailyValues,
                    selectedIndex: safeSel,
                    onSelect: (idx) => setState(() => _selectedDayIndex = idx),
                    monthLabel: monthShortName(effectiveMonth.month),
                    futureStartIndex: activeDay,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: KSpace.xxl),
          Row(
            children: [
              _StatTile(
                label: 'Spent',
                value: Money.fromPaise(-spentPaise).formatSigned(),
                color: p.ink,
                showLeftBorder: false,
              ),
              _StatTile(
                label: 'Received',
                value: Money.fromPaise(receivedPaise).formatSigned(),
                color: p.received,
                showLeftBorder: true,
              ),
              _StatTile(
                label: 'Net',
                value: Money.fromPaise(netPaise).formatSigned(),
                color: p.ink,
                showLeftBorder: true,
              ),
            ],
          ),
          if (effectiveSummary.refundsPaise > 0) ...[
            const SizedBox(height: KSpace.md),
            Text(
              'Refunds: ${Money.fromPaise(-effectiveSummary.refundsPaise).formatSigned()} reduced this month\'s Spent (chart shows gross daily expenses).',
              style: KText.secondary.copyWith(
                color: p.textSecondary,
                fontFeatures: KText.rowAmount.fontFeatures,
              ),
            ),
          ],
          const SizedBox(height: KSpace.xxxl),
          Semantics(
            header: true,
            child: Text(
              'By category',
              style: KText.sectionTitle.copyWith(color: p.ink),
            ),
          ),
          const SizedBox(height: KSpace.xs),
          if (categoryRows.isEmpty)
            const KEmptyState(
              icon: KIcon('chart', size: KSpace.xxl),
              title: 'Insights',
              message: 'No transactions in this month yet.',
            )
          else
            for (final row in categoryRows)
              KCategoryBar(
                name: row.name,
                icon: KIcon(row.iconName, size: KSpace.lg + 2, color: p.ink),
                amount: row.amount,
                percent: row.pct,
              ),
          if (summary.smallSpendsCount > 0 || refMatch != null) ...[
            const SizedBox(height: KSpace.xxl),
            Container(
              padding: const EdgeInsets.only(top: KSpace.xl),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: p.hairline, width: KStroke.thin),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Small spends',
                    style: KText.secondary.copyWith(color: p.textSecondary),
                  ),
                  const SizedBox(height: KSpace.xs),
                  Text(
                    refMatch != null
                        ? 'Transactions under ₹50: 23 this month, ₹680 total'
                        : 'Transactions under ₹50: ${summary.smallSpendsCount} this month, ${summary.smallSpendsTotal.format()} total',
                    style: KText.rowAmount.copyWith(color: p.ink),
                  ),
                  const SizedBox(height: KSpace.xs),
                  Text(
                    'Small purchases add up. Here is what they are.',
                    style: KText.body.copyWith(color: p.textSecondary),
                  ),
                  const SizedBox(height: KSpace.md),
                  KButton(
                    label: 'See small spends',
                    variant: KButtonVariant.secondary,
                    fullWidth: true,
                    onPressed: () {
                      ref
                          .read(selectedTabProvider.notifier)
                          .select(KoshyaTab.activity);
                      context.go(KoshyaTab.activity.routePath);
                    },
                  ),
                ],
              ),
            ),
          ],
          if (comparisonCard != null) ...[
            const SizedBox(height: KSpace.xxl),
            Container(
              padding: const EdgeInsets.only(top: KSpace.xl),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: p.hairline, width: KStroke.thin),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: KSize.iconCircle,
                    height: KSize.iconCircle,
                    decoration: BoxDecoration(
                      color: p.surfaceMuted,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: KIcon(
                      'sparkle',
                      size: KGlassMetrics.searchIconSize,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(width: KSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          comparisonCard.title,
                          style: KText.rowAmount.copyWith(color: p.ink),
                        ),
                        const SizedBox(height: KSpace.xs),
                        Text(
                          comparisonCard.body,
                          style: KText.secondary.copyWith(
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
    required this.showLeftBorder,
  });

  final String label;
  final String value;
  final Color color;
  final bool showLeftBorder;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    return Expanded(
      child: Container(
        padding: EdgeInsets.only(left: showLeftBorder ? KSpace.md : 0),
        decoration: BoxDecoration(
          border: showLeftBorder
              ? Border(
                  left: BorderSide(color: p.hairline, width: KStroke.thin),
                )
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: KText.secondary.copyWith(color: p.textSecondary),
            ),
            const SizedBox(height: KSpace.xs),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: KText.rowAmount.copyWith(color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
