import 'package:flutter/cupertino.dart';

import 'motion_colors.dart';
import 'live_glyph.dart';
import 'motion.dart';

/// "Built from 14 photos and 2 voice notes".
String builtFromLine({required int photos, required int notes}) {
  String n(int count, String one, String many) =>
      '$count ${count == 1 ? one : many}';
  final parts = [
    if (photos > 0) n(photos, 'photo', 'photos'),
    if (notes > 0) n(notes, 'voice note', 'voice notes'),
  ];
  return parts.isEmpty
      ? 'Built from your work'
      : 'Built from ${parts.join(' and ')}';
}

/// "5 of 6 parts filled in" and what to do about it.
String filledLine({required int filled, required int total}) => filled >= total
    ? 'All $total parts filled in. Read it through, then send.'
    : '$filled of $total parts filled in. Add the rest or leave them out.';

/// Sits at the top of a report draft: what it was made from, and how much
/// of it is filled in, one segment per part of the report.
class BuiltFromBar extends StatefulWidget {
  const BuiltFromBar({
    super.key,
    required this.photos,
    required this.notes,
    required this.filled,
    this.animate = false,
  });

  final int photos;
  final int notes;

  /// One entry per part of the report, in order: has it got anything in it?
  final List<bool> filled;

  /// Fill the segments one after another, once, as the draft arrives.
  final bool animate;

  @override
  State<BuiltFromBar> createState() => _BuiltFromBarState();
}

class _BuiltFromBarState extends State<BuiltFromBar>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 260 * widget.filled.length + 200),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.animate && !reduceMotionOf(context)) {
      _c.forward();
    } else {
      _c.value = 1;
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
    final total = widget.filled.length;
    final done = widget.filled.where((f) => f).length;
    return Semantics(
      container: true,
      label:
          '${builtFromLine(photos: widget.photos, notes: widget.notes)}. '
          '${filledLine(filled: done, total: total)}',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
          decoration: BoxDecoration(
            color: c.muted,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: c.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: LiveGlyph(
                        Glyph.sparkles,
                        size: 16,
                        color: c.onPrimary,
                        selected: true,
                        arrive: widget.animate ? 1 : null,
                        playOnPress: false,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      builtFromLine(photos: widget.photos, notes: widget.notes),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              AnimatedBuilder(
                animation: _c,
                builder: (_, _) => Row(
                  children: [
                    for (var i = 0; i < total; i++) ...[
                      if (i > 0) const SizedBox(width: 4),
                      Expanded(
                        child: _Segment(
                          on: widget.filled[i],
                          // Each segment takes its own slice of the run.
                          t: Curves.easeOutCubic.transform(
                            ((_c.value * total) - i).clamp(0.0, 1.0),
                          ),
                          color: c.primary,
                          track: c.border,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 9),
              Text(
                filledLine(filled: done, total: total),
                style: TextStyle(fontSize: 13, color: c.mutedForeground),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.on,
    required this.t,
    required this.color,
    required this.track,
  });

  final bool on;
  final double t;
  final Color color;
  final Color track;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: SizedBox(
        height: 5,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: track),
            if (on)
              FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: t,
                child: ColoredBox(color: color),
              ),
          ],
        ),
      ),
    );
  }
}

/// Text that writes itself once, then hands over. A tap finishes it early.
class TypeIn extends StatefulWidget {
  const TypeIn({
    super.key,
    required this.text,
    required this.style,
    required this.onDone,
  });

  final String text;
  final TextStyle style;
  final VoidCallback onDone;

  @override
  State<TypeIn> createState() => _TypeInState();
}

class _TypeInState extends State<TypeIn> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: Duration(
      milliseconds: (widget.text.characters.length * 14).clamp(500, 2200),
    ),
  );

  @override
  void initState() {
    super.initState();
    _c
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) widget.onDone();
      })
      ..forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chars = widget.text.characters;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _c.value = 1,
      child: Semantics(
        label: widget.text,
        child: ExcludeSemantics(
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, _) => Text(
              chars.take((chars.length * _c.value).ceil()).toString(),
              style: widget.style,
            ),
          ),
        ),
      ),
    );
  }
}
