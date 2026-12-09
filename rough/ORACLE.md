# ORACLE — closing visual gaps without Lars's eyeballs

Working notes, 2026-11-13. Companion to `VISUAL_LANGUAGE.md`.

## The failure we are designing around

Two ways a visual agent burns a human:

1. **Asking them to be the oracle.** "What's wrong with this?" — they enumerate
   defects, we fix, repeat. Unscalable and insulting.
2. **Claiming a measurement means more than it does.** `ssim=0.9977` on a frame
   whose sun is missing. The number is true; the verdict is a lie.

The rule that falls out of (2): **a metric is only meaningful at the scope of a
declared element.** Global image metrics average local catastrophe into
invisibility. So the oracle is not an image comparator — it is a set of
region-scoped assertions generated from a declaration of intent.

## What the measurements already taught us

| fact | number |
|---|---|
| missing sun, whole-frame SSIM | 0.9977 |
| missing sun, sun-region SSIM | 0.8498 |
| my card vs reference card | 0.6099 |
| clip seam found by row-continuity scan | 480 columns jumping |
| banding peak before/after 18 rings | 0.042 → 0.024 |
| chip label off-centre | 19px vs 52px padding |

Universal checks (don't need per-design intent): presence, seam continuity,
z-order at declared edges, contrast, ink overflow, banding peak, falloff
monotonicity.

Per-design checks (need declared intent): rhythm, optical balance, focal point,
what counts as an "intended" hard edge.

Taste (needs a human, but only as a decision, never as a bug list): is this
composition right, is this new idea worth having.

## The ladder

| tier | scope | examples | universal? |
|---|---|---|---|
| **T0 structure** | declared regions | element present, inside its rect, z-order, no unintended seam, no ink overflow | yes |
| **T1 craft** | roles | contrast per role (label ≥4.5, hero ≥12), type-scale ratio, 4px rhythm, radius/inset consistency | mostly |
| **T2 emission** | emitters | falloff monotonic, peak banding < 0.01, glow radius / element size ratio, no clipped highlights | yes |
| **T3 glance** | whole tile, downsampled | hierarchy survives 1/8 scale: hero still the max-energy region; ink density inside a band | mostly |
| **T4 motion** | frame strip | trajectory smoothness (no position teleport), cadence/period, transition budget, novelty delta between faces | per tile kind |
| **T5 regression** | per region, vs baseline | SSIM/dHash per declared region; changes only where the change was declared | yes |
| **T6 taste** | human | ≤3 decision-shaped questions per review | — |

T5 is the only place a similarity metric belongs, and it must be **per region**
plus masked by "what we intended to change". A whole-frame diff is a smoke
alarm, not a verdict.

## The declaration (the actual artifact)

One file per component, and it is the same file the component is built from —
Omni's law 1 ("scene = prompt = enforcement") applied to pixels:

```json
{
  "component": "lantern_card",
  "frame": [1200, 760],
  "regions": {
    "card":    {"rect": [350,110,500,520], "role": "pane", "radius": 26},
    "label":   {"rect": [384,150,180,20],  "role": "label", "min_contrast": 4.5},
    "hero":    {"rect": [384,196,340,80],  "role": "hero",  "min_contrast": 12},
    "chip":    {"rect": [704,145,112,25],  "role": "pill",  "text_inset_min": 20},
    "sun":     {"rect": [540,380,120,120], "role": "emitter", "must_exist": true, "peak_min": 0.8},
    "horizon": {"y": 470, "role": "edge",  "intended": true},
    "reflect": {"rect": [500,476,200,70],  "role": "streaks", "edges": "intended"}
  },
  "motion": {"kind": "rise", "period_s": 13.0, "max_jerk": 0.02}
}
```

If the component reads its rects from this and the oracle asserts against the
same rects, drift between what we meant and what we check becomes impossible.
That is the whole trick, and it is the same trick as `register` on the bridge.

## Live tiles: what changes

A Windows Phone tile was not a decorated rectangle; it was a **program over
time** with a small number of *faces* and a cadence. That adds oracle duties
that no still-frame check covers:

- **Face set**: each face is a declared region-set; assert every face, not just
  the pretty one.
- **Cadence**: period and per-face dwell within a declared band.
- **Novelty delta**: how much actually changes between faces — too little and
  the tile is a still image, too much and it reads as noise. Measurable as the
  fraction of ink that changes plus the change in focal energy.
- **Transition budget**: a flip/slide must complete in ~250–350ms; measure by
  frame strip, not by eye.
- **Physical model**: a flip is `height ∝ |cos θ|`; if the projection doesn't
  fit the model, the flip reads as a squash. This is a *formula*, which makes it
  the most checkable thing in the whole system.
- **Glance**: downsample to 1/8 and assert the hero still wins. Tiles are read
  from across a room; that is testable.

## Honest coverage limits

- The oracle only asserts what the declaration says. Unknown-unknowns survive.
  Mitigations: an adversarial pass per review ("what would a hostile designer
  say is wrong?"), invariant nets rather than only anomaly scans, and T5
  regression to catch self-inflicted edits.
- I broke the sun with a bulk edit and a *clean* audit passed it. Coverage, not
  perception, is the binding constraint. Any automated edit to a draw chain must
  be followed by a presence assertion on every element it touched.
- "Sexy" is not measurable. Its components mostly are: contrast hierarchy,
  emission smoothness, motion cadence, restraint. Restraint is a decision.

## Minimum viable gate

`oracle/check.py <render.raw> <intent.json>` → verdict table, exit non-zero on
T0/T1/T2 failure. Plus `--strip` mode for T4 over a frame sequence. No
dependencies beyond ffmpeg (image math) and Python stdlib (raw RGB). Runtime
~1s per frame; a gallery of 8 components ≈ 2 minutes.
