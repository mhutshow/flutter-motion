import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'live_glyph.dart';
import 'motion.dart';
import 'motion_colors.dart';

/// One choice inside a [BloomFab].
class BloomAction {
  const BloomAction({
    required this.label,
    required this.onTap,
    this.glyph,
    this.icon,
  }) : assert(glyph != null || icon != null);

  final String label;
  final VoidCallback onTap;
  final Glyph? glyph;
  final IconData? icon;
}

/// A round action button that blooms. Tap it and a soft glow opens out from
/// the button, the screen behind dims, the plus turns to a cross, and the
/// actions rise out of it one after another. Tap a choice, the dim, or the
/// button again and it folds back in.
///
/// With a single obvious action, pass [onTap] and no [actions]: the button
/// then just presses, with a quick bloom ring as its answer.
class BloomFab extends StatefulWidget {
  const BloomFab({
    super.key,
    this.actions = const [],
    this.onTap,
    this.size = 60,
    this.semanticLabel = 'Add',
  });

  final List<BloomAction> actions;
  final VoidCallback? onTap;
  final double size;
  final String semanticLabel;

  @override
  State<BloomFab> createState() => _BloomFabState();
}

class _BloomFabState extends State<BloomFab>
    with SingleTickerProviderStateMixin {
  final _link = LayerLink();
  final _portal = OverlayPortalController();
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
    reverseDuration: const Duration(milliseconds: 260),
  );

  bool get _open => _portal.isShowing;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (widget.actions.isEmpty) {
      Haptics.light();
      // One ring of bloom as the answer, then do the thing.
      if (!reduceMotionOf(context)) {
        _portal.show();
        await _c.forward(from: 0);
        _c.value = 0;
        if (mounted) _portal.hide();
      }
      widget.onTap?.call();
      return;
    }
    if (_open) return _close();
    Haptics.medium();
    _portal.show();
    if (reduceMotionOf(context)) {
      _c.value = 1;
    } else {
      await _c.forward(from: 0);
    }
  }

  Future<void> _close() async {
    if (!_open) return;
    if (reduceMotionOf(context)) {
      _c.value = 0;
    } else {
      await _c.reverse();
    }
    if (mounted) _portal.hide();
  }

  Future<void> _pick(BloomAction a) async {
    Haptics.light();
    await _close();
    a.onTap();
  }

  Widget _button(MotionColors c, double t) => Container(
    width: widget.size,
    height: widget.size,
    decoration: BoxDecoration(
      color: c.primary,
      shape: BoxShape.circle,
      boxShadow: [
        BoxShadow(
          color: c.foreground.withValues(alpha: 0.26),
          blurRadius: 26,
          offset: const Offset(0, 10),
        ),
      ],
    ),
    child: Center(
      // Plus turns into a cross as it opens.
      child: Transform.rotate(
        angle: widget.actions.isEmpty ? 0 : t * math.pi / 4,
        child: LiveGlyph(
          Glyph.plus,
          size: widget.size * 0.42,
          color: c.onPrimary,
          playOnPress: widget.actions.isEmpty,
        ),
      ),
    ),
  );

  Widget _overlay(BuildContext context) {
    final c = context.mc;
    final ringOnly = widget.actions.isEmpty;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = Curves.easeOutCubic.transform(_c.value);
        return Stack(
          children: [
            if (!ringOnly)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _close,
                  child: ColoredBox(
                    color: c.background.withValues(alpha: 0.86 * t),
                  ),
                ),
              ),
            // The bloom: a glow that opens out from the button.
            CompositedTransformFollower(
              link: _link,
              targetAnchor: Alignment.center,
              followerAnchor: Alignment.center,
              child: IgnorePointer(
                child: CustomPaint(
                  size: Size.square(widget.size * (ringOnly ? 3 : 9)),
                  painter: _BloomPainter(
                    t: t,
                    color: c.primary,
                    ring: ringOnly,
                  ),
                ),
              ),
            ),
            if (!ringOnly) ...[
              CompositedTransformFollower(
                link: _link,
                targetAnchor: Alignment.topRight,
                followerAnchor: Alignment.bottomRight,
                offset: const Offset(0, -14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final (i, a) in widget.actions.indexed)
                      _BloomRow(
                        action: a,
                        // The nearest action leaves first.
                        t: _slice(
                          _c.value,
                          widget.actions.length - 1 - i,
                          widget.actions.length,
                        ),
                        buttonSize: widget.size,
                        onTap: () => _pick(a),
                      ),
                  ],
                ),
              ),
              CompositedTransformFollower(
                link: _link,
                child: Semantics(
                  button: true,
                  label: 'Close',
                  child: GestureDetector(onTap: _close, child: _button(c, t)),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  /// Each action gets its own overlapping part of the run.
  static double _slice(double v, int order, int count) {
    final start = 0.12 + 0.5 * order / math.max(1, count);
    return Curves.easeOutBack.transform(((v - start) / 0.45).clamp(0.0, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    return OverlayPortal(
      controller: _portal,
      overlayChildBuilder: _overlay,
      child: CompositedTransformTarget(
        link: _link,
        child: Pressable(
          onTap: _toggle,
          scale: 0.9,
          semanticLabel: widget.semanticLabel,
          child: _button(c, 0),
        ),
      ),
    );
  }
}

class _BloomRow extends StatelessWidget {
  const _BloomRow({
    required this.action,
    required this.t,
    required this.buttonSize,
    required this.onTap,
  });

  final BloomAction action;
  final double t;
  final double buttonSize;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final small = buttonSize * 0.8;
    return Opacity(
      opacity: t.clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(0, 18 * (1 - t)),
        child: Transform.scale(
          scale: 0.7 + 0.3 * t,
          alignment: Alignment.centerRight,
          child: Padding(
            padding: EdgeInsets.only(
              bottom: 12,
              right: (buttonSize - small) / 2,
            ),
            child: Pressable(
              onTap: onTap,
              semanticLabel: action.label,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // A chip, so the label reads over whatever is behind.
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: c.background,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: c.foreground.withValues(alpha: 0.08),
                          blurRadius: 12,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Text(
                      action.label,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: c.foreground,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: small,
                    height: small,
                    decoration: BoxDecoration(
                      color: c.background,
                      shape: BoxShape.circle,
                      border: Border.all(color: c.border),
                      boxShadow: [
                        BoxShadow(
                          color: c.foreground.withValues(alpha: 0.10),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Center(
                      child: action.glyph != null
                          ? LiveGlyph(
                              action.glyph!,
                              size: 21,
                              color: c.foreground,
                            )
                          : Icon(action.icon, size: 21, color: c.foreground),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BloomPainter extends CustomPainter {
  _BloomPainter({required this.t, required this.color, required this.ring});

  final double t;
  final Color color;
  final bool ring;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final max = size.shortestSide / 2;
    if (ring) {
      // A single ring that opens and fades: the answer to a plain press.
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 * (1 - t) + 0.5
        ..color = color.withValues(alpha: 0.35 * (1 - t));
      canvas.drawCircle(center, max * (0.34 + 0.66 * t), paint);
      return;
    }
    final r = max * t;
    if (r <= 0) return;
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          color.withValues(alpha: 0.20 * t),
          color.withValues(alpha: 0.07 * t),
          color.withValues(alpha: 0),
        ],
        stops: const [0, 0.55, 1],
      ).createShader(Rect.fromCircle(center: center, radius: r));
    canvas.drawCircle(center, r, paint);
  }

  @override
  bool shouldRepaint(_BloomPainter old) => old.t != t || old.color != color;
}

/// Opens a screen by blooming it out of a point, usually the button that
/// was tapped, and folds it back into that point on the way out.
///
/// ```dart
/// Navigator.push(context, BloomRoute.from(buttonContext, (_) => NewOrder()));
/// ```
class BloomRoute<T> extends PageRouteBuilder<T> {
  BloomRoute({required WidgetBuilder builder, required this.origin})
    : super(
        transitionDuration: const Duration(milliseconds: 520),
        reverseTransitionDuration: const Duration(milliseconds: 340),
        pageBuilder: (context, _, _) => builder(context),
      );

  /// Blooms from the centre of the widget that owns [context].
  factory BloomRoute.from(BuildContext context, WidgetBuilder builder) {
    final box = context.findRenderObject() as RenderBox?;
    final origin = box?.localToGlobal(box.size.center(Offset.zero));
    return BloomRoute(builder: builder, origin: origin);
  }

  /// Where the bloom starts, in screen coordinates. Null means the centre.
  final Offset? origin;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // With reduce-motion on, a plain fade.
    if (reduceMotionOf(context)) {
      return FadeTransition(opacity: animation, child: child);
    }
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return AnimatedBuilder(
      animation: curved,
      builder: (context, _) =>
          ClipPath(clipper: _CircleReveal(curved.value, origin), child: child),
    );
  }
}

class _CircleReveal extends CustomClipper<Path> {
  _CircleReveal(this.t, this.origin);
  final double t;
  final Offset? origin;

  @override
  Path getClip(Size size) {
    final o = origin ?? size.center(Offset.zero);
    // Far enough to reach the furthest corner.
    final far = [
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ].map((c) => (c - o).distance).reduce(math.max);
    return Path()..addOval(Rect.fromCircle(center: o, radius: far * t));
  }

  @override
  bool shouldReclip(_CircleReveal old) => old.t != t || old.origin != origin;
}
