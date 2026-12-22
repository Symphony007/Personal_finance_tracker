import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/navigation_state.dart';
import 'package:koshya/features/transactions/add_transaction_sheet.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Root navigation shell with app-wide [KAmbientGlow] + [KPaperGrain] (paused
/// during scroll and while any popup/sheet route is open), simultaneous
/// View-Transition-style [KScreenTransition], static [KTopFade], floating glass
/// tab bar, and back-to-Home handling.
class KoshyaShell extends ConsumerStatefulWidget {
  const KoshyaShell({
    super.key,
    required this.child,
    this.routeKey,
    this.transitionKind,
    this.popupRouteCount,
  });

  final Widget child;
  final Object? routeKey;
  final KNavTransitionKind? transitionKind;
  final ValueNotifier<int>? popupRouteCount;

  @override
  ConsumerState<KoshyaShell> createState() => _KoshyaShellState();
}

class _KoshyaShellState extends ConsumerState<KoshyaShell> {
  final FocusNode _addButtonFocusNode = FocusNode();
  Timer? _scrollResumeTimer;
  bool _isScrolling = false;
  bool _sheetOpen = false;
  KoshyaTab _lastTab = KoshyaTab.home;
  String? _lastRouteKey;
  KNavTransitionKind _lastKind = KNavTransitionKind.fade;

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
    final current = ref.read(selectedTabProvider);
    if (tab == current) return;
    _lastKind = tab.index > current.index
        ? KNavTransitionKind.right
        : KNavTransitionKind.left;
    _lastTab = tab;
    ref.read(selectedTabProvider.notifier).select(tab);
    context.go(tab.routePath);
  }

  @override
  Widget build(BuildContext context) {
    final selectedTab = ref.watch(selectedTabProvider);
    final effectiveKey = widget.routeKey ?? selectedTab;
    final keyStr = effectiveKey.toString();
    final prevStr = _lastRouteKey;
    final KNavTransitionKind effectiveKind;
    if (keyStr == prevStr) {
      effectiveKind = _lastKind;
    } else if (widget.transitionKind != null) {
      effectiveKind = widget.transitionKind!;
    } else if (prevStr != null &&
        (prevStr.startsWith('/home/review') ||
            prevStr.startsWith('/activity/detail/') ||
            prevStr.startsWith('/more/categories')) &&
        !keyStr.startsWith('/home/review') &&
        !keyStr.startsWith('/activity/detail/') &&
        !keyStr.startsWith('/more/categories')) {
      effectiveKind = KNavTransitionKind.back;
    } else if (selectedTab != _lastTab) {
      effectiveKind = selectedTab.index > _lastTab.index
          ? KNavTransitionKind.right
          : KNavTransitionKind.left;
    } else {
      effectiveKind = KNavTransitionKind.fade;
    }
    _lastTab = selectedTab;
    _lastKind = effectiveKind;
    _lastRouteKey = keyStr;

    final isSubRoute =
        keyStr.startsWith('/home/review') ||
        keyStr.startsWith('/activity/detail/') ||
        keyStr.startsWith('/more/categories');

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
                  child: KScreenTransition(
                    transitionKey: effectiveKey,
                    kind: effectiveKind,
                    child: widget.child,
                  ),
                ),
              ),
              const Positioned(top: 0, left: 0, right: 0, child: KTopFade()),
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
