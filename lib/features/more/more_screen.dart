import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/dev_tools.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/domain/appearance.dart';
import 'package:koshya/features/backup/backup_sheets.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Flat editorial More screen ported from `More` in `figma_src/screens.tsx`
/// lines 296–322.
///
/// Intentional differences recorded in `PORT_MAP.md`:
/// - Footer omits hard-coded version: `"Koshya · Private, local-first"`.
/// - Unbuilt actions (`Accounts`, `App lock`, `Export my data`) are disabled
///   with honest trailing labels (no fake toasts).
/// - `Dark mode` toggle switches live between Dark & Light; tapping the row
///   label also lets the user select `System` via the Appearance picker sheet.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key, this.devTools = const []});

  final List<KoshyaDevTool> devTools;

  Future<void> _openAppearancePicker(
    BuildContext context,
    WidgetRef ref,
    KAppearanceMode current,
  ) async {
    final selected = await showKoshyaSheet<KAppearanceMode>(
      context,
      builder: (_) => _AppearancePickerSheet(current: current),
    );
    if (selected != null) {
      await ref.read(appearanceControllerProvider.notifier).setMode(selected);
    }
  }

  Future<void> _openEditProfileName(
    BuildContext context,
    WidgetRef ref,
    String currentName,
  ) async {
    final updatedName = await showKoshyaSheet<String>(
      context,
      builder: (_) => _EditProfileNameSheet(initialName: currentName),
    );
    if (updatedName != null) {
      await ref.read(profileNameProvider.notifier).setName(updatedName);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.kColors;
    final appearance = ref.watch(appearanceControllerProvider);
    final profileName = ref.watch(profileNameProvider).trim();
    final activeAccountCount = ref
        .watch(accountsOverviewProvider)
        .active
        .length;
    final accountsSubtitle = activeAccountCount == 0
        ? 'Cash & UPI'
        : '$activeAccountCount active';
    final lastBackupAt = ref.watch(lastBackupAtProvider);
    final lastBackupLabel = lastBackupAt == null
        ? 'No backup yet'
        : 'Last: ${formatBackupDate(lastBackupAt)}';
    final effectiveDark =
        appearance == KAppearanceMode.dark ||
        (appearance == KAppearanceMode.system &&
            MediaQuery.platformBrightnessOf(context) == Brightness.dark);
    final media = MediaQuery.of(context);
    final topPad = math.max(
      KGlassMetrics.screenTopPad,
      media.padding.top + KSpace.md,
    );
    final bottomInset = media.viewPadding.bottom;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        KSpace.xl,
        topPad,
        KSpace.xl,
        KGlassMetrics.scrollBottomPadTsx + bottomInset,
      ),
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: KSize.input),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              header: true,
              child: Text('More', style: KText.title.copyWith(color: p.ink)),
            ),
          ),
        ),
        const SizedBox(height: KSpace.sm),
        KStaggerItem(
          index: 0,
          child: Semantics(
            button: true,
            label: profileName.isEmpty
                ? 'Set your name'
                : '$profileName, edit name',
            excludeSemantics: true,
            child: KInteractiveSurface(
              onTap: () =>
                  unawaited(_openEditProfileName(context, ref, profileName)),
              minWidth: KSize.touchMin,
              minHeight: KSize.input,
              borderRadius: BorderRadius.circular(KRadius.input),
              builder: (context, state) => Container(
                padding: const EdgeInsets.symmetric(vertical: KSpace.md),
                decoration: BoxDecoration(
                  color: state.pressed ? p.liftPressed : KColors.transparent,
                  borderRadius: BorderRadius.circular(KRadius.input),
                  border: state.focused
                      ? Border.all(color: p.ink, width: KStroke.focus)
                      : null,
                ),
                child: Row(
                  children: [
                    KAvatar(
                      name: profileName.isEmpty ? 'You' : profileName,
                      size: KGlassMetrics.avatarMore,
                    ),
                    const SizedBox(width: KSpace.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profileName.isEmpty ? 'You' : profileName,
                            style: KText.emptyTitle.copyWith(
                              color: p.ink,
                              height: KText.input.height,
                            ),
                          ),
                          Text(
                            'Stored only on this phone',
                            style: KText.secondary.copyWith(
                              color: p.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: KSpace.sm),
                    KIcon(
                      'pencil',
                      size: KGlassMetrics.searchIconSize,
                      color: p.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: KSpace.xxl),
        KStaggerItem(
          index: 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: KSpace.sm),
                child: Text(
                  'Manage',
                  style: KText.dateHeader.copyWith(color: p.textSecondary),
                ),
              ),
              _MoreRow(
                iconName: 'inbox',
                label: 'Review inbox',
                showChevron: true,
                showDivider: true,
                onTap: () => context.push('/home/review'),
              ),
              _MoreRow(
                iconName: 'tag',
                label: 'Categories',
                showChevron: true,
                showDivider: true,
                onTap: () => context.push('/more/categories'),
              ),
              _MoreRow(
                iconName: 'bank',
                label: 'Accounts',
                trailingText: accountsSubtitle,
                showChevron: true,
                onTap: () => context.push('/more/accounts'),
              ),
            ],
          ),
        ),
        const SizedBox(height: KSpace.xxl),
        KStaggerItem(
          index: 2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: KSpace.sm),
                child: Text(
                  'Privacy & data',
                  style: KText.dateHeader.copyWith(color: p.textSecondary),
                ),
              ),
              const _MoreRow(
                iconName: 'lock',
                label: 'App lock',
                trailingText: 'Soon',
                showDivider: true,
              ),
              _MoreRow(
                iconName: 'sparkle',
                label: 'Dark mode',
                showDivider: true,
                onTap: () =>
                    unawaited(_openAppearancePicker(context, ref, appearance)),
                trailingWidget: KToggle(
                  value: effectiveDark,
                  semanticLabel: 'Dark mode',
                  onChanged: (nextDark) {
                    unawaited(
                      ref
                          .read(appearanceControllerProvider.notifier)
                          .setMode(
                            nextDark
                                ? KAppearanceMode.dark
                                : KAppearanceMode.light,
                          ),
                    );
                  },
                ),
              ),
              _MoreRow(
                iconName: 'download',
                label: 'Export my data',
                trailingText: lastBackupLabel,
                showChevron: true,
                showDivider: true,
                onTap: () => unawaited(showExportBackupFlow(context, ref)),
              ),
              _MoreRow(
                iconName: 'shield',
                label: 'Restore backup',
                showChevron: true,
                onTap: () => unawaited(showRestoreBackupFlow(context, ref)),
              ),
            ],
          ),
        ),
        const SizedBox(height: KSpace.xxl),
        KStaggerItem(
          index: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: KSpace.sm),
                child: Text(
                  'About',
                  style: KText.dateHeader.copyWith(color: p.textSecondary),
                ),
              ),
              _MoreRow(
                iconName: 'sparkle',
                label: 'Replay introduction',
                showChevron: true,
                onTap: () => context.push('/onboarding'),
              ),
            ],
          ),
        ),
        if (kDebugMode && devTools.isNotEmpty) ...[
          const SizedBox(height: KSpace.xxl),
          KStaggerItem(
            index: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: KSpace.sm),
                  child: Text(
                    'Developer',
                    style: KText.dateHeader.copyWith(color: p.textSecondary),
                  ),
                ),
                for (var i = 0; i < devTools.length; i++)
                  _MoreRow(
                    iconName: 'sparkle',
                    label: devTools[i].label,
                    showChevron: true,
                    showDivider: i < devTools.length - 1,
                    onTap: () =>
                        context.push('/more/${devTools[i].routeSegment}'),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: KSpace.xxl),
        Text(
          'Koshya · Private, local-first',
          textAlign: TextAlign.center,
          style: KText.secondary.copyWith(color: p.textSecondary),
        ),
      ],
    );
  }
}

class _MoreRow extends StatelessWidget {
  const _MoreRow({
    required this.iconName,
    required this.label,
    this.trailingText,
    this.trailingWidget,
    this.showChevron = false,
    this.showDivider = false,
    this.onTap,
  });

  final String iconName;
  final String label;
  final String? trailingText;
  final Widget? trailingWidget;
  final bool showChevron;
  final bool showDivider;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final hasTap = onTap != null;
    final semanticLabel = trailingText == null
        ? label
        : '$label, $trailingText';

    Widget rowContent(Color bg, bool focused) {
      final stackTrailing =
          trailingText != null &&
          MediaQuery.textScalerOf(context).scale(1.0) > 1.3;
      return Container(
        constraints: const BoxConstraints(minHeight: KSize.input),
        padding: const EdgeInsets.symmetric(vertical: KSpace.md),
        decoration: BoxDecoration(
          color: bg,
          border: focused
              ? Border.all(color: p.ink, width: KStroke.focus)
              : null,
        ),
        child: Row(
          children: [
            KIcon(iconName, size: KSpace.xl, color: p.textSecondary),
            const SizedBox(width: KSpace.md),
            Expanded(
              child: stackTrailing
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          label,
                          style: KText.input.copyWith(
                            color: hasTap ? p.ink : p.textSecondary,
                          ),
                        ),
                        const SizedBox(height: KSpace.xs),
                        Text(
                          trailingText!,
                          style: KText.secondary.copyWith(
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    )
                  : Text(
                      label,
                      style: KText.input.copyWith(
                        color: hasTap ? p.ink : p.textSecondary,
                      ),
                    ),
            ),
            if (trailingText != null && !stackTrailing) ...[
              const SizedBox(width: KSpace.sm),
              Text(
                trailingText!,
                textAlign: TextAlign.right,
                style: KText.secondary.copyWith(color: p.textSecondary),
              ),
            ],
            if (trailingWidget != null) ...[
              const SizedBox(width: KSpace.sm),
              trailingWidget!,
            ],
            if (showChevron) ...[
              const SizedBox(width: KSpace.sm),
              KIcon(
                'right',
                size: KGlassMetrics.searchIconSize,
                color: p.textSecondary,
              ),
            ],
          ],
        ),
      );
    }

    final body = trailingWidget != null
        ? Row(
            children: [
              Expanded(
                child: Semantics(
                  button: hasTap,
                  label: '$label, change appearance',
                  excludeSemantics: true,
                  child: KInteractiveSurface(
                    onTap: onTap,
                    minWidth: KSize.touchMin,
                    minHeight: KSize.input,
                    borderRadius: BorderRadius.circular(KRadius.input),
                    builder: (context, state) => Container(
                      constraints: const BoxConstraints(minHeight: KSize.input),
                      padding: const EdgeInsets.symmetric(vertical: KSpace.md),
                      color: state.pressed
                          ? p.liftPressed
                          : KColors.transparent,
                      child: Row(
                        children: [
                          KIcon(
                            iconName,
                            size: KSpace.xl,
                            color: p.textSecondary,
                          ),
                          const SizedBox(width: KSpace.md),
                          Expanded(
                            child: Text(
                              label,
                              style: KText.input.copyWith(color: p.ink),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: KSpace.sm),
              trailingWidget!,
            ],
          )
        : Semantics(
            button: hasTap,
            label: semanticLabel,
            excludeSemantics: true,
            child: hasTap
                ? KInteractiveSurface(
                    onTap: onTap,
                    minWidth: KSize.touchMin,
                    minHeight: KSize.input,
                    borderRadius: BorderRadius.circular(KRadius.input),
                    builder: (context, state) => rowContent(
                      state.pressed ? p.liftPressed : KColors.transparent,
                      state.focused,
                    ),
                  )
                : rowContent(KColors.transparent, false),
          );

    if (!showDivider) return body;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        body,
        Divider(
          height: KStroke.thin,
          thickness: KStroke.thin,
          color: p.hairline,
        ),
      ],
    );
  }
}

class _EditProfileNameSheet extends StatefulWidget {
  const _EditProfileNameSheet({required this.initialName});

  final String initialName;

  @override
  State<_EditProfileNameSheet> createState() => _EditProfileNameSheetState();
}

class _EditProfileNameSheetState extends State<_EditProfileNameSheet> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final displayName = _controller.text.trim();
    return KSheet(
      onClose: () => Navigator.of(context).pop(),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            KSpace.xl,
            KSpace.xs,
            KSpace.xl,
            KSpace.xxl + viewInsetsBottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Your name',
                    style: KText.sectionTitle.copyWith(color: p.ink),
                  ),
                ),
                const SizedBox(height: KSpace.lg),
                Center(
                  child: KAvatar(
                    name: displayName.isEmpty ? 'You' : displayName,
                    size: KGlassMetrics.avatarMore,
                  ),
                ),
                const SizedBox(height: KSpace.lg),
                KTextField(
                  label: 'Your name',
                  hintText: 'e.g. Aarav',
                  hideLabel: true,
                  controller: _controller,
                  textInputAction: TextInputAction.done,
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _save(),
                ),
                const SizedBox(height: KSpace.lg),
                KButton(label: 'Save', fullWidth: true, onPressed: _save),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AppearancePickerSheet extends StatelessWidget {
  const _AppearancePickerSheet({required this.current});

  final KAppearanceMode current;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    return KSheet(
      onClose: () => Navigator.of(context).pop(),
      child: SafeArea(
        top: false,
        child: Padding(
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
                  'Appearance',
                  style: KText.sectionTitle.copyWith(color: p.ink),
                ),
              ),
              const SizedBox(height: KSpace.md),
              for (var i = 0; i < KAppearanceMode.values.length; i++)
                _AppearanceOptionRow(
                  mode: KAppearanceMode.values[i],
                  selected: KAppearanceMode.values[i] == current,
                  showDivider: i < KAppearanceMode.values.length - 1,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AppearanceOptionRow extends StatelessWidget {
  const _AppearanceOptionRow({
    required this.mode,
    required this.selected,
    required this.showDivider,
  });

  final KAppearanceMode mode;
  final bool selected;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: true,
          selected: selected,
          label: mode.label,
          excludeSemantics: true,
          child: KInteractiveSurface(
            onTap: () => Navigator.of(context).pop(mode),
            minWidth: KSize.touchMin,
            minHeight: KSize.input,
            builder: (context, state) => Container(
              constraints: const BoxConstraints(minHeight: KSize.input),
              padding: const EdgeInsets.symmetric(vertical: KSpace.md),
              color: state.pressed ? p.surfaceMuted : KColors.transparent,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      mode.label,
                      style: KText.input.copyWith(color: p.ink),
                    ),
                  ),
                  if (selected) KIcon('check', size: KSpace.xl, color: p.ink),
                ],
              ),
            ),
          ),
        ),
        if (showDivider)
          Divider(
            height: KStroke.thin,
            thickness: KStroke.thin,
            color: p.hairline,
          ),
      ],
    );
  }
}
