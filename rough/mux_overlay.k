// mux_overlay — the S11 resident-overlay probe, visual pass: the
// secondary surface as frosted glass over the user's actual desktop.
// Hidden until TV summons it; draw.desktop + capture + frost make the mux a
// lens over the REAL desktop (desktop.watch on summon, unwatch on hide),
// never a black first-class window. Orbs drift
// behind the cards — ambient life, not a screen takeover.
//
//   koruc mux_overlay.k -o /tmp/mux_overlay && /tmp/mux_overlay

import libs/host
import libs/canvas
import libs/math
import std/store
import std/io

std/store:new(world) {
    frame: 0.0[f64], visible: 0.0[f64], focus: 0.0[f64], depth: 0.0[f64], ph: 0.0[f64],
}

libs/canvas:remote.watch
|> libs/canvas:window.overlay(width: 480, height: 280, radius: 24.0)
| win mux |> libs/canvas:window.clear.color(win: mux, r: 0.0, g: 0.0, b: 0.0)
    |> std/io:print.ln("mux-overlay: resident, hidden — press TV")
    |> libs/canvas:frames(win: mux, persistent: 1)
    ! frame f
        |> std/store:stored { world.frame: world.frame + 1.0, world.ph: world.ph + 0.011 }
        |> libs/canvas:draw.desktop(f, x: 0.0, y: 0.0, w: 480.0, h: 280.0)
        |> libs/canvas:draw.capture(f)
        |> libs/math:sin(x: world.ph * 0.9) : dp1
        |> libs/math:sin(x: world.ph * 0.7 + 2.1) : dp2
        |> libs/math:sin(x: world.ph * 1.1 + 4.2) : dp3
        |> libs/math:sin(x: world.ph * 0.5 + 1.0) : dp4
        |> libs/canvas:draw.frost(f, x: 0.0, y: 0.0, w: 480.0, h: 280.0, radius: 24.0, rough: 14.0, edge: 8.0, grain: 0.10, milk: 0.22, r: 0.06, g: 0.05, b: 0.10, a: 0.66)
        |> libs/canvas:draw.gradient.radial(f, x: 100.0 + dp1 * 90.0 - 90.0, y: 40.0 + dp4 * 20.0, w: 180.0, h: 180.0, radius: 90.0, cx: 100.0 + dp1 * 90.0, cy: 130.0 + dp4 * 20.0, cr: 85.0, r0: 0.45, g0: 0.75, b0: 0.95, a0: 0.34, r1: 0.45, g1: 0.75, b1: 0.95, a1: 0.0)
        |> libs/canvas:draw.gradient.radial(f, x: 240.0 + dp2 * 110.0 - 90.0, y: 90.0 + dp3 * 26.0, w: 180.0, h: 180.0, radius: 90.0, cx: 240.0 + dp2 * 110.0, cy: 180.0 + dp3 * 26.0, cr: 85.0, r0: 0.95, g0: 0.72, b0: 0.45, a0: 0.30, r1: 0.95, g1: 0.72, b1: 0.45, a1: 0.0)
        |> libs/canvas:draw.gradient.radial(f, x: 370.0 + dp3 * 80.0 - 80.0, y: 30.0 + dp1 * 24.0, w: 160.0, h: 160.0, radius: 80.0, cx: 370.0 + dp3 * 80.0, cy: 110.0 + dp1 * 24.0, cr: 75.0, r0: 0.75, g0: 0.50, b0: 0.95, a0: 0.28, r1: 0.75, g1: 0.50, b1: 0.95, a1: 0.0)
        |> libs/canvas:draw.roundrect(f, x: 34.0 + 150.0 * world.focus, y: 54.0, w: 142.0, h: 172.0, radius: 15.0, r: 0.98, g: 0.82, b: 0.55, a: 0.85)
        |> libs/canvas:draw.frost(f, x: 40.0, y: 60.0, w: 130.0, h: 160.0, radius: 12.0, rough: 8.0, edge: 4.0, grain: 0.06, milk: 0.30, r: 0.10, g: 0.11, b: 0.17, a: 0.72)
        |> libs/canvas:draw.frost(f, x: 190.0, y: 60.0, w: 130.0, h: 160.0, radius: 12.0, rough: 8.0, edge: 4.0, grain: 0.06, milk: 0.30, r: 0.10, g: 0.14, b: 0.14, a: 0.72)
        |> libs/canvas:draw.frost(f, x: 340.0, y: 60.0, w: 130.0, h: 160.0, radius: 12.0, rough: 8.0, edge: 4.0, grain: 0.06, milk: 0.30, r: 0.17, g: 0.11, b: 0.11, a: 0.72)
        |> libs/canvas:draw.gradient.radial(f, x: 52.0, y: 80.0, w: 60.0, h: 60.0, radius: 30.0, cx: 82.0, cy: 110.0, cr: 28.0, r0: 0.45, g0: 0.75, b0: 0.95, a0: 0.9, r1: 0.45, g1: 0.75, b1: 0.95, a1: 0.0)
        |> libs/canvas:draw.gradient.radial(f, x: 202.0, y: 80.0, w: 60.0, h: 60.0, radius: 30.0, cx: 232.0, cy: 110.0, cr: 28.0, r0: 0.95, g0: 0.72, b0: 0.45, a0: 0.9, r1: 0.95, g1: 0.72, b1: 0.45, a1: 0.0)
        |> libs/canvas:draw.gradient.radial(f, x: 352.0, y: 80.0, w: 60.0, h: 60.0, radius: 30.0, cx: 382.0, cy: 110.0, cr: 28.0, r0: 0.75, g0: 0.50, b0: 0.95, a0: 0.9, r1: 0.75, g1: 0.50, b1: 0.95, a1: 0.0)
        |> if (world.depth == 1.0)
            | then |> libs/canvas:draw.frost(f, x: 16.0, y: 16.0, w: 448.0, h: 248.0, radius: 20.0, rough: 10.0, edge: 6.0, grain: 0.08, milk: 0.34, r: 0.07 + 0.04 * world.focus, g: 0.08, b: 0.13 - 0.03 * world.focus, a: 0.90)
                |> libs/canvas:draw.gradient.radial(f, x: 170.0 + dp2 * 40.0, y: 60.0 + dp1 * 20.0, w: 140.0, h: 140.0, radius: 70.0, cx: 240.0 + dp2 * 40.0, cy: 130.0 + dp1 * 20.0, cr: 66.0, r0: 0.95, g0: 0.80, b0: 0.55, a0: 0.5, r1: 0.95, g1: 0.80, b1: 0.55, a1: 0.0)
        |> libs/canvas:draw.bloom(f, threshold: 0.55, radius: 12.0, intensity: 0.35)
    ! remote-button r when r.down == 1 and r.page == 12 and r.button == 96
        |> if (world.visible == 0.0)
            | then |> libs/canvas:window.show(win: mux)
                |> libs/canvas:desktop.watch
                |> std/store:stored { world.visible: 1.0, world.depth: 0.0 }
                |> std/io:print.ln("oracle: tv-visible")
            | else |> libs/canvas:window.hide(win: mux)
                |> libs/canvas:desktop.unwatch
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
                    |> libs/canvas:desktop.unwatch
                    |> std/store:stored { world.visible: 0.0 }
                    |> std/io:print.ln("oracle: hidden")
    ! remote-button r
        |> std/io:print.ln("remote: page={{ r.page:d }} button={{ r.button:d }} down={{ r.down:d }}")
    ! close |> libs/host:quit()
    | done w2 |> libs/canvas:window.close(win: w2) |> std/io:print.ln("mux-overlay: done")
| err e |> std/io:print.ln("mux-overlay init failed: {{ e:s }}")
