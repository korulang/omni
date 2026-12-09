// atlas_repro — minimal fixture for the flicker-then-disappear defect.
// One persistent path handle, one fixed-size path drawn every frame through
// the live `frames` pump. If PathAtlas.beginFrame never runs in that pump,
// the shelf packs monotonically and draw.path silently no-ops once full.
// Snaps bracket the predicted exhaustion frame (~50 for a 284px raster on
// the 2048 shelf): early must have ink, late must not — pre-fix.
//
//   koruc run rough/atlas_repro.k
//
import libs/canvas
import libs/host
import std/io
import std/store

std/store:new(world) { frame: 0[i64] }
std/store:new(cells) { h: 0[i64] }

libs/canvas:window.open(width: 400, height: 400, title: "omni / atlas repro")
| win w |> libs/canvas:window.clear.color(win: w, r: 0.04, g: 0.04, b: 0.06)
    |> libs/canvas:path.open() : h
    |> libs/canvas:path.move(p: h, x: 60.0, y: 60.0)
    |> libs/canvas:path.line(p: h, x: 340.0, y: 60.0)
    |> libs/canvas:path.line(p: h, x: 340.0, y: 340.0)
    |> libs/canvas:path.line(p: h, x: 60.0, y: 340.0)
    |> libs/canvas:path.close(p: h)
    |> std/store:stored { cells.h: h }
    |> libs/canvas:frames(win: w, count: 300)
        ! frame f
            |> std/store:stored { world.frame: world.frame + 1 }
            |> libs/canvas:draw.path(f, p: cells.h, fr: 0.90, fg: 0.30, fb: 0.20, fa: 1.0, sr: 0.0, sg: 0.0, sb: 0.0, sa: 0.0, sw: 0.0, join: 0, cap: 0, evenodd: 0)
            |> if (world.frame == 30)
                | then |> libs/canvas:window.snap(path: "/tmp/atlas_f30.bmp")
            |> if (world.frame == 55)
                | then |> libs/canvas:window.snap(path: "/tmp/atlas_f55.bmp")
            |> if (world.frame == 200)
                | then |> libs/canvas:window.snap(path: "/tmp/atlas_f200.bmp")
    | done w2 |> libs/canvas:window.close(win: w2) |> std/io:print.ln("atlas_repro: closed")
| err e |> std/io:print.ln("init failed: {{ e:s }}")
