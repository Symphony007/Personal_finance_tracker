import 'dart:math' as math;

import 'package:koshya/app/navigation_state.dart';
import 'package:koshya/ui/components/k_glass.dart';
import 'package:koshya/ui/components/k_icon.dart';
import 'package:koshya/ui/components/k_interactive_surface.dart';
import 'package:koshya/ui/components/k_surfaces.dart';
import 'package:koshya/ui/tokens/tokens.dart';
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
    this.swipePage,
  });

  final KoshyaTab selectedTab;
  final ValueChanged<KoshyaTab> onSelectTab;
  final VoidCallback onAddPressed;
  final FocusNode? addButtonFocusNode;

  /// Optional continuous tab index (`0.0 .. 3.0`) provided while the user is
  /// actively swiping between tabs so the pill and indicator follow 1:1.
  final double? swipePage;

  @override
  State<KFloatingTabBar> createState() => _KFloatingTabBarState();
}

class _KFloatingTabBarState extends State<KFloatingTabBar>
    with SingleTickerProviderStateMixin {
  static const double _pressScale = 0.97;
  static const double _fabPressScale = 0.90;
  static const double _maxExpandingTextScale = 1.3;
  static const double _activeFlex = 2.3;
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
      duration: KMotion.tabExpand,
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
    if (oldWidget.swipePage != null && widget.swipePage == null) {
      // Coming off a live finger swipe: snap directly to the settled tab
      // without replaying an extra transition animation.
      _fromIndex = nextIdx;
      _toIndex = nextIdx;
      _expandController.value = 1.0;
      return;
    }
    if (widget.swipePage != null) {
      _fromIndex = nextIdx;
      _toIndex = nextIdx;
      _expandController.value = 1.0;
      return;
    }
    if (nextIdx != _toIndex) {
      _reduceMotion = MediaQuery.disableAnimationsOf(context);
      if (_reduceMotion) {
        _fromIndex = nextIdx;
        _toIndex = nextIdx;
        _expandController.value = 1.0;
      } else {
        _fromIndex = _toIndex;
        _toIndex = nextIdx;
        _expandController.duration = KMotion.tabExpand;
        _expandController.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _expandController.dispose();
    super.dispose();
  }

  String _iconNameFor(KoshyaTab tab) {
    return switch (tab) {
      KoshyaTab.home => 'home',
      KoshyaTab.activity => 'list',
      KoshyaTab.insights => 'chart',
      KoshyaTab.more => 'more',
    };
  }

  double _measureLongestLabelWidth(BuildContext context) {
    final textScaler = MediaQuery.textScalerOf(context);
    final textDirection = Directionality.of(context);
    final style = KText.tabLabel;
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
        final longestLabel = _measureLongestLabelWidth(context);
        // Active pill holds left/right pad (sm * 2) + icon (22) + gap (6) + label.
        final activeNeededWidth =
            KSpace.sm * 2 +
            KGlassMetrics.tabIconSize +
            KGlassMetrics.tabBarInnerPad +
            longestLabel;

        double innerWidthFor(double sidePad, double fabGap) =>
            constraints.maxWidth -
            sidePad * 2 -
            KSize.addFab -
            fabGap -
            KGlassMetrics.tabBarInnerPad * 2;

        double minInnerWidthFor(double innerGap) =>
            KSize.touchMin * (_tabs.length - 1) +
            innerGap * (_tabs.length - 1) +
            activeNeededWidth;

        final exactInnerWidth = innerWidthFor(
          KSpace.xl,
          KGlassMetrics.tabBarGap,
        );
        final compactInnerWidth = innerWidthFor(KSpace.md, KSpace.sm);

        if (textScale <= _maxExpandingTextScale) {
          if (exactInnerWidth >= minInnerWidthFor(KSpace.xs)) {
            return _buildExpandingDetached(
              bottomInset: bottomInset,
              innerWidth: exactInnerWidth,
              sidePad: KSpace.xl,
              fabGap: KGlassMetrics.tabBarGap,
              innerGap: KSpace.xs,
            );
          }
          // Narrower phones (e.g. 360–379 dp such as 1264 px @ 560 dpi = 361 dp)
          // keep the detached Figma pill + right Add FAB with tighter side margin.
          if (compactInnerWidth >= minInnerWidthFor(0.0)) {
            return _buildExpandingDetached(
              bottomInset: bottomInset,
              innerWidth: compactInnerWidth,
              sidePad: KSpace.md,
              fabGap: KSpace.sm,
              innerGap: 0.0,
            );
          }
        }
        return _buildAlwaysLabelledFallback(bottomInset: bottomInset);
      },
    );
  }

  Widget _buildExpandingDetached({
    required double bottomInset,
    required double innerWidth,
    required double sidePad,
    required double fabGap,
    required double innerGap,
  }) {
    // Match source `2.3fr` active vs `1fr` inactive while keeping >= 48 dp.
    final available = math.max(0.0, innerWidth - innerGap * (_tabs.length - 1));
    final flexTotal = _activeFlex + (_tabs.length - 1);
    final rawInactive = available / flexTotal;
    final inactiveWidth = math.max(KSize.touchMin, rawInactive);
    final activeWidth = math.max(
      inactiveWidth,
      available - inactiveWidth * (_tabs.length - 1),
    );

    return Padding(
      key: const ValueKey<String>('k_tabbar_expanding'),
      padding: EdgeInsets.only(
        left: sidePad,
        right: sidePad,
        bottom: math.max(KGlassMetrics.tabBarBottom, bottomInset + KSpace.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: KGlass(
              variant: KGlassVariant.tabBar,
              borderRadius: BorderRadius.circular(KRadius.pill),
              child: Container(
                height: KSize.tabBar,
                padding: const EdgeInsets.all(KGlassMetrics.tabBarInnerPad),
                alignment: Alignment.center,
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: _expandController,
                    builder: (context, _) {
                      final dragPage = widget.swipePage;
                      if (dragPage != null) {
                        final clamped = dragPage.clamp(
                          0.0,
                          (_tabs.length - 1).toDouble(),
                        );
                        final floorIdx = clamped.floor().clamp(
                          0,
                          _tabs.length - 1,
                        );
                        final ceilIdx = clamped.ceil().clamp(
                          0,
                          _tabs.length - 1,
                        );
                        final frac = (clamped - floorIdx).clamp(0.0, 1.0);
                        final activeIdx = clamped.round().clamp(
                          0,
                          _tabs.length - 1,
                        );

                        double weightFor(int i) {
                          if (floorIdx == ceilIdx) {
                            return i == floorIdx ? 1.0 : 0.0;
                          }
                          if (i == floorIdx) return 1.0 - frac;
                          if (i == ceilIdx) return frac;
                          return 0.0;
                        }

                        double dragLabelOpacity(int i) {
                          if (floorIdx == ceilIdx) {
                            return i == floorIdx ? 1.0 : 0.0;
                          }
                          if (i == floorIdx) {
                            return frac <= 0.45 ? 1.0 - (frac / 0.45) : 0.0;
                          }
                          if (i == ceilIdx) {
                            return frac >= 0.55 ? (frac - 0.55) / 0.45 : 0.0;
                          }
                          return 0.0;
                        }

                        return Row(
                          children: [
                            for (var i = 0; i < _tabs.length; i++) ...[
                              if (i > 0 && innerGap > 0)
                                SizedBox(width: innerGap),
                              SizedBox(
                                width:
                                    inactiveWidth +
                                    (activeWidth - inactiveWidth) *
                                        weightFor(i),
                                height: KSize.touchMin,
                                child: _ExpandingTabItem(
                                  tab: _tabs[i],
                                  iconName: _iconNameFor(_tabs[i]),
                                  selected: i == activeIdx,
                                  beadProgress: weightFor(i),
                                  labelOpacity: dragLabelOpacity(i),
                                  showLabelSlot: dragLabelOpacity(i) > 0.0,
                                  reduceMotion: true,
                                  pressScale: _pressScale,
                                  onTap: () => widget.onSelectTab(_tabs[i]),
                                ),
                              ),
                            ],
                          ],
                        );
                      }

                      final raw = _reduceMotion ? 1.0 : _expandController.value;
                      final widthT = _reduceMotion
                          ? 1.0
                          : KMotion.apple.transform(raw);
                      final exitShare =
                          KMotion.fastOut.inMilliseconds /
                          KMotion.tabExpand.inMilliseconds;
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
                            if (i > 0 && innerGap > 0)
                              SizedBox(width: innerGap),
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
                                iconName: _iconNameFor(_tabs[i]),
                                selected: _tabs[i] == widget.selectedTab,
                                beadProgress: i == _toIndex
                                    ? widthT
                                    : (i == _fromIndex && _fromIndex != _toIndex
                                          ? 1.0 - widthT
                                          : 0.0),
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
          SizedBox(width: fabGap),
          _AddActionButton(
            size: KSize.addFab,
            focusNode: widget.addButtonFocusNode,
            pressScale: _fabPressScale,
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
    final activeTab = widget.swipePage != null
        ? _tabs[widget.swipePage!.round().clamp(0, _tabs.length - 1)]
        : widget.selectedTab;
    return Padding(
      key: const ValueKey<String>('k_tabbar_fallback'),
      padding: EdgeInsets.only(
        left: KSpace.md,
        right: KSpace.md,
        bottom: math.max(KGlassMetrics.tabBarBottom, bottomInset + KSpace.md),
      ),
      child: KGlass(
        variant: KGlassVariant.tabBar,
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
                  iconName: _iconNameFor(KoshyaTab.home),
                  selected: activeTab == KoshyaTab.home,
                  pressScale: _pressScale,
                  onTap: () => widget.onSelectTab(KoshyaTab.home),
                ),
              ),
              const SizedBox(width: KSpace.sm),
              Expanded(
                child: _FallbackTabItem(
                  label: KoshyaTab.activity.label,
                  iconName: _iconNameFor(KoshyaTab.activity),
                  selected: activeTab == KoshyaTab.activity,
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
                  iconName: _iconNameFor(KoshyaTab.insights),
                  selected: activeTab == KoshyaTab.insights,
                  pressScale: _pressScale,
                  onTap: () => widget.onSelectTab(KoshyaTab.insights),
                ),
              ),
              const SizedBox(width: KSpace.sm),
              Expanded(
                child: _FallbackTabItem(
                  label: KoshyaTab.more.label,
                  iconName: _iconNameFor(KoshyaTab.more),
                  selected: activeTab == KoshyaTab.more,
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
    required this.iconName,
    required this.selected,
    required this.beadProgress,
    required this.labelOpacity,
    required this.showLabelSlot,
    required this.reduceMotion,
    required this.pressScale,
    required this.onTap,
  });

  final KoshyaTab tab;
  final String iconName;
  final bool selected;
  final double beadProgress;
  final double labelOpacity;
  final bool showLabelSlot;
  final bool reduceMotion;
  final double pressScale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final iconWidget = KIcon(
      iconName,
      size: KGlassMetrics.tabIconSize,
      strokeWidth: selected ? 1.9 : 1.5,
      duo: selected,
      color: selected ? p.ink : p.textSecondary,
    );

    final animatedIcon = selected && !reduceMotion
        ? TweenAnimationBuilder<double>(
            key: ValueKey<String>('pop_${tab.name}_on'),
            tween: Tween<double>(begin: 0.0, end: 1.0),
            duration: KMotion.tabIconPop,
            curve: Curves.linear,
            builder: (context, t, child) {
              // CSS iconPop: 0% scale(.7) y=3 -> 55% scale(1.18) y=-2 -> 100% 1.0/0
              final double scale;
              final double dy;
              if (t < 0.55) {
                final u = KMotion.pop.transform(t / 0.55);
                scale = 0.70 + (1.18 - 0.70) * u;
                dy = 3.0 + (-2.0 - 3.0) * u;
              } else {
                final u = KMotion.apple.transform((t - 0.55) / 0.45);
                scale = 1.18 + (1.0 - 1.18) * u;
                dy = -2.0 + (0.0 - -2.0) * u;
              }
              return Transform.translate(
                offset: Offset(0, dy),
                child: Transform.scale(scale: scale, child: child),
              );
            },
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
          final radius = BorderRadius.circular(KRadius.pill);
          final innerRow = Container(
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
                        padding: const EdgeInsets.only(
                          left: KGlassMetrics.tabBarInnerPad,
                        ),
                        child: FadeTransition(
                          opacity: AlwaysStoppedAnimation<double>(labelOpacity),
                          child: Text(
                            tab.label,
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.clip,
                            style: KText.tabLabel.copyWith(color: p.ink),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );

          final beadOpacity = beadProgress.clamp(0.0, 1.0);
          final beadScale = 0.75 + 0.25 * beadOpacity;
          final showBead = beadOpacity > 0.001;

          return Stack(
            fit: StackFit.expand,
            children: [
              if (showBead)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Opacity(
                      key: ValueKey<String>('k_tab_bead_${tab.name}'),
                      opacity: beadOpacity,
                      child: Transform.scale(
                        scale: beadScale,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: selected && state.pressed
                                ? p.silver
                                : p.navBead,
                            borderRadius: radius,
                            boxShadow: [
                              BoxShadow(
                                color: p.navBeadShadow,
                                offset: const Offset(0, 2),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                          child: KInsetHighlight(
                            borderRadius: radius,
                            ringColor: p.navBeadRing,
                            topColor: p.navBeadInsetTop,
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: !showBead && state.pressed
                      ? p.surfaceMuted
                      : KColors.transparent,
                  borderRadius: radius,
                  border: state.focused
                      ? Border.all(color: p.ink, width: KStroke.focus)
                      : null,
                ),
                child: innerRow,
              ),
            ],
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
    required this.iconName,
    required this.selected,
    required this.pressScale,
    required this.onTap,
  });

  final String label;
  final String iconName;
  final bool selected;
  final double pressScale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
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
              ? (state.pressed ? p.silver : p.navBead)
              : (state.pressed ? p.surfaceMuted : KColors.transparent);
          final fg = selected ? p.ink : p.textSecondary;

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
                  ? Border.all(color: p.ink, width: KStroke.focus)
                  : null,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                KIcon(
                  iconName,
                  size: KSpace.xxl,
                  strokeWidth: selected ? 1.9 : 1.5,
                  duo: selected,
                  color: fg,
                ),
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
    final p = context.kColors;
    final radius = BorderRadius.circular(KRadius.pill);
    return Focus(
      focusNode: focusNode,
      child: Semantics(
        button: true,
        label: 'Add transaction',
        excludeSemantics: true,
        child: KInteractiveSurface(
          onTap: onPressed,
          pressScale: pressScale,
          minWidth: size,
          minHeight: size,
          borderRadius: radius,
          builder: (context, state) {
            return KInkSurface(
              borderRadius: radius,
              pressed: state.pressed,
              focused: state.focused,
              showShadow: showShadow,
              child: SizedBox(
                width: size,
                height: size,
                child: Center(
                  child: AnimatedRotation(
                    turns: state.pressed && !state.reduceMotion ? 0.5 : 0.0,
                    duration: state.reduceMotion
                        ? KMotion.reduceMotion
                        : KMotion.baseIn,
                    curve: state.reduceMotion ? Curves.linear : KMotion.apple,
                    child: KIcon(
                      'plus',
                      size: KGlassMetrics.tabBarAddIconSize,
                      strokeWidth: 2.0,
                      color: p.onInk,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
