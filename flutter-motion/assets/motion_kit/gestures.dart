import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'live_icons.dart';
import 'motion.dart';
import 'motion_colors.dart';

/// "Slide to pay". A knob the person drags across a track to confirm
/// something that should not happen by accident. Let go early and it
/// springs back; reach the end and the track fills and becomes its result.
///
/// [onConfirmed] returns the words to show when done ("Sent to Maya"), or
/// null to put the knob back (the action failed or was cancelled).
class SlideToConfirm extends StatefulWidget {
  const SlideToConfirm({
    super.key,
    required this.label,
    required this.onConfirmed,
    this.height = 60,
    this.initialDone,
  });

  final String label;
  final Future<String?> Function() onConfirmed;
  final double height;

  /// Start in the done state (reopening something already confirmed).
  final String? initialDone;

  @override
  State<SlideToConfirm> createState() => _SlideToConfirmState();
}

class _SlideToConfirmState extends State<SlideToConfirm>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this);
  late String? _done = widget.initialDone;
  bool _busy = false;
  bool _ticked = false;

  @override
  void initState() {
    super.initState();
    if (_done != null) _c.value = 1;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _drag(DragUpdateDetails d, double run) {
    if (_busy || _done != null) return;
    final next = (_c.value + d.delta.dx / run).clamp(0.0, 1.0);
    if (next > 0.5 && !_ticked) {
      _ticked = true;
      Haptics.selection();
    } else if (next < 0.5) {
      _ticked = false;
    }
    _c.value = next;
  }

  void _release() {
    if (_busy || _done != null) return;
    _c.value >= 0.86 ? _confirm() : _back();
  }

  void _back() {
    _ticked = false;
    if (reduceMotionOf(context)) {
      _c.value = 0;
    } else {
      _c.animateTo(0, duration: MotionTokens.slow, curve: Curves.easeOutBack);
    }
  }

  Future<void> _confirm() async {
    if (_busy || _done != null) return;
    setState(() => _busy = true);
    Haptics.medium();
    _c.animateTo(1, duration: MotionTokens.fast, curve: Curves.easeOut);
    final result = await widget.onConfirmed();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _done = result;
    });
    if (result == null) {
      _back();
    } else {
      Haptics.success();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final h = widget.height;
    final done = _done;
    final text = DefaultTextStyle.of(context).style.copyWith(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.2,
    );
    return Semantics(
      button: true,
      label: done ?? widget.label,
      onTap: done == null ? _confirm : null,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, box) {
          const pad = 5.0;
          final knob = h - pad * 2;
          final run = box.maxWidth - knob - pad * 2;
          return GestureDetector(
            onHorizontalDragUpdate: (d) => _drag(d, run),
            onHorizontalDragEnd: (_) => _release(),
            onHorizontalDragCancel: _release,
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                final t = _c.value;
                return AnimatedContainer(
                  duration: MotionTokens.normal,
                  curve: MotionTokens.curve,
                  height: h,
                  decoration: BoxDecoration(
                    color: done != null ? c.primary : c.muted,
                    borderRadius: BorderRadius.circular(h / 2),
                  ),
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      // What has been covered so far.
                      if (done == null)
                        Container(
                          width: pad * 2 + knob + run * t,
                          decoration: BoxDecoration(
                            color: c.primary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(h / 2),
                          ),
                        ),
                      Center(
                        child: AnimatedSwitcher(
                          duration: MotionTokens.normal,
                          switchInCurve: MotionTokens.curve,
                          child: done != null
                              ? Row(
                                  key: const ValueKey('done'),
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconTheme(
                                      data: IconThemeData(color: c.onPrimary),
                                      child: const _Tick(),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      done,
                                      style: text.copyWith(color: c.onPrimary),
                                    ),
                                  ],
                                )
                              : Opacity(
                                  key: const ValueKey('label'),
                                  opacity: (1 - t * 1.6).clamp(0.0, 1.0),
                                  child: Padding(
                                    padding: EdgeInsets.only(left: knob * 0.6),
                                    child: Text(
                                      widget.label,
                                      style: text.copyWith(
                                        color: c.mutedForeground,
                                      ),
                                    ),
                                  ),
                                ),
                        ),
                      ),
                      if (done == null)
                        Transform.translate(
                          offset: Offset(pad + run * t, 0),
                          child: PressScale(
                            scale: 0.93,
                            child: Container(
                              width: knob,
                              height: knob,
                              decoration: BoxDecoration(
                                color: c.primary,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: c.primary.withValues(alpha: 0.28),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: _busy
                                  ? Padding(
                                      padding: EdgeInsets.all(knob * 0.3),
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: c.onPrimary,
                                      ),
                                    )
                                  : Transform.translate(
                                      // The arrows lean forward as it moves.
                                      offset: Offset(3 * t, 0),
                                      child: Icon(
                                        Icons
                                            .keyboard_double_arrow_right_rounded,
                                        color: c.onPrimary,
                                        size: knob * 0.52,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _Tick extends StatefulWidget {
  const _Tick();
  @override
  State<_Tick> createState() => _TickState();
}

class _TickState extends State<_Tick> {
  bool _on = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_on) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _on = true);
      });
    }
  }

  @override
  Widget build(BuildContext context) =>
      CheckMark(done: _on, size: 22, border: false);
}

/// Which way a card left a [SwipeDeck].
enum SwipeSide { left, right }

/// Lets buttons under a [SwipeDeck] swipe the top card ("skip", "save").
class SwipeDeckController {
  _SwipeDeckState? _state;

  void swipe(SwipeSide side) => _state?._fly(side);

  /// Brings the last swiped card back.
  void undo() => _state?._undo();
}

/// A stack of cards the person flicks through. The top card follows the
/// finger and tilts; the cards behind step forward as it leaves. Let go
/// near the middle and it springs back.
class SwipeDeck extends StatefulWidget {
  const SwipeDeck({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.onSwiped,
    this.controller,
    this.empty,
    this.overlayBuilder,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final void Function(int index, SwipeSide side)? onSwiped;
  final SwipeDeckController? controller;

  /// Shown when every card has gone.
  final Widget? empty;

  /// Drawn over the top card while it is dragged. `pull` runs from -1 (far
  /// left) to 1 (far right), for a "Skip" / "Save" badge that fades in.
  final Widget Function(BuildContext context, double pull)? overlayBuilder;

  @override
  State<SwipeDeck> createState() => _SwipeDeckState();
}

class _SwipeDeckState extends State<SwipeDeck>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this)..addListener(_tick);
  Animation<Offset>? _run;
  Offset _drag = Offset.zero;
  int _top = 0;
  double _width = 320;
  bool _leaving = false;
  bool _armed = false;

  @override
  void initState() {
    super.initState();
    widget.controller?._state = this;
  }

  @override
  void didUpdateWidget(SwipeDeck old) {
    super.didUpdateWidget(old);
    old.controller?._state = null;
    widget.controller?._state = this;
  }

  @override
  void dispose() {
    widget.controller?._state = null;
    _c.dispose();
    super.dispose();
  }

  void _tick() {
    final run = _run;
    if (run != null) setState(() => _drag = run.value);
  }

  double get _pull => (_drag.dx / (_width * 0.4)).clamp(-1.0, 1.0);

  void _update(DragUpdateDetails d) {
    if (_leaving) return;
    _c.stop();
    setState(() => _drag += d.delta);
    final armed = _pull.abs() >= 1;
    if (armed != _armed) {
      _armed = armed;
      if (armed) Haptics.selection();
    }
  }

  void _end(DragEndDetails d) {
    if (_leaving) return;
    final v = d.velocity.pixelsPerSecond.dx;
    if (_pull.abs() >= 1 || v.abs() > 900) {
      _fly(
        (v.abs() > 900 ? v : _drag.dx) > 0 ? SwipeSide.right : SwipeSide.left,
      );
    } else {
      _animate(Offset.zero, MotionTokens.slow, Curves.easeOutBack);
    }
  }

  TickerFuture _animate(Offset to, Duration d, Curve curve) {
    if (reduceMotionOf(context)) {
      _run = null;
      setState(() => _drag = to);
      return TickerFuture.complete();
    }
    _run = Tween(
      begin: _drag,
      end: to,
    ).animate(CurvedAnimation(parent: _c, curve: curve));
    _c.duration = d;
    return _c.forward(from: 0);
  }

  void _fly(SwipeSide side) {
    if (_leaving || _top >= widget.itemCount) return;
    _leaving = true;
    Haptics.light();
    final sign = side == SwipeSide.right ? 1.0 : -1.0;
    _animate(
      Offset(sign * _width * 1.5, _drag.dy + 40),
      const Duration(milliseconds: 300),
      Curves.easeIn,
    ).whenComplete(() {
      if (!mounted) return;
      final gone = _top;
      setState(() {
        _top++;
        _drag = Offset.zero;
        _run = null;
        _leaving = false;
        _armed = false;
      });
      widget.onSwiped?.call(gone, side);
    });
  }

  void _undo() {
    if (_leaving || _top == 0) return;
    setState(() {
      _top--;
      _drag = Offset(-_width * 1.2, 20);
    });
    _animate(Offset.zero, MotionTokens.slow, MotionTokens.curve);
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.itemCount - _top;
    if (left <= 0) {
      return FadeSlideIn(child: widget.empty ?? const SizedBox.shrink());
    }
    return LayoutBuilder(
      builder: (context, box) {
        _width = box.maxWidth;
        // How far the cards behind have stepped forward: 0 at rest, 1 gone.
        final lift = _pull.abs();
        final cards = <Widget>[];
        for (var depth = math.min(2, left - 1); depth >= 0; depth--) {
          final index = _top + depth;
          final card = KeyedSubtree(
            key: ValueKey(index),
            child: widget.itemBuilder(context, index),
          );
          if (depth == 0) {
            cards.add(
              Positioned.fill(
                child: GestureDetector(
                  onPanUpdate: _update,
                  onPanEnd: _end,
                  child: Transform.translate(
                    offset: _drag,
                    child: Transform.rotate(
                      angle: _drag.dx / _width * 0.35,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          card,
                          if (widget.overlayBuilder != null)
                            IgnorePointer(
                              child: widget.overlayBuilder!(context, _pull),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          } else {
            final d = depth - lift;
            cards.add(
              Positioned.fill(
                child: IgnorePointer(
                  child: Transform.translate(
                    offset: Offset(0, 14 * d),
                    child: Transform.scale(
                      scale: 1 - 0.06 * d,
                      child: Opacity(
                        opacity: (1 - 0.25 * d).clamp(0.0, 1.0),
                        child: card,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }
        }
        return Stack(clipBehavior: Clip.none, children: cards);
      },
    );
  }
}

/// One button revealed by [SwipeActions].
class SwipeAction {
  const SwipeAction({
    required this.label,
    required this.icon,
    required this.onTap,
    this.color,
  });

  final String label;
  final Widget icon;
  final VoidCallback onTap;

  /// Fill of the button. Defaults to the theme's muted colour.
  final Color? color;
}

/// A row that slides aside to show actions behind it. The buttons grow in
/// as they are uncovered; a row left half open settles open or shut, and
/// opening one row shuts the last one.
class SwipeActions extends StatefulWidget {
  const SwipeActions({
    super.key,
    required this.child,
    required this.actions,
    this.actionWidth = 68,
  });

  final Widget child;
  final List<SwipeAction> actions;
  final double actionWidth;

  @override
  State<SwipeActions> createState() => _SwipeActionsState();
}

class _SwipeActionsState extends State<SwipeActions>
    with SingleTickerProviderStateMixin {
  static final _open = ValueNotifier<Object?>(null);

  late final _c = AnimationController(vsync: this);

  double get _extent => widget.actionWidth * widget.actions.length + 8;

  @override
  void initState() {
    super.initState();
    _open.addListener(_othersOpened);
  }

  @override
  void dispose() {
    _open.removeListener(_othersOpened);
    if (_open.value == this) _open.value = null;
    _c.dispose();
    super.dispose();
  }

  void _othersOpened() {
    if (_open.value != this && _c.value > 0) _settle(false);
  }

  void _settle(bool open) {
    if (open) _open.value = this;
    if (reduceMotionOf(context)) {
      _c.value = open ? 1 : 0;
    } else {
      _c.animateTo(
        open ? 1 : 0,
        duration: MotionTokens.normal,
        curve: MotionTokens.curve,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    return Semantics(
      // Screen readers get the actions by name, without the swipe.
      container: true,
      customSemanticsActions: {
        for (final a in widget.actions)
          CustomSemanticsAction(label: a.label): a.onTap,
      },
      child: _row(c),
    );
  }

  Widget _row(MotionColors c) {
    return GestureDetector(
      excludeFromSemantics: true,
      onHorizontalDragUpdate: (d) =>
          _c.value = (_c.value - d.delta.dx / _extent).clamp(0.0, 1.0),
      onHorizontalDragEnd: (d) {
        final v = d.velocity.pixelsPerSecond.dx;
        _settle(v.abs() > 300 ? v < 0 : _c.value > 0.5);
      },
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final t = _c.value;
          return Stack(
            children: [
              if (t > 0)
                Positioned.fill(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      for (var i = 0; i < widget.actions.length; i++)
                        _button(c, widget.actions[i], i, t),
                    ],
                  ),
                ),
              Transform.translate(
                offset: Offset(-_extent * t, 0),
                child: GestureDetector(
                  excludeFromSemantics: true,
                  behavior: HitTestBehavior.translucent,
                  onTap: t > 0 ? () => _settle(false) : null,
                  child: AbsorbPointer(absorbing: t > 0, child: child),
                ),
              ),
            ],
          );
        },
        child: widget.child,
      ),
    );
  }

  Widget _button(MotionColors c, SwipeAction a, int i, double t) {
    // The nearest button to the row shows first.
    final n = widget.actions.length;
    final local = ((t * n) - (n - 1 - i) * 0.6).clamp(0.0, 1.0);
    final fill = a.color ?? c.muted;
    final on = ThemeData.estimateBrightnessForColor(fill) == Brightness.dark
        ? Colors.white
        : c.foreground;
    return SizedBox(
      width: widget.actionWidth,
      child: Center(
        child: Transform.scale(
          scale: 0.5 + 0.5 * Curves.easeOutBack.transform(local),
          child: Opacity(
            opacity: local,
            child: Pressable(
              scale: 0.9,
              haptic: true,
              semanticLabel: a.label,
              onTap: () {
                _settle(false);
                a.onTap();
              },
              child: Container(
                width: widget.actionWidth - 16,
                height: widget.actionWidth - 16,
                decoration: BoxDecoration(
                  color: fill,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: IconTheme(
                  data: IconThemeData(color: on, size: 22),
                  child: a.icon,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
