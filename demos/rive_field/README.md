# rive_field — one store, four authored leaves

A 12-second film of OMNI's Rive leaf idea, and the deterministic source that
makes it.

![poster](out/poster.png)

Open [`out/rive_field.mp4`](out/rive_field.mp4) (or the lighter
[`out/rive_field.gif`](out/rive_field.gif)).

## What you are looking at

One `std/store` row is the truth: `lights`, `open`, `hover`, `press`.

Four **authored** `.riv` artboards are views of it, each held as its own leaf
handle for the whole film:

| leaf | artboard | what the store writes into it |
|---|---|---|
| `assets/spotify_kids_demo.riv` | Artboard CH | nothing — its state machine runs itself (the resident) |
| `assets/light_switch.riv` | New Artboard | `input.fire("On")` ← `world.lights` |
| `assets/lock_icon_demo.riv` | Artboard | `input.fire("isOpen")` ← `world.open` |
| `assets/rocket.riv` | New Artboard | `input.fire("Hover"/"Press")` ← `world.hover`/`world.press` |

`light_switch.riv` is a Rive **unit-test fixture**, not a designed switch: a
grey square and a disc that changes from dim amber to bright orange when the
bool `On` is true. That is why the LIGHTS tile reads as abstract shapes.

A fifth leaf is `assets/pill.spec` (the `fromgraph` grammar, not a `.riv`): its
`LevelVM` has five Number properties, written each tick with `vm.setn` from a
smoothed `levels` store. Those five numbers are the five bar heights.

There is no Rive runtime in the loop. `kr/rive:open` decodes each file, its
`ops(ab, tick)` fold emits the renderer-neutral op stream, and
`kr/probe:step` replays that stream through `libs/canvas` onto a 1280×800
Metal offscreen surface.

Time is the tick: 360 frames at 30 Hz, no wall clock. Each `.riv` is opened
once and its handle owns its own state-machine timeline — the three bound
leaves advance independently, which is why a write to one tile moves that
tile only.

## What the film does (all scripted)

- `tick 24`: agent writes `lights = 1` → the light switch turns on (focus 0)
- `tick 66`: agent writes `open = 1` → the lock opens (focus 1)
- `tick 108`: remote hovers launch → rocket `Hover` (focus 2)
- `tick 126`: remote presses → rocket `Press`; released at 140; hover off at 158
- `tick 192` / `228`: agent turns the lights off, closes the lock
- `tick 258` / `288`: remote turns the lights back on, opens the lock
- `tick 306` → `344`: hover, press, release

The chrome is drawn live from the store too: the four `WORLD` numbers, the big
state words, the writer line, and the focus rim are all read from `world`.
Only the prose is fixed.

## Poke it live

`live.k` is the same field as a real window, with keyboard as the store's pen:

```sh
~/src/koru/zig-out/bin/koruc run live.k
```

`1` lights · `2` lock · `3` hover · `space` press · `esc` quit. Every key
writes the store; the frame loop notices the changed field and calls
`input.fire` at the leaf's own tick. One frame is one tick.

## Receipts

`verify.py` reads the captured frames and measures mean absolute pixel
difference per tile:

```
PASS  agent writes lights = 1    lights diff=9.784
PASS    independent: lock unchanged  diff=0.000
PASS    independent: rocket unchanged diff=0.000
...
7 checks, verdict: PASS
```

Full output: [`out/verify.txt`](out/verify.txt). The point of the independence
rows is the R1 falsifier from the leaf contract: a write to one leaf must not
perturb another leaf in the same scene.

## Reproduce

```sh
cd ~/src/omni/demos/rive_field
~/src/koru/zig-out/bin/koruc build field.k -o /tmp/rive_field -O ReleaseFast
FIELD_FRAMES=30 /tmp/rive_field         # quick look at the first second
/tmp/rive_field                         # 360 BMPs into out/frame_NNNN.bmp
python3 verify.py
ffmpeg -y -framerate 30 -i out/frame_%04d.bmp \
  -c:v libx264 -crf 17 -pix_fmt yuv420p -movflags +faststart out/rive_field.mp4
```

The demo resolves `kr` and `libs` from the sibling checkouts (`koru-rive`,
`oshun`, `koru`) via `koru.json`; paths are in that file.

## The stray blocks in the first live run

That was a real Metal renderer bug — a path-atlas race, not a screenshot
artifact: see [`RENDERER-SYNC.md`](RENDERER-SYNC.md) for the measurement,
the fix in `oshun/canvas/index.macos.kz`, and what it costs.

## Holes, named

- The film is the **dynamic leaf path** (`kr/rive:ops`, per-leaf handles and
  `input.fire`/`vm.setn`). The scoreboard/manifest-frame harness still uses the
  compile-time `spike3` path for its 164-case sweep; the two are not the same
  harness. The four `.riv` above are ones the dynamic path draws cleanly.
  Skinned/IK-heavy authored files such as `joel_v3` do not draw right on this
  path yet, so the hero is the Spotify Kids state machine rather than Joel.
- The timeline, the agent and the remote are scripted here. Nothing is attached
  to a bridge or a HID device in this film.
- `pill.spec` is a generated `fromgraph` spec (not a Rive-designer file); its
  bar colour was changed from violet to the OMNI accent.
- `out/` keeps the MP4/GIF/poster/contact sheet only; `field.k` recreates the
  360 BMPs (~1.4 GB) in about 20 seconds.
