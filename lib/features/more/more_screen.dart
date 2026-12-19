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

/// More screen with the persisted Appearance picker (`Dark` / `Light` /
/// `System`) and debug-only tool entries.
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
        KCard(
          padding: EdgeInsets.zero,
          child: KListRow(
            title: 'Appearance',
            subtitle: appearance.label,
            leadingIcon: Icon(
              appearance == KAppearanceMode.light
                  ? LucideIcons300.sun
                  : LucideIcons300.moon,
            ),
            trailingBadge: 'Change',
            onTap: () => unawaited(_openAppearancePicker(context, ref, appearance)),
          ),
        ),
        const SizedBox(height: KSpace.lg),
        KCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const KEmptyState(
                icon: Icon(LucideIcons300.ellipsis),
                title: 'More',
                message:
                    'Profile, categories, accounts, and backup will live here.',
              ),
              if (kDebugMode && devTools.isNotEmpty)
                for (final tool in devTools) ...[
                  const SizedBox(height: KSpace.sm),
                  KButton(
                    label: tool.label,
                    variant: KButtonVariant.secondary,
                    fullWidth: true,
                    onPressed: () => context.push('/more/${tool.routeSegment}'),
                  ),
                ],
            ],
          ),
        ),
        const SizedBox(height: KSpace.xl),
        Text(
          'Koshya · Private, local-first',
          textAlign: TextAlign.center,
          style: KText.secondary.copyWith(color: p.textSecondary),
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
              for (var i = 0; i < KAppearanceMode.values.length; i++) ...[
                _AppearanceOptionRow(
                  mode: KAppearanceMode.values[i],
                  selected: KAppearanceMode.values[i] == current,
                  showDivider: i < KAppearanceMode.values.length - 1,
                ),
              ],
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
              if (showDivider) const Divider(),
            ],
          );
        },
      ),
    );
  }
}
