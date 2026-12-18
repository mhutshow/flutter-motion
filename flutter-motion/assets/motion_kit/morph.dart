import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import 'live_glyph.dart';
import 'motion.dart';
import 'motion_colors.dart';

/// The two-state icons [MorphIcon] can draw.
enum Morph { playPause, menuClose, plusClose, arrowCheck }

/// An icon that turns into its opposite instead of being swapped: play
/// becomes pause, a menu becomes a cross, a plus turns into a cross, an
/// arrow settles into a tick. Set [toggled] and it moves there.
class MorphIcon extends StatelessWidget {
  const MorphIcon(
    this.morph, {
    super.key,
    required this.toggled,
    this.size = 24,
    this.color,
  });

  final Morph morph;
  final bool toggled;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final color =
        this.color ??
        IconTheme.of(context).color ??
        DefaultTextStyle.of(context).style.color ??
        context.mc.foreground;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: toggled ? 1 : 0),
      duration: reduceMotionOf(context) ? Duration.zero : MotionTokens.normal,
      curve: Curves.easeInOutCubic,
      builder: (context, t, _) => CustomPaint(
        size: Size.square(size),
        painter: _MorphPainter(morph, t, color),
      ),
    );
  }
}

class _MorphPainter extends CustomPainter {
  _MorphPainter(this.morph, this.t, this.color);
  final Morph morph;
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final fill = Paint()..color = color;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.1
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Offset p(double x, double y) => Offset(x * s, y * s);
    Offset mix(Offset a, Offset b) => Offset.lerp(a, b, t)!;

    switch (morph) {
      case Morph.playPause:
        // A triangle split down the middle; each half becomes a bar.
        void half(List<Offset> play, List<Offset> pause) {
          final path = Path()
            ..addPolygon([
              for (var i = 0; i < 4; i++) mix(play[i], pause[i]),
            ], true);
          canvas.drawPath(path, fill);
          canvas.drawPath(
            path,
            Paint()
              ..color = color
              ..style = PaintingStyle.stroke
              ..strokeWidth = s * 0.06
              ..strokeJoin = StrokeJoin.round,
          );
        }
        half(
          [p(.30, .20), p(.54, .35), p(.54, .65), p(.30, .80)],
          [p(.27, .22), p(.42, .22), p(.42, .78), p(.27, .78)],
        );
        half(
          [p(.54, .35), p(.78, .50), p(.78, .50), p(.54, .65)],
          [p(.58, .22), p(.73, .22), p(.73, .78), p(.58, .78)],
        );
      case Morph.menuClose:
        canvas.drawLine(
          mix(p(.2, .3), p(.26, .26)),
          mix(p(.8, .3), p(.74, .74)),
          line,
        );
        canvas.drawLine(
          p(.2, .5),
          p(.8, .5),
          line..color = color.withValues(alpha: color.a * (1 - t)),
        );
        line.color = color;
        canvas.drawLine(
          mix(p(.2, .7), p(.26, .74)),
          mix(p(.8, .7), p(.74, .26)),
          line,
        );
      case Morph.plusClose:
        canvas
          ..save()
          ..translate(s / 2, s / 2)
          ..rotate(t * math.pi * 0.75)
          ..drawLine(Offset(-s * .3, 0), Offset(s * .3, 0), line)
          ..drawLine(Offset(0, -s * .3), Offset(0, s * .3), line)
          ..restore();
      case Morph.arrowCheck:
        // Shaft and head of a right arrow fold into the two strokes of a tick.
        final elbow = mix(p(.8, .5), p(.42, .7));
        canvas.drawLine(mix(p(.2, .5), p(.2, .5)), elbow, line);
        canvas.drawLine(elbow, mix(p(.56, .26), p(.82, .28)), line);
        canvas.drawLine(
          elbow,
          mix(p(.56, .74), p(.42, .7)),
          line..color = color.withValues(alpha: color.a * (1 - t)),
        );
    }
  }

  @override
  bool shouldRepaint(_MorphPainter old) =>
      old.t != t || old.color != color || old.morph != morph;
}

/// A heart that answers. Liking it pops the heart, opens a ring and throws
/// a few sparks, once. Un-liking just empties it. Put a count beside it
/// with `PopOnChange`.
class LikeButton extends StatefulWidget {
  const LikeButton({
    super.key,
    required this.liked,
    required this.onChanged,
    this.size = 26,
    this.color = const Color(0xFFF43F5E),
    this.idleColor,
  });

  final bool liked;
  final ValueChanged<bool> onChanged;
  final double size;

  /// Colour when liked.
  final Color color;
  final Color? idleColor;

  @override
  State<LikeButton> createState() => _LikeButtonState();
}

class _LikeButtonState extends State<LikeButton>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  );

  @override
  void didUpdateWidget(LikeButton old) {
    super.didUpdateWidget(old);
    if (widget.liked && !old.liked && !reduceMotionOf(context)) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return Semantics(
      button: true,
      toggled: widget.liked,
      label: 'Like',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          widget.liked ? Haptics.selection() : Haptics.light();
          widget.onChanged(!widget.liked);
        },
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, child) {
              final t = _c.value;
              // Dip, then overshoot back.
              final scale = _c.isAnimating
                  ? (t < 0.2
                        ? 1 - 0.3 * (t / 0.2)
                        : 0.7 +
                              0.3 *
                                  Curves.elasticOut.transform(
                                    ((t - 0.2) / 0.8).clamp(0.0, 1.0),
                                  ))
                  : 1.0;
              return CustomPaint(
                painter: _c.isAnimating ? _BurstPainter(t, widget.color) : null,
                child: Transform.scale(scale: scale, child: child),
              );
            },
            child: LiveGlyph(
              Glyph.heart,
              size: s,
              selected: widget.liked,
              playOnPress: false,
              color: widget.liked
                  ? widget.color
                  : widget.idleColor ?? context.mc.mutedForeground,
            ),
          ),
        ),
      ),
    );
  }
}

class _BurstPainter extends CustomPainter {
  _BurstPainter(this.t, this.color);
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final r = size.width / 2;
    final out = Curves.easeOutCubic.transform(t);
    // The ring thins as it opens.
    final ring = Paint()
      ..color = color.withValues(alpha: (1 - t) * 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.5 * (1 - out);
    if (ring.strokeWidth > 0.2) canvas.drawCircle(centre, r * 1.5 * out, ring);
    // Sparks.
    final spark = Paint()
      ..color = color.withValues(alpha: (1 - t).clamp(0.0, 1.0))
      ..strokeWidth = r * 0.16
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 7; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / 7;
      final dir = Offset(math.cos(a), math.sin(a));
      final from = lerpDouble(r * 0.9, r * 1.9, out)!;
      final len = r * 0.34 * (1 - t);
      canvas.drawLine(centre + dir * from, centre + dir * (from + len), spark);
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.t != t;
}

/// A switch whose thumb stretches as it crosses, like a drop being pulled.
class LiveSwitch extends StatelessWidget {
  const LiveSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final Color? activeColor;

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final on = activeColor ?? c.primary;
    const w = 52.0, h = 32.0, pad = 3.0, thumb = h - pad * 2;
    return Semantics(
      toggled: value,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null
            ? null
            : () {
                Haptics.light();
                onChanged!(!value);
              },
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: value ? 1 : 0),
          duration: reduceMotionOf(context)
              ? Duration.zero
              : MotionTokens.normal,
          curve: Curves.easeInOutCubic,
          builder: (context, t, _) {
            // Widest in the middle of the trip.
            final stretch = math.sin(t * math.pi) * 8;
            final left = pad + (w - pad * 2 - thumb) * t - stretch * t;
            return Opacity(
              opacity: onChanged == null ? 0.5 : 1,
              child: Container(
                width: w,
                height: h,
                decoration: BoxDecoration(
                  color: Color.lerp(
                    c.foreground.withValues(alpha: 0.16),
                    on,
                    t,
                  ),
                  borderRadius: BorderRadius.circular(h / 2),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      left: left,
                      top: pad,
                      child: Container(
                        width: thumb + stretch,
                        height: thumb,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(thumb / 2),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x33000000),
                              blurRadius: 4,
                              offset: Offset(0, 1.5),
                            ),
                          ],
                        ),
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

/// A card with two faces that turns over in depth when [flipped] changes.
/// Give both faces the same size.
class FlipCard extends StatelessWidget {
  const FlipCard({
    super.key,
    required this.front,
    required this.back,
    required this.flipped,
    this.axis = Axis.horizontal,
  });

  final Widget front;
  final Widget back;
  final bool flipped;

  /// Horizontal turns it like a page; vertical tips it like a calendar.
  final Axis axis;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: flipped ? 1 : 0),
      duration: reduceMotionOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 560),
      curve: Curves.easeInOutCubic,
      builder: (context, t, _) {
        final angle = t * math.pi;
        final showBack = t > 0.5;
        final m = Matrix4.identity()..setEntry(3, 2, 0.0012);
        final turn = showBack ? angle - math.pi : angle;
        axis == Axis.horizontal ? m.rotateY(turn) : m.rotateX(turn);
        // It lifts off the page a little mid-turn.
        final lift = 1 - 0.06 * math.sin(angle);
        return Transform(
          alignment: Alignment.center,
          transform: m,
          child: Transform.scale(
            scale: lift,
            child: IndexedStack(
              index: showBack ? 1 : 0,
              children: [front, back],
            ),
          ),
        );
      },
    );
  }
}

/// A band of light that crosses its child once, when it arrives or when
/// [play] changes. For the one thing on a screen that should catch the eye
/// (a card, a new badge). It never repeats on its own.
class Sheen extends StatefulWidget {
  const Sheen({
    super.key,
    required this.child,
    this.play,
    this.borderRadius = BorderRadius.zero,
    this.delay = const Duration(milliseconds: 350),
  });

  final Widget child;
  final Object? play;
  final BorderRadius borderRadius;
  final Duration delay;

  @override
  State<Sheen> createState() => _SheenState();
}

class _SheenState extends State<Sheen> with SingleTickerProviderStateMixin {
  static const _sweep = Duration(milliseconds: 900);
  late final _c = AnimationController(
    vsync: this,
    duration: widget.delay + _sweep,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.status == AnimationStatus.dismissed && !reduceMotionOf(context)) {
      _c.forward();
    }
  }

  @override
  void didUpdateWidget(Sheen old) {
    super.didUpdateWidget(old);
    if (old.play != widget.play && !reduceMotionOf(context)) {
      _c.forward(
        from: widget.delay.inMicroseconds / _c.duration!.inMicroseconds,
      );
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final start = widget.delay.inMicroseconds / _c.duration!.inMicroseconds;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = ((_c.value - start) / (1 - start)).clamp(0.0, 1.0);
        final x = lerpDouble(-1.6, 1.6, Curves.easeInOut.transform(t))!;
        // Always a Stack, so the child keeps its state when the light ends.
        return Stack(
          fit: StackFit.passthrough,
          children: [
            child!,
            if (t > 0 && t < 1)
              Positioned.fill(
                child: IgnorePointer(
                  child: ClipRRect(
                    borderRadius: widget.borderRadius,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment(x - 0.5, -0.4),
                          end: Alignment(x + 0.5, 0.4),
                          colors: const [
                            Color(0x00FFFFFF),
                            Color(0x38FFFFFF),
                            Color(0x00FFFFFF),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
      child: widget.child,
    );
  }
}
