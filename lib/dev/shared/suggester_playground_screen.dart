import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/suggester/suggester.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

/// Debug-only playground for testing [CategorySuggester] interactively against
/// the active repository's real saved categories and learned keyword hints.
///
/// Kept pure-Flutter/Riverpod with zero database or native plugin imports so
/// both the real app and the demo preview entry point can mount it safely.
class SuggesterPlaygroundScreen extends ConsumerStatefulWidget {
  const SuggesterPlaygroundScreen({super.key});

  @override
  ConsumerState<SuggesterPlaygroundScreen> createState() =>
      _SuggesterPlaygroundScreenState();
}

class _SuggesterPlaygroundScreenState
    extends ConsumerState<SuggesterPlaygroundScreen> {
  final TextEditingController _controller = TextEditingController();
  CategoryKind _kind = CategoryKind.expense;
  String _query = '';
  List<KeywordHint> _hints = const [];
  int _hintRequestSeq = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _refreshHintsFor(String text) async {
    final requestId = ++_hintRequestSeq;
    final tokens = normalizeDescription(text).tokens;
    if (tokens.isEmpty) {
      if (mounted && requestId == _hintRequestSeq) {
        setState(() => _hints = const []);
      }
      return;
    }

    final repo = ref.read(keywordHintRepositoryProvider);
    final loaded = await repo.getHintsForTokens(tokens);
    if (mounted && requestId == _hintRequestSeq) {
      setState(() => _hints = loaded);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Re-query hints whenever transactions change (e.g. after saving a record).
    ref.listen<AsyncValue<List<Transaction>>>(transactionsStreamProvider, (
      _,
      _,
    ) {
      unawaited(_refreshHintsFor(_query));
    });

    final categoriesAsync = ref.watch(categoriesStreamProvider);
    final suggesterAsync = ref.watch(categorySuggesterProvider);

    final categories = categoriesAsync.asData?.value ?? const <Category>[];
    final sameKindCategories = categories
        .where((c) => !c.isArchived && c.kind == _kind)
        .toList(growable: false);
    final categoriesById = <String, Category>{
      for (final c in categories) c.id: c,
    };

    final tokens = normalizeDescription(_query).tokens;

    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    return Scaffold(
      backgroundColor: context.kColors.canvas,
      resizeToAvoidBottomInset: false,
      appBar: AppBar(title: const Text('Suggester playground')),
      body: SafeArea(
        bottom: keyboardInset == 0,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            KSpace.xl,
            KSpace.md,
            KSpace.xl,
            KSpace.xl + keyboardInset,
          ),
          children: [
            KSegmentedControl<CategoryKind>(
              options: const [
                KSegmentOption(value: CategoryKind.expense, label: 'Expense'),
                KSegmentOption(value: CategoryKind.income, label: 'Income'),
              ],
              selectedValue: _kind,
              onChanged: (next) => setState(() => _kind = next),
            ),
            const SizedBox(height: KSpace.md),
            KTextField(
              label: 'Description',
              hintText: 'Try "Dinner with friends" or "sabzi"',
              controller: _controller,
              textInputAction: TextInputAction.done,
              onChanged: (value) {
                setState(() => _query = value);
                unawaited(_refreshHintsFor(value));
              },
            ),
            const SizedBox(height: KSpace.md),
            suggesterAsync.when(
              loading: () => const KCard(
                key: Key('suggester_result_card'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    KSkeletonBox(height: KSpace.xl),
                    SizedBox(height: KSpace.md),
                    KSkeletonBox(height: KSpace.xl),
                  ],
                ),
              ),
              error: (error, _) => KCard(
                key: const Key('suggester_result_card'),
                child: KEmptyState(
                  icon: const Icon(LucideIcons300.circleAlert),
                  title: 'Could not load vocabulary',
                  message: '$error',
                ),
              ),
              data: (suggester) {
                final suggestion = suggester.suggest(
                  description: _query,
                  kind: _kind,
                  categories: categories,
                  hints: _hints,
                );
                return _buildResultCard(
                  suggestion: suggestion,
                  categoriesById: categoriesById,
                  tokens: tokens,
                  sameKindCount: sameKindCategories.length,
                );
              },
            ),
            const SizedBox(height: KSpace.md),
            _buildContextCard(
              sameKindCategories: sameKindCategories,
              tokens: tokens,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard({
    required CategorySuggestion suggestion,
    required Map<String, Category> categoriesById,
    required List<String> tokens,
    required int sameKindCount,
  }) {
    final String typeLabel;
    final String resolvedName;
    String? resolvedIconKey;
    switch (suggestion) {
      case ExistingCategorySuggestion(:final categoryId):
        typeLabel = 'Existing category';
        final cat = categoriesById[categoryId];
        resolvedName = cat?.name ?? categoryId;
        resolvedIconKey = cat?.iconKey;
      case NewCategorySuggestion(:final name, :final iconKey):
        typeLabel = 'New category';
        resolvedName = name;
        resolvedIconKey = iconKey;
      case NoSuggestion():
        typeLabel = 'No suggestion';
        resolvedName = 'Needs category';
        resolvedIconKey = null;
    }

    final confidenceText = suggestion.confidence.toStringAsFixed(2);
    final clearText = suggestion.isClear
        ? 'true (preselect)'
        : 'false (leave unselected)';

    return KCard(
      key: const Key('suggester_result_card'),
      padding: const EdgeInsets.all(KSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: KSize.iconCircle,
                height: KSize.iconCircle,
                decoration: BoxDecoration(
                  color: suggestion.isClear
                      ? context.kColors.ink
                      : context.kColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(KRadius.pill),
                ),
                alignment: Alignment.center,
                child: Icon(
                  resolvedIconKey != null
                      ? iconForCategoryKey(resolvedIconKey)
                      : LucideIcons300.circleHelp,
                  size: KSpace.xl,
                  color: suggestion.isClear
                      ? context.kColors.onInk
                      : context.kColors.ink,
                ),
              ),
              const SizedBox(width: KSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: KSpace.xs,
                      runSpacing: KSpace.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          typeLabel,
                          style: KText.caption.copyWith(
                            color: suggestion.isClear
                                ? context.kColors.ink
                                : context.kColors.textSecondary,
                          ),
                        ),
                        if (suggestion.isClear) ...[
                          ExcludeSemantics(
                            child: Icon(
                              LucideIcons300.sparkles,
                              size: KSpace.md,
                              color: context.kColors.ink,
                            ),
                          ),
                          Text(
                            'Clear',
                            style: KText.caption.copyWith(
                              color: context.kColors.ink,
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      resolvedName,
                      style: KText.sectionTitle.copyWith(
                        color: context.kColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: KSpace.sm),
          Wrap(
            spacing: KSpace.lg,
            runSpacing: KSpace.xs,
            children: [
              _MetricLine(label: 'Confidence', value: confidenceText),
              _MetricLine(label: 'isClear', value: clearText),
            ],
          ),
          const SizedBox(height: KSpace.xs),
          _MetricLine(label: 'Reason', value: suggestion.reason),
          const SizedBox(height: KSpace.xs),
          _MetricLine(
            label: 'Normalised tokens',
            value: tokens.isEmpty ? '(none)' : tokens.join(', '),
          ),
          const SizedBox(height: KSpace.xs),
          _MetricLine(
            label: 'Active ${_kind.name} categories / token hints',
            value: '$sameKindCount / ${_hints.length}',
          ),
        ],
      ),
    );
  }

  Widget _buildContextCard({
    required List<Category> sameKindCategories,
    required List<String> tokens,
  }) {
    return KCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Saved ${_kind.name} categories (${sameKindCategories.length})',
            style: KText.rowTitle.copyWith(color: context.kColors.ink),
          ),
          const SizedBox(height: KSpace.sm),
          if (sameKindCategories.isEmpty)
            Text(
              'None yet — category table starts empty until a saved transaction uses one.',
              style: KText.secondary.copyWith(
                color: context.kColors.textSecondary,
              ),
            )
          else
            Text(
              sameKindCategories.map((c) => c.name).join(' · '),
              style: KText.secondary.copyWith(
                color: context.kColors.textSecondary,
              ),
            ),
          if (tokens.isNotEmpty) ...[
            const SizedBox(height: KSpace.md),
            Text(
              'Matching learned hints (${_hints.length})',
              style: KText.rowTitle.copyWith(color: context.kColors.ink),
            ),
            const SizedBox(height: KSpace.xs),
            if (_hints.isEmpty)
              Text(
                'No learned hints for these tokens yet.',
                style: KText.secondary.copyWith(
                  color: context.kColors.textSecondary,
                ),
              )
            else
              Text(
                _hints.map((h) => '${h.token} -> ${h.hits} hits').join(' · '),
                style: KText.secondary.copyWith(
                  color: context.kColors.textSecondary,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _MetricLine extends StatelessWidget {
  const _MetricLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: KSpace.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          label,
          style: KText.caption.copyWith(color: context.kColors.textSecondary),
        ),
        Text(
          value,
          style: KText.secondary.copyWith(color: context.kColors.ink),
        ),
      ],
    );
  }
}
