import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:koshya/ui/components/k_icon.dart';
import 'package:koshya/ui/components/k_interactive_surface.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Visual pill banner for [KToast].
///
/// Ink pill with [KColors.onInk] text, optional 48x48 dp Undo action, live
/// region semantics, and zero Material SnackBar styling.
class KToastBanner extends StatelessWidget {
  const KToastBanner({
    super.key,
    required this.message,
    this.undoLabel,
    this.onUndo,
  });

  final String message;
  final String? undoLabel;
  final VoidCallback? onUndo;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final hasUndo =
        undoLabel != null && undoLabel!.isNotEmpty && onUndo != null;

    return Semantics(
      liveRegion: true,
      container: true,
      child: Material(
        color: KColors.transparent,
        child: Container(
          constraints: const BoxConstraints(minHeight: KSize.touchMin),
          padding: EdgeInsets.only(
            left: KSpace.xl,
            right: hasUndo ? KSpace.sm : KSpace.xl,
            top: KSpace.xs,
            bottom: KSpace.xs,
          ),
          decoration: BoxDecoration(
            color: p.ink,
            borderRadius: BorderRadius.circular(KRadius.pill),
            boxShadow: [
              BoxShadow(
                color: p.shadow,
                offset: const Offset(0, KSpace.sm),
                blurRadius: KSpace.xxl,
              ),
            ],
          ),
          child: Row(
            children: [
              if (!hasUndo) ...[
                KIcon('check', size: KSpace.lg, color: p.onInk),
                const SizedBox(width: KSpace.sm),
              ],
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: KSpace.sm),
                  child: Text(
                    message,
                    style: KText.body.copyWith(color: p.onInk),
                  ),
                ),
              ),
              if (hasUndo) ...[
                const SizedBox(width: KSpace.sm),
                Semantics(
                  button: true,
                  label: undoLabel,
                  excludeSemantics: true,
                  child: KInteractiveSurface(
                    onTap: onUndo,
                    minWidth: KSize.touchMin,
                    minHeight: KSize.touchMin,
                    borderRadius: BorderRadius.circular(KRadius.pill),
                    builder: (context, state) {
                      final bg = state.pressed
                          ? p.surface.withValues(alpha: 0.18)
                          : KColors.transparent;
                      return Container(
                        constraints: const BoxConstraints(
                          minWidth: KSize.touchMin,
                          minHeight: KSize.touchMin,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: KSpace.md,
                          vertical: KSpace.sm,
                        ),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(KRadius.pill),
                          border: state.focused
                              ? Border.all(color: p.onInk, width: KStroke.focus)
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          undoLabel!,
                          maxLines: undoLabel!.contains(RegExp(r'\s'))
                              ? null
                              : 1,
                          softWrap: undoLabel!.contains(RegExp(r'\s')),
                          overflow: TextOverflow.clip,
                          style: KText.rowTitle.copyWith(color: p.onInk),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Overlay controller ensuring only one [KToastBanner] is visible at a time.
abstract final class KToast {
  static _KToastSession? _active;

  /// Shows a toast above the floating tab bar area.
  ///
  /// Replaces any currently visible toast. Lasts 4 s by default, or 6 s when
  /// [onUndo] is provided.
  static void show(
    BuildContext context, {
    required String message,
    String? undoLabel,
    VoidCallback? onUndo,
    OverlayState? overlay,
  }) {
    dismissImmediately();

    final targetOverlay = overlay ?? Overlay.of(context, rootOverlay: true);
    final overlayCtx = overlay != null && overlay.mounted
        ? overlay.context
        : context;
    final view = View.of(overlayCtx);
    final textDirection = Directionality.of(overlayCtx);
    final hasUndo = onUndo != null;
    final displayDuration = hasUndo
        ? KMotion.toastUndoDisplay
        : KMotion.toastDisplay;
    final effectiveUndoLabel = hasUndo ? (undoLabel ?? 'Undo') : null;

    late final _KToastSession session;
    final entry = OverlayEntry(
      builder: (entryContext) => _KToastOverlayHost(
        session: session,
        message: message,
        undoLabel: effectiveUndoLabel,
        onUndo: hasUndo
            ? () {
                dismiss();
                onUndo();
              }
            : null,
      ),
    );

    session = _KToastSession(entry: entry, displayDuration: displayDuration);
    _active = session;
    targetOverlay.insert(entry);
    SemanticsService.sendAnnouncement(view, message, textDirection);
  }

  /// Animates out and dismisses the current toast, if any.
  static void dismiss() {
    _active?.dismissAnimated();
  }

  /// Immediately removes any active toast (used when replacing or in tests).
  static void dismissImmediately() {
    _active?.disposeImmediately();
    _active = null;
  }
}

class _KToastSession {
  _KToastSession({required this.entry, required this.displayDuration});

  final OverlayEntry entry;
  final Duration displayDuration;
  Timer? timer;
  VoidCallback? onRequestReverse;
  bool disposed = false;

  void dismissAnimated() {
    if (disposed) return;
    timer?.cancel();
    timer = null;
    if (onRequestReverse != null) {
      onRequestReverse!();
    } else {
      disposeImmediately();
    }
  }

  void disposeImmediately() {
    if (disposed) return;
    disposed = true;
    timer?.cancel();
    timer = null;
    if (entry.mounted) {
      entry.remove();
    }
    if (KToast._active == this) {
      KToast._active = null;
    }
  }
}

class _KToastOverlayHost extends StatefulWidget {
  const _KToastOverlayHost({
    required this.session,
    required this.message,
    required this.undoLabel,
    required this.onUndo,
  });

  final _KToastSession session;
  final String message;
  final String? undoLabel;
  final VoidCallback? onUndo;

  @override
  State<_KToastOverlayHost> createState() => _KToastOverlayHostState();
}

class _KToastOverlayHostState extends State<_KToastOverlayHost>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: KMotion.fastIn,
      reverseDuration: KMotion.fastOut,
    );
    widget.session.onRequestReverse = _reverseAndRemove;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _controller.duration = _reduceMotion
        ? KMotion.reduceMotion
        : KMotion.fastIn;
    _controller.reverseDuration = _reduceMotion
        ? KMotion.reduceMotion
        : KMotion.fastOut;
    if (_controller.status == AnimationStatus.dismissed) {
      _controller.forward();
      widget.session.timer?.cancel();
      widget.session.timer = Timer(
        widget.session.displayDuration,
        _reverseAndRemove,
      );
    }
  }

  Future<void> _reverseAndRemove() async {
    if (!mounted || widget.session.disposed) return;
    if (_controller.status == AnimationStatus.reverse ||
        _controller.status == AnimationStatus.dismissed) {
      return;
    }
    await _controller.reverse();
    if (mounted) {
      widget.session.disposeImmediately();
    }
  }

  @override
  void dispose() {
    widget.session.onRequestReverse = null;
    widget.session.timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final bottomOffset = bottomInset + KGlassMetrics.toastBottomOffset;

    final fade = CurvedAnimation(
      parent: _controller,
      curve: _reduceMotion ? Curves.linear : KMotion.enter,
      reverseCurve: _reduceMotion ? Curves.linear : KMotion.exit,
    );
    final slide = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(fade);

    final banner = KToastBanner(
      message: widget.message,
      undoLabel: widget.undoLabel,
      onUndo: widget.onUndo,
    );

    return Positioned(
      left: KSpace.xl,
      right: KSpace.xl,
      bottom: bottomOffset,
      child: FadeTransition(
        opacity: fade,
        child: _reduceMotion
            ? banner
            : SlideTransition(position: slide, child: banner),
      ),
    );
  }
}
