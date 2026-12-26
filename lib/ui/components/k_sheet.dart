import 'package:koshya/ui/components/k_glass.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Glass modal bottom sheet with 1:1 vertical drag-to-dismiss matching `Sheet`
/// in `figma_src/ui.tsx` lines 286–300.
///
/// Tracks the finger on the grab handle (or anywhere when [allowBodyDrag] is
/// true), closes when released past `110 dp` ([KGlassMetrics.sheetDragDismissPx])
/// or fast downward fling, otherwise springs back over `250 ms`
/// ([KMotion.sheetDragSettle]).
class KSheet extends StatefulWidget {
  const KSheet({
    super.key,
    required this.onClose,
    required this.child,
    this.heightFraction,
    this.fillTop,
    this.fillBottom,
  });

  final VoidCallback onClose;
  final Widget child;
  final double? heightFraction;
  final Color? fillTop;
  final Color? fillBottom;

  @override
  State<KSheet> createState() => _KSheetState();
}

class _KSheetState extends State<KSheet> with SingleTickerProviderStateMixin {
  late final AnimationController _settleController;
  double _dy = 0;
  double _settleFrom = 0;
  bool _dragging = false;

  @override
  void initState() {
    super.initState();
    _settleController = AnimationController(
      vsync: this,
      duration: KMotion.sheetDragSettle,
    )..addListener(_onSettleTick);
  }

  void _onSettleTick() {
    if (!mounted) return;
    final t = KMotion.apple.transform(_settleController.value);
    setState(() => _dy = _settleFrom * (1.0 - t));
  }

  @override
  void dispose() {
    _settleController.removeListener(_onSettleTick);
    _settleController.dispose();
    super.dispose();
  }

  void _onDragStart(DragStartDetails details) {
    _settleController.stop();
    setState(() => _dragging = true);
  }

  void _onDragUpdate(DragUpdateDetails details) {
    setState(() {
      _dy = (_dy + details.delta.dy).clamp(0.0, double.infinity);
    });
  }

  void _onDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0.0;
    final shouldClose =
        _dy > KGlassMetrics.sheetDragDismissPx || velocity > 700;
    setState(() => _dragging = false);
    if (shouldClose) {
      widget.onClose();
      return;
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      setState(() => _dy = 0);
      return;
    }
    _settleFrom = _dy;
    _settleController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final media = MediaQuery.of(context);
    final maxH = widget.heightFraction == null
        ? null
        : media.size.height * widget.heightFraction!;

    Widget sheet = KGlass(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(KRadius.sheet),
      ),
      solidFallbackColor: p.surface,
      fillTop: widget.fillTop ?? p.glassSheetFillTop,
      fillBottom: widget.fillBottom ?? p.glassSheetFillBottom,
      child: Column(
        mainAxisSize: maxH == null ? MainAxisSize.min : MainAxisSize.max,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            label: 'Drag handle, swipe down or tap to close',
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onClose,
              onVerticalDragStart: _onDragStart,
              onVerticalDragUpdate: _onDragUpdate,
              onVerticalDragEnd: _onDragEnd,
              child: SizedBox(
                height: KGlassMetrics.handleBarHeight,
                child: Center(
                  child: Container(
                    width: KSize.handleWidth,
                    height: KSize.handleHeight,
                    decoration: BoxDecoration(
                      color: p.silver,
                      borderRadius: BorderRadius.circular(KRadius.pill),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (maxH == null)
            Flexible(child: widget.child)
          else
            Expanded(child: widget.child),
        ],
      ),
    );

    if (maxH != null) {
      sheet = SizedBox(height: maxH, child: sheet);
    }

    return Transform.translate(
      offset: Offset(0, _dy),
      child: _dragging ? sheet : sheet,
    );
  }
}

/// Presents a modal bottom sheet using Koshya's exact sheet motion tier
/// (`sheetIn = 420 ms` / `sheetOut = 280 ms`, `KMotion.apple` / `KMotion.exit`).
Future<T?> showKoshyaSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  final reduceMotion = MediaQuery.disableAnimationsOf(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: KColors.transparent,
    barrierColor: context.kColors.scrim,
    elevation: 0,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(KRadius.sheet)),
    ),
    sheetAnimationStyle: AnimationStyle(
      duration: reduceMotion ? KMotion.reduceMotion : KMotion.sheetIn,
      reverseDuration: reduceMotion ? KMotion.reduceMotion : KMotion.sheetOut,
      curve: reduceMotion ? Curves.linear : KMotion.apple,
      reverseCurve: reduceMotion ? Curves.linear : KMotion.exit,
    ),
    builder: builder,
  );
}
