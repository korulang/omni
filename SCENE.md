# OMNI — scene charter

Planted 2026-10-17, dictated by Lars. North star, laws, layer map, spike
order, and the no-list are his vision sharpened in conversation; this file
is scaffolding — running code is the memory.

## The one-line ask

An environment where **resources are bridge-resident** and **tooling is
kind-dispatched** — human and agent co-resident on the same custody-tracked
plane, each watching the other work. The death of island applications: an
app was an operator plus a toolset, agents removed the operator from the
bundle, and what remains — the toolset — is a vocabulary.

## The laws

1. **Scene = prompt = enforcement.** One `register` declaration, three
   renderings — the agent reads it as wire grammar, the human reads it as
   composed chrome, the bridge enforces it as dispatch. None is the truth;
   the bridge is.
2. **Capability persists, authority doesn't.** The z-axis IS the possession
   axis: near/solid = held now, far/spectral = recorded-but-discharged,
   horizon = never seen. Drifting past the fog line is auto-discharge —
   possession decays continuously by inattention, not just at session end.
3. **Facts on the bridge, views in the app.** Two clocks: `last_used` is
   bridge-owned global truth stamped by real verbs (propagation to all
   consumers is the point); `last_seen` is a per-consumer shadow (gaze is
   never shared truth). An explicit pin verb exists for declared intent.
4. **Custody is the concurrency control.** One holder per obligation;
   mutation serializes through dispatch. No CRDT, no merge — the ledger is
   the sync mechanism.
5. **Derived, never authored.** The surface renders exactly what the pool
   enumerates — handles are opaque, icons are never fabricated
   (`frag-opaque-handles` is law here too).
6. **Attention is scarce.** The cycle gesture stamps `last_seen`; ambient
   visibility does not. If looking refreshed things, drift could never
   happen — touch is a write, and writes cost intent.
7. **Constraint is the ergonomics.** Voice + Apple remote are the whole
   input surface — not a supported subset, the grammar itself. Eight
   buttons and a held mic force every feature to earn a physical gesture;
   anything that can't be said or thumbed waits for its own law.

## The work order — priority points inward

Every surface's first job is to make the layer beneath it better. OMNI is
a driver for the oshun component library and its spines; oshun is a driver
for the koru toolchain; omni is also a driver for kopium. The asks must be
minimal — omni doesn't want "a layout engine," it needs `kernel.self`, a
store↔kernel link, a spring component. If an outer layer asks for a
capability the inner layer doesn't actually have to grow for, the arrow
is broken: a wishlist, not a driver.

## The input grammar — the remote IS the interaction model

A Siri remote is the whole grammar: ~8 controls, which forces every
semantic to be physical.

| control | semantic |
|---------|----------|
| d-pad | gaze — move focus; stamps `last_seen` only, never shared truth |
| click | select — toggle mark on a card; multi-select falls out for free |
| play/pause | engage — descend into the focused thing's process (document mode on a card, supervisor on a raft) |
| back | ascend — tools → card → raft → field |
| volume | axis-rocker — tool category inside deep mode; depth on the plane |
| TV | the mux — list live rafts in their own materials, plus a `+` to spawn |
| hold-mic | voice — arms the commander strip; transcript lands as pre-Enter text with spoken edit-intents ("scratch that") |
| mute | attention-toggle — "last channel": jump to the notifying raft, press again to return |

Two scope rules: **stateless verbs fire in place, stateful tools need the
descent**; and **a mixed-kind selection shows only the intersection** of
verbs — union would advertise tools that can't act on half the set.

## Rafts wear projects

A resource bridge is bound to a project and wears its
`visual-identity.json` — palette accent, glyph, `background` image + depth
+ parallax (the CORDIAL ParallaxBackground shape: two texture pairs, one
`u_mix` crossfade, autonomous breathing drift), a sound note. The mux list
renders each raft in its own material; focus crossing a raft boundary
crossfades the whole sea — context-switching as an atmospheric event. A
project with an identity but no live bridge renders **spectral** in the
mux — law 2 at bridge scale; reviving re-mints the raft.

## The layer map

```
renderer      Metal via objc_msgSend (proven: koru-libs/metal); |variant
              backend arms when Vulkan/SPIR-V come
scene graph   nodes = handles; fragment type chosen by kind — one sea,
              many rafts on a virtual grid; focus springs the camera to
              recenter the world, never a highlight in place
text          SDF atlas (3D-crisp by construction); CoreText shaping is
              the macOS cheat until shaping earns its own organ
kind registry ui/<kind> register blocks — verbs + scene fragment derived
              from one declaration
bridge        kopium std/bridge — pool (possession) + world (capability)
              + provenance organ (named, undesigned — this is its writer)
surface       the omni-app: ortho plane for pixel-perfect chrome, depth
              field where resources live and drift
```

## The spike order

Each spike names what it could falsify. They run cheapest-first.

| # | spike | what it could kill |
|---|-------|--------------------|
| S1 | **drift-feel** — N quads, depth = f(age), key-cycle stamps the touched timestamp | "staleness-as-depth feels right" — if watching neglect fade doesn't move anyone, the garnish is dead before the engine exists |
| S2 | **tilt reveal** — pixel-ortho chrome that tilts 30° on a held key | "2D-in-3D reads as one medium" — if the tilt reads as a gimmick and not a revelation, the ortho/3D unified scene is suspect |
| S3 | **agent verbs land in scene** — `headless/session.k` canned model drives a pool; opens/appends materialize as objects | "co-presence is legible" — if you can't tell the agent acted by looking, telepresence failed |
| S4 | **first `ui/folder`** — a real register block whose verbs carry a scene fragment | "derived surfaces can carry real tooling" — the derived-never-authored claim at chrome scale |
| S5 | **commander** — wire grammar typed at a `>` strip runs `std/bridge:run`; mint→tile verified (S1–S3 receipts rode this spike) | "the bridge is the surface" — falsified nothing yet; residue/unhandled/partial arms all reachable |
| S6 | **store↔kernel link** — kernel sweeps consume/produce `std/store` rows directly; `kernel.self` earns its impl | "the layout engine is physics" — if the link can't spell springs on store rows, the raft grid is a grid illusion. **Immediate term — commissionable (sub-agent / herdr tab)** |
| S7 | **parallax backdrop** — port CORDIAL's picture+depth `u_mix` crossfade to Metal; `visual-identity.json` is the manifest | "full-surface context feedback" — if the crossfade doesn't read as allegiance-change, the identity wrapper is decoration |
| S8 | **remote HID** — pair the A2854, sniff `IOHIDManager`; map real key events | "the grammar has a body" — until the buttons emit, the remote is a drawing |
| S9 | **activity channel** — bridge provenance (`holds.log` verb stream) feeds ephemeral controls on a decay clock; tool-calls flash as cards that drift and die faster than custody | "activity reads as presence" — if flashes read as noise rather than work, the channel dies |
| S10 | **wire ingress socket** — a Unix/TCP line-protocol carrying the same wire strings into `std/bridge:run`; a second occupant joins the plane without pretending to be a keyboard | "agents are co-resident by construction" — if a socket dispatch is distinguishable from a typed one anywhere downstream, the abstraction leaked |

## What it says no to

- A game engine. UI kit, bounded; the line holds.
- CRDT/OT. Custody is the sync mechanism; a second one is a second truth.
- 3D for 3D's sake. Ortho mimicry must always hold — the flat reading is
  the floor, depth is earned meaning.
- Authored chrome. A toolbar the vocabulary doesn't derive is a lie.
- Persisting possession across restart. Ambient authority stays banned.

## Open questions (fog of war)

- The provenance organ: what it stores beyond `last_used`/`last_seen`/why,
  and whether observers key attention records by actor.
- Scale: ~10⁵ files per directory needs virtualization/clustering — depth
  hierarchy may pay off here or may just be LOD.
- Text shaping at real-world fidelity.
- Whether "app labor re-homed" actually shrinks the labor — PhotoCraft's
  20 crates say the verbs still cost what they cost.

## Reference points

- `koru-libs/metal` — the proven ObjC/Metal path; S1 lives here first.
- `kopium` `std/bridge`, `KOPIUM_RUNTIME.md` — pool, world directory,
  derived prompt/grammar/enforcement.
- `koru-libs` COMPONENT_CHALLENGE catalog — kind-registered handler
  precedent in miniature (Charm widget ports).
- `6digit-cordial` — the reference implementation: session-hub spring
  constellation, per-project parallax backdrop, notification jump, voice
  strip all proven in production (mained over ACP; harness-agnostic —
  Devin CLI felt identical). Every pattern here is re-derived on native
  primitives, never ported 1:1: springs → kernel link, crossfade →
  parallax shader, channels → bridge provenance stream.

## Tending log

- 2026-12-12 · **the lens is real** — Grok-thread spike graduated:
  `desktop.watch`/`draw.desktop` landed in oshun (SCK → IOSurface →
  Metal texture), mux_overlay wired to the summon lifecycle (show starts
  capture, hide stops it). The mux now frosts the REAL desktop rather
  than alpha-compositing it. Cost: ~8% of one core while summoned
  (debug), zero at rest. Belief planted: the desktop is a material, not
  a place — presence and attention-direction are one primitive.

- 2026-10-17 · **planted** — bridge-to-OMNI vision thread: wgpu inspiration
  review → natively-3D UI → resource-bridge surfaces → drift/touch
  mechanics → agentic reframe (app = operator+toolset bundle; agents
  unbundled the operator). Lars ruled: capture thin, spike second; S1 in
  koru-libs/metal.
- 2026-10-23 · **input grammar + inward order** — commander live (typed
  `file-open` mints custody, aspect-true cards); Siri-remote epiphany
  landed: mux-for-contexts, not programs. Dictated: work order (priority
  inward), remote grammar, project-wrapped rafts, one-sea recentering,
  mute = attention-toggle. S6 store↔kernel marked immediate, commissionable.
- 2026-10-23 · **constraint law + reference impl** — law 7 (voice+remote
  is the grammar, not a subset); CORDIAL named reference implementation;
  S9 activity channel joins the table. omni identity landed: 🦪, #E8CFA0,
  silk-rendered background.
