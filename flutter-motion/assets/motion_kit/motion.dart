import 'dart:ui' show ImageFilter;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'motion_colors.dart';

/// Motion + iOS feel shared by every screen. Durations and curves follow
/// iOS: quick (≤ 350 ms), springy ease-out, nothing that blocks a tap.

abstract final class MotionTokens {
  static const fast = Duration(milliseconds: 160);
  static const normal = Duration(milliseconds: 280);
  static const slow = Duration(milliseconds: 420);

  /// iOS-like ease out with a soft landing.
  static const curve = Curves.easeOutCubic;

  /// Slight overshoot for things that pop in (pills, badges, checkmarks).
  static const spring = Curves.easeOutBack;
}

/// Haptics, used sparingly: selection for pickers/segments/tabs, light for
/// taps that change something, success for "done" moments (paid, sent).
abstract final class Haptics {
  static void selection() => HapticFeedback.selectionClick();
  static void light() => HapticFeedback.lightImpact();
  static void medium() => HapticFeedback.mediumImpact();
  static void success() {
    // Two knocks, the second as soon as the first is handed over. No timer,
    // so nothing is left pending when a test ends.
    HapticFeedback.mediumImpact().then((_) => HapticFeedback.lightImpact());
  }

  static void warning() => HapticFeedback.heavyImpact();

  /// A firm single knock: the stamp landing.
  static void rigid() => HapticFeedback.heavyImpact();
}

/// Shrinks a little and dims while pressed, like iOS buttons and cards.
/// Use instead of InkWell on cards, rows and custom buttons.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scale = 0.97,
    this.haptic = false,
    this.semanticLabel,
    this.behavior = HitTestBehavior.opaque,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Pressed scale (0.97 cards, 0.92 small icon buttons, 1 = no shrink).
  final double scale;

  /// Light haptic on tap.
  final bool haptic;
  final String? semanticLabel;
  final HitTestBehavior behavior;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  final _presses = ValueNotifier<int>(0);

  void _set(bool v) {
    if (v && !_down) _presses.value++;
    if (_down != v && mounted) setState(() => _down = v);
  }

  @override
  void dispose() {
    _presses.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null || widget.onLongPress != null;
    Widget child = AnimatedScale(
      scale: _down ? widget.scale : 1,
      duration: _down ? MotionTokens.fast : MotionTokens.normal,
      curve: _down ? Curves.easeOut : MotionTokens.spring,
      child: AnimatedOpacity(
        opacity: _down ? 0.72 : 1,
        duration: MotionTokens.fast,
        child: PressSignal(notifier: _presses, child: widget.child),
      ),
    );
    child = GestureDetector(
      behavior: widget.behavior,
      onTapDown: enabled ? (_) => _set(true) : null,
      onTapUp: enabled ? (_) => _set(false) : null,
      onTapCancel: enabled ? () => _set(false) : null,
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.haptic) Haptics.light();
              widget.onTap!();
            },
      onLongPress: widget.onLongPress == null
          ? null
          : () {
              _set(false);
              Haptics.medium();
              widget.onLongPress!();
            },
      child: child,
    );
    if (widget.semanticLabel != null) {
      child = Semantics(
        // Its own node, so a labelled button inside a tappable row or a
        // draggable area is still found by name.
        container: true,
        button: true,
        label: widget.semanticLabel,
        excludeSemantics: true,
        child: child,
      );
    }
    return child;
  }
}

/// Tells what is inside a [Pressable] each time it is touched, so an icon
/// can react to the press of the whole button.
class PressSignal extends InheritedNotifier<ValueNotifier<int>> {
  const PressSignal({
    super.key,
    required ValueNotifier<int> super.notifier,
    required super.child,
  });

  /// How many times the surrounding [Pressable] has been touched, or null
  /// when there is none.
  static int? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<PressSignal>()
      ?.notifier
      ?.value;
}

/// Shrinks its child while a pointer is down, without taking the tap (for
/// wrapping buttons that handle their own gestures).
class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    required this.child,
    this.enabled = true,
    this.scale = 0.96,
  });
  final Widget child;
  final bool enabled;
  final double scale;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  void _set(bool v) {
    if (widget.enabled && _down != v && mounted) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => _set(true),
    onPointerUp: (_) => _set(false),
    onPointerCancel: (_) => _set(false),
    child: AnimatedScale(
      scale: _down ? widget.scale : 1,
      duration: _down ? MotionTokens.fast : MotionTokens.normal,
      curve: _down ? Curves.easeOut : MotionTokens.spring,
      child: widget.child,
    ),
  );
}

/// True when the system asks for less motion (Android "Remove animations",
/// iOS "Reduce Motion").
bool reduceMotionOf(BuildContext context) =>
    (MediaQuery.maybeDisableAnimationsOf(context) ?? false) ||
    WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .reduceMotion;

/// Settles a child in when it is first built: it fades in, lifts into
/// place and grows the last few percent.
///
/// While a screen is opening (its first moments) children land top to
/// bottom, each [index] a beat after the last, so the screen visibly
/// arrives. Anything built later (a row scrolled into view, an item just
/// added) gets a shorter, smaller version, so nothing replays while you
/// work. Call [arriveAgain] when a screen swaps its whole content (a
/// filter, a segment) so the new content arrives the same way.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.index = 0,
    this.offset = 20,
    this.duration = const Duration(milliseconds: 460),
  });

  final Widget child;
  final int index;
  final double offset;
  final Duration duration;

  /// How long after a screen first builds its children still "arrive".
  static const entranceWindow = Duration(milliseconds: 600);

  /// One beat between a child and the next while a screen arrives.
  static const beat = Duration(milliseconds: 55);

  static final _routeOpened = Expando<DateTime>();

  /// Lets the children built in the next moments arrive as if the screen
  /// had just opened.
  static void arriveAgain(BuildContext context) {
    final route = ModalRoute.of(context);
    if (route != null) _routeOpened[route] = DateTime.now();
  }

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  AnimationController? _c;
  Animation<double>? _t;
  double _lift = 0;
  double _from = 1;
  bool _decided = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_decided) return;
    _decided = true;
    if (reduceMotionOf(context)) return;

    final now = DateTime.now();
    final route = ModalRoute.of(context);
    final opened = route == null
        ? now
        : (FadeSlideIn._routeOpened[route] ??= now);
    final arriving = now.difference(opened) < FadeSlideIn.entranceWindow;

    final delay = arriving
        ? FadeSlideIn.beat * widget.index.clamp(0, 7)
        : Duration.zero;
    final run = arriving ? widget.duration : MotionTokens.normal;
    _lift = arriving
        ? widget.offset.clamp(0.0, 26.0)
        : widget.offset.clamp(0.0, 10.0);
    _from = arriving ? 0.965 : 0.985;
    final total = delay + run;
    final c = AnimationController(vsync: this, duration: total);
    _c = c;
    _t = CurvedAnimation(
      parent: c,
      curve: Interval(
        delay.inMicroseconds / total.inMicroseconds,
        1,
        curve: MotionTokens.curve,
      ),
    );
    c.forward();
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = _t;
    if (t == null) return widget.child;
    return FadeTransition(
      opacity: t,
      child: AnimatedBuilder(
        animation: t,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, (1 - t.value) * _lift),
          child: Transform.scale(
            scale: _from + (1 - _from) * t.value,
            child: child,
          ),
        ),
        child: widget.child,
      ),
    );
  }
}

/// Wraps each of a screen's sections so they arrive one after another.
///
/// Gaps and layout helpers ([SizedBox], [Spacer], [Expanded], [Flexible],
/// [Positioned]) are left alone and do not take a beat, so a `Column` or
/// `Stack` keeps working. A child's key is carried up to its wrapper, so
/// rows keyed by id arrive afresh when the list's content is replaced (see
/// [FadeSlideIn.arriveAgain]).
List<Widget> arriveInTurn(List<Widget> children) {
  var i = 0;
  return [
    for (final w in children)
      if (w is SizedBox || w is Spacer || w is Flexible || w is Positioned)
        w
      else
        FadeSlideIn(key: w.key, index: i++, child: w),
  ];
}

/// A soft ring that keeps opening out from [child]: "this is live" (a
/// running timer, a recording). Still when the system asks for less motion.
class Pulse extends StatefulWidget {
  const Pulse({super.key, required this.child, required this.color});
  final Widget child;
  final Color color;

  @override
  State<Pulse> createState() => _PulseState();
}

class _PulseState extends State<Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotionOf(context)) {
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
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) {
      final t = Curves.easeOut.transform(_c.value);
      return Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          if (_c.isAnimating)
            Transform.scale(
              scale: 1 + 1.6 * t,
              child: Opacity(
                opacity: 0.45 * (1 - t),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: widget.color,
                    shape: BoxShape.circle,
                  ),
                  child: Opacity(opacity: 0, child: child),
                ),
              ),
            ),
          child!,
        ],
      );
    },
    child: widget.child,
  );
}

/// Number that rolls to its new value (money, counts).
class AnimatedNumber extends StatelessWidget {
  const AnimatedNumber({
    super.key,
    required this.value,
    required this.format,
    this.style,
    this.duration = MotionTokens.slow,
  });

  final int value;
  final String Function(int) format;
  final TextStyle? style;
  final Duration duration;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: value.toDouble()),
    duration: duration,
    curve: MotionTokens.curve,
    builder: (context, v, _) => Text(format(v.round()), style: style),
  );
}

/// Cross-fades + scales between children when [child]'s key changes
/// (status pills, counters, icons that swap).
class SwapIn extends StatelessWidget {
  const SwapIn({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: MotionTokens.normal,
    switchInCurve: MotionTokens.spring,
    switchOutCurve: Curves.easeIn,
    transitionBuilder: (child, a) => FadeTransition(
      opacity: a,
      child: ScaleTransition(
        scale: Tween(begin: 0.85, end: 1.0).animate(a),
        child: child,
      ),
    ),
    child: child,
  );
}

/// Frosted glass, like iOS bars and floating controls.
class Frosted extends StatelessWidget {
  const Frosted({
    super.key,
    required this.child,
    this.borderRadius = BorderRadius.zero,
    this.opacity = 0.78,
    this.blur = 24,
    this.border = true,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final double opacity;
  final double blur;
  final bool border;

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.background.withValues(alpha: opacity),
            borderRadius: borderRadius,
            border: border
                ? Border.all(color: c.foreground.withValues(alpha: 0.08))
                : null,
          ),
          child: child,
        ),
      ),
    );
  }
}
