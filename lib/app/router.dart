import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/dev_tools.dart';
import 'package:koshya/app/navigation_state.dart';
import 'package:koshya/app/shell.dart';
import 'package:koshya/features/categories/categories_screen.dart';
import 'package:koshya/features/home/home_screen.dart';
import 'package:koshya/features/insights/insights_screen.dart';
import 'package:koshya/features/more/more_screen.dart';
import 'package:koshya/features/onboarding/onboarding_screens.dart';
import 'package:koshya/features/review/review_screen.dart';
import 'package:koshya/features/transactions/activity_screen.dart';
import 'package:koshya/features/transactions/transaction_detail_screen.dart';
import 'package:koshya/ui/components/k_screen_transition.dart';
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

/// Creates Koshya's [GoRouter] with a shallow 4-tab shell, sub-routes for
/// Review / Detail / Categories, standalone intro routes, and optional
/// entry-point-registered debug tools.
GoRouter createKoshyaRouter({
  List<KoshyaDevTool> devTools = const [],
  ValueNotifier<int>? popupRouteCount,
  String? initialLocation,
}) {
  final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
  final shellNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'shell');
  final popupNotifier = popupRouteCount ?? ValueNotifier<int>(0);

  Page<void> shellPage(GoRouterState state, Widget child) {
    // Route swaps immediately; KoshyaShell's KScreenTransition owns the
    // simultaneous View-Transition-style animation while the tab bar stays put.
    return NoTransitionPage<void>(key: state.pageKey, child: child);
  }

  KNavTransitionKind? kindForLocation(String loc) {
    if (loc.startsWith('/home/review') ||
        loc.startsWith('/activity/detail/') ||
        loc.startsWith('/more/categories')) {
      return KNavTransitionKind.forward;
    }
    return null;
  }

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation ?? KoshyaTab.home.routePath,
    observers: [KPopupRouteObserver(popupNotifier)],
    routes: [
      GoRoute(
        path: '/splash',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/profile',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const ProfileScreen(),
      ),
      ShellRoute(
        navigatorKey: shellNavigatorKey,
        builder: (context, state, child) => KoshyaShell(
          popupRouteCount: popupNotifier,
          routeKey: state.uri.path,
          transitionKind: kindForLocation(state.uri.path),
          child: child,
        ),
        routes: [
          GoRoute(
            path: KoshyaTab.home.routePath,
            pageBuilder: (context, state) =>
                shellPage(state, const HomeScreen()),
            routes: [
              GoRoute(
                path: 'review',
                pageBuilder: (context, state) =>
                    shellPage(state, const ReviewScreen()),
              ),
            ],
          ),
          GoRoute(
            path: KoshyaTab.activity.routePath,
            pageBuilder: (context, state) =>
                shellPage(state, const ActivityScreen()),
            routes: [
              GoRoute(
                path: 'detail/:id',
                pageBuilder: (context, state) => shellPage(
                  state,
                  TransactionDetailScreen(
                    transactionId: state.pathParameters['id'] ?? '',
                  ),
                ),
              ),
            ],
          ),
          GoRoute(
            path: KoshyaTab.insights.routePath,
            pageBuilder: (context, state) =>
                shellPage(state, const InsightsScreen()),
          ),
          GoRoute(
            path: KoshyaTab.more.routePath,
            pageBuilder: (context, state) => shellPage(
              state,
              MoreScreen(devTools: kDebugMode ? devTools : const []),
            ),
            routes: [
              GoRoute(
                path: 'categories',
                pageBuilder: (context, state) =>
                    shellPage(state, const CategoriesScreen()),
              ),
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
