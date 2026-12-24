import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/dev_tools.dart';
import 'package:koshya/app/navigation_state.dart';
import 'package:koshya/app/shell.dart';
import 'package:koshya/features/about/about_screen.dart';
import 'package:koshya/features/about/privacy_screen.dart';
import 'package:koshya/features/accounts/accounts_screen.dart';
import 'package:koshya/features/integrity/database_health_screen.dart';
import 'package:koshya/features/app_lock/app_lock_settings_screen.dart';
import 'package:koshya/features/categories/categories_screen.dart';
import 'package:koshya/features/home/home_screen.dart';
import 'package:koshya/features/insights/insights_screen.dart';
import 'package:koshya/features/more/more_screen.dart';
import 'package:koshya/features/onboarding/onboarding_screens.dart';
import 'package:koshya/features/review/review_screen.dart';
import 'package:koshya/features/transactions/activity_screen.dart';
import 'package:koshya/features/transactions/transaction_detail_screen.dart';
import 'package:koshya/ui/components/k_screen_transition.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Shared reference-counted popup route tracker so nested navigators
/// (for example `main_preview.dart`'s outer frame `MaterialApp` plus
/// `GoRouter`'s root navigator) report into a single [count] notifier.
class KPopupRouteTracker {
  final ValueNotifier<int> count = ValueNotifier<int>(0);
  int _activeCount = 0;
  bool _disposed = false;

  void _sync() {
    final next = _activeCount < 0 ? 0 : _activeCount;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_disposed) return;
      if (count.value != next) {
        count.value = next;
      }
    });
  }

  void pushed() {
    _activeCount++;
    _sync();
  }

  void popped() {
    if (_activeCount > 0) {
      _activeCount--;
      _sync();
    }
  }

  void dispose() {
    _disposed = true;
    count.dispose();
  }
}

/// Tracks active [PopupRoute] overlays (modal sheets, dialogs, pickers) so the
/// shell can pause [KAmbientGlow] drift while any sheet is visible.
class KPopupRouteObserver extends NavigatorObserver {
  KPopupRouteObserver(this.countNotifier, {this.tracker});

  final ValueNotifier<int> countNotifier;
  final KPopupRouteTracker? tracker;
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
      if (tracker != null) {
        tracker!.pushed();
      } else {
        _activeCount++;
        _sync();
      }
    }
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PopupRoute) {
      if (tracker != null) {
        tracker!.popped();
      } else if (_activeCount > 0) {
        _activeCount--;
        _sync();
      }
    }
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PopupRoute) {
      if (tracker != null) {
        tracker!.popped();
      } else if (_activeCount > 0) {
        _activeCount--;
        _sync();
      }
    }
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (tracker != null) {
      if (oldRoute is PopupRoute) tracker!.popped();
      if (newRoute is PopupRoute) tracker!.pushed();
      return;
    }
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
/// Review / Detail / Categories, standalone intro routes, and View-Transition-
/// style simultaneous page transitions using `CustomTransitionPage` (avoiding
/// any `shellNavigatorKey` collision while keeping `KFloatingTabBar` anchored).
GoRouter createKoshyaRouter({
  List<KoshyaDevTool> devTools = const [],
  ValueNotifier<int>? popupRouteCount,
  KPopupRouteTracker? popupRouteTracker,
  String? initialLocation,
}) {
  final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
  final shellNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'shell');
  final popupNotifier =
      popupRouteTracker?.count ?? popupRouteCount ?? ValueNotifier<int>(0);

  var lastTabIdx = 0;
  KNavTransitionKind lastKind = KNavTransitionKind.right;

  Page<void> shellPage(
    GoRouterState state,
    Widget child, {
    int? tabIdx,
    bool isPush = false,
  }) {
    final KNavTransitionKind kind;
    if (isPush) {
      kind = KNavTransitionKind.forward;
    } else if (tabIdx != null) {
      kind = tabIdx >= lastTabIdx
          ? KNavTransitionKind.right
          : KNavTransitionKind.left;
      lastTabIdx = tabIdx;
    } else {
      kind = KNavTransitionKind.fade;
    }
    lastKind = kind;

    final systemReduceMotion = WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .disableAnimations;

    return CustomTransitionPage<void>(
      key: state.pageKey,
      transitionDuration: systemReduceMotion ? Duration.zero : KMotion.screenIn,
      reverseTransitionDuration: systemReduceMotion
          ? Duration.zero
          : KMotion.screenOut,
      child: child,
      transitionsBuilder: (context, animation, secondaryAnimation, pageChild) {
        if (MediaQuery.disableAnimationsOf(context)) return pageChild;
        final inVals = KScreenTransition.incomingValues(
          lastKind,
          animation.value,
        );
        final outVals = KScreenTransition.outgoingValues(
          lastKind,
          secondaryAnimation.value,
        );
        final entering = animation.value < 1.0;
        final dx = entering ? inVals.dx : outVals.dx;
        final scale = entering ? inVals.scale : outVals.scale;
        final opacity = (entering ? inVals.opacity : outVals.opacity).clamp(
          0.0,
          1.0,
        );
        return Opacity(
          opacity: opacity,
          child: Transform.translate(
            offset: Offset(dx, 0),
            child: Transform.scale(scale: scale, child: pageChild),
          ),
        );
      },
    );
  }

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation ?? KoshyaTab.home.routePath,
    observers: [KPopupRouteObserver(popupNotifier, tracker: popupRouteTracker)],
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
          tabPages: [
            const HomeScreen(),
            const ActivityScreen(),
            const InsightsScreen(),
            MoreScreen(devTools: kDebugMode ? devTools : const []),
          ],
          child: child,
        ),
        routes: [
          GoRoute(
            path: KoshyaTab.home.routePath,
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: const SizedBox.shrink(),
            ),
            routes: [
              GoRoute(
                path: 'review',
                pageBuilder: (context, state) =>
                    shellPage(state, const ReviewScreen(), isPush: true),
              ),
            ],
          ),
          GoRoute(
            path: KoshyaTab.activity.routePath,
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: const SizedBox.shrink(),
            ),
            routes: [
              GoRoute(
                path: 'detail/:id',
                pageBuilder: (context, state) => shellPage(
                  state,
                  TransactionDetailScreen(
                    transactionId: state.pathParameters['id'] ?? '',
                  ),
                  isPush: true,
                ),
              ),
            ],
          ),
          GoRoute(
            path: KoshyaTab.insights.routePath,
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: const SizedBox.shrink(),
            ),
          ),
          GoRoute(
            path: KoshyaTab.more.routePath,
            pageBuilder: (context, state) => NoTransitionPage<void>(
              key: state.pageKey,
              child: const SizedBox.shrink(),
            ),
            routes: [
              GoRoute(
                path: 'categories',
                pageBuilder: (context, state) =>
                    shellPage(state, const CategoriesScreen(), isPush: true),
              ),
              GoRoute(
                path: 'accounts',
                pageBuilder: (context, state) =>
                    shellPage(state, const AccountsScreen(), isPush: true),
              ),
              GoRoute(
                path: 'app-lock',
                pageBuilder: (context, state) => shellPage(
                  state,
                  const AppLockSettingsScreen(),
                  isPush: true,
                ),
              ),
              GoRoute(
                path: 'database-health',
                pageBuilder: (context, state) => shellPage(
                  state,
                  const DatabaseHealthScreen(),
                  isPush: true,
                ),
              ),
              GoRoute(
                path: 'privacy',
                pageBuilder: (context, state) =>
                    shellPage(state, const PrivacyScreen(), isPush: true),
              ),
              GoRoute(
                path: 'about',
                pageBuilder: (context, state) =>
                    shellPage(state, const AboutScreen(), isPush: true),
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
