---
name: flutter-motion
description: "Motion, animation and animated icons for Flutter apps, with a ready-made widget kit and six example screens: press feedback, staggered arrival, drawn icons that move, a floating bottom bar, a bloom action button, charts that draw themselves, slide-to-confirm, a swipeable card deck, swipe actions, morphing icons, a like burst, scroll reveal, parallax, a collapsing header, a carousel, page transitions, live counters, hold-to-talk, result buttons, empty and loading states. Use this whenever a Flutter app should feel smooth, premium, alive or native: the UI feels flat, static or cheap, or the user asks for animation, motion, transitions, micro-interactions, gestures, animated icons, charts, a bottom bar, a floating action button, Lottie-style effects, haptics or onboarding, wants a demo GIF of a screen, or shares an app they want theirs to feel like. Also use it when building any new Flutter screen, list, button or sheet, so motion is designed in, and when fixing janky or missing animation on Android."
---

# Flutter motion

A way of making a Flutter app feel alive without making it busy, plus a kit of
widgets that already do it. Everything here was built and tuned in a shipped
app, so prefer the kit over writing animation from scratch.

## What's in the box

| Path | What it is |
|---|---|
| `assets/motion_kit/` | Drop-in Dart files. Pure Flutter, no packages. Copy into the app's `lib/`. |
| `assets/examples/showcase/` | Six whole screens built with the kit (wallet, music player, to-do list, product page, passcode, card deck) plus a home screen that opens them. The best reference for how pieces combine on a real screen. Copy the folder to `lib/showcase/` beside `lib/motion_kit/` and run `ShowcaseApp`. They draw their own artwork, so they need no image files. |
| `assets/examples/motion_gallery.dart` | One screen showing every piece on its own. Copy to `lib/` beside `motion_kit/`. |
| `assets/examples/clip_recorder.dart` | Records any screen to frames from a widget test, for a demo GIF with no phone or simulator. See "Recording a demo clip" in `references/recipes.md`. |
| `assets/examples/motion_kit_test.dart` | Smoke tests for the kit. Copy into the project's `test/` and fix the import, so the kit stays covered. |
| `references/principles.md` | The rules that make motion feel premium, and why. Read before designing motion for a screen. |
| `references/kit.md` | Every widget in the kit with when to use it and a snippet. Read when picking a widget. |
| `references/recipes.md` | How to build new things in the same style: a new drawn icon, a scene, an in-place state change. Also testing and Android gotchas. |

## How to work

1. **Look before adding.** Check whether the project already has the kit
   (`motion_kit/` or files named `motion.dart`, `live_glyph.dart`) or its own
   motion helpers. Extend what is there; two motion systems in one app feel
   worse than one modest one.

2. **Install the kit if it is missing.** Copy `assets/motion_kit/` to
   `lib/motion_kit/` (or wherever shared widgets live) and import
   `motion_kit/motion_kit.dart`. It reads colours from the app's
   `Theme.of(context).colorScheme` through `motion_colors.dart`; if the app has
   its own colour tokens, point that one file at them so everything matches.
   Copying the whole folder is the simple path and costs nothing at run
   time. To copy only part, follow the "Needs" column in `references/kit.md`
   and trim `motion_kit.dart` to the files you took.

3. **Decide where motion earns its place.** Read `references/principles.md`.
   In short: motion marks a change the person caused or needs to notice.
   Walk the screen and list its moments: arriving, pressing, selecting,
   a value changing, something finishing, something running. Give each one a
   small, fitting response and leave everything else still.

4. **Reach for the kit first.** `references/kit.md` maps each kind of moment
   to a widget. Typical first pass on a flat screen:
   - wrap list and column children in `arriveInTurn([...])` so the screen arrives
   - replace `InkWell`/`GestureDetector` on cards, rows and custom buttons with `Pressable`
   - swap key icons for `LiveGlyph` (tab bar, primary actions, empty states)
   - replace `BottomNavigationBar` with `FloatingTabBar`, and a plain FAB with `BloomFab`
   - replace "Nothing here" text with `EmptyState`
   - make changing numbers and statuses move: `AnimatedNumber`, `PopOnChange`, `SwapIn`, `RollingText`
   - give "done" a moment: `CheckMark`, `ResultButton`, `showStampMoment`, `showSentMoment`
   - let small charts draw themselves: `LiveLine`, `LiveBars`
   - make two-state controls turn into each other: `MorphIcon`, `LiveSwitch`, `LikeButton`
   - on a long page, `RevealOnScroll` for sections below the first screen and `CollapsingHeader` at the top
   - for an action that must be deliberate, `SlideToConfirm` instead of a dialog

   When building a whole screen, open the nearest one in
   `assets/examples/showcase/` first and follow how it combines the pieces.

5. **Build new pieces in the same style** when the kit has no fit, following
   `references/recipes.md`, so new motion matches the rest.

6. **Check it for real.** Motion cannot be judged from code. Run the app,
   watch the screen arrive, press things. If the app cannot be run where you
   are, say plainly that the feel is unverified, and at least cover the end
   states with widget tests (including one with reduce-motion on). On Android use a release build
   (debug builds stutter and make good motion look bad) and confirm the phone
   has not turned animations off. Run the tests: anything that repeats forever
   will hang `pumpAndSettle`, which is the usual sign a rule below was broken.

## The rules that matter most

These are the ones that, when skipped, make an app feel generated or cheap.
`references/principles.md` has the reasoning and the rest.

- **Nothing moves on its own.** Motion plays once, in answer to an arrival, a
  press or a state change. The only things allowed to keep moving are things
  that are really running right now (a timer, a recording). Looping
  decoration is what makes an app feel like an ad.
- **Change things in place.** A bar that was "Hold to talk" becomes the
  waveform, then becomes "Added to Kitchen repaint". A "Send" button becomes
  "Sent to Jamie". Avoid opening a screen or showing a toast to report
  something the control itself could show.
- **Respect "reduce motion".** Every animated widget checks
  `reduceMotionOf(context)` and shows its end state at once when it is on.
  This is also what makes them safe when a phone has animations disabled.
- **Short and soft.** 160 to 460 ms, ease-out, with a slight overshoot only
  for things that pop (ticks, badges, stamps). Never block a tap while
  something animates.
- **Stagger arrivals, lightly.** Children land top to bottom about 55 ms
  apart, only while the screen is opening. Rows that scroll into view later
  appear without delay.
- **Numbers hold still while they change.** Use tabular figures for anything
  that counts, so digits do not jitter sideways.
- **One finish per action.** If a stamp or a full-screen moment marks the
  result, the button that caused it settles quietly into its done state
  ("Paid $14.00", with Undo if that is safe) with no second flourish.
  Confetti and other party effects are almost never the right finish.
- **A dragged thing follows the finger exactly.** No easing while the finger
  is down; animate only from the moment it lets go (finish the move or spring
  back). Every drag also has a tap or button that does the same job.
- **One transition per meaning.** Deeper: push. Next step: `sharedAxis`.
  Unrelated: `fadeThrough`. Opened on top: `rise` or bloom. Keep it the same
  everywhere.
- **Pair motion with touch.** A light haptic on a meaningful press, a double
  tap on success. Sparingly; not on every tap.

## Before calling it done

- The screen visibly arrives, and the second visit is not slower than the first.
- Every tappable thing answers the finger at once.
- Each "it worked" moment is shown where the person was looking.
- Nothing is moving when the person is idle, unless something is running.
- With reduce-motion on, everything still works and reads correctly.
- Light and dark both look right (the drawn icons and tints follow the theme).
- Tests pass, including ones using `pumpAndSettle`.
