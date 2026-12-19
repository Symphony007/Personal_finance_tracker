import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Shared scrolling page scaffold for top-level tab destinations.
///
/// Respects top/side safe areas, applies [KSize.scrollBottomPad] bottom padding
/// so content clears the floating tab bar, and paints a [KSize.fadeHeight]
/// fade from [KColors.canvas] to transparent above the bar.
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
    final fadeBottom = bottomInset + KSize.tabBarOffset + KSize.tabBar;

    return Stack(
      children: [
        SafeArea(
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
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: fadeBottom + KSize.fadeHeight,
          child: IgnorePointer(
            child: Column(
              children: [
                Container(
                  height: KSize.fadeHeight,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [p.canvas.withValues(alpha: 0), p.canvas],
                    ),
                  ),
                ),
                Expanded(child: Container(color: p.canvas)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
