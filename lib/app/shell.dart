import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/navigation_state.dart';
import 'package:koshya/features/transactions/add_transaction_sheet.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Root navigation shell with app-wide [KAmbientGlow] + [KPaperGrain] (paused
/// during scroll and while any popup/sheet route is open), a persistent
/// swipeable 4-tab `PageView` (warmed up after the first frame so startup stays
/// instant and tab switches never rebuild from scratch), static [KTopFade],
/// synced floating glass tab bar, and back-to-Home handling.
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
  /// When provided, the shell renders them in a swipeable horizontal `PageView`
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
  late final PageController _pageController;
  final Set<int> _warmedTabs = <int>{};

  Timer? _scrollResumeTimer;
  bool _isScrolling = false;
  bool _sheetOpen = false;
  bool _isUserDraggingPager = false;
  double? _swipePage;
  KoshyaTab _lastTab = KoshyaTab.home;
  bool _wasSubRoute = false;
  int _warmupStep = 0;

  @override
  void initState() {
    super.initState();
    _sheetOpen = (widget.popupRouteCount?.value ?? 0) > 0;
    widget.popupRouteCount?.addListener(_handlePopupCountChange);
    _lastTab = ref.read(selectedTabProvider);
    _pageController = PageController(initialPage: _lastTab.index);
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

  double? _currentPageValue(int maxIdx) {
    if (!_pageController.hasClients) return null;
    final pos = _pageController.position;
    if (!pos.hasPixels || !pos.hasViewportDimension) return null;
    final w = pos.viewportDimension;
    if (w <= 0) return null;
    return (pos.pixels / w).clamp(0.0, maxIdx.toDouble());
  }

  bool _handlePagerNotification(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    final pages = widget.tabPages;
    final maxIdx = (pages != null && pages.isNotEmpty) ? pages.length - 1 : 3;

    if (notification is ScrollStartNotification ||
        notification is ScrollUpdateNotification) {
      final hasUserDrag =
          (notification is ScrollStartNotification &&
              notification.dragDetails != null) ||
          (notification is ScrollUpdateNotification &&
              notification.dragDetails != null);
      if (hasUserDrag) {
        // Any user drag immediately takes over, even mid-animation after a tap,
        // so consecutive swipes never get dropped or snap back.
        _isUserDraggingPager = true;
      }
      if (_isUserDraggingPager) {
        final nextPage = _currentPageValue(maxIdx);
        if (nextPage != null && nextPage != _swipePage) {
          setState(() => _swipePage = nextPage);
        }
      }
    } else if (notification is ScrollEndNotification) {
      if (_isUserDraggingPager) {
        final page = _currentPageValue(maxIdx);
        final settledIdx = (page ?? _lastTab.index.toDouble()).round().clamp(
          0,
          maxIdx,
        );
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
    if (!_pageController.hasClients) return;
    final currentPage = _currentPageValue(
      ((widget.tabPages?.length ?? 4) - 1).clamp(0, 3),
    );
    if (currentPage != null && (currentPage - target.index).abs() < 0.01) {
      return;
    }

    _warmedTabs.add(target.index);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!animate || reduceMotion) {
      _isUserDraggingPager = false;
      _pageController.jumpToPage(target.index);
      return;
    }
    unawaited(
      _pageController.animateToPage(
        target.index,
        duration: KMotion.screenIn,
        curve: KMotion.apple,
      ),
    );
  }

  @override
  void dispose() {
    _scrollResumeTimer?.cancel();
    widget.popupRouteCount?.removeListener(_handlePopupCountChange);
    _pageController.dispose();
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
    _isUserDraggingPager = false;
    if (_swipePage != null) {
      setState(() => _swipePage = null);
    }
    ref.read(selectedTabProvider.notifier).select(tab);
    context.go(tab.routePath);
    _syncPagerToTab(tab, animate: !isSubRoute);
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
    final cameFromSubRoute = _wasSubRoute && !isSubRoute;
    _wasSubRoute = isSubRoute;
    final pages = widget.tabPages;

    if (pages != null && pages.isNotEmpty) {
      _warmedTabs.add(selectedTab.index);
      if ((selectedTab != _lastTab || cameFromSubRoute) &&
          !_isUserDraggingPager) {
        _lastTab = selectedTab;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !_isUserDraggingPager) {
            _syncPagerToTab(
              selectedTab,
              animate: !cameFromSubRoute && !isSubRoute,
            );
          }
        });
      }
    }

    final disableSwipe = _sheetOpen || isSubRoute;
    final activeIdx = _swipePage?.round() ?? selectedTab.index;

    final Widget contentLayer;
    if (pages == null || pages.isEmpty) {
      contentLayer = widget.child;
    } else {
      final pager = NotificationListener<ScrollNotification>(
        onNotification: _handlePagerNotification,
        child: PageView.builder(
          key: const ValueKey<String>('k_tab_pager'),
          controller: _pageController,
          itemCount: pages.length,
          physics: disableSwipe
              ? const NeverScrollableScrollPhysics()
              : const PageScrollPhysics(parent: ClampingScrollPhysics()),
          itemBuilder: (context, i) {
            _warmedTabs.add(i);
            final isTabActive = !isSubRoute && i == activeIdx;
            final isTabVisible =
                !isSubRoute &&
                (_swipePage != null
                    ? (i - _swipePage!).abs() < 1.01
                    : i == selectedTab.index);
            return _KeepAliveTabPage(
              child: RepaintBoundary(
                child: IgnorePointer(
                  ignoring: !isTabActive,
                  child: ExcludeSemantics(
                    excluding: !isTabActive,
                    child: TickerMode(
                      enabled:
                          (isTabVisible || _isUserDraggingPager) && !_sheetOpen,
                      child: pages[i],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      );

      // Keep `widget.child` (the ShellRoute Navigator) mounted at all times so
      // `go_router`'s back-button lookup never hits a null navigator key.
      contentLayer = Stack(
        fit: StackFit.expand,
        children: [
          Offstage(offstage: !isSubRoute, child: widget.child),
          Offstage(offstage: isSubRoute, child: pager),
        ],
      );
    }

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

class _KeepAliveTabPage extends StatefulWidget {
  const _KeepAliveTabPage({required this.child});

  final Widget child;

  @override
  State<_KeepAliveTabPage> createState() => _KeepAliveTabPageState();
}

class _KeepAliveTabPageState extends State<_KeepAliveTabPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
