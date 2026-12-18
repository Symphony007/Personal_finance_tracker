import 'package:koshya/ui/components/k_interactive_surface.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the empty Add transaction modal bottom sheet.
///
/// Uses [KMotion.sheetIn] (280 ms) / [KMotion.sheetOut] (200 ms), honours
/// reduce-motion, moves focus into the sheet on open, and restores focus to
/// [returnFocusTo] on close.
Future<void> showAddTransactionSheet(
  BuildContext context, {
  FocusNode? returnFocusTo,
}) async {
  final reduceMotion = MediaQuery.disableAnimationsOf(context);
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: KColors.surface,
    barrierColor: KColors.scrim,
    elevation: 0,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(KRadius.sheet)),
    ),
    sheetAnimationStyle: AnimationStyle(
      duration: reduceMotion ? KMotion.reduceMotion : KMotion.sheetIn,
      reverseDuration: reduceMotion ? KMotion.reduceMotion : KMotion.sheetOut,
      curve: reduceMotion ? Curves.linear : KMotion.enter,
      reverseCurve: reduceMotion ? Curves.linear : KMotion.exit,
    ),
    builder: (sheetContext) => const _AddTransactionSheetBody(),
  );

  if (returnFocusTo != null && returnFocusTo.canRequestFocus) {
    returnFocusTo.requestFocus();
  }
}

class _AddTransactionSheetBody extends StatefulWidget {
  const _AddTransactionSheetBody();

  @override
  State<_AddTransactionSheetBody> createState() =>
      _AddTransactionSheetBodyState();
}

class _AddTransactionSheetBodyState extends State<_AddTransactionSheetBody> {
  final FocusNode _closeFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _closeFocusNode.canRequestFocus) {
        _closeFocusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _closeFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          KSpace.xl,
          KSpace.md,
          KSpace.xl,
          KSpace.xxl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExcludeSemantics(
              child: Center(
                child: Container(
                  width: KSize.handleWidth,
                  height: KSize.handleHeight,
                  decoration: BoxDecoration(
                    color: KColors.silver,
                    borderRadius: BorderRadius.circular(KRadius.pill),
                  ),
                ),
              ),
            ),
            const SizedBox(height: KSpace.lg),
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Add transaction',
                      style: KText.sectionTitle.copyWith(color: KColors.ink),
                    ),
                  ),
                ),
                const SizedBox(width: KSpace.sm),
                Focus(
                  focusNode: _closeFocusNode,
                  child: Semantics(
                    button: true,
                    label: 'Close',
                    excludeSemantics: true,
                    child: KInteractiveSurface(
                      onTap: () => Navigator.of(context).pop(),
                      minWidth: KSize.touchMin,
                      minHeight: KSize.touchMin,
                      borderRadius: BorderRadius.circular(KRadius.pill),
                      builder: (context, state) {
                        final bg = state.pressed
                            ? KColors.silver
                            : KColors.surfaceMuted;
                        return TweenAnimationBuilder<Color?>(
                          tween: ColorTween(end: bg),
                          duration: state.duration,
                          curve: state.curve,
                          builder: (context, animatedBg, _) {
                            return Container(
                              width: KSize.touchMin,
                              height: KSize.touchMin,
                              decoration: BoxDecoration(
                                color: animatedBg ?? bg,
                                borderRadius: BorderRadius.circular(
                                  KRadius.pill,
                                ),
                                border: state.focused
                                    ? Border.all(
                                        color: KColors.ink,
                                        width: KStroke.focus,
                                      )
                                    : null,
                              ),
                              alignment: Alignment.center,
                              child: const Icon(
                                LucideIcons300.x,
                                size: KSpace.xl,
                                color: KColors.ink,
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: KSpace.huge),
          ],
        ),
      ),
    );
  }
}
