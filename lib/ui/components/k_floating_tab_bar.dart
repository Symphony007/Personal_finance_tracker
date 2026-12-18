import 'package:koshya/app/navigation_state.dart';
import 'package:koshya/ui/components/k_interactive_surface.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

/// Floating bottom navigation bar with 4 destinations and a centre Add button.
///
/// Matches design system sections 4 and 7: 64 dp height, 12 dp from screen
/// sides, 16 dp above bottom view padding, [KColors.surfaceFloating] (92%) with
/// hairline border, 52 dp ink circle Add button, and >= 48 dp targets.
class KFloatingTabBar extends StatelessWidget {
  const KFloatingTabBar({
    super.key,
    required this.selectedTab,
    required this.onSelectTab,
    required this.onAddPressed,
    this.addButtonFocusNode,
  });

  final KoshyaTab selectedTab;
  final ValueChanged<KoshyaTab> onSelectTab;
  final VoidCallback onAddPressed;
  final FocusNode? addButtonFocusNode;

  IconData _iconFor(KoshyaTab tab) {
    return switch (tab) {
      KoshyaTab.home => LucideIcons300.house,
      KoshyaTab.activity => LucideIcons300.arrowUpDown,
      KoshyaTab.insights => LucideIcons300.chartColumn,
      KoshyaTab.more => LucideIcons300.ellipsis,
    };
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(
        left: KSpace.md,
        right: KSpace.md,
        bottom: bottomInset + KSize.tabBarOffset,
      ),
      child: Container(
        constraints: const BoxConstraints(minHeight: KSize.tabBar),
        padding: const EdgeInsets.symmetric(
          horizontal: KSpace.sm,
          vertical: KSpace.xs,
        ),
        decoration: BoxDecoration(
          color: KColors.surfaceFloating,
          borderRadius: BorderRadius.circular(KRadius.pill),
          border: Border.all(color: KColors.hairline, width: KStroke.hairline),
          boxShadow: const [
            BoxShadow(
              color: KColors.shadow,
              offset: Offset(0, KSpace.sm),
              blurRadius: KSpace.xxl,
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: _TabButton(
                label: KoshyaTab.home.label,
                icon: _iconFor(KoshyaTab.home),
                selected: selectedTab == KoshyaTab.home,
                onTap: () => onSelectTab(KoshyaTab.home),
              ),
            ),
            const SizedBox(width: KSpace.xs),
            Expanded(
              child: _TabButton(
                label: KoshyaTab.activity.label,
                icon: _iconFor(KoshyaTab.activity),
                selected: selectedTab == KoshyaTab.activity,
                onTap: () => onSelectTab(KoshyaTab.activity),
              ),
            ),
            const SizedBox(width: KSpace.sm),
            _CentreAddButton(
              focusNode: addButtonFocusNode,
              onPressed: onAddPressed,
            ),
            const SizedBox(width: KSpace.sm),
            Expanded(
              child: _TabButton(
                label: KoshyaTab.insights.label,
                icon: _iconFor(KoshyaTab.insights),
                selected: selectedTab == KoshyaTab.insights,
                onTap: () => onSelectTab(KoshyaTab.insights),
              ),
            ),
            const SizedBox(width: KSpace.xs),
            Expanded(
              child: _TabButton(
                label: KoshyaTab.more.label,
                icon: _iconFor(KoshyaTab.more),
                selected: selectedTab == KoshyaTab.more,
                onTap: () => onSelectTab(KoshyaTab.more),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: KInteractiveSurface(
        onTap: onTap,
        minWidth: KSize.touchMin,
        minHeight: KSize.touchMin,
        borderRadius: BorderRadius.circular(KRadius.pill),
        builder: (context, state) {
          final bg = selected
              ? (state.pressed ? KColors.silver : KColors.surfaceMuted)
              : (state.pressed ? KColors.surfaceMuted : KColors.transparent);
          final fg = selected ? KColors.ink : KColors.textSecondary;

          return TweenAnimationBuilder<Color?>(
            tween: ColorTween(end: bg),
            duration: state.reduceMotion
                ? KMotion.reduceMotion
                : (selected || state.pressed
                      ? KMotion.fastIn
                      : KMotion.fastOut),
            curve: state.reduceMotion
                ? Curves.linear
                : (selected || state.pressed ? KMotion.enter : KMotion.exit),
            builder: (context, animatedBg, _) {
              return Container(
                constraints: const BoxConstraints(
                  minWidth: KSize.touchMin,
                  minHeight: KSize.touchMin,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: KSpace.xs,
                  vertical: KSpace.xs,
                ),
                decoration: BoxDecoration(
                  color: animatedBg ?? bg,
                  borderRadius: BorderRadius.circular(KRadius.pill),
                  border: state.focused
                      ? Border.all(color: KColors.ink, width: KStroke.focus)
                      : null,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: KSpace.xxl, color: fg),
                    const SizedBox(height: KSpace.xs),
                    Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: KText.caption.copyWith(color: fg),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _CentreAddButton extends StatelessWidget {
  const _CentreAddButton({required this.onPressed, this.focusNode});

  final VoidCallback onPressed;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: focusNode,
      child: Semantics(
        button: true,
        label: 'Add transaction',
        excludeSemantics: true,
        child: KInteractiveSurface(
          onTap: onPressed,
          pressScale: 0.98,
          minWidth: KSize.button,
          minHeight: KSize.button,
          borderRadius: BorderRadius.circular(KRadius.pill),
          builder: (context, state) {
            final bg = state.pressed
                ? Color.lerp(KColors.ink, KColors.surface, 0.24)!
                : KColors.ink;
            return TweenAnimationBuilder<Color?>(
              tween: ColorTween(end: bg),
              duration: state.duration,
              curve: state.curve,
              builder: (context, animatedBg, _) {
                return Container(
                  width: KSize.button,
                  height: KSize.button,
                  decoration: BoxDecoration(
                    color: animatedBg ?? bg,
                    borderRadius: BorderRadius.circular(KRadius.pill),
                    border: state.focused
                        ? Border.all(
                            color: KColors.borderStrong,
                            width: KStroke.focus,
                          )
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    LucideIcons300.plus,
                    size: KSpace.xxl,
                    color: KColors.onInk,
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
