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
}
