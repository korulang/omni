# Commission — Rive runtime (.riv player) on the canvas contract

Pinned from session conversation, 2026-11-16. Runnable cold by a
sub-agent. Lars: "let's just do this" — approved direction; the point is
as much the gaps it surfaces (variant/part system, realization across
Metal/CPU-raster/i915, object-graph expressibility) as the runtime itself.

## The ask

A Koru-native player for Rive `.riv` files: decode the binary format,
evaluate artboards/animations/state machines, and paint through
`libs/canvas`. Not an FFI binding to rive-native — the decoder, player,
and renderer bridge are Koru. "Really Koru" means the phantom-state
ladder maps onto Rive's own lifetime model:

    rive.open(path) | file *Riv<loaded!>
    file.artboard(name)          | ab *Artboard<ready!>
    ab.instance()                | inst *Instance<playing!>
    inst.advance(dt); inst.draw(frame)

State-machine inputs become Koru events; embedded assets become custody
questions (who owns the bytes, when do they discharge).

## What exists to stand on (measured 2026-11-16, this session)

- `~/src/koru-rive/rive-cpp` — rive-app/rive-cpp (rive-native), MIT,
  depth-1 clone. This is the ONE core every other Rive runtime wraps
  (Unity/Flutter/Android/iOS/Unreal/Defold are bindings; web is WASM +
  CanvasKit/WebGL). The only independent artifacts are this and
  `redriot-io/rive-go` (codec-only, no player).
- **595 `.riv` fixtures** in `tests/unit_tests/assets/` — animations,
  state machines, viewmodels, meshes, text. The corpus is already here.
- **`include/rive/generated/*_base.hpp`** — 364 generated type bases
  carrying `typeKey`, property keys, and field backing types. This IS
  the decoder schema (public even though `dev/defs` JSON is not in the
  repo — `dev/core_generator` is the Dart codegen that produced it).
- **`Renderer` is an abstract interface** (`include/rive/renderer.hpp`):
  `save/restore/transform/drawPath/clipPath/drawImage/drawImageMesh`,
  `RenderPaint` (style/color/thickness/join/cap/blendMode/shader/
  shaderTransform), `RenderPath` is an unflattened `CommandPath`
  (moveTo/lineTo/cubicTo — tessellation is the backend's job). A
  recording Renderer yields the exact command stream any file produces
  at any timestamp: the semantic oracle, backend-independent.
- `rivinfo/` — standalone CLI inspector; smallest build that proves
  toolchain + file parsing.
- `libs/canvas` (`~/src/oshun/canvas`) — ~50 verbs: rect/roundrect/
  panel/gradient(2-stop linear+radial)/bezier/shadow/glass/frost, rect+
  roundrect clips only, text, images, offscreen surfaces. **Missing for
  Rive: arbitrary path fill/stroke, transform stack, path clip.** Both
  backends are SDF-based (Metal fragment eval; koru-native
  `fillShape` = signed-distance-to-rounded-box per pixel) — arbitrary
  paths need a different coverage model.
- `std/json` — comptime recursive-descent parser; candidate for
  schema→codegen if defs JSON is located, or parse the generated
  headers directly.
- Open adjacent gate: **asset-delivery commission** (2026-11-14) — no
  byte-delivery mechanism on koru-native; no PNG/JPEG decoder in
  koru-libs. macOS can extract embedded assets to temp files meanwhile.

## Oracle stack (decided)

- **Tier 1 — the gate: command-stream equality.** Build rive-native
  headless with a recording `Renderer`; dump
  `save/transform/drawPath(path-verbs, paint)/clipPath/drawImage` per
  fixture per timestamp. Our player must emit the identical stream
  within float epsilon. Deterministic, CI-able, can say no.
- **Tier 2 — calibration only: backend pixel spread.** Render fixtures
  through 2+ real backends (webgl2, canvaskit) to measure the rasterizer
  noise floor before trusting any pixel comparison.
- Cross-runtime pixel-perfection is NOT the target — the "14 runtimes"
  are one core + different rasterizers; the spread measures backend
  noise, not runtime truth.

## Phases (macOS Metal first — Lars ruled this fine)

0. **Canvas vector verbs** — contract + Metal impl: `draw.path` (fill +
   stroke; paint = solid / linear-gradient / image), transform stack,
   `clip.push.path`. Path as a custody-tracked handle
   (`*Path<built!>`), build-once-draw-many, matching `image.load`
   precedent. Both parts must declare identical signatures or refuse
   loudly on koru-native — landing macos part first is honest.
1. **Decoder** — header/ToC/object stream → typed graph; schema from
   `include/rive/generated` (or defs JSON if found); `riv:inspect`
   verb listing artboards/animations/shapes. No pixels yet.
2. **Player subset** — transform hierarchy eval, path stream → canvas
   path, solid/gradient fills, linear-animation keyframe interpolation,
   draw traversal. Gate: Tier-1 stream diff + Tier-2 pixel check on a
   fixed fixture set.
3. **State machines / inputs / view models / embedded assets.**
4. **Stretch — GPU polygon path coverage on koru-native, then i915.**
   GPU-only — no CPU rasterizer; the pipeline is Metal/GPU end-to-end
   and every Rive runtime is GPU-accelerated (Lars, 2026-11-16). The
   SDF rasterizer has no polygon answer today; coverage means flattened
   paths → tessellated triangle soup → GPU draw per backend. The
   interface Omni consumes stays uniform — implemented on Metal first —
   and the variant/realization surfaces monomorphize it to static calls;
   this phase is the stress test of that machinery (Lars, 2026-11-16).
   i915 is the future forcing-function arm — excluded from current work
   per Lars ruling 2026-11-16; thin-subset already scoped in
   `gpu-render-path.md`.

## Falsifiers

- Tier-1 stream diff fails on a fixture our subset claims to support →
  the player is wrong, not the oracle.
- Koru cannot hold the object graph (tagged records / store rows /
  variant types) without contorting → that is a `koruc` gap; fix lands
  in `~/src/koru`, never a consumer workaround.
- If canvas verbs can't express Rive's draw model without becoming a
  second renderer → the contract design was wrong; revise verbs, don't
  bolt on.

## Open questions for Lars

- Package home: `~/src/koru-rive` standalone (mirrors oshun's
  standalone-ness), `koru-libs/rive` (toolchain-instrument convention),
  or `oshun/rive` (host-surface adjacency)? Verbs themselves belong in
  `libs/canvas` regardless.
- `dev/defs` JSON is NOT on `main` (checked via GitHub API 2026-11-16 —
  404; the docs link is stale). The generated `include/rive/generated/
  *_base.hpp` headers are the available schema — parse those, or
  locate defs in whatever repo the editor uses.
