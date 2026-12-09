# svg on the omni surface — capability map

2026-11-29. Question: what does Omni already have for rendering vector
documents, and what is actually missing for an `svg` kind?

**Verdict: the drawing model is already SVG-shaped. The missing organ is a
reader, not a renderer.** What looked like a week of tessellation work is a
parser spike, because `path.*` + `draw.path` + `transform.*` already are the
SVG painting model — someone built it for the rive probe and the path probes
and it never got named as such.

Sibling checkouts referenced below: `oshun/` and `koru-libs/` under `~/src`.

## 1 — Drawing surface (exists, macOS/Metal arm)

| SVG concept | Omni verb | Where |
|---|---|---|
| `M L Q C Z` | `path.open/move/line/quad/cubic/close`, `path.reset/free` | `oshun/canvas/index.macos.kz:3810+` |
| `fill` + `stroke` on one shape | `draw.path(p, fr/fg/fb/fa, sr/sg/sb/sa, sw, join, cap, evenodd)` | same file |
| `transform="matrix(...)"`, nested `<g transform>` | `transform.push(f, a,b,c,d,e,g)` / `transform.pop` — a 2×3 affine, nestable | `path_probe.k` |
| `stroke` as a curve, not a tessellation | `draw.bezier(x0,y0,x1,y1,x2,y2,w,r,g,b,a)` — SDF true distance, round caps | `bezier.k`, `bezier_holes.k` |
| `clip-path` | `draw.clip.push/pop` (rect), `draw.clip.push.round`, `draw.clip.push.path` | `index.macos.kz` |
| `rect`, `circle`, `polygon` | `draw.rect`, `draw.roundrect`, `draw.circle`, `draw.triangle`, `draw.line` | `index.macos.kz` |
| `linearGradient` / `radialGradient` | `draw.gradient`, `draw.gradient.radial` | `index.macos.kz` |
| `mask`, glass/frost effects | `draw.frost`, `draw.glass`, `draw.bloom`, `draw.mesh` | `index.macos.kz` |
| `image` | `draw.image/texture/imagetint/imagecover`, `image.load` | `index.macos.kz` |
| `text` | `draw.text`, `draw.textface` (SDF atlas) | `index.macos.kz` |
| oracle for eyeballing | `offscreen.open/frame/snap/close` → BMP | every probe |

The path probe is the receipt: `oshun/canvas/tests/path_probe.k` builds a
triangle, a quad blob, a two-cubic wave, an even-odd bowtie, and a
transformed unit triangle — i.e. the SVG cases — in one static frame.

## 2 — Parsing side (partial)

- `koru-libs/dom` — **markup lexer/compiler for the component dialect**, not
  XML: capital tags are component invocations, lowercase passthrough, attrs
  either literal or `{{ ident:type }}`. Reusable scanner habits, but no
  entities, CDATA, namespaces, or self-closing semantics; no SVG meaning.
- `koru-libs/qr` — **SVG writer**: emits `<svg xmlns… viewBox…>` and
  `<path d="…">` for QR modules (`qr/index.kz:346`). Also the
  `once-campfire-koru/avatar` template. Precedent for the export direction.
- `yyjson`, `yaml`, `pcre2` are available if a non-hand-rolled tokenizer is
  ever wanted.
- **No SVG reader exists anywhere in `~/src`** (grep for `viewBox`/`<svg`
  only finds writers).

## 3 — Gap list, ordered by what blocks a first render

1. **`d` attribute parser** — `M L H V C S Q T A Z`, implicit repeated
   commands, relative vs absolute. `H/V` map to `line`; `S/T` reflect the
   previous control point; `Z` closes.
2. **Arc (`A`) has no verb.** No `path.arc` exists. Either add one, or
   convert endpoint arcs to cubics with the standard centre
   parameterisation — the latter keeps the canvas surface untouched.
3. **SVG attribute mapping** — `fill`, `fill-opacity`, `fill-rule`,
   `stroke`, `stroke-width`, `stroke-linecap/join`, `opacity`, inline
   `style`. Small table, no new geometry.
4. **viewBox + `preserveAspectRatio`** — one transform.push at the root;
   `meet`/`slice` is a 3-line choice.
5. **`<text>`** — maps to `draw.text`, but SVG positions text by font
   metrics Omni does not currently agree with. v0: skip `<text>`, or accept
   explicit `x/y/font-size` only.
6. **Gradients** — `draw.gradient*` exists but SVG's
   `userSpaceOnUse`/`objectBoundingBox` and stop semantics need mapping.
   v1.
7. **Kind layer** — `.svg` as a bridge-minted resource, a file watch, and a
   `ui/svg` register block (verbs + scene fragment). This is the part that
   makes it Omni rather than a demo.

## 4 — Spikes, cheapest first

| # | spike | falsifies |
|---|---|---|
| S11a | `svg_probe.k` — hardcoded SVG string → `path.*` → `draw.path` → snap BMP. No window, no kind. | "the canvas path model is a superset of SVG for our subset" |
| S11b | `.svg` file as bridge resource + `ui/svg` block; edit file → surface re-renders | "a vector document is just another resource kind, not a special case" |
| S11c | arcs, `<text>`, gradients | "the reader can grow without new geometry verbs" |

S11a is the one worth doing before anything else: it needs no bridge, no
registry, no window — just a parser and the existing offscreen oracle.

### S11a — done 2026-11-29

`oshun/canvas/tests/svg_probe.k` (new file, uncommitted) parses one `d`
string in a Zig proc and draws it through `path.*` + `draw.path`. Receipt:
`rough/svg-probe.png`.

Covered: `M/m L/l H/h V/v C/c S/s Q/q T/t Z/z`, including relative commands
and `S`/`T` control-point reflection. Not covered: `A/a` (arc).

Two findings worth keeping:

- **A Zig proc can drive the canvas path verbs directly.** The emitted call
  shape is `koru_libs.koru_canvas.path_move_event.handler(.{ .p, .x, .y })`,
  and a `proc …|zig` body sees `koru_libs`, so the parser can live on the
  same seam the canvas uses. No accessor-per-field bridge needed.
- **`koru_canvas` only carries the event structs the translation unit
  reaches.** Zig-side calls are invisible to that reachability pass, so the
  probe warms the verbs from Koru once (`path.open` + move/line/quad/cubic/
  close/free on a throwaway handle) to force emission. Any future proc that
  calls canvas verbs needs the same warm-up — or the canvas should export
  the handlers unconditionally.

Next: `A` (endpoint→cubic), then the XML/attribute layer, then the `ui/svg`
kind.

### S11b — XML reader, native (done 2026-11-29)

`koru-libs/xml/index.kz` — a new package, importable as `koru/xml`. Zig inside
a `.kz`, the same shape as `std/json`'s dom part: no C dependency, no FFI,
compiled into the caller's translation unit.

Why this shape and not the alternatives:

- **C wrapper (expat/libxml2)** — a new build dependency on every target the
  canvas runs on, and a SAX contract to learn, for a subset we can read in a
  few hundred lines. Expat is not currently vendored in koru-libs.
- **`std/regex`** — XML is nested and quote-aware; regex gets a toy parser
  that dies on CDATA, comments and attribute quoting. Wrong tool.
- **Pure-Koru parser** — the language has no runtime string equality today
  (see `dom/index.kz`'s note), which is exactly what attribute lookup needs.
  Zig-in-`.kz` is the native path the std library already takes.

Scope: elements, attributes (single/double quoted), self-closing tags,
character data, comments, CDATA, PIs, skipped DOCTYPE (internal subset
included), the five named entities plus `&#NN;`/`&#xHH;`. Namespaces kept
verbatim, not resolved. Rejected on purpose: DTD validation, external
entities, namespace resolution.

API (1-based node handles, 0 = none): `parse` → i64, `tag`, `text`, `attr`,
`attr-name`, `attr-at`, `attr-count`, `child`, `child-count`, `node-count`,
`error-at`, `free`. One static arena per process; `parse` resets it.

Probe: `oshun/canvas/tests/xml_probe.k` — PI + DOCTYPE-with-subset + comment +
CDATA + single quotes + self-closing + entities all verified:

```
root=svg viewBox=[0 0 10 10] kids=2 gkids=2 d=[M 0 0 L 10 0] cdata=[raw <tag> & stuff]
```

Known limits: mixed content after a child keeps only the first text run (SVG
only needs `<text>` leaves); depth capped at 64; 1 MiB arena, 8192 nodes.

Next: the SVG scene mapping — `<g transform>` stack, `fill`/`stroke` colours,
`rect`/`circle`/`path` → the verbs from S11a.

### S11c — scene mapping (done 2026-11-29)

`oshun/canvas/tests/svg_scene.k` reads `rough/schematic-01.svg` from disk,
parses it with `koru/xml`, walks it with a transform stack, and draws it
through `libs/canvas`. Receipt: `rough/svg-scene.png` (1080×2160, same frame
as the Affinity attempt).

Mapped: `<g transform>` (`translate`/`scale`/`matrix`/`rotate`, composed),
`<rect>` (+`rx`), `<circle>` (as four cubic arcs — canvas has no circle verb),
`<path d>` with fill, stroke, `stroke-width`, `stroke-opacity`, `opacity`,
`fill-rule=evenodd`. The SVG is the source of truth: edit the file, re-run,
new frame.

Two findings that matter for the surface:

- **Instanced primitives ignore the transform stack.** `draw.path` honours
  `transform.push`; `draw.roundrect` does not. With the root at `scale(0.5)`
  the path-built circles moved and the rect chips stayed put — measured, not
  guessed. The probe renders 1:1 to sidestep it. Before the kind layer, either
  the instanced draws learn the stack or the walker bakes the matrix into
  every primitive.
- **`canvas` has no `draw.circle`** (that verb was raylib's). Circles go
  through `path.cubic` with the kappa constant, which is the right shape for
  arcs anyway.

Known gaps: `<text>` (no font mapping yet), gradients, `clip-path`, `A/a` arcs.
The probe leaks one allocation (`file-read` mints a string with
`koru_allocator()` and nothing frees it) — the leak checker catches it; a
`file-free` tor or a static read buffer is the fix.

### S11d — window + gallery entry (done 2026-11-29)

- **Module**: the walker moved out of the probe into `koru-libs/svg/index.kz`
  (`koru/svg`), now scale/offset aware — the matrix is baked into every
  primitive, which also sidesteps the instanced-primitive transform
  inconsistency. `koru/svg:warm(f)` must be called before `render` (the S11a
  emission finding).
- **Window**: `oshun/canvas/tests/svg_live.k` — opens a 620×1120 window,
  renders the scene every frame, snaps `/tmp/svg_live.bmp` at frame 30.
- **Gallery**: entry `svg` (`tork: 18`) in the catalog, dispatch arm renders
  `world.svgdoc` at `scale 0.15`; the scripted twin now selects it at frame
  140 and snaps `/tmp/gallery_svg.bmp` at 148 (quit moved 130 → 158).
  Receipt: `rough/gallery-svg-entry.png`.
- **Shared file**: `canvas/tests/gallery.k` is the one existing file touched —
  +28/−3, all additive (imports, two store fields, one entry row, one dispatch
  arm, three scripted frames).

Still open: gallery placement/clipping is rough (the card overhangs the header
slot), the `file-read` leak, `<text>`, gradients, arcs.

## 5 — Caveats found while mapping

- **The portable arm is partial.** `index.koru-native.kz` declares
  `path.cubic/close/reset/free` with no bodies; the real implementation is
  the macOS/Zig arm (`index.macos.kz`). An SVG reader written against
  `path.*` inherits that split.
- `draw.path` takes no dash array — dashed strokes are a later verb.
- Path handles are module-level and manually freed (`path.free`); a parsed
  document that rebuilds per frame should reuse handles, not mint new ones.
- `draw.bezier` is quadratic-only (SDF-stroked). Good enough for edges;
  cubic strokes go through `path.cubic` + `draw.path`.

## 6 — What this settles about Affinity

The Affinity detour failed on curves and grouping because we were driving an
app's scripting bridge. This map shows Omni does not need that bridge: `path.*`
+ `draw.path` + `transform.*` is the full SVG painting model, and `qr` already
writes SVG. So SVG can be **both** the interchange with a human editor and a
native render target — the editor only has to read and write `.svg`, which
Affinity, Illustrator, Figma and browsers all do. The native surface and the
hand-editable artifact stop being alternatives.
