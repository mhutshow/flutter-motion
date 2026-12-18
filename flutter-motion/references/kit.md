# The kit

Everything in `assets/motion_kit/`, grouped by the moment it serves. One
import brings it all in: `import 'motion_kit/motion_kit.dart';`.
`assets/examples/motion_gallery.dart` shows each one working, and
`assets/examples/showcase/` uses them in six whole screens.

## Contents
- Files
- Foundations: tokens, haptics, reduce-motion, colours
- Arrive
- Press
- Icons that move
- Values that change
- Finish
- Running
- Navigation: bottom bar, segments
- Bloom: action button, screen opening
- Empty, loading, error, expanding
- Charts
- Things the finger moves: slide to confirm, card deck, swipe actions
- Two-state controls: morphing icons, like, switch, flip
- Scrolling: reveal, parallax, folding header
- Pagers: depth carousel, dots
- Text and number entry: word reveal, stepper, passcode
- Changing screens, and the banner
- Bigger pieces: hold-to-talk, built-from bar
- Surfaces
- Using the kit with stock Material widgets

## Files

| File | Holds | Needs |
|---|---|---|
| `motion_colors.dart` | `MotionColors`, `context.mc` | nothing |
| `motion.dart` | `MotionTokens`, `Haptics`, `Pressable`, `PressScale`, `PressSignal`, `reduceMotionOf`, `FadeSlideIn`, `arriveInTurn`, `Pulse`, `AnimatedNumber`, `SwapIn`, `Frosted` | colours |
| `live_glyph.dart` | `Glyph`, `LiveGlyph`, `LiveIcon`, `IconMotion`, `MotionIcon`, `glyphFor` | motion |
| `live_icons.dart` | `CheckMark`, `StrikeText`, `TimerGlyph`, `ProgressRing`, `PopOnChange`, `DelayedSpinner`, `showSentMoment`, `showStampMoment` | motion, glyph, `stamp.dart` |
| `stamp.dart` | `Stamp`, `StampTone` | motion |
| `live_text.dart` | `RollingText`, `PulseDot` | motion |
| `result_button.dart` | `ResultButton` | motion |
| `navigation.dart` | `FloatingTabBar`, `TabDestination`, `SlidingSegments` | motion, glyph |
| `bloom.dart` | `BloomFab`, `BloomAction`, `BloomRoute` | motion, glyph |
| `empty_state.dart` | `EmptyState` | motion, glyph |
| `feedback.dart` | `Shake`, `ExpandSection`, `Skeleton` | motion |
| `charts.dart` | `LiveBars`, `LiveLine` | motion |
| `gestures.dart` | `SlideToConfirm`, `SwipeDeck`, `SwipeDeckController`, `SwipeSide`, `SwipeActions`, `SwipeAction` | motion, `live_icons.dart` |
| `morph.dart` | `MorphIcon`, `Morph`, `LikeButton`, `LiveSwitch`, `FlipCard`, `Sheen` | motion, glyph |
| `scroll.dart` | `RevealOnScroll`, `Parallax`, `CollapsingHeader` | motion |
| `carousel.dart` | `DepthCarousel`, `PageDots` | motion |
| `inputs.dart` | `WordReveal`, `CountStepper`, `PinDots`, `NumberPad` | motion, `feedback.dart` |
| `transitions.dart` | `MotionRoute`, `TopBanner` | motion |
| `built_from_bar.dart` | `BuiltFromBar`, `TypeIn`, `builtFromLine`, `filledLine` | motion, glyph |
| `hold_to_talk.dart` | `HoldToTalkBar`, `HoldRecorder` | motion, glyph |

Every file also needs `motion_colors.dart`. `motion_kit.dart` exports them
all; if you copy only some files, remove the exports you did not take.

No packages are required. The kit uses Cupertino icons in a few places, which
ship with Flutter (`cupertino_icons` in `pubspec.yaml`, there by default).

## Foundations

**`MotionTokens`**: `fast` 160 ms, `normal` 280 ms, `slow` 420 ms, `curve`
(ease-out cubic), `spring` (ease-out back). Use these instead of new numbers
so the app keeps one rhythm.

**`Haptics`**: `selection()` for tabs and pickers, `light()` for a press that
changes something, `medium()` for a firm start (recording), `success()` for a
finished action, `rigid()` for a stamp landing.

**`reduceMotionOf(context)`**: true when the system asks for less motion.
Check it in any new animated widget and jump to the end state.

**`context.mc`**: the nine colours the kit draws with, taken from the app's
`ColorScheme`. If the app has its own tokens, edit `MotionColors.of` once.

## Arrive

```dart
ListView(children: arriveInTurn([header, card, list, footer]));
```
`arriveInTurn` wraps each child in a `FadeSlideIn` with its index. Children
fade, rise and grow into place one beat apart, but only while the route is
opening. Layout helpers (`SizedBox`, `Spacer`, `Expanded`, `Flexible`,
`Positioned`) pass through untouched, so it is safe in a `Column` or `Stack`.
A child's key is carried up to its wrapper. Use `FadeSlideIn(index: n, child: ...)` directly for hand-placed
pieces.

When the content of a screen is replaced without a route change (switching a
filter or a segment), call `FadeSlideIn.arriveAgain(context)` before
`setState` so the new rows arrive in turn, and give each row a `ValueKey` of
its id (`arriveInTurn` keeps it), so rows that are new play and rows that
stayed do not.

Icons can arrive too: `LiveGlyph(Glyph.camera, arrive: 2)` plays its move two
beats in. Good for an empty state's icon.

## Press

```dart
Pressable(onTap: open, haptic: true, child: card)
```
Use instead of `InkWell` or a bare `GestureDetector` on cards, rows, tiles and
custom buttons. It shrinks (`scale`, default 0.97; use 0.9 for small round
buttons), dims, supports `onLongPress`, and takes a `semanticLabel`.

Any `LiveGlyph` or `LiveIcon` inside a `Pressable` plays its own move when
pressed, with no wiring: `Pressable` publishes a `PressSignal` they listen to.

`PressScale` gives only the shrink, for wrapping an existing Material button.

## Icons that move

**`LiveGlyph(Glyph.x, {size, color, selected, play, arrive, playOnPress})`**
is an icon drawn in code that has its own small movement: the camera's
shutter blinks, the paper plane darts, the pencil writes, the clock's hands
sweep. 31 are included: briefcase, paperwork, person, camera, mic, report,
steps, plus, photos, signature, send, trash, pencil, calendar, clock, lock,
search, card, people, tag, envelope, pin, sparkles, seal, box, bag, coin,
bell, heart, home, gear.

Colour comes from `color`, else the surrounding `IconTheme`, else the text
colour, so it behaves like `Icon` inside app bars, nav bars and buttons.

- `selected: true` fills it in solid (current tab, something switched on).
- Changing `play` to a new value plays the move again.
- `playOnPress: false` for tab bars, where selection should drive the move.

```dart
// Tab bar item
LiveGlyph(Glyph.briefcase, selected: index == 0, playOnPress: false)
```

**`LiveIcon(icon, motion: IconMotion.ring | hop | nudge)`** gives any stock
icon one of three generic moves on press. Use for icons the kit has not drawn.

**`MotionIcon(icon)`** is a drop-in for `Icon(...)`: it shows the drawn glyph when
the kit has one for that Cupertino icon, else the stock icon. Replacing
`Icon(` with `MotionIcon(` across a project upgrades every mapped icon at once.
Extend the `_drawn` map in `live_glyph.dart` to map more (Material icons
included).

Need an icon that is not in the set? See "A new drawn icon" in `recipes.md`.

## Values that change

| Widget | Use for |
|---|---|
| `AnimatedNumber(value: cents, format: money)` | Totals and counts that roll to the new value |
| `RollingText('01:24', style: mono)` | Clocks and timers; each digit rolls up as it changes |
| `PopOnChange(value: count, child: badge)` | A quick pop when a count or selection changes |
| `SwapIn(child: KeyedSubtree(key: ValueKey(status), child: pill))` | Status pills and labels that cross-fade with a small scale |
| `ProgressRing(value: 0.4)` | Progress through a short list; becomes a tick at 100% |

Give number text `fontFeatures: [FontFeature.tabularFigures()]`.

## Finish

| Widget | Use for |
|---|---|
| `CheckMark(done: bool, square: bool)` | Tick boxes; the tick draws itself. Size never changes when ticked |
| `StrikeText('Buy tiles', struck: done, style:, struckColor:)` | A line that draws through a finished item. Give `style` an explicit `color`, or the unstruck text will not show |
| `ResultButton(label: 'Send', onPressed: () async => 'Sent to Jamie')` | A button that becomes its result. Return null to leave it unchanged. `quiet: true` gives an outlined secondary look; `initialDone: 'Sent to Jamie'` starts it done when reopening something already sent |
| `showStampMoment(context, 'Paid')` | A rubber stamp drops onto the screen once, with a knock. For the rare big moments |
| `Stamp(label: 'APPROVED', animate: true)` | The stamp inline, on a document |
| `showSentMoment(Overlay.of(context, rootOverlay: true))` | A paper plane leaves once the app is back in front, after handing off to another app |

Pick one finish per action. A button result, or a stamp, not both. After a
stamp, the button that caused it should simply sit in its done state (plain
text such as "Paid $14.00" and an Undo), not animate a second time.

## Running

| Widget | Use for |
|---|---|
| `Pulse(color: c, child: dot)` | A soft ring breathing around something live |
| `PulseDot(color: red)` | The small "recording / live" dot |
| `TimerGlyph(running: bool)` | A stopwatch whose hand sweeps while running |
| `DelayedSpinner()` | A spinner that only shows if the wait is long enough to notice |

These loop, so show them only while the thing is truly running, and remove
them (not hide them) when it stops, or tests using `pumpAndSettle` will hang.

## Navigation

**`FloatingTabBar`**: a frosted bar that floats above the content. A soft
pill slides under the selected destination, its icon fills in and plays once,
and each change gives a selection tick.

```dart
Scaffold(
  extendBody: true,                       // content runs under the bar
  bottomNavigationBar: FloatingTabBar(
    index: tab,
    onSelect: (i) => setState(() => tab = i),
    destinations: const [
      TabDestination(label: 'Orders', glyph: Glyph.box),
      TabDestination(label: 'Alerts', glyph: Glyph.bell),
      TabDestination(label: 'More', icon: Icons.more_horiz),
    ],
  ),
)
```
Two to five destinations. Give scrolling content about 100 px of bottom
padding so the last row clears the bar. Cross-fade the tab bodies rather
than sliding them.

**`SlidingSegments(labels:, index:, onChanged:)`**: a segmented control whose
thumb slides to the chosen segment. For filters such as Active / Done.

## Bloom

**`BloomFab`**: a round action button that blooms. A glow opens out from the
button, the screen behind fades, the plus turns into a cross, and the actions
rise out one after another, nearest first. Choosing one, tapping outside or
tapping the button folds it back.

```dart
floatingActionButton: BloomFab(
  actions: [
    BloomAction(label: 'Photo', glyph: Glyph.camera, onTap: takePhoto),
    BloomAction(label: 'Voice note', glyph: Glyph.mic, onTap: record),
    BloomAction(label: 'New order', glyph: Glyph.box, onTap: newOrder),
  ],
)
```
- Two to five actions; with more, open a sheet instead.
- With one obvious action pass `onTap` and no `actions`: the button presses
  and answers with a single bloom ring.
- Above a `FloatingTabBar`, pad the button up by about 76 px, or put it in a
  `Row` beside the bar.

**`BloomRoute`**: opens a screen by blooming it out of the thing that was
tapped, and folds it back there on the way out.

```dart
Navigator.push(context, BloomRoute.from(buttonContext, (_) => const NewOrder()));
```
`buttonContext` must belong to the tapped widget (wrap it in a `Builder`),
or pass `origin:` in screen coordinates. Use it for "create" flows started
from a round button; use the normal page push for moving deeper into a list.

## Empty, loading, error, expanding

| Widget | Use for |
|---|---|
| `EmptyState(title:, message:, glyph:, action:)` | A screen or tab with nothing yet. The icon plays once as it arrives; `message` says how things get here; `action` is the button that fixes it |
| `Skeleton(width:, height:)` | Grey placeholders with a slow sheen while content loads. They loop, so remove them the moment content arrives (swap with `SwapIn`) |
| `Shake(trigger: attempts, child: field)` | A short "no" when something is wrong: bad code, missing field. Change `trigger` to shake again |
| `ExpandSection(title:, child:)` | A section that opens and closes smoothly with a turning chevron. Its child is not built while closed |

## Charts

**`LiveLine(values:, height:, color:, fill:)`**: a line chart that draws
itself from the left with a soft fill, and lands a dot on the last point.
Pass a new list and the line bends to the new shape (a new list object, not
the same one changed in place).

**`LiveBars(values:, labels:, selected:, onSelect:, format:)`**: bars that
grow from the baseline one after another, and move to new heights when the
values change. With `selected` set, that bar takes the primary colour and
its value appears above it; the rest go quiet.

```dart
LiveBars(
  values: week,
  labels: const ['M', 'T', 'W', 'T', 'F', 'S', 'S'],
  selected: day,
  onSelect: (i) => setState(() => day = i),
  format: (v) => '\$${v.round()}',
)
```
Both are for a glanceable trend inside a screen. For axes, zoom or many
series use a chart package and keep these for the summary.

## Things the finger moves

The rule for all three: while the finger is down the thing follows it
exactly, with no easing. Animation starts only when it lets go.

**`SlideToConfirm(label:, onConfirmed:)`**: a knob dragged across a track,
for actions that must not happen by accident (pay, send, delete for good).
Let go early and it springs back. At the end it shows a spinner while
`onConfirmed` runs, then the whole track becomes the result.

```dart
SlideToConfirm(
  label: 'Slide to send',
  onConfirmed: () async {
    final ok = await pay();
    return ok ? 'Sent to Leo' : null;   // null puts the knob back
  },
)
```
`initialDone: 'Sent to Leo'` starts it finished. Screen readers get it as a
button. Use it once per flow; a slider on every button is a chore.

**`SwipeDeck(itemCount:, itemBuilder:, onSwiped:, controller:, empty:, overlayBuilder:)`**:
a stack of cards to flick through. The top card follows the finger and
tilts, the cards behind step forward, and a card let go near the middle
springs back. `overlayBuilder` gets a pull from -1 to 1 to fade in a "Skip"
or "Save" mark. A `SwipeDeckController` lets buttons do the same
(`swipe(SwipeSide.right)`, `undo()`), which is also the accessible path, so
always offer the buttons. Give the deck a new `key` to start over.

**`SwipeActions(actions: [SwipeAction(label:, icon:, color:, onTap:)], child: row)`**:
a list row that slides left to uncover buttons. They grow in as they are
uncovered, a half-open row settles open or shut, and opening one row shuts
the last. Screen readers get the actions by name. Two or three actions at
most; put the destructive one last (nearest the edge).

## Two-state controls

| Widget | Use for |
|---|---|
| `MorphIcon(Morph.playPause, toggled: playing)` | An icon that turns into its opposite instead of being swapped. Also `menuClose`, `plusClose`, `arrowCheck` |
| `LikeButton(liked:, onChanged:)` | A heart that pops, opens a ring and throws a few sparks when liked. Un-liking is quiet |
| `LiveSwitch(value:, onChanged:)` | A switch whose thumb stretches as it crosses |
| `FlipCard(front:, back:, flipped:)` | A card that turns over in depth. Both faces the same size; `axis: Axis.vertical` tips it like a calendar |
| `Sheen(child:, borderRadius:)` | One band of light across a card when it arrives, or when `play` changes. For the single thing on a screen that should catch the eye |

`LikeButton` and `LiveSwitch` are controlled: change the value in
`onChanged`. Put a count beside the heart in `PopOnChange`.

## Scrolling

**`RevealOnScroll(child:)`**: the child fades, rises and settles the first
time it scrolls into view, once. Use it for the sections of a long page that
start below the first screen; the first screen itself uses `arriveInTurn`.
`index` staggers things that sit side by side.

**`Parallax(child:, shift:)`**: a picture that drifts more slowly than the
page as it scrolls past. Give it a fixed size (`SizedBox`, `AspectRatio`);
the child is laid out `shift` pixels taller at each end.

**`CollapsingHeader(title:, subtitle:, background:, leading:, trailing:)`**:
a sliver for the top of a `CustomScrollView`. The picture drifts up and
fades, the large title shrinks into a bar, and the bar frosts over.

```dart
CustomScrollView(slivers: [
  CollapsingHeader(title: 'Kyoto', subtitle: 'Three days', background: picture),
  SliverList.list(children: sections),
])
```

## Pagers

**`DepthCarousel(itemCount:, itemBuilder: (context, i, offset) => ..., controller:)`**:
cards in a row with depth: the middle one full size, neighbours smaller and
dimmer, coming forward as they are dragged in. `offset` tells each card how
far it is from the middle, for drifting what is inside.

**`PageDots(count:, controller:)`**: dots under any `PageView`. The current
one stretches into a short bar and the stretch travels with the finger.
Share one `PageController` between the pager and the dots (for
`DepthCarousel`, create it with the same `viewportFraction`, 0.74 by default).

## Text and number entry

| Widget | Use for |
|---|---|
| `WordReveal('Welcome back, Maya', style:)` | A headline that arrives word by word, once. For the one line that sets the tone of a screen, never body text |
| `CountStepper(value:, onChanged:, min:, max:)` | Minus, number, plus. The number rolls up when it grows and down when it shrinks; the buttons dim at the limits |
| `PinDots(length:, filled:, error:, success:)` | Passcode dots: each pops as it fills, the row shakes when `error` changes, and turns green on `success` |
| `NumberPad(onDigit:, onDelete:, corner:)` | Keys that light and shrink under the finger. Pair with `PinDots` |

## Changing screens

Pick the transition by what the move means, and use the same one for the
same kind of move across the app:

| Route | The move |
|---|---|
| Platform push (`MaterialPageRoute`, `CupertinoPageRoute`) | Going deeper: list to detail. Keep this for most navigation, it carries the back swipe |
| `MotionRoute.sharedAxis((_) => Step2())` | The next step of the same task |
| `MotionRoute.fadeThrough((_) => Home())` | Unrelated screens: after sign-in, switching area |
| `MotionRoute.rise((_) => Compose())` | Something opened on top of where you were |
| `BloomRoute.from(context, (_) => New())` | A screen that grows out of the button that was tapped |

The screen underneath only moves when it was opened with a `MotionRoute`
too.

**`TopBanner.show(context, title:, message:, leading:)`**: a short message
that drops from the top and leaves by itself; it can be flicked away. It is
for news with no place of its own on the screen (a message arrived, the
connection came back). When the control that was pressed can show the
result, let it do that instead.

## Bigger pieces

**`HoldToTalkBar`**: a dark bar that records while held. It shows a red mic,
a clock and a live waveform, then turns into its saved state in place. Slide
up to cancel; a very short hold keeps nothing; a tap is the accessible
alternative.

```dart
HoldToTalkBar(
  recorder: myRecorder,                 // implements HoldRecorder
  savedTitle: 'Added to Kitchen repaint',
  onRecorded: (path, length) => save(path, length),
  onTap: openFullRecorder,
  onOpenSaved: openNote,
  onOpenSettings: openAppSettings,
)
```
The kit ships only the `HoldRecorder` interface, so it has no plugin
dependency. Implement it with the app's recorder. With the `record` package:
`hasPermission()`, `start()` an AAC file in the temp folder and return its
path, map `onAmplitudeChanged` dBFS to 0..1 for `levels` (treat below -50 dB
as silence), `stop()`, `cancel()`. Tests pass a fake recorder and
`now: () => tester.binding.clock.now()`.

The same shape suits any hold-to-do control (hold to confirm, hold to scan).

**`BuiltFromBar(photos:, notes:, filled: [...], animate: true)`**: sits on top
of generated content and says what it was made from, with one segment per
part showing which are filled in. With `animate` the segments fill once, in
turn. Change `builtFromLine`/`filledLine` for the app's own words.

**`TypeIn(text:, style:, onDone:)`**: text that writes itself once, then
calls `onDone` so the real editable field can take over. A tap finishes it.
Use for freshly generated text only; reopening old content should show it
as it is.

## Surfaces

**`Frosted(borderRadius:, child:)`**: frosted glass for floating bars and
controls over content.

## Using the kit with stock Material widgets

Most apps start from `ListTile`, `Checkbox`, `ElevatedButton` and
`BottomNavigationBar`. Swapping a few of them is where the feel changes:

| Stock | Use instead | Why |
|---|---|---|
| `ListTile(onTap:)` in a list | `Pressable` around a padded `Row` or card, list built with `arriveInTurn` | The row answers the finger and the list arrives |
| `Icon(...)` in key places | `LiveGlyph` or `MotionIcon` | The icon moves when pressed or selected |
| `Checkbox` | A `Pressable` row with `CheckMark` and a caption that changes | The whole row is the target and the tick draws itself |
| `BottomNavigationBar` / `NavigationBar` | `FloatingTabBar` | Sliding pill, filling icons, haptic |
| `FloatingActionButton` | `BloomFab` | Blooms into its actions, or rings on press |
| `ElevatedButton` + `SnackBar` for success | `ResultButton` | The button says what happened |
| `Center(child: Text('Nothing here'))` | `EmptyState` | Explains and offers the next step |
| `CircularProgressIndicator` | `DelayedSpinner` or `Skeleton` | Quick loads show nothing; long ones show shape |
| `Switch` | `LiveSwitch` | The thumb stretches as it crosses |
| `Dismissible` | `SwipeActions` | Named actions the person chooses, not one silent delete |
| `SliverAppBar` with `FlexibleSpaceBar` | `CollapsingHeader` | Picture drifts and fades, title shrinks into a frosted bar |
| Confirmation dialog for a payment | `SlideToConfirm` | Deliberate, and the result shows where the finger was |
| `IconButton` swapping play and pause icons | `MorphIcon` | One icon that turns into the other |
| `SnackBar` for news | `TopBanner` | Drops in where notifications come from, leaves by itself |

Keeping stock widgets is fine where they are not the focus. Inside them,
`LiveGlyph` follows `IconTheme` like `Icon` does.
