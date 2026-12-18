import 'package:flutter/material.dart';

import 'live_glyph.dart';
import 'motion.dart';
import 'motion_colors.dart';

/// One destination in a [FloatingTabBar]. Give a drawn [glyph] when the kit
/// has one (it fills in and plays when selected), else a stock [icon].
class TabDestination {
  const TabDestination({required this.label, this.glyph, this.icon})
    : assert(glyph != null || icon != null);

  final String label;
  final Glyph? glyph;
  final IconData? icon;
}

/// A floating, frosted bottom bar. A soft pill slides under the selected
/// destination, its icon fills in and plays once, and the bar answers each
/// tap with a selection tick. Place it in a `Stack` over the content or as
/// `Scaffold.bottomNavigationBar` with `extendBody: true`.
class FloatingTabBar extends StatelessWidget {
  const FloatingTabBar({
    super.key,
    required this.destinations,
    required this.index,
    required this.onSelect,
    this.height = 64,
    this.margin = const EdgeInsets.fromLTRB(16, 0, 16, 12),
  });

  final List<TabDestination> destinations;
  final int index;
  final ValueChanged<int> onSelect;
  final double height;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final reduce = reduceMotionOf(context);
    final n = destinations.length;
    return SafeArea(
      top: false,
      minimum: margin,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(height / 2),
          boxShadow: [
            BoxShadow(
              color: c.foreground.withValues(alpha: 0.10),
              blurRadius: 28,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Frosted(
          borderRadius: BorderRadius.circular(height / 2),
          child: SizedBox(
            height: height,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Stack(
                children: [
                  // The pill that slides under the current destination.
                  AnimatedAlign(
                    alignment: Alignment(
                      n == 1 ? 0 : -1 + 2 * index / (n - 1),
                      0,
                    ),
                    duration: reduce ? Duration.zero : MotionTokens.slow,
                    curve: Curves.easeOutCubic,
                    child: FractionallySizedBox(
                      widthFactor: 1 / n,
                      heightFactor: 1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: c.foreground.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(height / 2),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (final (i, d) in destinations.indexed)
                        Expanded(
                          child: _TabButton(
                            destination: d,
                            selected: i == index,
                            onTap: () {
                              if (i != index) Haptics.selection();
                              onSelect(i);
                            },
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final TabDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final color = selected ? c.foreground : c.mutedForeground;
    final d = destination;
    return Pressable(
      onTap: onTap,
      scale: 0.94,
      semanticLabel: selected ? '${d.label}, selected' : d.label,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // The icon lifts a touch when its tab is the current one.
          AnimatedSlide(
            offset: Offset(0, selected ? -0.03 : 0),
            duration: reduceMotionOf(context)
                ? Duration.zero
                : MotionTokens.normal,
            curve: MotionTokens.curve,
            child: d.glyph != null
                ? LiveGlyph(
                    d.glyph!,
                    size: 23,
                    color: color,
                    selected: selected,
                    playOnPress: false,
                  )
                : Icon(d.icon, size: 23, color: color),
          ),
          const SizedBox(height: 2),
          AnimatedDefaultTextStyle(
            duration: MotionTokens.fast,
            // Built on the app's own text style, so its font is kept.
            style: DefaultTextStyle.of(context).style.copyWith(
              fontSize: 11,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: color,
            ),
            child: Text(d.label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}

/// A segmented control whose thumb slides to the chosen segment.
class SlidingSegments extends StatelessWidget {
  const SlidingSegments({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    this.height = 40,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final n = labels.length;
    final reduce = reduceMotionOf(context);
    return Container(
      height: height,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.muted,
        borderRadius: BorderRadius.circular(height * 0.3),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            alignment: Alignment(n == 1 ? 0 : -1 + 2 * index / (n - 1), 0),
            duration: reduce ? Duration.zero : MotionTokens.normal,
            curve: MotionTokens.curve,
            child: FractionallySizedBox(
              widthFactor: 1 / n,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: c.background,
                  borderRadius: BorderRadius.circular(height * 0.24),
                  boxShadow: [
                    BoxShadow(
                      color: c.foreground.withValues(alpha: 0.10),
                      blurRadius: 6,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (final (i, label) in labels.indexed)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == index,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (i == index) return;
                        Haptics.selection();
                        onChanged(i);
                      },
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: MotionTokens.fast,
                          style: DefaultTextStyle.of(context).style.copyWith(
                            fontSize: 14,
                            fontWeight: i == index
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: i == index
                                ? c.foreground
                                : c.mutedForeground,
                          ),
                          child: Text(label, maxLines: 1),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
