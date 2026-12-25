import 'dart:async';
import 'dart:math' as math;

import 'package:koshya/domain/money.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Cumulative spending sparkline ported 1:1 from `Spark` in
/// `figma_src/screens.tsx` lines 104–136.
///
/// Accepts integer-paise daily [values] (cumulative curve computed internally
/// with exact integer arithmetic). Features:
/// - One-time path draw (`KMotion.sparklineDraw = 900 ms`, `KMotion.apple`,
///   shortened from TSX `1.4 s` per showpiece tier rule).
/// - Static vertical gradient fill fading in (`0.14 -> 0`).
/// - Dotted projection line (`1.5 / 5` dashes, `0.35` alpha) when
///   `lastNonZeroIndex < values.length - 1`.
/// - Live endpoint dot (`r=4`) + ping ring (`r=9`, `0.6 -> 2.2` scale,
///   `0.5 -> 0` opacity over `2200 ms`, pulsing [KMotion.liveDotMaxPulses]
///   times when visible then resting as a still dot with zero timer; gated by
///   `KEffects.ambientDrift`, `TickerMode`, and `!disableAnimations`).
/// - Interactive pointer scrubbing showing a vertical dashed line and floating
///   readout (`"14 Nov · ₹15,660"`).
class KSparkline extends StatefulWidget {
  const KSparkline({
    super.key,
    required this.values,
    this.monthLabel = '',
    this.height = KGlassMetrics.sparklineHeight,
    this.color,
    this.semanticLabel,
    this.cumulativeInput = false,
    this.showProjection = true,
    this.activeDay,
  });

  /// Daily integer-paise amounts (or cumulative amounts if [cumulativeInput]
  /// is true).
  final List<int> values;
  final String monthLabel;
  final double height;
  final Color? color;
  final String? semanticLabel;
  final bool cumulativeInput;
  final bool showProjection;

  /// Optional 1-based active day aligning the live endpoint and projection
  /// slope with `MonthlySummary.activeDays` instead of the last non-zero day.
  final int? activeDay;

  @override
  State<KSparkline> createState() => _KSparklineState();
}

class _KSparklineState extends State<KSparkline>
    with SingleTickerProviderStateMixin {
  late final AnimationController _drawController;
  final ValueNotifier<double> _pingValue = ValueNotifier<double>(0.0);
  Timer? _pingTimer;
  int _pingElapsedMs = 0;
  int _completedPulses = 0;
  bool _pingFinished = false;
  bool _wasTickerEnabled = false;
  bool _initialized = false;
  int? _scrubIndex;

  @override
  void initState() {
    super.initState();
    _drawController = AnimationController(
      vsync: this,
      duration: KMotion.sparklineDraw,
    )..addStatusListener(_handleDrawStatus);
  }

  void _handleDrawStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      _syncPingTimer();
    }
  }

  void _stopPingTimer({bool resetProgress = true}) {
    if (_pingTimer != null) {
      _pingTimer!.cancel();
      _pingTimer = null;
    }
    if (resetProgress) {
      _pingElapsedMs = 0;
      _pingValue.value = 0.0;
    }
  }

  void _syncPingTimer() {
    final tm = TickerMode.valuesOf(context).enabled;
    final drift = KEffectsScope.effectiveOf(context).ambientDrift;
    final drawDone = _drawController.value >= 0.99;
    final ambientActive =
        drift && tm && _scrubIndex == null && !_pingFinished && drawDone;
    if (ambientActive) {
      if (_pingTimer == null) {
        final periodMs = KMotion.liveDotPing.inMilliseconds;
        final stepMs = KMotion.liveDotStep.inMilliseconds;
        _pingTimer = Timer.periodic(KMotion.liveDotStep, (_) {
          if (!mounted) return;
          _pingElapsedMs += stepMs;
          if (_pingElapsedMs >= periodMs) {
            _completedPulses++;
            _pingElapsedMs = 0;
            if (_completedPulses >= KMotion.liveDotMaxPulses) {
              _stopPingTimer(resetProgress: true);
              setState(() => _pingFinished = true);
              return;
            }
          }
          _pingValue.value = _pingElapsedMs / periodMs;
        });
      }
    } else {
      _stopPingTimer(resetProgress: true);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final tm = TickerMode.valuesOf(context).enabled;

    if (!_initialized) {
      _initialized = true;
      _wasTickerEnabled = tm;
      if (reduceMotion) {
        _drawController.value = 1;
        _pingFinished = true;
      } else {
        _drawController.forward(from: 0);
      }
    } else {
      if (reduceMotion) {
        if (_drawController.isAnimating) _drawController.value = 1;
        _pingFinished = true;
      } else if (!_wasTickerEnabled && tm) {
        // Home became visible again: replay the bounded 3-pulse greeting.
        _completedPulses = 0;
        _pingFinished = false;
      }
      _wasTickerEnabled = tm;
    }

    _syncPingTimer();
  }

  @override
  void didUpdateWidget(covariant KSparkline oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.values != widget.values) {
      _scrubIndex = null;
      _completedPulses = 0;
      if (MediaQuery.disableAnimationsOf(context)) {
        _drawController.value = 1;
        _pingFinished = true;
      } else {
        _pingFinished = false;
        _drawController.forward(from: 0);
      }
      _syncPingTimer();
    }
  }

  @override
  void dispose() {
    _drawController.removeStatusListener(_handleDrawStatus);
    _stopPingTimer(resetProgress: false);
    _pingValue.dispose();
    _drawController.dispose();
    super.dispose();
  }

  List<int> _computeCumulative() {
    if (widget.cumulativeInput) return widget.values;
    var acc = 0;
    return [for (final v in widget.values) acc += v];
  }

  int _lastActiveIndex() {
    if (widget.values.isEmpty) return 0;
    if (widget.activeDay != null) {
      return (widget.activeDay! - 1).clamp(0, widget.values.length - 1);
    }
    if (widget.cumulativeInput) return widget.values.length - 1;
    var last = 0;
    for (var i = 0; i < widget.values.length; i++) {
      if (widget.values[i] != 0) last = i;
    }
    return last;
  }

  void _updateScrub(double localX, double width, int last) {
    if (widget.values.length < 2 || width <= 0) return;
    final idx = ((localX / width) * (widget.values.length - 1)).round().clamp(
      0,
      last,
    );
    if (_scrubIndex != idx) {
      setState(() => _scrubIndex = idx);
      _syncPingTimer();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final showPing =
        KEffectsScope.effectiveOf(context).ambientDrift &&
        TickerMode.valuesOf(context).enabled &&
        _scrubIndex == null &&
        !_pingFinished;
    final cum = _computeCumulative();
    final last = _lastActiveIndex();
    final activeIdx = (_scrubIndex ?? last)
        .clamp(0, math.max<int>(0, cum.length - 1))
        .toInt();
    final tooltipText = cum.isEmpty
        ? ''
        : '${activeIdx + 1}${widget.monthLabel.isEmpty ? '' : ' ${widget.monthLabel}'} · ${Money.fromPaise(cum[activeIdx]).format()}';
    final alignX = cum.length < 2
        ? 0.0
        : (((activeIdx / (cum.length - 1)) * 2.0) - 1.0).clamp(-0.64, 0.64);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      label: widget.semanticLabel ?? 'Spending trend',
      image: true,
      child: RepaintBoundary(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : KGlassMetrics.sparklineWidth;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragDown: (d) =>
                  _updateScrub(d.localPosition.dx, width, last),
              onHorizontalDragStart: (d) =>
                  _updateScrub(d.localPosition.dx, width, last),
              onHorizontalDragUpdate: (d) =>
                  _updateScrub(d.localPosition.dx, width, last),
              onHorizontalDragEnd: (_) {
                if (_scrubIndex != null) {
                  setState(() => _scrubIndex = null);
                  _syncPingTimer();
                }
              },
              onHorizontalDragCancel: () {
                if (_scrubIndex != null) {
                  setState(() => _scrubIndex = null);
                  _syncPingTimer();
                }
              },
              child: Listener(
                behavior: HitTestBehavior.translucent,
                onPointerDown: (e) =>
                    _updateScrub(e.localPosition.dx, width, last),
                onPointerUp: (_) {
                  if (_scrubIndex != null) {
                    setState(() => _scrubIndex = null);
                    _syncPingTimer();
                  }
                },
                onPointerCancel: (_) {
                  if (_scrubIndex != null) {
                    setState(() => _scrubIndex = null);
                    _syncPingTimer();
                  }
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: KSpace.lg,
                      child: Align(
                        alignment: Alignment(alignX, 0),
                        child: AnimatedOpacity(
                          opacity: _scrubIndex == null ? 0.0 : 1.0,
                          duration: reduceMotion
                              ? KMotion.reduceMotion
                              : KMotion.tabExpand,
                          child: Text(
                            tooltipText,
                            maxLines: 1,
                            softWrap: false,
                            style: KText.tooltip.copyWith(
                              color: p.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      height: widget.height,
                      width: double.infinity,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          RepaintBoundary(
                            child: AnimatedBuilder(
                              animation: _drawController,
                              builder: (context, _) {
                                return CustomPaint(
                                  painter: _SparklinePainter(
                                    cumulative: cum,
                                    lastIndex: last,
                                    selectedIndex: activeIdx,
                                    scrubbing: _scrubIndex != null,
                                    color: widget.color ?? p.ink,
                                    progress: KMotion.apple.transform(
                                      _drawController.value,
                                    ),
                                    pingValue: 0,
                                    showPing: false,
                                    showProjection: widget.showProjection,
                                  ),
                                );
                              },
                            ),
                          ),
                          if (showPing)
                            RepaintBoundary(
                              child: AnimatedBuilder(
                                animation: Listenable.merge([
                                  _drawController,
                                  _pingValue,
                                ]),
                                builder: (context, _) {
                                  final progress = KMotion.apple.transform(
                                    _drawController.value,
                                  );
                                  if (progress < 0.99) {
                                    return const SizedBox.shrink();
                                  }
                                  return CustomPaint(
                                    painter: _SparklinePingPainter(
                                      cumulative: cum,
                                      lastIndex: last,
                                      selectedIndex: activeIdx,
                                      color: widget.color ?? p.ink,
                                      pingValue: _pingValue.value,
                                    ),
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter({
    required this.cumulative,
    required this.lastIndex,
    required this.selectedIndex,
    required this.scrubbing,
    required this.color,
    required this.progress,
    required this.pingValue,
    required this.showPing,
    required this.showProjection,
  });

  final List<int> cumulative;
  final int lastIndex;
  final int selectedIndex;
  final bool scrubbing;
  final Color color;
  final double progress;
  final double pingValue;
  final bool showPing;
  final bool showProjection;

  @override
  void paint(Canvas canvas, Size size) {
    if (cumulative.length < 2 || size.width <= 0 || size.height <= 0) return;

    final n = cumulative.length;
    final last = lastIndex.clamp(0, n - 1);
    final double proj = last > 0 && last < n - 1
        ? (cumulative[last] / (last + 1)) * n
        : cumulative[last].toDouble();
    final maxVal = math.max<double>(
      1.0,
      math.max(cumulative.reduce(math.max).toDouble(), proj),
    );

    double px(int i) => (i / (n - 1)) * size.width;
    double py(double v) =>
        size.height - 6.0 - (v / maxVal) * (size.height - 14.0);

    final linePath = Path()..moveTo(px(0), py(cumulative[0].toDouble()));
    for (var i = 1; i <= last; i++) {
      linePath.lineTo(px(i), py(cumulative[i].toDouble()));
    }

    final fillPath = Path.from(linePath)
      ..lineTo(px(last), size.height)
      ..lineTo(0, size.height)
      ..close();

    // Area gradient fades in with draw progress.
    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withValues(alpha: 0.14 * progress),
          color.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);

    // Solid line drawn progressively.
    final linePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final metrics = linePath.computeMetrics().toList();
    if (metrics.isNotEmpty) {
      final metric = metrics.first;
      final drawn = metric.extractPath(
        0,
        metric.length * progress.clamp(0.0, 1.0),
      );
      canvas.drawPath(drawn, linePaint);
    }

    // Dotted projection line (`1.5 5`, opacity `.35 * progress`).
    if (showProjection &&
        last > 0 &&
        last < n - 1 &&
        proj > 0 &&
        progress > 0.2) {
      final projOpacity = ((progress - 0.2) / 0.8).clamp(0.0, 1.0) * 0.35;
      final projPath = Path()
        ..moveTo(px(last), py(cumulative[last].toDouble()))
        ..lineTo(px(n - 1), py(proj));
      final projPaint = Paint()
        ..color = color.withValues(alpha: projOpacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round;
      for (final m in projPath.computeMetrics()) {
        var d = 0.0;
        while (d < m.length) {
          canvas.drawPath(
            m.extractPath(d, math.min(d + 1.5, m.length)),
            projPaint,
          );
          d += 6.5;
        }
      }
    }

    // Dashed vertical crosshair while scrubbing.
    final selX = px(selectedIndex.clamp(0, last));
    final selY = py(cumulative[selectedIndex.clamp(0, last)].toDouble());
    if (scrubbing) {
      final guidePaint = Paint()
        ..color = color.withValues(alpha: 0.20)
        ..strokeWidth = 1.0;
      var y = 0.0;
      while (y < size.height) {
        canvas.drawLine(
          Offset(selX, y),
          Offset(selX, math.min(y + 2.0, size.height)),
          guidePaint,
        );
        y += 5.0;
      }
    }

    // Live ping halo (`r=9`, `scale .6 -> 2.2`, `opacity .5 -> 0`).
    if (showPing && progress >= 0.99) {
      final eased = Curves.easeOut.transform(pingValue);
      final pingScale = 0.6 + (2.2 - 0.6) * eased;
      final pingAlpha = (0.5 * (1.0 - eased)) * 0.32;
      canvas.drawCircle(
        Offset(selX, selY),
        9.0 * pingScale,
        Paint()..color = color.withValues(alpha: pingAlpha),
      );
    } else if (progress >= 0.99) {
      canvas.drawCircle(
        Offset(selX, selY),
        9.0,
        Paint()..color = color.withValues(alpha: 0.16),
      );
    }

    // Crisp endpoint dot (`r=4`).
    canvas.drawCircle(Offset(selX, selY), 4.0, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) {
    return oldDelegate.cumulative != cumulative ||
        oldDelegate.lastIndex != lastIndex ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.scrubbing != scrubbing ||
        oldDelegate.color != color ||
        oldDelegate.progress != progress ||
        oldDelegate.pingValue != pingValue ||
        oldDelegate.showPing != showPing ||
        oldDelegate.showProjection != showProjection;
  }
}

class _SparklinePingPainter extends CustomPainter {
  const _SparklinePingPainter({
    required this.cumulative,
    required this.lastIndex,
    required this.selectedIndex,
    required this.color,
    required this.pingValue,
  });

  final List<int> cumulative;
  final int lastIndex;
  final int selectedIndex;
  final Color color;
  final double pingValue;

  @override
  void paint(Canvas canvas, Size size) {
    if (cumulative.length < 2 || size.width <= 0 || size.height <= 0) return;

    final n = cumulative.length;
    final last = lastIndex.clamp(0, n - 1);
    final double proj = last > 0 && last < n - 1
        ? (cumulative[last] / (last + 1)) * n
        : cumulative[last].toDouble();
    final maxVal = math.max<double>(
      1.0,
      math.max(cumulative.reduce(math.max).toDouble(), proj),
    );
    final idx = selectedIndex.clamp(0, last);
    final selX = (idx / (n - 1)) * size.width;
    final selY =
        size.height -
        6.0 -
        (cumulative[idx].toDouble() / maxVal) * (size.height - 14.0);

    final eased = Curves.easeOut.transform(pingValue);
    final pingScale = 0.6 + (2.2 - 0.6) * eased;
    final pingAlpha = (0.5 * (1.0 - eased)) * 0.32;
    canvas.drawCircle(
      Offset(selX, selY),
      9.0 * pingScale,
      Paint()..color = color.withValues(alpha: pingAlpha),
    );
  }

  @override
  bool shouldRepaint(covariant _SparklinePingPainter oldDelegate) {
    return oldDelegate.cumulative != cumulative ||
        oldDelegate.lastIndex != lastIndex ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.color != color ||
        oldDelegate.pingValue != pingValue;
  }
}
