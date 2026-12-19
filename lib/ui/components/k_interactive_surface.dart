import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Visual state bundle shared across interactive UI kit controls.
class KInteractiveVisualState {
  const KInteractiveVisualState({
    required this.pressed,
    required this.focused,
    required this.disabled,
    required this.reduceMotion,
    required this.duration,
    required this.curve,
  });

  final bool pressed;
  final bool focused;
  final bool disabled;
  final bool reduceMotion;
  final Duration duration;
  final Curve curve;
}

/// Shared instant touch-down, focus, disabled, and reduce-motion handler.
///
/// Uses a passive [Listener] so touch-down feedback begins immediately (within
/// 100 ms per guideline M5) even inside scrollables, while [GestureDetector]
/// handles tap activation. Never wraps subtrees in [Opacity] (M23).
class KInteractiveSurface extends StatefulWidget {
  const KInteractiveSurface({
    super.key,
    required this.onTap,
    this.onLongPress,
    required this.builder,
    this.pressScale = 1.0,
    this.minWidth = KSize.touchMin,
    this.minHeight = KSize.touchMin,
    this.borderRadius,
  });

  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Widget Function(BuildContext context, KInteractiveVisualState state)
  builder;
  final double pressScale;
  final double minWidth;
  final double minHeight;
  final BorderRadius? borderRadius;

  @override
  State<KInteractiveSurface> createState() => _KInteractiveSurfaceState();
}

class _KInteractiveSurfaceState extends State<KInteractiveSurface> {
  bool _pressed = false;
  bool _focused = false;
  Offset? _downPosition;

  bool get _enabled => widget.onTap != null;

  void _setPressed(bool value) {
    if (!_enabled || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  void didUpdateWidget(KInteractiveSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled && _pressed) {
      _pressed = false;
      _downPosition = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion
        ? KMotion.reduceMotion
        : (_pressed ? KMotion.fastIn : KMotion.fastOut);
    final curve = reduceMotion
        ? Curves.linear
        : (_pressed ? KMotion.enter : KMotion.exit);

    final state = KInteractiveVisualState(
      pressed: _pressed && _enabled,
      focused: _focused && _enabled,
      disabled: !_enabled,
      reduceMotion: reduceMotion,
      duration: duration,
      curve: curve,
    );

    final built = widget.builder(context, state);
    final scaled = widget.pressScale != 1.0
        ? AnimatedScale(
            scale: state.pressed && !reduceMotion ? widget.pressScale : 1.0,
            duration: duration,
            curve: curve,
            child: built,
          )
        : built;

    return FocusableActionDetector(
      enabled: _enabled,
      onShowFocusHighlight: (focused) {
        if (_focused != focused) {
          setState(() => _focused = focused);
        }
      },
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<Intent>(
          onInvoke: (_) {
            widget.onTap?.call();
            return null;
          },
        ),
      },
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: _enabled
            ? (event) {
                _downPosition = event.position;
                _setPressed(true);
              }
            : null,
        onPointerMove: _enabled
            ? (event) {
                if (_downPosition != null &&
                    (event.position - _downPosition!).distance > KSpace.sm) {
                  _setPressed(false);
                }
              }
            : null,
        onPointerUp: _enabled
            ? (_) {
                _downPosition = null;
                _setPressed(false);
              }
            : null,
        onPointerCancel: _enabled
            ? (_) {
                _downPosition = null;
                _setPressed(false);
              }
            : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onLongPress: _enabled ? widget.onLongPress : null,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: widget.minWidth,
              minHeight: widget.minHeight,
            ),
            child: ClipRRect(
              borderRadius:
                  widget.borderRadius ?? BorderRadius.circular(KRadius.pill),
              child: scaled,
            ),
          ),
        ),
      ),
    );
  }
}
