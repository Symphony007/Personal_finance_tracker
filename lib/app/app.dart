import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/app_licenses.dart';
import 'package:koshya/app/navigation_state.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/app/router.dart';
import 'package:koshya/app/sample_mode.dart';
import 'package:koshya/app/theme.dart';
import 'package:koshya/data/memory/demo_data.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/features/app_lock/app_lock_controller.dart';
import 'package:koshya/features/app_lock/app_lock_screen.dart';
import 'package:koshya/features/intro/intro_video_screen.dart';
import 'package:koshya/ui/components/k_toast.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Root widget for Koshya configured with dark-only theming, edge-to-edge
/// light-icon system bars, cold-start intro video, optional isolated in-memory
/// sample mode, lifecycle-aware app lock gate, and router.
class KoshyaApp extends ConsumerStatefulWidget {
  const KoshyaApp({
    super.key,
    this.builder,
    this.initialLocation,
    this.popupRouteTracker,
    this.playIntroOnStart = false,
    this.introVideoPlayerFactory,
    this.onIntroFinished,
    this.initialToastMessage,
    this.onInitialToastShown,
  });

  /// Optional wrapper around the router navigator (for example, to inject
  /// emulated safe-area insets inside a desktop preview frame).
  final TransitionBuilder? builder;

  /// Optional initial route (e.g. `/profile` on first launch before `runApp`).
  final String? initialLocation;

  /// Optional shared popup tracker when [KoshyaApp] is hosted inside an outer
  /// `MaterialApp` (such as `lib/main_preview.dart`).
  final KPopupRouteTracker? popupRouteTracker;

  /// Plays the bundled muted intro video once on cold start when true.
  final bool playIntroOnStart;

  /// Optional factory override for unit/widget tests of [IntroVideoOverlay].
  final IntroVideoPlayerFactory? introVideoPlayerFactory;

  /// Notifies the host entry point once the intro has finished/skipped so it
  /// will not replay across rebuilds or database swaps.
  final VoidCallback? onIntroFinished;

  /// Optional one-shot toast displayed after mount (for example, `"Backup
  /// restored"` after `_KoshyaDbHost` swaps the keyed `ProviderScope`).
  final String? initialToastMessage;

  /// Called once [initialToastMessage] has been displayed.
  final VoidCallback? onInitialToastShown;

  @override
  ConsumerState<KoshyaApp> createState() => _KoshyaAppState();
}

const SystemUiOverlayStyle _kSystemUiStyle = SystemUiOverlayStyle(
  statusBarColor: KColors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemNavigationBarColor: KColors.transparent,
  systemNavigationBarDividerColor: KColors.transparent,
  systemNavigationBarIconBrightness: Brightness.light,
  systemNavigationBarContrastEnforced: false,
);

class _KoshyaAppState extends ConsumerState<KoshyaApp>
    with WidgetsBindingObserver {
  KoshyaRepositories? _sampleRepos;
  ProviderContainer? _sampleContainer;
  bool _enteringSample = false;
  bool _returnedFromSample = false;
  KoshyaTab _returnTab = KoshyaTab.more;
  bool _appVisible = true;
  late bool _introDone = !widget.playIntroOnStart;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final visible = state == AppLifecycleState.resumed;
    if (visible != _appVisible && mounted) {
      setState(() => _appVisible = visible);
    }
    // Always drive the REAL outer appLockControllerProvider so PIN,
    // biometrics, background timeout, and cooldown stay enforced in both real
    // mode and sample mode.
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
    final container = _sampleContainer;
    final sample = _sampleRepos;
    _sampleContainer = null;
    _sampleRepos = null;
    container?.dispose();
    if (sample != null) {
      unawaited(sample.dispose());
    }
    super.dispose();
  }

  void _handleIntroFinished() {
    if (!mounted) return;
    if (!_introDone) {
      setState(() => _introDone = true);
    }
    widget.onIntroFinished?.call();
  }

  Future<void> _enterSampleMode() async {
    if (_enteringSample || _sampleRepos != null) return;
    if (ref.read(appLockControllerProvider).isLocked) return;
    _enteringSample = true;
    final clock = ref.read(clockProvider);
    final effects = ref.read(kEffectsProvider);
    final returnTab = ref.read(selectedTabProvider);
    final repos = await buildSampleModeRepositories(clock: clock);
    _enteringSample = false;
    if (!mounted) {
      await repos.dispose();
      return;
    }
    // Create a standalone root ProviderContainer with NO parent so no derived
    // provider (streams, controllers, reporting, health) can ever resolve
    // against the real app's storage, prefs, or keys. The real app lock gate
    // stays mounted above this scope in the real outer ProviderScope.
    final container = ProviderContainer(
      overrides: buildSampleModeOverrides(
        sampleRepos: repos,
        clock: clock,
        effectsConfig: effects,
        onExit: _exitSampleMode,
      ).cast(),
    );
    setState(() {
      _sampleRepos = repos;
      _sampleContainer = container;
      _returnTab = returnTab;
      _introDone = true;
    });
  }

  void _exitSampleMode() {
    final container = _sampleContainer;
    final sample = _sampleRepos;
    if (container == null && sample == null) return;
    setState(() {
      _sampleContainer = null;
      _sampleRepos = null;
      _returnedFromSample = true;
      _introDone = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      container?.dispose();
      if (sample != null) {
        unawaited(sample.dispose());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isLocked = ref.watch(appLockControllerProvider).isLocked;
    final effects = ref.watch(kEffectsProvider);
    final sampleContainer = _sampleContainer;
    if (sampleContainer != null) {
      // Keep the sample subtree at a stable Stack slot while placing the REAL
      // AppLockScreen (resolved in the real outer ProviderScope) on top when
      // locked so sample state survives unlock and Exit can never bypass lock.
      return Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ExcludeFocus(
              excluding: isLocked,
              child: Offstage(
                offstage: isLocked,
                child: UncontrolledProviderScope(
                  key: ValueKey(sampleContainer),
                  container: sampleContainer,
                  child: _KoshyaAppView(
                    builder: widget.builder,
                    initialLocation: '/home',
                    popupRouteTracker: widget.popupRouteTracker,
                    playIntroOnStart: false,
                    appVisible: _appVisible && !isLocked,
                    onExitSampleMode: _exitSampleMode,
                  ),
                ),
              ),
            ),
            if (isLocked)
              AnnotatedRegion<SystemUiOverlayStyle>(
                value: _kSystemUiStyle,
                child: MaterialApp(
                  title: 'Koshya',
                  debugShowCheckedModeBanner: false,
                  theme: KoshyaTheme.dark,
                  darkTheme: KoshyaTheme.dark,
                  themeMode: ThemeMode.dark,
                  builder: (lockContext, lockChild) {
                    final wrapped =
                        widget.builder?.call(lockContext, lockChild) ??
                        lockChild ??
                        const SizedBox.shrink();
                    return KEffectsScope(config: effects, child: wrapped);
                  },
                  home: TickerMode(
                    enabled: _appVisible,
                    child: const AppLockScreen(),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return _KoshyaAppView(
      key: ValueKey(_returnedFromSample ? 'real-after-sample' : 'real-start'),
      builder: widget.builder,
      initialLocation: _returnedFromSample
          ? _returnTab.routePath
          : widget.initialLocation,
      popupRouteTracker: widget.popupRouteTracker,
      playIntroOnStart: widget.playIntroOnStart && !_introDone,
      introVideoPlayerFactory: widget.introVideoPlayerFactory,
      appVisible: _appVisible,
      onIntroFinished: _handleIntroFinished,
      initialToastMessage: widget.initialToastMessage,
      onInitialToastShown: widget.onInitialToastShown,
      onEnterSampleMode: _enterSampleMode,
      onExitSampleMode: _exitSampleMode,
    );
  }
}

class _KoshyaAppView extends ConsumerStatefulWidget {
  const _KoshyaAppView({
    super.key,
    this.builder,
    this.initialLocation,
    this.popupRouteTracker,
    this.playIntroOnStart = false,
    this.introVideoPlayerFactory,
    this.appVisible = true,
    this.onIntroFinished,
    this.initialToastMessage,
    this.onInitialToastShown,
    this.onEnterSampleMode,
    this.onExitSampleMode,
  });

  final TransitionBuilder? builder;
  final String? initialLocation;
  final KPopupRouteTracker? popupRouteTracker;
  final bool playIntroOnStart;
  final IntroVideoPlayerFactory? introVideoPlayerFactory;
  final bool appVisible;
  final VoidCallback? onIntroFinished;
  final String? initialToastMessage;
  final VoidCallback? onInitialToastShown;
  final Future<void> Function()? onEnterSampleMode;
  final VoidCallback? onExitSampleMode;

  @override
  ConsumerState<_KoshyaAppView> createState() => _KoshyaAppViewState();
}

class _KoshyaAppViewState extends ConsumerState<_KoshyaAppView> {
  late final GoRouter _router = createKoshyaRouter(
    initialLocation: widget.initialLocation,
    popupRouteTracker: widget.popupRouteTracker,
  );

  late bool _showingIntro = widget.playIntroOnStart;

  void _handleIntroFinished() {
    if (!mounted) return;
    if (_showingIntro) {
      setState(() => _showingIntro = false);
    }
    widget.onIntroFinished?.call();
  }

  @override
  void initState() {
    super.initState();
    registerKoshyaLicenses();
    final initialToast = widget.initialToastMessage;
    if (initialToast != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final rootOverlay =
            _router.routerDelegate.navigatorKey.currentState?.overlay;
        if (rootOverlay == null || !rootOverlay.mounted) return;
        KToast.show(
          rootOverlay.context,
          overlay: rootOverlay,
          message: initialToast,
        );
        widget.onInitialToastShown?.call();
      });
    }
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final effects = ref.watch(kEffectsProvider);
    final isLocked = ref.watch(appLockControllerProvider).isLocked;
    final isSampleMode = ref.watch(isSampleModeProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _kSystemUiStyle,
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
          final appWithSampleChrome =
              isSampleMode && widget.onExitSampleMode != null
              ? Column(
                  children: [
                    KSampleDataBanner(onExit: widget.onExitSampleMode!),
                    Expanded(
                      child: MediaQuery.removePadding(
                        context: appContext,
                        removeTop: true,
                        child: wrapped,
                      ),
                    ),
                  ],
                )
              : wrapped;
          final scoped =
              widget.onEnterSampleMode != null &&
                  widget.onExitSampleMode != null &&
                  !isSampleMode
              ? ProviderScope(
                  overrides: [
                    sampleModeActionsProvider.overrideWithValue(
                      SampleModeActions(
                        enter: widget.onEnterSampleMode!,
                        exit: widget.onExitSampleMode!,
                      ),
                    ),
                  ],
                  child: appWithSampleChrome,
                )
              : appWithSampleChrome;
          final content = isLocked
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    ExcludeFocus(
                      excluding: true,
                      child: TickerMode(
                        enabled: false,
                        child: Offstage(offstage: true, child: scoped),
                      ),
                    ),
                    TickerMode(
                      enabled: widget.appVisible && !_showingIntro,
                      child: AppLockScreen(
                        autoPromptBiometric:
                            widget.appVisible && !_showingIntro,
                      ),
                    ),
                  ],
                )
              : TickerMode(
                  enabled: widget.appVisible && !_showingIntro,
                  child: scoped,
                );
          return KEffectsScope(
            config: effects,
            child: _showingIntro
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      ExcludeFocus(
                        excluding: true,
                        child: IgnorePointer(ignoring: true, child: content),
                      ),
                      IntroVideoOverlay(
                        playerFactory: widget.introVideoPlayerFactory,
                        onFinished: _handleIntroFinished,
                      ),
                    ],
                  )
                : content,
          );
        },
      ),
    );
  }
}
