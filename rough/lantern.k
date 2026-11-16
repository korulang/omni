// lantern — offscreen probe. The card lives in app/lantern_card so this file
// and the live window render the SAME chain; `t: 0.62` is a fixed phase here.
import libs/metal
import app/lantern_card
import std/io

libs/metal:offscreen.open(width: 1200, height: 760, scale: 2.0)
| surf s |> libs/metal:offscreen.clear.color(s, r: 0.031, g: 0.027, b: 0.020)
    |> libs/metal:offscreen.frame(s)
        ! frame f
            |> libs/metal:draw.shadow(f, x: 40.0, y: -160.0, w: 760.0, h: 620.0, radius: 310.0, blur: 300.0, r: 0.91, g: 0.81, b: 0.63, a: 0.014)
            |> libs/metal:draw.shadow(f, x: 340.0, y: 40.0, w: 560.0, h: 420.0, radius: 210.0, blur: 260.0, r: 0.93, g: 0.85, b: 0.68, a: 0.012)
            |> libs/metal:draw.shadow(f, x: 640.0, y: 300.0, w: 520.0, h: 440.0, radius: 220.0, blur: 240.0, r: 0.80, g: 0.66, b: 0.42, a: 0.012)
            |> app/lantern_card:lantern-card(f, t: 0.62)
    | done _
    |> libs/metal:offscreen.snap(s, path: "/tmp/lantern.bmp")
    |> libs/metal:offscreen.close(s)
    |> std/io:print.ln("lantern: snapped")
| err e |> std/io:print.ln("metal offscreen init failed: {{ e:s }}")
