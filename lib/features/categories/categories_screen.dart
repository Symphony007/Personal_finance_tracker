import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Categories list screen ported from `Categories` in `figma_src/screens.tsx`
/// lines 324–336. Categories are never seeded; starts honestly empty.
class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.kColors;
    final cats =
        ref.watch(categoriesStreamProvider).asData?.value ?? const <Category>[];
    final active = cats.where((c) => !c.isArchived).toList(growable: false);
    final media = MediaQuery.of(context);
    final topPad = math.max(
      KGlassMetrics.screenTopPad,
      media.padding.top + KSpace.md,
    );
    final bottomPad =
        KGlassMetrics.scrollBottomPadTsx + media.viewPadding.bottom;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(KSpace.xl, topPad, KSpace.xl, bottomPad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KBackBar(title: 'Categories', onBack: () => context.pop()),
          if (active.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: KSpace.xxxl),
              child: KEmptyState(
                icon: KIcon('tag', size: KSpace.xxl),
                title: 'No categories yet',
                message: 'Categories appear as you add expenses.',
              ),
            )
          else ...[
            const SizedBox(height: KSpace.lg),
            for (var i = 0; i < active.length; i++)
              Container(
                constraints: const BoxConstraints(minHeight: KSize.input),
                decoration: BoxDecoration(
                  border: i < active.length - 1
                      ? Border(
                          bottom: BorderSide(
                            color: p.hairline,
                            width: KStroke.thin,
                          ),
                        )
                      : null,
                ),
                child: Row(
                  children: [
                    Container(
                      width: KSize.iconCircle,
                      height: KSize.iconCircle,
                      decoration: BoxDecoration(
                        color: p.silver.withValues(alpha: 0.6),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: KIcon(
                        iconNameForCategoryKey(
                          active[i].iconKey,
                          name: active[i].name,
                        ),
                        size: KGlassMetrics.searchIconSize,
                        color: p.ink,
                      ),
                    ),
                    const SizedBox(width: KSpace.md),
                    Expanded(
                      child: Text(
                        active[i].name,
                        style: KText.input.copyWith(color: p.ink),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
