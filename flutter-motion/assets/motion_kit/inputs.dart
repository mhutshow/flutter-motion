import 'package:flutter/material.dart';

import 'feedback.dart';
import 'motion.dart';
import 'motion_colors.dart';

/// A headline that arrives word by word: each word fades in and rises, a
/// beat after the one before. Plays once. Use for the one line that sets
/// the tone of a screen (welcome, a result), not for body text.
class WordReveal extends StatefulWidget {
  const WordReveal(
    this.text, {
    super.key,
    required this.style,
    this.alignment = WrapAlignment.start,
    this.delay = Duration.zero,
    this.beat = const Duration(milliseconds: 70),
  });

  final String text;
  final TextStyle style;
  final WrapAlignment alignment;

  /// Wait before the first word (let the screen land first).
  final Duration delay;
  final Duration beat;

  @override
  State<WordReveal> createState() => _WordRevealState();
}

class _WordRevealState extends State<WordReveal>
    with SingleTickerProviderStateMixin {
  static const _rise = Duration(milliseconds: 480);
  late final List<String> _words = widget.text.split(' ');
  late final Duration _total =
      widget.delay + widget.beat * (_words.length - 1) + _rise;
  late final _c = AnimationController(vsync: this, duration: _total);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.status == AnimationStatus.dismissed) {
      reduceMotionOf(context) ? _c.value = 1 : _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = _total.inMicroseconds;
    final size = widget.style.fontSize ?? 16;
    return Semantics(
      label: widget.text,
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Wrap(
          alignment: widget.alignment,
          children: [
            for (var i = 0; i < _words.length; i++)
              () {
                final start =
                    (widget.delay + widget.beat * i).inMicroseconds / total;
                final t = MotionTokens.curve.transform(
                  ((_c.value - start) / (_rise.inMicroseconds / total)).clamp(
                    0.0,
                    1.0,
                  ),
                );
                return Opacity(
                  opacity: t,
                  child: Transform.translate(
                    offset: Offset(0, (1 - t) * size * 0.45),
                    child: Text(
                      i == _words.length - 1 ? _words[i] : '${_words[i]} ',
                      style: widget.style,
                    ),
                  ),
                );
              }(),
          ],
        ),
      ),
    );
  }
}

/// Minus, a number, plus. The number rolls up when it grows and down when
/// it shrinks, and the buttons dim at the limits.
class CountStepper extends StatefulWidget {
  const CountStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 99,
    this.height = 44,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int max;
  final double height;

  @override
  State<CountStepper> createState() => _CountStepperState();
}

class _CountStepperState extends State<CountStepper> {
  bool _up = true;

  @override
  void didUpdateWidget(CountStepper old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) _up = widget.value > old.value;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final h = widget.height;
    final reduce = reduceMotionOf(context);
    Widget button(IconData icon, int to, String label) {
      final ok = to >= widget.min && to <= widget.max;
      return Pressable(
        scale: 0.86,
        haptic: true,
        semanticLabel: label,
        onTap: ok ? () => widget.onChanged(to) : null,
        child: SizedBox(
          width: h,
          height: h,
          child: AnimatedOpacity(
            opacity: ok ? 1 : 0.28,
            duration: MotionTokens.fast,
            child: Icon(icon, size: 20, color: c.foreground),
          ),
        ),
      );
    }

    return Container(
      height: h,
      decoration: BoxDecoration(
        color: c.muted,
        borderRadius: BorderRadius.circular(h / 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(Icons.remove_rounded, widget.value - 1, 'Less'),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 28),
            child: ClipRect(
              child: AnimatedSwitcher(
                duration: reduce ? Duration.zero : MotionTokens.normal,
                switchInCurve: MotionTokens.curve,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, a) {
                  final incoming = child.key == ValueKey(widget.value);
                  final from = (incoming == _up) ? 0.9 : -0.9;
                  return SlideTransition(
                    position: Tween(
                      begin: Offset(0, from),
                      end: Offset.zero,
                    ).animate(a),
                    child: FadeTransition(opacity: a, child: child),
                  );
                },
                child: Text(
                  '${widget.value}',
                  key: ValueKey(widget.value),
                  textAlign: TextAlign.center,
                  style: DefaultTextStyle.of(context).style.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: c.foreground,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ),
          button(Icons.add_rounded, widget.value + 1, 'More'),
        ],
      ),
    );
  }
}

/// The dots of a passcode. Each one fills with a small pop as a digit goes
/// in, the row shakes when [error] changes, and turns green on [success].
class PinDots extends StatelessWidget {
  const PinDots({
    super.key,
    required this.length,
    required this.filled,
    this.error,
    this.success = false,
    this.size = 16,
  });

  final int length;
  final int filled;

  /// Change this (a count of wrong tries works) to shake the row.
  final Object? error;
  final bool success;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final reduce = reduceMotionOf(context);
    return Semantics(
      label: '$filled of $length digits entered',
      excludeSemantics: true,
      child: Shake(
        trigger: error,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < length; i++)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: size * 0.55),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: i < filled ? 1 : 0),
                  duration: reduce ? Duration.zero : MotionTokens.normal,
                  curve: i < filled ? Curves.easeOutBack : Curves.easeOut,
                  builder: (context, t, _) => Transform.scale(
                    scale: 0.8 + 0.2 * t,
                    child: AnimatedContainer(
                      // On success the colour runs along the row.
                      duration: reduce
                          ? Duration.zero
                          : MotionTokens.normal + FadeSlideIn.beat * i,
                      width: size,
                      height: size,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: success
                            ? c.success
                            : Color.lerp(
                                c.foreground.withValues(alpha: 0),
                                c.foreground,
                                t.clamp(0.0, 1.0),
                              ),
                        border: Border.all(
                          color: success
                              ? c.success
                              : Color.lerp(
                                  c.foreground.withValues(alpha: 0.28),
                                  c.foreground,
                                  t.clamp(0.0, 1.0),
                                )!,
                          width: 1.6,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A number pad whose keys answer the finger: each lights and shrinks
/// while pressed. Pair with [PinDots].
class NumberPad extends StatelessWidget {
  const NumberPad({
    super.key,
    required this.onDigit,
    required this.onDelete,
    this.corner,
    this.keySize = 74,
  });

  final ValueChanged<int> onDigit;
  final VoidCallback onDelete;

  /// Goes bottom left (Face ID, "Forgot?").
  final Widget? corner;
  final double keySize;

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final style = DefaultTextStyle.of(context).style.copyWith(
      fontSize: 28,
      fontWeight: FontWeight.w500,
      color: c.foreground,
    );
    Widget cell(Widget child) => SizedBox(
      width: keySize + 22,
      height: keySize + 12,
      child: Center(child: child),
    );
    Widget digit(int n) => cell(
      _PadKey(
        size: keySize,
        label: '$n',
        onTap: () => onDigit(n),
        child: Text('$n', style: style),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final row in const [
          [1, 2, 3],
          [4, 5, 6],
          [7, 8, 9],
        ])
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [for (final n in row) digit(n)],
          ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            cell(corner ?? const SizedBox.shrink()),
            digit(0),
            cell(
              _PadKey(
                size: keySize,
                label: 'Delete',
                plain: true,
                onTap: onDelete,
                child: Icon(
                  Icons.backspace_outlined,
                  size: 24,
                  color: c.foreground,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PadKey extends StatefulWidget {
  const _PadKey({
    required this.size,
    required this.label,
    required this.onTap,
    required this.child,
    this.plain = false,
  });
  final double size;
  final String label;
  final VoidCallback onTap;
  final Widget child;
  final bool plain;

  @override
  State<_PadKey> createState() => _PadKeyState();
}

class _PadKeyState extends State<_PadKey> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        onTap: () {
          Haptics.selection();
          widget.onTap();
        },
        child: AnimatedScale(
          scale: _down ? 0.9 : 1,
          duration: _down ? MotionTokens.fast : MotionTokens.normal,
          curve: _down ? Curves.easeOut : MotionTokens.spring,
          child: AnimatedContainer(
            // Lights at once, fades slowly, so a quick tap is still seen.
            duration: _down ? Duration.zero : MotionTokens.slow,
            width: widget.size,
            height: widget.size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: c.foreground.withValues(
                alpha: _down ? 0.16 : (widget.plain ? 0 : 0.05),
              ),
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
