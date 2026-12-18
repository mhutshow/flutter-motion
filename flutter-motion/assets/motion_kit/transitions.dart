import 'package:flutter/material.dart';

import 'motion.dart';
import 'motion_colors.dart';

/// Screen changes beyond the platform push. Pick by what the move means:
///
/// - [MotionRoute.fadeThrough]: the two screens are unrelated (switching
///   area, finishing a flow). The old one fades out, the new one fades in
///   and grows a little.
/// - [MotionRoute.sharedAxis]: a step forward in the same task (step 1 to
///   step 2). Both slide a short way sideways while they cross-fade.
/// - [MotionRoute.rise]: something opened on top (compose, details). It
///   rises from the bottom while the screen behind sits back.
///
/// For a screen that grows out of the button that was tapped, use
/// `BloomRoute`. The way out replays each of these backwards.
class MotionRoute<T> extends PageRouteBuilder<T> {
  MotionRoute._(WidgetBuilder builder, this._kind, {super.settings})
    : super(
        pageBuilder: (context, _, _) => builder(context),
        transitionDuration: _kind == _Kind.rise
            ? const Duration(milliseconds: 460)
            : const Duration(milliseconds: 380),
        reverseTransitionDuration: const Duration(milliseconds: 300),
      );

  factory MotionRoute.fadeThrough(WidgetBuilder builder) =>
      MotionRoute._(builder, _Kind.fadeThrough);
  factory MotionRoute.sharedAxis(WidgetBuilder builder) =>
      MotionRoute._(builder, _Kind.sharedAxis);
  factory MotionRoute.rise(WidgetBuilder builder) =>
      MotionRoute._(builder, _Kind.rise);

  final _Kind _kind;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (reduceMotionOf(context)) {
      return FadeTransition(opacity: animation, child: child);
    }
    final enter = CurvedAnimation(
      parent: animation,
      curve: MotionTokens.curve,
      reverseCurve: Curves.easeInCubic,
    );
    // When another MotionRoute opens over this one.
    final leave = CurvedAnimation(
      parent: secondaryAnimation,
      curve: MotionTokens.curve,
      reverseCurve: Curves.easeInCubic,
    );
    switch (_kind) {
      case _Kind.fadeThrough:
        return FadeTransition(
          opacity: Tween(begin: 1.0, end: 0.0).animate(
            CurvedAnimation(
              parent: secondaryAnimation,
              curve: const Interval(0, 0.35),
            ),
          ),
          child: FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: const Interval(0.3, 1, curve: Curves.easeOut),
            ),
            child: ScaleTransition(
              scale: Tween(begin: 0.94, end: 1.0).animate(enter),
              child: child,
            ),
          ),
        );
      case _Kind.sharedAxis:
        return SlideTransition(
          position: Tween(
            begin: Offset.zero,
            end: const Offset(-0.08, 0),
          ).animate(leave),
          child: FadeTransition(
            opacity: Tween(begin: 1.0, end: 0.0).animate(
              CurvedAnimation(
                parent: secondaryAnimation,
                curve: const Interval(0, 0.4),
              ),
            ),
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0.08, 0),
                end: Offset.zero,
              ).animate(enter),
              child: FadeTransition(
                opacity: CurvedAnimation(
                  parent: animation,
                  curve: const Interval(0.2, 1, curve: Curves.easeOut),
                ),
                child: child,
              ),
            ),
          ),
        );
      case _Kind.rise:
        return ScaleTransition(
          scale: Tween(begin: 1.0, end: 0.94).animate(leave),
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(enter),
            child: child,
          ),
        );
    }
  }
}

enum _Kind { fadeThrough, sharedAxis, rise }

/// A short message that drops in from the top of the screen and leaves by
/// itself. For news that has no place of its own on the screen: a message
/// arrived, the connection came back. When the thing the person just
/// pressed can show the result, let it (see `ResultButton`); use this for
/// the rest.
///
/// It can be flicked away upwards, and a new one replaces the last.
abstract final class TopBanner {
  static OverlayEntry? _current;

  static void show(
    BuildContext context, {
    required String title,
    String? message,
    Widget? leading,
    VoidCallback? onTap,
    Duration stay = const Duration(milliseconds: 2600),
  }) {
    final overlay = Overlay.of(context, rootOverlay: true);
    _current?.remove();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _Banner(
        title: title,
        message: message,
        leading: leading,
        onTap: onTap,
        stay: stay,
        onGone: () {
          if (_current == entry) _current = null;
          if (entry.mounted) entry.remove();
        },
      ),
    );
    _current = entry;
    overlay.insert(entry);
    Haptics.light();
  }
}

class _Banner extends StatefulWidget {
  const _Banner({
    required this.title,
    required this.message,
    required this.leading,
    required this.onTap,
    required this.stay,
    required this.onGone,
  });
  final String title;
  final String? message;
  final Widget? leading;
  final VoidCallback? onTap;
  final Duration stay;
  final VoidCallback onGone;

  @override
  State<_Banner> createState() => _BannerState();
}

class _BannerState extends State<_Banner> with SingleTickerProviderStateMixin {
  static const _in = Duration(milliseconds: 460);
  static const _out = Duration(milliseconds: 260);
  // One controller runs the drop, the stay and the leaving, so there is no
  // loose timer to outlive the widget.
  late final _total = _in + widget.stay + _out;
  late final _c = AnimationController(vsync: this, duration: _total)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onGone();
    });

  double get _inEnd => _in.inMicroseconds / _total.inMicroseconds;
  double get _outStart => 1 - _out.inMicroseconds / _total.inMicroseconds;

  @override
  void initState() {
    super.initState();
    _c.forward();
  }

  void _leave() {
    if (_c.value < _outStart) _c.forward(from: _outStart);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final reduce = reduceMotionOf(context);
    // From the theme: the overlay sits above any page's text style.
    final base =
        Theme.of(context).textTheme.bodyMedium ??
        DefaultTextStyle.of(context).style;
    return Positioned(
      top: MediaQuery.paddingOf(context).top + 8,
      left: 12,
      right: 12,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final v = _c.value;
          final shown = v < _inEnd
              ? Curves.easeOutBack.transform(v / _inEnd)
              : v > _outStart
              ? 1 - Curves.easeIn.transform((v - _outStart) / (1 - _outStart))
              : 1.0;
          return Opacity(
            opacity: shown.clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, reduce ? 0 : (shown - 1) * 90),
              child: Transform.scale(
                scale: reduce ? 1 : 0.92 + 0.08 * shown.clamp(0.0, 1.0),
                child: child,
              ),
            ),
          );
        },
        child: Semantics(
          liveRegion: true,
          container: true,
          child: GestureDetector(
            onTap: () {
              widget.onTap?.call();
              _leave();
            },
            onVerticalDragUpdate: (d) {
              if (d.delta.dy < -2) _leave();
            },
            child: Material(
              type: MaterialType.transparency,
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
                decoration: BoxDecoration(
                  color: c.foreground,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x33000000),
                      blurRadius: 24,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    if (widget.leading != null) ...[
                      IconTheme(
                        data: IconThemeData(color: c.background, size: 22),
                        child: widget.leading!,
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: base.copyWith(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: c.background,
                            ),
                          ),
                          if (widget.message != null)
                            Text(
                              widget.message!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: base.copyWith(
                                fontSize: 13,
                                height: 1.3,
                                color: c.background.withValues(alpha: 0.7),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
