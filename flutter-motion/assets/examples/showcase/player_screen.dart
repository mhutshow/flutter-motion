// A music player: covers with depth, a play button that turns into pause,
// a heart that bursts, and a clock that only runs while the music does.
import 'package:flutter/material.dart';

import '../motion_kit/motion_kit.dart';
import 'parts.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key});
  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen>
    with SingleTickerProviderStateMixin {
  static const _tracks = [
    ('Paper Lanterns', 'Halden Park', 192),
    ('Low Tide', 'The Quiet Hours', 224),
    ('Night Bus', 'Mara Lindqvist', 178),
    ('Orange Peel', 'Soft Static', 205),
    ('Northern Line', 'Ines & the Owls', 241),
  ];

  final _pages = PageController(viewportFraction: 0.74);
  // The only thing here that keeps moving, and only while playing.
  late final _clock = AnimationController(
    vsync: this,
    duration: Duration(seconds: _tracks[0].$3),
  );
  final _liked = <int>{};
  int _index = 0;
  bool _autoplay = true;

  bool get _playing => _clock.isAnimating;

  void _toggle() => setState(() {
    if (_playing) {
      _clock.stop();
    } else {
      _clock.forward();
    }
  });

  void _show(int i) {
    final wasPlaying = _playing;
    setState(() => _index = i);
    _clock
      ..duration = Duration(seconds: _tracks[i].$3)
      ..value = 0;
    if (wasPlaying) _clock.forward();
  }

  void _step(int by) {
    final to = (_index + by).clamp(0, _tracks.length - 1);
    if (to != _index) {
      _pages.animateToPage(
        to,
        duration: MotionTokens.slow,
        curve: MotionTokens.curve,
      );
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    _clock.dispose();
    super.dispose();
  }

  static String _time(int s) =>
      '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final track = _tracks[_index];
    final liked = _liked.contains(_index);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: arriveInTurn([
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  const BackRound(),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          'PLAYING FROM',
                          style: context.caption.copyWith(
                            fontSize: 11,
                            letterSpacing: 1.2,
                          ),
                        ),
                        Text(
                          'Sunday Morning',
                          style: context.body.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  RoundButton(
                    label: 'Queue',
                    onTap: () {},
                    child: const Icon(Icons.queue_music_rounded),
                  ),
                ],
              ),
            ),
            const Spacer(),
            DepthCarousel(
              controller: _pages,
              itemCount: _tracks.length,
              height: 290,
              onChanged: _show,
              itemBuilder: (context, i, offset) => Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: PosterArt.tone(i + 1).withValues(alpha: 0.28),
                          blurRadius: 34,
                          offset: const Offset(0, 18),
                        ),
                      ],
                    ),
                    child: PosterArt(i + 1, radius: 30),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            PageDots(count: _tracks.length, controller: _pages),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 26),
              child: Row(
                children: [
                  Expanded(
                    child: SwapIn(
                      child: Align(
                        key: ValueKey(_index),
                        alignment: Alignment.centerLeft,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              track.$1,
                              style: context.display.copyWith(fontSize: 26),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              track.$2,
                              style: context.caption.copyWith(fontSize: 15),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  LikeButton(
                    size: 28,
                    liked: liked,
                    onChanged: (v) => setState(
                      () => v ? _liked.add(_index) : _liked.remove(_index),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 26),
              child: AnimatedBuilder(
                animation: _clock,
                builder: (context, _) {
                  final at = (_clock.value * track.$3).floor();
                  final times = context.figures.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: c.mutedForeground,
                  );
                  return Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: _clock.value,
                          minHeight: 5,
                          backgroundColor: c.foreground.withValues(alpha: 0.1),
                          color: c.foreground,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          RollingText(_time(at), style: times),
                          Text(_time(track.$3), style: times),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                RoundButton(
                  label: 'Previous',
                  size: 54,
                  onTap: () => _step(-1),
                  child: const Icon(Icons.skip_previous_rounded),
                ),
                const SizedBox(width: 26),
                Pressable(
                  scale: 0.9,
                  haptic: true,
                  semanticLabel: _playing ? 'Pause' : 'Play',
                  onTap: _toggle,
                  child: Container(
                    width: 80,
                    height: 80,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.primary,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: c.primary.withValues(alpha: 0.3),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: MorphIcon(
                      Morph.playPause,
                      toggled: _playing,
                      size: 34,
                      color: c.onPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 26),
                RoundButton(
                  label: 'Next',
                  size: 54,
                  onTap: () => _step(1),
                  child: const Icon(Icons.skip_next_rounded),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Panel(
                radius: 22,
                padding: const EdgeInsets.fromLTRB(18, 12, 14, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Autoplay',
                            style: context.body.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SwapIn(
                            child: Text(
                              _autoplay
                                  ? 'Similar songs keep playing'
                                  : 'Stops after this song',
                              key: ValueKey(_autoplay),
                              style: context.caption,
                            ),
                          ),
                        ],
                      ),
                    ),
                    LiveSwitch(
                      value: _autoplay,
                      onChanged: (v) => setState(() => _autoplay = v),
                    ),
                  ],
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
