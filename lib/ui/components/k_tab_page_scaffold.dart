import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Shared scrolling page scaffold for top-level tab destinations.
///
/// Respects top/side safe areas and applies [KSize.scrollBottomPad] bottom
/// padding so content clears the floating glass tab bar. Leaves the bottom
/// region transparent so the app-wide ambient glow shows through the glass bar.
class KTabPageScaffold extends StatelessWidget {
  const KTabPageScaffold({
    super.key,
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          KSpace.xl,
          KSpace.xl,
          KSpace.xl,
          KSize.scrollBottomPad + bottomInset,
        ),
        children: [
          Text(title, style: KText.title.copyWith(color: p.ink)),
          const SizedBox(height: KSpace.xl),
          ...children,
        ],
      ),
    );
  }
}
