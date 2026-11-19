# Rive leaf contract — draft v0

Status: proposal for Lars's review. **Not yet law.** Companion to
`surface-contract.md`; it is the L0 deliverable of `commissions/rive-leaf.md`.

The commission asks for a *binding plane*: authored `.riv` as a leaf surface
whose values, inputs, and time come from Koru/Omni rather than from a Rive-side
logic layer. This page is the API and the semantics Omni and oshun consume. The
verbs are koru-rive's work; **the rulings below are what the verbs must mean.**

## The model, in one line

> A leaf is a **deterministic fold over an event timeline**:
> `fold(asset, [step…]) → ops per step`.

It is not a runtime. It owns **no authority** over data, time, layout, or
lifecycle — it owns a private accumulator and nothing else. That single
distinction is what separates "a leaf that binds to Omni" from "Rive with its
own little world inside Omni", and it is the property every ruling below
protects.

## R1 — Identity and ownership

- One handle per leaf instance: `open{path} → *Riv<loaded!>`, `free` discharges.
- The handle carries its **own** value bag, input state, timeline position, and
  artboard selection. Nothing about a leaf's state may live in process-global
  storage.
- The compositor owns placement, z, and lifecycle (per `surface-contract.md`).
  The leaf paints only inside its allotted rect and never transforms the frame.

**Falsifier:** two leaves in one scene cannot hold independent timelines, or
freeing one perturbs the other. (Today's `smInputBoolAt` reads a process-wide
`RIVE_INPUTS` env var; this ruling is exactly what that violates.)

## R2 — Values

- VM values are addressed by **property path** within an instance:
  `vm.get{leaf, inst, path}`, `vm.set{leaf, inst, path, value}`.
  Not by generated integer IDs — the stub `vm.bind{r, vm:i64, inst:i64}`
  predates this contract and its signature encodes the wrong model.
- The value carrier is typed: `bool | f64 | text | color | enum | trigger`.
- RUNTIME path: `vm.set` arrives as a step in the timeline.
- COMPILE-TIME path (`riv2k`): the VM schema becomes the emitted module's
  params, and `std/ctx(store)` fills them by name + exact canonical type at
  compile time, zero runtime cost. **The generated module stores nothing.**
  If it caches, it has become a runtime and violates R1.

### Type mapping (first draft, pinned — not asserted)

| Rive VM property | Store column | Evidence |
|---|---|---|
| number | `f64` | pin `690_021` success |
| text | `char[N]` (indexed reads, string equality) | pins `690_052`, `690_372` success |
| bool | `bool` column | `store.kinds` default rules; guarded queries |
| color | packed `i64`/`u32` | no dedicated column type; pack |
| enum | `i64` + vocabulary | kind vocabulary is `690_296` **todo** |
| trigger | edge on a write (`watch`) | event-ness belongs to the timeline, not the column |

**Where a VM instance lives** is a design choice this contract needs ruled:
a **container store with one row per instance** (mixed column types are green,
`690_049`) or a mixed-type **singleton** (refused today, `690_388` failure —
an aspiration pin). The container route needs no store work; the singleton
route waits on that pin.

**Falsifier:** a VM schema cannot be expressed without a consumer-side
workaround. Then the gap is named *with its pin* (`docs/store-capability.md`
is the projection) — never invented, and never "the store can't do it" from
memory.

## R3 — Events

A timeline is an ordered list; each entry is one of:

```
advance { dt }                 // time moves, nothing else
pointer { kind, x, y, id }     // move | down | up, in the leaf's rect
input   { name, value }        // named SM input (bool number etc.)
set     { inst, path, value }  // a VM value change
```

The leaf consumes entries **in order**, emitting ops after each. Pointer
events are hit-tested **in artboard space** using the leaf's rect — this is the
seam with `surface-contract.md`'s `input.hit { surf, x, y }`: the compositor
routes, the leaf hit-tests, the state machine responds.

Evidence for the shape: the reference scenario for the primary candidate
artifact (`inventory_demo_test_v2.json`) is **2,322 `advance{dt≈8.33ms}` and
865 `pointer`** events over 19.4 s — not named inputs at frames. koru-rive has
no pointer support today, so this is a real verb, not a rename.

**Falsifier:** a file needs an input channel the timeline cannot express
(wall-clock, ambient state, script callbacks). Then name the channel or the
file's script dependency — do not smuggle it into globals.

## R4 — Clock

- Time enters **only** through `advance{dt}`. No wall clock, no frame-rate
  assumption, no implicit 1/30 s per call.
- Same timeline ⇒ same ops, byte-identical, on every run and every backend.
- A consumer that wants a frame grid owns the grid: it issues the `dt` values
  it wants. The leaf never quantizes on its own.

Today's evaluator is a pure query at `t = (frame + 1) / 30` with crossfade
progress quantized to a trigger frame. That is path-independent for plain
animation and **not** path-independent for state machines, which is exactly
the class every authored demo falls in.

**Falsifier:** replaying a recorded timeline produces different ops. The clock
model is wrong, not the recording.

## R5 — Parity

- **Per-step ops equality** against rive-cpp's recording renderer running the
  identical timeline (same asset, artboard, values, events, `dt` sequence).
- `first_divergence` names the layer (transform, paint, clip, state resolution)
  before any pixel is compared.
- The static realization is real only when **its ops are byte-identical to the
  dynamic path's** on the same timeline. That is the `riv2k` gate.
- Pixels remain a tier-2 calibration, structured comparison, not rasterizer
  parity.

## R5a — What the verbs can promise today (measured, not asserted)

The parity harness names each layer, so capability claims are testable and this
table is the projection of the last measured run
(`koru-rive/oracle/AUTHORED_PARITY.md`). A claim here is only as good as the
falsifier beside it.

| capability | state | falsifier |
|---|---|---|
| path geometry, fills, strokes, fill rule, blend mode | **verified** | joystick is op-identical to the reference |
| nested artboard expansion, clipping of instances | **verified** | nested fixtures byte-exact; counts match per instance |
| colour animation + ancestor opacity, culling | **verified** | the culling fix reproduced the reference's drawn set |
| gradient *paints* | **colour only** | we record the paint's colour, never its stops: gradient artboards match in count, not in appearance |
| text (single run per Text) | **partial** | per-run emission over-draws LineBars (+6); the rule needs the reference's text identity |
| layout placement (FLDs, constraint targets, text clip rects) | **not implemented** | FLD/text rects sit at uncomputed positions; Circles/LineBars offsets are constant, not per-child |
| constraints (`TransformConstraint` → target) | **not implemented** | targets resolve, the target's layout position does not |
| mesh | **not implemented** | jellyfish draws 0–1 of 1–2 |
| draw order | **differs** | ColorGuide's 38 drawables are identical, ordered differently; identity in the reference stream is unavailable until the oracle's build is reproducible |
| data-bound component lists (rows, follow-path placement, list SMs) | **verified against the goldens** | our draw counts equal the golden renders exactly (`component_list_1` 17, `component_list_follow_path` 29) while the recording dumper — which binds no data — reports 1 and 3. The dumper, not the decoder, is the outlier here, so this row must be judged on goldens, never on `oracle/dump` |

**Consequence for the binding plane:** a leaf that must place children, honour
constraints, or feather strokes is not yet a leaf. Read the column, not the demo:
every `verified` row is safe to bind values into; `colour only` and `partial` rows
bind but look wrong in ways named above; `not implemented` rows are named gaps, not
bugs to be worked around at the call site.

## The facade Omni consumes (L0 work, names only here)

`open` / `free` · `artboard.select` · `vm.get` / `vm.set` · `input.fire` ·
`advance` · `ops` (per step) · `dump`. Every one of these is per-handle. None
reads an environment variable.

## What the leaf does not own

- Layout, z-order, lifecycle, damage (compositor / `surface-contract.md`).
- Script logic — Lua is rejected as an interpreter, not ported; a
  script-dependent file is a named per-artifact gap.
- Data truth. The leaf reads what it is handed. Facts live on the bridge, views
  live in the app; a leaf is a view.

## Falsifiers for the contract itself

1. A leaf needs ambient state to work → R1 is wrong.
2. Replaying a timeline changes the ops → R4 is wrong.
3. The same VM schema needs a store feature the projection does not show →
   the gap is named with its pin; the fix lands in `~/src/koru`, never as a
   consumer workaround.
4. `riv2k`'s module caches a value or a clock → the static path has become a
   runtime; R1 and R2 are violated.
5. Canvas verbs cannot carry the leaf's ops without becoming a second renderer
   → revise the contract (the rive-runtime falsifier, still binding).

## Open questions for Lars

1. **VM instance home:** container-row (available now) or wait for the
   mixed-singleton pin? This decides the whole L1 mapping table.
2. **Module home:** extend `kr/rive` in place, or a sibling module? A sibling
   needs `*Riv` exported — `rive/index.kz` exports verbs only today.
3. **Pointer ownership:** leaf-internal hit testing, or does the compositor
   supply hit results with the event?
4. **Damage:** should the leaf report dirty regions, or is full-surface re-blit
   acceptable for v0?
5. **Trigger semantics:** write-edge (store-native) or an explicit timeline
   event? Both work; they differ in replay purity.
