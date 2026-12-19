import 'dart:math' as math;

import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Semantic colour tone for formatted money values.
enum KAmountTone { spent, received, transfer }

/// Typography size variant for [KAmountText].
enum KAmountStyle { row, section, hero, addHero }

/// Displays an already-formatted money string with tabular figures.
///
/// Never truncates or ellipsizes amounts (guideline T5), never counts up
/// (guideline M13), cross-fades changes in at most 150 ms, and caps the
/// [KAmountStyle.hero] variant at 130% text scaling (guideline T4).
class KAmountText extends StatelessWidget {
  const KAmountText({
    super.key,
    required this.amount,
    this.tone = KAmountTone.spent,
    this.style = KAmountStyle.row,
    this.enabled = true,
    this.textAlign = TextAlign.right,
    this.semanticLabel,
    this.animateChanges = true,
    this.colorOverride,
    this.prefix,
  });

  final String amount;
  final KAmountTone tone;
  final KAmountStyle style;
  final bool enabled;
  final TextAlign textAlign;
  final String? semanticLabel;
  final bool animateChanges;
  final Color? colorOverride;

  /// Optional leading sign/currency span (for example `'− ₹'` or `'+ ₹'`)
  /// separated by [KSpace.xs] for the Add sheet hero layout.
  final String? prefix;

  Color _color(KPalette p) {
    if (colorOverride != null) return colorOverride!;
    if (!enabled) return p.textSecondary;
    return switch (tone) {
      KAmountTone.spent => p.ink,
      KAmountTone.received => p.received,
      KAmountTone.transfer => p.textSecondary,
    };
  }

  TextStyle _textStyle(KPalette p) {
    final base = switch (style) {
      KAmountStyle.row => KText.rowAmount,
      KAmountStyle.section => KText.sectionTitle.copyWith(
        fontFeatures: KText.rowAmount.fontFeatures,
      ),
      KAmountStyle.hero => KText.hero,
      KAmountStyle.addHero => KText.addHero,
    };
    return base.copyWith(color: _color(p));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final fadeDuration = reduceMotion ? KMotion.reduceMotion : KMotion.fastIn;
    final reverseDuration = reduceMotion
        ? KMotion.reduceMotion
        : KMotion.fastOut;

    final resolvedStyle = _textStyle(p);
    final rawText = Text(
      amount,
      key: ValueKey<String>(prefix == null ? amount : '$prefix$amount'),
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.visible,
      textAlign: textAlign,
      semanticsLabel: prefix == null ? semanticLabel : null,
      style: resolvedStyle,
    );

    Widget text = prefix == null
        ? rawText
        : Semantics(
            label: semanticLabel ?? '$prefix $amount',
            excludeSemantics: true,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  prefix!,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.visible,
                  style: resolvedStyle,
                ),
                const SizedBox(width: KSpace.xs),
                rawText,
              ],
            ),
          );

    if (style == KAmountStyle.hero || style == KAmountStyle.addHero) {
      final currentScale = MediaQuery.textScalerOf(context).scale(1.0);
      final cappedScale = math.min(currentScale, KText.heroMaxScale);
      text = MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(cappedScale)),
        child: text,
      );
    }

    if (!animateChanges) {
      return text;
    }

    return AnimatedSwitcher(
      duration: fadeDuration,
      reverseDuration: reverseDuration,
      switchInCurve: Curves.linear,
      switchOutCurve: Curves.linear,
      transitionBuilder: (child, animation) =>
          FadeTransition(opacity: animation, child: child),
      child: text,
    );
  }
}
