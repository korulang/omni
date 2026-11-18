# Commission — Rive leaf: authored .riv as a bound, store-driven surface

Pinned from session conversation, 2026-11-18. Runnable cold by a
sub-agent. Direction approved by Lars in session; the ask is the
BINDING PLANE — not a renderer. koru-rive already decodes, evaluates,
and emits renderer-neutral ops; what authored content needs is a way
for Koru data and inputs to drive it.

## The ask

Consume authored `.riv` files as bound leaf surfaces inside Koru:
decode → view-model schema bound from Koru store/`std/ctx` →
state-machine inputs → `kr/rive:ops` → canvas verbs → pixels —
verified against the rive-cpp reference running the identical script.
Two realizations of one contract: a RUNTIME path (`kr/rive:open` +
control verbs, for Omni leaf nodes and agent-built UI) and a
COMPILE-TIME path (`riv2k` build-time codegen emitting a typed Koru
module, for assets known at build time). Both emit the same ops
stream; ops-parity between them is the gate that proves the split.

Rive is the authoring ecosystem (designer tool, existing .riv corpus,
view-model binding schema); Koru is the runtime and binding target.
Lua scripting is NOT ported — data and logic live Koru-side
(std/store + std/ctx). Files requiring internal script logic are a
named gap, not a work item, unless a chosen artifact demands it.

## What exists to stand on (measured 2026-11-18, this session)

- `~/src/koru-rive` — the runtime. `rive/index.kz` (~6k lines)
  decodes .riv → typed object graph; eval emits `kr/rive:ops` OpRec
  streams replayed through canvas verbs. Oracle state: 32 PASS /
  1 FAIL pixel gates (`oracle/gates.json`, `run_gates.py`,
  `pixel_oracle.py`); provenance sidecars classify every ours asset
  fresh/stale/unprovenanced (3 fresh / 30 stale at last run — most
  renders predate the newest canvas source); `mesh` is the sole
  FAIL, renderer-lane worklist.
- Public verb surface (audited `rive/index.kz` `~pub tor` decls):
  `open{path}`, `free`, `vm.bind{r,vm:i64,inst:i64}`, `vmdump`,
  `smdump`, `bindump`, `inspect`, `paths`, `transforms`, `pathops`,
  `drawops`, `keyed`, `fontdump`, `abnames`, `cl1dump`, `corpusdump`,
  and eval verbs `ops/opsdump/draws/meshops/tessdump/strokedump`
  `{r,ab,frame}`.
- MISSING for leaf consumption — eval internals exist, export don't
  invent: `smInputBoolAt`/`smInputEventFrame`/`ensureSmInputs` are
  internal; no `vm.set`/`vm.get` by property path; no `input.fire`;
  no VM instance materialization from external data.
- Corpus: 433 `.riv` in `rive-cpp/tests/unit_tests/assets/`
  (vendored, untracked). `oracle/CORPUS_SWEEP.txt` (391 fixtures,
  Tier-1 signature compare, 2026-11-16): 67 full-pass / 27 partial /
  297 fail — and EVERY real authored demo file scores 0/30
  (`car_widgets_v01`, `jellyfish_test`, `data_viz_demo`,
  `spotify_kids_demo`, `rewards_demo`, all `joystick_*`).
  Authored-content consumption currently works only for
  unit-test-shaped files.
- VM/SM/databinding families present and partially green:
  `viewmodel_*` (`deep_chain`, `fan_out`, `instance_chain`,
  `runtime_file`, `self_reference`, `image_reset`,
  `vm_listener_fire_event` all 30/30), `data_bind_*`, `stateful_*`,
  `component_list_*`, `listener_*`; `scripted_*` mostly FAIL
  (Lua — named gap).
- Candidate artifacts (strings-census only — contents unverified,
  that is L1 work): `inventory_demo_test_v2.riv` (388K —
  infoArtboard/itemArtboard, parent/child ViewModel data contexts,
  listeners, enum binding; absent from the sweep) primary;
  `joystick_databound_keyframe_test.riv` (4K — VM+SM+keyframes)
  minimal companion.
- `~/src/oshun/index.kz` — THE markup language:
  `oshun:component(seed,spec){ <tag attr="v" attr={{p:t}}> }` →
  comptime transform → `std.store` spec-row seeds. Agent-writable UI
  description; handlers stay outside markup (`! draw` arms own
  behavior); dynamic collections via store+template; `bind="s.f"`
  captures row handles for dispatch.
- `~/src/oshun/SCENE.md` — markup → spec seeds → solver → CmdView →
  paint; host verbs a separate family; component library grows from
  the dialect.
- `~/src/omni/docs/surface-contract.md` — draft v0: bounded pixel
  planes; compositor owns placement/z/lifecycle; `phase{t}` animation
  input; backend-neutral; structural (not pixel-exact) parity gate.
- `~/src/omni/rough/rive_card.kz` — prior art: a proto-leaf already
  renders clfp Main driven by `world.frame` inside the gallery
  surface (commit e70139f).
- `std/ctx` (`koru_std/ctx.kz`) — compile-time lexical scope
  injection: `ctx(store) |> call()` fills params from store fields
  by name+exact-type, transitively cloned; zero runtime cost.
- `std/store` — typed columns, watch/query; the runtime data plane.
- Reference/oracle pipeline: `oracle/render_browser.mjs`,
  `render_ref.mjs`, `dump.cpp`/`dump_segs.cpp` goldens,
  `tier1_compare.py`, `first_divergence.py`, `run_gates.py` +
  per-gate `opts`; probes need
  `KORU_BACKEND_LIBPATH=~/src/oshun/canvas/koruos-darwin` on darwin.
- `~/src/koru-rive-vm` — STALE sibling checkout of koru-rive (behind
  master, uncommitted pair images). Do not duplicate work there;
  disposition is an open question below.

## The binding model (decided in session, 2026-11-18)

Static/dynamic split: SCHEMA AND STRUCTURE compile-time; VALUES,
INPUTS, TIME runtime. Even a fully codegen'd module is driven by
Omni-side data — VM property values, SM input events, the playhead.

- RUNTIME path: `kr/rive:open` + control verbs. Leaf nodes and
  agent-built UI load .riv dynamically; VM values arrive as runtime
  sets.
- COMPILE-TIME path: `riv2k` build-time tool decodes .riv → emits a
  typed Koru module whose surface IS the VM schema as tori params;
  `std/ctx(store)` injects store fields by name+type at compile
  time; koruc typechecks the whole join. No Rive format knowledge
  enters koruc — codegen is a tool, same precedent as
  `tools/extract_schema.py`.
- Lua → REJECTED as interpreter (backwards); transpile deferred —
  data/logic binds Koru-side instead. Script-dependent files are a
  named gap per-artifact.

## Oracle stack

- Tier-1 ops-stream equality EXTENDED TO SCENARIOS: scripted
  (vm.set / input.fire / advance) sequences; ours and the rive-cpp
  reference execute the identical script; streams must match. Names
  the layer before pixels (`first_divergence.py` discipline).
- Tier-2 pixel gates unchanged: `gates.json` + per-gate `opts` +
  `pixel_oracle.py`; new scenario renders get provenance stamps —
  render → stamp → freeze, no retroactive freshness.
- Coverage metric: `CORPUS_SWEEP.txt` regeneration — 67/391 is the
  honest "can consume authored content" baseline; it grows on real
  files, not just unit fixtures.

## Phases

- **L0 — leaf contract + control verbs.** Write the contract doc
  (the API Omni/oshun consumes: open/select artboard, VM get/set by
  property path, input.fire, advance/ops). Export the missing verbs
  on `kr/rive`; eval internals already exist. Gate: a probe drives an
  already-green fixture (clfp SM-input class) through the new verbs
  and reproduces its committed ops stream byte-identically.
- **L1 — first bound artifact.** Census candidates (inspect/abnames
  counts of artboards/SMs/VMs/properties — filename evidence is not
  ground truth), pick ONE authored .riv. Scenario gates vs rive-cpp
  reference: bind store-shaped data, fire inputs, advance;
  ops-parity first, pixels second. Deliverable includes the
  VM-schema→store-type mapping table — it grounds every later phase.
- **L2 — riv2k static realization.** Build-time decode → typed Koru
  module; VM schema as params; `ctx(store)` binding; ops-parity vs
  the dynamic path byte-identical = the gate. Data+generic-eval
  emission first; per-file specialized eval is the named stretch.
- **L3 — markup integration (likely separate oshun-scoped
  commission).** `rive` element in the oshun dialect lowering to a
  leaf spec row — agent-authored markup hosting designer-authored
  artboards bound to sibling store data. Named here so L0's contract
  serves it; not built in this commission.

## Falsifiers

- Ops-stream diff fails on a feature the leaf claims → the runtime is
  wrong, not the oracle.
- VM schema cannot map onto store/ctx types without contortion →
  `koruc` gap; the fix lands in `~/src/koru`, never a consumer
  workaround (koru-libs doctrine applies here too).
- Canvas verbs cannot carry leaf ops without becoming a second
  renderer → revise the contract, don't bolt on (rive-runtime.md
  falsifier, still binding).
- riv2k output ops ≠ dynamic-path ops on the same (artboard, frame,
  values, inputs) → the static realization is wrong.
- The chosen artifact turns out script-dependent → pick another or
  name the gap honestly; do not transpile Lua to make it pass.

## Named non-goals

- Lua interpreter (rejected — backwards).
- Lua→Koru transpiler (deferred; revisit only if a real artifact
  demands internal script logic).
- i915 backend (named future arm per gpu-render-path.md).
- Pixel-parity with rive-cpp's rasterizer (structural/ops parity is
  the target; AA noise floor already measured).
- Scene-level layout authority — Omni/oshun solver owns placement;
  the leaf renders inside its allotted rect.
- Window management of any kind (surface-contract.md scope).

## Open questions for Lars

- Final artifact pick after L1 census — or name a specific .riv you
  intend to ship; that file beats any test asset as the forcing
  function.
- Leaf module home: extend `kr/rive` in place vs a sibling module —
  the L0 contract doc decides, flagged for ruling.
- L3 markup element: fold into this commission's tail or issue as an
  oshun-scoped commission once L0 lands?
- `~/src/koru-rive-vm` stale checkout: merge-back, archive, or leave?
  it has uncommitted `oracle/images/pair_*.png` modifications.
- `commissions/rive-runtime.md` sits untracked in this repo — commit
  it alongside, or leave for its owning session?

## Status

Drafted 2026-11-18 for Lars's review. No work commissioned yet —
phases activate on his word.

Generated with [Devin](https://devin.ai)

Co-Authored-By: Devin <158243242+devin-ai-integration[bot]@users.noreply.github.com>
