import 'dart:async';

import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

/// Bundled portrait intro video played once on cold start.
const String kIntroVideoAssetPath = 'assets/splash_intro.mp4';

/// Thin wrapper around [VideoPlayerController] so intro playback, muting,
/// errors, and stalls are unit/widget-testable without platform channels.
abstract class IntroVideoPlayer {
  bool get isInitialized;
  bool get hasError;
  bool get isCompleted;
  Duration get duration;
  Duration get position;
  Size get size;

  Future<void> initialize();
  Future<void> setVolume(double volume);
  Future<void> play();
  Future<void> pause();
  void addListener(VoidCallback listener);
  void removeListener(VoidCallback listener);
  Widget buildView();
  Future<void> dispose();
}

/// Factory creating an [IntroVideoPlayer] for [kIntroVideoAssetPath].
typedef IntroVideoPlayerFactory = IntroVideoPlayer Function();

class _AssetIntroVideoPlayer implements IntroVideoPlayer {
  _AssetIntroVideoPlayer()
    : _controller = VideoPlayerController.asset(
        kIntroVideoAssetPath,
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );

  final VideoPlayerController _controller;

  @override
  bool get isInitialized => _controller.value.isInitialized;

  @override
  bool get hasError => _controller.value.hasError;

  @override
  bool get isCompleted => _controller.value.isCompleted;

  @override
  Duration get duration => _controller.value.duration;

  @override
  Duration get position => _controller.value.position;

  @override
  Size get size => _controller.value.size;

  @override
  Future<void> initialize() => _controller.initialize();

  @override
  Future<void> setVolume(double volume) => _controller.setVolume(volume);

  @override
  Future<void> play() => _controller.play();

  @override
  Future<void> pause() => _controller.pause();

  @override
  void addListener(VoidCallback listener) => _controller.addListener(listener);

  @override
  void removeListener(VoidCallback listener) =>
      _controller.removeListener(listener);

  @override
  Widget buildView() => VideoPlayer(_controller);

  @override
  Future<void> dispose() => _controller.dispose();
}

/// Default factory backed by the bundled `assets/splash_intro.mp4`.
IntroVideoPlayer createDefaultIntroVideoPlayer() => _AssetIntroVideoPlayer();

/// Full-screen black cold-start intro video overlay.
///
/// Plays once muted in portrait without stretching (`BoxFit.cover`), lets the
/// user tap anywhere to skip, skips immediately when reduce-motion is enabled,
/// continues safely if initialization fails or playback stalls, dismisses on
/// backgrounding so it never replays on resume, and fades out over
/// [KMotion.introFade] (`250 ms`) into the screen underneath (onboarding, lock
/// screen, or Home).
class IntroVideoOverlay extends StatefulWidget {
  const IntroVideoOverlay({
    super.key,
    required this.onFinished,
    this.playerFactory,
  });

  final VoidCallback onFinished;
  final IntroVideoPlayerFactory? playerFactory;

  @override
  State<IntroVideoOverlay> createState() => _IntroVideoOverlayState();
}

class _IntroVideoOverlayState extends State<IntroVideoOverlay>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _fadeController;
  IntroVideoPlayer? _player;
  Timer? _initTimer;
  Timer? _stallTimer;
  Timer? _hardMaxTimer;

  bool _started = false;
  bool _fadingOut = false;
  bool _completed = false;
  bool _disposed = false;
  Duration _lastPosition = Duration.zero;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _fadeController = AnimationController(
      vsync: this,
      duration: KMotion.introFade,
      value: 1.0,
    )..addStatusListener(_onFadeStatus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started || _completed || _fadingOut) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _completeImmediatelyAfterFrame();
      return;
    }
    unawaited(_startPlayback());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _completeImmediately();
    }
  }

  void _completeImmediatelyAfterFrame() {
    if (_completed) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_disposed) _completeImmediately();
    });
  }

  void _completeImmediately() {
    if (_completed) return;
    _completed = true;
    _fadingOut = true;
    _cancelTimers();
    final player = _player;
    _player = null;
    if (player != null) {
      player.removeListener(_onPlayerUpdate);
      unawaited(_safePauseAndDispose(player));
    }
    if (!_disposed) {
      widget.onFinished();
    }
  }

  Future<void> _startPlayback() async {
    _initTimer = Timer(KMotion.introInitTimeout, _beginFadeOut);
    _hardMaxTimer = Timer(KMotion.introHardMaxDuration, _beginFadeOut);

    final factory = widget.playerFactory ?? createDefaultIntroVideoPlayer;
    IntroVideoPlayer player;
    try {
      player = factory();
    } catch (_) {
      _beginFadeOut();
      return;
    }

    if (_disposed || _fadingOut || _completed) {
      unawaited(_safeDispose(player));
      return;
    }

    _player = player;
    try {
      await player.initialize();
      if (_disposed || _fadingOut || _completed) {
        _player = null;
        unawaited(_safeDispose(player));
        return;
      }
      _initTimer?.cancel();
      _initTimer = null;

      if (player.hasError || !player.isInitialized || player.size.isEmpty) {
        _beginFadeOut();
        return;
      }

      await player.setVolume(0.0);
      if (_disposed || _fadingOut || _completed) {
        _player = null;
        unawaited(_safeDispose(player));
        return;
      }

      _lastPosition = player.position;
      player.addListener(_onPlayerUpdate);
      _armStallTimer();
      await player.play();
      if (mounted && !_fadingOut && !_completed) {
        setState(() {});
      }
    } catch (_) {
      _beginFadeOut();
    }
  }

  void _armStallTimer() {
    _stallTimer?.cancel();
    _stallTimer = Timer(KMotion.introStallTimeout, _beginFadeOut);
  }

  void _onPlayerUpdate() {
    final player = _player;
    if (player == null || _disposed || _fadingOut || _completed) return;

    if (player.hasError) {
      _beginFadeOut();
      return;
    }

    final dur = player.duration;
    final pos = player.position;
    if (player.isCompleted || (dur > Duration.zero && pos >= dur)) {
      _beginFadeOut();
      return;
    }

    if (pos > _lastPosition) {
      _lastPosition = pos;
      _armStallTimer();
    }
  }

  void _beginFadeOut() {
    if (_disposed || _fadingOut || _completed) return;
    _fadingOut = true;
    _cancelTimers();
    final player = _player;
    if (player != null) {
      player.removeListener(_onPlayerUpdate);
      unawaited(_safePause(player));
    }
    unawaited(_fadeController.reverse());
  }

  void _onFadeStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed && !_completed) {
      _completeImmediately();
    }
  }

  void _cancelTimers() {
    _initTimer?.cancel();
    _initTimer = null;
    _stallTimer?.cancel();
    _stallTimer = null;
    _hardMaxTimer?.cancel();
    _hardMaxTimer = null;
  }

  Future<void> _safePause(IntroVideoPlayer player) async {
    try {
      await player.pause();
    } catch (_) {
      // Ignore teardown errors when exiting intro.
    }
  }

  Future<void> _safeDispose(IntroVideoPlayer player) async {
    try {
      await player.dispose();
    } catch (_) {
      // Ignore teardown errors when exiting intro.
    }
  }

  Future<void> _safePauseAndDispose(IntroVideoPlayer player) async {
    await _safePause(player);
    await _safeDispose(player);
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _cancelTimers();
    _fadeController.removeStatusListener(_onFadeStatus);
    _fadeController.dispose();
    final player = _player;
    _player = null;
    if (player != null) {
      player.removeListener(_onPlayerUpdate);
      unawaited(_safePauseAndDispose(player));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = KColors.dark;
    final player = _player;
    final ready =
        player != null &&
        player.isInitialized &&
        !player.hasError &&
        !player.size.isEmpty;

    return FadeTransition(
      opacity: _fadeController,
      child: Semantics(
        button: true,
        label: 'Intro video. Tap to skip.',
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _beginFadeOut,
          child: ColoredBox(
            color: p.canvas,
            child: ready
                ? SizedBox.expand(
                    child: FittedBox(
                      fit: BoxFit.cover,
                      clipBehavior: Clip.hardEdge,
                      child: SizedBox(
                        width: player.size.width,
                        height: player.size.height,
                        child: player.buildView(),
                      ),
                    ),
                  )
                : const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}
