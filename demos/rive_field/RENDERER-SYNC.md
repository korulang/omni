# The stray blocks were a Metal path-atlas race

Before: [`out/glitch_before.png`](out/glitch_before.png) — after: [`out/synced_live.png`](out/synced_live.png).

What the live window showed: the monster would intermittently lose pieces —
a straight cut through the head, a missing arm — and a rectangular slab of
orange would appear where the missing piece should be. The blocks are pieces
of the **new frame's path rasters** showing up under the **previous frame's
UVs**. They are not authored content and not an animation pose.

## Why only the live window, and why the snaps looked fine

- The film (`field.k`) is offscreen and calls `offscreen.wait(s)` after every
  frame, so the GPU has finished before the next frame touches the atlas.
- `window.snap` is serviced by a readback blit on the same `MTLCommandQueue`
  and calls `waitUntilCompleted`; the snap therefore reads a finished frame.
- `live.k` never waited. Every frame redraws `libs/canvas` paths, and the
  PathAtlas (`oshun/canvas/index.macos.kz`) is immediate-mode: `beginFrame()`
  resets the shelf and the next `draw.path` calls `replaceRegion` over the
  **same 8192² texture** the previous command buffer is still sampling.

## The measurement

I instrumented the `frames` loop: retain the previous `MTLCommandBuffer`,
and just after `nextDrawable` (before `beginFrame`) read its `status`
(`4` = Completed). One run, 300 consecutive frames:

```
cbraces seen=300 notdone=298
```

That is: on 298 of 300 frames the GPU had not finished the previous frame
when the CPU was about to overwrite the atlas. This is the whole bug.

## The fix

`~/src/oshun/canvas/index.macos.kz`, the `frames` window loop: keep the
previous command buffer (retained) and `waitUntilCompleted` it after
`nextDrawable` returns and before `text/images/path_img.beginFrame()`.
Doing the wait after `nextDrawable` lets the event pump keep running while the
previous frame executes. The offscreen path is untouched (it already waits
each frame). Comment block is in the loop next to `__prev_cb`.

Cost measured on this machine: the live window drops from ~60 fps to ~45 fps.
`live.k` now advances one Rive tick per frame, so the state machines stay at
the 30 Hz the authored animations assume.

After the wait: 14 successive external `screencapture` samples and every
`window.snap` during the run were intact (before the fix, nearly every
external screenshot showed blocks; the synchronous `window.snap` always
looked clean, which is what made the bug look like a capture artifact).

## Not fixed in this pass

- `drawLiveFrame` (the resize-notification path) still uses the atlas without
  a wait; it is rare and was not part of this repro.
- The wait is a correctness-first fix. The proper throughput fix is a ring of
  path-atlas textures (one per in-flight frame/drawable) with a completion
  check, so CPU upload and GPU sampling never touch the same texture. A
  single atlas + wait costs ~15 fps here.

This also means: any window that uses `draw.path` / `clip.push.path` without
an explicit wait is exposed to the same race. The fix is in `libs/canvas`,
so every such window gets it.
