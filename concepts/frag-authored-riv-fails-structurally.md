---
type: belief
id: frag-authored-riv-fails-structurally
provenance: session 2026-11-18 (Lars + Leo) — koru-rive authored-file parity probe
ts: 2026-11-18
tags: [koru-rive, rive, parity, oracle, authored-content, structural]
---

# Authored .riv failures are structural, not timeline-shaped

**Belief.** Every authored demo scoring `0/30` in the corpus sweep was read as
evidence that the binding/timeline plane was missing — that the leaf could not
consume authored content until values, inputs, and time were modelled. That
reading is wrong. The failures are structural and are reachable with **zero
inputs, zero state-machine drive, and zero time**: drawable traversal loses
subtrees, nested artboard instances were never expanded, one fill-rule constant
was mapped to the wrong enum member, and absent paint properties were read as
transparent.

**Why it matters.** It reorders the work. A static, zero-input ops comparison
against authored files is a legitimate first gate and costs almost nothing,
while the fold/timeline model is *not exercised* by any of it and therefore is
neither confirmed nor contradicted. Any plan that puts the timeline first is
paying for a model before it has tested whether the content even arrives.

**Resolved since first written (2026-11-18, same day).** The class is real and
one member of it is fixed: ancestor opacity was never propagated, so hidden
subtrees were drawn (car_widgets TIRE PRESSURE: 254 drawables against the
reference's 68, red palette against its green). With that, nested-instance
expansion, and gradient paint colour fixed, car_widgets sits at 628 drawables
against 612 and the smallest authored file is op-identical. The remaining
classes are named in `oracle/AUTHORED_PARITY.md`, not mysterious.

A second, sharper lesson came from the fix: five rounds of predicate-sweeping
produced a confident wrong answer — "the drawn set is the paints whose colour
is keyframed" reproduced 54 of the reference's 53 fills — and what killed it
was testing it against the artboards that already matched. A correlation that
reproduces one file's number is not a rule until it survives the files that
already work.

**Evidence.** `oracle/authored_parity.py` (koru-rive) and
`oracle/AUTHORED_PARITY.md` — the smallest authored file is op-identical to the
reference; the per-artboard table attributes each remaining delta to a named
class. Do not restate the numbers here; they move with the decoder.

**Still open, and each is a named class rather than a mystery:** the
`ForegroundLayoutDrawable`(513) tier is blocked on layout solving; car_widgets'
TIRE PRESSURE is culled 3.7:1 by a rule that is structural and frame-invariant
and is not paint visibility, opacity 0, or animation; car_widgets' clips are
feather path-effects (`shape_paint.cpp` inner-path insets), not `ClippingShape`;
jellyfish is a mesh file and belongs to the mesh worklist.

**What the remaining failure is made of (2026-11-18, later).** The residual is
not a list of unexplained counts. It resolves into four projects with distinct
causes: layout placement (ForegroundLayoutDrawable rects are uniformly offset
because their positions are solved, not stored), draw ordering (ColorGuide has
38/38 identical drawables in a different order), feather clips (rive draws the
feather's inner path; we draw neither), and mesh. Two of them — ordering and the
G_Meter minus-three — share a single blocker: the reference stream carries no
stable drawable id, and this rive-cpp exposes none on components, so both the
ordering rule and keyframe-group identity are inferred from proxies. Two
smaller ones (per-run text, G_Meter) sit behind the same blocker.

The lesson worth keeping: a count delta is a *symptom*. Four of them collapsed
into one missing instrument, and the instrument turned out to be unavailable
without touching the vendored runtime.

**Capability is per layer, not per file (2026-11-18, later still).** The contract
first stated parity as one property — per-step ops equality — which invites
treating an asset as "parity or not". Measured, the same asset is parity on
paths, fills, strokes, fill rules, nested expansion and colour/opacity animation,
and not parity on layout placement, constraints, feathers, mesh or draw order.
So readiness is a *matrix*, and every cell needs the falsifier that would
disprove it. A leaf that places children is not yet a leaf even though its paints
are exact.

**The reference can be the weaker side (2026-11-18, later still).** The whole
method rests on the recording dumper being the truth about rive. For data-bound
content it is not: it binds no data, so a component list resolves to zero rows there
while rive's real renderer draws them. Measured on the same asset, the dumper
reports 1 draw where the golden has 17, and 3 where the golden has 29 — and our
output matches the goldens exactly, not the dumper. So "the reference draws nothing"
was a property of the instrument for six rounds of investigation. Any capability
claim about data-bound content must name which reference judged it; a parity harness
that silently prefers the weaker one manufactures divergences instead of finding
them.

**The status document inherited the weak reference (2026-11-19).** The commission's
four-project summary was written against `oracle/dump`, so the list and row work
looked unimplemented there while the goldens show our output matching them exactly.
A belief about which reference is authoritative is not enough on its own: every
document that reports progress has to name the reference it was measured against, or
it silently re-asserts the weak one. Three decoder facts fell out of correcting this
— root artboards are not clipped, layout boxes were painted opaque black instead of
their paint's colour, and rows need the list's follow-path constraint.

**Inverse lesson.** The first harness compared vocabularies, not behaviour —
`save`/`restore` counts against a stream that has no renderer-state save, and
point counts against a format that prints bare close markers. Two of the three
"findings" it produced were its own bugs. An instrument's first duty is to be
wrong in a way you can see.
