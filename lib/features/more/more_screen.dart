import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/dev_tools.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

/// More tab placeholder for Phase 1.
///
/// Renders any entry-point-registered dev tools only in debug builds.
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key, this.devTools = const []});

  final List<KoshyaDevTool> devTools;

  @override
  Widget build(BuildContext context) {
    return KTabPageScaffold(
      title: 'More',
      children: [
        KCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const KEmptyState(
                icon: Icon(LucideIcons300.ellipsis),
                title: 'More',
                message:
                    'Profile, categories, accounts, and backup will live here.',
              ),
              if (kDebugMode && devTools.isNotEmpty)
                for (final tool in devTools) ...[
                  const SizedBox(height: KSpace.sm),
                  KButton(
                    label: tool.label,
                    variant: KButtonVariant.secondary,
                    fullWidth: true,
                    onPressed: () => context.push('/more/${tool.routeSegment}'),
                  ),
                ],
            ],
          ),
        ),
      ],
    );
  }
}
