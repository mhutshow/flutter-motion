import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import 'motion.dart';
import 'motion_colors.dart';

/// A small bar chart that grows. The bars rise from the baseline one after
/// another when the chart arrives, and move to their new heights when
/// [values] change. Tapping a bar selects it: it takes the primary colour
/// and its value appears above it.
class LiveBars extends StatefulWidget {
  const LiveBars({
    super.key,
    required this.values,
    this.labels,
    this.selected,
    this.onSelect,
    this.format,
    this.height = 140,
    this.color,
  });

  final List<double> values;

  /// One short label under each bar (M T W ...).
  final List<String>? labels;
  final int? selected;
  final ValueChanged<int>? onSelect;

  /// How the selected bar's value is written above it.
  final String Function(double)? format;
  final double height;

  /// Colour of the selected bar. Defaults to the theme's primary.
  final Color? color;

  @override
  State<LiveBars> createState() => _LiveBarsState();
}

class _LiveBarsState extends State<LiveBars>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late List<double> _from = List.filled(widget.values.length, 0);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.status == AnimationStatus.dismissed) {
      reduceMotionOf(context) ? _c.value = 1 : _c.forward();
    }
  }

  @override
  void didUpdateWidget(LiveBars old) {
    super.didUpdateWidget(old);
    if (!_same(old.values, widget.values)) {
      _from = [
        for (var i = 0; i < widget.values.length; i++)
          i < old.values.length ? _shown(old.values, i) : 0,
      ];
      reduceMotionOf(context) ? _c.value = 1 : _c.forward(from: 0);
    }
  }

  bool _same(List<double> a, List<double> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// Where bar [i] is right now, so a change mid-way starts from there.
  double _shown(List<double> to, int i) =>
      lerpDouble(i < _from.length ? _from[i] : 0, to[i], _t(i))!;

  double _t(int i) {
    final n = widget.values.length;
    final start = n <= 1 ? 0.0 : 0.45 * i / (n - 1);
    return MotionTokens.curve.transform(
      ((_c.value - start) / 0.55).clamp(0.0, 1.0),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final on = widget.color ?? c.primary;
    var top = 0.0;
    for (final v in widget.values) {
      if (v > top) top = v;
    }
    if (top <= 0) top = 1;
    final labels = widget.labels;
    final sel = widget.selected;
    final small = DefaultTextStyle.of(context).style.copyWith(
      fontSize: 11,
      fontWeight: FontWeight.w600,
      color: c.mutedForeground,
    );
    return SizedBox(
      height: widget.height,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < widget.values.length; i++)
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onSelect == null
                      ? null
                      : () {
                          Haptics.selection();
                          widget.onSelect!(i);
                        },
                  child: Column(
                    children: [
                      SizedBox(
                        height: 18,
                        child: AnimatedOpacity(
                          opacity: sel == i ? 1 : 0,
                          duration: MotionTokens.fast,
                          child: AnimatedSlide(
                            offset: Offset(0, sel == i ? 0 : 0.4),
                            duration: MotionTokens.normal,
                            curve: MotionTokens.spring,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                (widget.format ?? _plain)(widget.values[i]),
                                maxLines: 1,
                                style: small.copyWith(color: c.foreground),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: FractionallySizedBox(
                            heightFactor: (_shown(widget.values, i) / top)
                                .clamp(0.03, 1.0),
                            widthFactor: 0.56,
                            child: AnimatedContainer(
                              duration: MotionTokens.normal,
                              curve: MotionTokens.curve,
                              decoration: BoxDecoration(
                                color: sel == null || sel == i
                                    ? on
                                    : c.foreground.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(7),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (labels != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          labels[i],
                          style: small.copyWith(
                            color: sel == i ? c.foreground : c.mutedForeground,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  static String _plain(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
}

/// A line chart that draws itself. The line runs in from the left with a
/// soft fill under it, and a dot lands on the last point. When [values]
/// change the line bends to its new shape.
class LiveLine extends StatefulWidget {
  const LiveLine({
    super.key,
    required this.values,
    this.height = 120,
    this.color,
    this.fill = true,
    this.strokeWidth = 2.5,
  });

  final List<double> values;
  final double height;
  final Color? color;
  final bool fill;
  final double strokeWidth;

  @override
  State<LiveLine> createState() => _LiveLineState();
}

class _LiveLineState extends State<LiveLine> with TickerProviderStateMixin {
  late final _draw = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  late final _bend = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
    value: 1,
  );
  late List<double> _from = widget.values;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_draw.status == AnimationStatus.dismissed) {
      reduceMotionOf(context) ? _draw.value = 1 : _draw.forward();
    }
  }

  @override
  void didUpdateWidget(LiveLine old) {
    super.didUpdateWidget(old);
    if (old.values != widget.values) {
      _from = _resample(_now(old.values), widget.values.length);
      reduceMotionOf(context) ? _bend.value = 1 : _bend.forward(from: 0);
    }
  }

  List<double> _now(List<double> to) {
    final t = MotionTokens.curve.transform(_bend.value);
    final from = _resample(_from, to.length);
    return [for (var i = 0; i < to.length; i++) lerpDouble(from[i], to[i], t)!];
  }

  static List<double> _resample(List<double> v, int n) {
    if (v.length == n) return v;
    if (v.isEmpty) return List.filled(n, 0);
    return [
      for (var i = 0; i < n; i++)
        () {
          final x = n == 1 ? 0.0 : i * (v.length - 1) / (n - 1);
          final a = x.floor(), b = x.ceil();
          return lerpDouble(v[a], v[b], x - a)!;
        }(),
    ];
  }

  @override
  void dispose() {
    _draw.dispose();
    _bend.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? context.mc.primary;
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: AnimatedBuilder(
        animation: Listenable.merge([_draw, _bend]),
        builder: (context, _) => CustomPaint(
          painter: _LinePainter(
            values: _now(widget.values),
            progress: Curves.easeInOutCubic.transform(_draw.value),
            dot: Curves.easeOutBack.transform(
              ((_draw.value - 0.82) / 0.18).clamp(0.0, 1.0),
            ),
            color: color,
            fill: widget.fill,
            stroke: widget.strokeWidth,
            ring: Theme.of(context).colorScheme.surface,
          ),
        ),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter({
    required this.values,
    required this.progress,
    required this.dot,
    required this.color,
    required this.fill,
    required this.stroke,
    required this.ring,
  });

  final List<double> values;
  final double progress, dot, stroke;
  final Color color, ring;
  final bool fill;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2 || progress <= 0) return;
    var lo = values.first, hi = values.first;
    for (final v in values) {
      if (v < lo) lo = v;
      if (v > hi) hi = v;
    }
    final span = hi - lo == 0 ? 1.0 : hi - lo;
    const pad = 8.0;
    final h = size.height - pad * 2;
    final dx = (size.width - pad) / (values.length - 1);
    Offset at(int i) => Offset(i * dx, pad + h - (values[i] - lo) / span * h);

    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < values.length; i++) {
      final a = at(i - 1), b = at(i);
      final mid = (a.dx + b.dx) / 2;
      path.cubicTo(mid, a.dy, mid, b.dy, b.dx, b.dy);
    }
    final metric = path.computeMetrics().first;
    final shown = metric.extractPath(0, metric.length * progress);
    final end = metric.getTangentForOffset(metric.length * progress)!.position;

    if (fill) {
      final area = Path.from(shown)
        ..lineTo(end.dx, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0.22), color.withValues(alpha: 0)],
          ).createShader(Offset.zero & size),
      );
    }
    canvas.drawPath(
      shown,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    if (dot > 0) {
      canvas.drawCircle(end, (stroke + 4) * dot, Paint()..color = ring);
      canvas.drawCircle(end, (stroke + 1.5) * dot, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.progress != progress ||
      old.dot != dot ||
      old.values != values ||
      old.color != color;
}
