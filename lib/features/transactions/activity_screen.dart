import 'package:koshya/ui/components/components.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

/// Activity tab placeholder for Phase 1 Step 4.
class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const KTabPageScaffold(
      title: 'Activity',
      children: [
        KCard(
          child: KEmptyState(
            icon: Icon(LucideIcons300.arrowUpDown),
            title: 'Activity',
            message: 'No transactions yet. Your first record will appear here.',
          ),
        ),
      ],
    );
  }
}
