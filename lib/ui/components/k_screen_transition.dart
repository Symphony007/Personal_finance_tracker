import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Direction matching `html[data-nav='...']` View Transitions in
/// `figma_src/index.css` lines 183–195 and `App.tsx` lines 38–50.
enum KNavTransitionKind { right, left, forward, back, fade }

/// Simultaneous outgoing + incoming screen transition ported from the TSX
/// native View Transitions (`vtOutL/R`, `vtInR/L`, `vtFadeOut/In`).
///
/// The floating tab bar sits outside this subtree so it remains anchored.
/// Uses `KMotion.apple` with `KMotion.screenIn` (`400 ms`) for forward/tab
/// moves and `KMotion.screenOut` (`280 ms`, 70%) for back moves. Swaps
/// instantly when `MediaQuery.disableAnimations` is true.
class KScreenTransition extends StatefulWidget {
  const KScreenTransition({
    super.key,
    required this.transitionKey,
    required this.kind,
    required this.child,
  });

  final Object transitionKey;
  final KNavTransitionKind kind;
  final Widget child;

  /// Evaluates outgoing transform + opacity at normalized progress [t] in `[0, 1]`.
  static ({double dx, double scale, double opacity}) outgoingValues(
    KNavTransitionKind kind,
    double t,
  ) {
    final e = KMotion.apple.transform(t.clamp(0.0, 1.0));
    return switch (kind) {
      KNavTransitionKind.right || KNavTransitionKind.forward => (
        dx: -24.0 * e,
        scale: 1.0 - 0.02 * e,
        opacity: 1.0 - e,
      ),
      KNavTransitionKind.left || KNavTransitionKind.back => (
        dx: 24.0 * e,
        scale: 1.0 - 0.02 * e,
        opacity: 1.0 - e,
      ),
      KNavTransitionKind.fade => (dx: 0.0, scale: 1.0, opacity: 1.0 - e),
    };
  }

  /// Evaluates incoming transform + opacity at normalized progress [t] in `[0, 1]`.
  static ({double dx, double scale, double opacity}) incomingValues(
    KNavTransitionKind kind,
    double t,
  ) {
    final e = KMotion.apple.transform(t.clamp(0.0, 1.0));
    return switch (kind) {
      KNavTransitionKind.right || KNavTransitionKind.forward => (
        dx: 32.0 * (1.0 - e),
        scale: 1.0,
        opacity: e,
      ),
      KNavTransitionKind.left || KNavTransitionKind.back => (
        dx: -32.0 * (1.0 - e),
        scale: 1.0,
        opacity: e,
      ),
      KNavTransitionKind.fade => (
        dx: 0.0,
        scale: 0.985 + 0.015 * e,
        opacity: e,
      ),
    };
  }

  @override
  State<KScreenTransition> createState() => _KScreenTransitionState();
}

class _KScreenTransitionState extends State<KScreenTransition>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Widget? _outgoing;
  Object? _outgoingKey;
  late Widget _incoming;
  late Object _incomingKey;
  late KNavTransitionKind _activeKind;

  @override
  void initState() {
    super.initState();
    _incoming = widget.child;
    _incomingKey = widget.transitionKey;
    _activeKind = widget.kind;
    _controller = AnimationController(
      vsync: this,
      duration: KMotion.screenIn,
      value: 1.0,
    )..addStatusListener(_handleStatus);
  }

  void _handleStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _outgoing != null && mounted) {
      setState(() {
        _outgoing = null;
        _outgoingKey = null;
      });
    }
  }

  @override
  void didUpdateWidget(covariant KScreenTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.transitionKey == _incomingKey) {
      _incoming = widget.child;
      return;
    }

    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _outgoing = null;
      _outgoingKey = null;
      _incoming = widget.child;
      _incomingKey = widget.transitionKey;
      _activeKind = widget.kind;
      _controller.value = 1.0;
      return;
    }

    _outgoing = _incoming;
    _outgoingKey = _incomingKey;
    _incoming = widget.child;
    _incomingKey = widget.transitionKey;
    _activeKind = widget.kind;
    _controller.duration = widget.kind == KNavTransitionKind.back
        ? KMotion.screenOut
        : KMotion.screenIn;
    _controller.forward(from: 0.0);
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_handleStatus);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          final outVals = KScreenTransition.outgoingValues(_activeKind, t);
          final inVals = KScreenTransition.incomingValues(_activeKind, t);

          return Stack(
            fit: StackFit.expand,
            children: [
              if (_outgoing != null && t < 1.0)
                IgnorePointer(
                  child: ExcludeSemantics(
                    child: Opacity(
                      key: ValueKey<String>('vt_out_$_outgoingKey'),
                      opacity: outVals.opacity.clamp(0.0, 1.0),
                      child: Transform.translate(
                        offset: Offset(outVals.dx, 0),
                        child: Transform.scale(
                          scale: outVals.scale,
                          child: _outgoing,
                        ),
                      ),
                    ),
                  ),
                ),
              Opacity(
                key: ValueKey<String>('vt_in_$_incomingKey'),
                opacity: inVals.opacity.clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(inVals.dx, 0),
                  child: Transform.scale(scale: inVals.scale, child: _incoming),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
