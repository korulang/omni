// gallery_live — the lantern card, live in a real window.
//
// Same chain as rough/lantern.k, lifted into a tor so it can grow into
// components/lantern_card.kz. The sun is driven by a phase `t` that
// breathes on the frame clock, so the motion is real rather than a still.
//
// Known block-out debt (deliberate, see VISUAL_LANGUAGE.md):
//   - position and size are hard-coded (350,110,500,520); the lift to
//     x/y/w/h params is mechanical but would touch every line here
//   - the wash is a clipped blurred shadow, standing in for a gradient
//   - the bloom is stacked rings, standing in for an emissive layer
//
//   koruc run rough/gallery_live.k
//
import libs/canvas
import libs/host
import libs/math
import app/lantern_card
import app/rive_card
import libs/math
import std/io
import std/store

std/store:new(world) { frame: 0[i64] }
std/store:new(clock) { ph: 0.0[f64] }

libs/canvas:window.open(width: 1200, height: 760, title: "omni / lantern")
| win w |> libs/canvas:window.clear.color(win: w, r: 0.031, g: 0.027, b: 0.020)
    |> libs/canvas:frames(win: w, count: 1600)
        ! frame f
            |> std/store:stored { world.frame: world.frame + 1 }
            |> std/store:stored { clock.ph: clock.ph + 0.008 }
            |> libs/canvas:draw.shadow(f, x: 40.0, y: -160.0, w: 760.0, h: 620.0, radius: 310.0, blur: 300.0, r: 0.91, g: 0.81, b: 0.63, a: 0.014)
            |> libs/canvas:draw.shadow(f, x: 340.0, y: 40.0, w: 560.0, h: 420.0, radius: 210.0, blur: 260.0, r: 0.93, g: 0.85, b: 0.68, a: 0.012)
            |> libs/canvas:draw.shadow(f, x: 640.0, y: 300.0, w: 520.0, h: 440.0, radius: 220.0, blur: 240.0, r: 0.80, g: 0.66, b: 0.42, a: 0.012)
            |> libs/math:sin(x: clock.ph) : wave
            |> app/lantern_card:lantern-card(f, t: 0.15 + 0.80 * (0.5 + 0.5 * wave))
            |> app/rive_card:rive-card(f, path: "/Users/larsde/src/koru-rive/rive-cpp/tests/unit_tests/assets/component_list_follow_path.riv", ab: 18, fr: world.frame, x: 700.0, y: 110.0, w: 400.0, h: 400.0)
            |> if (world.frame == 100)
                | then |> libs/canvas:window.snap(path: "/tmp/gal_f100.bmp")
            |> if (world.frame == 500)
                | then |> libs/canvas:window.snap(path: "/tmp/gal_f500.bmp")
            |> if (world.frame == 1500)
                | then |> libs/canvas:window.snap(path: "/tmp/gal_f1500.bmp")
    | done w2 |> libs/canvas:window.close(win: w2) |> std/io:print.ln("lantern: closed")
| err e |> std/io:print.ln("metal init failed: {{ e:s }}")
