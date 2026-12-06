// scion_cascade — the two-gate fiber-optic waterfall Scion surface.
// Pure Koru over libs/canvas Metal optics + rough/cascade_ui tors.
// Crown -> two semantic gates (quiet 9 / warm 3) -> staggered scions ->
// vertical reality beams plunging off the bottom edge. NO bottom dock.
//
//   koruc scion_cascade.k -o /tmp/cascade_bin && /tmp/cascade_bin   (live)
//   /tmp/cascade_bin snap                                        (4 BMPs)

import libs/host
import libs/canvas
import libs/math
import std/args
import std/store
import std/io
import app/cascade_ui

std/store:new(world) {
    frame: 0[i64], snap: 0[i64],
    level: 1[i64], focus: 11[i64], wfocus: 0[i64], wn: 4[i64],
    mic: 0[i64], hud: 1[i64], pause: 0[i64],
    last_btn: 0[i64], last_btn_f: -1000[i64],
    sf: 0[i64], ob: 0[i64],
    dwho: -1[i64],
}

std/store:new(anim) {
    ph: 0.0[f64], descent: 0.0[f64], mic_a: 0.0[f64], du: -1.0[f64], vw: 1160.0[f64], vh: 810.0[f64], sw: 1160.0[f64], ox: 0.0[f64], sx: 1.0[f64], sy: 1.0[f64], ur: 1.0[f64], qgx: 345.0[f64], wgx: 845.0[f64], gy: 224.0[f64],
    crx: 580.0[f64], cry: 82.0[f64], crr: 38.0[f64],
    dnx: 965.0[f64], dny: 545.0[f64], dnr: 21.0[f64],
}

// The 12 Scions — 9 quiet (gate 0, cool fountain at x=345) fanned down
// three staggered columns + 3 warm (gate 1, golden fountain at x=845).
std/store:new(scions, capacity: 12) {
    id: i64, gate: i64,
    name: char[14], role: char[28], status: char[26], badge: char[22],
    r0: f64, g0: f64, b0: f64, r1: f64, g1: f64, b1: f64,
    cx: f64, cy: f64, nwork: i64,
    foc: f64, dx: f64, dy: f64, drad: f64, dalpha: f64,
    nw: f64, rw: f64, bw: f64,
}

std/store:insert(scions) { id: 0, gate: 0, name: "atlas-cache", role: "pages · mip · warm", status: "running", badge: "quiet · 2", r0: 0.34, g0: 0.62, b0: 0.92, r1: 0.30, g1: 0.55, b1: 0.88, cx: 165.0, cy: 305.0, nwork: 2, foc: 0.0, dx: 165.0, dy: 305.0, drad: 18.0, dalpha: 1.0, nw: 0.0, rw: 0.0, bw: 0.0 }
| row _ |> std/store:insert(scions) { id: 1, gate: 0, name: "mip-frost", role: "grain · milk · edge", status: "running", badge: "quiet · 2", r0: 0.34, g0: 0.62, b0: 0.92, r1: 0.30, g1: 0.55, b1: 0.88, cx: 165.0, cy: 420.0, nwork: 2, foc: 0.0, dx: 165.0, dy: 420.0, drad: 18.0, dalpha: 1.0, nw: 0.0, rw: 0.0, bw: 0.0 }
    | row _ |> std/store:insert(scions) { id: 2, gate: 0, name: "sdf-bezel", role: "rim · slope · aa", status: "running", badge: "quiet · 3", r0: 0.34, g0: 0.62, b0: 0.92, r1: 0.30, g1: 0.55, b1: 0.88, cx: 165.0, cy: 535.0, nwork: 3, foc: 0.0, dx: 165.0, dy: 535.0, drad: 18.0, dalpha: 1.0, nw: 0.0, rw: 0.0, bw: 0.0 }
        | row _ |> std/store:insert(scions) { id: 3, gate: 0, name: "bloom-pass", role: "thresh · mip · add", status: "running", badge: "quiet · 2", r0: 0.36, g0: 0.70, b0: 0.88, r1: 0.32, g1: 0.62, b1: 0.85, cx: 165.0, cy: 650.0, nwork: 2, foc: 0.0, dx: 165.0, dy: 650.0, drad: 18.0, dalpha: 1.0, nw: 0.0, rw: 0.0, bw: 0.0 }
            | row _ |> std/store:insert(scions) { id: 4, gate: 0, name: "font-atlas", role: "glyph · sdf · lru", status: "running", badge: "quiet · 2", r0: 0.34, g0: 0.62, b0: 0.92, r1: 0.30, g1: 0.55, b1: 0.88, cx: 475.0, cy: 475.0, nwork: 2, foc: 0.0, dx: 475.0, dy: 475.0, drad: 18.0, dalpha: 1.0, nw: 0.0, rw: 0.0, bw: 0.0 }
                | row _ |> std/store:insert(scions) { id: 5, gate: 0, name: "drift-clock", role: "skew · ptp · servo", status: "running", badge: "quiet · 2", r0: 0.86, g0: 0.72, b0: 0.34, r1: 0.80, g1: 0.62, b1: 0.30, cx: 320.0, cy: 395.0, nwork: 2, foc: 0.0, dx: 320.0, dy: 395.0, drad: 18.0, dalpha: 1.0, nw: 0.0, rw: 0.0, bw: 0.0 }
                    | row _ |> std/store:insert(scions) { id: 6, gate: 0, name: "stripe-pin", role: "audit · pin · prove", status: "running", badge: "quiet · 3", r0: 0.86, g0: 0.72, b0: 0.34, r1: 0.80, g1: 0.62, b1: 0.30, cx: 320.0, cy: 525.0, nwork: 3, foc: 0.0, dx: 320.0, dy: 525.0, drad: 18.0, dalpha: 1.0, nw: 0.0, rw: 0.0, bw: 0.0 }
                        | row _ |> std/store:insert(scions) { id: 7, gate: 0, name: "phantom-chk", role: "issue · state · rust", status: "running", badge: "quiet · 2", r0: 0.86, g0: 0.72, b0: 0.34, r1: 0.80, g1: 0.62, b1: 0.30, cx: 320.0, cy: 655.0, nwork: 2, foc: 0.0, dx: 320.0, dy: 655.0, drad: 18.0, dalpha: 1.0, nw: 0.0, rw: 0.0, bw: 0.0 }
                            | row _ |> std/store:insert(scions) { id: 8, gate: 0, name: "pcm-ring", role: "16k · ring · arm", status: "running", badge: "quiet · 3", r0: 0.86, g0: 0.44, b0: 0.58, r1: 0.80, g1: 0.40, b1: 0.55, cx: 475.0, cy: 610.0, nwork: 3, foc: 0.0, dx: 475.0, dy: 610.0, drad: 18.0, dalpha: 1.0, nw: 0.0, rw: 0.0, bw: 0.0 }
                                | row _ |> std/store:insert(scions) { id: 9, gate: 1, name: "Syntax", role: "koruc · phantom · store", status: "pin 690_097 green", badge: "ready · 2", r0: 0.92, g0: 0.74, b0: 0.36, r1: 0.92, g1: 0.74, b1: 0.36, cx: 735.0, cy: 490.0, nwork: 2, foc: 0.0, dx: 735.0, dy: 490.0, drad: 21.0, dalpha: 1.0, nw: 0.0, rw: 0.0, bw: 0.0 }
                                    | row _ |> std/store:insert(scions) { id: 10, gate: 1, name: "Voice", role: "siri-hid · auhal · wake", status: "16k pcm ring armed", badge: "armed · 3", r0: 0.88, g0: 0.68, b0: 0.34, r1: 0.88, g1: 0.68, b1: 0.34, cx: 845.0, cy: 590.0, nwork: 3, foc: 0.0, dx: 845.0, dy: 590.0, drad: 21.0, dalpha: 1.0, nw: 0.0, rw: 0.0, bw: 0.0 }
                                        | row _ |> std/store:insert(scions) { id: 11, gate: 1, name: "Bridge", role: "custody · wire · pool", status: "2 holds awaiting ack", badge: "Best path · 2 holds", r0: 0.96, g0: 0.72, b0: 0.40, r1: 0.96, g1: 0.46, b1: 0.58, cx: 965.0, cy: 545.0, nwork: 4, foc: 1.0, dx: 965.0, dy: 545.0, drad: 21.0, dalpha: 1.0, nw: 0.0, rw: 0.0, bw: 0.0 }
                                            | row _ |> _

// Workers — sid 11 Bridge (4), sid 9 Syntax (2), sid 10 Voice (3), and a
// shared sid-0 trio every quiet Scion falls back to.
std/store:new(workers, capacity: 16) {
    id: i64, sid: i64, slot: i64, pcnt: i64,
    name: char[16], task: char[36], state: char[14],
    r0: f64, g0: f64, b0: f64, r1: f64, g1: f64, b1: f64,
    wx: f64, wy: f64, wr: f64, wa: f64, wfoc: f64,
    nw: f64, sw: f64,
}

std/store:insert(workers) { id: 0, sid: 0, slot: 0, pcnt: 3, name: "bezel-sdf", task: "rim inner highlight", state: "settling", r0: 0.50, g0: 0.60, b0: 0.80, r1: 0.46, g1: 0.56, b1: 0.80, wx: 0.0, wy: 0.0, wr: 0.0, wa: 0.0, wfoc: 0.0, nw: 0.0, sw: 0.0 }
| row _ |> std/store:insert(workers) { id: 1, sid: 0, slot: 1, pcnt: 3, name: "mip-frost", task: "grain tune 0.14", state: "baking", r0: 0.50, g0: 0.60, b0: 0.80, r1: 0.46, g1: 0.56, b1: 0.80, wx: 0.0, wy: 0.0, wr: 0.0, wa: 0.0, wfoc: 0.0, nw: 0.0, sw: 0.0 }
    | row _ |> std/store:insert(workers) { id: 2, sid: 0, slot: 2, pcnt: 3, name: "bloom-pass", task: "threshold 0.62", state: "soaking", r0: 0.50, g0: 0.60, b0: 0.80, r1: 0.46, g1: 0.56, b1: 0.80, wx: 0.0, wy: 0.0, wr: 0.0, wa: 0.0, wfoc: 0.0, nw: 0.0, sw: 0.0 }
        | row _ |> std/store:insert(workers) { id: 3, sid: 9, slot: 0, pcnt: 2, name: "stripe-borrow", task: "690_097 pin green", state: "pinned", r0: 0.92, g0: 0.74, b0: 0.36, r1: 0.92, g1: 0.74, b1: 0.36, wx: 0.0, wy: 0.0, wr: 0.0, wa: 0.0, wfoc: 0.0, nw: 0.0, sw: 0.0 }
            | row _ |> std/store:insert(workers) { id: 4, sid: 9, slot: 1, pcnt: 2, name: "phantom-check", task: "issue-state audit", state: "sweeping", r0: 0.92, g0: 0.74, b0: 0.36, r1: 0.92, g1: 0.74, b1: 0.36, wx: 0.0, wy: 0.0, wr: 0.0, wa: 0.0, wfoc: 0.0, nw: 0.0, sw: 0.0 }
                | row _ |> std/store:insert(workers) { id: 5, sid: 10, slot: 0, pcnt: 3, name: "hid-seize", task: "remote page 12", state: "seized", r0: 0.88, g0: 0.68, b0: 0.34, r1: 0.88, g1: 0.68, b1: 0.34, wx: 0.0, wy: 0.0, wr: 0.0, wa: 0.0, wfoc: 0.0, nw: 0.0, sw: 0.0 }
                    | row _ |> std/store:insert(workers) { id: 6, sid: 10, slot: 1, pcnt: 3, name: "pcm-16k", task: "auhal ring arm", state: "armed", r0: 0.88, g0: 0.68, b0: 0.34, r1: 0.88, g1: 0.68, b1: 0.34, wx: 0.0, wy: 0.0, wr: 0.0, wa: 0.0, wfoc: 0.0, nw: 0.0, sw: 0.0 }
                        | row _ |> std/store:insert(workers) { id: 7, sid: 10, slot: 2, pcnt: 3, name: "whistle-rt", task: "stream 40ms chunk", state: "live", r0: 0.88, g0: 0.68, b0: 0.34, r1: 0.88, g1: 0.68, b1: 0.34, wx: 0.0, wy: 0.0, wr: 0.0, wa: 0.0, wfoc: 0.0, nw: 0.0, sw: 0.0 }
                            | row _ |> std/store:insert(workers) { id: 8, sid: 11, slot: 0, pcnt: 4, name: "pool-ledger", task: "ack hold pair", state: "holding", r0: 0.96, g0: 0.72, b0: 0.40, r1: 0.96, g1: 0.46, b1: 0.58, wx: 0.0, wy: 0.0, wr: 0.0, wa: 0.0, wfoc: 0.0, nw: 0.0, sw: 0.0 }
                                | row _ |> std/store:insert(workers) { id: 9, sid: 11, slot: 1, pcnt: 4, name: "ingress-sock", task: "wire frame parse", state: "listening", r0: 0.96, g0: 0.72, b0: 0.40, r1: 0.96, g1: 0.46, b1: 0.58, wx: 0.0, wy: 0.0, wr: 0.0, wa: 0.0, wfoc: 0.0, nw: 0.0, sw: 0.0 }
                                    | row _ |> std/store:insert(workers) { id: 10, sid: 11, slot: 2, pcnt: 4, name: "drift-clock", task: "skew 3ms budget", state: "ticking", r0: 0.96, g0: 0.72, b0: 0.40, r1: 0.96, g1: 0.46, b1: 0.58, wx: 0.0, wy: 0.0, wr: 0.0, wa: 0.0, wfoc: 0.0, nw: 0.0, sw: 0.0 }
                                        | row _ |> std/store:insert(workers) { id: 11, sid: 11, slot: 3, pcnt: 4, name: "mint-verb", task: "custody mint", state: "ready", r0: 0.96, g0: 0.72, b0: 0.40, r1: 0.96, g1: 0.46, b1: 0.58, wx: 0.0, wy: 0.0, wr: 0.0, wa: 0.0, wfoc: 0.0, nw: 0.0, sw: 0.0 }
                                            | row _ |> _

std/args:get(index: 1)
    | arg a |> std/store:stored { world.snap: if (a == "snap") 1 else if (a == "snap-wide") 2 else 0 }
    | out-of-bounds |> std/store:stored { world.snap: 0 }

libs/canvas:window.open(width: if (world.snap == 2) 1920 else 1160, height: if (world.snap == 2) 1080 else 810, title: "omni — scions cascade")
| win w |> libs/canvas:window.clear.color(win: w, r: 0.028, g: 0.026, b: 0.028)
    |> libs/canvas:font.load(win: w, path: "/Users/larsde/src/oshun/canvas/tests/assets/SF-Pro.ttf")
        | font ft |> std/store:stored { world.sf: ft }
        | err fe |> std/io:print.ln("sf font failed: {{ fe:s }}")
    |> libs/canvas:font.load(win: w, path: "/Users/larsde/src/oshun/canvas/tests/assets/ObelMono-Regular.otf")
        | font ft2 |> std/store:stored { world.ob: ft2 }
        | err fe2 |> std/io:print.ln("mono font failed: {{ fe2:s }}")
    |> std/store:query(scions)
        ! query s
            |> libs/canvas:text.offset(win: w, text: s.name, size: 14.0, face: world.sf, index: 64) : mw
            |> libs/canvas:text.offset(win: w, text: s.role, size: 10.5, face: world.ob, index: 64) : mw2
            |> libs/canvas:text.offset(win: w, text: s.badge, size: 9.5, face: world.ob, index: 64) : mw3
            |> std/store:stored { s.nw: mw, s.rw: mw2, s.bw: mw3 }
    |> std/store:query(workers)
        ! query q
            |> libs/canvas:text.offset(win: w, text: q.name, size: 14.0, face: world.sf, index: 64) : qw
            |> libs/canvas:text.offset(win: w, text: q.state, size: 10.0, face: world.ob, index: 64) : qw2
            |> std/store:stored { q.nw: qw, q.sw: qw2 }
    |> libs/canvas:frames(win: w, count: null)
        ! frame f
            |> std/store:stored { world.frame: world.frame + 1 }
            |> libs/canvas:window.size(win: w) : sz
                |> std/store:stored { anim.vw: sz.w, anim.vh: sz.h, anim.sw: if (sz.w < sz.h * 1.65) sz.w else sz.h * 1.65, anim.ox: (sz.w - if (sz.w < sz.h * 1.65) sz.w else sz.h * 1.65) * 0.5, anim.sx: (if (sz.w < sz.h * 1.65) sz.w else sz.h * 1.65) / 1160.0, anim.sy: sz.h / 810.0 }
                |> std/store:stored { anim.ur: @as(f64, if (1.0 + ((if (anim.sx < anim.sy) anim.sx else anim.sy) - 1.0) * 0.45 < 0.72) 0.72 else if (1.0 + ((if (anim.sx < anim.sy) anim.sx else anim.sy) - 1.0) * 0.45 > 1.55) 1.55 else 1.0 + ((if (anim.sx < anim.sy) anim.sx else anim.sy) - 1.0) * 0.45), anim.qgx: anim.ox + 345.0 * anim.sx, anim.wgx: anim.ox + 845.0 * anim.sx, anim.gy: 224.0 * anim.sy }
            |> std/store:stored { anim.ph: anim.ph + 0.016 }
            // ---- scripted snap pass ------------------------------------
            |> if (world.snap == 1 and world.frame == 50)
                | then |> std/store:stored { world.focus: 5 }
            |> if (world.snap == 1 and world.frame == 110)
                | then |> std/store:stored { world.focus: 11, world.mic: 1 }
            |> if (world.snap == 1 and world.frame == 160)
                | then |> std/store:stored { world.mic: 0 } |> std/store:stored { world.level: 2, world.wfocus: 1 } |> std/store:stored { anim.du: 0.0 }
                    |> std/store:stored { world.dwho: 11 }
            // ---- smoothed animation state ------------------------------
            |> std/store:stored { anim.descent: anim.descent + (@as(f64, if (world.level == 2) 1.0 else 0.0) - anim.descent) * 0.10 }
            |> libs/math:sin(x: anim.ph * 9.0) : msv
            |> std/store:stored { anim.mic_a: anim.mic_a + ((if (world.mic == 1) 0.55 + 0.45 * msv else 0.0) - anim.mic_a) * 0.18 }
            |> std/store:stored { anim.du: if (anim.du >= 0.0 and anim.du < 1.0) anim.du + 0.020 else if (anim.du >= 1.0) -1.0 else anim.du }
            |> std/store:stored { anim.crx: (anim.ox + 580.0 * anim.sx) * (1.0 - anim.descent) + 84.0 * anim.descent, anim.cry: (82.0 * anim.sy) * (1.0 - anim.descent) + 78.0 * anim.descent, anim.crr: ((38.0 + 6.0 * @as(f64, if (world.level == 0) 1.0 else 0.0)) * anim.ur) * (1.0 - anim.descent) + (15.0 * anim.ur) * anim.descent }
            |> std/store:query(scions)
                ! query s when s.id == world.focus
                    |> std/store:stored { world.wn: s.nwork }
            |> std/store:query(scions)
                ! query s
                    |> std/store:stored { s.foc: s.foc + (@as(f64, if (s.id == world.focus and world.level > 0) 1.0 else 0.0) - s.foc) * 0.15 }
                    |> std/store:stored { s.dx: (anim.ox + s.cx * anim.sx) * (1.0 - anim.descent) + if (s.id == world.focus) (anim.ox + 580.0 * anim.sx) * anim.descent else 0.0, s.dy: (s.cy * anim.sy) * (1.0 - anim.descent) + if (s.id == world.focus) (130.0 * anim.sy) * anim.descent else 0.0, s.drad: ((@as(f64, if (s.gate == 1) 21.0 else 18.0) + 10.0 * s.foc * @as(f64, if (world.level == 1) 1.0 else 0.0)) * anim.ur) * (1.0 - anim.descent) + if (s.id == world.focus) (36.0 * anim.ur) * anim.descent else 0.0, s.dalpha: if (s.id == world.focus) 1.0 else 1.0 - anim.descent }
            |> std/store:query(workers)
                ! query k
                    |> std/store:stored { k.wfoc: k.wfoc + (@as(f64, if (world.level == 2 and k.slot == world.wfocus and (k.sid == world.focus or (world.focus < 9 and k.sid == 0))) 1.0 else 0.0) - k.wfoc) * 0.15 }
                    |> std/store:stored { k.wx: if (k.sid == world.focus or (world.focus < 9 and k.sid == 0)) anim.ox + 580.0 * anim.sx + (@as(f64, @floatFromInt(k.slot)) - (@as(f64, @floatFromInt(k.pcnt)) - 1.0) * 0.5) * 200.0 * anim.sx * anim.descent else 0.0, k.wy: if (k.sid == world.focus or (world.focus < 9 and k.sid == 0)) (130.0 * anim.sy + 36.0 * anim.ur + 58.0) * (1.0 - anim.descent) + (435.0 + @as(f64, if (k.slot == 1) 40.0 else if (k.slot == 2) 10.0 else if (k.slot == 3) 50.0 else 0.0)) * anim.sy * anim.descent else 0.0 }
                    |> std/store:stored { k.wr: if (k.sid == world.focus or (world.focus < 9 and k.sid == 0)) (14.0 * anim.ur) * (1.0 - anim.descent) + ((20.0 + 7.0 * k.wfoc) * anim.ur) * anim.descent else 0.0, k.wa: if ((k.sid == world.focus or (world.focus < 9 and k.sid == 0)) and k.slot < world.wn) anim.descent * (0.55 + 0.45 * k.wfoc) else 0.0 }
            // ---- the velvet-obsidian sea ---------------------------------
            |> libs/canvas:draw.gradient(f, x: 0.0, y: 0.0, w: anim.vw, h: anim.vh, radius: 0.0, x0: 0.0, y0: 0.0, x1: 0.0, y1: anim.vh, r0: 0.052, g0: 0.050, b0: 0.056, a0: 1.0, r1: 0.028, g1: 0.026, b1: 0.028, a1: 1.0)
            |> libs/canvas:draw.gradient.radial(f, x: anim.ox + (310.0 - 360.0) * anim.sx, y: (480.0 - 360.0) * anim.sy, w: 720.0 * anim.sy, h: 720.0 * anim.sy, radius: 360.0 * anim.sy, cx: anim.ox + 310.0 * anim.sx, cy: 480.0 * anim.sy, cr: 360.0 * anim.sy, r0: 0.24, g0: 0.48, b0: 0.85, a0: 0.045, r1: 0.24, g1: 0.48, b1: 0.85, a1: 0.0)
            |> libs/canvas:draw.gradient.radial(f, x: anim.ox + (860.0 - 360.0) * anim.sx, y: (520.0 - 360.0) * anim.sy, w: 720.0 * anim.sy, h: 720.0 * anim.sy, radius: 360.0 * anim.sy, cx: anim.ox + 860.0 * anim.sx, cy: 520.0 * anim.sy, cr: 360.0 * anim.sy, r0: 0.95, g0: 0.78, b0: 0.38, a0: 0.058, r1: 0.95, g1: 0.78, b1: 0.38, a1: 0.0)
            // ---- twin gate S-trunks ---------------------------------------
            |> app/cascade_ui:s-trunk(f, x0: anim.ox + 580.0 * anim.sx, y0: anim.cry + anim.crr + 46.0, x2: anim.qgx, y2: anim.gy + 2.0, w: @as(f64, if (world.level == 0) 2.0 else if (world.focus < 9) 2.6 else 1.6), r: 0.32, g: 0.58, b: 0.90, a: @as(f64, if (world.level == 0) 0.78 else if (world.focus < 9) 0.85 else 0.52) * (1.0 - anim.descent), hot: @as(f64, if (world.level == 0) 0.7 else if (world.focus < 9) 1.0 else 0.0))
            |> app/cascade_ui:s-trunk(f, x0: anim.ox + 580.0 * anim.sx, y0: anim.cry + anim.crr + 46.0, x2: anim.wgx, y2: anim.gy + 2.0, w: @as(f64, if (world.level == 0) 2.0 else if (world.focus >= 9) 2.6 else 1.6), r: 0.96, g: 0.78, b: 0.36, a: @as(f64, if (world.level == 0) 0.78 else if (world.focus >= 9) 0.85 else 0.52) * (1.0 - anim.descent), hot: @as(f64, if (world.level == 0) 0.7 else if (world.focus >= 9) 1.0 else 0.0))
            |> if (anim.du >= 0.0 and (world.dwho == -1 or (world.dwho >= 0 and world.dwho < 9)))
                | then |> app/cascade_ui:s-pulse(f, x0: anim.ox + 580.0 * anim.sx, y0: anim.cry + anim.crr + 46.0, mx: (anim.ox + 580.0 * anim.sx + anim.qgx) * 0.5, my: (anim.cry + anim.crr + 46.0 + anim.gy + 2.0) * 0.5, x2: anim.qgx, y2: anim.gy + 2.0, u: anim.du, r: 0.32, g: 0.58, b: 0.90, a: 0.95)
            |> if (anim.du >= 0.0 and (world.dwho == -1 or (world.dwho >= 9 and world.dwho < 100)))
                | then |> app/cascade_ui:s-pulse(f, x0: anim.ox + 580.0 * anim.sx, y0: anim.cry + anim.crr + 46.0, mx: (anim.ox + 580.0 * anim.sx + anim.wgx) * 0.5, my: (anim.cry + anim.crr + 46.0 + anim.gy + 2.0) * 0.5, x2: anim.wgx, y2: anim.gy + 2.0, u: anim.du, r: 0.96, g: 0.78, b: 0.36, a: 0.95)
            // ---- gate pills -------------------------------------------------
            // ---- fountain strands + scion nodes + names + beams ------------
            |> std/store:query(scions)
                ! query s
                    |> app/cascade_ui:fountain-strand(f, x0: if (s.gate == 0) anim.qgx else anim.wgx, y0: anim.gy - 2.0, x2: s.dx, y2: s.dy - s.drad, w: 1.4 + 1.0 * s.foc, r: s.r0, g: s.g0, b: s.b0, a: (0.22 + 0.63 * s.foc + if (world.level == 1) 0.20 * anim.mic_a * s.foc else 0.0) * s.dalpha * (1.0 - anim.descent), hot: s.foc * (1.0 - anim.descent))
                    |> if (world.pause == 0 and s.id == world.focus)
                        | then |> app/cascade_ui:strand-pulse(f, x0: if (s.gate == 0) anim.qgx else anim.wgx, y0: anim.gy - 2.0, x2: s.dx, y2: s.dy - s.drad, u: anim.ph * 0.25 - @floor(anim.ph * 0.25), r: s.r0, g: s.g0, b: s.b0, a: 0.40 * (1.0 - anim.descent))
                    |> if (anim.du >= 0.0 and world.dwho == s.id)
                        | then |> app/cascade_ui:strand-pulse(f, x0: if (s.gate == 0) anim.qgx else anim.wgx, y0: anim.gy - 2.0, x2: s.dx, y2: s.dy - s.drad, u: anim.du, r: 0.98, g: 0.85, b: 0.55, a: 0.95)
                            |> app/cascade_ui:beam-pulse(f, y_end: anim.vh + 2.0, x: s.dx, y0: s.dy + s.drad + 26.0, u: anim.du, r: 0.98, g: 0.85, b: 0.55, a: 0.85)
            |> std/store:query(scions)
                ! query s
                    |> app/cascade_ui:reality-beam(f, x: s.dx, y0: s.dy + s.drad + 26.0, y_end: anim.vh + 2.0, s.r0, s.g0, s.b0, s.r1, s.g1, s.b1, hot: s.foc * (1.0 - anim.descent), fade: s.dalpha * (1.0 - anim.descent) * @as(f64, if (s.gate == 0) 0.45 + 0.55 * s.foc else 1.0))
            |> std/store:query(scions)
                ! query s
                    |> app/cascade_ui:cascade-node(f, cx: s.dx, cy: s.dy, rad: s.drad, r: s.r0, g: s.g0, b: s.b0, focus_a: s.foc, alpha: s.dalpha * @as(f64, if (s.gate == 0) 0.52 + 0.48 * s.foc else 1.0))
                    |> app/cascade_ui:micro-badge(f, cx: s.dx, cy: s.dy, rad: s.drad, r: s.r0, g: s.g0, b: s.b0, alpha: s.dalpha, badge: if (s.id == 11 or s.id == 9 or s.id == 10 or s.id == 5) 1 else 0)
                    |> app/cascade_ui:breath-rings(f, cx: s.dx, cy: s.dy, rad: s.drad, r: s.r0, g: s.g0, b: s.b0, mic_a: if (world.level == 1 and s.id == world.focus) anim.mic_a else 0.0, alpha: s.dalpha, anim.ph)
                    |> if (s.foc > 0.03)
                        | then |> app/cascade_ui:prismatic-ring(f, cx: s.dx, cy: s.dy, rad: s.drad + 3.0, rim_w: 2.6, ph: anim.ph * 1.2 + anim.mic_a * 2.0, glow: s.foc, alpha: s.foc * s.dalpha)
                    |> libs/canvas:draw.textface(f, x: s.dx - s.nw * 0.5, y: s.dy + s.drad + 10.0, size: 14.0, font: world.sf, r: 0.60 + 0.34 * s.foc, g: 0.56 + 0.36 * s.foc, b: 0.48 + 0.36 * s.foc, a: s.dalpha * @as(f64, if (s.gate == 0) 0.48 + 0.52 * s.foc else 0.62 + 0.38 * s.foc), text: s.name)
                    // focused scion: frosted badge pill + role whisper
                    |> libs/canvas:draw.textface(f, x: s.dx - s.rw * 0.5, y: s.dy + s.drad + 54.0 - 23.0 * anim.descent, size: 10.5, font: world.ob, r: 0.60, g: 0.56, b: 0.48, a: s.foc * s.dalpha * anim.descent * 0.85, text: s.role)
            // ---- the Crown — always wearing the living prismatic rim --------
            |> app/cascade_ui:prismatic-ring(f, cx: anim.crx, cy: anim.cry, rad: anim.crr, rim_w: 3.2, ph: anim.ph * 0.85, glow: 0.65 + 0.35 * @as(f64, if (world.level == 0) 1.0 else 0.0) + 0.4 * anim.mic_a, alpha: 1.0)
            |> app/cascade_ui:breath-rings(f, cx: anim.crx, cy: anim.cry, rad: anim.crr, r: 0.91, g: 0.81, b: 0.63, mic_a: if (world.level == 0) anim.mic_a else 0.0, alpha: 1.0, anim.ph)
            |> libs/canvas:draw.textface(f, x: anim.crx - 16.0, y: anim.cry + anim.crr + 8.0, size: 14.5, font: world.sf, r: 0.96, g: 0.95, b: 0.91, a: (1.0 - anim.descent) * 0.95, text: "Omni")
            |> libs/canvas:draw.textface(f, x: anim.crx - 69.0, y: anim.cry + anim.crr + 27.0, size: 10.5, font: world.ob, r: 0.48, g: 0.45, b: 0.40, a: (1.0 - anim.descent) * 0.9, text: "first point of contact")
            |> if (anim.descent > 0.3)
                | then |> libs/canvas:draw.textface(f, x: anim.crx - 24.0, y: anim.cry + anim.crr + 8.0, size: 10.0, font: world.ob, r: 0.60, g: 0.56, b: 0.46, a: (anim.descent - 0.3) / 0.7 * 0.85, text: "<- omni")
            // ---- L2 workers: strands + beams + nodes + labels --------------
            |> std/store:query(workers)
                ! query k when k.wa > 0.005
                    |> app/cascade_ui:fountain-strand(f, x0: anim.ox + 580.0 * anim.sx, y0: 130.0 * anim.sy + 36.0 * anim.ur + 58.0, x2: k.wx, y2: k.wy - k.wr, w: 1.2 + 0.9 * k.wfoc, r: k.r0, g: k.g0, b: k.b0, a: (0.24 + 0.66 * k.wfoc) * k.wa, hot: k.wfoc)
                    |> app/cascade_ui:reality-beam(f, x: k.wx, y0: k.wy + k.wr + 26.0, y_end: anim.vh + 2.0, k.r0, k.g0, k.b0, k.r1, k.g1, k.b1, hot: k.wfoc, fade: k.wa)
                    |> if (anim.du >= 0.0 and world.dwho == 100 + k.slot and k.slot < world.wn)
                        | then |> app/cascade_ui:strand-pulse(f, x0: anim.ox + 580.0 * anim.sx, y0: 130.0 * anim.sy + 36.0 * anim.ur + 58.0, x2: k.wx, y2: k.wy - k.wr, u: anim.du, r: 0.98, g: 0.85, b: 0.55, a: 0.95)
                            |> app/cascade_ui:beam-pulse(f, y_end: anim.vh + 2.0, x: k.wx, y0: k.wy + k.wr + 26.0, u: anim.du, r: 0.98, g: 0.85, b: 0.55, a: 0.85)
                    |> app/cascade_ui:cascade-node(f, cx: k.wx, cy: k.wy, rad: k.wr, r: k.r0, g: k.g0, b: k.b0, focus_a: k.wfoc, alpha: k.wa)
                    |> app/cascade_ui:breath-rings(f, cx: k.wx, cy: k.wy, rad: k.wr, r: k.r0, g: k.g0, b: k.b0, mic_a: if (world.level == 2 and k.wfoc > 0.5) anim.mic_a else 0.0, alpha: k.wa, anim.ph)
                    |> if (k.wfoc > 0.03)
                        | then |> app/cascade_ui:prismatic-ring(f, cx: k.wx, cy: k.wy, rad: k.wr + 3.0, rim_w: 2.6, ph: anim.ph * 1.2 + anim.mic_a * 2.0, glow: k.wfoc, alpha: k.wfoc * k.wa)
                    |> libs/canvas:draw.textface(f, x: k.wx - k.nw * 0.5, y: k.wy + k.wr + 10.0, size: 14.0, font: world.sf, r: 0.94, g: 0.90, b: 0.82, a: k.wa * 0.95, text: k.name)
            // ascending tether: <- omni orb -> descended scion
            |> if (anim.descent > 0.3)
                | then |> std/store:query(scions)
                    ! query s when s.id == world.focus
                        |> libs/canvas:draw.bezier(f, x0: anim.crx + anim.crr, y0: anim.cry, x1: (anim.crx + anim.crr) * 0.6 + (s.dx - s.drad) * 0.4, y1: anim.cry + (s.dy - anim.cry) * 0.35, x2: s.dx - s.drad, y2: s.dy, w: 1.0, r: 0.91, g: 0.81, b: 0.63, a: (anim.descent - 0.3) / 0.7 * 0.30)
            // ---- whisper header --------------------------------------------
            |> libs/canvas:draw.textface(f, x: 36.0, y: 22.0, size: 12.5, font: world.sf, r: 0.91, g: 0.81, b: 0.63, a: 0.95, text: "OMNI")
            |> libs/canvas:draw.textface(f, x: 82.0, y: 24.0, size: 10.5, font: world.ob, r: 0.48, g: 0.45, b: 0.40, a: 0.90, text: "SCIONS")
            // ---- optics pass: capture -> dome -> bloom ----------------------
            |> libs/canvas:draw.capture(f)
            |> std/store:stored { anim.dnx: anim.crx, anim.dny: anim.cry, anim.dnr: anim.crr }
            |> if (world.level == 1)
                | then |> std/store:query(scions)
                    ! query s when s.id == world.focus
                        |> std/store:stored { anim.dnx: s.dx, anim.dny: s.dy, anim.dnr: s.drad }
            |> if (world.level == 2)
                | then |> std/store:query(workers)
                    ! query k when k.wa > 0.5 and k.slot == world.wfocus and (k.sid == world.focus or (world.focus < 9 and k.sid == 0))
                        |> std/store:stored { anim.dnx: k.wx, anim.dny: k.wy, anim.dnr: k.wr }
            |> libs/canvas:draw.dome(f, x: anim.dnx - anim.dnr * 1.14, y: anim.dny - anim.dnr * 1.14, w: anim.dnr * 2.28, h: anim.dnr * 2.28, radius: anim.dnr * 1.14, bulge: 0.62, refract: 16.0, rim: 0.72, frost: 0.3, spec: 0.68, chroma: 0.75, sat: 1.60, r: 1.0, g: 0.95, b: 0.86, a: 0.06)
            |> libs/canvas:draw.dome(f, x: anim.crx - anim.crr * 1.12, y: anim.cry - anim.crr * 1.12, w: anim.crr * 2.24, h: anim.crr * 2.24, radius: anim.crr * 1.12, bulge: 0.68, refract: 18.0, rim: 0.75, frost: 0.4, spec: 0.72, chroma: 0.78, sat: 1.65, r: 1.0, g: 0.96, b: 0.90, a: 0.06)
            // liquid-glass gate lenses over the live strands
            |> if (anim.descent < 0.92)
                | then |> libs/canvas:draw.glass(f, x: anim.qgx - 98.0, y: anim.gy - 17.0, w: 196.0, h: 34.0, radius: 17.0, bezel: 13.0, refract: 16.0, rim: 0.72, aberr: 0.72, frost: 1.8, sat: 1.65, r: 0.45, g: 0.70, b: 1.0, a: 0.12 * (1.0 - anim.descent))
                    |> libs/canvas:draw.glass(f, x: anim.wgx - 93.0, y: anim.gy - 17.0, w: 186.0, h: 34.0, radius: 17.0, bezel: 13.0, refract: 16.0, rim: 0.78, aberr: 0.78, frost: 1.8, sat: 1.70, r: 1.0, g: 0.84, b: 0.52, a: 0.14 * (1.0 - anim.descent))
                    |> libs/canvas:draw.roundrect(f, x: anim.qgx - 98.0, y: anim.gy - 17.0, w: 196.0, h: 34.0, radius: 17.0, r: 0.03, g: 0.028, b: 0.03, a: 0.24 * (1.0 - anim.descent))
                    |> libs/canvas:draw.roundrect(f, x: anim.wgx - 93.0, y: anim.gy - 17.0, w: 186.0, h: 34.0, radius: 17.0, r: 0.03, g: 0.028, b: 0.03, a: 0.24 * (1.0 - anim.descent))
                    |> libs/canvas:draw.roundrect(f, x: anim.qgx - 81.0, y: anim.gy - 3.0, w: 6.0, h: 6.0, radius: 3.0, r: 0.32, g: 0.58, b: 0.90, a: 1.0 - anim.descent)
                    |> libs/canvas:draw.roundrect(f, x: anim.wgx - 76.0, y: anim.gy - 3.0, w: 6.0, h: 6.0, radius: 3.0, r: 0.96, g: 0.78, b: 0.36, a: 1.0 - anim.descent)
                    |> libs/canvas:draw.textface(f, x: anim.qgx - 68.0, y: anim.gy - 9.0, size: 15.0, font: world.sf, r: 0.75, g: 0.85, b: 0.98, a: 1.0 - anim.descent, text: "9")
                    |> libs/canvas:draw.textface(f, x: anim.wgx - 63.0, y: anim.gy - 9.0, size: 15.0, font: world.sf, r: 0.98, g: 0.88, b: 0.62, a: 1.0 - anim.descent, text: "3")
                    |> libs/canvas:draw.textface(f, x: anim.qgx - 50.0, y: anim.gy - 6.0, size: 10.5, font: world.ob, r: 0.61, g: 0.64, b: 0.70, a: 0.95 * (1.0 - anim.descent), text: "quiet · running")
                    |> libs/canvas:draw.textface(f, x: anim.wgx - 45.0, y: anim.gy - 6.0, size: 10.5, font: world.ob, r: 0.85, g: 0.76, b: 0.59, a: 0.95 * (1.0 - anim.descent), text: "warm · active")
            // liquid-glass active badge pill over the hot beam
            |> if (world.level == 1)
                | then |> std/store:query(scions)
                    ! query s when s.id == world.focus
                        |> libs/canvas:draw.glass(f, x: s.dx - s.bw * 0.5 - 14.0, y: s.dy + s.drad + 28.0, w: s.bw + 28.0, h: 20.0, radius: 10.0, bezel: 10.0, refract: 14.0, rim: 0.72, aberr: 0.80, frost: 1.4, sat: 1.65, r: 1.0, g: 0.90, b: 0.72, a: 0.13 * s.foc)
                            |> libs/canvas:draw.roundrect(f, x: s.dx - s.bw * 0.5 - 14.0, y: s.dy + s.drad + 28.0, w: s.bw + 28.0, h: 20.0, radius: 10.0, r: 0.05, g: 0.048, b: 0.045, a: 0.30 * s.foc)
                            |> libs/canvas:draw.textface(f, x: s.dx - s.bw * 0.5, y: s.dy + s.drad + 33.0, size: 9.5, font: world.ob, r: 0.90, g: 0.86, b: 0.74, a: s.foc * 0.98, text: s.badge)
            |> if (world.level == 2)
                | then |> std/store:query(workers)
                    ! query k when k.wa > 0.5 and k.slot == world.wfocus and (k.sid == world.focus or (world.focus < 9 and k.sid == 0))
                        |> libs/canvas:draw.glass(f, x: k.wx - k.sw * 0.5 - 12.0, y: k.wy + k.wr + 28.0, w: k.sw + 24.0, h: 20.0, radius: 10.0, bezel: 10.0, refract: 14.0, rim: 0.72, aberr: 0.80, frost: 1.4, sat: 1.65, r: 1.0, g: 0.90, b: 0.72, a: 0.13 * k.wfoc)
                            |> libs/canvas:draw.roundrect(f, x: k.wx - k.sw * 0.5 - 12.0, y: k.wy + k.wr + 28.0, w: k.sw + 24.0, h: 20.0, radius: 10.0, r: 0.05, g: 0.048, b: 0.045, a: 0.30 * k.wfoc)
                            |> libs/canvas:draw.textface(f, x: k.wx - k.sw * 0.5, y: k.wy + k.wr + 33.0, size: 10.0, font: world.ob, r: 0.90, g: 0.86, b: 0.74, a: k.wfoc * 0.98, text: k.state)
            // ground-glass frost: depth pill + top-right whisper
            |> libs/canvas:draw.frost(f, x: 132.0, y: 16.0, w: if (world.level == 2) 190.0 else 128.0, h: 25.0, radius: 12.5, rough: 10.0, edge: 10.0, grain: 0.16, milk: 0.14, r: 0.14, g: 0.13, b: 0.12, a: 0.82)
            |> libs/canvas:draw.panel(f, x: 132.0, y: 16.0, w: if (world.level == 2) 190.0 else 128.0, h: 25.0, radius: 12.5, r: 0.0, g: 0.0, b: 0.0, a: 0.0, bw: 1.0, br: 0.68, bg: 0.59, bb: 0.44, ba: 0.25)
            |> libs/canvas:draw.panel(f, x: 132.0, y: 16.0, w: if (world.level == 2) 190.0 else 128.0, h: 25.0, radius: 12.5, r: 0.08, g: 0.075, b: 0.07, a: 0.85, bw: 1.0, br: 0.68, bg: 0.59, bb: 0.44, ba: 0.25)
            |> if (world.level == 0)
                | then |> libs/canvas:draw.textface(f, x: 146.0, y: 22.0, size: 10.5, font: world.ob, r: 0.80, g: 0.74, b: 0.60, a: 0.92, text: "L0 · CROWN")
            |> if (world.level == 1)
                | then |> libs/canvas:draw.textface(f, x: 146.0, y: 22.0, size: 10.5, font: world.ob, r: 0.80, g: 0.74, b: 0.60, a: 0.92, text: "L1 · CASCADE")
            |> if (world.level == 2)
                | then |> libs/canvas:draw.textface(f, x: 146.0, y: 22.0, size: 10.5, font: world.ob, r: 0.80, g: 0.74, b: 0.60, a: 0.92, text: "L2 · DEEP /")
                    |> std/store:query(scions)
                        ! query s when s.id == world.focus
                            |> libs/canvas:draw.textface(f, x: 228.0, y: 21.0, size: 11.5, font: world.sf, r: 0.91, g: 0.81, b: 0.63, a: 0.95, text: s.name)
            |> if (anim.mic_a <= 0.05 and world.last_btn > 0 and world.frame - world.last_btn_f < 100)
                | then |> libs/canvas:draw.frost(f, x: anim.vw - 284.0, y: 14.0, w: 262.0, h: 32.0, radius: 16.0, rough: 10.0, edge: 10.0, grain: 0.16, milk: 0.14, r: 0.16, g: 0.14, b: 0.10, a: 0.85)
                    |> libs/canvas:draw.panel(f, x: anim.vw - 284.0, y: 14.0, w: 262.0, h: 32.0, radius: 16.0, r: 0.0, g: 0.0, b: 0.0, a: 0.0, bw: 1.0, br: 0.96, bg: 0.80, bb: 0.44, ba: 0.55)
                    |> libs/canvas:draw.roundrect(f, x: anim.vw - 268.0, y: 27.0, w: 7.0, h: 7.0, radius: 3.5, r: 0.55, g: 0.95, b: 0.45, a: 0.95)
                    |> libs/canvas:draw.textface(f, x: anim.vw - 252.0, y: 23.0, size: 10.5, font: world.ob, r: 0.93, g: 0.83, b: 0.62, a: 0.98, text: "REMOTE")
                    |> if (world.last_btn == 1)
                        | then |> libs/canvas:draw.textface(f, x: anim.vw - 204.0, y: 23.0, size: 10.5, font: world.ob, r: 0.96, g: 0.88, b: 0.70, a: 0.95, text: "· DPAD UP")
                    |> if (world.last_btn == 2)
                        | then |> libs/canvas:draw.textface(f, x: anim.vw - 204.0, y: 23.0, size: 10.5, font: world.ob, r: 0.96, g: 0.88, b: 0.70, a: 0.95, text: "· DPAD DOWN")
                    |> if (world.last_btn == 3)
                        | then |> libs/canvas:draw.textface(f, x: anim.vw - 204.0, y: 23.0, size: 10.5, font: world.ob, r: 0.96, g: 0.88, b: 0.70, a: 0.95, text: "· DPAD LEFT")
                    |> if (world.last_btn == 4)
                        | then |> libs/canvas:draw.textface(f, x: anim.vw - 204.0, y: 23.0, size: 10.5, font: world.ob, r: 0.96, g: 0.88, b: 0.70, a: 0.95, text: "· DPAD RIGHT")
                    |> if (world.last_btn == 5)
                        | then |> libs/canvas:draw.textface(f, x: anim.vw - 204.0, y: 23.0, size: 10.5, font: world.ob, r: 0.96, g: 0.88, b: 0.70, a: 0.95, text: "· CENTER")
                    |> if (world.last_btn == 6)
                        | then |> libs/canvas:draw.textface(f, x: anim.vw - 204.0, y: 23.0, size: 10.5, font: world.ob, r: 0.96, g: 0.88, b: 0.70, a: 0.95, text: "· PLAY")
                    |> if (world.last_btn == 7)
                        | then |> libs/canvas:draw.textface(f, x: anim.vw - 204.0, y: 23.0, size: 10.5, font: world.ob, r: 0.96, g: 0.88, b: 0.70, a: 0.95, text: "· BACK")
                    |> if (world.last_btn == 8)
                        | then |> libs/canvas:draw.textface(f, x: anim.vw - 204.0, y: 23.0, size: 10.5, font: world.ob, r: 0.96, g: 0.88, b: 0.70, a: 0.95, text: "· MIC")
                    |> if (world.last_btn == 9)
                        | then |> libs/canvas:draw.textface(f, x: anim.vw - 204.0, y: 23.0, size: 10.5, font: world.ob, r: 0.96, g: 0.88, b: 0.70, a: 0.95, text: "· MUTE")
                    |> if (world.last_btn == 10)
                        | then |> libs/canvas:draw.textface(f, x: anim.vw - 204.0, y: 23.0, size: 10.5, font: world.ob, r: 0.96, g: 0.88, b: 0.70, a: 0.95, text: "· TV")
                    |> if (world.last_btn == 11)
                        | then |> libs/canvas:draw.textface(f, x: anim.vw - 204.0, y: 23.0, size: 10.5, font: world.ob, r: 0.96, g: 0.88, b: 0.70, a: 0.95, text: "· VOL +")
                    |> if (world.last_btn == 12)
                        | then |> libs/canvas:draw.textface(f, x: anim.vw - 204.0, y: 23.0, size: 10.5, font: world.ob, r: 0.96, g: 0.88, b: 0.70, a: 0.95, text: "· VOL -")
                    |> if (world.last_btn == 13)
                        | then |> libs/canvas:draw.textface(f, x: anim.vw - 204.0, y: 23.0, size: 10.5, font: world.ob, r: 0.96, g: 0.88, b: 0.70, a: 0.95, text: "· POWER")
            |> if (world.hud == 1 and anim.mic_a <= 0.05 and (world.last_btn == 0 or world.frame - world.last_btn_f >= 100))
                | then |> libs/canvas:draw.frost(f, x: anim.vw - 252.0, y: 16.0, w: 230.0, h: 26.0, radius: 13.0, rough: 10.0, edge: 10.0, grain: 0.16, milk: 0.14, r: 0.14, g: 0.13, b: 0.12, a: 0.82)
                    |> libs/canvas:draw.panel(f, x: anim.vw - 252.0, y: 16.0, w: 230.0, h: 26.0, radius: 13.0, r: 0.0, g: 0.0, b: 0.0, a: 0.0, bw: 1.0, br: 0.68, bg: 0.59, bb: 0.44, ba: 0.18)
                    |> libs/canvas:draw.textface(f, x: anim.vw - 234.0, y: 23.0, size: 10.0, font: world.ob, r: 0.55, g: 0.51, b: 0.43, a: 0.85, text: "d-pad · center · mic · back")
            |> if (world.hud == 1 and anim.mic_a > 0.05)
                | then |> libs/canvas:draw.frost(f, x: anim.vw - 278.0, y: 14.0, w: 256.0, h: 32.0, radius: 16.0, rough: 10.0, edge: 10.0, grain: 0.16, milk: 0.14, r: 0.14, g: 0.12, b: 0.10, a: 0.82)
                    |> libs/canvas:draw.panel(f, x: anim.vw - 278.0, y: 14.0, w: 256.0, h: 32.0, radius: 16.0, r: 0.0, g: 0.0, b: 0.0, a: 0.0, bw: 1.0, br: 0.93, bg: 0.81, bb: 0.55, ba: 0.45)
                    |> libs/canvas:draw.textface(f, x: anim.vw - 264.0, y: 23.0, size: 10.0, font: world.ob, r: 0.93, g: 0.83, b: 0.62, a: 0.95, text: "SPEAKING ->")
                    |> app/cascade_ui:speak-bars(f, x: anim.vw - 182.0, y: 34.0, anim.mic_a, anim.ph)
                    |> if (world.level == 0)
                        | then |> libs/canvas:draw.textface(f, x: anim.vw - 94.0, y: 23.0, size: 10.0, font: world.ob, r: 0.93, g: 0.83, b: 0.62, a: 0.95, text: "OMNI")
                    |> if (world.level == 1)
                        | then |> std/store:query(scions)
                            ! query s when s.id == world.focus
                                |> libs/canvas:draw.textface(f, x: anim.vw - 94.0, y: 23.0, size: 10.0, font: world.ob, r: 0.93, g: 0.83, b: 0.62, a: 0.95, text: s.name)
                    |> if (world.level == 2)
                        | then |> std/store:query(workers)
                            ! query k when k.slot == world.wfocus and (k.sid == world.focus or (world.focus < 9 and k.sid == 0))
                                |> libs/canvas:draw.textface(f, x: anim.vw - 94.0, y: 23.0, size: 10.0, font: world.ob, r: 0.93, g: 0.83, b: 0.62, a: 0.95, text: k.name)
            |> libs/canvas:draw.bloom(f, threshold: 0.46, radius: 15.0, intensity: 0.50)
            // ---- scripted snaps --------------------------------------------
            |> if (world.snap == 1 and world.frame == 45)
                | then |> libs/canvas:window.snap(path: "/tmp/cascade_s0_warm.bmp")
            |> if (world.snap == 1 and world.frame == 105)
                | then |> libs/canvas:window.snap(path: "/tmp/cascade_s1_quiet.bmp")
            |> if (world.snap == 1 and world.frame == 155)
                | then |> libs/canvas:window.snap(path: "/tmp/cascade_s2_mic.bmp")
            |> if (world.snap == 1 and world.frame == 225)
                | then |> libs/canvas:window.snap(path: "/tmp/cascade_s3_deep.bmp")
            |> if (world.snap == 1 and world.frame == 232)
                | then |> libs/host:quit()
            |> if (world.snap == 2 and world.frame == 45)
                | then |> libs/canvas:window.snap(path: "/tmp/cascade_wide_warm.bmp")
            |> if (world.snap == 2 and world.frame == 60)
                | then |> std/store:stored { world.level: 2, world.wfocus: 1 }
            |> if (world.snap == 2 and world.frame == 120)
                | then |> libs/canvas:window.snap(path: "/tmp/cascade_wide_deep.bmp")
            |> if (world.snap == 2 and world.frame == 128)
                | then |> libs/host:quit()
        ! remote-button r when r.down == 1 and r.page == 12 and r.button == 66
            |> std/io:print.ln("remote: page={{ r.page:d }} btn={{ r.button:d }} down={{ r.down:d }}")
            |> std/store:stored { world.last_btn: 1, world.last_btn_f: world.frame }
            |> std/store:stored { world.level: if (world.level > 0) world.level - 1 else 0 }
        ! remote-button r when r.down == 1 and r.page == 12 and r.button == 67
            |> std/io:print.ln("remote: page={{ r.page:d }} btn={{ r.button:d }} down={{ r.down:d }}")
            |> std/store:stored { world.last_btn: 2, world.last_btn_f: world.frame }
            |> if (world.level == 0)
                | then |> std/store:stored { world.level: 1 }
        ! remote-button r when r.down == 1 and r.page == 12 and r.button == 68
            |> std/io:print.ln("remote: page={{ r.page:d }} btn={{ r.button:d }} down={{ r.down:d }}")
            |> std/store:stored { world.last_btn: 3, world.last_btn_f: world.frame }
            |> if (world.level == 0)
                | then |> std/store:stored { world.level: 1 }
                | else |> if (world.level == 1)
                    | then |> std/store:stored { world.focus: if (world.focus == 0) 11 else world.focus - 1 }
                    | else |> std/store:stored { world.wfocus: if (world.wfocus == 0) world.wn - 1 else world.wfocus - 1 }
        ! remote-button r when r.down == 1 and r.page == 12 and r.button == 69
            |> std/io:print.ln("remote: page={{ r.page:d }} btn={{ r.button:d }} down={{ r.down:d }}")
            |> std/store:stored { world.last_btn: 4, world.last_btn_f: world.frame }
            |> if (world.level == 0)
                | then |> std/store:stored { world.level: 1 }
                | else |> if (world.level == 1)
                    | then |> std/store:stored { world.focus: if (world.focus == 11) 0 else world.focus + 1 }
                    | else |> std/store:stored { world.wfocus: if (world.wfocus == world.wn - 1) 0 else world.wfocus + 1 }
        ! remote-button r when r.down == 1 and r.page == 12 and r.button == 128
            |> std/io:print.ln("remote: page={{ r.page:d }} btn={{ r.button:d }} down={{ r.down:d }}")
            |> std/store:stored { world.last_btn: 5, world.last_btn_f: world.frame }
            |> if (world.level == 0)
                | then |> std/store:stored { anim.du: 0.0 } |> std/store:stored { world.dwho: -1 }
                | else |> if (world.level == 1)
                    | then |> std/store:stored { world.level: 2, world.wfocus: 0 } |> std/store:stored { anim.du: 0.0 }
                        |> std/store:stored { world.dwho: world.focus }
                    | else |> std/store:stored { anim.du: 0.0 } |> std/store:stored { world.dwho: 100 + world.wfocus }
        ! remote-button r when r.down == 1 and r.page == 12 and r.button == 205
            |> std/io:print.ln("remote: page={{ r.page:d }} btn={{ r.button:d }} down={{ r.down:d }}")
            |> std/store:stored { world.last_btn: 6, world.last_btn_f: world.frame }
            |> if (world.level == 1)
                | then |> std/store:stored { world.level: 2, world.wfocus: 0 }
                | else |> if (world.level == 2)
                    | then |> std/store:stored { world.level: 1 }
                    | else |> std/store:stored { world.pause: if (world.pause == 0) 1 else 0 }
        ! remote-button r when r.down == 1 and r.page == 1 and r.button == 134
            |> std/io:print.ln("remote: page={{ r.page:d }} btn={{ r.button:d }} down={{ r.down:d }}")
            |> std/store:stored { world.last_btn: 7, world.last_btn_f: world.frame }
            |> std/store:stored { world.level: if (world.level > 0) world.level - 1 else 0 }
        ! remote-button r when r.down == 1 and r.page == 12 and r.button == 4
            |> std/io:print.ln("remote: page={{ r.page:d }} btn={{ r.button:d }} down={{ r.down:d }}")
            |> std/store:stored { world.mic: 1, world.last_btn: 8, world.last_btn_f: world.frame }
        ! remote-button r when r.down == 0 and r.page == 12 and r.button == 4
            |> std/io:print.ln("remote: page={{ r.page:d }} btn={{ r.button:d }} down={{ r.down:d }}")
            |> std/store:stored { world.mic: 0, world.last_btn: 8, world.last_btn_f: world.frame } |> std/store:stored { anim.du: 0.0 }
            |> std/store:stored { world.dwho: if (world.level == 0) -1 else if (world.level == 1) world.focus else 100 + world.wfocus }
        ! remote-button r when r.down == 1 and r.page == 12 and r.button == 226
            |> std/io:print.ln("remote: page={{ r.page:d }} btn={{ r.button:d }} down={{ r.down:d }}")
            |> std/store:stored { world.last_btn: 9, world.last_btn_f: world.frame }
            |> std/store:stored { world.level: 1, world.focus: if (world.focus == 11) 5 else 11 }
        ! remote-button r when r.down == 1 and r.page == 12 and r.button == 96
            |> std/io:print.ln("remote: page={{ r.page:d }} btn={{ r.button:d }} down={{ r.down:d }}")
            |> std/store:stored { world.last_btn: 10, world.last_btn_f: world.frame }
            |> std/store:stored { world.hud: if (world.hud == 0) 1 else 0 }
        ! remote-button r when r.down == 1 and r.page == 12 and r.button == 233
            |> std/io:print.ln("remote: page={{ r.page:d }} btn={{ r.button:d }} down={{ r.down:d }}")
            |> std/store:stored { world.last_btn: 11, world.last_btn_f: world.frame }
            |> std/store:stored { world.level: 1, world.focus: 11 }
        ! remote-button r when r.down == 1 and r.page == 12 and r.button == 234
            |> std/io:print.ln("remote: page={{ r.page:d }} btn={{ r.button:d }} down={{ r.down:d }}")
            |> std/store:stored { world.last_btn: 12, world.last_btn_f: world.frame }
            |> std/store:stored { world.level: 1, world.focus: 5 }
        ! remote-button r when r.down == 1 and r.page == 12 and r.button == 48
            |> std/io:print.ln("remote: page={{ r.page:d }} btn={{ r.button:d }} down={{ r.down:d }}")
            |> std/store:stored { world.last_btn: 13, world.last_btn_f: world.frame, world.pause: if (world.pause == 0) 1 else 0 }
        ! remote-button r
            |> std/io:print.ln("remote: page={{ r.page:d }} btn={{ r.button:d }} down={{ r.down:d }}")
        ! key-down k when k.code == 126
            |> std/store:stored { world.level: if (world.level > 0) world.level - 1 else 0 }
        ! key-down k when k.code == 125
            |> if (world.level == 0)
                | then |> std/store:stored { world.level: 1 }
        ! key-down k when k.code == 123
            |> if (world.level == 0)
                | then |> std/store:stored { world.level: 1 }
                | else |> if (world.level == 1)
                    | then |> std/store:stored { world.focus: if (world.focus == 0) 11 else world.focus - 1 }
                    | else |> std/store:stored { world.wfocus: if (world.wfocus == 0) world.wn - 1 else world.wfocus - 1 }
        ! key-down k when k.code == 124
            |> if (world.level == 0)
                | then |> std/store:stored { world.level: 1 }
                | else |> if (world.level == 1)
                    | then |> std/store:stored { world.focus: if (world.focus == 11) 0 else world.focus + 1 }
                    | else |> std/store:stored { world.wfocus: if (world.wfocus == world.wn - 1) 0 else world.wfocus + 1 }
        ! key-down k when k.code == 36
            |> if (world.level == 0)
                | then |> std/store:stored { anim.du: 0.0 } |> std/store:stored { world.dwho: -1 }
                | else |> if (world.level == 1)
                    | then |> std/store:stored { world.level: 2, world.wfocus: 0 } |> std/store:stored { anim.du: 0.0 }
                        |> std/store:stored { world.dwho: world.focus }
                    | else |> std/store:stored { anim.du: 0.0 } |> std/store:stored { world.dwho: 100 + world.wfocus }
        ! key-down k when k.code == 49
            |> if (world.level == 0)
                | then |> std/store:stored { anim.du: 0.0 } |> std/store:stored { world.dwho: -1 }
                | else |> if (world.level == 1)
                    | then |> std/store:stored { world.level: 2, world.wfocus: 0 } |> std/store:stored { anim.du: 0.0 }
                        |> std/store:stored { world.dwho: world.focus }
                    | else |> std/store:stored { anim.du: 0.0 } |> std/store:stored { world.dwho: 100 + world.wfocus }
        ! key-down k when k.code == 35
            |> if (world.level == 1)
                | then |> std/store:stored { world.level: 2, world.wfocus: 0 }
                | else |> if (world.level == 2)
                    | then |> std/store:stored { world.level: 1 }
                    | else |> std/store:stored { world.pause: if (world.pause == 0) 1 else 0 }
        ! key-down k when k.code == 51
            |> std/store:stored { world.level: if (world.level > 0) world.level - 1 else 0 }
        ! key-down k when k.code == 11
            |> std/store:stored { world.level: if (world.level > 0) world.level - 1 else 0 }
        ! key-down k when k.code == 46
            |> if (world.mic == 0)
                | then |> std/store:stored { world.mic: 1 }
                | else |> std/store:stored { world.mic: 0 } |> std/store:stored { anim.du: 0.0 }
                    |> std/store:stored { world.dwho: if (world.level == 0) -1 else if (world.level == 1) world.focus else 100 + world.wfocus }
        ! key-down k when k.code == 45
            |> std/store:stored { world.level: 1, world.focus: if (world.focus == 11) 5 else 11 }
        ! key-down k when k.code == 48
            |> std/store:stored { world.hud: if (world.hud == 0) 1 else 0 }
        ! key-down k when k.code == 53
            |> libs/host:quit()
        ! close |> libs/host:quit()
    | done w2 |> libs/canvas:window.close(win: w2) |> std/io:print.ln("cascade: closed")
| err e |> std/io:print.ln("metal init failed: {{ e:s }}")
