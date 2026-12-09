# Lantern — omni's visual language, read off the glowing cards

Proposal, 2026-11-12. Block-out code: `rough/lantern.k`. Rendered receipts:
`rough/lantern.png`, `rough/phases.png`.

The reference (Sean Galt, "Nice glowing cards") is not a widget to port. It is a
*language*, and it is a good one because it is cheap: almost everything it does
is a single hue at different intensities on top of one card anatomy. That is
why it is worth adopting rather than copying.

**Name:** lantern — champagne light on ink. Omni already has the ingredients:
`#E8CFA0` accent, `#14110B` base, silk, pearl, the 🦪 glyph. The reference is
phosphor green; ours is candlelight. Same grammar, different fuel.

---

## The six rules I read off it

1. **One hue, used as light.** Every "color" is the accent at a different
   intensity. Hue never carries meaning; **brightness does.** A card is not
   "green" — it is *lit*. In omni: ink field, champagne emission, and a single
   muted warm-grey for labels. Nothing else.
2. **Fixed card anatomy.** Label row (left label · right chip) → hero figure →
   one-line caption → **data landscape** filling the lower half. The landscape
   is the card's identity, and it is always one of a few kinds: horizon, dot
   matrix, bokeh field, dial ring.
3. **Luminance, not shadow.** The pane has a rim that is brightest along its top
   edge and an interior wash that falls off downward. There is no drop shadow.
   Depth comes from the *field* behind it: a faint dot grid and two or three
   wide, almost invisible pools of accent light.
4. **Numbers are the loudest thing.** Hero figure 66–72px, near-white, tabular.
   Labels 13px at ~60% opacity. Captions 11–12px at ~50%. The ratio of the
   hero to the caption is roughly 6:1 and that gap *is* the hierarchy.
5. **Emission is additive, never a hard edge.** A glow is many low-alpha
   shapes stacked, or a blurred shape, so its falloff is continuous. One
   ring at 5% reads as a ring; six at 1% read as light.
6. **Slow, analog motion.** The sun rises and swells over seconds; the
   reflection lengthens behind it; nothing bounces or overshoots. Motion is a
   *phase* value `t ∈ [0,1]`, not a timeline — which is also what a
   deterministic renderer wants.

## The card, in omni's numbers

Dark variant used in the probe (the identity's `base` is the daytime value):

| role | value | note |
|------|-------|------|
| field | `#080705` | the sea; near-black, slightly warm |
| pane | `#100E0B` | one step up from the field, never grey |
| rim | `#AD976F` @ 0.30 | 1px; top edge only @ 0.40 |
| wash | accent @ 0.05 | clipped, blurred from the top edge down |
| hero | `#F7F3EA` | 66px, tabular |
| label | `#9E927B` | 13px |
| caption | `#BCAF92` @ 0.85 | 11px |
| radius | 26px | ~5% of card width — soft, not pill |
| inset | 34px | uniform; nothing touches the rim |

Layout, at 500×520: label row at y+42, hero baseline ~y+200, caption y+172 from
pane top, landscape occupies the bottom 258px. The landscape's horizon sits at
~69% of the pane height — it is the card's floor, so the eye lands on the hero
first and the field second.

## What omni can say today

You can build this language now, and `rough/lantern.k` is the proof: it
compiles with `koruc`, renders headless through `libs/metal:offscreen`, and
snaps to a BMP that converts to PNG. The whole loop is ~40s.

- Card + rim + wash: `draw.roundrect` + `draw.panel` (border arm) + a clipped
  blurred `draw.shadow` for the wash. **Wash needs a clip or it seams.**
- Hero/label/caption: `draw.text` — `y` is the **top** of the text box, not a
  baseline. This cost me a render to learn; it is not documented in the demo
  comments I read.
- Horizon + water: a `roundrect` for the line and a darker `roundrect` band to
  occlude the sun's lower half. **The water band is not decoration** — it is
  what makes the disc read as *in* water rather than hovering above it.
- Reflection: 9 thin bars, width tapering 152→40, alpha 0.19→0.046, x jittered.
  Hard-edged bars are correct here: a reflection *is* broken.
- Emission: 7 nested rings at 0.055 → 0.006 alpha. Works, but it is the most
  expensive thing in the file and the first place to band.

## The four gaps (and they are all inward, not stylistic)

| gap | symptom in the block-out | minimal ask |
|---|---|---|
| **no gradient fill** | card wash had to be faked with a clipped blurred shadow; a straight stack of rects showed a seam at the band edge | one `draw.gradient` inst — linear + radial, two stops, as a new fragment kind. Replaces the wash in every card. |
| **no emissive/bloom layer** | the sun's halo is 7 hand-stacked rings; the seams are visible at 2x and it costs 7 insts per emitter | one `draw.glow` (radial falloff, additive) or let `draw.shadow` take `spread` + additive blend. |
| **no arc/ring stroke** | the dial card is simply not attempted — the reference's thermostat ring has no primitive | `draw.arc` (center, radius, width, start/end) as SDF, the same way `draw.bezier` solved distance-to-curve |
| **`text.offset` needs a `Window`** | offscreen has no window, so nothing can be measured or centered headlessly — I estimated widths by hand | a window-free measure, or a measure on the surface. Without it the gallery cannot be screenshot-verified in CI. |

Two smaller ones: no letter-spacing (the small caps labels want +0.08em), and no
tabular-figure control (the hero's `06:40` shifts width as it ticks).

None of these are Metal-specific. They are *inst kinds* in the fragment shader,
so when the `|variant` backend arrives they port as-is. That is the abstraction
layer you mentioned, and it argues for keeping this language as data (a theme
store + inst kinds) rather than as bespoke components.

## Where it belongs in omni

- **Not** a new component per card. The language is a **material + anatomy**,
  so it is: one theme store (`ink`, `pane`, `rim`, `wash`, `hero`, `label` —
  the `std/ctx(theme)` precedent in `dome.kz` already injects by field name),
  plus four landscape tors (`horizon`, `dotmatrix`, `bokeh`, `dial`), plus the
  existing card chrome. A card is then composition, not code.
- **The gallery is the vehicle.** `challenges/component/CATALOG.md` already
  scores one component per replay with a runnable demo. The landscape kinds are
  exactly four replays, and each one floats a different primitive gap — the
  format is built for this.
- **Deterministic frames are the gift.** `offscreen.snap` + `phases.png` means
  a visual change can be *judged* rather than described. That is the difference
  between this and prose.

## Why this is the right thing to polish now

SwiftUI-2 (or any cognition model) can write the draw chain but cannot see what
it made. The failure in the current UI is not taste — it is that the loop has no
eyes. `koruc run` → `offscreen.snap` → PNG → look → edit closes it, and I can
run that loop unaided. So the useful investment is not "a better model writes
the chrome," it is **a screenshot oracle in the loop plus a named language to
judge against.** The language is what makes the judgement reproducible instead
of vibes.

## Next, if you want it

1. Land `draw.gradient` + `draw.glow` in `libs/metal` (two inst kinds, both
   port to `|variant` cleanly). This is the whole delta between the block-out
   and something shippable.
2. Rebuild this card as `components/lantern_card.kz` with palette fields, and
   the sun as `components/landscape_horizon.kz` taking `t`.
3. Run it as a `gallery-06` replay in `COMPONENT_CHALLENGE` so the language
   entry in the catalog carries its receipts.

Open question for you: the reference's cards are *small and square* (2×2 on a
phone). Omni's rafts are wider and live on a depth field. Should the anatomy
stretch (hero left, landscape right — a landscape "wing" instead of a bottom
band), or does the card keep phone proportions and the raft just holds a
constellation of them? I built the former's sibling; the latter is a different
composition and worth deciding before I write the second card.
