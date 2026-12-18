// The front door to the example screens. Run it with:
//
//   void main() => runApp(const ShowcaseApp());
import 'package:flutter/material.dart';

import '../motion_gallery.dart';
import '../motion_kit/motion_kit.dart';
import 'discover_screen.dart';
import 'parts.dart';
import 'passcode_screen.dart';
import 'player_screen.dart';
import 'print_shop_screen.dart';
import 'tasks_screen.dart';
import 'wallet_screen.dart';

class ShowcaseApp extends StatelessWidget {
  const ShowcaseApp({super.key, this.fontFamily});
  final String? fontFamily;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: showcaseTheme(fontFamily: fontFamily),
    darkTheme: showcaseTheme(
      brightness: Brightness.dark,
      fontFamily: fontFamily,
    ),
    home: const ShowcaseHome(),
  );
}

class ShowcaseHome extends StatelessWidget {
  const ShowcaseHome({super.key});

  @override
  Widget build(BuildContext context) {
    final entries = <(String, String, Widget, WidgetBuilder)>[
      (
        'Wallet',
        'Rolling balance, a chart that draws, slide to send',
        const _Tile(child: _MiniLine()),
        (_) => const WalletScreen(),
      ),
      (
        'Player',
        'Covers with depth, play that becomes pause, a heart that bursts',
        const _Tile(child: PosterArt(2, cells: 2)),
        (_) => const PlayerScreen(),
      ),
      (
        'Tasks',
        'Ticks that draw, rows that slide aside, a button that blooms',
        const _Tile(child: Center(child: CheckMark(done: true, size: 30))),
        (_) => const TasksScreen(),
      ),
      (
        'Print shop',
        'A folding header, sections that arrive on scroll, a card that flips',
        const _Tile(child: PosterArt(0, cells: 2)),
        (_) => const PrintShopScreen(),
      ),
      (
        'Passcode',
        'Words that arrive, dots that pop, a shake for wrong',
        const _Tile(child: Center(child: LiveGlyph(Glyph.lock, size: 28))),
        (_) => const PasscodeScreen(),
      ),
      (
        'Trips',
        'A deck of cards to flick through, with undo',
        const _Tile(child: LandscapeArt(0)),
        (_) => const DiscoverScreen(),
      ),
      (
        'Every piece',
        'The whole kit on one page',
        const _Tile(child: Center(child: LiveGlyph(Glyph.sparkles, size: 28))),
        (_) => const MotionGallery(),
      ),
    ];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 40),
          children: arriveInTurn([
            WordReveal(
              'Motion kit',
              style: context.display.copyWith(fontSize: 40),
            ),
            const SizedBox(height: 6),
            Text(
              'Six small apps built with the kit. Open one and press things.',
              style: context.caption.copyWith(fontSize: 15),
            ),
            const SizedBox(height: 22),
            for (final e in entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Builder(
                  builder: (context) => Pressable(
                    haptic: true,
                    onTap: () =>
                        Navigator.of(context)
                            .push(MaterialPageRoute<void>(builder: e.$4)),
                    child: Panel(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          e.$3,
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(e.$1, style: context.heading),
                                const SizedBox(height: 2),
                                Text(e.$2, style: context.caption),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: context.mc.mutedForeground,
                          ),
                        ],
                      ),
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

class _Tile extends StatelessWidget {
  const _Tile({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: Container(
      width: 64,
      height: 64,
      color: context.mc.muted.withValues(alpha: 0.6),
      child: child,
    ),
  );
}

class _MiniLine extends StatelessWidget {
  const _MiniLine();
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.fromLTRB(10, 14, 10, 10),
    child: LiveLine(
      values: [2, 3, 2.4, 4, 3.6, 5.4, 6],
      height: 40,
      fill: false,
    ),
  );
}
