import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/navigation_state.dart';
import 'package:koshya/features/transactions/add_transaction_sheet.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Root navigation shell with app-wide [KAmbientGlow] + [KPaperGrain] (paused
/// during scroll and while any popup/sheet route is open), a persistent
/// swipeable 4-tab horizontal pager (warmed up after the first frame so
/// startup stays instant and tab switches never rebuild from scratch), static
/// [KTopFade], synced floating glass tab bar, and back-to-Home handling.
class KoshyaShell extends ConsumerStatefulWidget {
  const KoshyaShell({
    super.key,
    required this.child,
    this.tabPages,
    this.routeKey,
    this.transitionKind,
    this.popupRouteCount,
  });

  final Widget child;

  /// Optional persistent 4-tab pages `[Home, Activity, Insights, More]`.
  /// When provided, the shell renders them in a swipeable horizontal pager
  /// whose scroll offsets and filters survive swipes, taps, and sub-routes.
  final List<Widget>? tabPages;
  final Object? routeKey;
  final KNavTransitionKind? transitionKind;
  final ValueNotifier<int>? popupRouteCount;

  @override
  ConsumerState<KoshyaShell> createState() => _KoshyaShellState();
}

class _KoshyaShellState extends ConsumerState<KoshyaShell> {
  final FocusNode _addButtonFocusNode = FocusNode();
  final ScrollController _pagerController = ScrollController();
  final Set<int> _warmedTabs = <int>{};

  Timer? _scrollResumeTimer;
  bool _isScrolling = false;
  bool _sheetOpen = false;
  bool _isUserDraggingPager = false;
  bool _isProgrammaticScroll = false;
  int _scrollFromIdx = 0;
  int _scrollToIdx = 0;
  int _scrollGen = 0;
  double? _swipePage;
  double _lastViewportWidth = 0;
  KoshyaTab _lastTab = KoshyaTab.home;
  int _warmupStep = 0;

  @override
  void initState() {
    super.initState();
    _sheetOpen = (widget.popupRouteCount?.value ?? 0) > 0;
    widget.popupRouteCount?.addListener(_handlePopupCountChange);
    _lastTab = ref.read(selectedTabProvider);
    _warmedTabs.add(_lastTab.index);
    if (widget.tabPages != null && widget.tabPages!.isNotEmpty) {
      _scheduleNextWarmup();
    }
  }

  /// Prepares the remaining tab trees one per post-frame after frame 1 so
  /// cold start pays zero extra cost and the first tap/swipe never stalls on
  /// first-time build or provider subscriptions.
  void _scheduleNextWarmup() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final pages = widget.tabPages;
      if (pages == null || _warmedTabs.length >= pages.length) return;
      for (var i = 0; i < pages.length; i++) {
        if (!_warmedTabs.contains(i)) {
          setState(() {
            _warmedTabs.add(i);
            _warmupStep++;
          });
          if (_warmupStep < pages.length) {
            _scheduleNextWarmup();
          }
          return;
        }
      }
    });
  }

  @override
  void didUpdateWidget(covariant KoshyaShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.popupRouteCount != widget.popupRouteCount) {
      oldWidget.popupRouteCount?.removeListener(_handlePopupCountChange);
      _sheetOpen = (widget.popupRouteCount?.value ?? 0) > 0;
      widget.popupRouteCount?.addListener(_handlePopupCountChange);
    }
  }

  void _handlePopupCountChange() {
    if (!mounted) return;
    final open = (widget.popupRouteCount?.value ?? 0) > 0;
    if (open != _sheetOpen) {
      setState(() => _sheetOpen = open);
    }
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (notification is ScrollStartNotification ||
        notification is ScrollUpdateNotification) {
      _scrollResumeTimer?.cancel();
      _scrollResumeTimer = null;
      if (!_isScrolling) {
        setState(() => _isScrolling = true);
      }
    } else if (notification is ScrollEndNotification) {
      _scrollResumeTimer?.cancel();
      _scrollResumeTimer = Timer(KMotion.ambientResumeDelay, () {
        if (mounted && _isScrolling) {
          setState(() => _isScrolling = false);
        }
      });
    }
    return false;
  }

  bool _handlePagerNotification(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    final w = _lastViewportWidth;
    if (w <= 0) return false;

    if (notification is ScrollStartNotification) {
      if (notification.dragDetails != null && !_isProgrammaticScroll) {
        _isUserDraggingPager = true;
        final nextPage = (_pagerController.offset / w).clamp(0.0, 3.0);
        if (_swipePage != nextPage) {
          setState(() => _swipePage = nextPage);
        }
      }
    } else if (notification is ScrollUpdateNotification) {
      if (_isUserDraggingPager) {
        final nextPage = (_pagerController.offset / w).clamp(0.0, 3.0);
        if (_swipePage != nextPage) {
          setState(() => _swipePage = nextPage);
        }
      }
    } else if (notification is ScrollEndNotification) {
      if (_isUserDraggingPager) {
        final settledIdx = (_pagerController.offset / w).round().clamp(0, 3);
        final settledTab = KoshyaTab.values[settledIdx];
        final prevTab = ref.read(selectedTabProvider);
        _isUserDraggingPager = false;
        setState(() => _swipePage = null);
        if (settledTab != prevTab) {
          _lastTab = settledTab;
          _warmedTabs.add(settledIdx);
          ref.read(selectedTabProvider.notifier).select(settledTab);
          context.go(settledTab.routePath);
        }
      }
    }
    return false;
  }

  void _syncPagerToTab(KoshyaTab target, {required bool animate}) {
    final w = _lastViewportWidth;
    if (w <= 0 || !_pagerController.hasClients) return;
    final targetOffset = target.index * w;
    if ((_pagerController.offset - targetOffset).abs() < 0.5) return;

    _warmedTabs.add(target.index);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!animate || reduceMotion) {
      _pagerController.jumpTo(targetOffset);
      return;
    }
    final pages = widget.tabPages;
    final maxIdx = (pages != null && pages.isNotEmpty) ? pages.length - 1 : 3;
    final currentIdx = (_pagerController.offset / w).round().clamp(0, maxIdx);
    final gen = ++_scrollGen;
    setState(() {
      _isProgrammaticScroll = true;
      _scrollFromIdx = math.min(currentIdx, target.index);
      _scrollToIdx = math.max(currentIdx, target.index);
    });
    unawaited(
      _pagerController
          .animateTo(
            targetOffset,
            duration: KMotion.screenIn,
            curve: KMotion.apple,
          )
          .whenComplete(() {
            if (mounted && gen == _scrollGen) {
              setState(() => _isProgrammaticScroll = false);
            }
          }),
    );
  }

  @override
  void dispose() {
    _scrollResumeTimer?.cancel();
    widget.popupRouteCount?.removeListener(_handlePopupCountChange);
    _pagerController.dispose();
    _addButtonFocusNode.dispose();
    super.dispose();
  }

  void _selectTab(KoshyaTab tab) {
    final current = ref.read(selectedTabProvider);
    final keyStr = (widget.routeKey ?? current).toString();
    final isSubRoute = _isSubRoutePath(keyStr);
    if (tab == current && !isSubRoute) return;

    _warmedTabs.add(tab.index);
    _lastTab = tab;
    if (_swipePage != null) {
      setState(() => _swipePage = null);
    }
    ref.read(selectedTabProvider.notifier).select(tab);
    context.go(tab.routePath);
    if (!isSubRoute) {
      _syncPagerToTab(tab, animate: true);
    }
  }

  static bool _isSubRoutePath(String path) =>
      path.startsWith('/home/review') ||
      path.startsWith('/activity/detail/') ||
      path.startsWith('/more/categories') ||
      path.startsWith('/more/accounts') ||
      path.startsWith('/more/app-lock') ||
      path.startsWith('/more/database-health') ||
      path.startsWith('/more/privacy') ||
      path.startsWith('/more/about');

  @override
  Widget build(BuildContext context) {
    final selectedTab = ref.watch(selectedTabProvider);
    final effectiveKey = widget.routeKey ?? selectedTab;
    final keyStr = effectiveKey.toString();
    final isSubRoute = _isSubRoutePath(keyStr);
    final pages = widget.tabPages;

    if (pages != null && pages.isNotEmpty) {
      _warmedTabs.add(selectedTab.index);
      if (selectedTab != _lastTab && !_isUserDraggingPager) {
        _lastTab = selectedTab;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !_isUserDraggingPager) {
            _syncPagerToTab(selectedTab, animate: !isSubRoute);
          }
        });
      }
    }

    final contentLayer = (pages == null || pages.isEmpty)
        ? widget.child
        : LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              if (w > 0 && (w - _lastViewportWidth).abs() > 0.5) {
                final hadPreviousWidth = _lastViewportWidth > 0;
                _lastViewportWidth = w;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted || !_pagerController.hasClients) return;
                  final target = selectedTab.index * w;
                  if (!hadPreviousWidth ||
                      (!_isUserDraggingPager &&
                          (_pagerController.offset - target).abs() > 0.5)) {
                    _pagerController.jumpTo(target);
                  }
                });
              }

              final disableSwipe = _sheetOpen || isSubRoute;
              final activeIdx = _swipePage?.round() ?? selectedTab.index;
              final pager = NotificationListener<ScrollNotification>(
                onNotification: _handlePagerNotification,
                child: SingleChildScrollView(
                  key: const ValueKey<String>('k_tab_pager'),
                  controller: _pagerController,
                  scrollDirection: Axis.horizontal,
                  physics: disableSwipe
                      ? const NeverScrollableScrollPhysics()
                      : const PageScrollPhysics(
                          parent: ClampingScrollPhysics(),
                        ),
                  child: Row(
                    children: [
                      for (var i = 0; i < pages.length; i++)
                        SizedBox(
                          width: w,
                          height: constraints.maxHeight,
                          child: _warmedTabs.contains(i)
                              ? (() {
                                  final isTabVisible =
                                      !isSubRoute &&
                                      (_swipePage != null
                                          ? (i - _swipePage!).abs() < 1.01
                                          : _isProgrammaticScroll
                                          ? (i >= _scrollFromIdx &&
                                                i <= _scrollToIdx)
                                          : i == selectedTab.index);
                                  return Offstage(
                                    offstage: !isTabVisible,
                                    child: RepaintBoundary(
                                      child: IgnorePointer(
                                        ignoring: isSubRoute || i != activeIdx,
                                        child: ExcludeSemantics(
                                          excluding:
                                              isSubRoute || i != activeIdx,
                                          child: TickerMode(
                                            enabled:
                                                isTabVisible && !_sheetOpen,
                                            child: pages[i],
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                })()
                              : const SizedBox.shrink(),
                        ),
                    ],
                  ),
                ),
              );

              // Keep `widget.child` (the ShellRoute Navigator) mounted at all
              // times so `go_router`'s back-button lookup never hits a null
              // `shellNavigatorKey.currentState`.
              return Stack(
                fit: StackFit.expand,
                children: [
                  Offstage(offstage: !isSubRoute, child: widget.child),
                  Offstage(offstage: isSubRoute, child: pager),
                ],
              );
            },
          );

    return PopScope(
      canPop: selectedTab == KoshyaTab.home && !isSubRoute,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (isSubRoute && context.canPop()) {
          context.pop();
        } else if (selectedTab != KoshyaTab.home) {
          _selectTab(KoshyaTab.home);
        }
      },
      child: Scaffold(
        body: KAmbientGlow(
          paused: _isScrolling || _sheetOpen,
          child: Stack(
            children: [
              Positioned.fill(
                child: NotificationListener<ScrollNotification>(
                  onNotification: _handleScrollNotification,
                  child: contentLayer,
                ),
              ),
              const Positioned(top: 0, left: 0, right: 0, child: KTopFade()),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: KFloatingTabBar(
                  selectedTab: selectedTab,
                  swipePage: _swipePage,
                  onSelectTab: _selectTab,
                  addButtonFocusNode: _addButtonFocusNode,
                  onAddPressed: () => showAddTransactionSheet(
                    context,
                    returnFocusTo: _addButtonFocusNode,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
