import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/dev_tools.dart';
import 'package:koshya/app/navigation_state.dart';
import 'package:koshya/app/shell.dart';
import 'package:koshya/features/home/home_screen.dart';
import 'package:koshya/features/insights/insights_screen.dart';
import 'package:koshya/features/more/more_screen.dart';
import 'package:koshya/features/transactions/activity_screen.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Creates Koshya's [GoRouter] with a shallow 4-tab shell and optional
/// entry-point-registered debug tools.
GoRouter createKoshyaRouter({List<KoshyaDevTool> devTools = const []}) {
  final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
  final shellNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'shell');

  Page<void> fadeTabPage(GoRouterState state, Widget child) {
    return CustomTransitionPage<void>(
      key: state.pageKey,
      transitionDuration: KMotion.baseIn,
      reverseTransitionDuration: KMotion.baseOut,
      transitionsBuilder: (context, animation, secondaryAnimation, pageChild) {
        final reduceMotion = MediaQuery.disableAnimationsOf(context);
        final curved = CurvedAnimation(
          parent: animation,
          curve: reduceMotion ? Curves.linear : KMotion.enter,
          reverseCurve: reduceMotion ? Curves.linear : KMotion.exit,
        );
        return FadeTransition(opacity: curved, child: pageChild);
      },
      child: child,
    );
  }

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: KoshyaTab.home.routePath,
    routes: [
      ShellRoute(
        navigatorKey: shellNavigatorKey,
        builder: (context, state, child) => KoshyaShell(child: child),
        routes: [
          GoRoute(
            path: KoshyaTab.home.routePath,
            pageBuilder: (context, state) =>
                fadeTabPage(state, const HomeScreen()),
          ),
          GoRoute(
            path: KoshyaTab.activity.routePath,
            pageBuilder: (context, state) =>
                fadeTabPage(state, const ActivityScreen()),
          ),
          GoRoute(
            path: KoshyaTab.insights.routePath,
            pageBuilder: (context, state) =>
                fadeTabPage(state, const InsightsScreen()),
          ),
          GoRoute(
            path: KoshyaTab.more.routePath,
            pageBuilder: (context, state) => fadeTabPage(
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
