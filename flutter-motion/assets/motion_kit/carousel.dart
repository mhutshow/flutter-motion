import 'package:flutter/material.dart';

import 'motion.dart';
import 'motion_colors.dart';

/// A row of cards with depth. The card in the middle is full size; its
/// neighbours sit back, smaller and dimmer, and come forward as they are
/// dragged in.
///
/// [itemBuilder] is also told how far its card is from the middle
/// (`offset`: 0 centred, -1 one card to the left, 1 one to the right), so
/// what is inside can drift at its own speed:
///
/// ```dart
/// DepthCarousel(
///   itemCount: covers.length,
///   itemBuilder: (context, i, offset) => Cover(covers[i]),
/// )
/// ```
class DepthCarousel extends StatefulWidget {
  const DepthCarousel({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.controller,
    this.onChanged,
    this.height = 300,
    this.viewportFraction = 0.74,
  });

  final int itemCount;
  final Widget Function(BuildContext context, int index, double offset)
  itemBuilder;

  /// Pass one to drive `PageDots` or to move the carousel from outside.
  /// Give it the same `viewportFraction`.
  final PageController? controller;
  final ValueChanged<int>? onChanged;
  final double height;
  final double viewportFraction;

  @override
  State<DepthCarousel> createState() => _DepthCarouselState();
}

class _DepthCarouselState extends State<DepthCarousel> {
  PageController? _own;
  PageController get _c =>
      widget.controller ??
      (_own ??= PageController(viewportFraction: widget.viewportFraction));

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: widget.height,
    child: PageView.builder(
      controller: _c,
      clipBehavior: Clip.none,
      itemCount: widget.itemCount,
      onPageChanged: (i) {
        Haptics.selection();
        widget.onChanged?.call(i);
      },
      itemBuilder: (context, i) => AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final page = _c.hasClients && _c.position.haveDimensions
              ? _c.page ?? _c.initialPage.toDouble()
              : _c.initialPage.toDouble();
          final offset = (i - page).clamp(-1.5, 1.5);
          final away = offset.abs().clamp(0.0, 1.0);
          return Transform.translate(
            offset: Offset(0, 16 * away),
            child: Transform.scale(
              scale: 1 - 0.14 * away,
              child: Opacity(
                opacity: 1 - 0.4 * away,
                child: widget.itemBuilder(context, i, offset),
              ),
            ),
          );
        },
      ),
    ),
  );
}

/// Dots under a pager. The current one stretches into a short bar and the
/// stretch travels with the finger, not after it.
class PageDots extends StatelessWidget {
  const PageDots({
    super.key,
    required this.count,
    required this.controller,
    this.color,
    this.size = 7,
  });

  final int count;
  final PageController controller;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final on = color ?? context.mc.foreground;
    return Semantics(
      label: 'Page indicator',
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final page =
              controller.hasClients && controller.position.haveDimensions
              ? controller.page ?? controller.initialPage.toDouble()
              : controller.initialPage.toDouble();
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < count; i++)
                () {
                  final near = (1 - (page - i).abs()).clamp(0.0, 1.0);
                  return Container(
                    margin: EdgeInsets.symmetric(horizontal: size * 0.45),
                    width: size + size * 2.2 * near,
                    height: size,
                    decoration: BoxDecoration(
                      color: Color.lerp(on.withValues(alpha: 0.2), on, near),
                      borderRadius: BorderRadius.circular(size / 2),
                    ),
                  );
                }(),
            ],
          );
        },
      ),
    );
  }
}
