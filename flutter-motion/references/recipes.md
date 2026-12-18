# Recipes

How to build new motion in the same style as the kit, and the traps to avoid.

## Contents
- A new drawn icon
- A self-playing scene (onboarding, empty states, success screens)
- A control that changes in place
- Opening a screen with no blank frame
- Sharp, calm images
- Filter and tab changes
- Testing animated widgets
- Recording a demo clip
- Android notes

## A new drawn icon

Icons live in `live_glyph.dart` as cases of one `CustomPainter`.

1. Add a name to `enum Glyph`.
2. Add a `case Glyph.yourIcon:` in `_GlyphPainter.paint`. Draw on a 24-unit
   grid (the canvas is already scaled), stroke width 1.7, round caps and
   joins, to match the others.
3. Two inputs drive every icon:
   - `t`, 0 to 1, is the movement. **At `t == 1` the icon must be at rest**,
     exactly as it looks when still. Use `_iv(t, a, b)` to give each part its
     own slice of the run (for example the lid lifts during 0 to 0.4, drops
     during 0.5 to 0.9).
   - `fill`, 0 to 1, is outline to solid. Draw the body with the `solid`
     paint as well as `line`, and draw inner detail with `cutLine`/`cutFill`
     so it is knocked out of the solid shape (the painter uses `saveLayer`
     and `BlendMode.dstOut` for this).
4. Make the movement say what the icon is: a shutter blinks, a bell swings,
   a bin lid lifts, a plane darts and returns, a pencil scribbles a short
   line. One idea, about half a second, ending where it started.
5. Optionally map stock icons to it in `_drawn` so `MotionIcon` picks it up.
6. Add it to a test that pumps every `Glyph` at `t` 0, 0.5 and 1, outline and
   solid, to catch painting errors.

Keep the set consistent: same weight, same corner softness, same optical
size. An icon that is slightly too big or too heavy stands out more than a
missing animation.

## A self-playing scene

For onboarding slides, empty states and success screens: a small illustration
built from real UI pieces that assembles itself once: photos becoming a
report, a voice wave becoming text, a signature writing itself with a stamp,
a total counting up to "Paid".

The pattern:

```dart
// One controller for the whole scene, played once when it becomes visible.
late final _c = AnimationController(vsync: this, duration: 2600.ms);

void _play() => reduceMotionOf(context) ? _c.value = 1 : _c.forward(from: 0);

// Each piece gets its own slice of the run.
double step(double t, double from, double to, [Curve c = Curves.easeOutCubic]) =>
    c.transform(((t - from) / (to - from)).clamp(0.0, 1.0));

AnimatedBuilder(
  animation: _c,
  builder: (_, _) {
    final t = _c.value;
    final card  = step(t, 0.00, 0.25);
    final photo = step(t, 0.15, 0.40, Curves.easeOutBack);
    final text  = step(t, 0.35, 0.70);
    final badge = step(t, 0.70, 0.95, Curves.easeOutBack);
    return Stack(children: [ /* Opacity + Transform per piece */ ]);
  },
)
```

Rules that keep scenes good:
- **Play once**, when the slide becomes the active page (`didUpdateWidget`
  when `active` flips), and stay on the final frame. No loops.
- **Design on a fixed canvas** (say 340 x 380) and wrap it in a `FittedBox`,
  so it looks the same on every phone.
- **Tell one story per scene** in three or four beats, ending on the result
  the person wants (a sent report, "Paid").
- **Use the app's real pieces** (its cards, chips, type) rather than abstract
  shapes, so the scene previews the product.
- **The final frame must stand alone**, because that is all reduce-motion
  users and screenshots will see.
- Write things on with a `PathMetric`: `extractPath(0, length * progress)`
  draws a signature or a tick as if by hand.
- Count numbers up with the same `t`, with tabular figures.

## A control that changes in place

The pattern behind `HoldToTalkBar` and `ResultButton`:

1. Model the control's life as a small enum (`idle, working, done, failed`).
2. Keep the outer shape and size constant across states so nothing jumps.
3. Swap the inside with an `AnimatedSwitcher` keyed by state: fade plus a
   short upward slide (offset 0.25 to 0.35), 260 to 320 ms.
4. Change one accent to match: the leading dot turns red while recording,
   green with a tick when done.
5. On failure, return to `idle` and say why in the secondary line. Do not
   leave the control stuck in a busy state.
6. Give `Semantics` a label per state.

Before adding a dialog, toast or new screen for a result, ask whether the
control could show it this way instead.

## Opening a screen with no blank frame

A white flash between a list and its detail screen undoes everything else.

- Pass what the list already has to the next route
  (`context.push('/order/$id', extra: order)`), and render from it at once while
  the live data loads: `final order = async.value ?? (async.isLoading ? initial : null)`.
- Never return an empty `SizedBox` for "loading" at the top of a screen. Draw
  the frame (title, back button) and let the parts arrive.
- Use `DelayedSpinner` so quick loads show no spinner at all.

## Sharp, calm images

```dart
Image.file(
  file,
  cacheWidth: (slotWidth * devicePixelRatio).round(),  // decode at display size
  gaplessPlayback: true,                               // keep the old frame while the next loads
  frameBuilder: (_, child, frame, sync) => sync
      ? child
      : AnimatedOpacity(opacity: frame == null ? 0 : 1, duration: 220.ms, child: child),
)
```
Show the full-size file for hero images and a thumbnail only in small slots.
A blurry cover reads as "cheap" faster than any missing animation.

## Filter and tab changes

- Before swapping a list's content, call `FadeSlideIn.arriveAgain(context)`
  so the new rows arrive in turn, and give rows `ValueKey(id)`.
- Fade between tab bodies (an `IndexedStack` with an opacity cross-fade)
  rather than sliding whole pages.
- The selected tab's icon fills in and plays once; the others stay still.

## Testing animated widgets

- `pumpAndSettle()` waits for every animation to stop. Anything that repeats
  forever makes it time out. So: one-shot controllers only, and looping
  widgets (`Pulse`, `PulseDot`, a running timer) must be absent in tests of
  idle states, or the test should use `pump(duration)` instead.
- Do not use bare `Timer`s or `Future.delayed` for one-off delays in
  widgets; build the delay into the controller's duration (see how
  `LiveGlyph`, `FadeSlideIn` and `Stamp` fold their wait into the run).
  Pending timers fail tests on teardown. Nothing in the kit leaves one.
- Overlays (`BloomFab`, the stamp and sent moments) need an `Overlay`
  above them, which `MaterialApp` provides; pump a `MaterialApp` in tests.
- Shared mutable sample data leaks between tests; reset it in `setUp`.
- Time in widget tests is fake. A real `Stopwatch` or `DateTime.now()` will
  not advance with `tester.pump`. Take the clock as a parameter
  (`now: DateTime.now`) and pass `() => tester.binding.clock.now()` in tests.
- **Do not `await` a `StreamSubscription.cancel()` inside a widget's event
  handler.** In widget tests that future can complete outside the fake
  clock and the handler never continues. Call `.cancel().ignore()`.
- Drive long presses with `tester.startGesture`, `pump` past the long-press
  delay, `pump` the hold time, then `gesture.up()`.
- Test reduce-motion by wrapping in
  `MediaQuery(data: MediaQueryData(disableAnimations: true), ...)` and
  checking the end state is there after a single `pump`.
- When asserting "no animation ran", look only inside the widget under test;
  route transitions add their own `FadeTransition`s.

## Recording a demo clip

To show motion to someone (a pull request, a README, a client) without a
phone, record it from a widget test. `assets/examples/clip_recorder.dart`
pumps a screen 40 ms at a time and saves every frame, so the clip is smooth
whatever the machine. Copy it into `test/`, write a `clip(...)` with the
taps and drags to perform (its header shows how), run `flutter test` on that
file and join the frames with the `ffmpeg` line in the header.

- Pass the app's real font files, or all text is drawn as boxes.
- The recorder turns real shadows on; tests paint them as solid blocks
  otherwise.
- Timers and `Future.delayed` in the app advance with the pumps, but real
  network calls and platform plugins do not run. Give the screen fake data.
- A script that fails is a real bug more often than not: the recorder drives
  the screen like a person, frame by frame.

## Android notes

- Judge motion on a **release** build (`flutter build apk --release`). Debug
  builds stutter and make everything look broken.
- If someone reports "no animation on my phone", check the device first:
  Developer options animation scales, or Samsung's "Reduce animations" /
  "Remove animations". With those on, Flutter shortens animations to almost
  nothing. `adb shell settings get global animator_duration_scale` shows it.
- Motion that is subtle on iOS can vanish on a fast Android panel. Slightly
  larger offsets (20 px rise, 0.965 start scale) read on both.
- Haptics vary by device; keep them meaningful and few.
