# Omni surface contract — draft v0

Status: proposal for Lars's review. Not yet law. Derived from SCENE.md
laws, the Lantern visual language (crude — reference not oracle), the
S1–S10 spike order, and the native canvas work proven on the T590
(2026-11-14: KSNAP pixel oracle + perf gpu=/cpu= counters on the wire).

## What a surface is

A bounded pixel plane the compositor owns placement, z-order, and
lifecycle for. No window semantics: no title bars, focus, minimize,
raise/lower, drag handles, or app-menu concepts. Omni is not a windowed
OS; a surface is a region the scene places and animates.

Remaining plumbing (not "management"): allocate pixel buffer, place at
x/y/z, mark damage, release.

## Contract verbs (draft vocabulary)

Lifecycle:
- `surface.open { w, h, z, format? }` -> `*Surface<open!>`
- `surface.close { surf }`
- `surface.resize { surf, w, h }` (damage = full)

Frame declaration (per frame, ordered):
- `layer.push { surf }` / `layer.pop { surf }` — ordered draw list;
  z within the surface
- primitives: `fill`, `roundrect`, `stroke`, `text`, `image`, `pattern`,
  `transform` (translate/scale/rotate), `clip.push/pop`
- effects: `gradient` (linear/radial), `blur`, `glow` (additive alpha
  stack), `blend` mode
- `phase { t }` — animation input, `t in [0,1]` per surface or per layer
  (OPEN: scope undecided); deterministic — same phase => same pixels
- `damage` — implicit from ops; compositor re-blits dirty regions only

Input (secondary tier — declared, usable, not load-bearing):
- `input.hit { surf, x, y }` / `input.event` routing verbs exist for
  surfaces that want pointer events. Scene-level input (shell keyboard,
  remote HID per S8, voice) is the primary path and does not route
  through surfaces.

## Backend neutrality

One contract, per-build bodies — the part mechanism already proven:
`~[build == macos]` part (CoreText/Metal/AppKit, exists) and
`~[build == koru-native]` part (GPU renderer — to be built, no
software-rasterizer destination). Consumers never name a backend.

## Parity gate (the acceptance oracle)

Same scene compiled both builds -> `window.snap`-equivalent sample
grids on both platforms -> structural diff (layout, colors at sample
points, animation phase). Exact pixel parity is NOT the target
(CoreText vs native font engine, AA differences); perceptual/structural
parity is. `gate-canvas-wire.py` is the working template.

## Explicitly out of scope

- Window management of any kind
- Scene graph / raft layout itself (S6 store-kernel link owns that)
- Input as a primary surface concern
- SDF font tricks — real typography only (FreeType-class shaping +
  rasterization; atlas consumption like the macOS part)

## Open questions

1. Phase scope: per-surface clock or per-layer?
2. Multi-surface alpha compositing: do surfaces blend with each other,
   or only blit? (compositor-side vs app-side alpha)
3. Asset delivery: images + fonts on bare metal — embedded blob, wire
   transfer, or std/store? Gates two primitive categories.
4. Font engine choice: FreeType port vs. custom outline rasterizer vs.
   atlas-from-source.
5. GPU path scope: full i915 render pipeline vs. thin subset
   ("Lantern-sufficient"). Pricing spike required before commitment.
