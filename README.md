# flutter-motion

A Claude skill that makes Flutter apps feel smooth and alive. It gives Claude
a set of motion rules, a kit of about fifty ready-made widgets and six example
screens, so "make this app feel premium" turns into consistent, purposeful
animation instead of random effects.

No packages needed. The kit is plain Flutter: copy it into a project and use it.

<p align="center">
  <a href="demo/flutter-motion.mp4">
    <img src="demo/00-video-preview.gif" width="420" alt="Make your app come alive: a one-minute tour of the kit. Click to watch the full video.">
  </a>
  <br>
  <a href="demo/flutter-motion.mp4"><b>Watch the one-minute tour</b></a>
</p>

## Six screens built with the kit

Every clip below is one of the example screens that ship with the skill
(`flutter-motion/assets/examples/showcase/`). The blue dot is a finger.

| Wallet | Music player | To-do list |
|---|---|---|
| ![A balance that rolls up, a chart that draws itself, bars that grow, and a slide-to-send that becomes its result](demo/01-wallet.gif) | ![Album covers with depth, a play button that turns into pause, a heart that bursts](demo/02-player.gif) | ![Ticks that draw, lines that strike through, rows that slide aside, an add button that blooms](demo/03-tasks.gif) |
| Rolling balance, a chart that draws itself, bars that grow, slide to send | Covers with depth, play turning into pause, a heart that bursts, a stretching switch | Ticks that draw, rows that slide aside for actions, a button that blooms |

| Product page | Passcode | Card deck |
|---|---|---|
| ![A header that folds into a bar, a price that rolls, sections that arrive on scroll, a card that flips](demo/04-print-shop.gif) | ![A headline arriving word by word, dots that pop, a shake for the wrong code, a fade through into the app](demo/05-passcode.gif) | ![A stack of cards flicked left and right, with a stamp that fades in and an undo](demo/06-trips.gif) |
| A folding header, a rolling price, a stepper, sections arriving on scroll, a card that flips | Words that arrive, dots that pop, a shake for wrong, a fade through, a banner | Cards that follow the finger and tilt, spring back, fly off, and come back with undo |

The artwork in the examples is drawn in code, so they run with no image files.

## What is in the kit

**Arriving and pressing**
- `arriveInTurn([...])` brings a screen's sections in one after another.
- `Pressable` makes any card, row or button shrink and dim under the finger, with a haptic.
- `RevealOnScroll` plays a section in the first time it scrolls into view.

**Icons that move**
- `LiveGlyph`: 31 icons drawn in code that each play a small movement when pressed or selected.
- `MorphIcon`: play turns into pause, a menu into a cross, a plus into a cross, an arrow into a tick.
- `LikeButton`: a heart that pops with a ring and sparks.

**Navigation**
- `FloatingTabBar` with a pill that slides under the selected tab, and `SlidingSegments`.
- `BloomFab` opens into its actions with a glow; `BloomRoute` grows a screen out of the button that was tapped.
- `MotionRoute`: fade through, shared axis and rise transitions.
- `CollapsingHeader`: a picture and large title that fold into a frosted bar.

**Things the finger moves**
- `SlideToConfirm`: slide to pay, with spring back and a result in place.
- `SwipeDeck`: a card stack with tilt, fly-off, spring back and undo.
- `SwipeActions`: list rows that slide aside to show actions.
- `DepthCarousel` and `PageDots`: a pager with depth and dots that stretch.

**Values and charts**
- `LiveLine` and `LiveBars`: a line that draws itself and bars that grow, both moving to new data.
- `AnimatedNumber`, `RollingText`, `PopOnChange`, `CountStepper`, `ProgressRing`.

**Finishing**
- `ResultButton` turns into "Sent to Jamie" instead of showing a snackbar.
- `CheckMark`, `StrikeText`, a stamp that lands, a paper plane that flies off.

**Smaller pieces**
- `LiveSwitch`, `FlipCard`, `Sheen`, `Parallax`, `WordReveal`, `PinDots`, `NumberPad`, `TopBanner`,
  `Shake`, `ExpandSection`, `Skeleton`, `EmptyState`, hold-to-talk.

Every piece respects the system "reduce motion" setting, and nothing loops unless it is really running.

### The pieces on their own

| Drawn icons and bottom bar | Bloom button and bloom screen |
|---|---|
| ![Icons that play when tapped, and a bottom bar whose pill slides](demo/pieces/icons-and-bottom-bar.gif) | ![An action button that blooms into its actions, and a screen that grows out of it](demo/pieces/bloom-button.gif) |

| Results in place, stamp, sent | Segments, shake, loading |
|---|---|
| ![A tick that draws, a button that becomes its result, a stamp and a paper plane](demo/pieces/results-and-moments.gif) | ![Sliding segments, a shake for wrong, a section that opens with loading placeholders](demo/pieces/segments-shake-loading.gif) |

## Install

Copy the `flutter-motion` folder into your Claude skills folder:

```bash
git clone https://github.com/mhutshow/flutter-motion.git
```

```bash
cp -R flutter-motion/flutter-motion ~/.claude/skills/
```

Start a new Claude Code session in a Flutter project and ask for something like
"make this screen feel premium", "add a bottom bar with a bloom button" or
"build a checkout with slide to pay".

## Use the kit without Claude

Copy `flutter-motion/assets/motion_kit/` into your app's `lib/`, then:

```dart
import 'motion_kit/motion_kit.dart';
```

`flutter-motion/references/kit.md` documents every widget.

## Run the examples

In any Flutter app, copy three things into `lib/`:

- `flutter-motion/assets/motion_kit/` as `lib/motion_kit/`
- `flutter-motion/assets/examples/showcase/` as `lib/showcase/`
- `flutter-motion/assets/examples/motion_gallery.dart` as `lib/motion_gallery.dart`

Then run the showcase:

```dart
import 'package:flutter/material.dart';
import 'showcase/showcase.dart';

void main() => runApp(const ShowcaseApp());
```

`flutter-motion/assets/examples/motion_kit_test.dart` holds smoke tests for
the kit that you can copy into `test/`.

## Record your own demo clips

The clips on this page were not screen recordings. They were rendered frame
by frame from widget tests with `flutter-motion/assets/examples/clip_recorder.dart`,
which works on any Flutter screen and needs no phone or simulator. Its header
shows how to script taps and drags and turn the frames into a GIF.

## Layout

```
flutter-motion/              the skill itself
  SKILL.md                   when and how Claude uses it
  references/                motion principles, kit reference, recipes
  assets/motion_kit/         the widgets
  assets/examples/showcase/  six example screens
  assets/examples/           gallery, tests, clip recorder
demo/                        clips for this page
```

## Licence

MIT. See [LICENSE](LICENSE).
