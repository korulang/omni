# Commission S6 — store↔kernel link

Pinned from SCENE.md spike table, 2026-10-23. Immediate term. Runnable cold
by a sub-agent or herdr tab.

## The ask

A kernel sweep that consumes and produces `std/store` rows directly — no
copy between kernel data world and store world. Today `std/kernel:init`
emits its own struct instance; today `std/store:new` emits its own
allocated row storage. The link is the spelling that lets one be the
other's backing.

The load this is for: omni raft layout — a store of
`{ x, y, tx, ty, vx, vy }` rows integrated by a spring pass each tick,
with the renderer reading the same rows it renders. "The layout engine is
physics" is the claim under test; if the link can't spell springs on store
rows, the raft grid is a grid illusion.

## Step 0 — the decisive read (do this first)

Compare what `kernel:init` emits versus what `std/store:new` allocates —
`koru_std/kernel.kz` (`~part fields` in `kernel.fields.kz`, `scan` in
`kernel.scan.kz`) against `koru_std/store.kz`. That diff decides whether
the link is std-layer only or needs `src/` compiler work. Lars suspects no
compiler changes needed; that suspicion is unmeasured until this read.

## Minimal inward asks (in order)

1. `kernel.self` — marked "future" in `kernel.kz` module docs; per-element
   integration (`x += vx*dt`, spring force toward `tx`) is exactly its job.
   Omnership of this spike earns it an implementation, not a workaround.
2. Store-as-kernel-field — the spelling (whatever shape survives step 0)
   for a kernel pass bound to live store rows.

## Success shape

A compiled `.kz` probe: a store of spring-entity rows, one kernel pass per
tick integrating toward targets, and an output (print or offscreen render)
showing rows converge — with the probe able to *falsify* the approach, not
just confirm it compiles.

## Constraints

- Work in a worktree: `git worktree add` off `~/src/koru`. Ten seconds.
- `~/src/koru/AGENTS.md` governs: a `koruc` wall is a compiler bug fixed
  in koru, never worked around in a consumer. Regression test for new
  behavior under `tests/regression/`.
- If the honest path requires touching more than three files in `src/`,
  stop and present the scope before editing.
- Receipts only: quote refusals, compile joins, say "unmeasured" for what
  wasn't built. A green probe standing on a workaround is worth nothing.
