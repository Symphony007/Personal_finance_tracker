import 'package:koshya/domain/money.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Integer-paise count-up display restricted to Home showpiece totals (M13).
///
/// Never used in lists, details, sheets, or exports. Interpolates integer
/// paise over [KMotion.showpiece] (`<= 900 ms`), formats every frame via
/// [Money], guarantees the final frame matches [value] exactly, and reports
/// the final value immediately to [Semantics]. Skips animation when
/// `KEffects.countUp` is off or `MediaQuery.disableAnimations` is true.
class KCountUp extends StatefulWidget {
  const KCountUp({
    super.key,
    required this.value,
    this.style,
    this.color,
    this.includeRupeeSymbol = true,
    this.signed = false,
    this.duration = KMotion.showpiece,
    this.curve = KMotion.easeOutQuart,
    this.alignment = Alignment.centerLeft,
    this.maxScale = KText.heroMaxScale,
  });

  final Money value;
  final TextStyle? style;
  final Color? color;
  final bool includeRupeeSymbol;
  final bool signed;
  final Duration duration;
  final Curve curve;
  final Alignment alignment;
  final double maxScale;

  @override
  State<KCountUp> createState() => _KCountUpState();
}

class _KCountUpState extends State<KCountUp>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  int _fromPaise = 0;
  int _toPaise = 0;
  bool _initialized = false;
  bool _countUpEnabled = true;

  @override
  void initState() {
    super.initState();
    _toPaise = widget.value.paise;
    _controller = AnimationController(vsync: this, duration: widget.duration);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final enabled = KEffectsScope.effectiveOf(context).countUp;
    _countUpEnabled = enabled;
    if (!_initialized) {
      _initialized = true;
      _toPaise = widget.value.paise;
      if (enabled && _toPaise != 0) {
        _fromPaise = 0;
        _controller.forward(from: 0);
      } else {
        _fromPaise = _toPaise;
        _controller.value = 1;
      }
    } else if (!enabled && _controller.isAnimating) {
      _fromPaise = _toPaise;
      _controller.value = 1;
    }
  }

  @override
  void didUpdateWidget(covariant KCountUp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration != oldWidget.duration) {
      _controller.duration = widget.duration;
    }
    if (widget.value.paise != oldWidget.value.paise) {
      final enabled = KEffectsScope.effectiveOf(context).countUp;
      _countUpEnabled = enabled;
      if (enabled) {
        _fromPaise = _currentPaise();
        _toPaise = widget.value.paise;
        _controller.forward(from: 0);
      } else {
        _fromPaise = widget.value.paise;
        _toPaise = widget.value.paise;
        _controller.value = 1;
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  int _currentPaise() {
    if (!_countUpEnabled || _controller.value >= 1.0) {
      return _toPaise;
    }
    final eased = widget.curve.transform(_controller.value);
    return _fromPaise + ((_toPaise - _fromPaise) * eased).round();
  }

  String _format(int paise) {
    final money = Money.fromPaise(paise);
    return widget.signed
        ? money.formatSigned(includeRupeeSymbol: widget.includeRupeeSymbol)
        : money.format(includeRupeeSymbol: widget.includeRupeeSymbol);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final finalFormatted = _format(widget.value.paise);
    final baseStyle = (widget.style ?? KText.hero).copyWith(
      color: widget.color ?? p.ink,
    );
    final systemScale = MediaQuery.textScalerOf(context).scale(1.0);
    final clampedScale = systemScale.clamp(1.0, widget.maxScale);

    return Semantics(
      label: finalFormatted,
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: widget.alignment,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return Text(
              _format(_currentPaise()),
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.visible,
              textScaler: TextScaler.linear(clampedScale),
              style: baseStyle,
            );
          },
        ),
      ),
    );
  }
}
