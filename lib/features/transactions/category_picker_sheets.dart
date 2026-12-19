import 'package:koshya/domain/category_name.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/suggester/suggester.dart';
import 'package:koshya/features/transactions/add_transaction_logic.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

/// Choice returned by [showAllCategoriesPickerSheet].
sealed class AllCategoryPickerChoice {
  const AllCategoryPickerChoice();
}

final class PickerAllCategoriesChoice extends AllCategoryPickerChoice {
  const PickerAllCategoriesChoice();
}

final class PickerNoneChoice extends AllCategoryPickerChoice {
  const PickerNoneChoice();
}

final class PickerCategoryChoice extends AllCategoryPickerChoice {
  const PickerCategoryChoice(this.category);

  final Category category;
}

/// Opens a small modal bottom sheet to create a pending new category name or
/// edit a suggested new category name.
///
/// Validates non-empty after trim and checks for duplicates/aliases using
/// [AddTransactionLogic.findMatchingCategoryForName] (via [CategorySuggester]).
/// Does NOT write anything to the database.
Future<String?> showCategoryNameSheet(
  BuildContext context, {
  required String title,
  String? initialName,
  required CategoryKind kind,
  required List<Category> existingCategories,
  required CategorySuggester? suggester,
}) {
  final reduceMotion = MediaQuery.disableAnimationsOf(context);
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: KColors.transparent,
    barrierColor: context.kColors.scrim,
    elevation: 0,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(KRadius.sheet)),
    ),
    sheetAnimationStyle: AnimationStyle(
      duration: reduceMotion ? KMotion.reduceMotion : KMotion.sheetIn,
      reverseDuration: reduceMotion ? KMotion.reduceMotion : KMotion.sheetOut,
      curve: reduceMotion ? Curves.linear : KMotion.apple,
      reverseCurve: reduceMotion ? Curves.linear : KMotion.exit,
    ),
    builder: (_) => _CategoryNameSheetBody(
      title: title,
      initialName: initialName ?? '',
      kind: kind,
      existingCategories: existingCategories,
      suggester: suggester,
    ),
  );
}

class _CategoryNameSheetBody extends StatefulWidget {
  const _CategoryNameSheetBody({
    required this.title,
    required this.initialName,
    required this.kind,
    required this.existingCategories,
    required this.suggester,
  });

  final String title;
  final String initialName;
  final CategoryKind kind;
  final List<Category> existingCategories;
  final CategorySuggester? suggester;

  @override
  State<_CategoryNameSheetBody> createState() => _CategoryNameSheetBodyState();
}

class _CategoryNameSheetBodyState extends State<_CategoryNameSheetBody> {
  late final TextEditingController _controller;
  String? _errorText;
  Category? _duplicateMatch;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
    _updateDuplicateMatch(widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _updateDuplicateMatch(String raw) {
    _duplicateMatch = AddTransactionLogic.findMatchingCategoryForName(
      rawName: raw,
      kind: widget.kind,
      categories: widget.existingCategories,
      suggester: widget.suggester,
    );
  }

  void _submit() {
    final trimmed = _controller.text.trim();
    if (trimmed.isEmpty || normalizeCategoryNameKey(trimmed).isEmpty) {
      setState(() => _errorText = 'Enter a category name.');
      return;
    }
    Navigator.of(context).pop(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final duplicate = _duplicateMatch;

    return KGlass(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(KRadius.sheet),
      ),
      solidFallbackColor: context.kColors.surface,
      fillTop: context.kColors.glassSheetFillTop,
      fillBottom: context.kColors.glassSheetFillBottom,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            KSpace.xl,
            KSpace.md,
            KSpace.xl,
            KSpace.xl + keyboardInset,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _PickerDragHandle(),
              const SizedBox(height: KSpace.md),
              Semantics(
                header: true,
                child: Text(
                  widget.title,
                  style: KText.sectionTitle.copyWith(
                    color: context.kColors.ink,
                  ),
                ),
              ),
              const SizedBox(height: KSpace.md),
              KTextField(
                label: 'Category name',
                hintText: widget.kind == CategoryKind.expense
                    ? 'For example Food & Dining'
                    : 'For example Salary',
                controller: _controller,
                errorText: _errorText,
                maxLength: 40,
                textInputAction: TextInputAction.done,
                onChanged: (value) {
                  setState(() {
                    _errorText = null;
                    _updateDuplicateMatch(value);
                  });
                },
                onSubmitted: (_) => _submit(),
              ),
              if (duplicate != null) ...[
                const SizedBox(height: KSpace.sm),
                Semantics(
                  liveRegion: true,
                  child: Row(
                    children: [
                      ExcludeSemantics(
                        child: Icon(
                          LucideIcons300.info,
                          size: KSpace.lg,
                          color: context.kColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: KSpace.xs),
                      Expanded(
                        child: Text(
                          "Using existing '${duplicate.name}'",
                          style: KText.secondary.copyWith(
                            color: context.kColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: KSpace.lg),
              KButton(
                label: duplicate != null ? 'Use existing' : 'Use category',
                variant: KButtonVariant.primary,
                fullWidth: true,
                onPressed: _submit,
              ),
              const SizedBox(height: KSpace.sm),
              KButton(
                label: 'Cancel',
                variant: KButtonVariant.secondary,
                fullWidth: true,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens a searchable modal bottom sheet listing all non-archived categories of
/// [kind] (or both kinds when [kind] is `null`), plus a `"Needs category"`
/// option and optional `"All categories"` option.
Future<AllCategoryPickerChoice?> showAllCategoriesPickerSheet(
  BuildContext context, {
  required List<Category> categories,
  required String? selectedCategoryId,
  required CategoryKind? kind,
  bool includeAllCategoriesOption = false,
  bool allCategoriesSelected = false,
  String noneLabel = 'None (Needs category)',
}) {
  final reduceMotion = MediaQuery.disableAnimationsOf(context);
  return showModalBottomSheet<AllCategoryPickerChoice>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: KColors.transparent,
    barrierColor: context.kColors.scrim,
    elevation: 0,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(KRadius.sheet)),
    ),
    sheetAnimationStyle: AnimationStyle(
      duration: reduceMotion ? KMotion.reduceMotion : KMotion.sheetIn,
      reverseDuration: reduceMotion ? KMotion.reduceMotion : KMotion.sheetOut,
      curve: reduceMotion ? Curves.linear : KMotion.apple,
      reverseCurve: reduceMotion ? Curves.linear : KMotion.exit,
    ),
    builder: (_) => _AllCategoriesSheetBody(
      categories: categories,
      selectedCategoryId: selectedCategoryId,
      kind: kind,
      includeAllCategoriesOption: includeAllCategoriesOption,
      allCategoriesSelected: allCategoriesSelected,
      noneLabel: noneLabel,
    ),
  );
}

class _AllCategoriesSheetBody extends StatefulWidget {
  const _AllCategoriesSheetBody({
    required this.categories,
    required this.selectedCategoryId,
    required this.kind,
    required this.includeAllCategoriesOption,
    required this.allCategoriesSelected,
    required this.noneLabel,
  });

  final List<Category> categories;
  final String? selectedCategoryId;
  final CategoryKind? kind;
  final bool includeAllCategoriesOption;
  final bool allCategoriesSelected;
  final String noneLabel;

  @override
  State<_AllCategoriesSheetBody> createState() =>
      _AllCategoriesSheetBodyState();
}

class _AllCategoriesSheetBodyState extends State<_AllCategoriesSheetBody> {
  final TextEditingController _searchController = TextEditingController();
  String _search = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final keyboardInset = media.viewInsets.bottom;
    final maxHeight = media.size.height * 0.85;
    final needle = normalizeCategoryNameKey(_search);

    final filtered = widget.categories
        .where((c) {
          if (c.isArchived) return false;
          if (widget.kind != null && c.kind != widget.kind) return false;
          if (needle.isEmpty) return true;
          return c.nameKey.contains(needle) ||
              c.name.toLowerCase().contains(_search.trim().toLowerCase());
        })
        .toList(growable: false);
    final noneSelected =
        widget.selectedCategoryId == null && !widget.allCategoriesSelected;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: KGlass(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(KRadius.sheet),
        ),
        solidFallbackColor: context.kColors.surface,
        fillTop: context.kColors.glassSheetFillTop,
        fillBottom: context.kColors.glassSheetFillBottom,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              KSpace.xl,
              KSpace.md,
              KSpace.xl,
              KSpace.lg + keyboardInset,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _PickerDragHandle(),
                const SizedBox(height: KSpace.md),
                Semantics(
                  header: true,
                  child: Text(
                    'Choose category',
                    style: KText.sectionTitle.copyWith(
                      color: context.kColors.ink,
                    ),
                  ),
                ),
                const SizedBox(height: KSpace.md),
                KTextField(
                  label: 'Search categories',
                  hintText: 'Type a category name',
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  prefixIcon: const ExcludeSemantics(
                    child: Icon(LucideIcons300.search, size: KSpace.lg),
                  ),
                  onChanged: (value) => setState(() => _search = value),
                ),
                const SizedBox(height: KSpace.md),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      if (widget.includeAllCategoriesOption)
                        KListRow(
                          title: 'All categories',
                          leadingIcon: const Icon(LucideIcons300.layers),
                          trailingBadge: widget.allCategoriesSelected
                              ? 'Selected'
                              : null,
                          showDivider: true,
                          onTap: () =>
                              Navigator.of(context)
                                  .pop(const PickerAllCategoriesChoice()),
                        ),
                      KListRow(
                        title: widget.noneLabel,
                        leadingIcon: const Icon(LucideIcons300.circleHelp),
                        trailingBadge: noneSelected ? 'Selected' : null,
                        showDivider: filtered.isNotEmpty,
                        onTap: () =>
                            Navigator.of(context).pop(const PickerNoneChoice()),
                      ),
                      for (var i = 0; i < filtered.length; i++)
                        KListRow(
                          title: filtered[i].name,
                          categoryId: filtered[i].id,
                          subtitle: widget.kind == null
                              ? (filtered[i].kind == CategoryKind.expense
                                    ? 'Spent'
                                    : 'Received')
                              : null,
                          leadingIcon: Icon(
                            iconForCategoryKey(filtered[i].iconKey),
                          ),
                          trailingBadge:
                              widget.selectedCategoryId == filtered[i].id
                              ? 'Selected'
                              : null,
                          showDivider: i < filtered.length - 1,
                          onTap: () =>
                              Navigator.of(context)
                                  .pop(PickerCategoryChoice(filtered[i])),
                        ),
                      if (filtered.isEmpty && needle.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: KSpace.lg,
                          ),
                          child: Text(
                            'No matching categories found.',
                            style: KText.secondary.copyWith(
                              color: context.kColors.textSecondary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PickerDragHandle extends StatelessWidget {
  const _PickerDragHandle();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Center(
        child: Container(
          width: KSize.handleWidth,
          height: KSize.handleHeight,
          decoration: BoxDecoration(
            color: context.kColors.silver,
            borderRadius: BorderRadius.circular(KRadius.pill),
          ),
        ),
      ),
    );
  }
}
