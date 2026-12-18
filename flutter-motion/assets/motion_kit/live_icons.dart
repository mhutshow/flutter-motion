import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';

import 'live_glyph.dart';
import 'motion.dart';
import 'stamp.dart';
import 'motion_colors.dart';

/// Small animated pieces for the moments that matter: ticking something
/// off, the running timer, progress, sending and finishing. Each marks a
/// real change; nothing here moves on its own except the running timer.

/// Tick (or cross) that draws itself inside a box that pops in. Circle or
/// rounded square; same size ticked and unticked.
class CheckMark extends StatefulWidget {
  const CheckMark({
    super.key,
    required this.done,
    this.size = 22,
    this.square = false,
    this.failed = false,
    this.border = true,
  });

  final bool done;
  final double size;
  final bool square;

  /// Answered "Fail": a red cross instead of a tick.
  final bool failed;

  /// Outline while unticked. Off when something else draws the empty state
  /// (the progress ring).
  final bool border;

  @override
  State<CheckMark> createState() => _CheckMarkState();
}

class _CheckMarkState extends State<CheckMark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    reverseDuration: MotionTokens.fast,
    value: widget.done ? 1 : 0,
  );

  @override
  void didUpdateWidget(CheckMark old) {
    super.didUpdateWidget(old);
    if (old.done == widget.done) return;
    if (reduceMotionOf(context)) {
      _c.value = widget.done ? 1 : 0;
    } else if (widget.done) {
      _c.forward(from: 0);
    } else {
      _c.reverse();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => CustomPaint(
          painter: _CheckPainter(
            t: _c.value,
            square: widget.square,
            cross: widget.failed,
            border: widget.border ? c.mutedForeground : null,
            fill: widget.failed ? c.destructive : c.foreground,
            mark: c.background,
          ),
        ),
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  _CheckPainter({
    required this.t,
    required this.square,
    required this.cross,
    required this.border,
    required this.fill,
    required this.mark,
  });

  final double t;
  final bool square;
  final bool cross;
  final Color? border;
  final Color fill;
  final Color mark;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final rect = Offset.zero & size;
    final radius = Radius.circular(square ? s * 0.3 : s / 2);

    final pop = Curves.easeOutBack.transform(
      const Interval(0, 0.6).transform(t),
    );
    final draw = Curves.easeOutCubic.transform(
      const Interval(0.35, 1).transform(t),
    );

    if (border != null && t < 1) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect.deflate(0.75), radius),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = border!.withValues(alpha: border!.a * (1 - t)),
      );
    }
    if (t <= 0) return;

    final scale = 0.4 + 0.6 * pop;
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(scale)
      ..translate(-size.width / 2, -size.height / 2)
      ..drawRRect(
        RRect.fromRectAndRadius(rect, radius),
        Paint()..color = fill.withValues(alpha: (t * 3).clamp(0.0, 1.0)),
      );

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.105
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = mark;
    Offset p(double x, double y) => Offset(x * s, y * s);
    if (cross) {
      final a = (draw * 2).clamp(0.0, 1.0);
      final b = (draw * 2 - 1).clamp(0.0, 1.0);
      if (a > 0) {
        canvas.drawLine(
          p(0.33, 0.33),
          Offset.lerp(p(0.33, 0.33), p(0.67, 0.67), a)!,
          stroke,
        );
      }
      if (b > 0) {
        canvas.drawLine(
          p(0.67, 0.33),
          Offset.lerp(p(0.67, 0.33), p(0.33, 0.67), b)!,
          stroke,
        );
      }
    } else if (draw > 0) {
      final path = Path()
        ..moveTo(0.28 * s, 0.52 * s)
        ..lineTo(0.44 * s, 0.67 * s)
        ..lineTo(0.73 * s, 0.35 * s);
      final metric = path.computeMetrics().first;
      canvas.drawPath(metric.extractPath(0, metric.length * draw), stroke);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CheckPainter old) =>
      old.t != t ||
      old.cross != cross ||
      old.square != square ||
      old.fill != fill ||
      old.mark != mark ||
      old.border != border;
}

/// Text that is crossed out by a line sweeping across it, line by line,
/// and dims as it goes. Un-crossing sweeps back.
class StrikeText extends StatefulWidget {
  const StrikeText(
    this.text, {
    super.key,
    required this.struck,
    required this.style,
    required this.struckColor,
    this.maxLines,
    this.overflow,
  });

  final String text;
  final bool struck;
  final TextStyle style;
  final Color struckColor;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  State<StrikeText> createState() => _StrikeTextState();
}

class _StrikeTextState extends State<StrikeText>
    with SingleTickerProviderStateMixin {
  final _textKey = GlobalKey();
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 340),
    reverseDuration: MotionTokens.fast,
    value: widget.struck ? 1 : 0,
  );

  @override
  void didUpdateWidget(StrikeText old) {
    super.didUpdateWidget(old);
    if (old.struck == widget.struck) return;
    if (reduceMotionOf(context)) {
      _c.value = widget.struck ? 1 : 0;
    } else if (widget.struck) {
      _c.forward(from: 0);
    } else {
      _c.reverse();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, _) {
      final t = Curves.easeOutCubic.transform(_c.value);
      return CustomPaint(
        foregroundPainter: _StrikePainter(
          textKey: _textKey,
          t: t,
          color: widget.struckColor,
        ),
        child: Text(
          widget.text,
          key: _textKey,
          maxLines: widget.maxLines,
          overflow: widget.overflow,
          style: widget.style.copyWith(
            color: Color.lerp(widget.style.color, widget.struckColor, t),
            decoration: TextDecoration.none,
          ),
        ),
      );
    },
  );
}

class _StrikePainter extends CustomPainter {
  _StrikePainter({required this.textKey, required this.t, required this.color});

  final GlobalKey textKey;
  final double t;
  final Color color;

  static RenderParagraph? _paragraph(RenderObject? o) {
    if (o == null || o is RenderParagraph) return o as RenderParagraph?;
    RenderParagraph? found;
    o.visitChildren((child) => found ??= _paragraph(child));
    return found;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0) return;
    final paragraph = _paragraph(textKey.currentContext?.findRenderObject());
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    if (paragraph == null || !paragraph.hasSize) {
      final y = size.height / 2;
      canvas.drawLine(Offset(0, y), Offset(size.width * t, y), paint);
      return;
    }
    final length = paragraph.text.toPlainText().length;
    final boxes = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: length),
    );
    // One span per line, left to right.
    final lines = <Rect>[];
    for (final b in boxes) {
      final r = b.toRect();
      if (lines.isNotEmpty && (lines.last.center.dy - r.center.dy).abs() < 2) {
        lines[lines.length - 1] = lines.last.expandToInclude(r);
      } else {
        lines.add(r);
      }
    }
    final total = lines.fold<double>(0, (sum, r) => sum + r.width);
    var left = total * t;
    for (final r in lines) {
      if (left <= 0) break;
      final w = math.min(r.width, left);
      final y = r.top + r.height * 0.56;
      canvas.drawLine(Offset(r.left, y), Offset(r.left + w, y), paint);
      left -= w;
    }
  }

  @override
  bool shouldRepaint(_StrikePainter old) => old.t != t || old.color != color;
}

/// Stopwatch whose hand turns while the timer runs. Sits in the same slot
/// as a [MotionIconTile].
class TimerGlyph extends StatefulWidget {
  const TimerGlyph({super.key, required this.running, this.size = 36});

  final bool running;
  final double size;

  @override
  State<TimerGlyph> createState() => _TimerGlyphState();
}

class _TimerGlyphState extends State<TimerGlyph>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(TimerGlyph old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final spin = widget.running && !reduceMotionOf(context);
    if (spin && !_c.isAnimating) {
      _c.repeat();
    } else if (!spin && _c.isAnimating) {
      // Let the hand come to rest where it started.
      _c.animateTo(1, duration: MotionTokens.normal, curve: MotionTokens.curve);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => CustomPaint(
          painter: _TimerPainter(
            turn: _c.value,
            running: widget.running,
            color: widget.running
                ? c.foreground
                : c.foreground.withValues(alpha: 0.72),
            onColor: c.background,
          ),
        ),
      ),
    );
  }
}

class _TimerPainter extends CustomPainter {
  _TimerPainter({
    required this.turn,
    required this.running,
    required this.color,
    required this.onColor,
  });

  final double turn;
  final bool running;
  final Color color;
  final Color onColor;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn in a box 0.68 of the slot, like the icons beside it.
    final s = size.shortestSide * 0.68;
    final o = Offset((size.width - s) / 2, (size.height - s) / 2);
    final centre = o + Offset(s / 2, s * 0.56);
    final r = s * 0.4;
    final w = s * 0.075;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..color = color;

    // Crown.
    canvas
      ..drawLine(
        o + Offset(s * 0.4, s * 0.05),
        o + Offset(s * 0.6, s * 0.05),
        line,
      )
      ..drawLine(
        o + Offset(s / 2, s * 0.05),
        o + Offset(s / 2, s * 0.15),
        line,
      );

    if (running) {
      canvas.drawCircle(centre, r + w / 2, Paint()..color = color);
    } else {
      canvas.drawCircle(centre, r, line);
    }

    // Hand: rests at "ten past", turns once every few seconds.
    final angle = -math.pi / 2 + math.pi / 3 + turn * 2 * math.pi;
    final tip = centre + Offset(math.cos(angle), math.sin(angle)) * (r * 0.62);
    canvas.drawLine(
      centre,
      tip,
      Paint()
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round
        ..color = running ? onColor : color,
    );
  }

  @override
  bool shouldRepaint(_TimerPainter old) =>
      old.turn != turn || old.running != running || old.color != color;
}

/// Ring that fills as work gets done and turns into a drawn tick at 100 %.
class ProgressRing extends StatelessWidget {
  const ProgressRing({super.key, required this.value, this.size = 28});

  /// 0..1.
  final double value;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final v = value.clamp(0.0, 1.0);
    final complete = v >= 1;
    final glyph = size * 0.8;
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: Center(
          child: SizedBox(
            width: glyph,
            height: glyph,
            child: Stack(
              fit: StackFit.expand,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(end: v),
                  duration: reduceMotionOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 600),
                  curve: MotionTokens.curve,
                  builder: (context, t, _) => CustomPaint(
                    painter: _RingPainter(
                      value: t,
                      track: c.foreground.withValues(alpha: 0.12),
                      color: c.foreground,
                    ),
                  ),
                ),
                CheckMark(done: complete, size: glyph, border: false),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.value, required this.track, required this.color});

  final double value;
  final Color track;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.shortestSide * 0.13;
    final rect = (Offset.zero & size).deflate(w / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint..color = track);
    if (value > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * value,
        false,
        paint..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value || old.color != color || old.track != track;
}

/// Gives [child] a quick pop whenever [value] changes (a tab becoming
/// selected, a count going up).
class PopOnChange extends StatefulWidget {
  const PopOnChange({
    super.key,
    required this.value,
    required this.child,
    this.peak = 1.22,
    this.enabled = true,
  });

  final Object? value;
  final Widget child;
  final double peak;

  /// Pop only when the change lands in this state (a tab being selected,
  /// not the one being left).
  final bool enabled;

  @override
  State<PopOnChange> createState() => _PopOnChangeState();
}

class _PopOnChangeState extends State<PopOnChange>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
    value: 1,
  );

  @override
  void didUpdateWidget(PopOnChange old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value &&
        widget.enabled &&
        !reduceMotionOf(context)) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) {
      final t = _c.value;
      // Up fast, settle back.
      final lift = t < 0.35
          ? Curves.easeOut.transform(t / 0.35)
          : 1 - Curves.easeInOut.transform((t - 0.35) / 0.65);
      return Transform.scale(scale: 1 + (widget.peak - 1) * lift, child: child);
    },
    child: widget.child,
  );
}

/// Spinner that only appears if the wait is long enough to notice, so a
/// fast load never flashes one.
class DelayedSpinner extends StatefulWidget {
  const DelayedSpinner({super.key});

  @override
  State<DelayedSpinner> createState() => _DelayedSpinnerState();
}

class _DelayedSpinnerState extends State<DelayedSpinner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: CurvedAnimation(parent: _c, curve: const Interval(0.7, 1)),
    child: const CupertinoActivityIndicator(),
  );
}

/// Waits until the app is on screen again (after Messages or Mail was
/// opened to send something).
Future<void> _whenVisible() async {
  final state = WidgetsBinding.instance.lifecycleState;
  if (state == null || state == AppLifecycleState.resumed) return;
  final back = Completer<void>();
  final listener = AppLifecycleListener(
    onResume: () {
      if (!back.isCompleted) back.complete();
    },
  );
  await back.future;
  listener.dispose();
}

void _showMoment(OverlayState overlay, Widget Function(VoidCallback) build) {
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => IgnorePointer(child: build(() => entry.remove())),
  );
  overlay.insert(entry);
}

/// A paper plane flies off the top corner: the message is on its way.
/// Plays once the app is visible again.
Future<void> showSentMoment(OverlayState overlay) async {
  await _whenVisible();
  if (!overlay.mounted) return;
  if (reduceMotionOf(overlay.context)) return;
  _showMoment(overlay, (done) => _SentMoment(onDone: done));
}

class _SentMoment extends StatefulWidget {
  const _SentMoment({required this.onDone});
  final VoidCallback onDone;

  @override
  State<_SentMoment> createState() => _SentMomentState();
}

class _SentMomentState extends State<_SentMoment>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 950),
        )
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed) widget.onDone();
        })
        ..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final size = MediaQuery.sizeOf(context);
    final from = Offset(size.width * 0.5, size.height * 0.74);
    final via = Offset(size.width * 0.62, size.height * 0.42);
    final to = Offset(size.width * 1.08, size.height * 0.1);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = Curves.easeInCubic.transform(_c.value);
        final u = 1 - t;
        final p = from * (u * u) + via * (2 * u * t) + to * (t * t);
        final appear = Curves.easeOutBack.transform(
          const Interval(0, 0.25).transform(_c.value),
        );
        return Stack(
          children: [
            Positioned(
              left: p.dx - 22,
              top: p.dy - 22,
              child: Opacity(
                opacity: (_c.value < 0.8 ? 1.0 : (1 - _c.value) / 0.2).clamp(
                  0.0,
                  1.0,
                ),
                child: Transform.scale(
                  scale: appear * (1.5 - 0.7 * t),
                  child: child,
                ),
              ),
            ),
          ],
        );
      },
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle),
        child: MotionIcon(
          CupertinoIcons.paperplane_fill,
          size: 20,
          color: c.onPrimary,
        ),
      ),
    );
  }
}

/// A stamp lands in the middle of the screen, holds, and fades: the job
/// is finished.
void showStampMoment(BuildContext context, String label) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  _showMoment(overlay, (done) => _StampMoment(label: label, onDone: done));
}

class _StampMoment extends StatefulWidget {
  const _StampMoment({required this.label, required this.onDone});
  final String label;
  final VoidCallback onDone;

  @override
  State<_StampMoment> createState() => _StampMomentState();
}

class _StampMomentState extends State<_StampMoment>
    with SingleTickerProviderStateMixin {
  bool _knocked = false;
  late final AnimationController _c =
      AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 1500),
        )
        ..addListener(() {
          if (!_knocked && _c.value > 0.16) {
            _knocked = true;
            Haptics.rigid();
          }
        })
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed) widget.onDone();
        });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.isAnimating || _c.isCompleted) return;
    // With reduced motion the stamp just shows and fades.
    _c.forward(from: reduceMotionOf(context) ? 0.2 : 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Center(
    child: AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final v = _c.value;
        final drop = Curves.easeOutBack.transform(
          const Interval(0, 0.2).transform(v),
        );
        final panel = Curves.easeOut.transform(
          const Interval(0, 0.12).transform(v),
        );
        final out = Curves.easeIn.transform(
          const Interval(0.78, 1).transform(v),
        );
        return Opacity(
          opacity: (panel * (1 - out)).clamp(0.0, 1.0),
          child: Frosted(
            borderRadius: BorderRadius.circular(28),
            opacity: 0.86,
            child: SizedBox(
              width: 196,
              height: 132,
              child: Center(
                child: Opacity(
                  opacity: drop.clamp(0.0, 1.0),
                  child: Transform.scale(scale: 1.7 - 0.7 * drop, child: child),
                ),
              ),
            ),
          ),
        );
      },
      child: Stamp(label: widget.label, size: 24),
    ),
  );
}
