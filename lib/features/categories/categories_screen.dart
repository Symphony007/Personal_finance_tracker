import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/navigation_state.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/repositories/category_repository.dart';
import 'package:koshya/domain/category_name.dart';
import 'package:koshya/domain/category_presets.dart';
import 'package:koshya/domain/storage_error.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/features/transactions/category_picker_sheets.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Record count breakdown for a category (including soft-deleted & voided rows).
typedef _CategoryCounts = ({int total, int inactive});

String _recordWord(int count) => count == 1 ? 'record' : 'records';

String _formatCountLabel(_CategoryCounts counts, {bool archived = false}) {
  final parts = <String>[];
  if (archived) parts.add('Archived');
  if (counts.total == 0) {
    parts.add('Unused');
  } else if (counts.inactive > 0) {
    parts.add(
      '${counts.total} ${_recordWord(counts.total)} \u00B7 ${counts.inactive} deleted or voided',
    );
  } else {
    parts.add('${counts.total} ${_recordWord(counts.total)}');
  }
  return parts.join(' \u00B7 ');
}

/// Categories management screen (Phase 4 Step 3, HLD 7.2) in Koshya's v5 flat
/// editorial design with circular monochrome glass icons.
///
/// Spending and income categories are kept strictly separate. Categories start
/// empty (never seeded).
class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  CategoryKind _selectedKind = CategoryKind.expense;

  void _goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(KoshyaTab.more.routePath);
    }
  }

  Future<void> _openManageSheet({
    required Category category,
    required List<Category> sameKindAll,
    required Map<String, _CategoryCounts> countsById,
  }) async {
    KToast.dismissImmediately();
    final message = await showKoshyaSheet<String>(
      context,
      builder: (_) => _CategoryManageSheet(
        categoryRepo: ref.read(categoryRepositoryProvider),
        category: category,
        sameKindAll: sameKindAll,
        countsById: countsById,
      ),
    );
    if (message != null && mounted) {
      KToast.show(context, message: message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final allCats =
        ref.watch(allCategoriesStreamProvider).asData?.value ??
        const <Category>[];
    final allTxs =
        ref.watch(allTransactionsIncludingDeletedProvider).asData?.value ??
        ref.watch(transactionsStreamProvider).asData?.value ??
        const <Transaction>[];

    final countsById = <String, _CategoryCounts>{};
    for (final tx in allTxs) {
      final catId = tx.categoryId;
      if (catId == null) continue;
      final prev = countsById[catId] ?? (total: 0, inactive: 0);
      final isInactive = tx.isDeleted || tx.isVoided;
      countsById[catId] = (
        total: prev.total + 1,
        inactive: prev.inactive + (isInactive ? 1 : 0),
      );
    }

    final sameKindAll = allCats
        .where((c) => c.kind == _selectedKind)
        .toList(growable: false);
    final active = sameKindAll
        .where((c) => !c.isArchived)
        .toList(growable: false);
    final archived = sameKindAll
        .where((c) => c.isArchived)
        .toList(growable: false);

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
          KBackBar(title: 'Categories', onBack: () => _goBack(context)),
          const SizedBox(height: KSpace.lg),
          KSegmentedControl<CategoryKind>(
            options: const [
              KSegmentOption(value: CategoryKind.expense, label: 'Spent'),
              KSegmentOption(value: CategoryKind.income, label: 'Received'),
            ],
            selectedValue: _selectedKind,
            onChanged: (next) => setState(() => _selectedKind = next),
          ),
          if (active.isEmpty && archived.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: KSpace.xxxl),
              child: KEmptyState(
                icon: const KIcon('tag', size: KSpace.xxl),
                title: _selectedKind == CategoryKind.expense
                    ? 'No spending categories yet'
                    : 'No income categories yet',
                message: _selectedKind == CategoryKind.expense
                    ? 'Categories appear as you add expenses.'
                    : 'Categories appear as you add income.',
              ),
            )
          else ...[
            const SizedBox(height: KSpace.xxl),
            if (active.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: KSpace.lg),
                child: Text(
                  'No active categories. Archived ones stay on past records below.',
                  style: KText.secondary.copyWith(color: p.textSecondary),
                ),
              )
            else
              KGlassControlSurface(
                borderRadius: BorderRadius.circular(KRadius.card),
                padding: const EdgeInsets.symmetric(horizontal: KSpace.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < active.length; i++)
                      _CategoryManageRow(
                        category: active[i],
                        counts:
                            countsById[active[i].id] ?? (total: 0, inactive: 0),
                        showDivider: i < active.length - 1,
                        onTap: () => unawaited(
                          _openManageSheet(
                            category: active[i],
                            sameKindAll: sameKindAll,
                            countsById: countsById,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            if (archived.isNotEmpty) ...[
              const SizedBox(height: KSpace.xxl),
              Semantics(
                header: true,
                child: Text(
                  'Archived',
                  style: KText.dateHeader.copyWith(color: p.textSecondary),
                ),
              ),
              const SizedBox(height: KSpace.sm),
              KGlassControlSurface(
                borderRadius: BorderRadius.circular(KRadius.card),
                padding: const EdgeInsets.symmetric(horizontal: KSpace.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < archived.length; i++)
                      _CategoryManageRow(
                        category: archived[i],
                        counts:
                            countsById[archived[i].id] ??
                            (total: 0, inactive: 0),
                        archived: true,
                        showDivider: i < archived.length - 1,
                        onTap: () => unawaited(
                          _openManageSheet(
                            category: archived[i],
                            sameKindAll: sameKindAll,
                            countsById: countsById,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _CategoryManageRow extends StatelessWidget {
  const _CategoryManageRow({
    required this.category,
    required this.counts,
    required this.showDivider,
    required this.onTap,
    this.archived = false,
  });

  final Category category;
  final _CategoryCounts counts;
  final bool showDivider;
  final VoidCallback onTap;
  final bool archived;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final subtitle = _formatCountLabel(counts, archived: archived);
    return Semantics(
      button: true,
      label: '${category.name}, $subtitle',
      excludeSemantics: true,
      child: KInteractiveSurface(
        onTap: onTap,
        minWidth: KSize.touchMin,
        minHeight: KSize.listRowMin,
        borderRadius: BorderRadius.circular(KRadius.input),
        builder: (context, state) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              constraints: const BoxConstraints(minHeight: KSize.listRowMin),
              padding: const EdgeInsets.symmetric(vertical: KSpace.sm),
              decoration: BoxDecoration(
                color: state.pressed ? p.liftPressed : KColors.transparent,
                borderRadius: BorderRadius.circular(KRadius.input),
                border: state.focused
                    ? Border.all(color: p.ink, width: KStroke.focus)
                    : null,
              ),
              child: Row(
                children: [
                  KCategoryTile(
                    size: KSize.txTile,
                    isMuted: archived,
                    iconName: iconNameForCategoryKey(
                      category.iconKey,
                      name: category.name,
                    ),
                  ),
                  const SizedBox(width: KSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          category.name,
                          style: KText.rowTitle.copyWith(
                            color: archived ? p.textSecondary : p.ink,
                          ),
                        ),
                        const SizedBox(height: KSpace.xs),
                        Text(
                          subtitle,
                          style: KText.secondary.copyWith(
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: KSpace.sm),
                  KIcon(
                    'right',
                    size: KGlassMetrics.searchIconSize,
                    color: p.textSecondary,
                  ),
                ],
              ),
            ),
            if (showDivider)
              Padding(
                padding: const EdgeInsets.only(
                  left: KGlassMetrics.hairlineInsetLeft,
                ),
                child: Divider(
                  height: KStroke.thin,
                  thickness: KStroke.thin,
                  color: p.hairline,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CategoryManageSheet extends StatefulWidget {
  const _CategoryManageSheet({
    required this.categoryRepo,
    required this.category,
    required this.sameKindAll,
    required this.countsById,
  });

  final CategoryRepository categoryRepo;
  final Category category;
  final List<Category> sameKindAll;
  final Map<String, _CategoryCounts> countsById;

  @override
  State<_CategoryManageSheet> createState() => _CategoryManageSheetState();
}

class _CategoryManageSheetState extends State<_CategoryManageSheet> {
  late Category _category = widget.category;
  bool _busy = false;
  String? _error;

  List<Category> get _otherSameKind => widget.sameKindAll
      .where((c) => c.id != _category.id)
      .toList(growable: false);

  _CategoryCounts get _counts =>
      widget.countsById[_category.id] ?? (total: 0, inactive: 0);

  Future<void> _changeIcon() async {
    if (_busy) return;
    final currentIcon = iconNameForCategoryKey(
      _category.iconKey,
      name: _category.name,
    );
    final picked = await showCategoryIconPickerSheet(
      context,
      selectedIconKey: currentIcon,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final CategoryActionResult res;
    try {
      res = await widget.categoryRepo.updateCategoryIcon(
        id: _category.id,
        iconKey: picked,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = describeStorageWriteError(
          error,
          fallback: 'Could not update icon. Nothing was changed.',
        );
      });
      return;
    }
    if (!mounted) return;
    if (res is CategoryActionFailure) {
      final failure = res;
      setState(() {
        _busy = false;
        _error = failure.message;
      });
      return;
    }
    Navigator.of(context).pop('Icon updated');
  }

  Future<void> _openRename() async {
    if (_busy) return;
    final outcome = await showKoshyaSheet<_RenameOutcome>(
      context,
      builder: (_) => _RenameCategorySheet(
        categoryRepo: widget.categoryRepo,
        category: _category,
        otherSameKind: _otherSameKind,
      ),
    );
    if (outcome == null || !mounted) return;
    switch (outcome) {
      case _RenamedOutcome(:final updated):
        _category = updated;
        Navigator.of(context).pop('Renamed to ${updated.name}');
      case _RequestMergeOutcome(:final target):
        await _openMerge(initialTarget: target);
    }
  }

  Future<void> _openMerge({Category? initialTarget}) async {
    if (_busy || _otherSameKind.isEmpty) return;
    final message = await showKoshyaSheet<String>(
      context,
      builder: (_) => _MergeCategorySheet(
        categoryRepo: widget.categoryRepo,
        source: _category,
        sourceCounts: _counts,
        candidates: _otherSameKind,
        initialTarget: initialTarget,
      ),
    );
    if (message != null && mounted) {
      Navigator.of(context).pop(message);
    }
  }

  Future<void> _toggleArchive() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final wasArchived = _category.isArchived;
    final CategoryActionResult res;
    try {
      res = wasArchived
          ? await widget.categoryRepo.unarchiveCategory(_category.id)
          : await widget.categoryRepo.archiveCategory(_category.id);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = describeStorageWriteError(
          error,
          fallback: wasArchived
              ? 'Could not restore category. Nothing was changed.'
              : 'Could not archive category. Nothing was changed.',
        );
      });
      return;
    }
    if (!mounted) return;
    if (res is CategoryActionFailure) {
      final failure = res;
      setState(() {
        _busy = false;
        _error = failure.message;
      });
      return;
    }
    Navigator.of(context).pop(
      wasArchived ? 'Restored ${_category.name}' : 'Archived ${_category.name}',
    );
  }

  Future<void> _openDelete() async {
    if (_busy) return;
    final int exactCount;
    try {
      exactCount = await widget.categoryRepo.countAllTransactions(_category.id);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = describeStorageWriteError(
          error,
          fallback: 'Could not check record count for this category.',
        );
      });
      return;
    }
    if (!mounted) return;
    final message = await showKoshyaSheet<String>(
      context,
      builder: (_) => _DeleteCategorySheet(
        categoryRepo: widget.categoryRepo,
        category: _category,
        totalCount: exactCount,
        inactiveCount: _counts.inactive,
        otherSameKind: _otherSameKind,
      ),
    );
    if (message != null && mounted) {
      Navigator.of(context).pop(message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final kindLabel = _category.kind == CategoryKind.expense
        ? 'Spending category'
        : 'Income category';
    final hasOthers = _otherSameKind.isNotEmpty;
    final iconName = iconNameForCategoryKey(
      _category.iconKey,
      name: _category.name,
    );

    return KSheet(
      onClose: () {
        if (!_busy) Navigator.of(context).pop();
      },
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            KSpace.xl,
            KSpace.xs,
            KSpace.xl,
            KSpace.xxl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  KCategoryTile(
                    size: KSize.txTile,
                    iconName: iconName,
                    isMuted: _category.isArchived,
                  ),
                  const SizedBox(width: KSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            _category.name,
                            style: KText.sectionTitle.copyWith(color: p.ink),
                          ),
                        ),
                        Text(
                          '$kindLabel \u00B7 ${_formatCountLabel(_counts, archived: _category.isArchived)}',
                          style: KText.secondary.copyWith(
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: KSpace.md),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!,
                    style: KText.secondary.copyWith(color: p.destructive),
                  ),
                ),
              ],
              const SizedBox(height: KSpace.xl),
              KButton(
                label: 'Rename',
                variant: KButtonVariant.secondary,
                leadingIcon: const KIcon('pencil', size: KSpace.lg),
                fullWidth: true,
                onPressed: _busy ? null : () => unawaited(_openRename()),
              ),
              const SizedBox(height: KSpace.sm),
              KButton(
                label: 'Change icon',
                variant: KButtonVariant.secondary,
                fullWidth: true,
                onPressed: _busy ? null : () => unawaited(_changeIcon()),
              ),
              const SizedBox(height: KSpace.sm),
              KButton(
                label: 'Merge into another',
                variant: KButtonVariant.secondary,
                leadingIcon: const KIcon('swap', size: KSpace.lg),
                fullWidth: true,
                disabledReason: hasOthers
                    ? null
                    : 'Create another category of this kind first.',
                onPressed: (_busy || !hasOthers)
                    ? null
                    : () => unawaited(_openMerge()),
              ),
              const SizedBox(height: KSpace.sm),
              KButton(
                label: _category.isArchived
                    ? 'Restore category'
                    : 'Archive category',
                variant: _category.isArchived
                    ? KButtonVariant.primary
                    : KButtonVariant.secondary,
                fullWidth: true,
                onPressed: _busy ? null : () => unawaited(_toggleArchive()),
              ),
              const SizedBox(height: KSpace.xs),
              Text(
                _category.isArchived
                    ? 'Brings this category back to quick chips.'
                    : 'Hides from quick chips. Past records stay intact.',
                style: KText.caption.copyWith(color: p.textSecondary),
              ),
              const SizedBox(height: KSpace.xl),
              KButton(
                label: 'Delete category',
                variant: KButtonVariant.destructive,
                leadingIcon: const KIcon('trash', size: KSpace.lg),
                fullWidth: true,
                onPressed: _busy ? null : () => unawaited(_openDelete()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

sealed class _RenameOutcome {
  const _RenameOutcome();
}

final class _RenamedOutcome extends _RenameOutcome {
  const _RenamedOutcome(this.updated);

  final Category updated;
}

final class _RequestMergeOutcome extends _RenameOutcome {
  const _RequestMergeOutcome(this.target);

  final Category target;
}

class _RenameCategorySheet extends StatefulWidget {
  const _RenameCategorySheet({
    required this.categoryRepo,
    required this.category,
    required this.otherSameKind,
  });

  final CategoryRepository categoryRepo;
  final Category category;
  final List<Category> otherSameKind;

  @override
  State<_RenameCategorySheet> createState() => _RenameCategorySheetState();
}

class _RenameCategorySheetState extends State<_RenameCategorySheet> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.category.name,
  );
  bool _busy = false;
  String? _error;
  Category? _exactConflict;
  Category? _aliasMatch;

  @override
  void initState() {
    super.initState();
    _checkMatches(widget.category.name);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _checkMatches(String raw) {
    final exact = findExactCategoryByNameKey(
      rawName: raw,
      kind: widget.category.kind,
      categories: widget.otherSameKind,
      excludeCategoryId: widget.category.id,
    );
    final dup = findDuplicateCategoryForName(
      rawName: raw,
      kind: widget.category.kind,
      categories: widget.otherSameKind,
      includeArchived: true,
      excludeCategoryId: widget.category.id,
    );
    _exactConflict = exact;
    _aliasMatch = (dup != null && dup.id != exact?.id) ? dup : null;
  }

  Future<void> _save() async {
    if (_busy || _exactConflict != null) return;
    final trimmed = _controller.text.trim();
    if (trimmed.isEmpty || normalizeCategoryNameKey(trimmed).isEmpty) {
      setState(() => _error = 'Enter a category name.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final CategoryActionResult res;
    try {
      res = await widget.categoryRepo.renameCategory(
        id: widget.category.id,
        newName: trimmed,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = describeStorageWriteError(
          error,
          fallback: 'Could not rename category. Your name is still here.',
        );
      });
      return;
    }
    if (!mounted) return;
    if (res is CategoryActionFailure) {
      final failure = res;
      setState(() {
        _busy = false;
        _error = failure.message;
        if (failure.kind == CategoryErrorKind.duplicateName &&
            failure.conflictingCategory != null) {
          _exactConflict = failure.conflictingCategory;
        }
      });
      return;
    }
    final updated = (res as CategoryActionSuccess).category!;
    Navigator.of(context).pop(_RenamedOutcome(updated));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final viewInsets = MediaQuery.viewInsetsOf(context).bottom;
    final exact = _exactConflict;
    final alias = _aliasMatch;
    final mergeOffer = exact ?? alias;

    return KSheet(
      onClose: () {
        if (!_busy) Navigator.of(context).pop();
      },
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            KSpace.xl,
            KSpace.xs,
            KSpace.xl,
            KSpace.xxl + viewInsets,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Rename category',
                  style: KText.sectionTitle.copyWith(color: p.ink),
                ),
              ),
              const SizedBox(height: KSpace.xs),
              Text(
                'Renaming keeps its current icon and past records.',
                style: KText.secondary.copyWith(color: p.textSecondary),
              ),
              const SizedBox(height: KSpace.lg),
              KTextField(
                label: 'Category name',
                controller: _controller,
                enabled: !_busy,
                errorText: _error,
                maxLength: 40,
                textInputAction: TextInputAction.done,
                onChanged: (value) {
                  setState(() {
                    _error = null;
                    _checkMatches(value);
                  });
                },
                onSubmitted: (_) => unawaited(_save()),
              ),
              if (exact != null) ...[
                const SizedBox(height: KSpace.sm),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    "'${exact.name}'${exact.isArchived ? ' (archived)' : ''} already exists for this kind.",
                    style: KText.secondary.copyWith(color: p.textSecondary),
                  ),
                ),
              ] else if (alias != null) ...[
                const SizedBox(height: KSpace.sm),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    "Similar to '${alias.name}'${alias.isArchived ? ' (archived)' : ''}. You can merge them instead.",
                    style: KText.secondary.copyWith(color: p.textSecondary),
                  ),
                ),
              ],
              const SizedBox(height: KSpace.lg),
              if (mergeOffer != null) ...[
                KButton(
                  label: "Merge into '${mergeOffer.name}'",
                  variant: exact != null
                      ? KButtonVariant.primary
                      : KButtonVariant.secondary,
                  fullWidth: true,
                  onPressed: _busy
                      ? null
                      : () =>
                            Navigator.of(context)
                                .pop(_RequestMergeOutcome(mergeOffer)),
                ),
                const SizedBox(height: KSpace.sm),
              ],
              KButton(
                label: _busy ? 'Saving...' : 'Save name',
                variant: exact != null
                    ? KButtonVariant.secondary
                    : KButtonVariant.primary,
                fullWidth: true,
                disabledReason: exact != null
                    ? 'Name already exists. Merge or choose another name.'
                    : null,
                onPressed: (_busy || exact != null)
                    ? null
                    : () => unawaited(_save()),
              ),
              const SizedBox(height: KSpace.sm),
              KButton(
                label: 'Cancel',
                variant: KButtonVariant.ghost,
                fullWidth: true,
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MergeCategorySheet extends StatefulWidget {
  const _MergeCategorySheet({
    required this.categoryRepo,
    required this.source,
    required this.sourceCounts,
    required this.candidates,
    this.initialTarget,
  });

  final CategoryRepository categoryRepo;
  final Category source;
  final _CategoryCounts sourceCounts;
  final List<Category> candidates;
  final Category? initialTarget;

  @override
  State<_MergeCategorySheet> createState() => _MergeCategorySheetState();
}

class _MergeCategorySheetState extends State<_MergeCategorySheet> {
  late Category? _target = widget.initialTarget;
  bool _busy = false;
  String? _error;

  int? _exactMoveCount;

  @override
  void initState() {
    super.initState();
    _loadExactCount();
  }

  Future<void> _loadExactCount() async {
    try {
      final count = await widget.categoryRepo.countAllTransactions(
        widget.source.id,
      );
      if (mounted) {
        setState(() => _exactMoveCount = count);
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = describeStorageWriteError(
            error,
            fallback: 'Could not check record count for this category.',
          );
        });
      }
    }
  }

  Future<void> _confirmMerge() async {
    final target = _target;
    if (_busy || target == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final CategoryActionResult res;
    try {
      res = await widget.categoryRepo.mergeCategories(
        sourceId: widget.source.id,
        targetId: target.id,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = describeStorageWriteError(
          error,
          fallback: 'Could not merge categories. Nothing was changed.',
        );
      });
      return;
    }
    if (!mounted) return;
    if (res is CategoryActionFailure) {
      final failure = res;
      setState(() {
        _busy = false;
        _error = failure.message;
      });
      return;
    }
    final moved = (res as CategoryActionSuccess).movedCount;
    Navigator.of(context).pop(
      moved == 0
          ? 'Merged into ${target.name}'
          : 'Merged into ${target.name} ($moved moved)',
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final target = _target;
    final moveCount = _exactMoveCount ?? widget.sourceCounts.total;
    final sorted = [
      ...widget.candidates.where((c) => !c.isArchived),
      ...widget.candidates.where((c) => c.isArchived),
    ];

    return KSheet(
      onClose: () {
        if (!_busy) Navigator.of(context).pop();
      },
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            KSpace.xl,
            KSpace.xs,
            KSpace.xl,
            KSpace.xxl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  target == null
                      ? "Merge '${widget.source.name}' into..."
                      : 'Confirm merge',
                  style: KText.sectionTitle.copyWith(color: p.ink),
                ),
              ),
              const SizedBox(height: KSpace.sm),
              if (target == null) ...[
                Text(
                  'Choose a category of the same kind. All $moveCount ${_recordWord(moveCount)} will move.',
                  style: KText.secondary.copyWith(color: p.textSecondary),
                ),
                const SizedBox(height: KSpace.md),
                for (var i = 0; i < sorted.length; i++)
                  _DestinationCategoryRow(
                    title: sorted[i].name,
                    subtitle: sorted[i].isArchived ? 'Archived' : null,
                    iconName: iconNameForCategoryKey(
                      sorted[i].iconKey,
                      name: sorted[i].name,
                    ),
                    isMuted: sorted[i].isArchived,
                    selected: false,
                    showDivider: i < sorted.length - 1,
                    onTap: () => setState(() => _target = sorted[i]),
                  ),
                const SizedBox(height: KSpace.lg),
                KButton(
                  label: 'Cancel',
                  variant: KButtonVariant.secondary,
                  fullWidth: true,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ] else ...[
                Text(
                  "Move $moveCount ${_recordWord(moveCount)} from '${widget.source.name}' into '${target.name}'${target.isArchived ? ' (archived)' : ''}?",
                  style: KText.body.copyWith(color: p.ink),
                ),
                const SizedBox(height: KSpace.xs),
                Text(
                  widget.sourceCounts.inactive > 0
                      ? "Includes ${widget.sourceCounts.inactive} deleted or voided ${_recordWord(widget.sourceCounts.inactive)}. '${widget.source.name}' will be removed."
                      : "'${widget.source.name}' will be removed.",
                  style: KText.secondary.copyWith(color: p.textSecondary),
                ),
                if (_error != null) ...[
                  const SizedBox(height: KSpace.sm),
                  Text(
                    _error!,
                    style: KText.secondary.copyWith(color: p.destructive),
                  ),
                ],
                const SizedBox(height: KSpace.xl),
                KButton(
                  label: _busy ? 'Merging...' : 'Merge categories',
                  variant: KButtonVariant.primary,
                  fullWidth: true,
                  onPressed: _busy ? null : () => unawaited(_confirmMerge()),
                ),
                const SizedBox(height: KSpace.sm),
                KButton(
                  label: 'Cancel',
                  variant: KButtonVariant.secondary,
                  fullWidth: true,
                  onPressed: _busy ? null : () => Navigator.of(context).pop(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DeleteCategorySheet extends StatefulWidget {
  const _DeleteCategorySheet({
    required this.categoryRepo,
    required this.category,
    required this.totalCount,
    required this.inactiveCount,
    required this.otherSameKind,
  });

  final CategoryRepository categoryRepo;
  final Category category;
  final int totalCount;
  final int inactiveCount;
  final List<Category> otherSameKind;

  @override
  State<_DeleteCategorySheet> createState() => _DeleteCategorySheetState();
}

class _DeleteCategorySheetState extends State<_DeleteCategorySheet> {
  /// `null` means `"Needs category"`.
  String? _moveToCategoryId;
  bool _busy = false;
  String? _error;

  Future<void> _confirmDelete() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final CategoryActionResult res;
    try {
      res = await widget.categoryRepo.deleteCategory(
        id: widget.category.id,
        moveToCategoryId: widget.totalCount == 0 ? null : _moveToCategoryId,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = describeStorageWriteError(
          error,
          fallback: 'Could not delete category. Nothing was changed.',
        );
      });
      return;
    }
    if (!mounted) return;
    if (res is CategoryActionFailure) {
      final failure = res;
      setState(() {
        _busy = false;
        _error = failure.message;
      });
      return;
    }
    Navigator.of(context).pop('Deleted ${widget.category.name}');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final hasRecords = widget.totalCount > 0;
    final sorted = [
      ...widget.otherSameKind.where((c) => !c.isArchived),
      ...widget.otherSameKind.where((c) => c.isArchived),
    ];

    return KSheet(
      onClose: () {
        if (!_busy) Navigator.of(context).pop();
      },
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            KSpace.xl,
            KSpace.xs,
            KSpace.xl,
            KSpace.xxl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  hasRecords
                      ? "Delete '${widget.category.name}'?"
                      : "Delete unused '${widget.category.name}'?",
                  style: KText.sectionTitle.copyWith(color: p.ink),
                ),
              ),
              const SizedBox(height: KSpace.sm),
              if (!hasRecords)
                Text(
                  'No records use this category.',
                  style: KText.secondary.copyWith(color: p.textSecondary),
                )
              else ...[
                Text(
                  widget.inactiveCount > 0
                      ? '${widget.totalCount} ${_recordWord(widget.totalCount)} use this category (including ${widget.inactiveCount} deleted or voided). Choose where they go:'
                      : '${widget.totalCount} ${_recordWord(widget.totalCount)} use this category. Choose where they go:',
                  style: KText.secondary.copyWith(color: p.textSecondary),
                ),
                const SizedBox(height: KSpace.md),
                _DestinationCategoryRow(
                  title: 'Needs category',
                  subtitle: 'Leave uncategorised',
                  iconName: 'needs_category',
                  isMuted: true,
                  selected: _moveToCategoryId == null,
                  showDivider: sorted.isNotEmpty,
                  onTap: () => setState(() => _moveToCategoryId = null),
                ),
                for (var i = 0; i < sorted.length; i++)
                  _DestinationCategoryRow(
                    title: sorted[i].name,
                    subtitle: sorted[i].isArchived ? 'Archived' : null,
                    iconName: iconNameForCategoryKey(
                      sorted[i].iconKey,
                      name: sorted[i].name,
                    ),
                    isMuted: sorted[i].isArchived,
                    selected: _moveToCategoryId == sorted[i].id,
                    showDivider: i < sorted.length - 1,
                    onTap: () =>
                        setState(() => _moveToCategoryId = sorted[i].id),
                  ),
              ],
              if (_error != null) ...[
                const SizedBox(height: KSpace.sm),
                Text(
                  _error!,
                  style: KText.secondary.copyWith(color: p.destructive),
                ),
              ],
              const SizedBox(height: KSpace.xl),
              KButton(
                label: _busy
                    ? 'Deleting...'
                    : (hasRecords ? 'Move and delete' : 'Delete'),
                variant: KButtonVariant.destructive,
                fullWidth: true,
                onPressed: _busy ? null : () => unawaited(_confirmDelete()),
              ),
              const SizedBox(height: KSpace.sm),
              KButton(
                label: 'Cancel',
                variant: KButtonVariant.secondary,
                fullWidth: true,
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DestinationCategoryRow extends StatelessWidget {
  const _DestinationCategoryRow({
    required this.title,
    this.subtitle,
    required this.iconName,
    required this.isMuted,
    required this.selected,
    required this.showDivider,
    required this.onTap,
  });

  final String title;
  final String? subtitle;
  final String iconName;
  final bool isMuted;
  final bool selected;
  final bool showDivider;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final label = subtitle == null ? title : '$title, $subtitle';
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: KInteractiveSurface(
        onTap: onTap,
        minWidth: KSize.touchMin,
        minHeight: KSize.input,
        builder: (context, state) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              constraints: const BoxConstraints(minHeight: KSize.input),
              padding: const EdgeInsets.symmetric(vertical: KSpace.sm),
              decoration: BoxDecoration(
                color: state.pressed ? p.surfaceMuted : KColors.transparent,
                border: state.focused
                    ? Border.all(color: p.ink, width: KStroke.focus)
                    : null,
              ),
              child: Row(
                children: [
                  KCategoryTile(
                    iconName: iconName,
                    size: KSize.iconCircle,
                    isMuted: isMuted,
                    selected: selected,
                  ),
                  const SizedBox(width: KSpace.md),
                  Expanded(
                    child: subtitle == null
                        ? Text(title, style: KText.input.copyWith(color: p.ink))
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                title,
                                style: KText.input.copyWith(color: p.ink),
                              ),
                              Text(
                                subtitle!,
                                style: KText.secondary.copyWith(
                                  color: p.textSecondary,
                                ),
                              ),
                            ],
                          ),
                  ),
                  if (selected) ...[
                    const SizedBox(width: KSpace.sm),
                    KIcon('check', size: KSpace.xl, color: p.ink),
                  ],
                ],
              ),
            ),
            if (showDivider)
              Divider(
                height: KStroke.thin,
                thickness: KStroke.thin,
                color: p.hairline,
              ),
          ],
        ),
      ),
    );
  }
}
