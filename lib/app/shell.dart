import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/navigation_state.dart';
import 'package:koshya/features/transactions/add_transaction_sheet.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:material_ui/material_ui.dart';

/// Root navigation shell with the floating tab bar and back-to-Home handling.
class KoshyaShell extends ConsumerStatefulWidget {
  const KoshyaShell({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<KoshyaShell> createState() => _KoshyaShellState();
}

class _KoshyaShellState extends ConsumerState<KoshyaShell> {
  final FocusNode _addButtonFocusNode = FocusNode();

  @override
  void dispose() {
    _addButtonFocusNode.dispose();
    super.dispose();
  }

  void _selectTab(KoshyaTab tab) {
    ref.read(selectedTabProvider.notifier).select(tab);
    context.go(tab.routePath);
  }

  @override
  Widget build(BuildContext context) {
    final selectedTab = ref.watch(selectedTabProvider);

    return PopScope(
      canPop: selectedTab == KoshyaTab.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && selectedTab != KoshyaTab.home) {
          _selectTab(KoshyaTab.home);
        }
      },
      child: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(child: widget.child),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: KFloatingTabBar(
                selectedTab: selectedTab,
                onSelectTab: _selectTab,
                addButtonFocusNode: _addButtonFocusNode,
                onAddPressed: () => showAddTransactionSheet(
                  context,
                  returnFocusTo: _addButtonFocusNode,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
