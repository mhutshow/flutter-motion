# Principles

Why some apps feel smooth and others feel flat or noisy. Use these to decide
what should move on a screen; the kit handles how.

## Contents
- What motion is for
- The six moments
- Timing and curves
- Dragging
- Which way a screen arrives
- Things that make an app feel cheap
- Accessibility and device settings
- Performance

## What motion is for

Motion is feedback and orientation, not decoration. It answers three
questions a person has without making them read:

1. **Did that work?** They pressed, and something answered.
2. **What changed?** A value, a status, a row, and their eye was led to it.
3. **Where am I?** A screen arrived, a sheet rose from the button they tapped.

If a piece of motion answers none of these, remove it. A screen with four
purposeful movements feels better than one with twenty.

## The six moments

Walk any screen and look for these. Each has a fitting response.

| Moment | What the person needs | Response |
|---|---|---|
| **Arrive** | To see the screen assemble, top to bottom | Children fade, rise ~20 px and grow the last 3%, each a beat after the last |
| **Press** | Proof the finger landed | The thing shrinks to ~97% and dims; an icon inside makes its own small move |
| **Select** | To see which one is now "on" | The icon fills in and plays once; a pill slides or cross-fades |
| **Change** | To notice a new value | The number rolls or pops; the status swaps with a small scale |
| **Finish** | To feel it is done | A tick draws itself, a button becomes its result, a stamp lands, a paper plane leaves |
| **Running** | To know something is live right now | A soft pulse ring or dot, a ticking clock, a moving waveform. The only motion allowed to loop |

"Finish" is the one most apps skip and the one people remember. Spend the
most care there, and show it where the person was already looking.

## Change in place

The single biggest contributor to "smooth". When an action completes, the
control that started it should become the result:

- Hold bar → waveform and clock → "Added to Kitchen repaint ✓"
- "Send to customer" → "Sent to Jamie ✓"
- A tile's icon fills in and its caption changes to "On since 4:06 PM"
- A draft's summary writes itself in, once

Each of these replaces a new screen, a dialog or a toast. The person never
loses their place, so the app feels fast even when nothing got faster.

Give every tile, row or button that opens something a one-line state under
its label ("3 today", "2 of 8 done", "Not signed yet"). People then know what
is inside before tapping, and the label has something to animate to.

## Timing and curves

| Use | Duration | Curve |
|---|---|---|
| Press down / release | 110 to 160 ms | ease-out |
| Swap text, status, icon | 220 to 320 ms | ease-out cubic |
| Arrive (one child) | ~460 ms, 55 ms between children | ease-out cubic |
| Pop in (tick, badge, stamp) | 320 to 420 ms | ease-out back (slight overshoot) |
| A drawn icon's own move | ~520 ms | per icon |
| A self-playing scene | 2 to 3 s total, once | pieces on staggered slices |

Guidance:
- Things leaving go faster than things arriving.
- Overshoot only on small things that "land". Never on full screens or text.
- If two things move together, start them together or clearly in sequence;
  near-misses read as a glitch.
- Stagger only during the first ~600 ms of a screen. After that, new rows
  just appear, or scrolling feels laggy.
- When in doubt make it shorter. Motion that is noticed as motion is too long.

## Dragging

Anything the finger moves (a card, a knob, a row, a sheet) follows it
exactly, one for one, with no easing or lag. Easing a dragged thing makes it
feel as if it is on a rubber band. Animation begins only at release: it
either finishes the move or springs back, and which one depends on how far
it went and how fast it was moving. Tell the person which it will be before
they let go (a mark that fades in, a haptic tick at the point of no return).
Every drag needs a tap or button that does the same thing.

## Which way a screen arrives

A transition tells the person where the new screen sits. Deeper in the same
list: push from the side. The next step of one task: a short sideways slide
with a cross-fade. Somewhere unrelated: fade through. Something opened on
top: rise from below, or bloom out of the button. Pick one meaning for each
and keep it everywhere; an app that uses four transitions at random feels
less finished than one that uses a single plain push.

## Things that make an app feel cheap

- **Looping decoration.** Bouncing arrows, shimmering buttons, floating
  blobs. It reads as an advert and tires the eye.
- **Everything animates the same way.** One fade-up applied to every widget
  is noticed as a pattern. Icons should move like the thing they depict.
- **Motion that makes the person wait.** A 600 ms flourish before a tap can
  register. Animation must never own the input.
- **Toasts and dialogs for good news.** "Saved!" in a snackbar, when the
  button could have said so.
- **Blank frames.** A white page while a screen loads data it already had.
  Pass what is known (the row that was tapped) so the next screen opens
  drawn, then refine.
- **Blurry or popping images.** Decode at display size, fade images in, keep
  the old frame while a new one loads.
- **Jittering digits.** Proportional figures in a counter or clock.
- **Stock icon in a tinted rounded square**, everywhere. Use a plain glyph;
  save containers for the few things that are really buttons.

## Accessibility and device settings

- Check `reduceMotionOf(context)` in every animated widget and jump to the
  end state when it is true. Never hide information behind an animation that
  may not play.
- Android's "Remove animations" and an animation scale of 0 make Flutter
  collapse animations to almost nothing. Widgets must be correct in their
  final state with no animation at all.
- Give animated controls a `Semantics` label that states the current state
  ("Recording. Let go to save"), and exclude decorative painters.
- Any press-and-hold gesture needs a tap alternative.
- Haptics are part of motion: selection tick for pickers and tabs, light for
  a press that changes something, a double knock for success. Not on scroll,
  not on every tap.

## Performance

- Animate transforms and opacity. Avoid animating layout (size, padding) on
  large subtrees.
- One `AnimationController` per widget, played once. Derive several pieces
  from it with interval slices rather than chaining controllers.
- `CustomPainter` with `shouldRepaint` for icons and waveforms; wrap a
  repainting region in `RepaintBoundary` when it sits in a busy screen.
- Use `cacheWidth` on images sized for the slot, `gaplessPlayback: true`,
  and a fade-in `frameBuilder`.
- Judge smoothness on a release build on a real phone. Debug builds on
  Android stutter regardless of the code.
