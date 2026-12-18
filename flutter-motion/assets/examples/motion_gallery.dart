// A screen that shows every piece of the kit. Drop it into an app next to
// `motion_kit/` and open it to see (and feel) the motion before using it.
import 'dart:async';

import 'package:flutter/material.dart';

import 'motion_kit/motion_kit.dart';

class MotionGallery extends StatefulWidget {
  const MotionGallery({super.key});

  @override
  State<MotionGallery> createState() => _MotionGalleryState();
}

class _MotionGalleryState extends State<MotionGallery> {
  bool _done = false;
  bool _running = false;
  int _count = 3;
  int _money = 12000;
  int _tab = 0;
  int _bar = 0;
  int _segment = 0;
  int _wrong = 0;
  bool _loading = true;
  final _recorder = _PretendRecorder();

  @override
  void dispose() {
    _recorder.dispose();
    super.dispose();
  }

  Widget _section(String title, Widget child) => Padding(
    padding: const EdgeInsets.only(bottom: 26),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            letterSpacing: 1.1,
            fontWeight: FontWeight.w600,
            color: context.mc.mutedForeground,
          ),
        ),
        const SizedBox(height: 10),
        child,
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    return Scaffold(
      extendBody: true,
      appBar: AppBar(title: const Text('Motion kit')),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 76),
        child: BloomFab(
          actions: [
            BloomAction(label: 'Photo', glyph: Glyph.camera, onTap: () {}),
            BloomAction(label: 'Voice note', glyph: Glyph.mic, onTap: () {}),
            BloomAction(
              label: 'New screen',
              glyph: Glyph.paperwork,
              onTap: () => Navigator.push(
                context,
                BloomRoute(
                  builder: (_) => Scaffold(
                    appBar: AppBar(title: const Text('Bloomed open')),
                    body: const Center(child: Text('Back folds it away')),
                  ),
                  origin: Offset(
                    MediaQuery.sizeOf(context).width - 50,
                    MediaQuery.sizeOf(context).height - 150,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: FloatingTabBar(
        index: _bar,
        onSelect: (i) => setState(() => _bar = i),
        destinations: const [
          TabDestination(label: 'Home', glyph: Glyph.home),
          TabDestination(label: 'Paperwork', glyph: Glyph.paperwork),
          TabDestination(label: 'People', glyph: Glyph.people),
          TabDestination(label: 'Account', glyph: Glyph.person),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
        children: arriveInTurn([
          _section(
            'Drawn icons: tap one, tap a tab',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final g in Glyph.values)
                      Pressable(
                        onTap: () {},
                        scale: 0.9,
                        child: Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: c.muted,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Center(child: LiveGlyph(g, size: 22)),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (final (i, g) in const [
                      Glyph.briefcase,
                      Glyph.paperwork,
                      Glyph.person,
                    ].indexed)
                      Expanded(
                        child: Pressable(
                          onTap: () => setState(() => _tab = i),
                          haptic: true,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: LiveGlyph(
                              g,
                              selected: _tab == i,
                              playOnPress: false,
                              color: _tab == i
                                  ? c.foreground
                                  : c.mutedForeground,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          _section(
            'Segments, a shake for "no", a section that opens',
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SlidingSegments(
                  labels: const ['Active', 'Done', 'Archived'],
                  index: _segment,
                  onChanged: (i) => setState(() => _segment = i),
                ),
                const SizedBox(height: 12),
                Shake(
                  trigger: _wrong,
                  child: OutlinedButton(
                    onPressed: () => setState(() => _wrong++),
                    child: const Text('Wrong code: tap to shake'),
                  ),
                ),
                ExpandSection(
                  title: const Text(
                    'Loading placeholders',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  child: Pressable(
                    onTap: () => setState(() => _loading = !_loading),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: SwapIn(
                        child: _loading
                            ? const Column(
                                key: ValueKey('loading'),
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Skeleton(width: 180, height: 16),
                                  SizedBox(height: 8),
                                  Skeleton(height: 12),
                                  SizedBox(height: 6),
                                  Skeleton(width: 240, height: 12),
                                ],
                              )
                            : const Align(
                                key: ValueKey('loaded'),
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'Loaded. Tap to see the placeholders again.',
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          _section(
            'State changes',
            Wrap(
              spacing: 18,
              runSpacing: 14,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Pressable(
                  onTap: () => setState(() => _done = !_done),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CheckMark(done: _done, square: true),
                      const SizedBox(width: 10),
                      StrikeText(
                        'Order the flour',
                        struck: _done,
                        style: TextStyle(fontSize: 16, color: c.foreground),
                        struckColor: c.mutedForeground,
                      ),
                    ],
                  ),
                ),
                Pressable(
                  onTap: () => setState(() => _running = !_running),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TimerGlyph(running: _running),
                      const SizedBox(width: 8),
                      if (_running) PulseDot(color: c.destructive),
                    ],
                  ),
                ),
                ProgressRing(value: _count / 8),
                Pressable(
                  onTap: () => setState(() {
                    _count = _count % 8 + 1;
                    _money += 4850;
                  }),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PopOnChange(
                        value: _count,
                        child: Text(
                          '$_count of 8',
                          style: const TextStyle(fontSize: 16),
                        ),
                      ),
                      const SizedBox(width: 14),
                      AnimatedNumber(
                        value: _money,
                        format: (v) => '\$${(v / 100).toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          _section(
            'Hold to talk',
            HoldToTalkBar(
              recorder: _recorder,
              savedTitle: 'Added to Kitchen repaint',
              onRecorded: (_, _) async {},
            ),
          ),
          _section(
            'A button that becomes its result',
            ResultButton(
              label: 'Send to customer',
              icon: const Icon(Icons.send_rounded),
              onPressed: () async {
                await Future<void>.delayed(const Duration(milliseconds: 500));
                return 'Sent to Jamie';
              },
            ),
          ),
          _section(
            'A draft that shows what it was built from',
            const BuiltFromBar(
              photos: 14,
              notes: 2,
              filled: [true, true, true, false, true, true],
              animate: true,
            ),
          ),
          _section(
            'Moments',
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => showStampMoment(context, 'Paid'),
                    child: const Text('Stamp'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () =>
                        showSentMoment(Overlay.of(context, rootOverlay: true)),
                    child: const Text('Sent'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      FadeSlideIn.arriveAgain(context);
                      setState(() {});
                    },
                    child: const Text('Arrive'),
                  ),
                ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

/// Stands in for a microphone so the gallery needs no plugins.
class _PretendRecorder implements HoldRecorder {
  final _levels = StreamController<double>.broadcast();
  Timer? _timer;
  int _n = 0;

  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<String> start() async {
    _timer = Timer.periodic(const Duration(milliseconds: 80), (_) {
      _n++;
      _levels.add(0.25 + 0.6 * ((_n * 37) % 100) / 100);
    });
    return 'pretend.m4a';
  }

  @override
  Stream<double> get levels => _levels.stream;

  @override
  Future<String?> stop() async {
    _timer?.cancel();
    return 'pretend.m4a';
  }

  @override
  Future<void> cancel() async => _timer?.cancel();

  @override
  void dispose() {
    _timer?.cancel();
    _levels.close();
  }
}
