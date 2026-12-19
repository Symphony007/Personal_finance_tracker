import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/features/transactions/add_transaction_logic.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

/// Temporary Activity list displaying the most recent transactions from
/// `watchRecent` until the full searchable, filterable Activity screen is
/// built later in Phase 2.
class ActivityScreen extends ConsumerWidget {
  const ActivityScreen({super.key});

  static const int _recentLimit = 50;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recentAsync = ref.watch(recentTransactionsProvider(_recentLimit));
    final accountsAsync = ref.watch(accountsStreamProvider);
    final categoriesAsync = ref.watch(categoriesStreamProvider);
    final today = ref.watch(clockProvider).today();

    final accountsById = {
      for (final account in accountsAsync.asData?.value ?? const <Account>[])
        account.id: account,
    };
    final categoriesById = {
      for (final category
          in categoriesAsync.asData?.value ?? const <Category>[])
        category.id: category,
    };

    final bodyChild = recentAsync.when<Widget>(
      loading: () => const KCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KSkeletonBox(height: KSpace.xl),
            SizedBox(height: KSpace.md),
            KSkeletonBox(height: KSpace.xl),
            SizedBox(height: KSpace.md),
            KSkeletonBox(height: KSpace.xl),
          ],
        ),
      ),
      error: (_, _) => const KCard(
        child: KEmptyState(
          icon: Icon(LucideIcons300.circleAlert),
          title: 'Could not load activity',
          message: 'Your recent transactions could not be read right now.',
        ),
      ),
      data: (rows) {
        final activeRows = rows.where((t) => !t.isDeleted).toList();
        if (activeRows.isEmpty) {
          return const KCard(
            child: KEmptyState(
              icon: Icon(LucideIcons300.receiptText),
              title: 'Nothing to review yet',
              message: 'Every spent, received or transferred rupee shows up here with search and filters.',
            ),
          );
        }

        return KCard(
          padding: const EdgeInsets.symmetric(vertical: KSpace.xs),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < activeRows.length; i++)
                _buildRow(
                  tx: activeRows[i],
                  accountsById: accountsById,
                  categoriesById: categoriesById,
                  today: today,
                  showDivider: i < activeRows.length - 1,
                ),
            ],
          ),
        );
      },
    );

    return KTabPageScaffold(title: 'Activity', children: [bodyChild]);
  }

  Widget _buildRow({
    required Transaction tx,
    required Map<String, Account> accountsById,
    required Map<String, Category> categoriesById,
    required LocalDate today,
    required bool showDivider,
  }) {
    final typeLabel = switch (tx.type) {
      TransactionType.expense => 'Spent',
      TransactionType.income => 'Received',
      TransactionType.transfer => 'Transfer',
      TransactionType.refund => 'Refund',
    };
    final trimmedNote = tx.note.trim();
    final title = trimmedNote.isNotEmpty ? trimmedNote : typeLabel;

    final sourceAccount = accountsById[tx.accountId]?.name ?? 'Account';
    final accountText =
        tx.type == TransactionType.transfer && tx.toAccountId != null
        ? '$sourceAccount -> ${accountsById[tx.toAccountId]?.name ?? 'Account'}'
        : sourceAccount;

    final category = tx.categoryId == null
        ? null
        : categoriesById[tx.categoryId!];
    final isTransfer = tx.type == TransactionType.transfer;
    final needsCategory = !isTransfer && category == null;
    final dateText = formatRelativeDateChip(tx.occurredOn, today);

    // Reserve trailingBadge for Voided/Refund when present; otherwise show a
    // single "Needs category" badge and never duplicate it inside subtitle.
    final String? badge;
    final String subtitle;
    if (tx.isVoided) {
      badge = 'Voided';
      subtitle = needsCategory
          ? '$accountText · Needs category · $dateText'
          : (category != null
                ? '$accountText · ${category.name} · $dateText'
                : '$accountText · Transfer · $dateText');
    } else if (tx.type == TransactionType.refund) {
      badge = 'Refund';
      subtitle = needsCategory
          ? '$accountText · Needs category · $dateText'
          : '$accountText · ${category!.name} · $dateText';
    } else if (needsCategory) {
      badge = 'Needs category';
      subtitle = '$accountText · $dateText';
    } else if (isTransfer) {
      badge = null;
      subtitle = '$accountText · Transfer · $dateText';
    } else {
      badge = null;
      subtitle = '$accountText · ${category!.name} · $dateText';
    }

    final (amountText, tone) = switch (tx.type) {
      TransactionType.expense => (
        Money.fromPaise(-tx.amount.paise).formatSigned(),
        KAmountTone.spent,
      ),
      TransactionType.income => (
        tx.amount.formatSigned(),
        KAmountTone.received,
      ),
      TransactionType.refund => (
        tx.amount.formatSigned(),
        KAmountTone.received,
      ),
      TransactionType.transfer => (tx.amount.format(), KAmountTone.transfer),
    };

    final iconData = category != null
        ? iconForCategoryKey(category.iconKey)
        : (needsCategory
              ? LucideIcons300.circleHelp
              : switch (tx.type) {
                  TransactionType.expense => LucideIcons300.arrowUpRight,
                  TransactionType.income => LucideIcons300.arrowDownLeft,
                  TransactionType.transfer => LucideIcons300.arrowLeftRight,
                  TransactionType.refund => LucideIcons300.rotateCcw,
                });

    return KListRow(
      title: title,
      subtitle: subtitle,
      trailingAmount: amountText,
      amountTone: tone,
      trailingBadge: badge,
      leadingIcon: Icon(iconData),
      showDivider: showDivider,
    );
  }
}
