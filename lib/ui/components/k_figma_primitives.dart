import 'dart:math' as math;

import 'package:koshya/domain/money.dart';
import 'package:koshya/ui/components/k_icon.dart';
import 'package:koshya/ui/components/k_interactive_surface.dart';
import 'package:koshya/ui/components/k_surfaces.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Shared toggle switch ported from `Toggle` in `src/ui.tsx` lines 344–350.
///
/// Visual track is `52x32` dp wrapped inside a `48x48` minimum hit target.
class KToggle extends StatelessWidget {
  const KToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final enabled = onChanged != null;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion
        ? KMotion.reduceMotion
        : (value ? KMotion.fastIn : KMotion.fastOut);
    final curve = reduceMotion
        ? Curves.linear
        : (value ? KMotion.enter : KMotion.exit);

    return Semantics(
      toggled: value,
      enabled: enabled,
      label: semanticLabel,
      excludeSemantics: true,
      child: KInteractiveSurface(
        onTap: enabled ? () => onChanged!(!value) : null,
        minWidth: KSize.button,
        minHeight: KSize.touchMin,
        borderRadius: BorderRadius.circular(KRadius.pill),
        builder: (context, state) {
          return Center(
            widthFactor: 1.0,
            heightFactor: 1.0,
            child: value
                ? AnimatedContainer(
                    duration: duration,
                    curve: curve,
                    width: KSize.button,
                    height: KSpace.xxxl,
                    padding: const EdgeInsets.all(KSpace.xs),
                    decoration: BoxDecoration(
                      color: p.ink,
                      borderRadius: BorderRadius.circular(KRadius.pill),
                      border: state.focused
                          ? Border.all(
                              color: p.borderStrong,
                              width: KStroke.focus,
                            )
                          : null,
                    ),
                    child: AnimatedAlign(
                      duration: duration,
                      curve: curve,
                      alignment: Alignment.centerRight,
                      child: Container(
                        width: KSpace.xxl,
                        height: KSpace.xxl,
                        decoration: BoxDecoration(
                          color: p.onInk,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  )
                : SizedBox(
                    width: KSize.button,
                    height: KSpace.xxxl,
                    child: KGlassControlSurface(
                      borderRadius: BorderRadius.circular(KRadius.pill),
                      variant: enabled
                          ? KGlassControlVariant.standard
                          : KGlassControlVariant.disabled,
                      pressed: state.pressed,
                      focused: state.focused,
                      padding: const EdgeInsets.all(KSpace.xs),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: KSpace.xxl,
                          height: KSpace.xxl,
                          decoration: BoxDecoration(
                            color: p.textSecondary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                  ),
          );
        },
      ),
    );
  }
}

/// Circular initial avatar ported from `Avatar` in `src/ui.tsx` lines 365–371.
class KAvatar extends StatelessWidget {
  const KAvatar({super.key, required this.name, this.size = KSize.iconCircle});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final trimmed = name.trim();
    final initial = (trimmed.isEmpty ? 'K' : trimmed[0]).toUpperCase();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: p.ink, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: KText.rowTitle.copyWith(
          color: p.onInk,
          fontSize: math.max(KText.caption.fontSize!, size * 0.42),
        ),
      ),
    );
  }
}

/// Circular glass avatar displaying the user's uppercased initial when [name]
/// is non-empty, or a neutral `user` icon when empty (never falls back to `K`).
///
/// Uses [KGlassControlSurface] (no live `BackdropFilter`) so it stays cheap
/// inside scroll views such as the Home header.
class KGlassAvatar extends StatelessWidget {
  const KGlassAvatar({
    super.key,
    required this.name,
    this.size = KSize.touchMin,
    this.pressed = false,
    this.focused = false,
  });

  final String name;
  final double size;
  final bool pressed;
  final bool focused;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final trimmed = name.trim();
    final hasInitial = trimmed.isNotEmpty;
    final initial = hasInitial ? trimmed[0].toUpperCase() : '';
    final iconSize = math.max(KSpace.xl, size * 0.42);
    final glyphSize = math.max(KText.rowTitle.fontSize!, size * 0.38);

    return SizedBox(
      width: size,
      height: size,
      child: KGlassControlSurface(
        borderRadius: BorderRadius.circular(KRadius.pill),
        pressed: pressed,
        focused: focused,
        padding: EdgeInsets.all(KSpace.xs),
        child: Center(
          child: hasInitial
              ? FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    initial,
                    maxLines: 1,
                    softWrap: false,
                    style: KText.rowTitle.copyWith(
                      color: p.ink,
                      fontWeight: FontWeight.w600,
                      fontSize: glyphSize,
                    ),
                  ),
                )
              : KIcon('user', size: iconSize, color: p.textSecondary),
        ),
      ),
    );
  }
}

/// Push-screen top bar ported from `BackBar` in `src/ui.tsx` lines 528–534.
class KBackBar extends StatelessWidget {
  const KBackBar({
    super.key,
    required this.title,
    required this.onBack,
    this.trailing,
  });

  final String title;
  final VoidCallback onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    return SizedBox(
      height: KSize.touchMin,
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Back',
            excludeSemantics: true,
            child: KInteractiveSurface(
              onTap: onBack,
              minWidth: KSize.touchMin,
              minHeight: KSize.touchMin,
              borderRadius: BorderRadius.circular(KRadius.pill),
              builder: (context, state) => SizedBox(
                width: KSize.touchMin,
                height: KSize.touchMin,
                child: KGlassControlSurface(
                  borderRadius: BorderRadius.circular(KRadius.pill),
                  pressed: state.pressed,
                  focused: state.focused,
                  child: Center(
                    child: KIcon('left', size: KSpace.xl, color: p.ink),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: KText.rowAmount.copyWith(color: p.ink),
              ),
            ),
          ),
          SizedBox(
            width: KSize.touchMin,
            child: Align(
              alignment: Alignment.centerRight,
              child: trailing ?? const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}

/// Month switcher ported from `MonthSwitcher` in `src/ui.tsx` lines 419–428.
class KMonthSwitcher extends StatelessWidget {
  const KMonthSwitcher({
    super.key,
    required this.title,
    required this.onPrevious,
    required this.onNext,
    this.previousEnabled = true,
    this.nextEnabled = true,
  });

  final String title;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final bool previousEnabled;
  final bool nextEnabled;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    Widget navButton({
      required String label,
      required String iconName,
      required bool enabled,
      required VoidCallback onTap,
    }) {
      return Semantics(
        button: true,
        enabled: enabled,
        label: label,
        excludeSemantics: true,
        child: KInteractiveSurface(
          onTap: enabled ? onTap : null,
          minWidth: KSize.touchMin,
          minHeight: KSize.touchMin,
          borderRadius: BorderRadius.circular(KRadius.pill),
          builder: (context, state) => SizedBox(
            width: KSize.touchMin,
            height: KSize.touchMin,
            child: KGlassControlSurface(
              borderRadius: BorderRadius.circular(KRadius.pill),
              variant: enabled
                  ? KGlassControlVariant.standard
                  : KGlassControlVariant.disabled,
              pressed: state.pressed,
              focused: state.focused,
              child: Center(
                child: KIcon(
                  iconName,
                  size: KSpace.xl,
                  color: enabled ? p.ink : p.textSecondary,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        navButton(
          label: 'Previous month',
          iconName: 'left',
          enabled: previousEnabled,
          onTap: onPrevious,
        ),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: KText.monthTitle.copyWith(color: p.ink),
          ),
        ),
        navButton(
          label: 'Next month',
          iconName: 'right',
          enabled: nextEnabled,
          onTap: onNext,
        ),
      ],
    );
  }
}

/// Interactive daily bars chart ported from `DailyBars` in `src/ui.tsx`
/// lines 430–451 (uses integer paise values).
class KDailyBars extends StatelessWidget {
  const KDailyBars({
    super.key,
    required this.valuesPaise,
    required this.selectedIndex,
    required this.onSelect,
    required this.monthLabel,
    required this.futureStartIndex,
  });

  final List<int> valuesPaise;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final String monthLabel;
  final int futureStartIndex;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final n = valuesPaise.length;
    if (n == 0) return const SizedBox.shrink();
    final safeIndex = selectedIndex.clamp(0, n - 1);
    final maxVal = math.max(1, valuesPaise.reduce(math.max));
    final selectedAmount = Money.fromPaise(valuesPaise[safeIndex]).format();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final growDuration = reduceMotion
        ? KMotion.reduceMotion
        : KMotion.dailyBarGrow;
    final alignX = (((safeIndex + 0.5) / n) * 2.0 - 1.0).clamp(-0.72, 0.72);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: KGlassMetrics.dailyBarsTopPad,
          ),
          child: Align(
            alignment: Alignment(alignX, 0.0),
            child: AnimatedSwitcher(
              duration: reduceMotion ? KMotion.reduceMotion : KMotion.tooltipIn,
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.14),
                    end: Offset.zero,
                  ).animate(anim),
                  child: child,
                ),
              ),
              child: KGlassControlSurface(
                key: ValueKey<String>('tip-$monthLabel-$safeIndex'),
                borderRadius: BorderRadius.circular(KSpace.md),
                variant: KGlassControlVariant.selected,
                strongRing: true,
                padding: const EdgeInsets.symmetric(
                  horizontal: KSpace.md,
                  vertical: KSpace.xs + 2,
                ),
                child: Text(
                  '${safeIndex + 1} $monthLabel · $selectedAmount',
                  style: KText.secondary.copyWith(
                    color: p.ink,
                    fontFeatures: KText.rowAmount.fontFeatures,
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(
          height: KGlassMetrics.dailyBarsHeight,
          child: LayoutBuilder(
            builder: (context, constraints) {
              void selectAtX(double dx) {
                final w = constraints.maxWidth;
                if (w <= 0 || n <= 0) return;
                final idx = ((dx / w) * n).floor().clamp(0, n - 1);
                if (idx != safeIndex) onSelect(idx);
              }

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: (d) => selectAtX(d.localPosition.dx),
                onHorizontalDragUpdate: (d) => selectAtX(d.localPosition.dx),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < n; i++)
                      Expanded(
                        child: Semantics(
                          button: true,
                          selected: i == safeIndex,
                          label: i >= futureStartIndex
                              ? '${i + 1} $monthLabel, upcoming'
                              : '${i + 1} $monthLabel, ${Money.fromPaise(valuesPaise[i]).format()}',
                          excludeSemantics: true,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => onSelect(i),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 1.5,
                              ),
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: TweenAnimationBuilder<double>(
                                  key: ValueKey<String>('$monthLabel-$i'),
                                  tween: Tween<double>(begin: 0, end: 1),
                                  duration: growDuration,
                                  curve: reduceMotion
                                      ? Curves.linear
                                      : Interval(
                                          ((i * 12) / 850).clamp(0.0, 0.35),
                                          1.0,
                                          curve: KMotion.snap,
                                        ),
                                  builder: (context, t, _) {
                                    final isFuture = i >= futureStartIndex;
                                    final targetH =
                                        isFuture && valuesPaise[i] == 0
                                        ? 2.0
                                        : math.max(
                                            5.0,
                                            (valuesPaise[i] / maxVal) *
                                                KGlassMetrics.dailyBarsMaxBar,
                                          );
                                    return Transform.scale(
                                      scaleY: t,
                                      alignment: Alignment.bottomCenter,
                                      child: Container(
                                        height: targetH,
                                        decoration: BoxDecoration(
                                          color: i == safeIndex
                                              ? p.ink
                                              : (isFuture
                                                    ? p.surfaceMuted
                                                    : p.silver),
                                          borderRadius: BorderRadius.circular(
                                            KRadius.pill,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: KSpace.sm),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final d in [1, 8, 15, 22, n])
              Text(
                '$d',
                style: KText.caption.copyWith(
                  color: p.textSecondary,
                  fontWeight: FontWeight.w400,
                  fontFeatures: KText.rowAmount.fontFeatures,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Category breakdown bar ported from `CategoryBar` in `src/ui.tsx` lines
/// 453–463 (accepts [Money] integer paise).
class KCategoryBar extends StatelessWidget {
  const KCategoryBar({
    super.key,
    required this.name,
    required this.icon,
    required this.amount,
    required this.percent,
    this.onTap,
    this.semanticLabel,
  });

  final String name;
  final Widget icon;
  final Money amount;
  final int percent;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final clamped = (percent.clamp(0, 100)) / 100.0;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final formattedAmount = amount.format();
    final isLargeText = MediaQuery.textScalerOf(context).scale(1.0) > 1.3;

    Widget buildContent(Color bg, bool focused) {
      final header = isLargeText
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    icon,
                    const SizedBox(width: KSpace.sm),
                    Expanded(
                      child: Text(
                        name,
                        style: KText.body.copyWith(
                          color: p.ink,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: KSpace.xs),
                Wrap(
                  spacing: KSpace.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      formattedAmount,
                      style: KText.rowAmount.copyWith(color: p.ink),
                    ),
                    Text(
                      '$percent%',
                      style: KText.secondary.copyWith(
                        color: p.textSecondary,
                        fontFeatures: KText.rowAmount.fontFeatures,
                      ),
                    ),
                  ],
                ),
              ],
            )
          : Row(
              children: [
                icon,
                const SizedBox(width: KSpace.sm),
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: KText.body.copyWith(
                      color: p.ink,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: KSpace.sm),
                Text(
                  formattedAmount,
                  maxLines: 1,
                  softWrap: false,
                  style: KText.rowAmount.copyWith(color: p.ink),
                ),
                const SizedBox(width: KSpace.xs),
                Text(
                  '$percent%',
                  maxLines: 1,
                  softWrap: false,
                  style: KText.secondary.copyWith(
                    color: p.textSecondary,
                    fontFeatures: KText.rowAmount.fontFeatures,
                  ),
                ),
              ],
            );

      return Container(
        constraints: const BoxConstraints(minHeight: KSize.touchMin),
        padding: const EdgeInsets.symmetric(vertical: KSpace.md),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(KRadius.input),
          border: focused
              ? Border.all(color: p.ink, width: KStroke.focus)
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            header,
            const SizedBox(height: KSpace.sm),
            ClipRRect(
              borderRadius: BorderRadius.circular(KRadius.pill),
              child: Container(
                height: KSize.barTrack,
                color: p.surfaceMuted,
                alignment: Alignment.centerLeft,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: clamped),
                  duration: reduceMotion
                      ? KMotion.reduceMotion
                      : KMotion.categoryBarGrow,
                  curve: reduceMotion ? Curves.linear : KMotion.apple,
                  builder: (context, t, child) => Transform.scale(
                    scaleX: t,
                    alignment: Alignment.centerLeft,
                    child: child,
                  ),
                  child: Container(
                    width: double.infinity,
                    height: KSize.barTrack,
                    decoration: BoxDecoration(
                      color: p.ink,
                      borderRadius: BorderRadius.circular(KRadius.pill),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (onTap == null) {
      return Semantics(
        label: semanticLabel ?? '$name, $formattedAmount, $percent percent',
        excludeSemantics: true,
        child: buildContent(KColors.transparent, false),
      );
    }
    return Semantics(
      button: true,
      label:
          semanticLabel ??
          '$name, $formattedAmount, $percent percent. Show transactions',
      excludeSemantics: true,
      child: KInteractiveSurface(
        onTap: onTap,
        minWidth: KSize.touchMin,
        minHeight: KSize.touchMin,
        borderRadius: BorderRadius.circular(KRadius.input),
        builder: (context, state) => buildContent(
          state.pressed ? p.liftPressed : KColors.transparent,
          state.focused,
        ),
      ),
    );
  }
}
