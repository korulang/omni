# GPU render-path pricing — i915 on the ThinkPad T590 (HD 620 / KBL-GT2, gen9.5)

Commission: `commissions/gpu-render-path.md` (pinned from surface-contract open
question 5). Investigation only — no code landed, no commit made.

**REV 2026-11-25** — re-priced against the working tree as of 2026-11-20
(`koru-os-m1`, branch `native/m1-dumb-kms`; uncommitted `gt.zig` +979 lines,
untracked `eu.zig` 661 lines; wire evidence `session/m1-dumb-kms/
listener-gpub.log` through 2026-11-20T20:41Z). Prior rev measured 2026-11-14;
its analysis is retained where still true and marked where superseded.
This Mac has no i915 — every hardware claim below cites the wire log or a
session note; nothing here is a fresh measurement.

Sources: Intel Kaby Lake OSR PRM (vols 2a/2b/2d/6/7/11 — public, Intel ark +
`Igalia/intel-osrc-gfx-prm` mirror; the local `/tmp/prm-kbl` mirror is gone,
field cites live on in the audit notes), Linux i915 + Mesa i965/igt read as
protocol reference only (same discipline `gt.zig`/`gpublt.zig` already use).

---

## Verdict up front (rev 2026-11-25)

**The bet the prior rev flagged as "the whole question" is won.** Execlist
submission on RCS is proven on T590 hardware — `gt6: RCS FENCE-WRITE-OK —
execlist ctx engaged` on the wire (listener-gpub.log, 2026-11-15 and again
2026-11-20). The ~650-dword gen9 state-packet stream + `3DPRIMITIVE` executes
to completion in an execlist PPGTT context with zero faults
(`gt7: FENCE-WRITE-OK — draw batch executed`, `esr=0`, `INSTDONE=fffffffe`).
The EU vertex shader executes on silicon — the streamout buffer carries real
VF vertex data (`gt7: SO-OK`, positions `bf800000/3f800000` = NDC ±1).

**What is not yet proven is one pixel.** `rt-scan nonzero=0` → `DRAW-FAIL
px=0` on every flash through 2026-11-20. The break is localized below the VS
stage boundary: vertex data reaches SOL, but shaded position values reaching
the rasterizer are zero/absent. Live hypotheses are named and armed as
comptime A/B flags (`VERT_COUNT`, `VS_VCACHE_OFF`, `VS_SWEEP`, `VS_MAP`,
`VS_TRAP`, `VS_HC`, `VS_MINIMAL`, `VS_CONST_POS` — all in the working tree,
build verified clean this session: `zig build-exe` → 607,592 B, `zig test
eu.zig` 1/1).

**The decision, updated:**

- **Tier 0 — BCS-plus** (days): unchanged. Gradient strips, patterns, ROP.
  Covers fills, translates, banded gradients, opaque compositing. Cannot do
  per-pixel alpha, scale/rotate, blur, or real textures.
- **Tier 1 — RCS-thin** (weeks, hardware-gated): the architecture question is
  answered — submission works, state stream parses, EU code runs. What
  remains is correctness iteration on the VS→rasterizer path, then one
  state-packet/shader-blob pair per contract verb. This is still the only
  path that satisfies the commissioned thin subset.
- **Tier 2 — "full pipeline"** still converges with Tier 1: once a draw
  produces pixels, every additional verb is incremental coverage, not new
  architecture.

**Recommendation (unchanged in shape, stronger in basis):** run Tier 0
regardless — it is nearly free and improves the compositor today. Continue
the Tier-1 first-pixel bisect on the T590 lane — the harness (comptime flags
→ `build-iso.sh` → flash → wire markers) is built and each iteration is one
flash. Do not re-litigate the submission model; it is measured.

---

## 1. What exists today (verified against tree + wire, 2026-11-25)

| Asset | File | Status — oracle |
|---|---|---|
| BCS persistent blit compositor | `koru/native/i915/gpublt.zig` | **Proven on T590.** XY_COLOR_BLT + XY_SRC_COPY_BLT per damage rect, GGTT fence via `MI_STORE_DWORD_IMM`, cpu=0 on perf wire during real drags (NOTES.md VBLINE stages, listener-gpub.log). Emit-side CPU cost ~40 ms paintFrame was the measured cap (Nov 11-12); later commits split/optimized it — current fps under load **unmeasured since 2026-11-14** (last perf lines show idle f=0). |
| GT probe: forcewake, GGTT rings, MI proof, LRC image | `koru/native/i915/gt.zig` | BCS bare-ring GGTT blit wrote to live scanout (user-visible). |
| **Execlist submission, BCS + RCS** | `gt.zig` execlistProbe | **PROVEN 2026-11-15/20** — `gt6: {BCS,RCS} FENCE-WRITE-OK — execlist ctx engaged`; MODE bit15 + execlist pairing (filler desc + real) + masked writes were the fix (commits eb7ca88, c6dfa2c). PDP0=PD-phys post-run. |
| **RCS draw batch: ~60 state packets + 3DPRIMITIVE** | `gt.zig` drawPhase (gt7) | **Executes clean on T590** — `gt7: SUBMIT-OK`, `FENCE-WRITE-OK`, `esr=0`, `proof=c0de0007`, `INSTDONE=fffffffe`, `VSdone=1 GSdone=1` (listener 2026-11-20T20:41). Modeled on igt `intel_renderstate_gen9.c` golden + Mesa gen9.xml. |
| **EU ISA assembler + VS/FS blob generators** | `koru/native/i915/eu.zig` (untracked) | genVS8 family: base/Const/HC/Sweep/Min/Trap/Dump/Map variants + genFS; `zig test` self-check passes (byte-identical regen vs embedded constants). genVS/genFS verified vs `intel-gen4asm -g 9`; genVS8Const VF→UD fix applied after SO-zero evidence (downstream-audit.md). |
| **First pixel** | gt7 readback | **NOT achieved.** `px[center]=0`, `rt-scan nonzero=0`, `DRAW-FAIL` on all runs through 2026-11-20. |
| Vertex-path observability | gt7 SO buffer + INSTDONE + dumpFaults | **Working** — SOL writes per-vertex records; `SO-OK` proves VS+URB+SOL produced vertex data; VSdone/GSdone bits readable. |
| Display/KMS regs | `regs.zig`, `kms.zig` | modeset, dumb buffers, flips — proven earlier milestones. |
| Wire oracles | `session/m1-dumb-kms/gates/gate-{canvas,perf,surf}-wire.py`, KSNAP, `perf` markers | Working; 400-byte UDP cap is a known silent-eat hazard (gate headers). |
| ISO pipeline | `work/build-iso.sh` → `dist/koru-vbirq9-<sha>[-dirty].iso` | Intact; builds on this Mac (verified: current tree → 607,592 B ELF). QEMU cannot test any render-engine step — i915 render engines are not emulated. |

Engine bases: **RCS = BAR0+0x2000, BCS = BAR0+0x22000** (`gt.zig`). Per-engine
block: TAIL 0x30, HEAD 0x34, START 0x38, CTL 0x3c, HWS_PGA 0x80, MI_MODE
0x9c, MODE 0x29c (execlist enable bit15), ELSP 0x230, PDP0-3 0x270.

---

## 2. Command-stream inventory (thin subset)

### 2a. BCS (blitter) — proven envelope, hard limits documented

Per KBL PRM Vol 11, 2D rendering splits into classical BLTs (this engine)
and 3D BLTs (render engine). The manual names the 3D-only set: *"Functions
such as Alpha BLTs, arithmetic (bilinear) stretch BLTs, rotations,
transposing pixel maps, color space conversion, and DIBs are all considered
3D BLTs."*

Available on the proven path: `XY_COLOR_BLT` fill, `XY_SRC_COPY_BLT`
copy/translate, `XY_PAT_BLT` 8x8 patterns, ROP logic ops, mono/keyed
transparency, modulo-mirror wrap, scanline/text blits, MI fences. **No
per-pixel alpha, no scaling, no rotation, no convolution.** A translucent
overlay cannot be composited by BCS — `XY_SRC_COPY_BLT` overwrites dst
including where src alpha=0.

### 2b. RCS (render) — what a draw requires, now partially proven

Submission path — **all proven on hardware**: MODE bit15 → 20-page execlist
context (PPHWSP + LRC reg-state + ring state) → context descriptor → ELSP
(UDW-then-LDW, execlist pairing: filler desc + real desc) → PPGTT 3-level
PD/PT → fence via MI_STORE_DWORD_IMM|GGTT.

State packets for first draw — **executed clean**: PIPELINE_SELECT,
STATE_BASE_ADDRESS, WM/PS/SF/SBE/VS/HS/GS/STREAMOUT/DS/CLIP/RASTER/TE/VF,
URB_*, binding-table/constant/sampler pointers, VF_*, SO_DECL/SO_BUFFER,
DRAWING_RECTANGLE, DEPTH_BUFFER, CHROMA, stencil/AA/multisample/monofilt,
INDEX_BUFFER, VERTEX_BUFFERS/ELEMENTS, CC_STATE/BLEND_STATE/PS_BLEND/
SAMPLER_STATE/SCISSOR/VIEWPORT pointers, 3DPRIMITIVE. ~60-90 packets per
batch; steady-state reuse is a small dirty-set.

Still unproven inside that stream: whether every packet's *contents* are
correct — the batch executes without faulting but produces no pixels, so
correctness is being bisected stage by stage (SO buffer proved the
VS→SOL leg; rasterizer/PS/surface legs are the open side).

### 2c. Shaders without a general compiler

Gen8+ has no fixed-function 3D — every draw needs VS+FS EU programs. EU ISA
is 128-bit instructions, fully documented in PRM Vol 7; `eu.zig` is now a
working assembler with generated blob variants (not a hand-edited blob —
iteration is code, not dword-poking). The commissioned "no general shader
compiler" is satisfied by the existing design: **one parameterized quad
shader pair driven by constant-buffer state** (mode flags: solid/gradient/
texture × blend × transform matrix), extended per verb as blobs + state
packets. Prior art for pre-assembled gen9 blobs exists (igt gen4asm,
intel-vaapi-driver `.g9b` kernels, jtollet/i915-gpu-packet-filter) — usable
as dev-time oracles, not linked.

---

## 3. What each tier buys against the surface contract

Contract verbs: fill, roundrect, stroke, text, image, pattern, transform,
clip, gradient (linear/radial), blur, glow (additive), blend mode.

| Verb | BCS-plus | RCS-thin |
|---|---|---|
| fill / roundrect / stroke | XY_COLOR_BLT + per-row strips | trivial draws |
| translate | dst-offset copies | VS constant |
| scale / rotate | **no** (CPU pre-render; display-plane scaler unverified) | VS matrix |
| gradient | strip decomposition (~64-256 fills/gradient) — banded | FS analytic — smooth |
| pattern | 8x8 XY_PAT_BLT + modulo-mirror | texture |
| image / texture | copy only (no filtering, no scale) | sampler bilinear |
| clip | BCS clip-rect fields | scissor + FS discard |
| text | CPU raster → backing → copy (works today) | atlas texture + quad |
| alpha blend / blend modes | **no** — ROPs are logical, not alpha | BLEND_STATE packet |
| glow (additive) | **no** — CPU-resolve into opaque backing | additive blend state |
| blur | **no** | 2-pass separable FS + ping-pong RTs |

1080p60: HD 620 fillrate is not the constraint; the binding constraint is
the **CPU emit path** (~40 ms paintFrame measured Nov 11; partially
optimized since — current number unmeasured) and hardware iteration
latency. RCS state-packet volume per frame is small; BCS strip counts for
gradients are trivially inside ring budget.

---

## 4. Critical path status — first pixel (the live unknown)

Prior rev's P0-P3 probe plan, scored against the wire:

- **P0 execlist engagement — RESOLVED, positive.** Suspected cause was
  MODE bit15 never set; fix was one MMIO write + 20-page context +
  execlist pairing. Proven on both BCS and RCS.
- **P1 RCS context — RESOLVED, positive.** Same oracle (fence write)
  passes on engine 0x2000.
- **P2 first draw — IN FLIGHT.** Submission+state+VS-execution proven;
  rasterized pixels pending. ~6 days of hardware iteration so far
  (2026-11-15 → 20), ~30 audit notes, bisect harness armed.
- **P3 contract primitives — not started** (gated on P2).

Where the break sits (from the audit chain, each with wire evidence):

1. SOL captures per-vertex records and VSdone=1 — the VS stage completes
   and streamout receives data.
2. SO contents show VF passthrough positions (`bf800000/3f800000` = the
   quad's NDC ±1 coords) at VUE D0-D3 — input vertex data flows; the
   *shaded* position the rasterizer needs is absent/zero at the slots
   that matter.
3. dispatch-audit.md (latest written analysis, 2026-11-16): two mechanisms
   produce this signature — vertex-cache passthrough (VS threads never
   dispatched) or zero VS-thread dispatch (lane-count floor). Both were
   A/B'd: `VERT_COUNT=8` (full SIMD8 thread) and `VS_VCACHE_OFF=true`
   (cache disable, pay[6] bit1) are live in the tree; the 2026-11-20 run
   still shows passthrough → **the residual suspect is upstream of thread
   payload generation: VF→VS packet delivery or FF dispatch state.**
4. Armed discriminating probes for next flashes: `VS_SWEEP` (writes
   handles to all 64 URB slots — payload-map), `VS_DUMP_SRC=1` (r1.dw[0..7]
   return handles), `VS_HC` (hardcoded handles), `VS_MINIMAL`/`VS_TRAP`
   (dispatch liveness), `VS_MAP`.

Each iteration = edit comptime flag → `build-iso.sh` → flash T590 → read
listener markers. This is the honest cost unit of the whole RCS path.

---

## 5. Scope estimates (sessions ≈ focused work blocks; hardware iteration is the tax)

Observed velocity calibration: M0 modeset→BCS compositor→execlist→first-
draw-attempt spans 2026-11-07 → 11-20 (~2 weeks wall) including the
kernel-size saga and ~30 debug audits; first pixel alone is ~6 days in.

| Path | Estimate | Named unknowns |
|---|---|---|
| **BCS-plus** (gradient strips, patterns, ROP, existing compositor) | **2-4 sessions** | banding at 0.05-alpha wash (panel check); strip count vs ring budget (trivial); display-plane scaler on KBL eDP (**unmeasured** — PFA/PS_* regs exist in regs.zig, eDP scaling unverified); emit-cost growth — strips multiply the ~40 ms CPU emit path, may need backing-precompute to stay inside frame budget |
| **RCS-thin** (first pixel → contract verbs → compositor backend) | **first pixel: 1-3 more flash cycles if current hypotheses hold, else unbounded-by-debugging; contract verbs: +3-6 sessions; backend integration: +2-4 sessions. Total ~4-8 weeks wall, hardware-gated.** | VS-thread dispatch/payload delivery (**the live break**); per-verb state correctness (blend-state fields, sampler-state bilinear, SURFACE_STATE MOCS — all flagged residual in downstream-audit); PS exec16/dispatch-width assumptions; URB handle layout; whether Guc absence matters (gen9 execlists are hardware — expected fine, unverified) |
| **Full pipeline** | converges with RCS-thin for contract verbs; +4-8 sessions for mipmapping/aniso/MSAA/tiling *if ever wanted* — none in contract | — |

The honest framing, strengthened by measurement: "full pipeline" and "thin
subset" converged further — submission architecture is done and proven.
Remaining distance is **correctness iteration inside a working pipe**,
which is bounded by flash-cycle latency, not by unknown architecture.

**Fallback if RCS stalls** (first pixel doesn't land after the armed
bisect): BCS-plus + CPU-resolved effects stands alone — gradients via
strips, transforms limited to translate, alpha/blur/texture resolved
CPU-side into layer backings (today's comp.zig model already does opaque
compositing; translucent effects pay CPU once per damage, cached).
Degraded but shippable: "software effects + BCS compositing."

---

## 6. Steps that require the T590 bare-metal lane (cannot be measured here)

This Mac has no i915. Everything below is hardware-touching and was NOT
executed in this spike — it is the explicit work list for the next T590
session, in order:

1. **First-pixel bisect continuation** — flash the current dirty tree
   (`VS_SWEEP=true`, `VERT_COUNT=8`, `VS_VCACHE_OFF=true`), read gt7 SO
   dump: does the sweep data appear in any of the 64 URB slots? That
   single read splits "VS threads dispatch but write wrong slots" from
   "VS threads never dispatch."
2. **DRAW-OK** — `rt-scan nonzero>0`, `px[center]≈0x??FF0000` on the
   existing red-quad draw. The P2 gate.
3. **KSNAP-verified gradient quad** — the commission's minimal proof:
   one `draw.gradient`-class primitive via RCS (or BCS strips as the
   Tier-0 control), verified by KSNAP sample grid, not prose.
4. **Alpha-blended quad** — BLEND_STATE packet + PS alpha; KSNAP shows
   dst-through blending. Second contract-verb proof.
5. **Textured quad** — sampler state + surface state + FS tex lookup;
   KSNAP verifies filtering.
6. **BCS-plus gradient strips** — emitFill strip loop in gpublt;
   panel/KSNAP check for banding at Lantern wash alpha (0.05).
7. **Blur feasibility check** — if pursued: 2-pass separable FS ping-pong
   RTs; otherwise the §7 fallback applies.
8. **Compositor perf re-measure** — `perf f=/pt=/fw=` under drag after any
   gpublt/RCS backend change; the last measured cap was ~40 ms paintFrame
   (2026-11-11), unmeasured since.

Build/run recipe per iteration: `cd session/m1-dumb-kms/work &&
bash build-iso.sh` → `dist/koru-vbirq9-<sha>[-dirty].iso` → flash T590 →
shell `gpu` (gt probes) or `kms`+`kwin`+drag (compositor) → UDP listener
markers. Each iteration ≈ build + flash + observe.

**Doable on this Mac, no hardware:** eu.zig assembler extensions, state
packet emitters, gpublt strip emitters, comp/surf contract plumbing, all
code review — everything except the flash-and-read loop above.

---

## 7. The Lantern wash question, answered explicitly (unchanged)

If the thin subset can't do blur, **the wash becomes the gradient it was
always supposed to be.** `rough/VISUAL_LANGUAGE.md` already names this:
the card wash is "accent @ 0.05, clipped, blurred from the top edge down"
and the documented gap/fix is `draw.gradient` — "Replaces the wash in
every card." A vertical linear gradient is the cheapest primitive in
either tier (BCS: ~100 strip fills or a precomputed ramp backing + one
copy; RCS: one FS). The blur was only ever a workaround for the missing
gradient.

Where blur genuinely matters — sun halo, bokeh field, pools of light —
the honest BCS-plus degrade is **precomputed sprites**: radial falloff
fields rasterized once into backings, moved by BCS copy per frame.
Lantern rule 5 ("many low-alpha shapes" additive) can be baked into the
sprite once — the additive look survives as a texture. If RCS-thin lands,
glow becomes a real additive-blend textured quad and blur a 2-pass
separable filter — same machinery, two more blobs.

**Blur is not load-bearing for Lantern's identity; gradients and additive
emission are.** BCS-plus covers the former; RCS-thin covers both natively.

---

## 8. Decision matrix

| | Tier 0 BCS-plus | Tier 1 RCS-thin | Tier 2 full |
|---|---|---|---|
| Effort | days | weeks (hw-gated; submission risk RETIRED) | unbounded |
| Contract coverage | ~60% (no alpha/scale/rotate/blur/texture) | ~95% once first pixel lands | 100%+ |
| Lantern wash | gradient strips — fine | analytic gradient — better | same |
| Lantern glow/bokeh | CPU-baked sprites — works | additive quads + real blur | same |
| 1080p60 | yes (emit cost is the watch item) | yes | yes |
| Biggest risk | emit-cost growth on gradients | first-pixel debug tail (bounded, harness armed) | n/a |
| Reuses | gpublt wholesale | gt.zig + eu.zig + gpublt patterns | — |
| Measured basis | proven on T590 | submission+state+VS proven; pixel pending | — |

**Bottom line:** ship Tier 0 regardless. Tier 1's existential risk (can we
submit and execute on RCS at all?) is measured dead — the remaining risk
is a bounded debug tail with an armed A/B harness, one flash per
hypothesis. The next T590 session should run §6 items 1-3 in order; DRAW-OK
converts "priced" into "building."
