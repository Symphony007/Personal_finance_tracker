import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/dev_tools.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/domain/appearance.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

/// More screen ported from `More` in `src/screens.tsx` lines 1009–1037.
///
/// Houses the persisted Appearance picker (`Dark` / `Light` / `System`) and,
/// in debug builds only, entry-point-registered developer tools.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key, this.devTools = const []});

  final List<KoshyaDevTool> devTools;

  Future<void> _openAppearancePicker(
    BuildContext context,
    WidgetRef ref,
    KAppearanceMode current,
  ) async {
    final p = context.kColors;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final selected = await showModalBottomSheet<KAppearanceMode>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: KColors.transparent,
      barrierColor: p.scrim,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(KRadius.sheet),
        ),
      ),
      sheetAnimationStyle: AnimationStyle(
        duration: reduceMotion ? KMotion.reduceMotion : KMotion.sheetIn,
        reverseDuration: reduceMotion ? KMotion.reduceMotion : KMotion.sheetOut,
        curve: reduceMotion ? Curves.linear : KMotion.apple,
        reverseCurve: reduceMotion ? Curves.linear : KMotion.exit,
      ),
      builder: (_) => _AppearancePickerSheet(current: current),
    );
    if (selected != null) {
      await ref.read(appearanceControllerProvider.notifier).setMode(selected);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.kColors;
    final appearance = ref.watch(appearanceControllerProvider);

    return KTabPageScaffold(
      title: 'More',
      children: [
        KStaggerItem(
          index: 0,
          child: KCard(
            padding: const EdgeInsets.symmetric(
              horizontal: KSpace.lg,
              vertical: KSpace.md,
            ),
            child: Row(
              children: [
                const KAvatar(name: 'You', size: KSize.button),
                const SizedBox(width: KSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'You',
                        style: KText.emptyTitle.copyWith(color: p.ink),
                      ),
                      const SizedBox(height: KSpace.xs),
                      Text(
                        'Stored only on this phone',
                        style: KText.secondary.copyWith(color: p.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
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
                  'Preferences',
                  style: KText.secondary.copyWith(
                    color: p.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              KCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _MoreRow(
                      icon: appearance == KAppearanceMode.light
                          ? LucideIcons300.sun
                          : LucideIcons300.moon,
                      label: 'Appearance',
                      trailingText: appearance.label,
                      showChevron: true,
                      showDivider: true,
                      onTap: () => unawaited(
                        _openAppearancePicker(context, ref, appearance),
                      ),
                    ),
                    const _MoreRow(
                      icon: LucideIcons300.tag,
                      label: 'Categories',
                      trailingText: 'Coming soon',
                      showDivider: true,
                    ),
                    const _MoreRow(
                      icon: LucideIcons300.landmark,
                      label: 'Accounts',
                      trailingText: 'Cash & UPI',
                      showDivider: true,
                    ),
                    const _MoreRow(
                      icon: LucideIcons300.lock,
                      label: 'App lock',
                      trailingText: 'Coming soon',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (kDebugMode && devTools.isNotEmpty) ...[
          const SizedBox(height: KSpace.xxl),
          KStaggerItem(
            index: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: KSpace.sm),
                  child: Text(
                    'Developer',
                    style: KText.secondary.copyWith(
                      color: p.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                KCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (var i = 0; i < devTools.length; i++)
                        _MoreRow(
                          icon: LucideIcons300.sparkles,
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
            ),
          ),
        ],
        const SizedBox(height: KSpace.xxl),
        KStaggerItem(
          index: 3,
          child: Text(
            'Koshya · Private, local-first',
            textAlign: TextAlign.center,
            style: KText.secondary.copyWith(color: p.textSecondary),
          ),
        ),
      ],
    );
  }
}

class _MoreRow extends StatelessWidget {
  const _MoreRow({
    required this.icon,
    required this.label,
    this.trailingText,
    this.showChevron = false,
    this.showDivider = false,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String? trailingText;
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
        padding: const EdgeInsets.symmetric(
          horizontal: KSpace.lg,
          vertical: KSpace.md,
        ),
        decoration: BoxDecoration(
          color: bg,
          border: focused
              ? Border.all(color: p.ink, width: KStroke.focus)
              : null,
        ),
        child: Row(
          children: [
            Icon(icon, size: KSpace.xl, color: p.textSecondary),
            const SizedBox(width: KSpace.md),
            Expanded(
              child: stackTrailing
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          label,
                          style: KText.rowTitle.copyWith(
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
                      style: KText.rowTitle.copyWith(
                        color: hasTap ? p.ink : p.textSecondary,
                      ),
                    ),
            ),
            if (trailingText != null && !stackTrailing) ...[
              const SizedBox(width: KSpace.sm),
              Flexible(
                child: Text(
                  trailingText!,
                  textAlign: TextAlign.right,
                  style: KText.secondary.copyWith(color: p.textSecondary),
                ),
              ),
            ],
            if (showChevron) ...[
              const SizedBox(width: KSpace.xs),
              Icon(
                LucideIcons300.chevronRight,
                size: KSpace.lg,
                color: p.textSecondary,
              ),
            ],
          ],
        ),
      );
    }

    final body = Semantics(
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
          indent: KSpace.lg + KSpace.xl + KSpace.md,
          color: p.hairline,
        ),
      ],
    );
  }
}

class _AppearancePickerSheet extends StatelessWidget {
  const _AppearancePickerSheet({required this.current});

  final KAppearanceMode current;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    return KGlass(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(KRadius.sheet),
      ),
      solidFallbackColor: p.surface,
      fillTop: p.glassSheetFillTop,
      fillBottom: p.glassSheetFillBottom,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            KSpace.xl,
            KSpace.md,
            KSpace.xl,
            KSpace.xxl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ExcludeSemantics(
                child: Center(
                  child: Container(
                    width: KSize.handleWidth,
                    height: KSize.handleHeight,
                    decoration: BoxDecoration(
                      color: p.silver,
                      borderRadius: BorderRadius.circular(KRadius.pill),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: KSpace.md),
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
    final subtitle = switch (mode) {
      KAppearanceMode.dark => 'Default dark glass and OLED black canvas',
      KAppearanceMode.light => 'Paper-white canvas and frosted light glass',
      KAppearanceMode.system => 'Matches your device appearance setting',
    };
    final iconData = switch (mode) {
      KAppearanceMode.dark => LucideIcons300.moon,
      KAppearanceMode.light => LucideIcons300.sun,
      KAppearanceMode.system => LucideIcons300.smartphone,
    };

    return Semantics(
      button: true,
      selected: selected,
      label: mode.label,
      excludeSemantics: true,
      child: KInteractiveSurface(
        onTap: () => Navigator.of(context).pop(mode),
        minWidth: KSize.touchMin,
        minHeight: KSize.listRowMin,
        borderRadius: BorderRadius.circular(KRadius.input),
        builder: (context, state) {
          final bg = state.pressed ? p.surfaceMuted : KColors.transparent;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                constraints: const BoxConstraints(minHeight: KSize.listRowMin),
                padding: const EdgeInsets.symmetric(
                  horizontal: KSpace.sm,
                  vertical: KSpace.md,
                ),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(KRadius.input),
                  border: state.focused
                      ? Border.all(color: p.ink, width: KStroke.focus)
                      : null,
                ),
                child: Row(
                  children: [
                    Icon(iconData, size: KSpace.xl, color: p.textSecondary),
                    const SizedBox(width: KSpace.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            mode.label,
                            style: KText.rowTitle.copyWith(color: p.ink),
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
                    if (selected)
                      Icon(LucideIcons300.check, size: KSpace.xl, color: p.ink),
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
          );
        },
      ),
    );
  }
}
