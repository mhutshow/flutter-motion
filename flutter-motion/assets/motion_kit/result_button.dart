import 'package:flutter/material.dart';

import 'motion.dart';
import 'motion_colors.dart';

/// A button that becomes its own result. Tap runs [onPressed]; when it
/// returns a non-null string ("Sent to Jamie", "Saved", "Paid") the button
/// itself shows a green tick and those words. No pop-up, no new screen.
/// Returning null (the person backed out) leaves the button as it was.
class ResultButton extends StatefulWidget {
  const ResultButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 54,
    this.quiet = false,
    this.initialDone,
  });

  final String label;
  final Widget? icon;
  final double height;

  /// A secondary look (outlined, no fill) for when another button on the
  /// screen is the main one.
  final bool quiet;

  /// Start already done, e.g. when reopening something that was sent before.
  final String? initialDone;
  final Future<String?> Function() onPressed;

  @override
  State<ResultButton> createState() => _ResultButtonState();
}

class _ResultButtonState extends State<ResultButton> {
  late String? _done = widget.initialDone;
  bool _busy = false;

  Future<void> _tap() async {
    if (_busy) return;
    setState(() => _busy = true);
    Haptics.light();
    String? result;
    try {
      result = await widget.onPressed();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (result == null || !mounted) return;
    Haptics.success();
    setState(() => _done = result);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final reduce = reduceMotionOf(context);
    final done = _done;
    final fg = widget.quiet ? c.foreground : c.onPrimary;
    return Semantics(
      button: true,
      label: done ?? widget.label,
      excludeSemantics: true,
      child: Pressable(
        onTap: _tap,
        child: Container(
          height: widget.height,
          alignment: Alignment.center,
          decoration: ShapeDecoration(
            color: widget.quiet ? c.background : c.primary,
            shape: StadiumBorder(
              side: widget.quiet
                  ? BorderSide(color: c.border)
                  : BorderSide.none,
            ),
          ),
          child: AnimatedSwitcher(
            duration: reduce
                ? Duration.zero
                : const Duration(milliseconds: 320),
            switchInCurve: MotionTokens.curve,
            transitionBuilder: (child, a) => FadeTransition(
              opacity: a,
              child: SlideTransition(
                position: Tween(
                  begin: const Offset(0, 0.35),
                  end: Offset.zero,
                ).animate(a),
                child: child,
              ),
            ),
            child: Row(
              key: ValueKey(done != null),
              mainAxisSize: MainAxisSize.min,
              children: [
                if (done != null) ...[
                  _DoneDot(
                    color: c.success,
                    tick: widget.quiet ? c.background : c.primary,
                  ),
                  const SizedBox(width: 9),
                ] else if (widget.icon != null) ...[
                  IconTheme(
                    data: IconThemeData(color: fg, size: 20),
                    child: widget.icon!,
                  ),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    done ?? widget.label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: fg,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DoneDot extends StatelessWidget {
  const _DoneDot({required this.color, required this.tick});
  final Color color;
  final Color tick;

  @override
  Widget build(BuildContext context) {
    final dot = Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Icon(Icons.check_rounded, size: 14, color: tick),
    );
    if (reduceMotionOf(context)) return dot;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.4, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: MotionTokens.spring,
      builder: (_, v, child) => Transform.scale(scale: v, child: child),
      child: dot,
    );
  }
}
