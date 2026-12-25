import 'package:flutter/services.dart';
import 'package:koshya/domain/app_lock/app_lock_models.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Reusable 6-digit masked PIN indicator + numeric keypad built from Koshya
/// design tokens (zero raw colours, font sizes, or durations).
class KPinEntryPanel extends StatelessWidget {
  const KPinEntryPanel({
    super.key,
    required this.digits,
    required this.onDigit,
    required this.onBackspace,
    this.errorText,
    this.disabled = false,
    this.busy = false,
    this.showBiometricButton = false,
    this.onBiometricPressed,
  });

  final String digits;
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final String? errorText;
  final bool disabled;
  final bool busy;
  final bool showBiometricButton;
  final VoidCallback? onBiometricPressed;

  static const List<String> _digitLabels = <String>[
    'zero',
    'one',
    'two',
    'three',
    'four',
    'five',
    'six',
    'seven',
    'eight',
    'nine',
  ];

  Widget _buildKey(
    BuildContext context, {
    required String display,
    required String semanticLabel,
    required VoidCallback? onTap,
    Widget? icon,
  }) {
    final p = context.kColors;
    final enabled = onTap != null;
    return Expanded(
      child: Semantics(
        button: true,
        enabled: enabled,
        label: semanticLabel,
        excludeSemantics: true,
        child: KInteractiveSurface(
          onTap: enabled
              ? () {
                  HapticFeedback.selectionClick();
                  onTap();
                }
              : null,
          pressScale: 0.94,
          minWidth: KSize.touchMin,
          minHeight: KSize.keypadKey,
          borderRadius: BorderRadius.circular(KRadius.pill),
          builder: (context, state) => KGlassControlSurface(
            borderRadius: BorderRadius.circular(KRadius.pill),
            variant: enabled
                ? KGlassControlVariant.standard
                : KGlassControlVariant.disabled,
            pressed: state.pressed,
            focused: state.focused,
            child: SizedBox(
              height: KSize.keypadKey,
              child: Center(
                child:
                    icon ??
                    Text(
                      display,
                      style: KText.keypadKey.copyWith(
                        color: enabled ? p.ink : p.textSecondary,
                      ),
                    ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDigitRow(BuildContext context, List<String> keys) {
    final active = !disabled && !busy && digits.length < kAppLockPinLength;
    return Row(
      children: [
        for (var i = 0; i < keys.length; i++) ...[
          if (i > 0) const SizedBox(width: KGlassMetrics.keypadGapX),
          _buildKey(
            context,
            display: keys[i],
            semanticLabel: _digitLabels[int.parse(keys[i])],
            onTap: active ? () => onDigit(keys[i]) : null,
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final canBackspace = !disabled && !busy && digits.isNotEmpty;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: '${digits.length} of $kAppLockPinLength digits entered',
          excludeSemantics: true,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < kAppLockPinLength; i++) ...[
                if (i > 0) const SizedBox(width: KSpace.lg),
                AnimatedContainer(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? KMotion.reduceMotion
                      : KMotion.fastIn,
                  width: KSpace.md,
                  height: KSpace.md,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < digits.length ? p.ink : KColors.transparent,
                    border: Border.all(
                      color: i < digits.length
                          ? p.ink
                          : (errorText != null
                                ? p.destructive
                                : p.borderStrong),
                      width: KStroke.hairline + KStroke.thin,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: KSpace.lg),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: KSpace.xxl + KSpace.sm),
          child: Center(
            child: errorText != null
                ? Semantics(
                    liveRegion: true,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        ExcludeSemantics(
                          child: KIcon(
                            'x',
                            size: KSpace.lg,
                            color: p.destructive,
                          ),
                        ),
                        const SizedBox(width: KSpace.xs),
                        Flexible(
                          child: Text(
                            errorText!,
                            textAlign: TextAlign.center,
                            style: KText.secondary.copyWith(
                              color: p.destructive,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : (busy
                      ? Text(
                          'Checking PIN...',
                          style: KText.secondary.copyWith(
                            color: p.textSecondary,
                          ),
                        )
                      : const SizedBox.shrink()),
          ),
        ),
        const SizedBox(height: KSpace.md),
        _buildDigitRow(context, const ['1', '2', '3']),
        const SizedBox(height: KGlassMetrics.keypadGapY),
        _buildDigitRow(context, const ['4', '5', '6']),
        const SizedBox(height: KGlassMetrics.keypadGapY),
        _buildDigitRow(context, const ['7', '8', '9']),
        const SizedBox(height: KGlassMetrics.keypadGapY),
        Row(
          children: [
            if (showBiometricButton && onBiometricPressed != null)
              _buildKey(
                context,
                display: '',
                semanticLabel: 'Use fingerprint or face',
                onTap: (!disabled && !busy) ? onBiometricPressed : null,
                icon: KIcon(
                  'shield',
                  size: KSpace.xxl,
                  color: (!disabled && !busy) ? p.ink : p.textSecondary,
                ),
              )
            else
              const Expanded(child: SizedBox(height: KSize.keypadKey)),
            const SizedBox(width: KGlassMetrics.keypadGapX),
            _buildKey(
              context,
              display: '0',
              semanticLabel: 'zero',
              onTap: (!disabled && !busy && digits.length < kAppLockPinLength)
                  ? () => onDigit('0')
                  : null,
            ),
            const SizedBox(width: KGlassMetrics.keypadGapX),
            _buildKey(
              context,
              display: '',
              semanticLabel: 'Backspace',
              onTap: canBackspace ? onBackspace : null,
              icon: KIcon(
                'left',
                size: KSpace.xxl,
                color: canBackspace ? p.ink : p.textSecondary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
