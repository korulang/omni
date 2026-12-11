# Commission hcix-input — Siri Remote input flows to Omni surfaces again

Opened 2026-12-11. Implementation + diagnosis, runnable cold by a
sub-agent or herder session. The oracle is HITL by nature: someone
must physically press the remote at named checkpoints. Everything
else — building, packaging, signing, reading logs — is agent work.

## The ask

Siri Remote button presses must reach Koru/Oshun surfaces again. Two
independent witnesses are currently deaf: the mux_overlay probe
(`/tmp/mux_overlay`, unsigned) and KOICE (signed .app). Fix whichever
layer is actually broken — there are exactly three candidate layers,
and Phase 0 exists to pick one before any implementation starts.

## What exists to stand on (measured 2026-12-11, this machine)

- `/tmp/mux_overlay` — built from `omni/rough/mux_overlay.k`, running
  with a catch-all arm logging EVERY remote-button event
  (`remote: page=N button=N down=N`) to `/tmp/mux_overlay.log`.
- `/tmp/siri-remote-tap` — independent Swift reference tap built from
  `6digit-cordial/tools/siri-remote.swift` (itself extracted from
  oshun's working HID mechanism), logging `remote <page> <usage>
  <value>` to `/tmp/siri-tap.log`.
- `remote.watch` in `oshun/canvas/index.macos.kz` ALREADY calls
  `hidEnsure()` — the frames-only listener gap named in oshun's
  AGENTS.md deferred list is fixed in current code. Verified by
  reading, not by events.
- The cordial electrobun dev app (the previous seizure holder) was
  killed this session. `cordial-serve` (bun serve.ts, launchd) carries
  NO HID code — grep-verified. Seizure is exclusive: one process
  holding `kIOHIDOptionsTypeSeizeDevice` starves every other listener.
- Known usage map: page 12 (consumer) select=128, play=205, mic=4,
  tv=96, mute=226, dpad 66/67/68/69; page 1 (generic-desktop)
  back=134.
- KOICE lesson on record: TCC Input Monitoring is a SEPARATE grant
  from microphone and accessibility; ad-hoc or changing signatures
  lose grants silently; stable signed .app identity is the durable
  shape.

## Phase 0 — the fork oracle (HITL, five minutes, blocks everything)

Both taps must be running (`/tmp/mux_overlay`, `/tmp/siri-remote-tap`;
restart whatever died). Lars presses several remote buttons — TV,
d-pad, center, back, mic — then read both logs. Exactly one fork:

- **A. Both logs fill.** Input reaches userspace fine; the cordial
  app's seizure was the whole story. Close commission by verifying
  mux_overlay navigation oracle (tv-visible → focus → descend →
  ascend → hidden) and KOICE remote dictation, then document the
  seizure-custody finding in the oshun membrane.
- **B. Only the Swift tap fills.** Host environment is fine; the
  deafness is inside the Koru/Oshun HID path — a real oshun bug.
  Diff the tap's mechanism against `hidEnsure`/`remoteValueCb` in
  `canvas/index.macos.kz` until the divergence is named, fix in
  oshun, verify with the mux probe log.
- **C. Neither fills.** Input is not reaching userspace for these
  binaries at all — the TCC Input Monitoring layer. Both binaries
  are unsigned ad-hoc `/tmp` builds launched under a host shell
  without the grant. Path: package the probe as a signed .app with
  stable identity following KOICE's exact packaging (read
  `koice/app/` and its signing scripts — do not invent a parallel
  method), Lars approves the Input Monitoring prompt once, verify
  via log. KOICE's own deafness gets re-tested under the same grant
  decision — if KOICE is properly signed and still deaf after grant,
  that is fork B evidence after all.

## Constraints

- Never fake the oracle: a log line is the only evidence. No "should
  work now" without a pressed-button log line.
- The oshun fix lands in oshun; packaging work follows KOICE's
  existing pattern — no second signing method.
- If seizure contention reappears (another app holds the remote),
  that is a FINDING about custody, not an obstacle to route around:
  the HCI server needs seize-on-summon/release-on-dismiss semantics,
  which is already written down as an open design question. Record
  what held it, don't just kill things silently.
- Sub-agents cannot press hardware. Every HITL checkpoint is named
  in the report with exact buttons to press and exact log lines
  expected, so the human loop is thirty seconds each time.

## Deliverable

Remote input verified flowing to the mux probe (oracle log lines in
order), KOICE remote dictation re-verified or its failure precisely
re-attributed, and a membrane fragment in oshun capturing whichever
layer was actually broken — custody, HID mechanics, or TCC — so the
next session doesn't re-diagnose from zero.


## Resolution — 2026-12-11, same day

The commission closed ahead of schedule and differently than scoped:

**What was actually wrong**: never proven to be a single layer. The
decisive measurement was the volume oracle — with every tap and probe
killed, macOS ITSELF did not hear the remote's volume keys. The input
path was wedged below all userland software: Bluetooth link up, device
charged and paired, zero input reports reaching anything including the
OS. `mediaremoteagent` kill: no change. `sudo killall mediaremoted`
(Lars): no immediate change. At some point in that sequence the wedge
cleared — KOICE (already running, properly signed, grants intact)
received the remote first and seized it, and everything worked. The
exact unwedging action is not attributable with certainty; the wedge
itself is certain, and its signature (OS-deaf volume keys with a
healthy paired device) is the diagnostic to reach for first next time.

**What seizure custody looks like, now verified from both sides**:
inside the seizure-holder everything works; outside it everything is
deaf INCLUDING macOS volume control. Dead volume keys + working
remote in one app = seizure working as designed, not a bug. The
quit-and-volume-returns test confirms ownership transfer. This is the
lived proof that a resident Omni must implement seize-on-summon /
release-on-dismiss — input custody is exclusive-by-hardware and the
OS does not arbitrate.

**What shipped because input came back**: `key.tap` in oshun
(host/index.macos.kz) — synthesized key injection through the same AX
gate as paste — wired in KOICE so center-select on the remote sends
Return. Verified live: hold mic, dictate, release-to-paste,
center-select executes the terminal command. The full couch-driven
loop, committed as oshun da0b055 + koice 53ce191.

**Open remainder**: the mux overlay probe (signed MuxProbe.app, built
and verified in ~/Applications) still awaits its oracle run — now
unblocked since input flows, but seizure is held by KOICE, so the
custody question is the first thing the run will measure. GoatRemote
(third-party, /Applications) exists on this machine and its behavior
as a seizure participant is unmapped.
