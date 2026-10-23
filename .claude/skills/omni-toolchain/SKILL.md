---
name: omni-toolchain
description: Orientation map for the omni repo — the charter/commissions repo of the OMNI environment. Read FIRST in any /arbiters walk, Scout, or Contestant run here. Points to tools; never duplicates them.
---

# omni — toolchain map

omni is **not the code repo** — it is the charter repo. `SCENE.md` is the
north star (read-many, write-rarely); `commissions/` holds commission
briefs; `visual/` + `visual-identity.json` are the repo's face. Executables
and libraries live in sibling repos:

| thing | where |
|---|---|
| OMNI app surface (commander, resource cards, remote input) | `../oshun/metal/tests/commander.k` + `../oshun/metal/index.kz` |
| Components (hub, remote, caption, wordmark) | `../oshun/components/` |
| Native surface / Metal / CoreText / HID | `../oshun/metal/` |
| Layout solvers (Clay C + native `nl`) | `../oshun/clay/`, `../oshun/nativelayout/` |
| Language + compiler (`koruc`) | `../koru` — built binary at `zig-out/bin/koruc`, symlinked `/usr/local/bin/koruc` |
| Bridge / store / std vocab | `../koru/koru_std` + `../koru-libs` |
| Siri Remote mic pipeline | `../oshun/metal/tests/siri_mic_bridge.zig`, launcher `omni_mic_up.sh` |

## Build / test

- There is no build *here*. Compile Koru sources from their home repo:
  `cd ../oshun/metal/tests && ./build.zig`-driven builds via koruc, or
  `koruc -c file.k` for a frontend check, `koruc --deep-check` further.
- Koru compiler changes require `cd ../koru && zig build` — do not trust a
  stale `koruc`.
- The running OMNI binary is `../oshun/metal/tests/omni`; the privileged mic
  pipeline is `../oshun/metal/tests/omni_mic_up.sh` (sudo → packetlogger →
  siri_mic_bridge → `/tmp/omni_remote_mic_*.wav`).

## Source of truth

`SCENE.md` (the laws: bridge-resident resources, custody as concurrency
control, derived-never-authored, attention is scarce) + running code in the
siblings. When they disagree, the running code is measured truth and the
scene is the ideal — name the gap rather than silently pick one.

## Bites

- Editing `.k`/`.kz`: read `../koru/.claude/skills/koru-toolchain` and a
  passing regression test with the same shape FIRST. Do not invent syntax.
- No-op `_` handlers on optional terminal branches → `KORU054`; omit them.
- Big commander.k compiles may need a raised compile-memory budget.
- The commit hooks here (membrane gate) enforce World Model + Membrane
  trailers — answer both sections; `--no-verify` is the escape, not the default.
