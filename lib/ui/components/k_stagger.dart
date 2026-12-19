import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Ported CSS `.stagger` / `riseIn` entry motion (`src/index.css` lines 119–126,
/// 173–174) within the approved `<= 500 ms` screen tier.
///
/// Uses opacity + vertical translate only (CSS `blur(4px) -> 0` omitted per
/// rule prohibiting blur animation). Honours `MediaQuery.disableAnimations`.
class KStaggerItem extends StatelessWidget {
  const KStaggerItem({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  static const double _maxStaggerRatio = 0.22;
  static const double _stepRatio = 0.04;
  static const double _slideOffset = 12.0;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) return child;

    final clamped = index.clamp(0, 6);
    final start = (clamped * _stepRatio).clamp(0.0, _maxStaggerRatio);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: KMotion.screenIn,
      curve: Interval(start, 1.0, curve: KMotion.apple),
      builder: (context, t, inner) {
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, _slideOffset * (1.0 - t)),
            child: inner,
          ),
        );
      },
      child: child,
    );
  }
}
