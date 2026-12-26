import 'dart:async';
import 'dart:math' as math;

import 'package:koshya/domain/category_name.dart';
import 'package:koshya/domain/category_presets.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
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

/// Choice representing one of the 15 ready-made **Spent** categories (created
/// only when the transaction is saved).
final class PickerPresetChoice extends AllCategoryPickerChoice {
  const PickerPresetChoice(this.preset);

  final CategoryPreset preset;
}

/// Result returned when the user enters a new category name and icon.
class NewCategoryFormResult {
  const NewCategoryFormResult({required this.name, required this.iconKey});

  final String name;
  final String iconKey;
}

String _humanizeIconKey(String key) {
  return key
      .split('_')
      .map(
        (part) => part.isEmpty
            ? part
            : '${part[0].toUpperCase()}${part.substring(1)}',
      )
      .join(' ');
}

/// Opens a modal sheet letting the user pick a category icon: the 15 custom
/// monochrome icons appear first, followed by the existing design icons.
Future<String?> showCategoryIconPickerSheet(
  BuildContext context, {
  required String selectedIconKey,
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
    builder: (_) => _IconPickerSheetBody(selectedIconKey: selectedIconKey),
  );
}

class _IconPickerSheetBody extends StatelessWidget {
  const _IconPickerSheetBody({required this.selectedIconKey});

  final String selectedIconKey;

  Widget _buildGrid(BuildContext context, List<String> keys) {
    return Wrap(
      spacing: KSpace.sm,
      runSpacing: KSpace.sm,
      children: [
        for (final key in keys)
          Semantics(
            button: true,
            selected: key == selectedIconKey,
            label: _humanizeIconKey(key),
            excludeSemantics: true,
            child: KInteractiveSurface(
              onTap: () => Navigator.of(context).pop(key),
              minWidth: KSize.touchMin,
              minHeight: KSize.touchMin,
              borderRadius: BorderRadius.circular(KRadius.pill),
              builder: (context, state) {
                final isSelected = key == selectedIconKey;
                return Opacity(
                  opacity: state.pressed ? 0.72 : 1.0,
                  child: KCategoryTile(
                    iconName: key,
                    size: KSize.touchMin,
                    selected: isSelected || state.focused,
                    showCheckBadge: isSelected,
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final media = MediaQuery.of(context);
    final bottomPad = math.max(
      KGlassMetrics.bottomHomePad,
      media.viewPadding.bottom + KSpace.md,
    );
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: media.size.height * 0.78),
      child: KGlass(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(KRadius.sheet),
        ),
        solidFallbackColor: p.surface,
        fillTop: p.glassSheetFillTop,
        fillBottom: p.glassSheetFillBottom,
        child: SafeArea(
          top: false,
          bottom: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(KSpace.xl, 0, KSpace.xl, bottomPad),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _PickerDragHandle(),
                Semantics(
                  header: true,
                  child: Text(
                    'Choose icon',
                    style: KText.sectionTitle.copyWith(color: p.ink),
                  ),
                ),
                const SizedBox(height: KSpace.lg),
                Text(
                  'Category icons',
                  style: KText.dateHeader.copyWith(color: p.textSecondary),
                ),
                const SizedBox(height: KSpace.sm),
                _buildGrid(context, kCustomCategoryIconKeys),
                const SizedBox(height: KSpace.xl),
                Text(
                  'More icons',
                  style: KText.dateHeader.copyWith(color: p.textSecondary),
                ),
                const SizedBox(height: KSpace.sm),
                _buildGrid(context, kDesignCategoryIconKeys),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens a small modal bottom sheet to create a pending new category name and
/// optional icon (defaults to `'tag'`).
///
/// Validates non-empty after trim and checks for duplicates/aliases using
/// [findDuplicateCategoryForName]. Does NOT write anything to the database.
Future<NewCategoryFormResult?> showCategoryNameSheet(
  BuildContext context, {
  required String title,
  String? initialName,
  String initialIconKey = kDefaultCustomCategoryIconKey,
  required CategoryKind kind,
  required List<Category> existingCategories,
}) {
  final reduceMotion = MediaQuery.disableAnimationsOf(context);
  return showModalBottomSheet<NewCategoryFormResult>(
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
      initialIconKey: initialIconKey,
      kind: kind,
      existingCategories: existingCategories,
    ),
  );
}

class _CategoryNameSheetBody extends StatefulWidget {
  const _CategoryNameSheetBody({
    required this.title,
    required this.initialName,
    required this.initialIconKey,
    required this.kind,
    required this.existingCategories,
  });

  final String title;
  final String initialName;
  final String initialIconKey;
  final CategoryKind kind;
  final List<Category> existingCategories;

  @override
  State<_CategoryNameSheetBody> createState() => _CategoryNameSheetBodyState();
}

class _CategoryNameSheetBodyState extends State<_CategoryNameSheetBody> {
  late final TextEditingController _controller;
  late String _iconKey = widget.initialIconKey;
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
    _duplicateMatch = findDuplicateCategoryForName(
      rawName: raw,
      kind: widget.kind,
      categories: widget.existingCategories,
      includeArchived: true,
    );
  }

  Future<void> _pickIcon() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final picked = await showCategoryIconPickerSheet(
      context,
      selectedIconKey: _iconKey,
    );
    if (picked != null && mounted) {
      setState(() => _iconKey = picked);
    }
  }

  void _submit() {
    final trimmed = _controller.text.trim();
    if (trimmed.isEmpty || normalizeCategoryNameKey(trimmed).isEmpty) {
      setState(() => _errorText = 'Enter a category name.');
      return;
    }
    Navigator.of(context)
        .pop(NewCategoryFormResult(name: trimmed, iconKey: _iconKey));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final duplicate = _duplicateMatch;

    return KGlass(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(KRadius.sheet),
      ),
      solidFallbackColor: p.surface,
      fillTop: p.glassSheetFillTop,
      fillBottom: p.glassSheetFillBottom,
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
                  style: KText.sectionTitle.copyWith(color: p.ink),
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
              if (duplicate == null) ...[
                const SizedBox(height: KSpace.md),
                Semantics(
                  button: true,
                  label: 'Change icon, current ${_humanizeIconKey(_iconKey)}',
                  excludeSemantics: true,
                  child: KInteractiveSurface(
                    onTap: () => unawaited(_pickIcon()),
                    minWidth: KSize.touchMin,
                    minHeight: KSize.input,
                    borderRadius: BorderRadius.circular(KRadius.input),
                    builder: (context, state) => KGlassControlSurface(
                      borderRadius: BorderRadius.circular(KRadius.input),
                      pressed: state.pressed,
                      focused: state.focused,
                      padding: const EdgeInsets.symmetric(
                        horizontal: KSpace.md,
                        vertical: KSpace.sm,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: KSize.input - KSpace.lg,
                        ),
                        child: Row(
                          children: [
                            KCategoryTile(
                              iconName: _iconKey,
                              size: KSize.iconCircle,
                            ),
                            const SizedBox(width: KSpace.md),
                            Expanded(
                              child: Text(
                                'Icon: ${_humanizeIconKey(_iconKey)}',
                                style: KText.input.copyWith(color: p.ink),
                              ),
                            ),
                            KIcon(
                              'right',
                              size: KGlassMetrics.searchIconSize,
                              color: p.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ] else ...[
                const SizedBox(height: KSpace.sm),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    duplicate.isArchived
                        ? "Matches archived '${duplicate.name}' (will restore on Save)"
                        : "Using existing '${duplicate.name}'",
                    style: KText.secondary.copyWith(color: p.textSecondary),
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
/// [kind] (or both kinds when [kind] is `null`), optional `"All categories"`
/// filter row, `"Needs category"` row, and (for Spent entry only when
/// [includePresets] is true) the remaining non-duplicate ready-made Spent
/// choices.
Future<AllCategoryPickerChoice?> showAllCategoriesPickerSheet(
  BuildContext context, {
  required List<Category> categories,
  required String? selectedCategoryId,
  required CategoryKind? kind,
  String? selectedPresetName,
  bool includePresets = false,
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
      selectedPresetName: selectedPresetName,
      kind: kind,
      includePresets: includePresets,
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
    required this.selectedPresetName,
    required this.kind,
    required this.includePresets,
    required this.includeAllCategoriesOption,
    required this.allCategoriesSelected,
    required this.noneLabel,
  });

  final List<Category> categories;
  final String? selectedCategoryId;
  final String? selectedPresetName;
  final CategoryKind? kind;
  final bool includePresets;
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
    final p = context.kColors;
    final media = MediaQuery.of(context);
    final keyboardInset = media.viewInsets.bottom;
    final keyboardOpen = keyboardInset > 0;
    final targetHeight =
        media.size.height * KGlassMetrics.sheetPickerHeightFraction;
    final maxHeight = media.size.height * 0.85;
    final bottomPad = keyboardOpen
        ? KSpace.lg + keyboardInset
        : math.max(
            KGlassMetrics.bottomHomePad,
            media.viewPadding.bottom + KSpace.md,
          );
    final needle = normalizeCategoryNameKey(_search);
    final rawNeedle = _search.trim().toLowerCase();

    final filtered = widget.categories
        .where((c) {
          if (c.isArchived) return false;
          if (widget.kind != null && c.kind != widget.kind) return false;
          if (needle.isEmpty && rawNeedle.isEmpty) return true;
          return c.nameKey.contains(needle) ||
              c.name.toLowerCase().contains(rawNeedle);
        })
        .toList(growable: false);

    final archived = widget.categories
        .where((c) {
          if (!c.isArchived) return false;
          if (widget.kind != null && c.kind != widget.kind) return false;
          if (needle.isEmpty && rawNeedle.isEmpty) return true;
          return c.nameKey.contains(needle) ||
              c.name.toLowerCase().contains(rawNeedle);
        })
        .toList(growable: false);

    final presets = widget.includePresets && widget.kind != null
        ? (widget.kind == CategoryKind.expense
                  ? availableSpentPresets(widget.categories)
                  : availableReceivedPresets(widget.categories))
              .where((preset) {
                if (needle.isEmpty && rawNeedle.isEmpty) return true;
                if (preset.name.toLowerCase().contains(rawNeedle)) return true;
                if (preset.nameKey.contains(needle)) return true;
                return preset.aliases.any(
                  (a) => a.toLowerCase().contains(rawNeedle),
                );
              })
              .toList(growable: false)
        : const <CategoryPreset>[];

    final noneSelected =
        widget.selectedCategoryId == null &&
        widget.selectedPresetName == null &&
        !widget.allCategoriesSelected;
    final hasAnySourceCategories = widget.categories.any(
      (c) => widget.kind == null || c.kind == widget.kind,
    );
    final selectedPresetKey = widget.selectedPresetName == null
        ? null
        : normalizeCategoryNameKey(widget.selectedPresetName!);

    return ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: keyboardOpen ? 0 : math.min(targetHeight, maxHeight),
        maxHeight: keyboardOpen ? maxHeight : math.min(targetHeight, maxHeight),
      ),
      child: KGlass(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(KRadius.sheet),
        ),
        solidFallbackColor: p.surface,
        fillTop: p.glassSheetFillTop,
        fillBottom: p.glassSheetFillBottom,
        child: SafeArea(
          top: false,
          bottom: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(KSpace.xl, 0, KSpace.xl, bottomPad),
            child: Column(
              mainAxisSize: MainAxisSize.max,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _PickerDragHandle(),
                Semantics(
                  header: true,
                  child: Text(
                    'All categories',
                    style: KText.sectionTitle.copyWith(color: p.ink),
                  ),
                ),
                const SizedBox(height: KSpace.md),
                KTextField(
                  label: 'Search categories',
                  hintText: 'Search categories',
                  hideLabel: true,
                  compactHeight: true,
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  prefixIcon: const ExcludeSemantics(
                    child: KIcon('search', size: KGlassMetrics.searchIconSize),
                  ),
                  onChanged: (value) => setState(() => _search = value),
                ),
                const SizedBox(height: KSpace.sm),
                Expanded(
                  child: ListView(
                    children: [
                      if (widget.includeAllCategoriesOption)
                        _PickerCategoryRow(
                          title: 'All categories',
                          iconName: 'list',
                          selected: widget.allCategoriesSelected,
                          showDivider: true,
                          onTap: () =>
                              Navigator.of(context)
                                  .pop(const PickerAllCategoriesChoice()),
                        ),
                      _PickerCategoryRow(
                        title: widget.noneLabel,
                        iconName: 'needs_category',
                        isMuted: true,
                        selected: noneSelected,
                        showDivider: filtered.isNotEmpty,
                        onTap: () =>
                            Navigator.of(context).pop(const PickerNoneChoice()),
                      ),
                      for (var i = 0; i < filtered.length; i++)
                        _PickerCategoryRow(
                          title: filtered[i].name,
                          subtitle: widget.kind == null
                              ? (filtered[i].kind == CategoryKind.expense
                                    ? 'Spent'
                                    : 'Received')
                              : null,
                          iconName: iconNameForCategoryKey(
                            filtered[i].iconKey,
                            name: filtered[i].name,
                          ),
                          selected: widget.selectedCategoryId == filtered[i].id,
                          showDivider: i < filtered.length - 1,
                          onTap: () =>
                              Navigator.of(context)
                                  .pop(PickerCategoryChoice(filtered[i])),
                        ),
                      if (presets.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.only(
                            top: KSpace.lg,
                            bottom: KSpace.xs,
                          ),
                          child: Text(
                            'Ready-made',
                            style: KText.dateHeader.copyWith(
                              color: p.textSecondary,
                            ),
                          ),
                        ),
                        for (var i = 0; i < presets.length; i++)
                          _PickerCategoryRow(
                            title: presets[i].name,
                            iconName: presets[i].iconKey,
                            selected:
                                selectedPresetKey != null &&
                                presets[i].nameKey == selectedPresetKey,
                            showDivider: i < presets.length - 1,
                            onTap: () =>
                                Navigator.of(context)
                                    .pop(PickerPresetChoice(presets[i])),
                          ),
                      ],
                      if (archived.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.only(
                            top: KSpace.lg,
                            bottom: KSpace.xs,
                          ),
                          child: Text(
                            'Archived',
                            style: KText.dateHeader.copyWith(
                              color: p.textSecondary,
                            ),
                          ),
                        ),
                        for (var i = 0; i < archived.length; i++)
                          _PickerCategoryRow(
                            title: archived[i].name,
                            subtitle: widget.kind == null
                                ? '${archived[i].kind == CategoryKind.expense ? 'Spent' : 'Received'} \u00B7 Archived'
                                : 'Archived',
                            iconName: iconNameForCategoryKey(
                              archived[i].iconKey,
                              name: archived[i].name,
                            ),
                            isMuted: true,
                            selected:
                                widget.selectedCategoryId == archived[i].id,
                            showDivider: i < archived.length - 1,
                            onTap: () =>
                                Navigator.of(context)
                                    .pop(PickerCategoryChoice(archived[i])),
                          ),
                      ],
                      if (filtered.isEmpty &&
                          presets.isEmpty &&
                          archived.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: KSpace.xxl + KSpace.lg,
                          ),
                          child: Text(
                            hasAnySourceCategories || widget.includePresets
                                ? 'No match. Try another name.'
                                : 'No categories yet. They appear as you add transactions.',
                            style: KText.body.copyWith(color: p.textSecondary),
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

class _PickerCategoryRow extends StatelessWidget {
  const _PickerCategoryRow({
    required this.title,
    this.subtitle,
    required this.iconName,
    this.isMuted = false,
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
        builder: (context, state) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              KGlassControlSurface(
                borderRadius: BorderRadius.circular(KRadius.input),
                variant: selected
                    ? KGlassControlVariant.selected
                    : KGlassControlVariant.subtle,
                pressed: state.pressed,
                focused: state.focused,
                strongRing: selected,
                padding: const EdgeInsets.symmetric(
                  horizontal: KSpace.sm,
                  vertical: KSpace.sm,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: KSize.input - KSpace.lg,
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
                            ? Text(
                                title,
                                style: KText.input.copyWith(color: p.ink),
                              )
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
              ),
              if (showDivider && !selected)
                Divider(
                  height: KStroke.thin,
                  thickness: KStroke.thin,
                  color: p.hairline,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _PickerDragHandle extends StatelessWidget {
  const _PickerDragHandle();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        height: KGlassMetrics.handleBarHeight,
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
      ),
    );
  }
}
