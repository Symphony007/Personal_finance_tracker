import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/navigation_state.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/domain/reporting/monthly_summary.dart';
import 'package:koshya/features/transactions/activity_formatters.dart';
import 'package:koshya/features/transactions/add_transaction_sheet.dart';
import 'package:koshya/features/transactions/category_picker_sheets.dart';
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
/// - Controls for unbuilt Phase 4 features (editing transfers, refunds, or
///   voided records; refund/void actions) are hidden.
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
        ref.watch(accountsStreamProvider).asData?.value ?? const <Account>[];
    final categories =
        ref.watch(categoriesStreamProvider).asData?.value ?? const <Category>[];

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
    final cat = tx.categoryId == null ? null : categoriesById[tx.categoryId!];
    final canEdit =
        !tx.isVoided &&
        (tx.type == TransactionType.expense ||
            tx.type == TransactionType.income ||
            tx.type == TransactionType.transfer);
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
      );
      if (choice == null || !context.mounted) return;
      final nextCatId = switch (choice) {
        PickerCategoryChoice(:final category) => category.id,
        PickerNoneChoice() => null,
        PickerAllCategoriesChoice() => tx.categoryId,
      };
      if (nextCatId == tx.categoryId) return;
      final draft = TransactionDraft(
        id: tx.id,
        type: tx.type,
        status: tx.status,
        amount: tx.amount,
        occurredOn: tx.occurredOn,
        occurredTime: tx.occurredTime,
        accountId: tx.accountId,
        toAccountId: tx.toAccountId,
        categoryId: nextCatId,
        refundOfId: tx.refundOfId,
        note: tx.note,
        source: tx.source,
        rejectedCategoryId: tx.categoryId,
      );
      final result = await ref
          .read(transactionRepositoryProvider)
          .saveTransaction(draft, rejectedCategoryId: tx.categoryId);
      if (!context.mounted) return;
      if (result is SaveTransactionSuccess) {
        KToast.show(context, message: 'Saved');
      } else if (result is SaveTransactionFailure) {
        KToast.show(context, message: result.message);
      }
    }

    Future<void> deleteTransaction() async {
      final txRepo = ref.read(transactionRepositoryProvider);
      final result = await txRepo.softDelete(tx.id);
      if (!context.mounted) return;
      if (result is TransactionActionFailure) {
        KToast.show(context, message: result.message);
        return;
      }
      _goBack(context);
      KToast.show(
        context,
        message: 'Deleted',
        undoLabel: 'Undo',
        onUndo: () {
          unawaited(txRepo.undoDelete(tx.id));
        },
      );
    }

    final rows = <({String label, Widget value})>[
      (
        label: 'Date',
        value: Text(
          dateLabel,
          style: KText.body.copyWith(fontWeight: FontWeight.w500, color: p.ink),
        ),
      ),
      if (tx.type == TransactionType.transfer && toAccountName != null)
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
          label: 'Payment method',
          value: Text(
            accountName,
            style: KText.body.copyWith(
              fontWeight: FontWeight.w500,
              color: p.ink,
            ),
          ),
        ),
      if (canEdit && tx.type != TransactionType.transfer)
        (
          label: 'Category',
          value: KChip(
            label: cat?.name ?? 'Needs category',
            variant: cat != null
                ? KChipVariant.selected
                : KChipVariant.standard,
            onPressed: () => unawaited(pickCategory()),
          ),
        )
      else if (tx.type != TransactionType.transfer)
        (
          label: 'Category',
          value: Text(
            cat?.name ?? 'Needs category',
            style: KText.body.copyWith(
              fontWeight: FontWeight.w500,
              color: p.ink,
            ),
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
            child: KAmountText(
              amount: amountText,
              tone: tone,
              style: KAmountStyle.addHero,
              textAlign: TextAlign.left,
              animateChanges: false,
            ),
          ),
          const SizedBox(height: KSpace.md),
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: KSpace.md,
                vertical: KSpace.xs + 2,
              ),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(KRadius.pill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  KIcon(
                    tx.isVoided ? 'x' : 'check',
                    size: KGlassMetrics.transferIconSize,
                    color: p.ink,
                  ),
                  const SizedBox(width: KGlassMetrics.chipIconGap),
                  Text(
                    tx.isVoided ? 'Voided' : 'Confirmed',
                    style: KText.dateHeader.copyWith(color: p.ink),
                  ),
                ],
              ),
            ),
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
              child: Row(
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
          const SizedBox(height: KSpace.xxl),
          Row(
            children: [
              if (canEdit) ...[
                Expanded(
                  child: KButton(
                    label: 'Edit',
                    variant: KButtonVariant.secondary,
                    leadingIcon: const KIcon('pencil', size: KSpace.lg + 2),
                    onPressed: () => unawaited(
                      showAddTransactionSheet(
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
                  onPressed: () => unawaited(deleteTransaction()),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
