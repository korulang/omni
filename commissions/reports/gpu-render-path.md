# GPU render-path pricing — i915 on the ThinkPad T590 (HD 620 / KBL-GT2, gen9.5)

Commission: `commissions/gpu-render-path.md` (pinned from surface-contract open
question 5). Investigation only — no code landed, no commit made.
Measured tree: `koru-os-m1` @ working tree as of 2026-11-14 (`koru/native/i915/`,
`session/m1-dumb-kms/NOTES.md`). Sources cited: Intel Kaby Lake OSR PRM
(vols 2a/2b/6/7/11 — public, Intel ark + `Igalia/intel-osrc-gfx-prm` mirror),
Linux i915 headers/sources read as protocol reference only (same discipline
`gt.zig`/`gpublt.zig` already use), Mesa as protocol reference only.

---

## Verdict up front

**The thin subset as commissioned — gradients, alpha blends, blurs, transforms,
textured quads — cannot be built on BCS alone. Intel's own blitter manual draws
the line: alpha BLTs, stretch/rotate, and friends are "3D BLTs" that require the
render engine.** The real decision is therefore not "BCS vs RCS" but:

- **Tier 0 — BCS-plus** (days): extend the *proven* BCS path with gradient
  strips, patterns, ROP tricks. Covers fills, translates, banded gradients,
  opaque compositing. Cannot do per-pixel alpha, scale/rotate, blur, or real
  textures — those get CPU-resolved into backings.
- **Tier 1 — RCS-thin** (weeks, hardware-gated): execlist context + ~20 state
  packets + a fixed set of pre-assembled EU shader blobs. This is the only
  path that satisfies the commissioned thin subset. First blocker is named and
  has a concrete untested fix (below).
- **Tier 2 — "full pipeline"** is not a bounded project; Mesa i965/iris is
  ~15 years of work. For the surface contract's verb list, Tier 1 *is* the full
  path — the remaining distance is shader/state coverage, not architecture.

**Recommendation:** run the Tier-0 gradient proof and the Tier-1 execlist
engagement probe as one hardware session (both are small diffs on proven code),
then decide on RCS-thin with real data. Do not commit to either renderer before
that probe — the execlist question is the whole bet, and it is one MMIO write
away from being answered.

---

## 1. What exists today (verified this session, in-tree)

| Asset | File | Status |
|---|---|---|
| BCS persistent blit compositor | `koru/native/i915/gpublt.zig` | **Proven on T590.** XY_COLOR_BLT + XY_SRC_COPY_BLT per damage rect, fence via `MI_STORE_DWORD_IMM\|GGTT`, cpu=0 on the perf wire during real drags (NOTES.md:1663-1700, 2446-2509). ~16-19 fps flip cap is CPU emit cost (~40 ms paintFrame), not engine. |
| GT probe: forcewake, GGTT rings, MI proof, LRC image, ELSP submit, blit phases | `koru/native/i915/gt.zig` | BCS bare-ring GGTT XY_COLOR_BLT wrote red+magenta to the live scanout — user-visible on panel (NOTES.md:1634-1661). gt5a LRC+ELSP+PPGTT path built but **context did not engage** (PDP0=0 post-run, HEAD-STALLED on the PPGTT batch). |
| Display/KMS regs | `koru/native/i915/regs.zig`, `kms.zig` | modeset, dumb buffers, flips — proven. regs.zig is display-side only (libgfxinit-derived); engine regs live in gt.zig. |
| Wire oracles | `session/m1-dumb-kms/gates/gate-*.py`, KSNAP, `perf f=/gpu=/cpu=` | Working; 400-byte UDP marker cap is a known silent-eat hazard (gate-canvas-wire.py header). |
| ISO pipeline | `session/m1-dumb-kms/work/build-iso.sh` | `bash work/build-iso.sh` → `dist/koru-vbirq9-<sha>.iso`; programs baked via `-Mprogram`. QEMU cannot test any of this — i915 render engines are not emulated. |

Engine bases already in code: **RCS = BAR0+0x2000, BCS = BAR0+0x22000**
(`gt.zig:129-138`). Per-engine block layout proven for BCS: TAIL 0x30,
HEAD 0x34, START 0x38, CTL 0x3c, HWS_PGA 0x80, MI_MODE 0x9c, IMR 0xa8,
INSTDONE 0x6c, ACTHD 0x74 (`gt.zig:61-74`). ELSP = +0x230, PDP0-3 = +0x270
(`gt.zig:109-110`).

---

## 2. Command-stream inventory

### 2a. BCS (blitter, engine 0x22000) — what it actually is

Per KBL PRM Vol 11 ("Blitter"), 2D rendering splits into **classical BLTs**
(this engine) and **3D BLTs** (render engine). The manual names the 3D-only
set explicitly: *"Functions such as Alpha BLTs, arithmetic (bilinear) stretch
BLTs, rotations, transposing pixel maps, color space conversion, and DIBs are
all considered 3D BLTs."* (PRM Vol 11 §BLT Engine Introduction.)

What classical BLT commands give us (opcode table, Vol 11 + Vol 2a; layouts
already proven in `gpublt.zig`/`gt.zig` against Mesa `intel_migrate.c` /
`intel_gpu_commands.h` as protocol oracle):

| Capability | Command | Notes |
|---|---|---|
| Solid fill | `XY_COLOR_BLT` | **proven on panel** |
| Copy/translate | `XY_SRC_COPY_BLT` | **proven**; dst origin offset = free translate |
| Pattern fill | `XY_PAT_BLT`, mono/color pattern, 8x8 tile | patterns can live in cmd stream or memory; useful for dither/checker/halftone |
| ROP logic ops | 16-bit ROP field on every XY blt | AND/OR/XOR/NOT masks — clip/mask tricks, **not** alpha blending |
| Monochrome src/pattern | `XY_MONO_*` family + color expansion | 1-bit masks, fg/bg colors |
| Keyed transparency | transparent-color / dest-transparency-mode fields | 1-bit keyed, not per-pixel alpha |
| Mirror wrap | `XY_SRC_BLT_MODULO_MIRROR` | tiling/repeat effects |
| Scanline/text blits | `XY_SCANLINES_BLT`, `XY_TEXT_BLT`, `XY_TEXT_IMMEDIATE_BLT` | glyph blits with clipping — a real (if dated) text path |
| Tiled variants | `XY_*_TILED_*`, linear-address forms | we run untiled XRGB8888; tiling only matters if we adopt it |
| Fences/flush | `MI_STORE_DWORD_IMM\|GGTT`, `MI_FLUSH`, `MI_CLFLUSH` | **proven** fence pattern in gpublt |

Registers/commands needed beyond what's proven: nothing new for the above —
same ring block, same MI set. `regs.zig` needs no additions; all encodings
already sit in `gt.zig`/`gpublt.zig`.

**Hard limits (documented, not guessed):** no per-pixel alpha blend, no
scaling/stretch, no rotation, no convolution/blur, no texture sampling beyond
8x8 patterns and keyed transparency. A translucent overlay cannot be composited
by BCS at all — `XY_SRC_COPY_BLT` overwrites dst including where src alpha=0.

### 2b. RCS (render, engine 0x2000) — what a draw actually requires

Submission path (gen8+ model, PRM Vol 6 "Execlists" + "Context Descriptor
Format"; Linux `intel_lrc.c`/`intel_engine_regs.h` as protocol oracle):

1. **Engine MODE register** at engine+0x29c — `GFX_RUN_LIST_ENABLE` (bit15)
   must be set or ELSP writes are *undefined*; `GFX_PPGTT_ENABLE` (bit9) for
   PPGTT contexts. **This is the suspected gt5a miss: gt.zig only ever wrote
   MI_MODE (0x9c), never MODE (0x29c).** One MMIO write separates "execlist
   engagement is broken" from "execlist engagement was never enabled."
2. **Context object**: LRCA → GGTT-mapped context. PRM Vol 6: render-engine
   context image is **20 4K pages** (HWSP + register-state + save/restore
   areas); ring context at LRCA+4K carries ring start/head/tail/ctl + PDP0-3.
   gt.zig mapped 2 pages — sufficient shape for BCS, likely undersized for RCS.
   Also: "Render state need not be initialized; the Render Context Restore
   Inhibit bit in the Context/Save image should be set" (Vol 6) — a bit the
   gt5a image did not set.
3. **Register-state image**: `gen9_xcs_offsets` template already embedded in
   `gt.zig:493-517` verbatim from Linux; `buildLrcImage`/`lrcPatch` machinery
   is reusable. Whether the same template serves RCS or a per-class variant is
   needed — Linux keeps per-engine-class offset tables; **unverified which
   table RCS wants** (named unknown).
4. **Context descriptor** → ELSP (UDW then LDW): low dword = flags
   (VALID|PRIVILEGE|FORCE_RESTORE|addressing-mode) | LRCA GGTT offset;
   high dword = ctxid (Linux allocates nonzero IDs; gt.zig wrote 0 —
   legality unverified).
5. **PPGTT**: 3-level PD/PT already hand-built in `blitLrc` (gt.zig:765-790).
   Render-target `SURFACE_STATE` base addresses resolve through the context's
   PDPs — there is no `MI_USE_GGTT`-style bypass for 3D surfaces, so a working
   PPGTT context is effectively mandatory for draws.

State packets for a first draw (Vol 2a opcode list + Vol 6 flow; the steady
state reuses most of these per surface change, not per frame):

- `STATE_BASE_ADDRESS` (surface/scratch base addrs), `PIPELINE_SELECT`
  (GFX vs GPGPU mode)
- Fixed-function state: `3DSTATE_CLIP`, `3DSTATE_VIEWPORT_STATE_POINTERS_*`,
  `3DSTATE_CC_STATE_POINTERS` (color calc/blend factors),
  `3DSTATE_BLEND_STATE_POINTERS` (**the alpha path**),
  `3DSTATE_DEPTH_STENCIL_STATE_POINTERS`, `3DSTATE_SAMPLE_MASK`,
  `3DSTATE_MULTISAMPLE`, `3DSTATE_DRAWING_RECTANGLE` (scissor/clip),
  `3DSTATE_SF`/`3DSTATE_WM`/`3DSTATE_TE`/`3DSTATE_VF` (rasterizer/windower/
  viewport-fog setup — still required even though shading is programmable)
- Shader bindings: `3DSTATE_VS` (+ null GS/HS/DS or minimal passes),
  `3DSTATE_PS`, `3DSTATE_CONSTANT_VS/PS`, `3DSTATE_URB_*`,
  `3DSTATE_BINDING_TABLE_POINTERS_PS`, `3DSTATE_SAMPLER_STATE_POINTERS_PS`
- Geometry: `3DSTATE_VERTEX_BUFFERS`/`3DSTATE_VERTEX_ELEMENTS` — **or skip
  entirely**: gen9 VS can derive positions from `vertexID` + constant-buffer
  uniforms, which removes VF setup for quad/strip primitives
- State structures: `SURFACE_STATE` (render target + textures),
  `SAMPLER_STATE` (filtering/wrap — bilinear lives here), binding table
  (Vol 2d structures)
- Draw: `3DPRIMITIVE`
- Sync: same GGTT fence trick works (MI commands are engine-agnostic);
  execlist completion also has EXECLIST_STATUS/interrupts if wanted

Count for a minimal textured+blend quad: ~15-20 packets + ~6-10 state
structures on first use, then a small dirty-set per frame. This is emit-side
code comparable in size to gpublt's batch builder — the cost is not volume,
it is *correctness surface*: every structure's reserved bits must match the
PRM or the engine faults.

### 2c. Shaders without a general compiler

Gen8+ has **no fixed-function 3D** — every draw needs VS+FS EU programs.
EU ISA facts (KBL PRM Vol 7): native instructions are **128 bits**; opcode
enumeration in Vol 2b; SEND messages cover sampler/URB/RT-write; the whole
ISA is publicly documented. "No general shader compiler" is satisfiable
three ways, in increasing effort:

1. **Pre-assembled blobs**: write ~5-8 shaders once (solid, gradient, texture,
   transform-matrix variants), embed as data. Prior art exists and is
   citable: `intel-gen4asm` in igt-gpu-tools assembles `.g9b` blobs;
   intel-vaapi-driver ships precompiled gen9 `.g9b` kernels; IGT ships
   precompiled GPGPU fill kernels; `jtollet/i915-gpu-packet-filter` generates
   EU binaries outside Mesa and executes them on real gen9 silicon via DRM.
   We may not link/port those — but the EU encoding is documented in the PRM,
   so hand-assembly is legal; using gen4asm *as a dev-time oracle* to check
   our encodings is protocol-reference use, same as Mesa today.
2. **Tiny assembler for a restricted shader subset** (~500-1000 lines):
   cover mov/add/mul/send/fb_write for the ~6 needed programs. Bounded, but
   real ISA work — operand encoding (regions/swizzles/src-mods) is where the
   time goes.
3. **Parameterize, don't specialize**: one "quad shader" pair driven by a
   constant buffer (mode flags: solid/gradient/texture × blend mode ×
   transform matrix) collapses the blob count. This is the design I'd
   recommend — the surface contract's verbs all reduce to textured/gradient
   quads with different constant state.

---

## 3. What each tier buys against the surface contract

Contract verbs (surface-contract.md): fill, roundrect, stroke, text, image,
pattern, transform (translate/scale/rotate), clip, gradient (linear/radial),
blur, glow (additive), blend mode.

| Verb | BCS-plus | RCS-thin |
|---|---|---|
| fill / roundrect / stroke | XY_COLOR_BLT + per-row strips for rounded corners | trivial draws |
| translate | dst-offset copies | VS constant |
| scale / rotate | **no** (CPU pre-render or display-plane scaler — see §5) | VS matrix |
| gradient | strip decomposition (~64-256 XY_COLOR_BLT per gradient, trivial for BCS) — **banded**, or CPU-resolved into backing | FS analytic — smooth |
| pattern | 8x8 XY_PAT_BLT + modulo-mirror | texture |
| image / texture | copy only (no filtering, no scale) | sampler bilinear |
| clip | BCS clip-rect fields on blits | scissor + FS discard |
| text | CPU raster → backing → copy (works today) | atlas texture + quad |
| alpha blend / blend modes | **no** — ROPs are logical, not alpha | BLEND_STATE packet |
| glow (additive) | **no** — must CPU-resolve into opaque backing | additive blend state |
| blur | **no** | 2-pass separable FS + ping-pong RTs |

1080p60 feasibility: HD 620 fillrate is not the constraint — a full-screen
8 MB copy is routine for BCS; RCS state-packet volume per frame is small.
The binding constraint everywhere is the **CPU emit path** (measured ~40 ms
paintFrame, NOTES.md:2498-2509) and hardware iteration latency, not the engines.

---

## 4. The critical unknown: RCS submission (postmortem + next probe)

gt5a built a full LRC+ELSP+PPGTT context and it did not engage: PDP0 read 0
after the run and the PPGTT batch stalled. Three candidate causes, cheapest
first:

1. **Execlist-enable never set** (most likely). PRM Vol 6: ELSP writes are
   *undefined* unless the execlist-enable bit in the engine MODE register
   (engine+0x29c, bit15 `GFX_RUN_LIST_ENABLE`) is set. gt.zig writes MI_MODE
   (0x9c) — a different register. Meanwhile legacy ring mode demonstrably
   works for BCS (that's the whole gpublt path), consistent with MODE
   defaulting to ring-buffer mode at boot. *Fix: `wr(0x2229c, rd|1<<15)` on
   BCS — 1 line.* Caveat: switching BCS to execlist mode may disable the
   legacy path gpublt depends on; probe on RCS (0x2029c) first to keep the
   compositor untouched.
2. **Context image undersized / missing bits**: render context = 20 pages
   (Vol 6); gt.zig allocated 2; restore-inhibit bit unset. Fixable in the
   same probe iteration.
3. **Descriptor details**: ctxid=0 in high dword vs Linux's nonzero
   allocation; FORCE_RESTORE semantics. Secondary.

Alternative submission path worth one probe slot: `MI_SET_CONTEXT` exists in
the KBL opcode list (Vol 2a) — a mid-batch context switch that could bypass
execlists entirely on the legacy ring. Whether gen9.5 honors it for RCS is
**unmeasured**; cost to test is low once the context image exists.

Bare-ring RCS (no context at all): MI commands would likely execute (same as
BCS), but 3D state/draws have no valid GPR/URB/context state to restore —
expected fault, **unmeasured**. Not worth probing before the execlist fix.

**Probe sequence (all pending-hardware, ordered by information per flash):**

- **P0 — execlist engagement on BCS**: set MODE bit15, resubmit the existing
  gt5a-style ELSP batch, watch `PDP0`/`HEAD`/`INSTDONE` markers. Success =
  PDP0=PD-phys and head reaches tail with the blt landing. This single probe
  validates or kills the entire RCS submission model. ~½ session of code
  (gt.zig already has every piece), 1 ISO flash.
- **P1 — RCS context**: same on engine 0x2000 with the enlarged context image
  + restore-inhibit + (if needed) RCS-specific xcs offsets. Proof = MI fence
  write lands (same oracle as gt3/gt4).
- **P2 — first draw**: VS/FS blobs + minimal state set + `3DPRIMITIVE` of one
  solid quad into a GGTT/PPGTT-mapped backing; KSNAP grid reads the pixels.
- **P3 — contract primitive**: gradient quad → alpha-blended quad → textured
  quad, each KSNAP-verified.

QEMU note (per commission): no i915 render-engine emulation exists; every step
above is T590-only. Nothing here is verifiable off-hardware.

---

## 5. Scope estimates (sessions ≈ focused work blocks; hardware iteration is the tax)

| Path | Estimate | Named unknowns |
|---|---|---|
| **BCS-plus** (gradient strips, patterns, ROP, existing compositor) | **2-4 sessions** | banding tolerance at 0.05-alpha wash (measure on panel); whether strip count stays inside ring budget at 1080p (trivially yes — ~2k dwords/gradient); display-plane scaler availability on KBL eDP for cheap zoom (**unmeasured** — regs.zig already carries PFA/PS_* scaler regs from libgfxinit, but whether the eDP pipe path exposes scaling on this panel is unverified) |
| **RCS-thin** (execlist ctx + state packets + ~6 fixed shaders) | **6-15 sessions over 3-8 weeks**, gated on P0-P1 | execlist engagement after MODE fix (**the bet**); RCS xcs-offsets variant; 20-page context layout details; shader kernel-header/binding-table offsets (Vol 7); sampler-state field correctness for bilinear; blend-state packet fields; whether GuC absence bites anything beyond scheduling (gen9 execlists are hardware — GuC optional, expected fine, unverified on our stack) |
| **Full pipeline** | unbounded by definition; for contract verbs ≈ RCS-thin + incremental shader/state coverage, call it **+4-8 sessions** for mipmapping/aniso/MSAA/tiling *if ever wanted* — none are in the contract | — |

The honest framing: "full pipeline" and "thin subset" converge. Once RCS
submission + one draw works, every additional contract verb is *one more
state packet or one more shader blob*, not new architecture. The Mesa-scale
version adds a shader compiler, a state tracker, memory management, tiling,
synchronization — none of which the contract asks for.

**Fallback if RCS never engages** (execlist + MI_SET_CONTEXT both dead):
BCS-plus stands alone. Gradients via strips, transforms limited to
translate, alpha/blur/texture resolved CPU-side into layer backings (the
current comp.zig model already does opaque compositing at cpu=0; translucent
effects pay CPU once per damage, cached in the backing). That is a degraded
but shippable renderer — call it "software effects + BCS compositing," which
is essentially today's architecture plus gradient strips.

---

## 6. The Lantern wash question, answered explicitly

If the thin subset can't do blur, **the wash becomes the gradient it was
always supposed to be.** `rough/VISUAL_LANGUAGE.md` already names this: the
card wash is "accent @ 0.05, clipped, blurred from the top edge down" *and*
the documented gap/fix is `draw.gradient` — "Replaces the wash in every
card." A vertical linear gradient is the single cheapest primitive in either
tier (BCS: ~100 strip fills; RCS: one FS). The blur was only ever a workaround
for the missing gradient.

Where blur genuinely matters in Lantern — the sun halo, bokeh field, pools
of light — the honest BCS-plus degrade is **precomputed sprites**: radial
falloff fields rasterized once (CPU or at init) into backings, then moved by
BCS copy. Static cost amortizes to zero; per-frame it's a blit. Alpha stacks
(rule 5: "many low-alpha shapes") can be resolved CPU-side into the sprite
once — the additive look survives as a baked texture. If RCS-thin lands,
glow becomes a real additive-blend textured quad and blur becomes a
2-pass separable filter — same machinery, two more blobs.

So: **blur is not load-bearing for Lantern's identity; gradients and additive
emission are.** BCS-plus covers the former; RCS-thin covers both natively.

---

## 7. Proof status — pending-hardware, explicitly

No hardware verification was performed in this investigation (no physical
T590 access; QEMU does not emulate i915). Everything above marked "proven"
refers to prior T590 runs recorded in `session/m1-dumb-kms/NOTES.md`; the
execlist hypothesis, RCS state-packet inventory correctness, and shader-blob
viability are **unmeasured** until the P0-P3 probes run.

Prepared for the hardware session (code deltas are sketches, not landed):

- **P0 diff** (~10 lines in `gt.zig`): after `ensureUp()`, `wrAt(RCS/BCS base
  + 0x29c, rd | (1<<15))` before ELSP; enlarge ctx alloc to 20 pages; set the
  restore-inhibit bit per Vol 6 Logical Ring Context Format; rerun `blitLrc`
  markers. Expected wire signature: `gt5a: PDP0=<pdPhys>` (was 0),
  `head==want` SUBMIT-OK, readback red/magenta counts >0 — same oracle as
  the proven gt5b run.
- **P1**: same on RCS base with fence-only batch → `proof[0]==PROOF_MAGIC`.
- **P2/P3**: state-packet emitter (~300-500 lines new Zig, modeled on
  gpublt's batch builder) + embedded shader blobs; KSNAP 4x3 grid per
  `gate-canvas-wire.py`'s EXPECTED-map pattern.
- **Tier-0 diff** (~60 lines in `gpublt.zig`): `emitGradient(dst, x,y,w,h,
  c0,c1, vertical)` = loop of `emitFill` strips (or better: build the ramp
  into a scratch backing once per phase-change, single `emitCopy`); KSNAP
  signature = monotonic R/G/B samples across the gradient axis.

Flash/run steps: `cd session/m1-dumb-kms/work && bash build-iso.sh` →
`dist/koru-vbirq9-<sha>.iso` → flash T590 → shell `gpu` (P0-P2 probes) or
`kms`+`kwin`+drag (compositor path) → UDP listener.log sliced per gate
scripts. Each iteration ≈ build + flash + observe; the P0-P1 pair fits in
one session if the hypothesis holds.

---

## 8. Decision matrix

| | Tier 0 BCS-plus | Tier 1 RCS-thin | Tier 2 full |
|---|---|---|---|
| Effort | days | weeks (hw-gated) | unbounded |
| Contract coverage | ~60% (no alpha/scale/rotate/blur/texture) | ~95% (all verbs; mip/aniso later) | 100%+ |
| Lantern wash | gradient strips — fine | analytic gradient — better | same |
| Lantern glow/bokeh | CPU-baked sprites — works, static | additive quads + real blur | same |
| 1080p60 | yes (engine is idle most of the frame) | yes | yes |
| Biggest risk | none — extends proven path | execlist/context engagement (P0 answers it) | n/a |
| Reuses | gpublt wholesale | gt.zig machinery + gpublt patterns | — |

**Bottom line:** ship Tier 0 regardless (it's nearly free and improves the
compositor today). Bet on Tier 1 *contingent on the P0 execlist probe* — one
MMIO write and one flash answer whether the render engine is reachable at
all. If P0 fails twice (MODE fix + MI_SET_CONTEXT), the fallback is
BCS-plus + CPU-resolved effects, and Lantern still gets its gradient.
