import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/app_licenses.dart';
import 'package:koshya/app/dev_tools.dart';
import 'package:koshya/app/router.dart';
import 'package:koshya/app/theme.dart';
import 'package:koshya/features/app_lock/app_lock_controller.dart';
import 'package:koshya/features/app_lock/app_lock_screen.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Root widget for Koshya configured with dark-only theming, edge-to-edge
/// light-icon system bars, lifecycle-aware app lock gate, and router.
class KoshyaApp extends ConsumerStatefulWidget {
  const KoshyaApp({
    super.key,
    this.builder,
    this.devTools = const [],
    this.initialLocation,
    this.popupRouteTracker,
  });

  /// Optional wrapper around the router navigator (for example, to inject
  /// emulated safe-area insets inside a desktop preview frame).
  final TransitionBuilder? builder;

  /// Debug-only screens registered by the active entry point.
  final List<KoshyaDevTool> devTools;

  /// Optional initial route (e.g. `/onboarding` on first launch before `runApp`).
  final String? initialLocation;

  /// Optional shared popup tracker when [KoshyaApp] is hosted inside an outer
  /// `MaterialApp` (such as `lib/main_preview.dart`).
  final KPopupRouteTracker? popupRouteTracker;

  @override
  ConsumerState<KoshyaApp> createState() => _KoshyaAppState();
}

class _KoshyaAppState extends ConsumerState<KoshyaApp>
    with WidgetsBindingObserver {
  late final GoRouter _router = createKoshyaRouter(
    devTools: widget.devTools,
    initialLocation: widget.initialLocation,
    popupRouteTracker: widget.popupRouteTracker,
  );

  bool _appVisible = true;

  @override
  void initState() {
    super.initState();
    registerKoshyaLicenses();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final visible = state == AppLifecycleState.resumed;
    if (visible != _appVisible && mounted) {
      setState(() => _appVisible = visible);
    }
    final lockController = ref.read(appLockControllerProvider.notifier);
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      lockController.onAppBackgrounded();
    } else if (state == AppLifecycleState.resumed) {
      lockController.onAppResumed();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final effects = ref.watch(kEffectsProvider);
    final isLocked = ref.watch(appLockControllerProvider).isLocked;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: KColors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: KColors.transparent,
        systemNavigationBarDividerColor: KColors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarContrastEnforced: false,
      ),
      child: MaterialApp.router(
        title: 'Koshya',
        debugShowCheckedModeBanner: false,
        theme: KoshyaTheme.dark,
        darkTheme: KoshyaTheme.dark,
        themeMode: ThemeMode.dark,
        routerConfig: _router,
        builder: (appContext, child) {
          final wrapped =
              widget.builder?.call(appContext, child) ??
              child ??
              const SizedBox.shrink();
          return KEffectsScope(
            config: effects,
            child: isLocked
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      ExcludeFocus(
                        excluding: true,
                        child: TickerMode(
                          enabled: false,
                          child: Offstage(offstage: true, child: wrapped),
                        ),
                      ),
                      TickerMode(
                        enabled: _appVisible,
                        child: const AppLockScreen(),
                      ),
                    ],
                  )
                : TickerMode(enabled: _appVisible, child: wrapped),
          );
        },
      ),
    );
  }
}
