// A product page: a header that folds into a bar, sections that arrive as
// they scroll in, a picture that drifts, a card that flips, a price that
// rolls and a button that becomes its result.
import 'package:flutter/material.dart';

import '../motion_kit/motion_kit.dart';
import 'parts.dart';

class PrintShopScreen extends StatefulWidget {
  const PrintShopScreen({super.key});
  @override
  State<PrintShopScreen> createState() => _PrintShopScreenState();
}

class _PrintShopScreenState extends State<PrintShopScreen> {
  static const _prices = [2800, 4800, 7200];
  static const _frames = [
    ('Oak', Color(0xFFC9A26B)),
    ('Black', Color(0xFF1B1B1E)),
    ('White', Color(0xFFF4F1EA)),
  ];

  int _size = 1;
  int _frame = 0;
  int _count = 1;
  int _bag = 0;
  bool _flipped = false;
  bool _liked = false;

  int get _total => _prices[_size] * _count;

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    return Scaffold(
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              CollapsingHeader(
                title: 'Morning Forms',
                subtitle: 'Studio Halden · Print no. 4',
                expandedHeight: 400,
                background: const PosterArt(0, cells: 4),
                leading: const BackRound(),
                trailing: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    RoundButton(
                      label: 'Bag',
                      onTap: () {},
                      child: LiveGlyph(Glyph.bag, size: 21, play: _bag),
                    ),
                    if (_bag > 0)
                      Positioned(
                        right: -2,
                        top: -2,
                        child: PopOnChange(
                          value: _bag,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE4572E),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '$_bag',
                              style: context.figures.copyWith(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 130),
                sliver: SliverList.list(
                  children: [
                    ...arriveInTurn([
                      Row(
                        children: [
                          AnimatedNumber(
                            value: _prices[_size],
                            format: money,
                            style: context.figures.copyWith(
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.8,
                              color: c.foreground,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text('Free delivery', style: context.caption),
                          const Spacer(),
                          LikeButton(
                            liked: _liked,
                            onChanged: (v) => setState(() => _liked = v),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text('Size', style: context.caption),
                      const SizedBox(height: 8),
                      SlidingSegments(
                        labels: const ['A4', 'A3', 'A2'],
                        index: _size,
                        onChanged: (i) => setState(() => _size = i),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SwapIn(
                                  child: Text(
                                    'Frame: ${_frames[_frame].$1}',
                                    key: ValueKey(_frame),
                                    style: context.caption,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    for (var i = 0; i < _frames.length; i++)
                                      _Swatch(
                                        color: _frames[i].$2,
                                        label: _frames[i].$1,
                                        selected: _frame == i,
                                        onTap: () => setState(() => _frame = i),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          CountStepper(
                            value: _count,
                            min: 1,
                            max: 9,
                            onChanged: (v) => setState(() => _count = v),
                          ),
                        ],
                      ),
                      const SizedBox(height: 26),
                    ]),
                    RevealOnScroll(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('About this print', style: context.heading),
                          const SizedBox(height: 8),
                          Text(
                            'Cut paper shapes, arranged by hand and printed '
                            'on heavy cotton stock. Each print is signed and '
                            'numbered on the back.',
                            style: context.body.copyWith(
                              color: c.mutedForeground,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    RevealOnScroll(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(26),
                        child: const SizedBox(
                          height: 230,
                          child: Parallax(shift: 46, child: _RoomScene()),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    RevealOnScroll(
                      child: Pressable(
                        haptic: true,
                        onTap: () => setState(() => _flipped = !_flipped),
                        child: SizedBox(
                          height: 168,
                          child: FlipCard(
                            flipped: _flipped,
                            front: const _Facts(
                              title: 'The details',
                              hint: 'Tap to turn over',
                              rows: [
                                ('Paper', '300 gsm cotton'),
                                ('Ink', 'Archival pigment'),
                                ('Edition', '120 prints'),
                              ],
                            ),
                            back: const _Facts(
                              dark: true,
                              title: 'Looking after it',
                              hint: 'Tap to turn back',
                              rows: [
                                ('Light', 'Away from direct sun'),
                                ('Clean', 'Dry cloth only'),
                                ('Returns', 'Within 30 days'),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),
                    RevealOnScroll(
                      child: Text(
                        'More from the studio',
                        style: context.heading,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (var i = 0; i < 3; i++) ...[
                          if (i > 0) const SizedBox(width: 12),
                          Expanded(
                            child: RevealOnScroll(
                              index: i,
                              child: Pressable(
                                onTap: () {},
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    AspectRatio(
                                      aspectRatio: 0.78,
                                      child: PosterArt(i + 2, radius: 18),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      ['Tide Table', 'Soft Machine', 'Fern'][i],
                                      style: context.body.copyWith(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                      ),
                                    ),
                                    Text(
                                      money([3600, 5200, 4400][i]),
                                      style: context.caption,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: MediaQuery.paddingOf(context).bottom + 14,
            child: FadeSlideIn(
              index: 6,
              child: Frosted(
                borderRadius: BorderRadius.circular(32),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
                  child: Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Total',
                            style: context.caption.copyWith(fontSize: 12),
                          ),
                          AnimatedNumber(
                            value: _total,
                            format: money,
                            style: context.figures.copyWith(
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                              color: c.foreground,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: ResultButton(
                          label: 'Add to bag',
                          icon: const LiveGlyph(Glyph.bag, size: 20),
                          onPressed: () async {
                            await Future<void>.delayed(
                              const Duration(milliseconds: 500),
                            );
                            if (mounted) setState(() => _bag += _count);
                            return 'In your bag';
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.color,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final Color color;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    scale: 0.88,
    haptic: true,
    semanticLabel: label,
    onTap: onTap,
    child: AnimatedContainer(
      duration: MotionTokens.normal,
      // No overshoot: padding must never go below zero.
      curve: MotionTokens.curve,
      margin: const EdgeInsets.only(right: 10),
      padding: EdgeInsets.all(selected ? 4 : 0),
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected
              ? context.mc.foreground
              : context.mc.foreground.withValues(alpha: 0.12),
          width: selected ? 2 : 1,
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    ),
  );
}

/// The print on a wall, above a bench.
class _RoomScene extends StatelessWidget {
  const _RoomScene();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: Color(0xFFD9D2C3),
    child: Stack(
      children: [
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 86,
          child: ColoredBox(color: Color(0xFFB9A98F)),
        ),
        Positioned(
          left: 34,
          right: 34,
          bottom: 62,
          height: 16,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Color(0xFF6B4F3A),
              borderRadius: BorderRadius.all(Radius.circular(4)),
            ),
          ),
        ),
        Align(
          alignment: Alignment(0, -0.25),
          child: SizedBox(
            width: 120,
            height: 156,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0xFFC9A26B),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x40000000),
                    blurRadius: 18,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: Padding(padding: EdgeInsets.all(7), child: PosterArt(0)),
            ),
          ),
        ),
      ],
    ),
  );
}

class _Facts extends StatelessWidget {
  const _Facts({
    required this.title,
    required this.hint,
    required this.rows,
    this.dark = false,
  });
  final String title, hint;
  final List<(String, String)> rows;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final fg = dark ? c.onPrimary : c.foreground;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
      decoration: BoxDecoration(
        color: dark ? c.primary : cardColor(context),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(title, style: context.heading.copyWith(color: fg)),
              ),
              Text(
                hint,
                style: context.caption.copyWith(
                  color: fg.withValues(alpha: 0.5),
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const Spacer(),
          for (final r in rows)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Text(
                    r.$1,
                    style: context.caption.copyWith(
                      color: fg.withValues(alpha: 0.55),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    r.$2,
                    style: context.body.copyWith(
                      color: fg,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
