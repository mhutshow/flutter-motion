import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'motion.dart';
import 'motion_colors.dart';

/// Rubber stamp for the moments that matter: APPROVED, PAID, DECLINED.
/// Tilted a few degrees, mono caps in a ruled box. With [animate] it drops
/// in (scale 1.6 → 1 with a slight overshoot) and knocks once.
class Stamp extends StatefulWidget {
  const Stamp({
    super.key,
    required this.label,
    this.tone = StampTone.positive,
    this.animate = false,
    this.size = 15,
    this.caption,
  });

  final String label;
  final StampTone tone;
  final bool animate;
  final double size;

  /// Small line under the word (date, who signed).
  final String? caption;

  @override
  State<Stamp> createState() => _StampState();
}

enum StampTone { positive, negative, neutral }

class _StampState extends State<Stamp> with SingleTickerProviderStateMixin {
  // A short wait is folded into the run (the first quarter does nothing),
  // so there are no loose timers to outlive the widget or a test.
  static const _wait = 0.24;

  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
    value: widget.animate ? 0 : 1,
  );
  bool _knocked = false;

  double get _v => ((_c.value - _wait) / (1 - _wait)).clamp(0.0, 1.0);

  @override
  void initState() {
    super.initState();
    if (widget.animate) {
      _c
        ..addListener(() {
          // The knock, as the stamp meets the page.
          if (!_knocked && _v >= 0.6) {
            _knocked = true;
            Haptics.rigid();
          }
        })
        ..forward();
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
    final color = switch (widget.tone) {
      StampTone.positive => c.success,
      StampTone.negative => c.destructive,
      StampTone.neutral => c.foreground,
    };
    final stamp = Transform.rotate(
      angle: -4 * math.pi / 180,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: widget.size * 0.7,
          vertical: widget.size * 0.28,
        ),
        decoration: BoxDecoration(
          border: Border.all(color: color, width: widget.size / 7.5),
          borderRadius: BorderRadius.circular(widget.size * 0.3),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.label.toUpperCase(),
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: widget.size,
                color: color,
                fontWeight: FontWeight.w700,
              ).copyWith(letterSpacing: widget.size * 0.14, height: 1.1),
            ),
            if (widget.caption != null)
              Text(
                widget.caption!,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: widget.size * 0.55,
                  color: color,
                ),
              ),
          ],
        ),
      ),
    );
    if (!widget.animate) return stamp;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = Curves.easeOutBack.transform(_v);
        return Opacity(
          opacity: _v,
          child: Transform.scale(scale: 1.6 - 0.6 * t, child: child),
        );
      },
      child: stamp,
    );
  }
}
