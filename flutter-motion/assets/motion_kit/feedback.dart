import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'motion.dart';
import 'motion_colors.dart';

/// Shakes its child once, like a head saying no, whenever [trigger] changes.
/// For a wrong code, a missing field, an action that can't happen.
class Shake extends StatefulWidget {
  const Shake({super.key, required this.trigger, required this.child});

  /// Change this value (a counter works) to shake again.
  final Object? trigger;
  final Widget child;

  @override
  State<Shake> createState() => _ShakeState();
}

class _ShakeState extends State<Shake> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  @override
  void didUpdateWidget(Shake old) {
    super.didUpdateWidget(old);
    if (widget.trigger != old.trigger) {
      Haptics.warning();
      if (!reduceMotionOf(context)) _c.forward(from: 0);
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
    child: widget.child,
    builder: (_, child) {
      final t = _c.value;
      // Three swings that die away, ending exactly at rest.
      final dx = math.sin(t * math.pi * 6) * 9 * (1 - t);
      return Transform.translate(offset: Offset(dx, 0), child: child);
    },
  );
}

/// A section that opens and closes smoothly, with a chevron that turns.
class ExpandSection extends StatefulWidget {
  const ExpandSection({
    super.key,
    required this.title,
    required this.child,
    this.initiallyOpen = false,
  });

  final Widget title;
  final Widget child;
  final bool initiallyOpen;

  @override
  State<ExpandSection> createState() => _ExpandSectionState();
}

class _ExpandSectionState extends State<ExpandSection>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: MotionTokens.normal,
    value: widget.initiallyOpen ? 1 : 0,
  );
  late bool _open = widget.initiallyOpen;

  void _toggle() {
    setState(() => _open = !_open);
    Haptics.selection();
    final target = _open ? 1.0 : 0.0;
    if (reduceMotionOf(context)) {
      _c.value = target;
    } else {
      _c.animateTo(target, curve: MotionTokens.curve);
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Pressable(
          onTap: _toggle,
          scale: 0.99,
          child: Semantics(
            button: true,
            expanded: _open,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Expanded(child: widget.title),
                  RotationTransition(
                    turns: Tween(begin: 0.0, end: 0.5).animate(_c),
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: c.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedBuilder(
          animation: _c,
          child: widget.child,
          // Closed means not built, so nothing inside keeps running.
          builder: (_, child) => _c.value == 0
              ? const SizedBox(width: double.infinity)
              : ClipRect(
                  child: Align(
                    alignment: Alignment.topCenter,
                    heightFactor: _c.value,
                    child: Opacity(opacity: _c.value, child: child),
                  ),
                ),
        ),
      ],
    );
  }
}

/// A grey placeholder with a slow sheen, shown while real content loads.
/// It loops, so keep it in the tree only while loading; swap in the content
/// (with [SwapIn] or a fade) as soon as it is there.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.width, this.height = 14, this.radius = 8});

  final double? width;
  final double height;
  final double radius;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!reduceMotionOf(context)) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final base = c.foreground.withValues(alpha: 0.07);
    final sheen = c.foreground.withValues(alpha: 0.13);
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) => Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment(-1.6 + 3.2 * _c.value, 0),
              end: Alignment(-0.6 + 3.2 * _c.value, 0),
              colors: [base, sheen, base],
            ),
          ),
        ),
      ),
    );
  }
}
