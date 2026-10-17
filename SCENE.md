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

## The layer map

```
renderer      Metal via objc_msgSend (proven: koru-libs/metal); |variant
              backend arms when Vulkan/SPIR-V come
scene graph   nodes = handles; fragment type chosen by kind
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

## Tending log

- 2026-10-17 · **planted** — bridge-to-OMNI vision thread: wgpu inspiration
  review → natively-3D UI → resource-bridge surfaces → drift/touch
  mechanics → agentic reframe (app = operator+toolset bundle; agents
  unbundled the operator). Lars ruled: capture thin, spike second; S1 in
  koru-libs/metal.
