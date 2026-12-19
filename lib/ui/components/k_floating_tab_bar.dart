import 'dart:math' as math;

import 'package:koshya/app/navigation_state.dart';
import 'package:koshya/ui/components/k_glass.dart';
import 'package:koshya/ui/components/k_interactive_surface.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:lucide_icons_flutter/lucide_icons_400.dart';
import 'package:material_ui/material_ui.dart';

/// Floating bottom navigation bar matching Design refresh v2 (amended 2026-12-19).
///
/// Default layout (text scale <= 1.3 and enough width): detached `60` dp
/// [KGlass] pill (`20` side margin, `16` above bottom inset) where the active
/// tab expands to icon + `12 w600` label on a [KColors.navBead] pill with an
/// icon pop (`<= 300 ms`, [KMotion.pop]), inactive tabs are icon-only with
/// `Semantics` labels and tooltips, and the `60` dp ink Add button sits
/// detached at the right with an `8` dp gap.
///
/// Fallback layout (text scale > 1.3 or narrow width such as `320` dp):
/// always-labelled equal-width tabs inside a single [KGlass] pill with a
/// centre `52` dp Add button so every target stays `>= 48` dp with `>= 8` dp
/// gaps and zero overflow.
class KFloatingTabBar extends StatefulWidget {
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

  @override
  State<KFloatingTabBar> createState() => _KFloatingTabBarState();
}

class _KFloatingTabBarState extends State<KFloatingTabBar>
    with SingleTickerProviderStateMixin {
  static const double _pressScale = 0.97;
  static const double _iconPopStartScale = 0.85;
  static const double _maxExpandingTextScale = 1.3;
  static const List<KoshyaTab> _tabs = [
    KoshyaTab.home,
    KoshyaTab.activity,
    KoshyaTab.insights,
    KoshyaTab.more,
  ];

  late final AnimationController _expandController;
  late int _fromIndex;
  late int _toIndex;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _fromIndex = _tabs.indexOf(widget.selectedTab).clamp(0, _tabs.length - 1);
    _toIndex = _fromIndex;
    _expandController = AnimationController(
      vsync: this,
      duration: KMotion.fastOut + KMotion.fastIn,
      value: 1.0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void didUpdateWidget(KFloatingTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextIdx = _tabs
        .indexOf(widget.selectedTab)
        .clamp(0, _tabs.length - 1);
    if (nextIdx != _toIndex) {
      _reduceMotion = MediaQuery.disableAnimationsOf(context);
      if (_reduceMotion) {
        _fromIndex = nextIdx;
        _toIndex = nextIdx;
        _expandController.value = 1.0;
      } else {
        _fromIndex = _toIndex;
        _toIndex = nextIdx;
        _expandController.duration = KMotion.fastOut + KMotion.fastIn;
        _expandController.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _expandController.dispose();
    super.dispose();
  }

  IconData _iconFor(KoshyaTab tab, {required bool active}) {
    if (active) {
      return switch (tab) {
        KoshyaTab.home => LucideIcons400.house,
        KoshyaTab.activity => LucideIcons400.arrowUpDown,
        KoshyaTab.insights => LucideIcons400.chartColumn,
        KoshyaTab.more => LucideIcons400.ellipsis,
      };
    }
    return switch (tab) {
      KoshyaTab.home => LucideIcons300.house,
      KoshyaTab.activity => LucideIcons300.arrowUpDown,
      KoshyaTab.insights => LucideIcons300.chartColumn,
      KoshyaTab.more => LucideIcons300.ellipsis,
    };
  }

  double _measureLongestLabelWidth(BuildContext context) {
    final textScaler = MediaQuery.textScalerOf(context);
    final textDirection = Directionality.of(context);
    final style = KText.caption.copyWith(fontWeight: FontWeight.w600);
    var maxW = 0.0;
    for (final tab in _tabs) {
      final painter = TextPainter(
        text: TextSpan(text: tab.label, style: style),
        maxLines: 1,
        textDirection: textDirection,
        textScaler: textScaler,
      )..layout();
      if (painter.width > maxW) maxW = painter.width;
      painter.dispose();
    }
    return maxW.ceilToDouble();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        final detachedPillInnerWidth =
            constraints.maxWidth -
            KSpace.xl * 2 -
            KSize.addFab -
            KSpace.sm -
            KSpace.xs * 2;
        final longestLabel = _measureLongestLabelWidth(context);
        // Active pill holds left/right pad (sm * 2) + icon (xl) + gap (xs) + label.
        final activeNeededWidth =
            KSpace.sm * 2 + KSpace.xl + KSpace.xs + longestLabel;
        final minExpandingInnerWidth =
            KSize.touchMin * (_tabs.length - 1) +
            KSpace.sm * (_tabs.length - 1) +
            activeNeededWidth;

        final useExpanding =
            textScale <= _maxExpandingTextScale &&
            detachedPillInnerWidth >= minExpandingInnerWidth;

        if (useExpanding) {
          return _buildExpandingDetached(
            bottomInset: bottomInset,
            innerWidth: detachedPillInnerWidth,
          );
        }
        return _buildAlwaysLabelledFallback(bottomInset: bottomInset);
      },
    );
  }

  Widget _buildExpandingDetached({
    required double bottomInset,
    required double innerWidth,
  }) {
    const gap = KSpace.sm;
    const inactiveWidth = KSize.touchMin;
    final activeWidth = math.max(
      inactiveWidth,
      innerWidth -
          inactiveWidth * (_tabs.length - 1) -
          gap * (_tabs.length - 1),
    );

    return Padding(
      key: const ValueKey<String>('k_tabbar_expanding'),
      padding: EdgeInsets.only(
        left: KSpace.xl,
        right: KSpace.xl,
        bottom: bottomInset + KSize.tabBarOffset,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: KGlass(
              borderRadius: BorderRadius.circular(KRadius.pill),
              child: Container(
                height: KSize.tabBar,
                padding: const EdgeInsets.all(KSpace.xs),
                alignment: Alignment.center,
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: _expandController,
                    builder: (context, _) {
                      final raw = _reduceMotion ? 1.0 : _expandController.value;
                      final totalMs =
                          (KMotion.fastOut + KMotion.fastIn).inMilliseconds;
                      final exitShare =
                          KMotion.fastOut.inMilliseconds / totalMs;
                      final widthT = _reduceMotion
                          ? 1.0
                          : KMotion.apple.transform(raw);
                      final outgoingLabelOpacity =
                          _reduceMotion || raw >= exitShare
                          ? 0.0
                          : 1.0 -
                                KMotion.exit.transform(
                                  (raw / exitShare).clamp(0.0, 1.0),
                                );
                      final incomingLabelOpacity = _reduceMotion
                          ? 1.0
                          : (raw <= exitShare
                                ? 0.0
                                : KMotion.enter.transform(
                                    ((raw - exitShare) / (1.0 - exitShare))
                                        .clamp(0.0, 1.0),
                                  ));
                      return Row(
                        children: [
                          for (var i = 0; i < _tabs.length; i++) ...[
                            if (i > 0) const SizedBox(width: gap),
                            SizedBox(
                              width: _tabWidthFor(
                                index: i,
                                t: widthT,
                                inactiveWidth: inactiveWidth,
                                activeWidth: activeWidth,
                              ),
                              height: KSize.touchMin,
                              child: _ExpandingTabItem(
                                tab: _tabs[i],
                                icon: _iconFor(
                                  _tabs[i],
                                  active: _tabs[i] == widget.selectedTab,
                                ),
                                selected: _tabs[i] == widget.selectedTab,
                                labelOpacity: i == _toIndex
                                    ? incomingLabelOpacity
                                    : (i == _fromIndex && _fromIndex != _toIndex
                                          ? outgoingLabelOpacity
                                          : 0.0),
                                showLabelSlot:
                                    i == _toIndex ||
                                    (i == _fromIndex &&
                                        _fromIndex != _toIndex &&
                                        outgoingLabelOpacity > 0.0),
                                reduceMotion: _reduceMotion,
                                pressScale: _pressScale,
                                iconPopStartScale: _iconPopStartScale,
                                onTap: () => widget.onSelectTab(_tabs[i]),
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: KSpace.sm),
          _AddActionButton(
            size: KSize.addFab,
            focusNode: widget.addButtonFocusNode,
            pressScale: _pressScale,
            showShadow: true,
            onPressed: widget.onAddPressed,
          ),
        ],
      ),
    );
  }

  double _tabWidthFor({
    required int index,
    required double t,
    required double inactiveWidth,
    required double activeWidth,
  }) {
    final fromW = index == _fromIndex ? activeWidth : inactiveWidth;
    final toW = index == _toIndex ? activeWidth : inactiveWidth;
    return fromW + (toW - fromW) * t;
  }

  Widget _buildAlwaysLabelledFallback({required double bottomInset}) {
    return Padding(
      key: const ValueKey<String>('k_tabbar_fallback'),
      padding: EdgeInsets.only(
        left: KSpace.md,
        right: KSpace.md,
        bottom: bottomInset + KSize.tabBarOffset,
      ),
      child: KGlass(
        borderRadius: BorderRadius.circular(KRadius.pill),
        child: Container(
          constraints: const BoxConstraints(minHeight: KSize.tabBar),
          padding: const EdgeInsets.symmetric(
            horizontal: KSpace.sm,
            vertical: KSpace.xs,
          ),
          child: Row(
            children: [
              Expanded(
                child: _FallbackTabItem(
                  label: KoshyaTab.home.label,
                  icon: _iconFor(
                    KoshyaTab.home,
                    active: widget.selectedTab == KoshyaTab.home,
                  ),
                  selected: widget.selectedTab == KoshyaTab.home,
                  pressScale: _pressScale,
                  onTap: () => widget.onSelectTab(KoshyaTab.home),
                ),
              ),
              const SizedBox(width: KSpace.sm),
              Expanded(
                child: _FallbackTabItem(
                  label: KoshyaTab.activity.label,
                  icon: _iconFor(
                    KoshyaTab.activity,
                    active: widget.selectedTab == KoshyaTab.activity,
                  ),
                  selected: widget.selectedTab == KoshyaTab.activity,
                  pressScale: _pressScale,
                  onTap: () => widget.onSelectTab(KoshyaTab.activity),
                ),
              ),
              const SizedBox(width: KSpace.sm),
              _AddActionButton(
                size: KSize.button,
                focusNode: widget.addButtonFocusNode,
                pressScale: _pressScale,
                showShadow: false,
                onPressed: widget.onAddPressed,
              ),
              const SizedBox(width: KSpace.sm),
              Expanded(
                child: _FallbackTabItem(
                  label: KoshyaTab.insights.label,
                  icon: _iconFor(
                    KoshyaTab.insights,
                    active: widget.selectedTab == KoshyaTab.insights,
                  ),
                  selected: widget.selectedTab == KoshyaTab.insights,
                  pressScale: _pressScale,
                  onTap: () => widget.onSelectTab(KoshyaTab.insights),
                ),
              ),
              const SizedBox(width: KSpace.sm),
              Expanded(
                child: _FallbackTabItem(
                  label: KoshyaTab.more.label,
                  icon: _iconFor(
                    KoshyaTab.more,
                    active: widget.selectedTab == KoshyaTab.more,
                  ),
                  selected: widget.selectedTab == KoshyaTab.more,
                  pressScale: _pressScale,
                  onTap: () => widget.onSelectTab(KoshyaTab.more),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExpandingTabItem extends StatelessWidget {
  const _ExpandingTabItem({
    required this.tab,
    required this.icon,
    required this.selected,
    required this.labelOpacity,
    required this.showLabelSlot,
    required this.reduceMotion,
    required this.pressScale,
    required this.iconPopStartScale,
    required this.onTap,
  });

  final KoshyaTab tab;
  final IconData icon;
  final bool selected;
  final double labelOpacity;
  final bool showLabelSlot;
  final bool reduceMotion;
  final double pressScale;
  final double iconPopStartScale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final iconWidget = Icon(
      icon,
      size: KSpace.xl,
      color: selected ? KColors.ink : KColors.textSecondary,
    );

    final animatedIcon = selected && !reduceMotion
        ? TweenAnimationBuilder<double>(
            key: ValueKey<String>('pop_${tab.name}_on'),
            tween: Tween<double>(begin: iconPopStartScale, end: 1.0),
            duration: KMotion.baseIn,
            curve: KMotion.pop,
            builder: (context, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: iconWidget,
          )
        : iconWidget;

    final surface = Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      excludeSemantics: true,
      child: KInteractiveSurface(
        onTap: onTap,
        pressScale: pressScale,
        minWidth: KSize.touchMin,
        minHeight: KSize.touchMin,
        borderRadius: BorderRadius.circular(KRadius.pill),
        builder: (context, state) {
          final bg = selected
              ? (state.pressed ? KColors.silver : KColors.navBead)
              : (state.pressed ? KColors.surfaceMuted : KColors.transparent);
          return Container(
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(KRadius.pill),
              border: state.focused
                  ? Border.all(color: KColors.ink, width: KStroke.focus)
                  : null,
            ),
            alignment: Alignment.center,
            padding: EdgeInsets.symmetric(
              horizontal: selected ? KSpace.sm : KSpace.xs,
            ),
            child: ClipRect(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  animatedIcon,
                  if (showLabelSlot)
                    Flexible(
                      child: Padding(
                        padding: const EdgeInsets.only(left: KSpace.xs),
                        child: FadeTransition(
                          opacity: AlwaysStoppedAnimation<double>(labelOpacity),
                          child: Text(
                            tab.label,
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.clip,
                            style: KText.caption.copyWith(
                              fontWeight: FontWeight.w600,
                              color: KColors.ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );

    if (selected) return surface;
    return Tooltip(
      message: tab.label,
      excludeFromSemantics: true,
      child: surface,
    );
  }
}

class _FallbackTabItem extends StatelessWidget {
  const _FallbackTabItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.pressScale,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final double pressScale;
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
        pressScale: pressScale,
        minWidth: KSize.touchMin,
        minHeight: KSize.touchMin,
        borderRadius: BorderRadius.circular(KRadius.pill),
        builder: (context, state) {
          final bg = selected
              ? (state.pressed ? KColors.silver : KColors.navBead)
              : (state.pressed ? KColors.surfaceMuted : KColors.transparent);
          final fg = selected ? KColors.ink : KColors.textSecondary;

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
              color: bg,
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
                  style: KText.caption.copyWith(
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: fg,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _AddActionButton extends StatelessWidget {
  const _AddActionButton({
    required this.size,
    required this.pressScale,
    required this.showShadow,
    required this.onPressed,
    this.focusNode,
  });

  final double size;
  final double pressScale;
  final bool showShadow;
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
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(KRadius.pill),
            boxShadow: showShadow
                ? const [
                    BoxShadow(
                      color: KColors.glassShadow,
                      offset: Offset(0, KSpace.sm),
                      blurRadius: KSpace.xxl,
                    ),
                  ]
                : null,
          ),
          child: KInteractiveSurface(
            onTap: onPressed,
            pressScale: pressScale,
            minWidth: size,
            minHeight: size,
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
                    width: size,
                    height: size,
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
                      LucideIcons400.plus,
                      size: KSpace.xxl,
                      color: KColors.onInk,
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
