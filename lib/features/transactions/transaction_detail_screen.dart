import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/navigation_state.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/domain/storage_error.dart';
import 'package:koshya/domain/reporting/monthly_summary.dart';
import 'package:koshya/features/transactions/activity_formatters.dart';
import 'package:koshya/features/transactions/add_transaction_sheet.dart';
import 'package:koshya/features/transactions/category_picker_sheets.dart';
import 'package:koshya/features/transactions/refund_sheet.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Transaction Detail screen ported from `Detail` in `figma_src/screens.tsx`
/// lines 173–198, wired to real repository data by ID.
///
/// Intentional rule-forced differences recorded in `PORT_MAP.md`:
/// - Amount omits trailing `.00` (`Money.formatSigned()`, guideline F3).
/// - Delete immediately soft-deletes and shows a `6 s` Undo toast (no
///   `DeleteSheet` confirmation, guideline U3).
/// - Dark destructive button uses `onInk` (`#000`, `7.45:1`) instead of white
///   (`2.82:1`, guideline C2).
class TransactionDetailScreen extends ConsumerWidget {
  const TransactionDetailScreen({super.key, required this.transactionId});

  final String transactionId;

  void _goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(KoshyaTab.activity.routePath);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.kColors;
    final today = ref.watch(clockProvider).today();
    final txAsync = ref.watch(transactionByIdProvider(transactionId));
    final accounts =
        ref.watch(allAccountsStreamProvider).asData?.value ??
        ref.watch(accountsStreamProvider).asData?.value ??
        const <Account>[];
    final categories =
        ref.watch(allCategoriesStreamProvider).asData?.value ??
        const <Category>[];

    final media = MediaQuery.of(context);
    final topPad = math.max(
      KGlassMetrics.screenTopPad,
      media.padding.top + KSpace.md,
    );
    final bottomPad =
        KGlassMetrics.scrollBottomPadTsx + media.viewPadding.bottom;

    if (txAsync.isLoading && !txAsync.hasValue) {
      return Padding(
        padding: EdgeInsets.fromLTRB(KSpace.xl, topPad, KSpace.xl, bottomPad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KBackBar(title: 'Transaction', onBack: () => _goBack(context)),
            const SizedBox(height: KSpace.xxl),
            const KSkeletonRow(showDivider: true),
            const KSkeletonRow(showDivider: true),
            const KSkeletonRow(),
          ],
        ),
      );
    }

    final tx = txAsync.asData?.value;
    if (txAsync.hasError || tx == null) {
      return Padding(
        padding: EdgeInsets.fromLTRB(KSpace.xl, topPad, KSpace.xl, KSpace.xl),
        child: Column(
          children: [
            KBackBar(title: 'Transaction', onBack: () => _goBack(context)),
            Expanded(
              child: Center(
                child: KEmptyState(
                  icon: const KIcon('tag', size: KSpace.xxl),
                  title: txAsync.hasError
                      ? 'Could not load transaction'
                      : 'Transaction not found',
                  message: txAsync.hasError
                      ? 'Please go back and try again.'
                      : 'This record may have been removed.',
                ),
              ),
            ),
          ],
        ),
      );
    }

    final accountsById = {for (final a in accounts) a.id: a};
    final categoriesById = {for (final c in categories) c.id: c};
    final isExpense = tx.type == TransactionType.expense;
    final isRefund = tx.type == TransactionType.refund;
    final isTransfer = tx.type == TransactionType.transfer;
    final linkedRefunds = isExpense
        ? ref.watch(linkedRefundsProvider(tx.id))
        : const <Transaction>[];
    final hasActiveRefunds = linkedRefunds.isNotEmpty;
    final refundedPaise = linkedRefunds
        .where((r) => r.isConfirmed)
        .fold<int>(0, (s, r) => s + r.amount.paise);
    final remainingRefundablePaise = isExpense
        ? (tx.amount.paise - refundedPaise).clamp(0, tx.amount.paise)
        : 0;

    final linkedExpense = isRefund && tx.refundOfId != null
        ? ref.watch(transactionByIdProvider(tx.refundOfId!)).asData?.value
        : null;
    final siblingsForRefund = isRefund && tx.refundOfId != null
        ? ref.watch(linkedRefundsProvider(tx.refundOfId!))
        : const <Transaction>[];

    final effectiveCategoryId = isRefund
        ? (tx.categoryId ?? linkedExpense?.categoryId)
        : tx.categoryId;
    final cat = effectiveCategoryId == null
        ? null
        : categoriesById[effectiveCategoryId];

    final canEdit =
        !tx.isVoided &&
        (tx.type == TransactionType.expense ||
            tx.type == TransactionType.income ||
            tx.type == TransactionType.transfer ||
            (isRefund && linkedExpense != null && !linkedExpense.isVoided));
    final canEditCategory =
        !tx.isVoided &&
        (tx.type == TransactionType.expense ||
            tx.type == TransactionType.income);
    final canVoidOrUnvoid =
        tx.type == TransactionType.expense ||
        tx.type == TransactionType.income ||
        tx.type == TransactionType.transfer ||
        tx.isVoided;

    final kindLabel = switch (tx.type) {
      TransactionType.expense => 'Spent',
      TransactionType.income => 'Received',
      TransactionType.refund => 'Refund received',
      TransactionType.transfer => 'Transfer',
    };
    final title = tx.note.trim().isNotEmpty ? tx.note.trim() : kindLabel;
    final accountName = accountsById[tx.accountId]?.name ?? 'Account';
    final toAccountName = tx.toAccountId == null
        ? null
        : accountsById[tx.toAccountId!]?.name;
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

    final dateLabel = tx.occurredOn == today
        ? 'Today, ${tx.occurredOn.day} ${monthShortName(tx.occurredOn.month)}'
        : tx.occurredOn == today.addDays(-1)
        ? 'Yesterday, ${tx.occurredOn.day} ${monthShortName(tx.occurredOn.month)}'
        : formatActivityDateHeader(tx.occurredOn, today);

    Future<void> pickCategory() async {
      final kind = tx.type == TransactionType.income
          ? CategoryKind.income
          : CategoryKind.expense;
      final choice = await showAllCategoriesPickerSheet(
        context,
        categories: categories,
        selectedCategoryId: tx.categoryId,
        kind: kind,
        includePresets: true,
      );
      if (choice == null || !context.mounted) return;
      final ({String? categoryId, NewCategoryInput? newCategory})? change =
          switch (choice) {
            PickerCategoryChoice(:final category) => (
              categoryId: category.id,
              newCategory: null,
            ),
            PickerPresetChoice(:final preset) => (
              categoryId: null,
              newCategory: NewCategoryInput(
                name: preset.name,
                iconKey: preset.iconKey,
              ),
            ),
            PickerNoneChoice() => (categoryId: null, newCategory: null),
            PickerAllCategoriesChoice() => null,
          };
      if (change == null) return;
      if (change.newCategory == null && change.categoryId == tx.categoryId) {
        return;
      }
      final draft = TransactionDraft(
        id: tx.id,
        type: tx.type,
        status: tx.status,
        amount: tx.amount,
        occurredOn: tx.occurredOn,
        occurredTime: tx.occurredTime,
        accountId: tx.accountId,
        toAccountId: tx.toAccountId,
        categoryId: change.categoryId,
        refundOfId: tx.refundOfId,
        note: tx.note,
        source: tx.source,
      );
      final SaveTransactionResult result;
      try {
        result = await ref
            .read(transactionRepositoryProvider)
            .saveTransaction(draft, newCategory: change.newCategory);
      } catch (error) {
        if (!context.mounted) return;
        KToast.show(
          context,
          message: describeStorageWriteError(
            error,
            fallback: 'Could not save change. Your entry is unchanged.',
          ),
        );
        return;
      }
      if (!context.mounted) return;
      if (result is SaveTransactionSuccess) {
        KToast.show(context, message: 'Saved');
      } else if (result is SaveTransactionFailure) {
        KToast.show(context, message: result.message);
      }
    }

    Future<void> deleteTransaction() async {
      final txRepo = ref.read(transactionRepositoryProvider);
      final TransactionActionResult result;
      try {
        result = await txRepo.softDelete(tx.id);
      } catch (error) {
        if (!context.mounted) return;
        KToast.show(
          context,
          message: describeStorageWriteError(
            error,
            fallback: 'Could not delete entry. Your entry is unchanged.',
          ),
        );
        return;
      }
      if (!context.mounted) return;
      if (result case TransactionActionFailure(:final message)) {
        KToast.show(context, message: message);
        return;
      }
      final rootOverlay = Overlay.of(context, rootOverlay: true);
      _goBack(context);
      if (!rootOverlay.mounted) return;
      KToast.show(
        rootOverlay.context,
        overlay: rootOverlay,
        message: 'Deleted',
        undoLabel: 'Undo',
        onUndo: () {
          unawaited(() async {
            try {
              final undoRes = await txRepo.undoDelete(tx.id);
              if (undoRes case TransactionActionFailure(:final message)
                  when rootOverlay.mounted) {
                KToast.show(
                  rootOverlay.context,
                  overlay: rootOverlay,
                  message: message,
                );
              }
            } catch (error) {
              if (!rootOverlay.mounted) return;
              KToast.show(
                rootOverlay.context,
                overlay: rootOverlay,
                message: describeStorageWriteError(
                  error,
                  fallback: 'Could not undo delete.',
                ),
              );
            }
          }());
        },
      );
    }

    Future<void> toggleVoided() async {
      final txRepo = ref.read(transactionRepositoryProvider);
      if (tx.isVoided) {
        final TransactionActionResult result;
        try {
          result = await txRepo.unmarkVoided(tx.id);
        } catch (error) {
          if (!context.mounted) return;
          KToast.show(
            context,
            message: describeStorageWriteError(
              error,
              fallback: 'Could not update entry. Your entry is unchanged.',
            ),
          );
          return;
        }
        if (!context.mounted) return;
        if (result case TransactionActionFailure(:final message)) {
          KToast.show(context, message: message);
          return;
        }
        KToast.show(context, message: 'Restored as confirmed');
      } else {
        final TransactionActionResult result;
        try {
          result = await txRepo.markVoided(tx.id);
        } catch (error) {
          if (!context.mounted) return;
          KToast.show(
            context,
            message: describeStorageWriteError(
              error,
              fallback: 'Could not update entry. Your entry is unchanged.',
            ),
          );
          return;
        }
        if (!context.mounted) return;
        if (result case TransactionActionFailure(:final message)) {
          KToast.show(context, message: message);
          return;
        }
        KToast.show(
          context,
          message: 'Marked as failed / reversed',
          undoLabel: 'Undo',
          onUndo: () {
            unawaited(() async {
              try {
                final undoRes = await txRepo.unmarkVoided(tx.id);
                if (undoRes case TransactionActionFailure(:final message)
                    when context.mounted) {
                  KToast.show(context, message: message);
                }
              } catch (error) {
                if (!context.mounted) return;
                KToast.show(
                  context,
                  message: describeStorageWriteError(
                    error,
                    fallback: 'Could not undo change.',
                  ),
                );
              }
            }());
          },
        );
      }
    }

    final rows = <({String label, Widget value})>[
      (
        label: 'Date',
        value: Text(
          dateLabel,
          style: KText.body.copyWith(fontWeight: FontWeight.w500, color: p.ink),
        ),
      ),
      if (isTransfer && toAccountName != null)
        (
          label: 'Accounts',
          value: Text(
            '$accountName \u2192 $toAccountName',
            style: KText.body.copyWith(
              fontWeight: FontWeight.w500,
              color: p.ink,
            ),
          ),
        )
      else
        (
          label: isRefund ? 'Received in' : 'Payment method',
          value: Text(
            accountName,
            style: KText.body.copyWith(
              fontWeight: FontWeight.w500,
              color: p.ink,
            ),
          ),
        ),
      if (isRefund && linkedExpense != null)
        (
          label: 'Linked to',
          value: KInteractiveSurface(
            onTap: () => context.push('/activity/detail/${linkedExpense.id}'),
            minWidth: KSize.touchMin,
            minHeight: KSize.touchMin,
            borderRadius: BorderRadius.circular(KRadius.pill),
            builder: (context, state) => Align(
              alignment: Alignment.centerRight,
              child: Text(
                '${linkedExpense.note.trim().isNotEmpty ? linkedExpense.note.trim() : 'Expense'} (${linkedExpense.amount.format()})',
                textAlign: TextAlign.right,
                style: KText.body.copyWith(
                  fontWeight: FontWeight.w500,
                  color: state.pressed ? p.textSecondary : p.ink,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
        ),
      if (canEditCategory)
        (
          label: 'Category',
          value: Wrap(
            spacing: KSpace.sm,
            runSpacing: KSpace.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: MediaQuery.textScalerOf(context).scale(1.0) > 1.3
                ? WrapAlignment.start
                : WrapAlignment.end,
            children: [
              KCategoryTile(
                iconName: cat == null
                    ? 'needs_category'
                    : iconNameForCategoryKey(cat.iconKey, name: cat.name),
                size: KSize.iconCircle,
                isMuted: cat == null,
              ),
              KChip(
                label: cat?.name ?? 'Needs category',
                variant: cat != null
                    ? KChipVariant.selected
                    : KChipVariant.standard,
                onPressed: () => unawaited(pickCategory()),
              ),
            ],
          ),
        )
      else if (!isTransfer)
        (
          label: 'Category',
          value: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              KCategoryTile(
                iconName: cat == null
                    ? 'needs_category'
                    : iconNameForCategoryKey(cat.iconKey, name: cat.name),
                size: KSize.iconCircle,
                isMuted: cat == null,
              ),
              const SizedBox(width: KSpace.sm),
              Flexible(
                child: Text(
                  cat?.name ?? 'Needs category',
                  style: KText.body.copyWith(
                    fontWeight: FontWeight.w500,
                    color: p.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      (
        label: 'Note',
        value: Text(
          tx.note.trim().isNotEmpty ? tx.note.trim() : 'No note',
          textAlign: TextAlign.right,
          style: KText.body.copyWith(fontWeight: FontWeight.w500, color: p.ink),
        ),
      ),
    ];

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(KSpace.xl, topPad, KSpace.xl, bottomPad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KBackBar(title: 'Transaction', onBack: () => _goBack(context)),
          const SizedBox(height: KSpace.xxl),
          Text(
            '$kindLabel · $title',
            style: KText.body.copyWith(color: p.textSecondary),
          ),
          const SizedBox(height: KSpace.xs),
          Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: KAmountText(
                amount: amountText,
                tone: tone,
                style: KAmountStyle.addHero,
                textAlign: TextAlign.left,
                animateChanges: false,
              ),
            ),
          ),
          const SizedBox(height: KSpace.md),
          Wrap(
            spacing: KSpace.sm,
            runSpacing: KSpace.xs,
            children: [
              KGlassControlSurface(
                borderRadius: BorderRadius.circular(KRadius.pill),
                padding: const EdgeInsets.symmetric(
                  horizontal: KSpace.md,
                  vertical: KSpace.xs + 2,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    KIcon(
                      tx.isVoided ? 'x' : (isRefund ? 'repeat' : 'check'),
                      size: KGlassMetrics.transferIconSize,
                      color: isRefund && !tx.isVoided ? p.received : p.ink,
                    ),
                    const SizedBox(width: KGlassMetrics.chipIconGap),
                    Flexible(
                      child: Text(
                        tx.isVoided
                            ? 'Failed / reversed'
                            : (isRefund ? 'Refund' : 'Confirmed'),
                        style: KText.dateHeader.copyWith(
                          color: isRefund && !tx.isVoided ? p.received : p.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (isExpense && refundedPaise > 0)
                KGlassControlSurface(
                  borderRadius: BorderRadius.circular(KRadius.pill),
                  padding: const EdgeInsets.symmetric(
                    horizontal: KSpace.md,
                    vertical: KSpace.xs + 2,
                  ),
                  child: Text(
                    'Refunded ${Money.fromPaise(refundedPaise).format()}',
                    style: KText.dateHeader.copyWith(color: p.received),
                  ),
                ),
            ],
          ),
          const SizedBox(height: KSpace.xxl),
          for (var i = 0; i < rows.length; i++)
            Container(
              constraints: const BoxConstraints(minHeight: KSize.input),
              padding: const EdgeInsets.symmetric(vertical: KSpace.sm),
              decoration: BoxDecoration(
                border: i == 0
                    ? null
                    : Border(
                        top: BorderSide(color: p.hairline, width: KStroke.thin),
                      ),
              ),
              child: MediaQuery.textScalerOf(context).scale(1.0) > 1.3
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          rows[i].label,
                          style: KText.body.copyWith(color: p.textSecondary),
                        ),
                        const SizedBox(height: KSpace.xs),
                        rows[i].value,
                      ],
                    )
                  : Row(
                      children: [
                        Text(
                          rows[i].label,
                          style: KText.body.copyWith(color: p.textSecondary),
                        ),
                        const SizedBox(width: KSpace.lg),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: rows[i].value,
                          ),
                        ),
                      ],
                    ),
            ),
          if (isExpense && linkedRefunds.isNotEmpty) ...[
            const SizedBox(height: KSpace.xxl),
            Semantics(
              header: true,
              child: Text(
                'Refunds',
                style: KText.dateHeader.copyWith(color: p.textSecondary),
              ),
            ),
            const SizedBox(height: KSpace.xs),
            for (var i = 0; i < linkedRefunds.length; i++)
              KTxRow(
                title: linkedRefunds[i].note.trim().isNotEmpty
                    ? linkedRefunds[i].note.trim()
                    : 'Refund',
                subtitle:
                    '${linkedRefunds[i].isVoided ? 'Refund (failed / reversed)' : 'Refund'} \u00B7 ${formatActivityDateHeader(linkedRefunds[i].occurredOn, today)} \u00B7 ${accountsById[linkedRefunds[i].accountId]?.name ?? 'Account'}',
                amountText: linkedRefunds[i].isVoided
                    ? linkedRefunds[i].amount.format()
                    : linkedRefunds[i].amount.formatSigned(),
                amountTone: linkedRefunds[i].isVoided
                    ? KAmountTone.transfer
                    : KAmountTone.received,
                iconName: 'repeat',
                isMutedIcon: linkedRefunds[i].isVoided,
                badgeText: linkedRefunds[i].isVoided ? 'Voided' : null,
                showDivider: i < linkedRefunds.length - 1,
                onTap: () =>
                    context.push('/activity/detail/${linkedRefunds[i].id}'),
              ),
          ],
          const SizedBox(height: KSpace.xxl),
          if (isExpense && !tx.isVoided) ...[
            if (remainingRefundablePaise > 0)
              KButton(
                label: 'Add refund',
                variant: KButtonVariant.primary,
                leadingIcon: const KIcon('repeat', size: KSpace.lg + 2),
                fullWidth: true,
                onPressed: () => unawaited(
                  showRefundSheet(
                    context,
                    originalExpense: tx,
                    existingRefunds: linkedRefunds,
                  ),
                ),
              )
            else
              Text(
                'This expense has been fully refunded.',
                style: KText.secondary.copyWith(color: p.textSecondary),
              ),
            const SizedBox(height: KSpace.sm),
          ],
          if (canVoidOrUnvoid) ...[
            KButton(
              label: tx.isVoided
                  ? 'Undo failed / reversed'
                  : 'Mark as failed / reversed',
              variant: KButtonVariant.secondary,
              fullWidth: true,
              disabledReason: (!tx.isVoided && hasActiveRefunds)
                  ? 'Remove or delete its refunds before marking this expense as failed.'
                  : null,
              onPressed: (!tx.isVoided && hasActiveRefunds)
                  ? null
                  : () => unawaited(toggleVoided()),
            ),
            const SizedBox(height: KSpace.sm),
          ],
          Row(
            children: [
              if (canEdit) ...[
                Expanded(
                  child: KButton(
                    label: 'Edit',
                    variant: KButtonVariant.secondary,
                    leadingIcon: const KIcon('pencil', size: KSpace.lg + 2),
                    onPressed: () => unawaited(
                      isRefund
                          ? showRefundSheet(
                              context,
                              originalExpense: linkedExpense!,
                              existingRefunds: siblingsForRefund,
                              editingRefund: tx,
                            )
                          : showAddTransactionSheet(
                              context,
                              editingTransaction: tx,
                              editingCategory: cat,
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: KSpace.md),
              ],
              Expanded(
                child: KButton(
                  label: 'Delete',
                  variant: KButtonVariant.destructive,
                  leadingIcon: const KIcon('trash', size: KSpace.lg + 2),
                  disabledReason: hasActiveRefunds
                      ? 'Remove or delete its refunds before deleting this expense.'
                      : null,
                  onPressed: hasActiveRefunds
                      ? null
                      : () => unawaited(deleteTransaction()),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
