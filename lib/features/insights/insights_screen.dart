import 'package:koshya/ui/components/components.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

/// Insights tab placeholder for Phase 1 Step 4.
class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const KTabPageScaffold(
      title: 'Insights',
      children: [
        KCard(
          child: KEmptyState(
            icon: Icon(LucideIcons300.chartColumn),
            title: 'Insights',
            message: 'No transactions in this month yet.',
          ),
        ),
      ],
    );
  }
}
