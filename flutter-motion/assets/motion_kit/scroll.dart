import 'dart:ui' show ImageFilter, lerpDouble;

import 'package:flutter/material.dart';

import 'motion.dart';
import 'motion_colors.dart';

/// Brings its child in the first time it scrolls into view: it fades, rises
/// and grows the last few percent, once. Scrolling back past it does not
/// replay it. Use on the sections of a long page (below the first screen,
/// where `arriveInTurn` has already finished).
class RevealOnScroll extends StatefulWidget {
  const RevealOnScroll({
    super.key,
    required this.child,
    this.index = 0,
    this.offset = 28,
    this.inset = 48,
  });

  final Widget child;

  /// For things side by side (a grid row): each index waits one beat more.
  final int index;
  final double offset;

  /// How far inside the bottom edge it must be before it plays.
  final double inset;

  @override
  State<RevealOnScroll> createState() => _RevealOnScrollState();
}

class _RevealOnScrollState extends State<RevealOnScroll>
    with SingleTickerProviderStateMixin {
  static const _run = Duration(milliseconds: 520);
  late final Duration _wait = FadeSlideIn.beat * widget.index.clamp(0, 6);
  late final _c = AnimationController(vsync: this, duration: _wait + _run);
  late final _t = CurvedAnimation(
    parent: _c,
    curve: Interval(
      _wait.inMicroseconds / (_wait + _run).inMicroseconds,
      1,
      curve: MotionTokens.curve,
    ),
  );
  ScrollPosition? _position;
  double _screen = 0;
  bool _shown = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_shown) return;
    if (reduceMotionOf(context)) {
      _shown = true;
      _c.value = 1;
      return;
    }
    _screen = MediaQuery.sizeOf(context).height;
    final p = Scrollable.maybeOf(context)?.position;
    if (p != _position) {
      _position?.removeListener(_check);
      _position = p?..addListener(_check);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  void _check() {
    if (_shown || !mounted) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return;
    if (box.localToGlobal(Offset.zero).dy < _screen - widget.inset) {
      _shown = true;
      _position?.removeListener(_check);
      _c.forward();
    }
  }

  @override
  void dispose() {
    _position?.removeListener(_check);
    _t.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _t,
    child: AnimatedBuilder(
      animation: _t,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, (1 - _t.value) * widget.offset),
        child: Transform.scale(scale: 0.97 + 0.03 * _t.value, child: child),
      ),
      child: widget.child,
    ),
  );
}

/// Lets a picture drift more slowly than the page as it scrolls past, so
/// it feels a little further away. Give it a fixed size (wrap it in a
/// `SizedBox` or `AspectRatio`); the child is laid out [shift] pixels
/// taller at each end so there is something to drift through.
class Parallax extends StatelessWidget {
  const Parallax({super.key, required this.child, this.shift = 28});

  final Widget child;
  final double shift;

  @override
  Widget build(BuildContext context) {
    final scrollable = Scrollable.maybeOf(context);
    if (scrollable == null || reduceMotionOf(context)) {
      return ClipRect(child: child);
    }
    return ClipRect(
      child: Flow(
        delegate: _ParallaxDelegate(scrollable, context, shift),
        children: [child],
      ),
    );
  }
}

class _ParallaxDelegate extends FlowDelegate {
  _ParallaxDelegate(this.scrollable, this.item, this.shift)
    : super(repaint: scrollable.position);

  final ScrollableState scrollable;
  final BuildContext item;
  final double shift;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      BoxConstraints.tightFor(
        width: constraints.maxWidth,
        height: constraints.maxHeight + shift * 2,
      );

  @override
  void paintChildren(FlowPaintingContext context) {
    final view = scrollable.context.findRenderObject();
    final box = item.findRenderObject();
    var where = 0.5;
    if (view is RenderBox && box is RenderBox && box.attached) {
      final y = box.localToGlobal(box.size.center(Offset.zero), ancestor: view);
      where = (y.dy / scrollable.position.viewportDimension).clamp(0.0, 1.0);
    }
    context.paintChild(
      0,
      transform: Matrix4.translationValues(0, -shift * 2 * where, 0),
    );
  }

  @override
  bool shouldRepaint(_ParallaxDelegate old) =>
      old.scrollable != scrollable || old.shift != shift;
}

/// A tall header for a `CustomScrollView` that folds into a bar as the page
/// scrolls: the picture drifts up and fades, the large title shrinks into
/// the bar, and the bar frosts over.
///
/// ```dart
/// CustomScrollView(slivers: [
///   CollapsingHeader(title: 'Kyoto', background: picture),
///   SliverList.list(children: [...]),
/// ])
/// ```
class CollapsingHeader extends StatelessWidget {
  const CollapsingHeader({
    super.key,
    required this.title,
    required this.background,
    this.subtitle,
    this.expandedHeight = 320,
    this.leading,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget background;
  final double expandedHeight;

  /// Sit in the bar's corners the whole time (back, share).
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => SliverPersistentHeader(
    pinned: true,
    delegate: _HeaderDelegate(this, MediaQuery.paddingOf(context).top),
  );
}

class _HeaderDelegate extends SliverPersistentHeaderDelegate {
  _HeaderDelegate(this.w, this.top);
  final CollapsingHeader w;
  final double top;

  @override
  double get maxExtent => w.expandedHeight;
  @override
  double get minExtent => top + 54;

  @override
  Widget build(BuildContext context, double shrink, bool overlaps) {
    final c = context.mc;
    final t = (shrink / (maxExtent - minExtent)).clamp(0.0, 1.0);
    final e = Curves.easeOut.transform(t);
    final base = DefaultTextStyle.of(context).style;
    final side = lerpDouble(20, w.leading == null ? 20 : 64, e)!;
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          // The picture drifts up at half speed and fades.
          Positioned(
            left: 0,
            right: 0,
            top: -shrink * 0.45,
            height: maxExtent,
            child: Opacity(opacity: 1 - e, child: w.background),
          ),
          // A wash so the title reads over any picture.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: maxExtent * 0.55,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [c.background.withValues(alpha: 0), c.background],
                ),
              ),
            ),
          ),
          if (t > 0.6)
            Positioned.fill(
              child: Opacity(
                opacity: ((t - 0.6) / 0.4).clamp(0.0, 1.0),
                child: ClipRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: c.background.withValues(alpha: 0.82),
                        border: Border(
                          bottom: BorderSide(
                            color: c.foreground.withValues(alpha: 0.08),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            left: side,
            right: side,
            bottom: lerpDouble(18, 15, e),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.scale(
                  scale: lerpDouble(1, 0.56, e)!,
                  alignment: Alignment.bottomLeft,
                  child: Text(
                    w.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: base.copyWith(
                      fontSize: 32,
                      height: 1.1,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.8,
                      color: c.foreground,
                    ),
                  ),
                ),
                if (w.subtitle != null)
                  ClipRect(
                    child: Align(
                      alignment: Alignment.topLeft,
                      heightFactor: 1 - e,
                      child: Opacity(
                        opacity: (1 - t * 2).clamp(0.0, 1.0),
                        child: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            w.subtitle!,
                            style: base.copyWith(
                              fontSize: 15,
                              color: c.mutedForeground,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (w.leading != null)
            Positioned(left: 12, top: top + 6, child: w.leading!),
          if (w.trailing != null)
            Positioned(right: 12, top: top + 6, child: w.trailing!),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(_HeaderDelegate old) => old.w != w || old.top != top;
}
