import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/navigation_state.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/domain/reporting/monthly_summary.dart';
import 'package:koshya/features/transactions/activity_controller.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

enum _InsightKind { spent, received }

/// Insights screen ported from `Insights` in `figma_src/screens.tsx`
/// lines 245–276 using memoized single-pass reporting (`MonthlySummary` and
/// `InsightsSnapshot`, integer paise only).
class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key});

  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  _InsightKind _kind = _InsightKind.spent;
  int? _selectedDayIndex;
  YearMonth? _lastMonth;

  void _openCategoryInActivity({
    required YearMonth month,
    required String? categoryId,
    required bool isSpent,
  }) {
    final filter = categoryId == null
        ? const NeedsCategoryFilter()
        : SpecificCategoryFilter(categoryId);
    ref
        .read(activityControllerProvider.notifier)
        .applyInsightsCategoryFilter(
          month: month,
          categoryFilter: filter,
          isSpent: isSpent,
        );
    ref.read(selectedTabProvider.notifier).select(KoshyaTab.activity);
    context.go(KoshyaTab.activity.routePath);
  }

  void _openSmallSpendsInActivity(YearMonth month) {
    ref.read(activityControllerProvider.notifier).applySmallSpendsFilter(month);
    ref.read(selectedTabProvider.notifier).select(KoshyaTab.activity);
    context.go(KoshyaTab.activity.routePath);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final today = ref.watch(clockProvider).today();
    final snapshot = ref.watch(insightsSnapshotProvider);
    final categories =
        ref.watch(allCategoriesStreamProvider).asData?.value ??
        const <Category>[];
    final categoriesById = {for (final c in categories) c.id: c};
    final refSeries = ref.watch(referenceMonthSeriesProvider);

    final months = snapshot.months;
    final effectiveMonth = snapshot.selectedMonth;
    final monthIdx = months.indexOf(effectiveMonth);
    final summary = snapshot.summary;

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
    final isSpent = _kind == _InsightKind.spent;
    final dailyValues = isSpent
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
        : (isSpent
              ? Money.fromPaise(-dayVal).formatSigned()
              : Money.fromPaise(dayVal).formatSigned());

    // Honest category breakdown from real records (or reference percentages
    // only when `referenceMonthSeriesProvider` is active in preview).
    final liveCats = isSpent ? summary.categories : summary.receivedCategories;
    final categoryRows = refMatch != null && isSpent && spentPaise > 0
        ? <({String? id, String name, String iconName, Money amount, int pct})>[
            for (final pair in const <(String, int)>[
              ('Food & Dining', 32),
              ('Groceries', 24),
              ('Transport', 14),
              ('Shopping', 12),
              ('Bills', 10),
              ('Health', 8),
            ])
              (
                id: null,
                name: pair.$1,
                iconName: kIconNameForCategory(name: pair.$1),
                amount: Money.fromPaise((spentPaise * pair.$2) ~/ 100),
                pct: pair.$2,
              ),
          ]
        : <({String? id, String name, String iconName, Money amount, int pct})>[
            for (final row in liveCats)
              (
                id: row.categoryId,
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

    // Neutral comparison card derived strictly from domain integer math.
    final cmp = isSpent && refMatch == null ? snapshot.comparison : null;
    final comparisonCard = cmp == null
        ? null
        : () {
            final catLabel = cmp.categoryId == null
                ? 'Needs category'
                : (categoriesById[cmp.categoryId!]?.name ?? 'Needs category');
            final prevName = monthFullName(cmp.previousMonth.month);
            final verb = cmp.percentChange > 0 ? 'up' : 'down';
            final curText = Money.fromPaise(cmp.currentAmountPaise).format();
            final prevText = Money.fromPaise(cmp.previousAmountPaise).format();
            return (
              title:
                  '$catLabel is $verb ${cmp.percentChange.abs()}% vs $prevName',
              body: cmp.isFullMonthComparison
                  ? '$curText compared with $prevText in $prevName.'
                  : 'Days 1\u2013${cmp.daysCompared}: $curText compared with $prevText in $prevName.',
            );
          }();

    final media = MediaQuery.of(context);
    final isLargeText = media.textScaler.scale(1.0) > 1.3;
    final topPad = math.max(
      KGlassMetrics.screenTopPad,
      media.padding.top + KSpace.md,
    );
    final bottomPad =
        KGlassMetrics.scrollBottomPadTsx + media.viewPadding.bottom;
    final monthTitle = formatMonthTitle(effectiveMonth, today);
    final monthName = monthFullName(effectiveMonth.month);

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
              title: monthTitle,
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
                    '${safeSel + 1} ${monthShortName(effectiveMonth.month)} · ${isSpent ? 'Spent' : 'Received'}',
                    style: KText.secondary.copyWith(color: p.textSecondary),
                  ),
                  const SizedBox(height: KSpace.xs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      dayAmountText,
                      style: KText.titleAmount.copyWith(
                        color: !isSpent && dayVal > 0 ? p.received : p.ink,
                      ),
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
          if (isLargeText)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _StackedStatRow(
                  label: spentPaise < 0 ? 'Net refund' : 'Spent',
                  value: spentPaise < 0
                      ? Money.fromPaise(-spentPaise).format()
                      : Money.fromPaise(-spentPaise).formatSigned(),
                  color: spentPaise < 0 ? p.received : p.ink,
                  showDivider: true,
                ),
                _StackedStatRow(
                  label: 'Received',
                  value: Money.fromPaise(receivedPaise).formatSigned(),
                  color: p.received,
                  showDivider: true,
                ),
                _StackedStatRow(
                  label: 'Net',
                  value: Money.fromPaise(netPaise).formatSigned(),
                  color: p.ink,
                  showDivider: false,
                ),
              ],
            )
          else
            Row(
              children: [
                _StatTile(
                  label: spentPaise < 0 ? 'Net refund' : 'Spent',
                  value: spentPaise < 0
                      ? Money.fromPaise(-spentPaise).format()
                      : Money.fromPaise(-spentPaise).formatSigned(),
                  color: spentPaise < 0 ? p.received : p.ink,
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
          if (categoryRows.isEmpty &&
              (!isSpent || summary.refundCategories.isEmpty))
            KEmptyState(
              icon: const KIcon('chart', size: KSpace.xxl),
              title: isSpent ? 'No spending yet' : 'Nothing received yet',
              message: isSpent
                  ? 'No expenses recorded in $monthName yet.'
                  : 'No income recorded in $monthName yet.',
            )
          else ...[
            for (final row in categoryRows)
              KCategoryBar(
                name: row.name,
                icon: KCategoryTile(
                  iconName: row.iconName,
                  size: KSize.iconCircle,
                  isMuted: row.id == null && row.name == 'Needs category',
                ),
                amount: row.amount,
                percent: row.pct,
                onTap: refMatch != null
                    ? null
                    : () => _openCategoryInActivity(
                        month: effectiveMonth,
                        categoryId: row.id,
                        isSpent: isSpent,
                      ),
              ),
            if (isSpent &&
                refMatch == null &&
                summary.refundCategories.isNotEmpty) ...[
              const SizedBox(height: KSpace.xl),
              Semantics(
                header: true,
                child: Text(
                  'Credits / refunds',
                  style: KText.secondary.copyWith(color: p.textSecondary),
                ),
              ),
              const SizedBox(height: KSpace.xs),
              for (final refRow in summary.refundCategories)
                KTxRow(
                  title: refRow.categoryId == null
                      ? 'Needs category'
                      : (categoriesById[refRow.categoryId!]?.name ??
                            'Needs category'),
                  subtitle: 'Refund credit in $monthName',
                  amountText: Money.fromPaise(refRow.amountPaise).format(),
                  amountTone: KAmountTone.received,
                  iconName: refRow.categoryId == null
                      ? 'tag'
                      : iconNameForCategoryKey(
                          categoriesById[refRow.categoryId!]?.iconKey,
                          name: categoriesById[refRow.categoryId!]?.name,
                        ),
                  isMutedIcon: refRow.categoryId == null,
                  onTap: () => _openCategoryInActivity(
                    month: effectiveMonth,
                    categoryId: refRow.categoryId,
                    isSpent: true,
                  ),
                ),
            ],
          ],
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
                        ? 'Transactions under \u20B950: 23 this month, \u20B9680 total'
                        : 'Transactions under \u20B950: ${summary.smallSpendsCount} this month, ${summary.smallSpendsTotal.format()} total',
                    style: KText.rowAmount.copyWith(color: p.ink),
                  ),
                  const SizedBox(height: KSpace.xs),
                  Text(
                    'Confirmed expenses under \u20B950 in $monthName.',
                    style: KText.body.copyWith(color: p.textSecondary),
                  ),
                  const SizedBox(height: KSpace.md),
                  KButton(
                    label: 'See small spends',
                    variant: KButtonVariant.secondary,
                    fullWidth: true,
                    onPressed: refMatch != null
                        ? null
                        : () => _openSmallSpendsInActivity(effectiveMonth),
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
                  const KCategoryTile(
                    iconName: 'sparkle',
                    size: KSize.iconCircle,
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

class _StackedStatRow extends StatelessWidget {
  const _StackedStatRow({
    required this.label,
    required this.value,
    required this.color,
    required this.showDivider,
  });

  final String label;
  final String value;
  final Color color;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: KSpace.sm),
      decoration: BoxDecoration(
        border: showDivider
            ? Border(
                bottom: BorderSide(color: p.hairline, width: KStroke.thin),
              )
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: KText.secondary.copyWith(color: p.textSecondary)),
          const SizedBox(height: KSpace.xs),
          Text(value, style: KText.rowAmount.copyWith(color: color)),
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
