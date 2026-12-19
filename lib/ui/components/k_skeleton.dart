import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Static loading placeholder block using [KColors.surfaceMuted].
///
/// Never pulses or shimmers (guideline M9, design system section 7).
class KSkeletonBox extends StatelessWidget {
  const KSkeletonBox({
    super.key,
    required this.height,
    this.width,
    this.borderRadius = KRadius.input,
  });

  final double? width;
  final double height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    return ExcludeSemantics(
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: p.surfaceMuted,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
    );
  }
}

/// Static placeholder matching [KListRow] geometry without shimmer or pulse.
class KSkeletonRow extends StatelessWidget {
  const KSkeletonRow({super.key, this.showDivider = false});

  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final row = Semantics(
      label: 'Loading item',
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: KSize.listRowMin),
        padding: const EdgeInsets.symmetric(
          horizontal: KSpace.lg,
          vertical: KSpace.md,
        ),
        child: const Row(
          children: [
            KSkeletonBox(
              width: KSize.iconCircle,
              height: KSize.iconCircle,
              borderRadius: KRadius.pill,
            ),
            SizedBox(width: KSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FractionallySizedBox(
                    widthFactor: 0.72,
                    alignment: Alignment.centerLeft,
                    child: KSkeletonBox(height: KSpace.lg),
                  ),
                  SizedBox(height: KSpace.sm),
                  FractionallySizedBox(
                    widthFactor: 0.45,
                    alignment: Alignment.centerLeft,
                    child: KSkeletonBox(height: KSpace.md),
                  ),
                ],
              ),
            ),
            SizedBox(width: KSpace.md),
            KSkeletonBox(width: KSize.touchMin, height: KSpace.lg),
          ],
        ),
      ),
    );

    if (!showDivider) return row;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        row,
        const Divider(indent: KSpace.lg, endIndent: KSpace.lg),
      ],
    );
  }
}
