import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/navigation_state.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/domain/reporting/monthly_summary.dart';
import 'package:koshya/features/transactions/add_transaction_logic.dart';
import 'package:koshya/features/transactions/add_transaction_sheet.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Single-pass top-5 selection avoiding sorting all 5,000 transactions on Home.
List<Transaction> _selectTopFiveRecent(List<Transaction> txs) {
  int compareNewestFirst(Transaction a, Transaction b) {
    final d = b.occurredOn.compareTo(a.occurredOn);
    if (d != 0) return d;
    final at = a.occurredTime;
    final bt = b.occurredTime;
    if (at != null && bt != null) {
      final tc = bt.compareTo(at);
      if (tc != 0) return tc;
    } else if (at != null) {
      return -1;
    } else if (bt != null) {
      return 1;
    }
    final createdCmp = b.createdAt.compareTo(a.createdAt);
    if (createdCmp != 0) return createdCmp;
    return b.id.compareTo(a.id);
  }

  final top = <Transaction>[];
  for (final tx in txs) {
    if (top.length < 5) {
      top.add(tx);
      top.sort(compareNewestFirst);
    } else if (compareNewestFirst(tx, top.last) < 0) {
      top[4] = tx;
      top.sort(compareNewestFirst);
    }
  }
  return List.unmodifiable(top);
}

final _homeDataProvider =
    Provider<
      ({
        List<YearMonth> months,
        YearMonth effectiveMonth,
        int monthIdx,
        MonthlySummary effectiveSummary,
        MonthlySummary? prevEffectiveSummary,
        YearMonth? prevMonth,
        int? deltaPercent,
        List<Transaction> recentFive,
      })
    >((ref) {
      final today = ref.watch(clockProvider).today();
      final txs =
          ref.watch(transactionsStreamProvider).asData?.value ??
          const <Transaction>[];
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
      final prevRefMatch = prevMonth == null
          ? null
          : refSeries?.where((s) => s.month == prevMonth).firstOrNull;

      final effectiveSummary = refMatch != null
          ? MonthlySummary.fromDailySeries(
              month: effectiveMonth,
              dailySpentPaise: refMatch.dailySpentPaise,
              dailyReceivedPaise: refMatch.dailyReceivedPaise,
              activeDay: refMatch.activeDay,
            )
          : summary;
      final prevEffectiveSummary = prevMonth == null
          ? null
          : (prevRefMatch != null
                ? MonthlySummary.fromDailySeries(
                    month: prevMonth,
                    dailySpentPaise: prevRefMatch.dailySpentPaise,
                    dailyReceivedPaise: prevRefMatch.dailyReceivedPaise,
                    activeDay: prevRefMatch.activeDay,
                  )
                : prevSummary);

      final deltaPercent = computeMonthOverMonthDeltaPercent(
        current: effectiveSummary,
        previous: prevEffectiveSummary,
      );
      final recentFive = _selectTopFiveRecent(txs);

      return (
        months: months,
        effectiveMonth: effectiveMonth,
        monthIdx: monthIdx,
        effectiveSummary: effectiveSummary,
        prevEffectiveSummary: prevEffectiveSummary,
        prevMonth: prevMonth,
        deltaPercent: deltaPercent,
        recentFive: recentFive,
      );
    });

/// Flat editorial Home screen ported from `Home` in `figma_src/screens.tsx`
/// lines 138–171.
///
/// Uses live repository transactions via [computeMonthlySummary] (integer
/// paise only). Zero cards around Recent rows; `Geist` SemiBold hero total
/// is capped at `130%` text scaling (`T4`).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.kColors;
    final name = ref.watch(profileNameProvider).trim();
    final accountsAsync = ref.watch(accountsStreamProvider);
    final categoriesAsync = ref.watch(allCategoriesStreamProvider);
    final reviewItems = ref.watch(pendingReviewItemsProvider);
    final data = ref.watch(_homeDataProvider);

    final accounts = accountsAsync.asData?.value ?? const <Account>[];
    final categories = categoriesAsync.asData?.value ?? const <Category>[];
    final accountsById = {for (final a in accounts) a.id: a};
    final categoriesById = {for (final c in categories) c.id: c};

    final months = data.months;
    final effectiveMonth = data.effectiveMonth;
    final monthIdx = data.monthIdx;
    final effectiveSummary = data.effectiveSummary;
    final prevEffectiveSummary = data.prevEffectiveSummary;
    final prevMonth = data.prevMonth;
    final deltaPercent = data.deltaPercent;
    final recentFive = data.recentFive;

    final spentPaise = effectiveSummary.spentPaise;
    final receivedPaise = effectiveSummary.receivedPaise;
    final netPaise = effectiveSummary.netPaise;
    final dailySpent = effectiveSummary.dailySpentPaise;
    final dailyAverage = effectiveSummary.dailyAverage;
    final prevEnabled = canNavigatePreviousMonth(months, effectiveMonth);
    final nextEnabled = canNavigateNextMonth(months, effectiveMonth);

    final scaleLarge = MediaQuery.textScalerOf(context).scale(1.0) > 1.3;
    final localHour = ref.watch(clockProvider).nowUtc().toLocal().hour;
    final greeting = localHour >= 5 && localHour < 12
        ? 'Good morning'
        : (localHour >= 12 && localHour < 17
              ? 'Good afternoon'
              : 'Good evening');
    final isNetRefund = spentPaise < 0;
    final sparkSummary =
        'Cumulative spending trend for ${monthFullName(effectiveMonth.month)}. '
        '${isNetRefund ? 'Net refund ${Money.fromPaise(-spentPaise).format()}' : 'Spent ${Money.fromPaise(spentPaise).format()}'} '
        'across ${effectiveSummary.activeDays} '
        '${effectiveSummary.activeDays == 1 ? 'day' : 'days'}'
        '${effectiveSummary.projectedMonthEndPaise != null ? ', projected ${Money.fromPaise(effectiveSummary.projectedMonthEndPaise!).format()} this month' : ''}.';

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
          // Header: Greeting + ringed Avatar
          KStaggerItem(
            index: 0,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: KSize.input),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          greeting,
                          style: KText.secondary.copyWith(
                            color: p.textSecondary,
                          ),
                        ),
                        Text(
                          name.isEmpty ? 'there' : name,
                          style: KText.greetingName.copyWith(color: p.ink),
                        ),
                      ],
                    ),
                  ),
                  ExcludeSemantics(
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: p.hairline,
                            spreadRadius: KStroke.thin,
                          ),
                          BoxShadow(
                            color: p.shadow.withValues(alpha: 0.25),
                            offset: const Offset(0, 6),
                            blurRadius: 16,
                            spreadRadius: -6,
                          ),
                        ],
                      ),
                      child: KAvatar(
                        name: name.isEmpty ? 'K' : name,
                        size: KSize.iconCircle,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: KSpace.sm),

          // Hero spend block (flat on canvas)
          KStaggerItem(
            index: 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        isNetRefund
                            ? 'Net refund in ${monthFullName(effectiveMonth.month)}'
                            : 'Spent in ${monthFullName(effectiveMonth.month)}',
                        style: KText.secondary.copyWith(color: p.textSecondary),
                      ),
                    ),
                    _MonthMiniArrow(
                      iconName: 'left',
                      label: 'Previous month',
                      enabled: prevEnabled,
                      onTap: () => ref
                          .read(selectedMonthProvider.notifier)
                          .setMonth(months[monthIdx - 1]),
                    ),
                    _MonthMiniArrow(
                      iconName: 'right',
                      label: 'Next month',
                      enabled: nextEnabled,
                      onTap: () => ref
                          .read(selectedMonthProvider.notifier)
                          .setMonth(months[monthIdx + 1]),
                    ),
                  ],
                ),
                const SizedBox(height: KSpace.xs),
                KCountUp(
                  value: Money.fromPaise(
                    isNetRefund ? -spentPaise : spentPaise,
                  ),
                  style: KText.displayHero,
                  color: isNetRefund ? p.received : p.ink,
                ),
                const SizedBox(height: KSpace.md),
                Wrap(
                  spacing: KSpace.sm,
                  runSpacing: KSpace.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (deltaPercent != null && prevMonth != null)
                      Semantics(
                        label: deltaPercent <= 0
                            ? 'Down ${deltaPercent.abs()} percent vs ${monthFullName(prevMonth.month)}'
                            : 'Up ${deltaPercent.abs()} percent vs ${monthFullName(prevMonth.month)}',
                        excludeSemantics: true,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: KSpace.sm + 2,
                            vertical: KSpace.xs,
                          ),
                          decoration: BoxDecoration(
                            color:
                                (deltaPercent <= 0 ? p.received : p.destructive)
                                    .withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(KRadius.pill),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              KIcon(
                                deltaPercent <= 0 ? 'down_left' : 'up_right',
                                size: 13,
                                strokeWidth: 2.2,
                                color: deltaPercent <= 0
                                    ? p.received
                                    : p.destructive,
                              ),
                              const SizedBox(width: KSpace.xs),
                              Flexible(
                                child: Text(
                                  '${deltaPercent.abs()}% vs ${monthShortName(prevMonth.month)}',
                                  style: KText.dateHeader.copyWith(
                                    color: deltaPercent <= 0
                                        ? p.received
                                        : p.destructive,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else if (prevEffectiveSummary == null)
                      KGlassControlSurface(
                        borderRadius: BorderRadius.circular(KRadius.pill),
                        padding: const EdgeInsets.symmetric(
                          horizontal: KSpace.sm + 2,
                          vertical: KSpace.xs,
                        ),
                        child: Text(
                          'First month',
                          style: KText.dateHeader.copyWith(
                            color: p.textSecondary,
                          ),
                        ),
                      ),
                    if (dailyAverage != null)
                      Text(
                        '${dailyAverage.format()} a day',
                        style: KText.secondary.copyWith(
                          color: p.textSecondary,
                          fontFeatures: KText.rowAmount.fontFeatures,
                        ),
                      ),
                  ],
                ),
                if (effectiveSummary.refundsPaise > 0) ...[
                  const SizedBox(height: KSpace.sm),
                  Text(
                    'Refunds: ${Money.fromPaise(-effectiveSummary.refundsPaise).formatSigned()} reduced this month\'s total (chart shows gross daily expenses).',
                    style: KText.secondary.copyWith(
                      color: p.textSecondary,
                      fontFeatures: KText.rowAmount.fontFeatures,
                    ),
                  ),
                ],
                const SizedBox(height: KSpace.xs),
                KSparkline(
                  key: ValueKey<String>(
                    'home_spark_${effectiveMonth.toIsoPrefix()}',
                  ),
                  values: dailySpent,
                  monthLabel: monthShortName(effectiveMonth.month),
                  activeDay: effectiveSummary.activeDays,
                  showProjection:
                      effectiveSummary.projectedMonthEndPaise != null,
                  semanticLabel: sparkSummary,
                ),
                const SizedBox(height: KSpace.xl),
                if (scaleLarge)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Received',
                        style: KText.caption.copyWith(
                          color: p.textSecondary,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 2),
                      KCountUp(
                        value: Money.fromPaise(receivedPaise),
                        style: KText.homeStat,
                        color: p.received,
                        signed: true,
                      ),
                      const SizedBox(height: KSpace.md),
                      Text(
                        'Net',
                        style: KText.caption.copyWith(
                          color: p.textSecondary,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 2),
                      KCountUp(
                        value: Money.fromPaise(netPaise),
                        style: KText.homeStat,
                        color: p.ink,
                        signed: true,
                      ),
                    ],
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Received',
                              style: KText.caption.copyWith(
                                color: p.textSecondary,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            const SizedBox(height: 2),
                            KCountUp(
                              value: Money.fromPaise(receivedPaise),
                              style: KText.homeStat,
                              color: p.received,
                              signed: true,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: KSpace.xxxl + KSpace.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Net',
                              style: KText.caption.copyWith(
                                color: p.textSecondary,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            const SizedBox(height: 2),
                            KCountUp(
                              value: Money.fromPaise(netPaise),
                              style: KText.homeStat,
                              color: p.ink,
                              signed: true,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),

          const SizedBox(height: KSpace.xxl + KSpace.xs),

          // Quick action glass pills (Expense / Income / Transfer)
          KStaggerItem(
            index: 2,
            child: scaleLarge
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _QuickActionPill(
                        label: 'Expense',
                        iconName: 'up_right',
                        onTap: () => unawaited(
                          showAddTransactionSheet(
                            context,
                            initialKind: AddTransactionKind.spent,
                          ),
                        ),
                      ),
                      const SizedBox(height: KSpace.sm),
                      _QuickActionPill(
                        label: 'Income',
                        iconName: 'down_left',
                        onTap: () => unawaited(
                          showAddTransactionSheet(
                            context,
                            initialKind: AddTransactionKind.received,
                          ),
                        ),
                      ),
                      const SizedBox(height: KSpace.sm),
                      _QuickActionPill(
                        label: 'Transfer',
                        iconName: 'swap',
                        onTap: () => unawaited(
                          showAddTransactionSheet(
                            context,
                            initialKind: AddTransactionKind.transfer,
                          ),
                        ),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(
                        child: _QuickActionPill(
                          label: 'Expense',
                          iconName: 'up_right',
                          onTap: () => unawaited(
                            showAddTransactionSheet(
                              context,
                              initialKind: AddTransactionKind.spent,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: KSpace.sm),
                      Expanded(
                        child: _QuickActionPill(
                          label: 'Income',
                          iconName: 'down_left',
                          onTap: () => unawaited(
                            showAddTransactionSheet(
                              context,
                              initialKind: AddTransactionKind.received,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: KSpace.sm),
                      Expanded(
                        child: _QuickActionPill(
                          label: 'Transfer',
                          iconName: 'swap',
                          onTap: () => unawaited(
                            showAddTransactionSheet(
                              context,
                              initialKind: AddTransactionKind.transfer,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),

          // Optional "N to review" banner (debug/preview only until Phase 6)
          if (kDebugMode && reviewItems.isNotEmpty) ...[
            const SizedBox(height: KSpace.xxl),
            KStaggerItem(
              index: 3,
              child: Semantics(
                button: true,
                label:
                    '${reviewItems.length} to review, Detected items need your input',
                excludeSemantics: true,
                child: KInteractiveSurface(
                  onTap: () => context.push('/home/review'),
                  minWidth: KSize.touchMin,
                  minHeight: KSize.listRowMin,
                  borderRadius: BorderRadius.circular(KRadius.input),
                  builder: (context, state) => Container(
                    padding: const EdgeInsets.symmetric(vertical: KSpace.lg),
                    decoration: BoxDecoration(
                      color: state.pressed
                          ? p.liftPressed
                          : KColors.transparent,
                      border: Border.symmetric(
                        horizontal: BorderSide(
                          color: p.hairline,
                          width: KStroke.thin,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: KSize.iconCircle,
                          height: KSize.iconCircle,
                          child: KGlassControlSurface(
                            borderRadius: BorderRadius.circular(KRadius.pill),
                            child: Center(
                              child: KIcon(
                                'inbox',
                                size: KSpace.xl,
                                color: p.ink,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: KSpace.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${reviewItems.length} to review',
                                style: KText.body.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: p.ink,
                                ),
                              ),
                              Text(
                                'Detected items need your input',
                                style: KText.secondary.copyWith(
                                  color: p.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        KIcon('right', size: KSpace.xl, color: p.textSecondary),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],

          const SizedBox(height: KSpace.xxxl),

          // Recent header + flat rows
          KStaggerItem(
            index: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          'Recent',
                          style: KText.sectionTitle.copyWith(color: p.ink),
                        ),
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: 'View all',
                      excludeSemantics: true,
                      child: KInteractiveSurface(
                        onTap: () {
                          ref
                              .read(selectedTabProvider.notifier)
                              .select(KoshyaTab.activity);
                          context.go(KoshyaTab.activity.routePath);
                        },
                        minWidth: KSize.touchMin,
                        minHeight: KSize.touchMin,
                        borderRadius: BorderRadius.circular(KRadius.pill),
                        builder: (context, state) => Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            'View all',
                            style: KText.body.copyWith(
                              fontWeight: FontWeight.w500,
                              color: state.pressed ? p.ink : p.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: KSpace.xs),
                if (recentFive.isEmpty)
                  const KEmptyState(
                    icon: KIcon('home', size: KSpace.xxl),
                    title: 'No transactions yet',
                    message: 'Your first record will appear here.',
                  )
                else
                  for (var i = 0; i < recentFive.length; i++)
                    _buildRecentRow(
                      context,
                      tx: recentFive[i],
                      accountsById: accountsById,
                      categoriesById: categoriesById,
                      isLast: i == recentFive.length - 1,
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentRow(
    BuildContext context, {
    required Transaction tx,
    required Map<String, Account> accountsById,
    required Map<String, Category> categoriesById,
    required bool isLast,
  }) {
    final cat = tx.categoryId == null ? null : categoriesById[tx.categoryId!];
    final isTransfer = tx.type == TransactionType.transfer;
    final isRefund = tx.type == TransactionType.refund;
    final accountName = accountsById[tx.accountId]?.name ?? 'Account';
    final toAccountName = tx.toAccountId == null
        ? null
        : accountsById[tx.toAccountId!]?.name;
    final subtitle = isTransfer
        ? 'Transfer · $accountName \u2192 ${toAccountName ?? 'Account'}'
        : isRefund
        ? 'Refund · ${cat?.name ?? 'Needs category'}'
        : '${cat?.name ?? 'Needs category'} · $accountName';
    final (amountText, tone) = switch (tx.type) {
      TransactionType.expense => (
        Money.fromPaise(-tx.amount.paise).formatSigned(),
        KAmountTone.spent,
      ),
      TransactionType.income || TransactionType.refund => (
        tx.amount.formatSigned(),
        KAmountTone.received,
      ),
      TransactionType.transfer => (tx.amount.format(), KAmountTone.transfer),
    };
    final title = tx.note.trim().isNotEmpty
        ? tx.note.trim()
        : switch (tx.type) {
            TransactionType.expense => 'Spent',
            TransactionType.income => 'Received',
            TransactionType.refund => 'Refund',
            TransactionType.transfer => 'Transfer',
          };
    final iconName = isTransfer
        ? 'swap'
        : isRefund
        ? 'repeat'
        : iconNameForCategoryKey(cat?.iconKey, name: cat?.name);

    return KTxRow(
      title: title,
      subtitle: subtitle,
      amountText: amountText,
      amountTone: tone,
      iconName: iconName,
      isMutedIcon: !isTransfer && !isRefund && cat == null,
      badgeText: tx.isVoided
          ? 'Voided'
          : (!isTransfer && cat == null ? 'Needs category' : null),
      isTransfer: isTransfer,
      showDivider: !isLast,
      onTap: () => context.push('/activity/detail/${tx.id}'),
    );
  }
}

class _MonthMiniArrow extends StatelessWidget {
  const _MonthMiniArrow({
    required this.iconName,
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final String iconName;
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: KInteractiveSurface(
        onTap: enabled ? onTap : null,
        minWidth: KSize.touchMin,
        minHeight: KSize.touchMin,
        borderRadius: BorderRadius.circular(KRadius.pill),
        builder: (context, state) => Center(
          child: SizedBox(
            width: KGlassMetrics.monthArrowVisualSize,
            height: KGlassMetrics.monthArrowVisualSize,
            child: KGlassControlSurface(
              borderRadius: BorderRadius.circular(KRadius.pill),
              variant: enabled
                  ? KGlassControlVariant.standard
                  : KGlassControlVariant.disabled,
              pressed: state.pressed,
              focused: state.focused,
              child: Center(
                child: KIcon(
                  iconName,
                  size: KGlassMetrics.searchIconSize,
                  color: enabled ? p.ink : p.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickActionPill extends StatelessWidget {
  const _QuickActionPill({
    required this.label,
    required this.iconName,
    required this.onTap,
  });

  final String label;
  final String iconName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final radius = BorderRadius.circular(KRadius.pill);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: KInteractiveSurface(
        onTap: onTap,
        pressScale: 0.97,
        minWidth: KSize.touchMin,
        minHeight: KSize.touchMin,
        borderRadius: radius,
        builder: (context, state) => Center(
          child: KGlassControlSurface(
            borderRadius: radius,
            pressed: state.pressed,
            focused: state.focused,
            child: Container(
              height: KGlassMetrics.quickActionHeight,
              padding: const EdgeInsets.symmetric(horizontal: KSpace.sm),
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  KIcon(iconName, size: KSpace.lg, color: p.ink),
                  const SizedBox(width: KGlassMetrics.chipIconGap),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.clip,
                      style: KText.quickAction.copyWith(color: p.ink),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
