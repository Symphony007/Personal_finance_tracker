import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/app_licenses.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/app/router.dart';
import 'package:koshya/app/sample_mode.dart';
import 'package:koshya/app/theme.dart';
import 'package:koshya/data/memory/demo_data.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/features/app_lock/app_lock_controller.dart';
import 'package:koshya/features/app_lock/app_lock_screen.dart';
import 'package:koshya/features/intro/intro_video_screen.dart';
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

  @override
  ConsumerState<KoshyaApp> createState() => _KoshyaAppState();
}

class _KoshyaAppState extends ConsumerState<KoshyaApp> {
  KoshyaRepositories? _sampleRepos;
  ProviderContainer? _sampleContainer;
  bool _enteringSample = false;
  bool _returnedFromSample = false;
  late bool _introDone = !widget.playIntroOnStart;

  @override
  void dispose() {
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
    _enteringSample = true;
    final clock = ref.read(clockProvider);
    final effects = ref.read(kEffectsProvider);
    final repos = await buildLivedInRepositories(clock: clock);
    _enteringSample = false;
    if (!mounted) {
      await repos.dispose();
      return;
    }
    // Create a standalone root ProviderContainer with NO parent so no derived
    // provider (streams, controllers, reporting, health) can ever resolve
    // against the real app's storage, prefs, Keystore, or app lock state.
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
    final sampleContainer = _sampleContainer;
    if (sampleContainer != null) {
      return UncontrolledProviderScope(
        key: ValueKey(sampleContainer),
        container: sampleContainer,
        child: _KoshyaAppView(
          builder: widget.builder,
          initialLocation: '/home',
          popupRouteTracker: widget.popupRouteTracker,
          playIntroOnStart: false,
          onExitSampleMode: _exitSampleMode,
        ),
      );
    }

    return _KoshyaAppView(
      key: ValueKey(_returnedFromSample ? 'real-after-sample' : 'real-start'),
      builder: widget.builder,
      initialLocation: _returnedFromSample
          ? '/profile'
          : widget.initialLocation,
      popupRouteTracker: widget.popupRouteTracker,
      playIntroOnStart: widget.playIntroOnStart && !_introDone,
      introVideoPlayerFactory: widget.introVideoPlayerFactory,
      onIntroFinished: _handleIntroFinished,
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
    this.onIntroFinished,
    this.onEnterSampleMode,
    this.onExitSampleMode,
  });

  final TransitionBuilder? builder;
  final String? initialLocation;
  final KPopupRouteTracker? popupRouteTracker;
  final bool playIntroOnStart;
  final IntroVideoPlayerFactory? introVideoPlayerFactory;
  final VoidCallback? onIntroFinished;
  final Future<void> Function()? onEnterSampleMode;
  final VoidCallback? onExitSampleMode;

  @override
  ConsumerState<_KoshyaAppView> createState() => _KoshyaAppViewState();
}

class _KoshyaAppViewState extends ConsumerState<_KoshyaAppView>
    with WidgetsBindingObserver {
  late final GoRouter _router = createKoshyaRouter(
    initialLocation: widget.initialLocation,
    popupRouteTracker: widget.popupRouteTracker,
  );

  bool _appVisible = true;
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
    final isSampleMode = ref.watch(isSampleModeProvider);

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
                      enabled: _appVisible && !_showingIntro,
                      child: const AppLockScreen(),
                    ),
                  ],
                )
              : TickerMode(
                  enabled: _appVisible && !_showingIntro,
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
