import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Top-level navigation destinations in Koshya.
enum KoshyaTab {
  home('/home', 'Home'),
  activity('/activity', 'Activity'),
  insights('/insights', 'Insights'),
  more('/more', 'More');

  const KoshyaTab(this.routePath, this.label);

  final String routePath;
  final String label;
}

/// Manages the active [KoshyaTab] across the shell.
class SelectedTabNotifier extends Notifier<KoshyaTab> {
  @override
  KoshyaTab build() => KoshyaTab.home;

  void select(KoshyaTab tab) {
    if (state != tab) {
      state = tab;
    }
  }
}

/// Single Riverpod provider for the currently selected bottom navigation tab.
final selectedTabProvider = NotifierProvider<SelectedTabNotifier, KoshyaTab>(
  SelectedTabNotifier.new,
);
