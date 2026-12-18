# flutter-motion

A Claude skill that makes Flutter apps feel smooth and alive. It gives Claude
a set of motion rules and a ready-made kit of widgets, so "make this app feel
premium" turns into consistent, purposeful animation instead of random effects.

No packages needed. The kit is plain Flutter: copy it into a project and use it.

| Drawn icons and bottom bar | Bloom action button | Results in place | Stamp moment |
|---|---|---|---|
| ![Drawn icons and a floating bottom bar](demo/01-icons-and-bottom-bar.png) | ![Bloom action button, open](demo/02-bloom-button.png) | ![A button that became its result](demo/03-results-in-place.png) | ![A PAID stamp landing](demo/04-stamp.png) |

The screenshots are from the gallery screen that ships with the skill
(`flutter-motion/assets/examples/motion_gallery.dart`). Everything in them moves.

## What is in the kit

- **Press feedback:** `Pressable` makes any card, row or button shrink and dim under the finger, with a haptic.
- **Screen arrival:** `arriveInTurn([...])` brings a screen's sections in one after another.
- **Drawn icons:** 31 icons drawn in code (`LiveGlyph`) that each play a small movement when pressed or selected.
- **Floating bottom bar:** `FloatingTabBar`, with a pill that slides under the selected tab.
- **Bloom:** `BloomFab` opens into its actions with a glow; `BloomRoute` grows a new screen out of the button that was tapped.
- **Results in place:** `ResultButton` turns into "Sent to Jamie" instead of showing a snackbar.
- **Moments:** a stamp that lands, a paper plane that flies off, a tick that draws itself, text that strikes through.
- **Live values:** numbers that roll, counters that pop, a timer glyph, a progress ring.
- **Smaller pieces:** sliding segments, a shake for "wrong", expanding sections, loading placeholders, empty states, hold-to-talk.

Every piece respects the system "reduce motion" setting, and nothing loops unless it is really running.

## Install

Copy the `flutter-motion` folder into your Claude skills folder:

```bash
git clone https://github.com/mhutshow/flutter-motion.git
```

```bash
cp -R flutter-motion/flutter-motion ~/.claude/skills/
```

Start a new Claude Code session in a Flutter project and ask for something like
"make this screen feel premium" or "add a bottom bar with a bloom button".

## Use the kit without Claude

Copy `flutter-motion/assets/motion_kit/` into your app's `lib/`, then:

```dart
import 'motion_kit/motion_kit.dart';
```

`flutter-motion/references/kit.md` documents every widget.
`flutter-motion/assets/examples/motion_kit_test.dart` holds smoke tests you can copy into `test/`.

## Layout

```
flutter-motion/          the skill itself
  SKILL.md               when and how Claude uses it
  references/            motion principles, kit reference, recipes
  assets/motion_kit/     the widgets
  assets/examples/       gallery screen and tests
demo/                    screenshots for this page
```

## Licence

MIT. See [LICENSE](LICENSE).
