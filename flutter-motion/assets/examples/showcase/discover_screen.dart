// A deck of cards to flick through: the top card follows the finger and
// tilts, a stamp fades in to say what letting go will do, and the cards
// behind step forward.
import 'package:flutter/material.dart';

import '../motion_kit/motion_kit.dart';
import 'parts.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});
  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  static const _trips = [
    ('Lake Aster', '2 h by train', 'Cabins from \$84'),
    ('Port Lunet', '1 h 20 by ferry', 'Rooms from \$110'),
    ('Red Mesa', '3 h by car', 'Camps from \$32'),
    ('Nordvik', 'Night train', 'Cabins from \$140'),
    ('Green Hollow', '50 min by bus', 'Huts from \$48'),
  ];

  var _deck = SwipeDeckController();
  int _round = 0;
  int _seen = 0;
  final _sides = <SwipeSide>[];
  int get _saved => _sides.where((s) => s == SwipeSide.right).length;

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final left = _trips.length - _seen;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: arriveInTurn([
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  const BackRound(),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 8, 14, 8),
                    decoration: BoxDecoration(
                      color: cardColor(context),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      children: [
                        LiveGlyph(
                          Glyph.heart,
                          size: 18,
                          selected: _saved > 0,
                          play: _saved,
                          color: _saved > 0 ? const Color(0xFFF43F5E) : null,
                        ),
                        const SizedBox(width: 6),
                        PopOnChange(
                          value: _saved,
                          child: Text(
                            '$_saved saved',
                            style: context.figures.copyWith(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: c.foreground,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Text('Weekend trips', style: context.display),
                  ),
                  SwapIn(
                    child: Text(
                      left > 0 ? '$left left' : 'None left',
                      key: ValueKey(left),
                      style: context.caption.copyWith(fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 34),
                child: SwipeDeck(
                  key: ValueKey(_round),
                  controller: _deck,
                  itemCount: _trips.length,
                  onSwiped: (i, side) => setState(() {
                    _seen = i + 1;
                    _sides.add(side);
                  }),
                  overlayBuilder: (context, pull) => Align(
                    alignment: pull > 0
                        ? Alignment.topLeft
                        : Alignment.topRight,
                    child: Padding(
                      padding: const EdgeInsets.all(26),
                      child: Opacity(
                        opacity: pull.abs(),
                        child: Transform.rotate(
                          angle: pull > 0 ? -0.2 : 0.2,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.white, width: 3),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              pull > 0 ? 'SAVE' : 'SKIP',
                              style: context.heading.copyWith(
                                color: Colors.white,
                                fontSize: 26,
                                letterSpacing: 2,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  empty: EmptyState(
                    glyph: Glyph.pin,
                    title: 'That is every trip',
                    message: 'You saved $_saved. New places arrive on Friday.',
                    action: FilledButton(
                      onPressed: () => setState(() {
                        _deck = SwipeDeckController();
                        _round++;
                        _seen = 0;
                        _sides.clear();
                      }),
                      child: const Text('Look again'),
                    ),
                  ),
                  itemBuilder: (context, i) => _TripCard(i, _trips[i]),
                ),
              ),
            ),
            AnimatedOpacity(
              opacity: left > 0 ? 1 : 0,
              duration: MotionTokens.normal,
              child: IgnorePointer(
                ignoring: left == 0,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      RoundButton(
                        label: 'Skip',
                        size: 64,
                        onTap: () => _deck.swipe(SwipeSide.left),
                        child: const Icon(Icons.close_rounded),
                      ),
                      const SizedBox(width: 18),
                      RoundButton(
                        label: 'Undo',
                        size: 48,
                        onTap: _seen == 0
                            ? null
                            : () {
                                _deck.undo();
                                setState(() {
                                  _seen--;
                                  _sides.removeLast();
                                });
                              },
                        child: const Icon(Icons.undo_rounded),
                      ),
                      const SizedBox(width: 18),
                      RoundButton(
                        label: 'Save',
                        size: 64,
                        filled: true,
                        onTap: () => _deck.swipe(SwipeSide.right),
                        child: const LiveGlyph(
                          Glyph.heart,
                          size: 28,
                          selected: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard(this.index, this.trip);
  final int index;
  final (String, String, String) trip;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(34),
      boxShadow: const [
        BoxShadow(
          color: Color(0x26000000),
          blurRadius: 30,
          offset: Offset(0, 16),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(34),
      child: Stack(
        fit: StackFit.expand,
        children: [
          LandscapeArt(index),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.center,
                end: Alignment.bottomCenter,
                colors: [Color(0x00000000), Color(0x99000000)],
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  trip.$1,
                  style: context.display.copyWith(
                    color: Colors.white,
                    fontSize: 34,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const LiveGlyph(
                      Glyph.clock,
                      size: 16,
                      color: Colors.white70,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      trip.$2,
                      style: context.body.copyWith(color: Colors.white70),
                    ),
                    const Spacer(),
                    Text(
                      trip.$3,
                      style: context.body.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
