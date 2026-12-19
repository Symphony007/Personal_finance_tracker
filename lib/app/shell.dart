import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/navigation_state.dart';
import 'package:koshya/features/transactions/add_transaction_sheet.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Root navigation shell with app-wide [KAmbientGlow] (paused during scroll
/// and while any popup/sheet route is open), sequential fade-through tab
/// switching, floating glass tab bar, and back-to-Home handling.
class KoshyaShell extends ConsumerStatefulWidget {
  const KoshyaShell({super.key, required this.child, this.popupRouteCount});

  final Widget child;
  final ValueNotifier<int>? popupRouteCount;

  @override
  ConsumerState<KoshyaShell> createState() => _KoshyaShellState();
}

class _KoshyaShellState extends ConsumerState<KoshyaShell> {
  final FocusNode _addButtonFocusNode = FocusNode();
  Timer? _scrollResumeTimer;
  bool _isScrolling = false;
  bool _sheetOpen = false;

  @override
  void initState() {
    super.initState();
    _sheetOpen = (widget.popupRouteCount?.value ?? 0) > 0;
    widget.popupRouteCount?.addListener(_handlePopupCountChange);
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

  @override
  void dispose() {
    _scrollResumeTimer?.cancel();
    widget.popupRouteCount?.removeListener(_handlePopupCountChange);
    _addButtonFocusNode.dispose();
    super.dispose();
  }

  void _selectTab(KoshyaTab tab) {
    if (tab == ref.read(selectedTabProvider)) return;
    ref.read(selectedTabProvider.notifier).select(tab);
    context.go(tab.routePath);
  }

  @override
  Widget build(BuildContext context) {
    final selectedTab = ref.watch(selectedTabProvider);

    return PopScope(
      canPop: selectedTab == KoshyaTab.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && selectedTab != KoshyaTab.home) {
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
                  child: _TabFadeThrough(
                    tabKey: selectedTab,
                    child: widget.child,
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: KFloatingTabBar(
                  selectedTab: selectedTab,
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

/// Sequential fade-through switcher: outgoing tab fades out completely over
/// [KMotion.baseOut] (160 ms) BEFORE incoming tab mounts and fades in over
/// [KMotion.baseIn] (220 ms). Never renders old and new page text at once.
class _TabFadeThrough extends StatefulWidget {
  const _TabFadeThrough({required this.tabKey, required this.child});

  final KoshyaTab tabKey;
  final Widget child;

  @override
  State<_TabFadeThrough> createState() => _TabFadeThroughState();
}

class _TabFadeThroughState extends State<_TabFadeThrough>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Widget _displayedChild;
  late KoshyaTab _displayedTab;
  Widget? _pendingChild;
  KoshyaTab? _pendingTab;
  bool _exiting = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _displayedChild = widget.child;
    _displayedTab = widget.tabKey;
    _controller = AnimationController(
      vsync: this,
      duration: KMotion.baseIn,
      value: 1.0,
    )..addStatusListener(_handleStatus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
  }

  void _handleStatus(AnimationStatus status) {
    if (!mounted) return;
    if (_exiting && status == AnimationStatus.dismissed) {
      setState(() {
        _exiting = false;
        _displayedChild = _pendingChild ?? widget.child;
        _displayedTab = _pendingTab ?? widget.tabKey;
        _pendingChild = null;
        _pendingTab = null;
        _controller.duration = KMotion.baseIn;
      });
      _controller.forward(from: 0.0);
    }
  }

  @override
  void didUpdateWidget(_TabFadeThrough oldWidget) {
    super.didUpdateWidget(oldWidget);
    _reduceMotion = MediaQuery.disableAnimationsOf(context);

    if (widget.tabKey == _displayedTab && !_exiting) {
      // Same tab updated (e.g. rebuild); keep in sync without restarting fade.
      _displayedChild = widget.child;
      return;
    }

    if (widget.tabKey == _displayedTab && _exiting) {
      // Interrupted back to the currently displayed tab.
      _pendingChild = null;
      _pendingTab = null;
      _exiting = false;
      _controller.duration = KMotion.baseIn;
      _controller.forward();
      return;
    }

    if (_reduceMotion) {
      _pendingChild = null;
      _pendingTab = null;
      _exiting = false;
      _displayedChild = widget.child;
      _displayedTab = widget.tabKey;
      _controller.value = 1.0;
      return;
    }

    _pendingChild = widget.child;
    _pendingTab = widget.tabKey;
    if (!_exiting) {
      _exiting = true;
      _controller.reverseDuration = KMotion.baseOut;
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_handleStatus);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curve = _reduceMotion
        ? Curves.linear
        : (_exiting ? KMotion.exit.flipped : KMotion.enter);
    return FadeTransition(
      opacity: CurvedAnimation(parent: _controller, curve: curve),
      child: KeyedSubtree(
        key: ValueKey<KoshyaTab>(_displayedTab),
        child: _displayedChild,
      ),
    );
  }
}
