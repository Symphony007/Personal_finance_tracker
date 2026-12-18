import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Visual state bundle shared across interactive UI kit controls.
class KInteractiveVisualState {
  const KInteractiveVisualState({
    required this.pressed,
    required this.focused,
    required this.disabled,
    required this.reduceMotion,
  });

  final bool pressed;
  final bool focused;
  final bool disabled;
  final bool reduceMotion;
}

/// Shared press, focus, disabled, and reduce-motion handler for UI kit widgets.
///
/// Guarantees a minimum [KSize.touchMin] (48x48 dp) hit target and provides
/// press scale/opacity feedback driven exclusively by [KMotion].
class KInteractiveSurface extends StatefulWidget {
  const KInteractiveSurface({
    super.key,
    required this.onTap,
    required this.builder,
    this.pressScale = 1.0,
    this.minWidth = KSize.touchMin,
    this.minHeight = KSize.touchMin,
    this.borderRadius,
  });

  final VoidCallback? onTap;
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

  bool get _enabled => widget.onTap != null;

  void _setPressed(bool value) {
    if (!_enabled || _pressed == value) return;
    setState(() => _pressed = value);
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
    );

    final child = AnimatedScale(
      scale: state.pressed && !reduceMotion ? widget.pressScale : 1.0,
      duration: duration,
      curve: curve,
      child: AnimatedOpacity(
        opacity: state.pressed ? 0.88 : 1.0,
        duration: duration,
        curve: curve,
        child: widget.builder(context, state),
      ),
    );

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
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: _enabled ? (_) => _setPressed(true) : null,
        onTapUp: _enabled ? (_) => _setPressed(false) : null,
        onTapCancel: _enabled ? () => _setPressed(false) : null,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: widget.minWidth,
            minHeight: widget.minHeight,
          ),
          child: ClipRRect(
            borderRadius:
                widget.borderRadius ?? BorderRadius.circular(KRadius.pill),
            child: child,
          ),
        ),
      ),
    );
  }
}
