import 'dart:math' as math;

import 'package:koshya/domain/money.dart';
import 'package:koshya/ui/components/k_interactive_surface.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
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
            child: AnimatedContainer(
              duration: duration,
              curve: curve,
              width: KSize.button,
              height: KSpace.xxxl,
              padding: const EdgeInsets.all(KSpace.xs),
              decoration: BoxDecoration(
                color: value ? p.ink : p.silver,
                borderRadius: BorderRadius.circular(KRadius.pill),
                border: state.focused
                    ? Border.all(color: p.borderStrong, width: KStroke.focus)
                    : null,
              ),
              child: AnimatedAlign(
                duration: duration,
                curve: curve,
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: KSpace.xxl,
                  height: KSpace.xxl,
                  decoration: BoxDecoration(
                    color: value ? p.onInk : p.surface,
                    shape: BoxShape.circle,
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
        style: KText.rowTitle.copyWith(color: p.onInk, fontSize: size * 0.42),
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
              builder: (context, state) => Container(
                width: KSize.touchMin,
                height: KSize.touchMin,
                decoration: BoxDecoration(
                  color: state.pressed ? p.surfaceMuted : KColors.transparent,
                  borderRadius: BorderRadius.circular(KRadius.pill),
                ),
                alignment: Alignment.center,
                child: Icon(
                  LucideIcons300.chevronLeft,
                  size: KSpace.xxl,
                  color: p.ink,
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
      required IconData icon,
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
          builder: (context, state) => Container(
            width: KSize.touchMin,
            height: KSize.touchMin,
            decoration: BoxDecoration(
              color: enabled
                  ? (state.pressed ? p.surfaceMuted : p.surface)
                  : p.surface.withValues(alpha: 0.35),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(
              icon,
              size: KSpace.xl,
              color: enabled ? p.ink : p.textSecondary,
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        navButton(
          label: 'Previous month',
          icon: LucideIcons300.chevronLeft,
          enabled: previousEnabled,
          onTap: onPrevious,
        ),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: KText.serifMonth.copyWith(color: p.ink),
          ),
        ),
        navButton(
          label: 'Next month',
          icon: LucideIcons300.chevronRight,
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
    final growDuration = reduceMotion ? KMotion.reduceMotion : KMotion.screenIn;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: KSpace.md,
              vertical: KSpace.xs,
            ),
            decoration: BoxDecoration(
              color: p.ink,
              borderRadius: BorderRadius.circular(KRadius.input),
            ),
            child: Text(
              '${safeIndex + 1} $monthLabel · $selectedAmount',
              style: KText.secondary.copyWith(
                color: p.onInk,
                fontFeatures: KText.rowAmount.fontFeatures,
              ),
            ),
          ),
        ),
        const SizedBox(height: KSpace.md),
        SizedBox(
          height: KSize.scrollBottomPad + KSpace.md,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < n; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == safeIndex,
                    label: '${i + 1} $monthLabel',
                    excludeSemantics: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onSelect(i),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 1.5),
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: TweenAnimationBuilder<double>(
                            key: ValueKey<String>('$monthLabel-$i'),
                            tween: Tween<double>(begin: 0, end: 1),
                            duration: growDuration,
                            curve: reduceMotion ? Curves.linear : KMotion.snap,
                            builder: (context, t, _) {
                              final targetH = math.max(
                                5.0,
                                (valuesPaise[i] / maxVal) *
                                    (KSize.scrollBottomPad + KSpace.sm),
                              );
                              return Container(
                                height: targetH * t,
                                decoration: BoxDecoration(
                                  color: i == safeIndex
                                      ? p.ink
                                      : (i >= futureStartIndex
                                            ? p.surfaceMuted
                                            : p.silver),
                                  borderRadius: BorderRadius.circular(
                                    KRadius.pill,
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
  });

  final String name;
  final Widget icon;
  final Money amount;
  final int percent;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final clamped = (percent.clamp(0, 100)) / 100.0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: KSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconTheme(
                data: IconThemeData(color: p.ink, size: KSpace.lg),
                child: icon,
              ),
              const SizedBox(width: KSpace.sm),
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: KText.body.copyWith(color: p.ink),
                ),
              ),
              Text(
                amount.format(),
                style: KText.rowAmount.copyWith(color: p.ink),
              ),
              const SizedBox(width: KSpace.xs),
              Text(
                '$percent%',
                style: KText.secondary.copyWith(
                  color: p.textSecondary,
                  fontFeatures: KText.rowAmount.fontFeatures,
                ),
              ),
            ],
          ),
          const SizedBox(height: KSpace.sm),
          Container(
            height: KSize.barTrack,
            decoration: BoxDecoration(
              color: p.surfaceMuted,
              borderRadius: BorderRadius.circular(KRadius.pill),
            ),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: clamped,
              child: Container(
                height: KSize.barTrack,
                decoration: BoxDecoration(
                  color: p.ink,
                  borderRadius: BorderRadius.circular(KRadius.pill),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
