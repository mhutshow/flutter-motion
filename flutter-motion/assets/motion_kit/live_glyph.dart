import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

import 'motion.dart';

/// The kit's own icons: one line weight, drawn in code, and each one can
/// act out what it stands for (the camera's shutter closes, the page writes
/// its lines, the briefcase lifts by its handle). They take the text colour
/// so they follow light and dark mode.
enum Glyph {
  briefcase,
  paperwork,
  person,
  camera,
  mic,
  report,
  steps,
  plus,
  photos,
  signature,
  send,
  trash,
  pencil,
  calendar,
  clock,
  lock,
  search,
  card,
  people,
  tag,
  envelope,
  pin,
  sparkles,
  seal,
  box,
  bag,
  coin,
  bell,
  heart,
  home,
  gear,
}

/// An icon that plays its small movement once when something happens:
/// it becomes [selected], the [Pressable] around it is pressed, [play]
/// changes, or the screen arrives ([arrive] is its place in the queue).
/// It never moves on its own, and stays still when the phone asks for less
/// motion.
class LiveGlyph extends StatefulWidget {
  const LiveGlyph(
    this.glyph, {
    super.key,
    this.size = 24,
    this.color,
    this.selected = false,
    this.play,
    this.arrive,
    this.playOnPress = true,
  });

  final Glyph glyph;
  final double size;

  /// Defaults to the surrounding text colour.
  final Color? color;

  /// Selected icons are solid, like the current tab on iOS.
  final bool selected;

  /// Change this value to play the movement again.
  final Object? play;

  /// Play once as the screen opens, this many beats after the first icon.
  final int? arrive;

  /// Play when the surrounding [Pressable] is touched.
  final bool playOnPress;

  static const _run = Duration(milliseconds: 640);

  @override
  State<LiveGlyph> createState() => _LiveGlyphState();
}

class _LiveGlyphState extends State<LiveGlyph> with TickerProviderStateMixin {
  late final AnimationController _play = AnimationController(
    vsync: this,
    duration: LiveGlyph._run,
    value: 1,
  );
  late final AnimationController _fill = AnimationController(
    vsync: this,
    duration: MotionTokens.normal,
    value: widget.selected ? 1 : 0,
  );

  /// Part of [_play] spent waiting for this icon's turn on arrival.
  double _wait = 0;
  int? _presses;
  bool _still = false;
  bool _arrived = false;

  void _start({Duration delay = Duration.zero}) {
    if (_still) return;
    final total = delay + LiveGlyph._run;
    _wait = delay.inMicroseconds / total.inMicroseconds;
    _play
      ..duration = total
      ..forward(from: 0);
  }

  double get _t {
    if (_wait >= 1) return 1;
    return ((_play.value - _wait) / (1 - _wait)).clamp(0.0, 1.0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = reduceMotionOf(context);
    final presses = PressSignal.maybeOf(context);
    if (widget.playOnPress && _presses != null && presses != _presses) {
      _start();
    }
    _presses = presses ?? 0;
    if (!_arrived) {
      _arrived = true;
      final turn = widget.arrive;
      if (turn != null) {
        _start(delay: Duration(milliseconds: 240 + 90 * turn.clamp(0, 8)));
      }
    }
  }

  @override
  void didUpdateWidget(LiveGlyph old) {
    super.didUpdateWidget(old);
    if (widget.selected != old.selected) {
      if (_still) {
        _fill.value = widget.selected ? 1 : 0;
      } else {
        _fill.animateTo(widget.selected ? 1 : 0, curve: MotionTokens.curve);
      }
      if (widget.selected) _start();
    }
    if (widget.play != old.play) _start();
  }

  @override
  void dispose() {
    _play.dispose();
    _fill.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color =
        widget.color ??
        IconTheme.of(context).color ??
        DefaultTextStyle.of(context).style.color ??
        const Color(0xFF09090B);
    return RepaintBoundary(
      child: SizedBox.square(
        dimension: widget.size,
        child: AnimatedBuilder(
          animation: Listenable.merge([_play, _fill]),
          builder: (context, _) => CustomPaint(
            painter: _GlyphPainter(widget.glyph, _t, _fill.value, color),
          ),
        ),
      ),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.glyph, this.t, this.fill, this.color);

  final Glyph glyph;

  /// Progress of the movement; 1 is the icon at rest.
  final double t;

  /// 0 outline, 1 solid.
  final double fill;
  final Color color;

  static const _w = 1.7;

  static double _iv(double t, double a, double b) =>
      Curves.easeOutCubic.transform(((t - a) / (b - a)).clamp(0.0, 1.0));

  @override
  void paint(Canvas canvas, Size size) {
    canvas.saveLayer(Offset.zero & size, Paint());
    canvas.scale(size.shortestSide / 24);

    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final solid = Paint()..color = color.withValues(alpha: color.a * fill);
    // Detail inside a solid shape is cut out of it; inside an outline it
    // is drawn as a line. Between the two it does a bit of both.
    final cutLine = Paint()
      ..blendMode = BlendMode.dstOut
      ..color = Color.fromRGBO(0, 0, 0, fill)
      ..style = PaintingStyle.stroke
      ..strokeWidth = _w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final cutFill = Paint()
      ..blendMode = BlendMode.dstOut
      ..color = Color.fromRGBO(0, 0, 0, fill);
    final faint = Paint()
      ..color = color.withValues(alpha: color.a * (1 - fill))
      ..style = PaintingStyle.stroke
      ..strokeWidth = _w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    void detail(Path p) {
      if (fill > 0) canvas.drawPath(p, cutLine);
      if (fill < 1) canvas.drawPath(p, faint);
    }

    void detailShape(Path p) {
      if (fill > 0) canvas.drawPath(p, cutFill);
      if (fill < 1) canvas.drawPath(p, faint);
    }

    Path seg(double x1, double y1, double x2, double y2, [double f = 1]) =>
        Path()
          ..moveTo(x1, y1)
          ..lineTo(x1 + (x2 - x1) * f, y1 + (y2 - y1) * f);

    // 0 → 1 → 0 over the movement: a lift, a squeeze, a blink.
    final b = math.sin(math.pi * t);

    switch (glyph) {
      case Glyph.briefcase:
        final lift = 1.6 * b;
        final body = RRect.fromLTRBR(
          3,
          7.5,
          21,
          19.5,
          const Radius.circular(2.6),
        );
        canvas.drawRRect(body, solid);
        canvas.drawRRect(body, line);
        canvas.drawPath(
          Path()
            ..moveTo(9, 7.5)
            ..lineTo(9, 6.2 - lift)
            ..quadraticBezierTo(9, 4.5 - lift, 10.7, 4.5 - lift)
            ..lineTo(13.3, 4.5 - lift)
            ..quadraticBezierTo(15, 4.5 - lift, 15, 6.2 - lift)
            ..lineTo(15, 7.5),
          line,
        );
        detail(seg(4, 12.6, 20, 12.6));
        detail(seg(12, 12.6, 12, 14.3 + 0.9 * b));

      case Glyph.paperwork:
        final page = RRect.fromLTRBR(5, 3, 19, 21, const Radius.circular(2.6));
        canvas.drawRRect(page, solid);
        canvas.drawRRect(page, line);
        final a = _iv(t, 0, 0.4), m = _iv(t, 0.2, 0.62), z = _iv(t, 0.42, 0.9);
        if (a > 0) detail(seg(8.5, 8.5, 15.5, 8.5, a));
        if (m > 0) detail(seg(8.5, 12, 15.5, 12, m));
        if (z > 0) detail(seg(8.5, 15.5, 13, 15.5, z));

      case Glyph.person:
        const centre = Offset(12, 12);
        canvas.drawCircle(centre, 9, solid);
        canvas.drawCircle(centre, 9, line);
        detailShape(
          Path()..addOval(
            Rect.fromCircle(center: Offset(12, 9.7 - 1.2 * b), radius: 3),
          ),
        );
        canvas.save();
        canvas.clipPath(
          Path()..addOval(Rect.fromCircle(center: centre, radius: 9)),
        );
        detailShape(
          Path()..addOval(
            Rect.fromCenter(
              center: Offset(12, 21.2 + 0.5 * b),
              width: 12.6 + 1.2 * b,
              height: 11,
            ),
          ),
        );
        canvas.restore();

      case Glyph.camera:
        final shell = Path.combine(
          PathOperation.union,
          Path()..addRRect(
            RRect.fromLTRBR(2.5, 7, 21.5, 19.5, const Radius.circular(3)),
          ),
          Path()
            ..moveTo(8.1, 7.4)
            ..lineTo(9.6, 4.6)
            ..lineTo(14.4, 4.6)
            ..lineTo(15.9, 7.4)
            ..close(),
        );
        canvas.drawPath(shell, solid);
        canvas.drawPath(shell, line);
        // The shutter closes and opens.
        detail(
          Path()..addOval(
            Rect.fromCircle(
              center: const Offset(12, 13.2),
              radius: 3.6 - 2.1 * b,
            ),
          ),
        );
        if (b > 0.05) {
          canvas.drawCircle(
            const Offset(12, 13.2),
            1.5 * b,
            fill > 0.5 ? cutFill : (Paint()..color = color),
          );
        }

      case Glyph.mic:
        final capsule = RRect.fromLTRBR(
          9,
          2.8,
          15,
          14,
          const Radius.circular(3),
        );
        canvas.drawRRect(capsule, solid);
        // The level rises as if it hears you.
        if (b > 0.02 && fill < 1) {
          canvas.save();
          canvas.clipRRect(capsule);
          canvas.drawRect(
            Rect.fromLTRB(9, 14 - 10 * b, 15, 14),
            Paint()..color = color.withValues(alpha: color.a * (1 - fill)),
          );
          canvas.restore();
        }
        canvas.drawRRect(capsule, line);
        canvas.drawArc(
          Rect.fromCircle(center: const Offset(12, 11.4), radius: 6.6),
          0.08 * math.pi,
          0.84 * math.pi,
          false,
          line,
        );
        canvas.drawPath(seg(12, 18, 12, 21), line);
        canvas.drawPath(seg(9.2, 21, 14.8, 21), line);

      case Glyph.report:
        final page = RRect.fromLTRBR(5, 3, 19, 21, const Radius.circular(2.6));
        canvas.drawRRect(page, solid);
        canvas.drawRRect(page, line);
        detail(seg(8.5, 8, 15.5, 8));
        detail(seg(8.5, 11.3, 12.5, 11.3));
        // The tick signs it off.
        final tick = Path()
          ..moveTo(8.7, 15.6)
          ..lineTo(10.7, 17.6)
          ..lineTo(15.3, 13.4);
        final f = _iv(t, 0.15, 0.85);
        if (f > 0) {
          final m = tick.computeMetrics().first;
          detail(m.extractPath(0, m.length * f));
        }

      case Glyph.steps:
        for (var i = 0; i < 3; i++) {
          final y = 6.5 + 5.5 * i;
          final dot = Curves.easeOutBack.transform(
            ((t - i * 0.18) / 0.34).clamp(0.0, 1.0),
          );
          final f = _iv(t, i * 0.18 + 0.1, i * 0.18 + 0.54);
          if (dot > 0) {
            canvas.drawCircle(
              Offset(4.8, y),
              1.3 * dot,
              Paint()..color = color,
            );
          }
          if (f > 0) canvas.drawPath(seg(9, y, 20, y, f), line);
        }

      case Glyph.plus:
        canvas.translate(12, 12);
        canvas.rotate(math.pi / 2 * Curves.easeOutBack.transform(t));
        final thick = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round;
        canvas.drawPath(seg(0, -6.5, 0, 6.5), thick);
        canvas.drawPath(seg(-6.5, 0, 6.5, 0), thick);

      case Glyph.photos:
        // The card behind slides out a little, as if fanned.
        canvas.drawPath(
          (Path()
                ..moveTo(7.2, 3.9)
                ..lineTo(19, 3.9)
                ..quadraticBezierTo(21.2, 3.9, 21.2, 6.1)
                ..lineTo(21.2, 15.8))
              .shift(Offset(1.1 * b, -1.1 * b)),
          line,
        );
        final front = RRect.fromLTRBR(
          2.8,
          6.8,
          17.8,
          19.8,
          const Radius.circular(2.6),
        );
        canvas.drawRRect(front, solid);
        canvas.drawRRect(front, line);
        detail(
          Path()
            ..moveTo(5.4, 17)
            ..lineTo(9.2, 12.8)
            ..lineTo(12, 15.8)
            ..lineTo(13.4, 14.4)
            ..lineTo(15.4, 16.6),
        );
        detailShape(
          Path()..addOval(
            Rect.fromCircle(center: Offset(13.4, 10.6 - 0.9 * b), radius: 1.1),
          ),
        );

      case Glyph.signature:
        canvas.drawPath(
          seg(4.5, 19.5, 19.5, 19.5),
          faint..color = color.withValues(alpha: color.a * 0.45),
        );
        final pen = Path()
          ..moveTo(4.5, 15)
          ..cubicTo(6, 7, 9.5, 5.5, 8.6, 11.5)
          ..cubicTo(8, 15.5, 10.5, 16, 12.3, 11.5)
          ..cubicTo(13.3, 9, 15.2, 9.5, 15.4, 12.5)
          ..cubicTo(15.6, 14.8, 18, 14, 19.5, 11.5);
        final f = _iv(t, 0, 0.92);
        if (f > 0) {
          final m = pen.computeMetrics().first;
          canvas.drawPath(m.extractPath(0, m.length * f), line);
        }

      case Glyph.send:
        canvas.translate(2.6 * b, -2.6 * b);
        final plane = Path()
          ..moveTo(20.8, 3.2)
          ..lineTo(3, 10.4)
          ..lineTo(10.2, 13.8)
          ..lineTo(13.6, 21)
          ..close();
        canvas.drawPath(plane, solid);
        canvas.drawPath(plane, line);
        detail(seg(20.8, 3.2, 10.2, 13.8));

      case Glyph.trash:
        final can = Path()
          ..moveTo(5.8, 8)
          ..lineTo(6.9, 19.6)
          ..quadraticBezierTo(7.05, 21, 8.4, 21)
          ..lineTo(15.6, 21)
          ..quadraticBezierTo(16.95, 21, 17.1, 19.6)
          ..lineTo(18.2, 8);
        canvas.drawPath(Path.from(can)..close(), solid);
        canvas.drawPath(can, line);
        detail(seg(10, 11.6, 10, 17.2));
        detail(seg(14, 11.6, 14, 17.2));
        // The lid tips open.
        canvas.save();
        canvas.translate(4, 8);
        canvas.rotate(-0.34 * b);
        canvas.translate(-4, -8);
        canvas.drawPath(seg(4, 8, 20, 8), line);
        canvas.drawPath(
          Path()
            ..moveTo(9.4, 8)
            ..lineTo(9.4, 6)
            ..quadraticBezierTo(9.4, 4.6, 10.8, 4.6)
            ..lineTo(13.2, 4.6)
            ..quadraticBezierTo(14.6, 4.6, 14.6, 6)
            ..lineTo(14.6, 8),
          line,
        );
        canvas.restore();

      case Glyph.pencil:
        if (b > 0.03) canvas.drawPath(seg(8, 20.6, 8 + 11 * b, 20.6), line);
        canvas.translate(4.5, 19.5);
        canvas.rotate(math.sin(t * math.pi * 4) * 0.09 * (1 - t));
        canvas.translate(-4.5, -19.5);
        final body = Path()
          ..moveTo(4.5, 19.5)
          ..lineTo(5.5, 15.4)
          ..lineTo(15.9, 5)
          ..quadraticBezierTo(17.1, 3.8, 18.3, 5)
          ..lineTo(19, 5.7)
          ..quadraticBezierTo(20.2, 6.9, 19, 8.1)
          ..lineTo(8.6, 18.5)
          ..close();
        canvas.drawPath(body, solid);
        canvas.drawPath(body, line);
        detail(seg(14, 6.9, 17.1, 10));

      case Glyph.calendar:
        final sheet = RRect.fromLTRBR(
          3.5,
          5,
          20.5,
          20.5,
          const Radius.circular(2.6),
        );
        canvas.drawRRect(sheet, solid);
        canvas.drawRRect(sheet, line);
        canvas.drawPath(seg(8, 3, 8, 6.4), line);
        canvas.drawPath(seg(16, 3, 16, 6.4), line);
        detail(seg(4.4, 9.8, 19.6, 9.8));
        final day = Curves.easeOutBack.transform(t);
        if (day > 0) {
          final dot = Path()
            ..addOval(
              Rect.fromCircle(
                center: const Offset(8.6, 14.6),
                radius: 1.5 * day,
              ),
            );
          canvas.drawPath(dot, fill > 0.5 ? cutFill : (Paint()..color = color));
        }

      case Glyph.clock:
        const centre = Offset(12, 12);
        canvas.drawCircle(centre, 9, solid);
        canvas.drawCircle(centre, 9, line);
        final turn = Curves.easeInOutCubic.transform(t) * 2 * math.pi;
        final minute = -math.pi / 2 + turn;
        final hour = math.pi / 6 + turn / 12;
        detail(
          seg(12, 12, 12 + 5.4 * math.cos(minute), 12 + 5.4 * math.sin(minute)),
        );
        detail(
          seg(12, 12, 12 + 3.6 * math.cos(hour), 12 + 3.6 * math.sin(hour)),
        );

      case Glyph.lock:
        final lift = 1.9 * b;
        canvas.drawPath(
          Path()
            ..moveTo(8, 10.5)
            ..lineTo(8, 7.6 - lift)
            ..arcToPoint(
              Offset(16, 7.6 - lift),
              radius: const Radius.circular(4),
            )
            ..lineTo(16, 10.5 - (b > 0.05 ? lift : 0)),
          line,
        );
        final box = RRect.fromLTRBR(
          5,
          10.5,
          19,
          20.5,
          const Radius.circular(2.6),
        );
        canvas.drawRRect(box, solid);
        canvas.drawRRect(box, line);
        detailShape(
          Path()..addOval(
            Rect.fromCircle(center: const Offset(12, 15.5), radius: 1.2),
          ),
        );

      case Glyph.search:
        canvas.translate(
          1.4 * math.sin(2 * math.pi * t),
          1.4 * (math.cos(2 * math.pi * t) - 1),
        );
        canvas.drawCircle(const Offset(10.5, 10.5), 6.5, line);
        canvas.drawPath(seg(15.3, 15.3, 20, 20), line);

      case Glyph.card:
        canvas.translate(2.2 * math.sin(2 * math.pi * t) * (1 - t), 0);
        final card = RRect.fromLTRBR(
          2.5,
          5,
          21.5,
          19,
          const Radius.circular(2.6),
        );
        canvas.drawRRect(card, solid);
        canvas.drawRRect(card, line);
        detail(seg(3.4, 9.6, 20.6, 9.6));
        detail(seg(6.2, 15, 10.2, 15));

      case Glyph.people:
        // The one behind leans out to be seen.
        canvas.save();
        canvas.translate(1.5 * b, 0);
        canvas.drawArc(
          Rect.fromCircle(center: const Offset(16.6, 8.4), radius: 2.7),
          -math.pi / 2,
          math.pi,
          false,
          line,
        );
        canvas.drawPath(
          Path()
            ..moveTo(17.6, 14.2)
            ..cubicTo(19.9, 14.7, 21.5, 16.6, 21.5, 20),
          line,
        );
        canvas.restore();
        final head = Path()
          ..addOval(Rect.fromCircle(center: const Offset(9, 8.4), radius: 3.1));
        final shoulders = Path()
          ..moveTo(2.8, 20)
          ..cubicTo(2.8, 15.6, 5.8, 14, 9, 14)
          ..cubicTo(12.2, 14, 15.2, 15.6, 15.2, 20);
        canvas.drawPath(head, solid);
        canvas.drawPath(head, line);
        canvas.drawPath(Path.from(shoulders)..close(), solid);
        canvas.drawPath(shoulders, line);

      case Glyph.tag:
        canvas.translate(8, 8);
        canvas.rotate(math.sin(t * math.pi * 3) * 0.26 * (1 - t));
        canvas.translate(-8, -8);
        final shape = Path()
          ..moveTo(3.5, 5.5)
          ..quadraticBezierTo(3.5, 3.5, 5.5, 3.5)
          ..lineTo(11.2, 3.5)
          ..lineTo(20.2, 12.5)
          ..quadraticBezierTo(21, 13.3, 20.2, 14.1)
          ..lineTo(14.1, 20.2)
          ..quadraticBezierTo(13.3, 21, 12.5, 20.2)
          ..lineTo(3.5, 11.2)
          ..close();
        canvas.drawPath(shape, solid);
        canvas.drawPath(shape, line);
        detailShape(
          Path()
            ..addOval(Rect.fromCircle(center: const Offset(8, 8), radius: 1.3)),
        );

      case Glyph.envelope:
        final cover = RRect.fromLTRBR(
          2.5,
          5,
          21.5,
          19,
          const Radius.circular(2.6),
        );
        canvas.drawRRect(cover, solid);
        canvas.drawRRect(cover, line);
        // The flap lifts.
        detail(
          Path()
            ..moveTo(3.6, 7.2)
            ..lineTo(12, 13.2 - 4.4 * b)
            ..lineTo(20.4, 7.2),
        );

      case Glyph.pin:
        final drop = (math.sin(2 * math.pi * t)).abs() * (1 - t) * 3.2;
        canvas.translate(0, -drop);
        final shape = Path()
          ..moveTo(12, 21.5)
          ..cubicTo(12, 21.5, 5.5, 15.2, 5.5, 10)
          ..arcToPoint(
            const Offset(18.5, 10),
            radius: const Radius.circular(6.5),
          )
          ..cubicTo(18.5, 15.2, 12, 21.5, 12, 21.5)
          ..close();
        canvas.drawPath(shape, solid);
        canvas.drawPath(shape, line);
        detailShape(
          Path()..addOval(
            Rect.fromCircle(center: const Offset(12, 10), radius: 2.3),
          ),
        );

      case Glyph.sparkles:
        Path star(double cx, double cy, double r) => Path()
          ..moveTo(cx, cy - r)
          ..quadraticBezierTo(cx, cy, cx + r, cy)
          ..quadraticBezierTo(cx, cy, cx, cy + r)
          ..quadraticBezierTo(cx, cy, cx - r, cy)
          ..quadraticBezierTo(cx, cy, cx, cy - r)
          ..close();
        final ink = Paint()..color = color;
        for (final p in [
          star(10, 13, 7.5 * (1 - 0.3 * b)),
          star(18, 6, 3.4 * (1 + 0.45 * b)),
          star(18.5, 17.5, 2.4 * (1 + 0.6 * b)),
        ]) {
          canvas.drawPath(p, ink);
        }

      case Glyph.seal:
        final edge = Path();
        for (var k = 0; k < 8; k++) {
          final a = k * math.pi / 4 - math.pi / 2;
          Offset at(double ang, double r) =>
              Offset(12 + r * math.cos(ang), 12 + r * math.sin(ang));
          final from = at(a, 8.3),
              mid = at(a + math.pi / 8, 11),
              to = at(a + math.pi / 4, 8.3);
          if (k == 0) edge.moveTo(from.dx, from.dy);
          edge.quadraticBezierTo(mid.dx, mid.dy, to.dx, to.dy);
        }
        edge.close();
        canvas.drawPath(edge, solid);
        canvas.drawPath(edge, line);
        final tick = Path()
          ..moveTo(8.4, 12.2)
          ..lineTo(11, 14.8)
          ..lineTo(15.7, 9.6);
        final f = _iv(t, 0.1, 0.8);
        if (f > 0) {
          final m = tick.computeMetrics().first;
          detail(m.extractPath(0, m.length * f));
        }

      case Glyph.box:
        // The lid lifts and settles back.
        final body = RRect.fromLTRBR(4, 9.4, 20, 20, const Radius.circular(2));
        canvas.drawRRect(body, solid);
        canvas.drawRRect(body, line);
        detail(seg(12, 9.4, 12, 13.4));
        canvas.save();
        canvas.translate(0, -2.2 * b);
        canvas.translate(12, 7.4);
        canvas.rotate(-0.1 * b);
        canvas.translate(-12, -7.4);
        final lid = RRect.fromLTRBR(
          2.8,
          5.4,
          21.2,
          9.4,
          const Radius.circular(1.6),
        );
        canvas.drawRRect(lid, solid);
        canvas.drawRRect(lid, line);
        canvas.restore();

      case Glyph.bag:
        // Swings from its handle.
        canvas.translate(12, 4);
        canvas.rotate(0.16 * math.sin(2 * math.pi * t) * (1 - t));
        canvas.translate(-12, -4);
        final bag = Path()
          ..moveTo(5.6, 8.2)
          ..lineTo(18.4, 8.2)
          ..lineTo(19.6, 18.2)
          ..quadraticBezierTo(19.8, 20.4, 17.6, 20.4)
          ..lineTo(6.4, 20.4)
          ..quadraticBezierTo(4.2, 20.4, 4.4, 18.2)
          ..close();
        canvas.drawPath(bag, solid);
        canvas.drawPath(bag, line);
        detail(
          Path()
            ..moveTo(9, 11.2)
            ..cubicTo(9, 15.2, 15, 15.2, 15, 11.2),
        );
        canvas.drawPath(
          Path()
            ..moveTo(9, 8.2)
            ..cubicTo(9, 2.6, 15, 2.6, 15, 8.2),
          line,
        );

      case Glyph.coin:
        // Flips once on its edge.
        final sx = math.max(0.12, math.cos(2 * math.pi * t).abs());
        canvas.translate(12, 12 - 1.4 * b);
        canvas.scale(sx, 1);
        canvas.translate(-12, -12);
        const centre = Offset(12, 12);
        canvas.drawCircle(centre, 8.6, solid);
        canvas.drawCircle(centre, 8.6, line);
        detail(Path()..addOval(Rect.fromCircle(center: centre, radius: 4.6)));

      case Glyph.bell:
        // Rings: swings and dies away.
        canvas.translate(12, 3.6);
        canvas.rotate(0.26 * math.sin(3 * math.pi * t) * (1 - t));
        canvas.translate(-12, -3.6);
        final bell = Path()
          ..moveTo(5.2, 16.8)
          ..cubicTo(7.4, 14.8, 7, 12.6, 7, 10.4)
          ..cubicTo(7, 7.2, 9.2, 4.8, 12, 4.8)
          ..cubicTo(14.8, 4.8, 17, 7.2, 17, 10.4)
          ..cubicTo(17, 12.6, 16.6, 14.8, 18.8, 16.8)
          ..close();
        canvas.drawPath(bell, solid);
        canvas.drawPath(bell, line);
        canvas.drawPath(
          Path()
            ..moveTo(10.2, 19.4)
            ..quadraticBezierTo(12, 21.2, 13.8, 19.4),
          line,
        );

      case Glyph.heart:
        // One beat.
        final beat = 1 + 0.16 * math.sin(math.pi * _iv(t, 0, 0.6));
        canvas.translate(12, 12.5);
        canvas.scale(beat);
        canvas.translate(-12, -12.5);
        final heart = Path()
          ..moveTo(12, 20)
          ..cubicTo(4.6, 15.2, 3, 11.6, 3, 8.9)
          ..cubicTo(3, 6.3, 5, 4.6, 7.3, 4.6)
          ..cubicTo(9.2, 4.6, 10.9, 5.6, 12, 7.3)
          ..cubicTo(13.1, 5.6, 14.8, 4.6, 16.7, 4.6)
          ..cubicTo(19, 4.6, 21, 6.3, 21, 8.9)
          ..cubicTo(21, 11.6, 19.4, 15.2, 12, 20)
          ..close();
        canvas.drawPath(heart, solid);
        canvas.drawPath(heart, line);

      case Glyph.home:
        // A small hop, and the door opens.
        canvas.translate(0, -1.5 * b);
        final house = Path()
          ..moveTo(4, 11)
          ..lineTo(12, 4.2)
          ..lineTo(20, 11)
          ..lineTo(20, 18.4)
          ..quadraticBezierTo(20, 20, 18.4, 20)
          ..lineTo(5.6, 20)
          ..quadraticBezierTo(4, 20, 4, 18.4)
          ..close();
        canvas.drawPath(house, solid);
        canvas.drawPath(house, line);
        final door = 5.2 * _iv(t, 0.15, 0.85);
        detail(
          Path()
            ..moveTo(10, 20)
            ..lineTo(10, 20 - door)
            ..lineTo(14, 20 - door)
            ..lineTo(14, 20),
        );

      case Glyph.gear:
        // A quarter turn into place.
        canvas.translate(12, 12);
        canvas.rotate(-(math.pi / 2) * (1 - _iv(t, 0, 1)));
        for (var k = 0; k < 8; k++) {
          final a = k * math.pi / 4;
          canvas.drawLine(
            Offset(6.4 * math.cos(a), 6.4 * math.sin(a)),
            Offset(8.8 * math.cos(a), 8.8 * math.sin(a)),
            line..strokeWidth = 2.6,
          );
        }
        line.strokeWidth = _w;
        canvas.drawCircle(Offset.zero, 6.2, solid);
        canvas.drawCircle(Offset.zero, 6.2, line);
        detail(
          Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: 2.5)),
        );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.t != t ||
      old.fill != fill ||
      old.color != color ||
      old.glyph != glyph;
}

/// How a stock icon moves when its button is pressed.
enum IconMotion {
  /// Shakes side to side, like a phone ringing.
  ring,

  /// Hops up and lands.
  hop,

  /// Darts the way it points (up and to the right) and comes back.
  nudge,
}

/// A stock icon that moves once when the [Pressable] around it is pressed,
/// or as the screen arrives. For icons the kit has not drawn itself.
class LiveIcon extends StatefulWidget {
  const LiveIcon(
    this.icon, {
    super.key,
    this.motion = IconMotion.hop,
    this.size = 24,
    this.color,
    this.arrive,
  });

  final IconData icon;
  final IconMotion motion;
  final double size;
  final Color? color;
  final int? arrive;

  @override
  State<LiveIcon> createState() => _LiveIconState();
}

class _LiveIconState extends State<LiveIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
    value: 1,
  );
  int? _presses;
  bool _arrived = false;
  double _wait = 0;

  void _start({Duration delay = Duration.zero}) {
    if (reduceMotionOf(context)) return;
    const run = Duration(milliseconds: 560);
    final total = delay + run;
    _wait = delay.inMicroseconds / total.inMicroseconds;
    _c
      ..duration = total
      ..forward(from: 0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final presses = PressSignal.maybeOf(context);
    if (_presses != null && presses != _presses) _start();
    _presses = presses ?? 0;
    if (!_arrived) {
      _arrived = true;
      final turn = widget.arrive;
      if (turn != null) {
        _start(delay: Duration(milliseconds: 240 + 90 * turn.clamp(0, 8)));
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final icon = Icon(widget.icon, size: widget.size, color: widget.color);
    return AnimatedBuilder(
      animation: _c,
      child: icon,
      builder: (context, child) {
        final t = ((_c.value - _wait) / (1 - _wait)).clamp(0.0, 1.0);
        final fade = 1 - t;
        final b = math.sin(math.pi * t);
        return switch (widget.motion) {
          IconMotion.ring => Transform.rotate(
            angle: math.sin(t * math.pi * 5) * 0.32 * fade,
            child: child,
          ),
          IconMotion.hop => Transform.translate(
            offset: Offset(0, -widget.size * 0.2 * b),
            child: child,
          ),
          IconMotion.nudge => Transform.translate(
            offset: Offset(widget.size * 0.16 * b, -widget.size * 0.16 * b),
            child: child,
          ),
        };
      },
    );
  }
}

/// Stock icons that the kit has drawn itself, and whether the stock one is
/// the solid version.
final Map<IconData, (Glyph, bool)> _drawn = {
  CupertinoIcons.briefcase: (Glyph.briefcase, false),
  CupertinoIcons.briefcase_fill: (Glyph.briefcase, true),
  CupertinoIcons.doc_text: (Glyph.paperwork, false),
  CupertinoIcons.doc_text_fill: (Glyph.paperwork, true),
  CupertinoIcons.doc_plaintext: (Glyph.paperwork, false),
  CupertinoIcons.doc: (Glyph.paperwork, false),
  CupertinoIcons.doc_fill: (Glyph.paperwork, true),
  CupertinoIcons.doc_richtext: (Glyph.report, false),
  CupertinoIcons.doc_checkmark: (Glyph.report, false),
  CupertinoIcons.doc_checkmark_fill: (Glyph.report, true),
  CupertinoIcons.person: (Glyph.person, false),
  CupertinoIcons.person_fill: (Glyph.person, true),
  CupertinoIcons.person_crop_circle: (Glyph.person, false),
  CupertinoIcons.person_crop_circle_fill: (Glyph.person, true),
  CupertinoIcons.person_2: (Glyph.people, false),
  CupertinoIcons.person_2_fill: (Glyph.people, true),
  CupertinoIcons.camera: (Glyph.camera, false),
  CupertinoIcons.camera_fill: (Glyph.camera, true),
  CupertinoIcons.mic: (Glyph.mic, false),
  CupertinoIcons.mic_fill: (Glyph.mic, true),
  CupertinoIcons.list_number: (Glyph.steps, false),
  CupertinoIcons.add: (Glyph.plus, false),
  CupertinoIcons.photo_on_rectangle: (Glyph.photos, false),
  CupertinoIcons.photo_fill_on_rectangle_fill: (Glyph.photos, true),
  CupertinoIcons.signature: (Glyph.signature, false),
  CupertinoIcons.paperplane: (Glyph.send, false),
  CupertinoIcons.paperplane_fill: (Glyph.send, true),
  CupertinoIcons.trash: (Glyph.trash, false),
  CupertinoIcons.trash_fill: (Glyph.trash, true),
  CupertinoIcons.pencil: (Glyph.pencil, false),
  CupertinoIcons.calendar: (Glyph.calendar, false),
  CupertinoIcons.clock: (Glyph.clock, false),
  CupertinoIcons.clock_fill: (Glyph.clock, true),
  CupertinoIcons.lock: (Glyph.lock, false),
  CupertinoIcons.lock_fill: (Glyph.lock, true),
  CupertinoIcons.search: (Glyph.search, false),
  CupertinoIcons.creditcard: (Glyph.card, false),
  CupertinoIcons.creditcard_fill: (Glyph.card, true),
  CupertinoIcons.tag: (Glyph.tag, false),
  CupertinoIcons.tag_fill: (Glyph.tag, true),
  CupertinoIcons.envelope: (Glyph.envelope, false),
  CupertinoIcons.envelope_fill: (Glyph.envelope, true),
  CupertinoIcons.location_solid: (Glyph.pin, true),
  CupertinoIcons.map_pin: (Glyph.pin, false),
  CupertinoIcons.sparkles: (Glyph.sparkles, false),
  CupertinoIcons.checkmark_seal: (Glyph.seal, false),
  CupertinoIcons.checkmark_seal_fill: (Glyph.seal, true),
};

/// The drawn icon that stands in for a stock one, if the kit has one.
Glyph? glyphFor(IconData? icon) => _drawn[icon]?.$1;

/// Use in place of [Icon] everywhere. Where the kit has drawn the icon
/// itself it shows that one, which moves when its button is pressed;
/// otherwise it is the plain stock icon.
class MotionIcon extends StatelessWidget {
  const MotionIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.semanticLabel,
    this.arrive,
  });

  final IconData? icon;
  final double? size;
  final Color? color;
  final String? semanticLabel;

  /// Play once as the screen opens (drawn icons only).
  final int? arrive;

  @override
  Widget build(BuildContext context) {
    final drawn = _drawn[icon];
    if (drawn == null) {
      return Icon(icon, size: size, color: color, semanticLabel: semanticLabel);
    }
    final theme = IconTheme.of(context);
    final tint = color ?? theme.color ?? const Color(0xFF09090B);
    final opacity = theme.opacity ?? 1;
    // Drawn icons fill their box edge to edge; stock ones sit a little
    // inside theirs, so match the look, not the number.
    final box = size ?? theme.size ?? 24;
    final glyph = LiveGlyph(
      drawn.$1,
      size: box,
      color: opacity < 1 ? tint.withValues(alpha: tint.a * opacity) : tint,
      selected: drawn.$2,
      arrive: arrive,
    );
    return Semantics(
      label: semanticLabel,
      child: ExcludeSemantics(child: glyph),
    );
  }
}
