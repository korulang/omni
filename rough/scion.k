// scion — the native Metal Scion hierarchy. No Rive: pure Koru over
// libs/canvas Metal optics (capture -> dome/frost -> bloom), Lantern
// language (rough/VISUAL_LANGUAGE.md) + rough/schematic-01.jpg rings.
//
// Three depths: L0 Crown / L1 Scions / L2 Deep (a Scion's workers).
// Siri Remote HID + keyboard grammar both wired; `snap` arg runs the
// scripted 4-state capture pass.
//
//   koruc scion.k -o /tmp/scion_bin && /tmp/scion_bin        (live)
//   /tmp/scion_bin snap                                    (4 BMPs)

import libs/host
import libs/canvas
import libs/math
import std/args
import std/store
import std/io
import app/scion_ui

std/store:new(world) {
    frame: 0[i64], snap: 0[i64],
    level: 0[i64], focus: 0[i64], wfocus: 0[i64], wn: 4[i64],
    mic: 0[i64], hud: 1[i64], pause: 0[i64],
    prev_level: 0[i64], prev_focus: 0[i64],
    last_btn: 0[i64], last_btn_f: -1000[i64],
    sf: 0[i64], ob: 0[i64],
    dwho: -1[i64],
}

std/store:new(anim) {
    ph: 0.0[f64], descent: 0.0[f64], mic_a: 0.0[f64],
    du: -1.0[f64], cam_x: 0.0[f64],
    crx: 640.0[f64], cry: 166.0[f64], crr: 46.0[f64],
    dnx: 640.0[f64], dny: 166.0[f64], dnr: 46.0[f64],
}

// The four Scions — concrete, grounded. char[N] columns hold the text.
std/store:new(scions, capacity: 4) {
    id: i64,
    name: char[12], role: char[28], status: char[24], art: char[40],
    r: f64, g: f64, b: f64,
    cx: f64, cy: f64, nwork: i64, alert: i64,
    foc: f64, dx: f64, dy: f64, drad: f64, dalpha: f64,
    nw: f64, sw: f64, rw: f64,
}

std/store:insert(scions) { id: 0, name: "Optics", role: "glass · bloom · dome", status: "settling bezel rim", art: "canvas/index.macos.kz +42 -9", r: 0.43, g: 0.61, b: 0.82, cx: 230.0, cy: 400.0, nwork: 3, alert: 0, foc: 0.0, dx: 230.0, dy: 400.0, drad: 25.0, dalpha: 1.0, nw: 0.0, sw: 0.0, rw: 0.0 }
| row _ |> std/store:insert(scions) { id: 1, name: "Bridge", role: "custody · wire · pool", status: "2 holds awaiting ack", art: "std/bridge/pool.kz +18 -3", r: 0.91, g: 0.81, b: 0.63, cx: 503.0, cy: 426.0, nwork: 4, alert: 1, foc: 0.0, dx: 503.0, dy: 426.0, drad: 25.0, dalpha: 1.0, nw: 0.0, sw: 0.0, rw: 0.0 }
    | row _ |> std/store:insert(scions) { id: 2, name: "Syntax", role: "koruc · phantom · store", status: "pin 690_097 green", art: "src/phantom_check.zig +11 -4", r: 0.85, g: 0.42, b: 0.62, cx: 777.0, cy: 426.0, nwork: 2, alert: 0, foc: 0.0, dx: 777.0, dy: 426.0, drad: 25.0, dalpha: 1.0, nw: 0.0, sw: 0.0, rw: 0.0 }
        | row _ |> std/store:insert(scions) { id: 3, name: "Voice", role: "siri-hid · auhal · wake", status: "16k pcm ring armed", art: "siri_mic_bridge.zig +64 -0", r: 0.50, g: 0.70, b: 0.42, cx: 1050.0, cy: 400.0, nwork: 3, alert: 0, foc: 0.0, dx: 1050.0, dy: 400.0, drad: 25.0, dalpha: 1.0, nw: 0.0, sw: 0.0, rw: 0.0 }
            | row _ |> _

// The twelve Workers — pcx/pcy/pr/pg/pb mirror their parent Scion so a
// worker row can compute its morphed layout without re-querying scions.
std/store:new(workers, capacity: 16) {
    id: i64, sid: i64, slot: i64, pcnt: i64,
    name: char[20], task: char[36], state: char[14],
    pcx: f64, pcy: f64, pr: f64, pg: f64, pb: f64,
    tx: f64, ty: f64, wx: f64, wy: f64, wr: f64, wa: f64, wfoc: f64,
    nw: f64, tw: f64,
}

std/store:insert(workers) { id: 0, sid: 0, slot: 0, pcnt: 3, name: "bezel-sdf", task: "rim inner highlight", state: "settling", pcx: 230.0, pcy: 400.0, pr: 0.43, pg: 0.61, pb: 0.82, tx: 0.0, ty: 0.0, wx: 0.0, wy: 0.0, wr: 9.0, wa: 0.2, wfoc: 0.0, nw: 0.0, tw: 0.0 }
| row _ |> std/store:insert(workers) { id: 1, sid: 0, slot: 1, pcnt: 3, name: "mip-frost", task: "grain tune 0.14", state: "baking", pcx: 230.0, pcy: 400.0, pr: 0.43, pg: 0.61, pb: 0.82, tx: 0.0, ty: 0.0, wx: 0.0, wy: 0.0, wr: 9.0, wa: 0.2, wfoc: 0.0, nw: 0.0, tw: 0.0 }
    | row _ |> std/store:insert(workers) { id: 2, sid: 0, slot: 2, pcnt: 3, name: "bloom-pass", task: "threshold 0.62", state: "soaking", pcx: 230.0, pcy: 400.0, pr: 0.43, pg: 0.61, pb: 0.82, tx: 0.0, ty: 0.0, wx: 0.0, wy: 0.0, wr: 9.0, wa: 0.2, wfoc: 0.0, nw: 0.0, tw: 0.0 }
        | row _ |> std/store:insert(workers) { id: 3, sid: 1, slot: 0, pcnt: 4, name: "pool-ledger", task: "ack hold pair", state: "holding", pcx: 503.0, pcy: 426.0, pr: 0.91, pg: 0.81, pb: 0.63, tx: 0.0, ty: 0.0, wx: 0.0, wy: 0.0, wr: 9.0, wa: 0.2, wfoc: 0.0, nw: 0.0, tw: 0.0 }
            | row _ |> std/store:insert(workers) { id: 4, sid: 1, slot: 1, pcnt: 4, name: "ingress-sock", task: "wire frame parse", state: "listening", pcx: 503.0, pcy: 426.0, pr: 0.91, pg: 0.81, pb: 0.63, tx: 0.0, ty: 0.0, wx: 0.0, wy: 0.0, wr: 9.0, wa: 0.2, wfoc: 0.0, nw: 0.0, tw: 0.0 }
                | row _ |> std/store:insert(workers) { id: 5, sid: 1, slot: 2, pcnt: 4, name: "drift-clock", task: "skew 3ms budget", state: "ticking", pcx: 503.0, pcy: 426.0, pr: 0.91, pg: 0.81, pb: 0.63, tx: 0.0, ty: 0.0, wx: 0.0, wy: 0.0, wr: 9.0, wa: 0.2, wfoc: 0.0, nw: 0.0, tw: 0.0 }
                    | row _ |> std/store:insert(workers) { id: 6, sid: 1, slot: 3, pcnt: 4, name: "mint-verb", task: "custody mint", state: "ready", pcx: 503.0, pcy: 426.0, pr: 0.91, pg: 0.81, pb: 0.63, tx: 0.0, ty: 0.0, wx: 0.0, wy: 0.0, wr: 9.0, wa: 0.2, wfoc: 0.0, nw: 0.0, tw: 0.0 }
                        | row _ |> std/store:insert(workers) { id: 7, sid: 2, slot: 0, pcnt: 2, name: "stripe-borrow", task: "690_097 pin green", state: "pinned", pcx: 777.0, pcy: 426.0, pr: 0.85, pg: 0.42, pb: 0.62, tx: 0.0, ty: 0.0, wx: 0.0, wy: 0.0, wr: 9.0, wa: 0.2, wfoc: 0.0, nw: 0.0, tw: 0.0 }
                            | row _ |> std/store:insert(workers) { id: 8, sid: 2, slot: 1, pcnt: 2, name: "phantom-check", task: "issue-state audit", state: "sweeping", pcx: 777.0, pcy: 426.0, pr: 0.85, pg: 0.42, pb: 0.62, tx: 0.0, ty: 0.0, wx: 0.0, wy: 0.0, wr: 9.0, wa: 0.2, wfoc: 0.0, nw: 0.0, tw: 0.0 }
                                | row _ |> std/store:insert(workers) { id: 9, sid: 3, slot: 0, pcnt: 3, name: "hid-seize", task: "remote page 12", state: "seized", pcx: 1050.0, pcy: 400.0, pr: 0.50, pg: 0.70, pb: 0.42, tx: 0.0, ty: 0.0, wx: 0.0, wy: 0.0, wr: 9.0, wa: 0.2, wfoc: 0.0, nw: 0.0, tw: 0.0 }
                                    | row _ |> std/store:insert(workers) { id: 10, sid: 3, slot: 1, pcnt: 3, name: "pcm-16k", task: "auhal ring arm", state: "armed", pcx: 1050.0, pcy: 400.0, pr: 0.50, pg: 0.70, pb: 0.42, tx: 0.0, ty: 0.0, wx: 0.0, wy: 0.0, wr: 9.0, wa: 0.2, wfoc: 0.0, nw: 0.0, tw: 0.0 }
                                        | row _ |> std/store:insert(workers) { id: 11, sid: 3, slot: 2, pcnt: 3, name: "whistle-rt", task: "stream 40ms chunk", state: "live", pcx: 1050.0, pcy: 400.0, pr: 0.50, pg: 0.70, pb: 0.42, tx: 0.0, ty: 0.0, wx: 0.0, wy: 0.0, wr: 9.0, wa: 0.2, wfoc: 0.0, nw: 0.0, tw: 0.0 }
                                            | row _ |> _

libs/canvas:window.open(width: 1280, height: 820, title: "omni — scions")
| win w |> libs/canvas:window.clear.color(win: w, r: 0.031, g: 0.027, b: 0.020)
    |> std/args:get(index: 1)
        | arg a |> std/store:stored { world.snap: if (a == "snap") 1 else 0 }
        | out-of-bounds |> std/store:stored { world.snap: 0 }
    |> libs/canvas:font.load(win: w, path: "/Users/larsde/src/oshun/canvas/tests/assets/SF-Pro.ttf")
        | font ft |> std/store:stored { world.sf: ft }
        | err fe |> std/io:print.ln("sf font failed: {{ fe:s }}")
    |> libs/canvas:font.load(win: w, path: "/Users/larsde/src/oshun/canvas/tests/assets/ObelMono-Regular.otf")
        | font ft2 |> std/store:stored { world.ob: ft2 }
        | err fe2 |> std/io:print.ln("mono font failed: {{ fe2:s }}")
    // Measure once, center forever — widths live on the rows.
    |> std/store:query(scions)
        ! query s
            |> libs/canvas:text.offset(win: w, text: s.name, size: 15.0, face: world.sf, index: 64) : mw
            |> libs/canvas:text.offset(win: w, text: s.status, size: 10.5, face: world.ob, index: 64) : mw2
            |> libs/canvas:text.offset(win: w, text: s.role, size: 10.5, face: world.ob, index: 64) : mw3
            |> std/store:stored { s.nw: mw, s.sw: mw2, s.rw: mw3 }
    |> std/store:query(workers)
        ! query q
            |> libs/canvas:text.offset(win: w, text: q.name, size: 14.0, face: world.sf, index: 64) : qw
            |> libs/canvas:text.offset(win: w, text: q.task, size: 10.5, face: world.ob, index: 64) : qw2
            |> std/store:stored { q.nw: qw, q.tw: qw2 }
    |> libs/canvas:frames(win: w, count: null)
        ! frame f
            |> std/store:stored { world.frame: world.frame + 1 }
            |> std/store:stored { anim.ph: anim.ph + 0.016 }
            // ---- scripted snap pass ------------------------------------
            |> if (world.snap == 1 and world.frame == 50)
                | then |> std/store:stored { world.level: 1, world.focus: 1 }
            |> if (world.snap == 1 and world.frame == 110)
                | then |> std/store:stored { world.mic: 1 }
            |> if (world.snap == 1 and world.frame == 145)
                | then |> std/store:stored { world.mic: 0 } |> std/store:stored { anim.du: 0.0 }
                    |> std/store:stored { world.dwho: 1, world.level: 2, world.wfocus: 1 }
            // ---- smoothed animation state ------------------------------
            |> std/store:stored { anim.descent: anim.descent + (@as(f64, if (world.level == 2) 1.0 else 0.0) - anim.descent) * 0.10 }
            |> std/store:stored { anim.cam_x: anim.cam_x + ((@as(f64, if (world.focus == 0) 230.0 else if (world.focus == 1) 503.0 else if (world.focus == 2) 777.0 else 1050.0) - 640.0) * 0.18 - anim.cam_x) * 0.10 }
            |> libs/math:sin(x: anim.ph * 9.0) : msv
            |> std/store:stored { anim.mic_a: anim.mic_a + ((if (world.mic == 1) 0.55 + 0.45 * msv else 0.0) - anim.mic_a) * 0.18 }
            |> std/store:stored { anim.du: if (anim.du >= 0.0 and anim.du < 1.0) anim.du + 0.022 else if (anim.du >= 1.0) -1.0 else anim.du }
            |> std/store:stored { anim.crx: (640.0 - anim.cam_x * 0.25) * (1.0 - anim.descent) + 92.0 * anim.descent, anim.cry: 166.0 * (1.0 - anim.descent) + 86.0 * anim.descent, anim.crr: @as(f64, if (world.level == 0) 46.0 else 34.0) * (1.0 - anim.descent) + 16.0 * anim.descent }
            // focused scion's worker count + morphed per-scion layout
            |> std/store:query(scions)
                ! query s when s.id == world.focus
                    |> std/store:stored { world.wn: s.nwork }
            |> std/store:query(scions)
                ! query s
                    |> std/store:stored { s.foc: s.foc + (@as(f64, if (s.id == world.focus and world.level > 0) 1.0 else 0.0) - s.foc) * 0.15 }
                    |> std/store:stored { s.dx: (s.cx - anim.cam_x) * (1.0 - anim.descent) + if (s.id == world.focus) 640.0 * anim.descent else 0.0, s.dy: s.cy * (1.0 - anim.descent) + if (s.id == world.focus) 174.0 * anim.descent else 0.0, s.drad: (25.0 + 8.0 * s.foc) * (1.0 - anim.descent) + if (s.id == world.focus) 40.0 * anim.descent else 0.0, s.dalpha: if (s.id == world.focus) 1.0 else 1.0 - anim.descent }
            // ---- the sea -------------------------------------------------
            |> libs/canvas:draw.gradient(f, x: 0.0, y: 0.0, w: 1280.0, h: 820.0, radius: 0.0, x0: 0.0, y0: 0.0, x1: 0.0, y1: 820.0, r0: 0.055, g0: 0.046, b0: 0.033, a0: 1.0, r1: 0.020, g1: 0.017, b1: 0.012, a1: 1.0)
            |> libs/math:sin(x: anim.ph * 0.21) : dp1
            |> libs/math:sin(x: anim.ph * 0.17 + 2.0) : dp2
            |> libs/math:sin(x: anim.ph * 0.13 + 4.0) : dp3
            |> libs/canvas:draw.gradient.radial(f, x: 300.0 + dp1 * 40.0 - anim.cam_x * 0.4 - 320.0, y: 60.0, w: 640.0, h: 460.0, radius: 320.0, cx: 300.0 + dp1 * 40.0 - anim.cam_x * 0.4, cy: 290.0, cr: 300.0, r0: 0.91, g0: 0.81, b0: 0.63, a0: 0.050, r1: 0.91, g1: 0.81, b1: 0.63, a1: 0.0)
            |> libs/canvas:draw.gradient.radial(f, x: 760.0 + dp2 * 50.0 - anim.cam_x * 0.5 - 340.0, y: 280.0, w: 680.0, h: 480.0, radius: 340.0, cx: 760.0 + dp2 * 50.0 - anim.cam_x * 0.5, cy: 520.0, cr: 320.0, r0: 0.93, g0: 0.85, b0: 0.68, a0: 0.042, r1: 0.93, g1: 0.85, b1: 0.68, a1: 0.0)
            |> libs/canvas:draw.gradient.radial(f, x: 1080.0 + dp3 * 36.0 - anim.cam_x * 0.4 - 280.0, y: 120.0, w: 560.0, h: 420.0, radius: 280.0, cx: 1080.0 + dp3 * 36.0 - anim.cam_x * 0.4, cy: 330.0, cr: 260.0, r0: 0.80, g0: 0.66, b0: 0.42, a0: 0.040, r1: 0.80, g1: 0.66, b1: 0.42, a1: 0.0)
            // ---- crown -> scion tendrils + pulses ------------------------
            |> std/store:query(scions)
                ! query s
                    |> libs/math:sin(x: anim.ph * 0.9 + @as(f64, @floatFromInt(s.id)) * 1.7) : swy
                    |> app/scion_ui:tendril(f, x0: anim.crx, y0: anim.cry + anim.crr * 0.7, x2: s.dx, y2: s.dy - s.drad * 0.8, sway: swy * 9.0, w: if (world.level == 0) 1.4 else 1.2 + 1.1 * s.foc, r: 0.91 + 0.07 * s.foc, g: 0.81 + 0.15 * s.foc, b: 0.63 + 0.27 * s.foc, a: (if (world.level == 0) 0.46 * s.dalpha else (0.26 + 0.62 * s.foc + if (world.level == 1) 0.25 * anim.mic_a * s.foc else 0.0) * s.dalpha) * (1.0 - anim.descent))
                    |> if (world.pause == 0)
                        | then |> app/scion_ui:pulse-bead(f, x0: anim.crx, y0: anim.cry + anim.crr * 0.7, mx: anim.crx * 0.68 + s.dx * 0.32 + swy * 9.0, my: anim.cry + anim.crr * 0.7 + (s.dy - s.drad * 0.8 - anim.cry - anim.crr * 0.7) * 0.56, x2: s.dx, y2: s.dy - s.drad * 0.8, u: 1.0 - (anim.ph * 0.22 + @as(f64, @floatFromInt(s.id)) * 0.25 - @floor(anim.ph * 0.22 + @as(f64, @floatFromInt(s.id)) * 0.25)), r: 0.91, g: 0.81, b: 0.63, a: 0.30 * s.dalpha * (1.0 - anim.descent))
                    |> if (anim.du >= 0.0 and (world.dwho == -1 or world.dwho == s.id))
                        | then |> app/scion_ui:pulse-bead(f, x0: anim.crx, y0: anim.cry + anim.crr * 0.7, mx: anim.crx * 0.68 + s.dx * 0.32 + swy * 9.0, my: anim.cry + anim.crr * 0.7 + (s.dy - s.drad * 0.8 - anim.cry - anim.crr * 0.7) * 0.56, x2: s.dx, y2: s.dy - s.drad * 0.8, u: anim.du, r: 0.98, g: 0.85, b: 0.55, a: 0.95)
            // ---- workers: wisps -> tendrils -> rings -> labels -----------
            |> std/store:query(workers)
                ! query k
                    |> libs/math:sin(x: anim.ph * 1.3 + @as(f64, @floatFromInt(k.id)) * 0.9) : wsy
                    |> std/store:stored { k.tx: if (k.sid == world.focus) (k.pcx - anim.cam_x) * (1.0 - anim.descent) + 640.0 * anim.descent else k.pcx - anim.cam_x, k.ty: if (k.sid == world.focus) (k.pcy + 89.0) * (1.0 - anim.descent) + 214.0 * anim.descent else k.pcy + 81.0 }
                    |> std/store:stored { k.wx: if (k.sid == world.focus) (k.pcx - anim.cam_x) * (1.0 - anim.descent) + (@as(f64, @floatFromInt(k.slot)) - (@as(f64, @floatFromInt(k.pcnt)) - 1.0) * 0.5) * (34.0 * (1.0 - anim.descent) + 220.0 * anim.descent) + 640.0 * anim.descent else k.pcx - anim.cam_x + (@as(f64, @floatFromInt(k.slot)) - (@as(f64, @floatFromInt(k.pcnt)) - 1.0) * 0.5) * 34.0, k.wy: if (k.sid == world.focus) (k.pcy + 148.0) * (1.0 - anim.descent) + 420.0 * anim.descent else k.pcy + 148.0 }
                    |> std/store:stored { k.wfoc: k.wfoc + (@as(f64, if (world.level == 2 and k.sid == world.focus and k.slot == world.wfocus) 1.0 else 0.0) - k.wfoc) * 0.15, k.wr: if (k.sid == world.focus) 9.0 * (1.0 - anim.descent) + (25.0 + 7.0 * k.wfoc) * anim.descent else 9.0, k.wa: if (k.sid == world.focus) (0.20 + 0.22 * @as(f64, if (world.level > 0) 1.0 else 0.0)) * (1.0 - anim.descent) + 1.0 * anim.descent else (0.20 + 0.22 * @as(f64, if (world.level > 0 and k.sid == world.focus) 1.0 else 0.0)) * (1.0 - anim.descent) }
                    |> app/scion_ui:wisp(f, x0: k.tx, y0: k.ty, x2: k.wx, y2: k.wy - k.wr * 0.8, sway: wsy * (2.0 + 6.0 * anim.descent), w: 0.6 + 0.7 * anim.descent, r: k.pr, g: k.pg, b: k.pb, a: if (world.level == 2) (0.28 + 0.60 * k.wfoc) * k.wa else k.wa * 0.55)
                    |> app/scion_ui:node-ring(f, cx: k.wx, cy: k.wy, rad: k.wr, r: k.pr, g: k.pg, b: k.pb, focus_a: if (world.level == 2 and k.sid == world.focus and k.slot == world.wfocus) 1.0 else 0.0, alert_a: 0.0, alpha: k.wa, anim.ph, mic_a: if (world.level == 2 and k.sid == world.focus and k.slot == world.wfocus) anim.mic_a else 0.0)
                    |> if (anim.du >= 0.0 and k.sid == world.focus and world.dwho == 100 + k.slot)
                        | then |> app/scion_ui:pulse-bead(f, x0: k.tx, y0: k.ty, mx: k.tx * 0.68 + k.wx * 0.32 + wsy * 6.0, my: k.ty + (k.wy - k.wr * 0.8 - k.ty) * 0.56, x2: k.wx, y2: k.wy - k.wr * 0.8, u: anim.du, r: 0.98, g: 0.85, b: 0.55, a: 0.95)
                    |> if (anim.descent > 0.35 and k.sid == world.focus)
                        | then |> libs/canvas:draw.textface(f, x: k.wx - k.nw * 0.5, y: k.wy + k.wr + 10.0, size: 14.0, font: world.sf, r: 0.94, g: 0.90, b: 0.82, a: (anim.descent - 0.35) / 0.65 * 0.95, text: k.name)
                            |> libs/canvas:draw.textface(f, x: k.wx - k.tw * 0.5, y: k.wy + k.wr + 30.0, size: 10.5, font: world.ob, r: 0.66, g: 0.60, b: 0.49, a: (anim.descent - 0.35) / 0.65 * 0.9, text: k.task)
            // ---- the Crown -------------------------------------------------
            |> app/scion_ui:crown-ring(f, cx: anim.crx, cy: anim.cry, rad: anim.crr, mic_a: if (world.level == 0) anim.mic_a else 0.0, focus_a: if (world.level == 0) 1.0 else 0.4, alpha: 1.0, anim.ph)
            |> libs/canvas:draw.textface(f, x: anim.crx - 26.0, y: 54.0, size: 13.0, font: world.sf, r: 0.91, g: 0.81, b: 0.63, a: (1.0 - anim.descent) * 0.95, text: "CROWN")
            |> libs/canvas:draw.textface(f, x: anim.crx - 74.0, y: 73.0, size: 10.5, font: world.ob, r: 0.55, g: 0.50, b: 0.42, a: (1.0 - anim.descent) * 0.9, text: "first point of contact")
            |> if (anim.descent > 0.3)
                | then |> libs/canvas:draw.textface(f, x: anim.crx - 28.0, y: anim.cry + anim.crr + 10.0, size: 10.5, font: world.ob, r: 0.66, g: 0.60, b: 0.49, a: (anim.descent - 0.3) / 0.7 * 0.85, text: "<- crown")
            // ---- Scion rings + labels ------------------------------------
            |> std/store:query(scions)
                ! query s
                    |> libs/math:sin(x: anim.ph * 2.0) : alt
                    |> app/scion_ui:node-ring(f, cx: s.dx, cy: s.dy, rad: s.drad, s.r, s.g, s.b, focus_a: s.foc, alert_a: if (s.alert == 1) 0.4 + 0.3 * alt else 0.0, alpha: s.dalpha, anim.ph, mic_a: if (world.level == 1 and s.id == world.focus) anim.mic_a else 0.0)
                    |> libs/canvas:draw.textface(f, x: s.dx - s.nw * 0.5, y: (s.dy + s.drad + 12.0) * (1.0 - anim.descent) + 74.0 * anim.descent, size: 15.0, font: world.sf, r: 0.62 + 0.32 * s.foc, g: 0.57 + 0.33 * s.foc, b: 0.47 + 0.35 * s.foc, a: s.dalpha * (0.60 + 0.40 * s.foc), text: s.name)
                    |> libs/canvas:draw.textface(f, x: s.dx - s.sw * 0.5, y: (s.dy + s.drad + 33.0) * (1.0 - anim.descent) + 95.0 * anim.descent, size: 10.5, font: world.ob, r: 0.66, g: 0.60, b: 0.49, a: s.dalpha * (1.0 - anim.descent) * 0.9, text: s.status)
                    |> if (s.id == world.focus)
                        | then |> libs/canvas:draw.textface(f, x: s.dx - s.rw * 0.5, y: (s.dy + s.drad + 33.0) * (1.0 - anim.descent) + 95.0 * anim.descent, size: 10.5, font: world.ob, r: 0.72, g: 0.66, b: 0.54, a: s.dalpha * anim.descent * 0.9, text: s.role)
                    // faint ascending tether: <- crown orb to the descended Scion's left rim
                    |> if (s.id == world.focus and anim.descent > 0.3)
                        | then |> libs/canvas:draw.bezier(f, x0: anim.crx + anim.crr, y0: anim.cry, x1: (anim.crx + anim.crr) * 0.6 + (s.dx - s.drad) * 0.4, y1: anim.cry + (s.dy - anim.cry) * 0.35, x2: s.dx - s.drad, y2: s.dy, w: 1.0, r: 0.91, g: 0.81, b: 0.63, a: (anim.descent - 0.3) / 0.7 * 0.30)
            // ---- whisper header -------------------------------------------
            |> libs/canvas:draw.textface(f, x: 36.0, y: 24.0, size: 13.0, font: world.sf, r: 0.91, g: 0.81, b: 0.63, a: 0.95, text: "OMNI")
            |> libs/canvas:draw.textface(f, x: 84.0, y: 26.0, size: 11.0, font: world.ob, r: 0.55, g: 0.50, b: 0.42, a: 0.90, text: "SCIONS")
            |> libs/canvas:draw.panel(f, x: 138.0, y: 17.0, w: if (world.level == 2) 196.0 else 130.0, h: 26.0, radius: 13.0, r: 0.10, g: 0.09, b: 0.07, a: 0.85, bw: 1.0, br: 0.68, bg: 0.59, bb: 0.44, ba: 0.28)
            |> if (world.level == 0)
                | then |> libs/canvas:draw.textface(f, x: 152.0, y: 24.0, size: 10.5, font: world.ob, r: 0.80, g: 0.74, b: 0.60, a: 0.92, text: "L0 · CROWN")
            |> if (world.level == 1)
                | then |> libs/canvas:draw.textface(f, x: 152.0, y: 24.0, size: 10.5, font: world.ob, r: 0.80, g: 0.74, b: 0.60, a: 0.92, text: "L1 · SCIONS")
            |> if (world.level == 2)
                | then |> libs/canvas:draw.textface(f, x: 152.0, y: 24.0, size: 10.5, font: world.ob, r: 0.80, g: 0.74, b: 0.60, a: 0.92, text: "L2 · DEEP /")
                    |> std/store:query(scions)
                        ! query s when s.id == world.focus
                            |> libs/canvas:draw.textface(f, x: 234.0, y: 23.0, size: 11.5, font: world.sf, r: 0.91, g: 0.81, b: 0.63, a: 0.95, text: s.name)
            // attention pill — the alert Scion always has holds waiting
            |> libs/canvas:draw.panel(f, x: 1004.0, y: 17.0, w: 240.0, h: 26.0, radius: 13.0, r: 0.10, g: 0.09, b: 0.07, a: 0.80, bw: 1.0, br: 0.68, bg: 0.59, bb: 0.44, ba: 0.25)
            |> libs/canvas:draw.roundrect(f, x: 1018.0, y: 26.0, w: 8.0, h: 8.0, radius: 4.0, r: 0.96, g: 0.72, b: 0.30, a: 0.90)
            |> libs/canvas:draw.textface(f, x: 1034.0, y: 24.0, size: 10.5, font: world.ob, r: 0.80, g: 0.74, b: 0.62, a: 0.90, text: "Bridge · 2 holds awaiting")
            // ---- optics pass: capture -> dome -> dock frost -> bloom -----
            |> libs/canvas:draw.capture(f)
            // the attended node catches the glass
            |> std/store:stored { anim.dnx: anim.crx, anim.dny: anim.cry, anim.dnr: anim.crr }
            |> if (world.level == 1)
                | then |> std/store:query(scions)
                    ! query s when s.id == world.focus
                        |> std/store:stored { anim.dnx: s.dx, anim.dny: s.dy, anim.dnr: s.drad }
            |> if (world.level == 2)
                | then |> std/store:query(workers)
                    ! query k when k.sid == world.focus and k.slot == world.wfocus
                        |> std/store:stored { anim.dnx: k.wx, anim.dny: k.wy, anim.dnr: k.wr * 1.3 }
            |> libs/canvas:draw.dome(f, x: anim.dnx - anim.dnr * 1.18, y: anim.dny - anim.dnr * 1.18, w: anim.dnr * 2.36, h: anim.dnr * 2.36, radius: anim.dnr * 1.18, bulge: 0.38, refract: 7.0, rim: 0.48, frost: 0.0, spec: 0.50, chroma: 0.18, sat: 1.25, r: 1.0, g: 0.96, b: 0.86, a: 0.055)
            // ---- bottom Lantern comms dock --------------------------------
            |> libs/canvas:draw.frost(f, x: 160.0, y: 656.0, w: 960.0, h: 132.0, radius: 22.0, rough: 10.0, edge: 10.0, grain: 0.14, milk: 0.18, r: 0.12, g: 0.10, b: 0.07, a: 0.82)
            |> libs/canvas:draw.roundrect(f, x: 160.0, y: 656.0, w: 960.0, h: 132.0, radius: 22.0, r: 0.05, g: 0.045, b: 0.035, a: 0.45)
            |> libs/canvas:draw.panel(f, x: 160.0, y: 656.0, w: 960.0, h: 132.0, radius: 22.0, r: 0.0, g: 0.0, b: 0.0, a: 0.0, bw: 1.0, br: 0.91, bg: 0.81, bb: 0.63, ba: 0.28 + 0.27 * anim.mic_a)
            |> libs/canvas:draw.roundrect(f, x: 180.0, y: 656.0, w: 920.0, h: 1.0, radius: 0.5, r: 0.95, g: 0.89, b: 0.74, a: 0.42)
            // left: target pill + title + detail
            |> libs/canvas:draw.panel(f, x: 180.0, y: 678.0, w: 112.0, h: 26.0, radius: 13.0, r: 0.10, g: 0.09, b: 0.07, a: 0.85, bw: 1.0, br: 0.68, bg: 0.59, bb: 0.44, ba: 0.30)
            |> if (world.level == 0)
                | then |> libs/canvas:draw.textface(f, x: 192.0, y: 685.0, size: 10.5, font: world.ob, r: 0.80, g: 0.74, b: 0.60, a: 0.92, text: "L0 · CROWN")
                    |> libs/canvas:draw.textface(f, x: 308.0, y: 682.0, size: 15.0, font: world.sf, r: 0.94, g: 0.90, b: 0.82, a: 0.95, text: "Crown — first point of contact")
                    |> libs/canvas:draw.textface(f, x: 308.0, y: 712.0, size: 10.5, font: world.ob, r: 0.62, g: 0.57, b: 0.47, a: 0.85, text: "4 scions · 12 workers · bridge holds 2")
            |> if (world.level == 1)
                | then |> libs/canvas:draw.textface(f, x: 192.0, y: 685.0, size: 10.5, font: world.ob, r: 0.80, g: 0.74, b: 0.60, a: 0.92, text: "L1 · SCION")
                    |> std/store:query(scions)
                        ! query s when s.id == world.focus
                            |> libs/canvas:draw.textface(f, x: 308.0, y: 682.0, size: 15.0, font: world.sf, r: 0.94, g: 0.90, b: 0.82, a: 0.95, text: s.name)
                            |> libs/canvas:draw.textface(f, x: 308.0 + s.nw + 14.0, y: 686.0, size: 10.5, font: world.ob, r: 0.72, g: 0.66, b: 0.54, a: 0.88, text: s.role)
                            |> libs/canvas:draw.textface(f, x: 308.0, y: 712.0, size: 10.5, font: world.ob, r: 0.62, g: 0.57, b: 0.47, a: 0.85, text: s.status)
                            |> libs/canvas:draw.textface(f, x: 308.0 + s.sw + 14.0, y: 712.0, size: 10.5, font: world.ob, r: 0.50, g: 0.46, b: 0.38, a: 0.80, text: s.art)
            |> if (world.level == 2)
                | then |> libs/canvas:draw.textface(f, x: 192.0, y: 685.0, size: 10.5, font: world.ob, r: 0.80, g: 0.74, b: 0.60, a: 0.92, text: "L2 · WORKER")
                    |> std/store:query(workers)
                        ! query k when k.sid == world.focus and k.slot == world.wfocus
                            |> libs/canvas:draw.textface(f, x: 308.0, y: 682.0, size: 15.0, font: world.sf, r: 0.94, g: 0.90, b: 0.82, a: 0.95, text: k.name)
                            |> libs/canvas:draw.textface(f, x: 308.0, y: 712.0, size: 10.5, font: world.ob, r: 0.62, g: 0.57, b: 0.47, a: 0.85, text: k.task)
                            |> libs/canvas:draw.textface(f, x: 308.0 + k.tw + 14.0, y: 712.0, size: 10.5, font: world.ob, r: 0.50, g: 0.46, b: 0.38, a: 0.80, text: k.state)
            // right: speaking bars or the calm metric pill
            |> if (anim.mic_a > 0.05)
                | then |> libs/canvas:draw.textface(f, x: 826.0, y: 694.0, size: 10.5, font: world.ob, r: 0.93, g: 0.83, b: 0.62, a: 0.90, text: "SPEAKING ->")
                    |> app/scion_ui:mic-bars(f, x: 930.0, y: 712.0, anim.mic_a, anim.ph)
                    |> if (world.level == 0)
                        | then |> libs/canvas:draw.textface(f, x: 1044.0, y: 694.0, size: 10.5, font: world.ob, r: 0.93, g: 0.83, b: 0.62, a: 0.90, text: "CROWN")
                    |> if (world.level == 1)
                        | then |> std/store:query(scions)
                            ! query s when s.id == world.focus
                                |> libs/canvas:draw.textface(f, x: 1044.0, y: 694.0, size: 10.5, font: world.ob, r: 0.93, g: 0.83, b: 0.62, a: 0.90, text: s.name)
                    |> if (world.level == 2)
                        | then |> std/store:query(workers)
                            ! query k when k.sid == world.focus and k.slot == world.wfocus
                                |> libs/canvas:draw.textface(f, x: 1044.0, y: 694.0, size: 10.5, font: world.ob, r: 0.93, g: 0.83, b: 0.62, a: 0.90, text: k.name)
            |> if (anim.mic_a <= 0.05)
                | then |> libs/canvas:draw.panel(f, x: 830.0, y: 686.0, w: 270.0, h: 30.0, radius: 15.0, r: 0.10, g: 0.09, b: 0.07, a: 0.80, bw: 1.0, br: 0.68, bg: 0.59, bb: 0.44, ba: 0.22)
                    |> if (world.level == 0)
                        | then |> libs/canvas:draw.textface(f, x: 899.0, y: 694.0, size: 10.5, font: world.ob, r: 0.66, g: 0.60, b: 0.49, a: 0.88, text: "4 scions · 12 workers")
                    |> if (world.level == 1 and world.focus == 1)
                        | then |> libs/canvas:draw.textface(f, x: 855.0, y: 694.0, size: 10.5, font: world.ob, r: 0.66, g: 0.60, b: 0.49, a: 0.88, text: "4 workers · press center to descend")
                    |> if (world.level == 1 and world.focus == 2)
                        | then |> libs/canvas:draw.textface(f, x: 855.0, y: 694.0, size: 10.5, font: world.ob, r: 0.66, g: 0.60, b: 0.49, a: 0.88, text: "2 workers · press center to descend")
                    |> if (world.level == 1 and (world.focus == 0 or world.focus == 3))
                        | then |> libs/canvas:draw.textface(f, x: 855.0, y: 694.0, size: 10.5, font: world.ob, r: 0.66, g: 0.60, b: 0.49, a: 0.88, text: "3 workers · press center to descend")
                    |> if (world.level == 2)
                        | then |> libs/canvas:draw.textface(f, x: 896.0, y: 694.0, size: 10.5, font: world.ob, r: 0.66, g: 0.60, b: 0.49, a: 0.88, text: "<- back ascends to scions")
            // Siri Remote strip
            |> if (world.hud == 1)
                | then |> libs/canvas:draw.roundrect(f, x: 180.0, y: 742.0, w: 920.0, h: 1.0, radius: 0.5, r: 0.95, g: 0.89, b: 0.74, a: 0.16)
                    |> libs/canvas:draw.panel(f, x: 256.0, y: 754.0, w: 118.0, h: 24.0, radius: 12.0, r: 0.10, g: 0.09, b: 0.07, a: 0.85, bw: 1.0, br: 0.91, bg: 0.81, bb: 0.63, ba: if (world.last_btn == 1 and world.frame - world.last_btn_f < 40) 0.60 else 0.18)
                    |> libs/canvas:draw.textface(f, x: 286.0, y: 760.0, size: 9.5, font: world.ob, r: if (world.last_btn == 1 and world.frame - world.last_btn_f < 40) 0.93 else 0.60, g: if (world.last_btn == 1 and world.frame - world.last_btn_f < 40) 0.83 else 0.55, b: if (world.last_btn == 1 and world.frame - world.last_btn_f < 40) 0.62 else 0.45, a: 0.90, text: "D-PAD gaze")
                    |> libs/canvas:draw.panel(f, x: 386.0, y: 754.0, w: 118.0, h: 24.0, radius: 12.0, r: 0.10, g: 0.09, b: 0.07, a: 0.85, bw: 1.0, br: 0.91, bg: 0.81, bb: 0.63, ba: if (world.last_btn == 2 and world.frame - world.last_btn_f < 40) 0.60 else 0.18)
                    |> libs/canvas:draw.textface(f, x: 406.0, y: 760.0, size: 9.5, font: world.ob, r: if (world.last_btn == 2 and world.frame - world.last_btn_f < 40) 0.93 else 0.60, g: if (world.last_btn == 2 and world.frame - world.last_btn_f < 40) 0.83 else 0.55, b: if (world.last_btn == 2 and world.frame - world.last_btn_f < 40) 0.62 else 0.45, a: 0.90, text: "CENTER engage")
                    |> libs/canvas:draw.panel(f, x: 516.0, y: 754.0, w: 118.0, h: 24.0, radius: 12.0, r: 0.10, g: 0.09, b: 0.07, a: 0.85, bw: 1.0, br: 0.91, bg: 0.81, bb: 0.63, ba: if (world.last_btn == 3 and world.frame - world.last_btn_f < 40) 0.60 else 0.18)
                    |> libs/canvas:draw.textface(f, x: 548.0, y: 760.0, size: 9.5, font: world.ob, r: if (world.last_btn == 3 and world.frame - world.last_btn_f < 40) 0.93 else 0.60, g: if (world.last_btn == 3 and world.frame - world.last_btn_f < 40) 0.83 else 0.55, b: if (world.last_btn == 3 and world.frame - world.last_btn_f < 40) 0.62 else 0.45, a: 0.90, text: "MIC speak")
                    |> libs/canvas:draw.panel(f, x: 646.0, y: 754.0, w: 118.0, h: 24.0, radius: 12.0, r: 0.10, g: 0.09, b: 0.07, a: 0.85, bw: 1.0, br: 0.91, bg: 0.81, bb: 0.63, ba: if (world.last_btn == 4 and world.frame - world.last_btn_f < 40) 0.60 else 0.18)
                    |> libs/canvas:draw.textface(f, x: 672.0, y: 760.0, size: 9.5, font: world.ob, r: if (world.last_btn == 4 and world.frame - world.last_btn_f < 40) 0.93 else 0.60, g: if (world.last_btn == 4 and world.frame - world.last_btn_f < 40) 0.83 else 0.55, b: if (world.last_btn == 4 and world.frame - world.last_btn_f < 40) 0.62 else 0.45, a: 0.90, text: "BACK ascend")
                    |> libs/canvas:draw.panel(f, x: 776.0, y: 754.0, w: 118.0, h: 24.0, radius: 12.0, r: 0.10, g: 0.09, b: 0.07, a: 0.85, bw: 1.0, br: 0.91, bg: 0.81, bb: 0.63, ba: if (world.last_btn == 5 and world.frame - world.last_btn_f < 40) 0.60 else 0.18)
                    |> libs/canvas:draw.textface(f, x: 808.0, y: 760.0, size: 9.5, font: world.ob, r: if (world.last_btn == 5 and world.frame - world.last_btn_f < 40) 0.93 else 0.60, g: if (world.last_btn == 5 and world.frame - world.last_btn_f < 40) 0.83 else 0.55, b: if (world.last_btn == 5 and world.frame - world.last_btn_f < 40) 0.62 else 0.45, a: 0.90, text: "MUTE jump")
                    |> libs/canvas:draw.panel(f, x: 906.0, y: 754.0, w: 118.0, h: 24.0, radius: 12.0, r: 0.10, g: 0.09, b: 0.07, a: 0.85, bw: 1.0, br: 0.91, bg: 0.81, bb: 0.63, ba: if (world.last_btn == 6 and world.frame - world.last_btn_f < 40) 0.60 else 0.18)
                    |> libs/canvas:draw.textface(f, x: 947.0, y: 760.0, size: 9.5, font: world.ob, r: if (world.last_btn == 6 and world.frame - world.last_btn_f < 40) 0.93 else 0.60, g: if (world.last_btn == 6 and world.frame - world.last_btn_f < 40) 0.83 else 0.55, b: if (world.last_btn == 6 and world.frame - world.last_btn_f < 40) 0.62 else 0.45, a: 0.90, text: "TV hud")
            |> libs/canvas:draw.bloom(f, threshold: 0.62, radius: 14.0, intensity: 0.30)
            // ---- scripted snaps --------------------------------------------
            |> if (world.snap == 1 and world.frame == 45)
                | then |> libs/canvas:window.snap(path: "/tmp/scion_s0_crown.bmp")
            |> if (world.snap == 1 and world.frame == 105)
                | then |> libs/canvas:window.snap(path: "/tmp/scion_s1_scion.bmp")
            |> if (world.snap == 1 and world.frame == 140)
                | then |> libs/canvas:window.snap(path: "/tmp/scion_s2_mic.bmp")
            |> if (world.snap == 1 and world.frame == 210)
                | then |> libs/canvas:window.snap(path: "/tmp/scion_s3_deep.bmp")
            |> if (world.snap == 1 and world.frame == 218)
                | then |> libs/host:quit()
        ! remote-button r when r.down == 1 and r.page == 12 and r.button == 66
            |> std/store:stored { world.last_btn: 1, world.last_btn_f: world.frame }
            |> std/store:stored { world.level: if (world.level > 0) world.level - 1 else 0 }
        ! remote-button r when r.down == 1 and r.page == 12 and r.button == 67
            |> std/store:stored { world.last_btn: 1, world.last_btn_f: world.frame }
            |> if (world.level == 0)
                | then |> std/store:stored { world.level: 1 }
        ! remote-button r when r.down == 1 and r.page == 12 and r.button == 68
            |> std/store:stored { world.last_btn: 1, world.last_btn_f: world.frame }
            |> if (world.level == 0)
                | then |> std/store:stored { world.level: 1 }
                | else |> if (world.level == 1)
                    | then |> std/store:stored { world.focus: if (world.focus == 0) 3 else world.focus - 1 }
                    | else |> std/store:stored { world.wfocus: if (world.wfocus == 0) world.wn - 1 else world.wfocus - 1 }
        ! remote-button r when r.down == 1 and r.page == 12 and r.button == 69
            |> std/store:stored { world.last_btn: 1, world.last_btn_f: world.frame }
            |> if (world.level == 0)
                | then |> std/store:stored { world.level: 1 }
                | else |> if (world.level == 1)
                    | then |> std/store:stored { world.focus: if (world.focus == 3) 0 else world.focus + 1 }
                    | else |> std/store:stored { world.wfocus: if (world.wfocus == world.wn - 1) 0 else world.wfocus + 1 }
        ! remote-button r when r.down == 1 and r.page == 12 and r.button == 128
            |> std/store:stored { world.last_btn: 2, world.last_btn_f: world.frame }
            |> if (world.level == 0)
                | then |> std/store:stored { anim.du: 0.0 } |> std/store:stored { world.dwho: -1 }
                | else |> if (world.level == 1)
                    | then |> std/store:stored { world.level: 2, world.wfocus: 0 } |> std/store:stored { anim.du: 0.0 }
                        |> std/store:stored { world.dwho: world.focus }
                    | else |> std/store:stored { anim.du: 0.0 } |> std/store:stored { world.dwho: 100 + world.wfocus }
        ! remote-button r when r.down == 1 and r.page == 12 and r.button == 205
            |> if (world.level == 1)
                | then |> std/store:stored { world.level: 2, world.wfocus: 0 }
                | else |> if (world.level == 2)
                    | then |> std/store:stored { world.level: 1 }
                    | else |> std/store:stored { world.pause: if (world.pause == 0) 1 else 0 }
        ! remote-button r when r.down == 1 and r.page == 1 and r.button == 134
            |> std/store:stored { world.last_btn: 4, world.last_btn_f: world.frame }
            |> std/store:stored { world.level: if (world.level > 0) world.level - 1 else 0 }
        ! remote-button r when r.down == 1 and r.page == 12 and r.button == 4
            |> std/store:stored { world.mic: 1, world.last_btn: 3, world.last_btn_f: world.frame }
        ! remote-button r when r.down == 0 and r.page == 12 and r.button == 4
            |> std/store:stored { world.mic: 0 } |> std/store:stored { anim.du: 0.0 }
            |> std/store:stored { world.dwho: if (world.level == 0) -1 else if (world.level == 1) world.focus else 100 + world.wfocus }
        ! remote-button r when r.down == 1 and r.page == 12 and r.button == 226
            |> std/store:stored { world.last_btn: 5, world.last_btn_f: world.frame }
            |> if (world.level == 1 and world.focus == 1)
                | then |> std/store:stored { world.level: world.prev_level, world.focus: world.prev_focus }
                | else |> std/store:stored { world.prev_level: world.level, world.prev_focus: world.focus }
                    |> std/store:stored { world.level: 1, world.focus: 1 }
        ! remote-button r when r.down == 1 and r.page == 12 and r.button == 96
            |> std/store:stored { world.last_btn: 6, world.last_btn_f: world.frame }
            |> std/store:stored { world.hud: if (world.hud == 0) 1 else 0 }
        ! remote-button r when r.down == 1 and r.page == 12 and r.button == 48
            |> libs/host:quit()
        ! key-down k when k.code == 126
            |> std/store:stored { world.last_btn: 1, world.last_btn_f: world.frame }
            |> std/store:stored { world.level: if (world.level > 0) world.level - 1 else 0 }
        ! key-down k when k.code == 125
            |> std/store:stored { world.last_btn: 1, world.last_btn_f: world.frame }
            |> if (world.level == 0)
                | then |> std/store:stored { world.level: 1 }
        ! key-down k when k.code == 123
            |> std/store:stored { world.last_btn: 1, world.last_btn_f: world.frame }
            |> if (world.level == 0)
                | then |> std/store:stored { world.level: 1 }
                | else |> if (world.level == 1)
                    | then |> std/store:stored { world.focus: if (world.focus == 0) 3 else world.focus - 1 }
                    | else |> std/store:stored { world.wfocus: if (world.wfocus == 0) world.wn - 1 else world.wfocus - 1 }
        ! key-down k when k.code == 124
            |> std/store:stored { world.last_btn: 1, world.last_btn_f: world.frame }
            |> if (world.level == 0)
                | then |> std/store:stored { world.level: 1 }
                | else |> if (world.level == 1)
                    | then |> std/store:stored { world.focus: if (world.focus == 3) 0 else world.focus + 1 }
                    | else |> std/store:stored { world.wfocus: if (world.wfocus == world.wn - 1) 0 else world.wfocus + 1 }
        ! key-down k when k.code == 36
            |> std/store:stored { world.last_btn: 2, world.last_btn_f: world.frame }
            |> if (world.level == 0)
                | then |> std/store:stored { anim.du: 0.0 } |> std/store:stored { world.dwho: -1 }
                | else |> if (world.level == 1)
                    | then |> std/store:stored { world.level: 2, world.wfocus: 0 } |> std/store:stored { anim.du: 0.0 }
                        |> std/store:stored { world.dwho: world.focus }
                    | else |> std/store:stored { anim.du: 0.0 } |> std/store:stored { world.dwho: 100 + world.wfocus }
        ! key-down k when k.code == 49
            |> std/store:stored { world.last_btn: 2, world.last_btn_f: world.frame }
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
            |> std/store:stored { world.last_btn: 4, world.last_btn_f: world.frame }
            |> std/store:stored { world.level: if (world.level > 0) world.level - 1 else 0 }
        ! key-down k when k.code == 11
            |> std/store:stored { world.last_btn: 4, world.last_btn_f: world.frame }
            |> std/store:stored { world.level: if (world.level > 0) world.level - 1 else 0 }
        ! key-down k when k.code == 46
            |> std/store:stored { world.last_btn: 3, world.last_btn_f: world.frame }
            |> if (world.mic == 0)
                | then |> std/store:stored { world.mic: 1 }
                | else |> std/store:stored { world.mic: 0 } |> std/store:stored { anim.du: 0.0 }
                    |> std/store:stored { world.dwho: if (world.level == 0) -1 else if (world.level == 1) world.focus else 100 + world.wfocus }
        ! key-down k when k.code == 45
            |> std/store:stored { world.last_btn: 5, world.last_btn_f: world.frame }
            |> if (world.level == 1 and world.focus == 1)
                | then |> std/store:stored { world.level: world.prev_level, world.focus: world.prev_focus }
                | else |> std/store:stored { world.prev_level: world.level, world.prev_focus: world.focus }
                    |> std/store:stored { world.level: 1, world.focus: 1 }
        ! key-down k when k.code == 48
            |> std/store:stored { world.last_btn: 6, world.last_btn_f: world.frame }
            |> std/store:stored { world.hud: if (world.hud == 0) 1 else 0 }
        ! key-down k when k.code == 53
            |> libs/host:quit()
        ! close |> libs/host:quit()
    | done w2 |> libs/canvas:window.close(win: w2) |> std/io:print.ln("scion: closed")
| err e |> std/io:print.ln("metal init failed: {{ e:s }}")
