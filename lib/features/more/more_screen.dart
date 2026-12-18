import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

/// More tab placeholder for Phase 1 Step 4.
///
/// Exposes the development-only Design system gallery in debug builds only.
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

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
              if (kDebugMode) ...[
                const SizedBox(height: KSpace.sm),
                KButton(
                  label: 'Design system gallery',
                  variant: KButtonVariant.secondary,
                  fullWidth: true,
                  onPressed: () => context.push('/more/gallery'),
                ),
                const SizedBox(height: KSpace.sm),
                KButton(
                  label: 'Database check',
                  variant: KButtonVariant.secondary,
                  fullWidth: true,
                  onPressed: () => context.push('/more/db-check'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
