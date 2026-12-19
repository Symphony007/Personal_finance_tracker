import 'package:koshya/domain/money.dart';
import 'package:koshya/ui/components/k_interactive_surface.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

/// 3 × 4 custom amount keypad matching `dark_07_add_sheet_*` render spec.
///
/// Keys are borderless transparent (`surfaceMuted` on press), height 48 dp
/// ([KSize.touchMin]), radius 16 ([KRadius.input]), text size 24
/// ([KText.keypadKey]), gaps 12 dp horizontal / 4 dp vertical, one semantic
/// label per key, no haptics, and reduce-motion honoured.
class KAmountKeypad extends StatelessWidget {
  const KAmountKeypad({
    super.key,
    required this.onKeyPressed,
    this.enabled = true,
  });

  final ValueChanged<AmountKeypadKey> onKeyPressed;
  final bool enabled;

  static const double _pressScale = 0.98;

  static final List<List<_KeypadSpec>> _rows = [
    [
      _KeypadSpec.digit(1, 'one'),
      _KeypadSpec.digit(2, 'two'),
      _KeypadSpec.digit(3, 'three'),
    ],
    [
      _KeypadSpec.digit(4, 'four'),
      _KeypadSpec.digit(5, 'five'),
      _KeypadSpec.digit(6, 'six'),
    ],
    [
      _KeypadSpec.digit(7, 'seven'),
      _KeypadSpec.digit(8, 'eight'),
      _KeypadSpec.digit(9, 'nine'),
    ],
    [
      const _KeypadSpec(
        key: AmountKeypadKey.decimalPoint(),
        semanticLabel: 'decimal point',
        label: '.',
      ),
      _KeypadSpec.digit(0, 'zero'),
      const _KeypadSpec(
        key: AmountKeypadKey.backspace(),
        semanticLabel: 'delete',
        isBackspace: true,
      ),
    ],
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var r = 0; r < _rows.length; r++) ...[
          if (r > 0) const SizedBox(height: KGlassMetrics.keypadGapY),
          Row(
            children: [
              for (var c = 0; c < _rows[r].length; c++) ...[
                if (c > 0) const SizedBox(width: KGlassMetrics.keypadGapX),
                Expanded(
                  child: _KeypadButton(
                    spec: _rows[r][c],
                    enabled: enabled,
                    onTap: () => onKeyPressed(_rows[r][c].key),
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _KeypadSpec {
  const _KeypadSpec({
    required this.key,
    required this.semanticLabel,
    this.label,
    this.isBackspace = false,
  });

  factory _KeypadSpec.digit(int value, String word) {
    return _KeypadSpec(
      key: AmountKeypadKey.digit(value),
      semanticLabel: word,
      label: value.toString(),
    );
  }

  final AmountKeypadKey key;
  final String semanticLabel;
  final String? label;
  final bool isBackspace;
}

class _KeypadButton extends StatelessWidget {
  const _KeypadButton({
    required this.spec,
    required this.enabled,
    required this.onTap,
  });

  final _KeypadSpec spec;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    return Semantics(
      button: true,
      enabled: enabled,
      label: spec.semanticLabel,
      excludeSemantics: true,
      child: KInteractiveSurface(
        onTap: enabled ? onTap : null,
        pressScale: KAmountKeypad._pressScale,
        minWidth: KSize.touchMin,
        minHeight: KSize.touchMin,
        borderRadius: BorderRadius.circular(KRadius.input),
        builder: (context, state) {
          final bg = state.disabled
              ? KColors.transparent
              : (state.pressed ? p.surfaceMuted : KColors.transparent);
          final fg = state.disabled ? p.textSecondary : p.ink;
          final duration = state.reduceMotion
              ? KMotion.reduceMotion
              : (state.pressed ? KMotion.fastIn : KMotion.fastOut);
          final curve = state.reduceMotion
              ? Curves.linear
              : (state.pressed ? KMotion.enter : KMotion.exit);

          return TweenAnimationBuilder<Color?>(
            tween: ColorTween(end: bg),
            duration: duration,
            curve: curve,
            builder: (context, animatedBg, _) {
              return Container(
                constraints: const BoxConstraints(
                  minWidth: KSize.touchMin,
                  minHeight: KSize.touchMin,
                ),
                decoration: BoxDecoration(
                  color: animatedBg ?? bg,
                  borderRadius: BorderRadius.circular(KRadius.input),
                  border: state.focused
                      ? Border.all(color: p.ink, width: KStroke.focus)
                      : null,
                ),
                alignment: Alignment.center,
                child: spec.isBackspace
                    ? Icon(LucideIcons300.delete, size: KSpace.xxl, color: fg)
                    : Text(
                        spec.label!,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.clip,
                        style: KText.keypadKey.copyWith(color: fg),
                      ),
              );
            },
          );
        },
      ),
    );
  }
}
