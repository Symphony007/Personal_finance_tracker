import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/domain/storage_error.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Review inbox ported from `Review` in `figma_src/screens.tsx` lines 278–294.
///
/// Real app starts with zero detected items (`"All caught up"`). Preview
/// presets may inject sample items via `initialPendingReviewItemsProvider`.
class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key});

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  final Map<int, String> _picks = <int, String>{};

  Future<void> _confirm(ReviewPreviewItem item, String chosenCategory) async {
    final SaveTransactionResult result;
    try {
      final accounts = await ref
          .read(accountRepositoryProvider)
          .ensureDefaults();
      final upi = accounts.firstWhere(
        (a) => a.kind == AccountKind.upi,
        orElse: () => accounts.first,
      );
      final today = ref.read(clockProvider).today();
      result = await ref
          .read(transactionRepositoryProvider)
          .saveTransaction(
            TransactionDraft(
              type: TransactionType.expense,
              amount: Money.fromPaise(item.amountPaise),
              occurredOn: today,
              accountId: upi.id,
              note: item.title,
              source: TransactionSource.detected,
            ),
            newCategory: NewCategoryInput(name: chosenCategory),
          );
    } catch (error) {
      if (!mounted) return;
      KToast.show(
        context,
        message: describeStorageWriteError(
          error,
          fallback: 'Could not save entry. The item is still in Review.',
        ),
      );
      return;
    }
    if (result case SaveTransactionFailure(:final message)) {
      if (!mounted) return;
      KToast.show(context, message: message);
      return;
    }
    ref.read(pendingReviewItemsProvider.notifier).dismiss(item.id);
    if (mounted) {
      KToast.show(context, message: 'Saved');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final items = ref.watch(pendingReviewItemsProvider);
    final savedCats =
        ref.watch(categoriesStreamProvider).asData?.value ?? const <Category>[];
    final chipNames = [
      for (final c in savedCats)
        if (c.kind == CategoryKind.expense) c.name,
    ];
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
          KBackBar(title: 'Review inbox', onBack: () => context.pop()),
          const SizedBox(height: KSpace.sm),
          Text(
            'Found on this phone. Nothing is saved until you confirm.',
            style: KText.body.copyWith(color: p.textSecondary),
          ),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: KSpace.xxxl),
              child: KEmptyState(
                icon: KIcon('check', size: KSpace.xxl),
                title: 'All caught up',
                message: 'New detected items will wait here for you.',
              ),
            )
          else
            for (final item in items) ...[
              const SizedBox(height: KSpace.xxl),
              Builder(
                builder: (context) {
                  final sel = _picks[item.id] ?? item.suggestedCategory;
                  final options = <String>[
                    item.suggestedCategory,
                    for (final n in chipNames)
                      if (n != item.suggestedCategory) n,
                  ];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.title,
                                  style: KText.rowAmount.copyWith(color: p.ink),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.sourceLabel,
                                  style: KText.secondary.copyWith(
                                    color: p.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: KSpace.md),
                          KAmountText(
                            amount: Money.fromPaise(-item.amountPaise)
                                .formatSigned(),
                            tone: KAmountTone.spent,
                            animateChanges: false,
                          ),
                        ],
                      ),
                      const SizedBox(height: KSpace.md),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (var i = 0; i < options.length; i++) ...[
                              if (i > 0) const SizedBox(width: KSpace.sm),
                              KChip(
                                label: options[i],
                                variant: options[i] == item.suggestedCategory
                                    ? KChipVariant.suggested
                                    : (sel == options[i]
                                          ? KChipVariant.selected
                                          : KChipVariant.standard),
                                selected: sel == options[i],
                                onPressed: () => setState(
                                  () => _picks[item.id] = options[i],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: KSpace.lg),
                      Row(
                        children: [
                          Expanded(
                            child: KButton(
                              label: 'Confirm',
                              onPressed: () => unawaited(_confirm(item, sel)),
                            ),
                          ),
                          const SizedBox(width: KSpace.sm),
                          Expanded(
                            child: KButton(
                              label: 'Dismiss',
                              variant: KButtonVariant.secondary,
                              onPressed: () => ref
                                  .read(pendingReviewItemsProvider.notifier)
                                  .dismiss(item.id),
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ],
        ],
      ),
    );
  }
}
