import 'package:flutter/material.dart';

import 'motion.dart';

/// Text whose characters roll up into place when they change, like the
/// iOS timer and stopwatch. Meant for monospaced clocks ("01:24").
class RollingText extends StatelessWidget {
  const RollingText(this.text, {super.key, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) return Text(text, style: style);
    final chars = text.split('');
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Keyed from the right so the seconds keep their slot when the
          // text grows (9:59 -> 10:00).
          for (var i = 0; i < chars.length; i++)
            KeyedSubtree(
              key: ValueKey(chars.length - i),
              child: ClipRect(
                child: AnimatedSwitcher(
                  duration: MotionTokens.normal,
                  switchInCurve: MotionTokens.curve,
                  switchOutCurve: Curves.easeIn,
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.center,
                    children: [...previous, ?current],
                  ),
                  transitionBuilder: (child, a) {
                    final incoming = child.key == ValueKey(chars[i]);
                    return SlideTransition(
                      position: Tween(
                        begin: Offset(0, incoming ? 0.7 : -0.7),
                        end: Offset.zero,
                      ).animate(a),
                      child: FadeTransition(opacity: a, child: child),
                    );
                  },
                  child: Text(chars[i], key: ValueKey(chars[i]), style: style),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Small dot that breathes while something is live (timer running,
/// recording). Static when the system asks for reduced motion.
class PulseDot extends StatefulWidget {
  const PulseDot({super.key, required this.color, this.size = 8});

  final Color color;
  final double size;

  @override
  State<PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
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
    return SizedBox(
      width: s * 2.2,
      height: s * 2.2,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = Curves.easeOut.transform(_c.value);
          return Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: s + s * 1.2 * t,
                height: s + s * 1.2 * t,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color.withValues(alpha: 0.35 * (1 - t)),
                ),
              ),
              Container(
                width: s,
                height: s,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
