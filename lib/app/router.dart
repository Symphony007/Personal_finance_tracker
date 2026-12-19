import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/dev_tools.dart';
import 'package:koshya/app/navigation_state.dart';
import 'package:koshya/app/shell.dart';
import 'package:koshya/features/home/home_screen.dart';
import 'package:koshya/features/insights/insights_screen.dart';
import 'package:koshya/features/more/more_screen.dart';
import 'package:koshya/features/transactions/activity_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Tracks active [PopupRoute] overlays (modal sheets, dialogs, pickers) so the
/// shell can pause [KAmbientGlow] drift while any sheet is visible.
class KPopupRouteObserver extends NavigatorObserver {
  KPopupRouteObserver(this.countNotifier);

  final ValueNotifier<int> countNotifier;
  int _activeCount = 0;

  void _sync() {
    final next = _activeCount < 0 ? 0 : _activeCount;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (countNotifier.value != next) {
        countNotifier.value = next;
      }
    });
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PopupRoute) {
      _activeCount++;
      _sync();
    }
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PopupRoute && _activeCount > 0) {
      _activeCount--;
      _sync();
    }
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PopupRoute && _activeCount > 0) {
      _activeCount--;
      _sync();
    }
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (oldRoute is PopupRoute && _activeCount > 0) {
      _activeCount--;
    }
    if (newRoute is PopupRoute) {
      _activeCount++;
    }
    _sync();
  }
}

/// Creates Koshya's [GoRouter] with a shallow 4-tab shell and optional
/// entry-point-registered debug tools.
GoRouter createKoshyaRouter({
  List<KoshyaDevTool> devTools = const [],
  ValueNotifier<int>? popupRouteCount,
}) {
  final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
  final shellNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'shell');
  final popupNotifier = popupRouteCount ?? ValueNotifier<int>(0);

  Page<void> tabPage(GoRouterState state, Widget child) {
    // Route swaps instantly; KoshyaShell's _TabFadeThrough owns the sequential
    // fade-out (baseOut) -> fade-in (baseIn) so old and new page text are never
    // painted on top of each other on the same frame.
    return NoTransitionPage<void>(key: state.pageKey, child: child);
  }

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: KoshyaTab.home.routePath,
    observers: [KPopupRouteObserver(popupNotifier)],
    routes: [
      ShellRoute(
        navigatorKey: shellNavigatorKey,
        builder: (context, state, child) =>
            KoshyaShell(popupRouteCount: popupNotifier, child: child),
        routes: [
          GoRoute(
            path: KoshyaTab.home.routePath,
            pageBuilder: (context, state) => tabPage(state, const HomeScreen()),
          ),
          GoRoute(
            path: KoshyaTab.activity.routePath,
            pageBuilder: (context, state) =>
                tabPage(state, const ActivityScreen()),
          ),
          GoRoute(
            path: KoshyaTab.insights.routePath,
            pageBuilder: (context, state) =>
                tabPage(state, const InsightsScreen()),
          ),
          GoRoute(
            path: KoshyaTab.more.routePath,
            pageBuilder: (context, state) => tabPage(
              state,
              MoreScreen(devTools: kDebugMode ? devTools : const []),
            ),
            routes: [
              if (kDebugMode)
                for (final tool in devTools)
                  GoRoute(
                    path: tool.routeSegment,
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) => tool.builder(context),
                  ),
            ],
          ),
        ],
      ),
    ],
  );
}
