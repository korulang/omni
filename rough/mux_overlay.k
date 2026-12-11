// mux_overlay — the S11 resident-overlay probe: Omni as a secondary
// surface over macOS. The overlay window opens HIDDEN (macOS unchanged,
// the user's desktop untouched); the Siri Remote TV button summons and
// dismisses a three-card mux over whatever is foreground. D-pad moves
// focus, center descends into a card's deep room, back ascends — and
// dismisses the mux entirely from the top level. No keyboard, no mouse.
//
// The oracle is the log: a HITL hardware run should read
//   oracle: tv-visible → focus-1 → focus-2 → descend → ascend → hidden
// in order, exactly once per press.
//
//   koruc mux_overlay.k -o /tmp/mux_overlay && /tmp/mux_overlay
//   (press TV on the Siri Remote; Ctrl+C to quit)

import libs/host
import libs/canvas
import std/store
import std/io

std/store:new(world) {
    frame: 0.0[f64], visible: 0.0[f64], focus: 0.0[f64], depth: 0.0[f64],
}

libs/canvas:remote.watch
|> libs/canvas:window.overlay(width: 480, height: 280, radius: 24.0)
| win mux |> libs/canvas:window.clear.color(win: mux, r: 0.05, g: 0.05, b: 0.09)
    |> std/io:print.ln("mux-overlay: resident, hidden — press TV")
    |> libs/canvas:frames(win: mux, persistent: 1)
    ! frame f
        |> std/store:stored { world.frame: world.frame + 1.0 }
        |> libs/canvas:draw.roundrect(f, x: 36.0 + 150.0 * world.focus, y: 56.0, w: 138.0, h: 168.0, radius: 14.0, r: 0.4, g: 0.85, b: 0.5, a: 1.0)
        |> libs/canvas:draw.roundrect(f, x: 40.0, y: 60.0, w: 130.0, h: 160.0, radius: 12.0, r: 0.10, g: 0.10, b: 0.16, a: 1.0)
        |> libs/canvas:draw.roundrect(f, x: 190.0, y: 60.0, w: 130.0, h: 160.0, radius: 12.0, r: 0.10, g: 0.13, b: 0.13, a: 1.0)
        |> libs/canvas:draw.roundrect(f, x: 340.0, y: 60.0, w: 130.0, h: 160.0, radius: 12.0, r: 0.16, g: 0.10, b: 0.10, a: 1.0)
        |> libs/canvas:draw.rect(f, x: 60.0, y: 90.0, w: 8.0, h: 60.0, r: 0.4, g: 0.7, b: 0.95, a: 1.0)
        |> libs/canvas:draw.rect(f, x: 210.0, y: 90.0, w: 8.0, h: 60.0, r: 0.55, g: 0.9, b: 0.4, a: 1.0)
        |> libs/canvas:draw.rect(f, x: 360.0, y: 90.0, w: 8.0, h: 60.0, r: 0.95, g: 0.55, b: 0.4, a: 1.0)
        |> if (world.depth == 1.0)
            | then |> libs/canvas:draw.roundrect(f, x: 20.0, y: 20.0, w: 440.0, h: 240.0, radius: 18.0, r: 0.08 + 0.05 * world.focus, g: 0.10, b: 0.14 - 0.04 * world.focus, a: 0.97)
                |> libs/canvas:draw.rect(f, x: 60.0, y: 60.0, w: 12.0, h: 120.0, r: 0.5, g: 0.9, b: 0.6, a: 1.0)
    ! remote-button r when r.down == 1 and r.page == 12 and r.button == 96
        |> if (world.visible == 0.0)
            | then |> libs/canvas:window.show(win: mux)
                |> std/store:stored { world.visible: 1.0, world.depth: 0.0 }
                |> std/io:print.ln("oracle: tv-visible")
            | else |> libs/canvas:window.hide(win: mux)
                |> std/store:stored { world.visible: 0.0, world.depth: 0.0 }
                |> std/io:print.ln("oracle: hidden")
    ! remote-button r when r.down == 1 and r.page == 12 and r.button == 69
        |> if (world.visible == 1.0 and world.depth == 0.0)
            | then |> std/store:stored { world.focus: if (world.focus == 2.0) 0.0 else world.focus + 1.0 }
                |> std/io:print.ln("oracle: focus-{{ world.focus:f }}")
    ! remote-button r when r.down == 1 and r.page == 12 and r.button == 68
        |> if (world.visible == 1.0 and world.depth == 0.0)
            | then |> std/store:stored { world.focus: if (world.focus == 0.0) 2.0 else world.focus - 1.0 }
                |> std/io:print.ln("oracle: focus-{{ world.focus:f }}")
    ! remote-button r when r.down == 1 and r.page == 12 and r.button == 128
        |> if (world.visible == 1.0 and world.depth == 0.0)
            | then |> std/store:stored { world.depth: 1.0 }
                |> std/io:print.ln("oracle: descend")
    ! remote-button r when r.down == 1 and r.page == 1 and r.button == 134
        |> if (world.visible == 1.0)
            | then |> if (world.depth == 1.0)
                | then |> std/store:stored { world.depth: 0.0 }
                    |> std/io:print.ln("oracle: ascend")
                | else |> libs/canvas:window.hide(win: mux)
                    |> std/store:stored { world.visible: 0.0 }
                    |> std/io:print.ln("oracle: hidden")
    ! close |> libs/host:quit()
    | done w2 |> libs/canvas:window.close(win: w2) |> std/io:print.ln("mux-overlay: done")
| err e |> std/io:print.ln("mux-overlay init failed: {{ e:s }}")
