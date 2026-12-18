import 'package:koshya/ui/components/components.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

/// Home tab placeholder for Phase 1 Step 4.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const KTabPageScaffold(
      title: 'Home',
      children: [
        KCard(
          child: KEmptyState(
            icon: Icon(LucideIcons300.house),
            title: 'Home',
            message: 'No transactions yet. Your first record will appear here.',
          ),
        ),
      ],
    );
  }
}
