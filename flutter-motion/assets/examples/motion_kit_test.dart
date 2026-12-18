// Smoke tests for the motion kit. Copy next to the kit and fix the import.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:YOUR_APP/motion_kit/motion_kit.dart';

Widget _app(Widget child, {bool reduce = false}) => MaterialApp(
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
      child: Scaffold(body: Center(child: child)),
    ),
  ),
);

void main() {
  testWidgets('every drawn icon paints, outline and solid, and settles', (
    tester,
  ) async {
    for (final solid in [false, true]) {
      await tester.pumpWidget(
        _app(
          Wrap(
            children: [
              for (final g in Glyph.values)
                LiveGlyph(g, selected: solid, arrive: 0),
            ],
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('a screen arrives in turn and settles; layout helpers survive', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        Column(
          children: arriveInTurn([
            const Text('one'),
            const SizedBox(height: 8),
            const Text('two', key: ValueKey('two')),
            const Spacer(),
            const Text('three'),
          ]),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(FadeSlideIn), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the bottom bar moves its selection', (tester) async {
    var index = 0;
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) => FloatingTabBar(
            index: index,
            onSelect: (i) => setState(() => index = i),
            destinations: const [
              TabDestination(label: 'Home', glyph: Glyph.home),
              TabDestination(label: 'Alerts', glyph: Glyph.bell),
              TabDestination(label: 'More', icon: Icons.more_horiz),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Alerts'));
    await tester.pumpAndSettle();
    expect(index, 1);
    expect(find.bySemanticsLabel('Alerts, selected'), findsOneWidget);
  });

  testWidgets('the bloom button opens its actions and folds away', (
    tester,
  ) async {
    var picked = '';
    await tester.pumpWidget(
      _app(
        BloomFab(
          actions: [
            BloomAction(
              label: 'Photo',
              glyph: Glyph.camera,
              onTap: () => picked = 'photo',
            ),
            BloomAction(label: 'Note', icon: Icons.mic, onTap: () {}),
          ],
        ),
      ),
    );
    expect(find.text('Photo'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Photo'), findsOneWidget);
    await tester.tap(find.text('Photo'));
    await tester.pumpAndSettle();
    expect(picked, 'photo');
    expect(find.text('Photo'), findsNothing);
  });

  testWidgets('a bloom button with one job just does it', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_app(BloomFab(onTap: () => taps++)));
    await tester.tap(find.byType(BloomFab));
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('a screen blooms open and folds back', (tester) async {
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.push(
              context,
              BloomRoute.from(
                context,
                (_) => const Scaffold(body: Text('second')),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('second'), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    expect(find.text('second'), findsNothing);
  });

  testWidgets('segments, shake and an expanding section', (tester) async {
    var seg = 0;
    var wrong = 0;
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SlidingSegments(
                labels: const ['Active', 'Done'],
                index: seg,
                onChanged: (i) => setState(() => seg = i),
              ),
              Shake(
                trigger: wrong,
                child: TextButton(
                  onPressed: () => setState(() => wrong++),
                  child: const Text('try'),
                ),
              ),
              const ExpandSection(title: Text('More'), child: Text('inside')),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Done'));
    await tester.tap(find.text('try'));
    await tester.pumpAndSettle();
    expect(seg, 1);
    expect(find.text('inside'), findsNothing);
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(find.text('inside'), findsOneWidget);
  });

  testWidgets('a result button becomes its result; null leaves it alone', (
    tester,
  ) async {
    String? answer;
    await tester.pumpWidget(
      _app(ResultButton(label: 'Send', onPressed: () async => answer)),
    );
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(find.text('Send'), findsOneWidget);
    answer = 'Sent to Jamie';
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(find.text('Sent to Jamie'), findsOneWidget);
  });

  testWidgets('a stamp lands and leaves nothing pending', (tester) async {
    await tester.pumpWidget(_app(const Stamp(label: 'Paid', animate: true)));
    await tester.pumpAndSettle();
    expect(find.text('PAID'), findsOneWidget);
  });

  testWidgets('with reduce-motion on, things are simply there', (tester) async {
    await tester.pumpWidget(
      _app(
        Column(
          children: arriveInTurn([
            const EmptyState(
              title: 'No orders yet',
              glyph: Glyph.box,
              message: 'New orders show up here.',
            ),
          ]),
        ),
        reduce: true,
      ),
    );
    await tester.pump();
    expect(find.text('No orders yet'), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
  });
  testWidgets('charts grow, select and take new values', (tester) async {
    int? picked;
    Widget chart(List<double> v) => _app(
      SizedBox(
        width: 300,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LiveLine(values: v),
            LiveBars(
              values: v,
              labels: [for (var i = 0; i < v.length; i++) 'b$i'],
              selected: picked,
              onSelect: (i) => picked = i,
            ),
          ],
        ),
      ),
    );
    await tester.pumpWidget(chart(const [1, 4, 2, 6]));
    await tester.pumpAndSettle();
    await tester.tap(find.text('b2'));
    expect(picked, 2);
    await tester.pumpWidget(chart(const [5, 1, 3]));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('slide to confirm springs back early and confirms at the end', (
    tester,
  ) async {
    var confirmed = 0;
    await tester.pumpWidget(
      _app(
        SizedBox(
          width: 320,
          child: SlideToConfirm(
            label: 'Slide to pay',
            onConfirmed: () async {
              confirmed++;
              return 'Paid';
            },
          ),
        ),
      ),
    );
    final start =
        tester.getTopLeft(find.byType(SlideToConfirm)) + const Offset(30, 30);
    await tester.dragFrom(start, const Offset(90, 0));
    await tester.pumpAndSettle();
    expect(confirmed, 0);
    expect(find.text('Slide to pay'), findsOneWidget);
    await tester.dragFrom(start, const Offset(300, 0));
    await tester.pumpAndSettle();
    expect(confirmed, 1);
    expect(find.text('Paid'), findsOneWidget);
  });

  testWidgets('swipe deck: a short drag returns, a long one moves on, undo', (
    tester,
  ) async {
    final deck = SwipeDeckController();
    final gone = <(int, SwipeSide)>[];
    await tester.pumpWidget(
      _app(
        SizedBox(
          width: 300,
          height: 400,
          child: SwipeDeck(
            controller: deck,
            itemCount: 2,
            onSwiped: (i, side) => gone.add((i, side)),
            empty: const Text('none left'),
            itemBuilder: (_, i) => ColoredBox(
              color: Colors.white,
              child: Center(child: Text('card $i')),
            ),
          ),
        ),
      ),
    );
    await tester.drag(find.text('card 0'), const Offset(40, 0));
    await tester.pumpAndSettle();
    expect(gone, isEmpty);
    await tester.drag(find.text('card 0'), const Offset(220, 0));
    await tester.pumpAndSettle();
    expect(gone, [(0, SwipeSide.right)]);
    deck.swipe(SwipeSide.left);
    await tester.pumpAndSettle();
    expect(gone.last, (1, SwipeSide.left));
    expect(find.text('none left'), findsOneWidget);
    deck.undo();
    await tester.pumpAndSettle();
    expect(find.text('card 1'), findsOneWidget);
  });

  testWidgets('swipe actions open, act and close', (tester) async {
    var deleted = false;
    await tester.pumpWidget(
      _app(
        SwipeActions(
          actions: [
            SwipeAction(
              label: 'Delete',
              icon: const Icon(Icons.delete),
              onTap: () => deleted = true,
            ),
          ],
          child: const SizedBox(
            width: 300,
            height: 60,
            child: ColoredBox(color: Colors.white, child: Text('row')),
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Delete'), findsNothing);
    await tester.drag(find.text('row'), const Offset(-80, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Delete'));
    await tester.pumpAndSettle();
    expect(deleted, isTrue);
    expect(find.bySemanticsLabel('Delete'), findsNothing);
  });

  testWidgets('morph, like, switch, flip and sheen settle in both states', (
    tester,
  ) async {
    for (final on in [false, true, false]) {
      await tester.pumpWidget(
        _app(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final m in Morph.values) MorphIcon(m, toggled: on),
              LikeButton(liked: on, onChanged: (_) {}),
              LiveSwitch(value: on, onChanged: (_) {}),
              SizedBox(
                width: 100,
                height: 60,
                child: FlipCard(
                  flipped: on,
                  front: const Text('front'),
                  back: const Text('back'),
                ),
              ),
              const Sheen(child: Text('card')),
            ],
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(find.text(on ? 'back' : 'front').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('scroll pieces: reveal plays once in view, header folds', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CustomScrollView(
            slivers: [
              const CollapsingHeader(
                title: 'Kyoto',
                subtitle: 'Three days',
                background: ColoredBox(color: Colors.teal),
              ),
              SliverList.list(
                children: [
                  for (var i = 0; i < 12; i++)
                    RevealOnScroll(
                      child: SizedBox(
                        height: 160,
                        child: Parallax(child: Text('section $i')),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text('Kyoto'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('carousel and dots follow the page', (tester) async {
    final pages = PageController(viewportFraction: 0.74);
    addTearDown(pages.dispose);
    int? shown;
    await tester.pumpWidget(
      _app(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DepthCarousel(
              controller: pages,
              itemCount: 4,
              onChanged: (i) => shown = i,
              itemBuilder: (_, i, _) => Center(child: Text('cover $i')),
            ),
            PageDots(count: 4, controller: pages),
          ],
        ),
      ),
    );
    await tester.drag(find.text('cover 0'), const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(shown, 1);
  });

  testWidgets('word reveal, stepper, pin dots and pad', (tester) async {
    var count = 1;
    final typed = <int>[];
    late StateSetter set;
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, s) {
            set = s;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const WordReveal(
                  'Good to see you',
                  style: TextStyle(fontSize: 20),
                ),
                CountStepper(
                  value: count,
                  min: 1,
                  max: 2,
                  onChanged: (v) => set(() => count = v),
                ),
                PinDots(length: 4, filled: typed.length, error: typed.length),
                NumberPad(
                  keySize: 44,
                  onDigit: (n) => set(() => typed.add(n)),
                  onDelete: () => set(typed.removeLast),
                ),
              ],
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Good to see you'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('More'));
    await tester.pumpAndSettle();
    expect(count, 2);
    await tester.tap(find.bySemanticsLabel('More')); // at the limit
    await tester.pumpAndSettle();
    expect(count, 2);
    await tester.tap(find.text('7'));
    await tester.tap(find.text('0'));
    await tester.pumpAndSettle();
    expect(typed, [7, 0]);
    await tester.tap(find.bySemanticsLabel('Delete'));
    await tester.pumpAndSettle();
    expect(typed, [7]);
  });

  testWidgets('routes open and close; a banner drops in and leaves by itself', (
    tester,
  ) async {
    final nav = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: nav,
        home: const Scaffold(body: Text('home')),
      ),
    );
    for (final route in [
      MotionRoute<void>.fadeThrough((_) => const Scaffold(body: Text('next'))),
      MotionRoute<void>.sharedAxis((_) => const Scaffold(body: Text('next'))),
      MotionRoute<void>.rise((_) => const Scaffold(body: Text('next'))),
    ]) {
      nav.currentState!.push(route);
      await tester.pumpAndSettle();
      expect(find.text('next'), findsOneWidget);
      nav.currentState!.pop();
      await tester.pumpAndSettle();
      expect(find.text('home'), findsOneWidget);
    }
    TopBanner.show(tester.element(find.text('home')), title: 'Back online');
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Back online'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Back online'), findsNothing);
  });
}
