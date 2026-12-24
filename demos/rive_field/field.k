// rive_field — OMNI's Rive leaf, in one frame.
//
// One std/store row is the truth. Four authored .riv artboards are views:
//   spotify_kids_demo.riv  Artboard CH    a state machine that runs itself
//   light_switch.riv       New Artboard   input On
//   lock_icon_demo.riv     Artboard       input isOpen
//   rocket.riv             New Artboard   inputs Hover / Press
// plus assets/pill.spec, a fromgraph artboard whose LevelVM numbers are
// written each tick with vm.setn (the view-model path of the leaf contract).
//
// The film is deterministic: 360 frames at 30 Hz, rendered offscreen at
// 1280x800 into out/frame_NNNN.bmp. No wall clock, no Rive runtime.
//
//   cd ~/src/omni/demos/rive_field
//   ~/src/koru/zig-out/bin/koruc build field.k -o /tmp/rive_field -O ReleaseFast
//   FIELD_FRAMES=90 /tmp/rive_field      # short test run
//   /tmp/rive_field                      # all 360 frames
//
// Each frame: the timeline writes world (the store), the store writes the
// leaves (input.fire / vm.setn), and the leaves are folded at tick i.
import libs/canvas
import libs/math
import kr/rive
import kr/probe
import std/store
import std/io
// ---- the one store -------------------------------------------------------
std/store:new(world) {
    lights: 0[i64], open: 0[i64], hover: 0[i64], press: 0[i64],
    focus: -1[i64], writer: 0[i64],
}
std/store:new(levels) {
    l0: 0.25[f64], l1: 0.25[f64], l2: 0.25[f64], l3: 0.25[f64], l4: 0.50[f64],
    hi: 0.90[f64], lo: 0.28[f64], hi2: 0.86[f64],
}
// Small helpers -------------------------------------------------------------
tor framepath { i: usize } -> string
proc framepath|zig {
    const std = @import("std");
    const alloc = koru_allocator();
    return std.fmt.allocPrint(alloc, "out/frame_{d:0>4}.bmp", .{i}) catch "";
}
tor stopat {} -> usize
proc stopat|zig {
    const std = @import("std");
    const s = std.posix.getenv("FIELD_FRAMES") orelse return 360;
    return std.fmt.parseInt(usize, s, 10) catch 360;
}
tor tickstr { i: usize } -> string
proc tickstr|zig {
    const std = @import("std");
    const alloc = koru_allocator();
    return std.fmt.allocPrint(alloc, "tick {d:0>3} / 360", .{i}) catch "";
}
tor bitstr { v: i64 } -> string
proc bitstr|zig {
    const std = @import("std");
    const alloc = koru_allocator();
    return std.fmt.allocPrint(alloc, "{d}", .{v}) catch "";
}
// text in the lantern accent hue; alpha carries hierarchy
tor txt { f: *libs/canvas:Frame<frame>, ax: f64, ay: f64, sz: f64, al: f64, s: string }
txt = libs/canvas:draw.text(f, x: ax, y: ay, size: sz, r: 0.91, g: 0.81, b: 0.63, a: al, text: s)
// the card: a pane one step above the field, with a champagne rim
tor pane { f: *libs/canvas:Frame<frame>, px: f64, py: f64, pw: f64, ph: f64, pr: f64 }
pane = libs/canvas:draw.roundrect(f, x: px, y: py, w: pw, h: ph, radius: pr, r: 0.063, g: 0.055, b: 0.043, a: 1.0)
    |> libs/canvas:draw.panel(f, x: px, y: py, w: pw, h: ph, radius: pr, r: 0.063, g: 0.055, b: 0.043, a: 0.0, bw: 1.0, br: 0.68, bg: 0.59, bb: 0.44, ba: 0.26)
// a card's focus rim: brighter when focus points at it
tor rim { f: *libs/canvas:Frame<frame>, px: f64, py: f64, pw: f64, ph: f64, pr: f64, focus: i64, me: i64 }
rim = libs/canvas:draw.panel(f, x: px, y: py, w: pw, h: ph, radius: pr, r: 0.063, g: 0.055, b: 0.043, a: 0.0, bw: 1.5, br: 0.91, bg: 0.81, bb: 0.63, ba: if (focus == me) 0.85 else 0.26)
// Main: five handles live for the whole film. -------------------------------
libs/canvas:offscreen.open(width: 1280, height: 800, scale: 1.0)
| surf s
  |> libs/canvas:offscreen.clear.color(s, r: 0.031, g: 0.027, b: 0.020)
  |> stopat(): nf
  |> kr/rive:open(path: "assets/spotify_kids_demo.riv")
  | loaded r_sp
    |> kr/rive:open(path: "assets/light_switch.riv")
    | loaded r_light
      |> kr/rive:open(path: "assets/lock_icon_demo.riv")
      | loaded r_lock
        |> kr/rive:open(path: "assets/rocket.riv")
        | loaded r_rock
          |> kr/rive:fromfile(path: "assets/pill.spec")
          | loaded r_pill
            |> kr/rive:vm.bind(r: r_pill, vm: 0, inst: 0)
            |> for(0..nf)
              ! each i
                // ---- the timeline writes the world -----------------------
                |> if (i == 24)
                    | then |> std/store:stored { world.lights: 1, world.focus: 0, world.writer: 1 }
                        |> kr/rive:input.fire(r: r_light, name: "On", val: 1, frame: 24)
                |> if (i == 66)
                    | then |> std/store:stored { world.open: 1, world.focus: 1, world.writer: 1 }
                        |> kr/rive:input.fire(r: r_lock, name: "isOpen", val: 1, frame: 66)
                |> if (i == 108)
                    | then |> std/store:stored { world.hover: 1, world.focus: 2, world.writer: 2 }
                        |> kr/rive:input.fire(r: r_rock, name: "Hover", val: 1, frame: 108)
                |> if (i == 126)
                    | then |> std/store:stored { world.press: 1, world.writer: 2 }
                        |> kr/rive:input.fire(r: r_rock, name: "Press", val: 1, frame: 126)
                |> if (i == 140)
                    | then |> std/store:stored { world.press: 0 }
                        |> kr/rive:input.fire(r: r_rock, name: "Press", val: 0, frame: 140)
                |> if (i == 158)
                    | then |> std/store:stored { world.hover: 0 }
                        |> kr/rive:input.fire(r: r_rock, name: "Hover", val: 0, frame: 158)
                |> if (i == 192)
                    | then |> std/store:stored { world.lights: 0, world.focus: 0, world.writer: 1 }
                        |> kr/rive:input.fire(r: r_light, name: "On", val: 0, frame: 192)
                |> if (i == 228)
                    | then |> std/store:stored { world.open: 0, world.focus: 1, world.writer: 1 }
                        |> kr/rive:input.fire(r: r_lock, name: "isOpen", val: 0, frame: 228)
                |> if (i == 258)
                    | then |> std/store:stored { world.lights: 1, world.focus: 0, world.writer: 2 }
                        |> kr/rive:input.fire(r: r_light, name: "On", val: 1, frame: 258)
                |> if (i == 288)
                    | then |> std/store:stored { world.open: 1, world.focus: 1, world.writer: 2 }
                        |> kr/rive:input.fire(r: r_lock, name: "isOpen", val: 1, frame: 288)
                |> if (i == 306)
                    | then |> std/store:stored { world.hover: 1, world.focus: 2, world.writer: 2 }
                        |> kr/rive:input.fire(r: r_rock, name: "Hover", val: 1, frame: 306)
                |> if (i == 318)
                    | then |> std/store:stored { world.press: 1, world.writer: 2 }
                        |> kr/rive:input.fire(r: r_rock, name: "Press", val: 1, frame: 318)
                |> if (i == 330)
                    | then |> std/store:stored { world.press: 0 }
                        |> kr/rive:input.fire(r: r_rock, name: "Press", val: 0, frame: 330)
                |> if (i == 344)
                    | then |> std/store:stored { world.hover: 0 }
                        |> kr/rive:input.fire(r: r_rock, name: "Hover", val: 0, frame: 344)
                |> if (i == 60)
                    | then |> kr/rive:input.fire(r: r_pill, name: "live", val: 1, frame: 60)
                // ---- the store writes the leaves ------------------------
                |> std/store:stored {
                    levels.l0: levels.l0 + ((if (world.lights == 1) levels.hi else levels.lo) - levels.l0) * 0.18,
                    levels.l1: levels.l1 + ((if (world.open == 1) levels.hi else levels.lo) - levels.l1) * 0.18,
                    levels.l2: levels.l2 + ((if (world.hover == 1) levels.hi2 else levels.lo) - levels.l2) * 0.18,
                    levels.l3: levels.l3 + ((if (world.press == 1) levels.hi else levels.lo) - levels.l3) * 0.18,
                }
                |> libs/math:sin(x: @as(f64, @floatFromInt(i)) * 0.06): sw
                |> std/store:stored { levels.l4: 0.50 + 0.24 * sw }
                |> kr/rive:vm.setn(r: r_pill, vm: 0, inst: 0, prop: 0, value: levels.l0)
                |> kr/rive:vm.setn(r: r_pill, vm: 0, inst: 0, prop: 1, value: levels.l1)
                |> kr/rive:vm.setn(r: r_pill, vm: 0, inst: 0, prop: 2, value: levels.l2)
                |> kr/rive:vm.setn(r: r_pill, vm: 0, inst: 0, prop: 3, value: levels.l3)
                |> kr/rive:vm.setn(r: r_pill, vm: 0, inst: 0, prop: 4, value: levels.l4)
                // ---- the frame ------------------------------------------
                |> tickstr(i): tickline
                |> bitstr(v: world.lights): vs_l
                |> bitstr(v: world.open): vs_o
                |> bitstr(v: world.hover): vs_h
                |> bitstr(v: world.press): vs_p
                |> libs/canvas:offscreen.frame(s)
                  ! frame f
                    // field: two barely-there pools of champagne light
                    |> libs/canvas:draw.gradient.radial(f, x: -160.0, y: 20.0, w: 800.0, h: 800.0, radius: 400.0, cx: 240.0, cy: 400.0, cr: 400.0, r0: 0.91, g0: 0.81, b0: 0.63, a0: 0.055, r1: 0.91, g1: 0.81, b1: 0.63, a1: 0.0)
                    |> libs/canvas:draw.gradient.radial(f, x: 720.0, y: -140.0, w: 700.0, h: 700.0, radius: 350.0, cx: 1100.0, cy: 120.0, cr: 350.0, r0: 0.91, g0: 0.81, b0: 0.63, a0: 0.045, r1: 0.91, g1: 0.81, b1: 0.63, a1: 0.0)
                    // header
                    |> txt(f, ax: 48.0, ay: 24.0, sz: 21.0, al: 0.98, s: "OMNI")
                    |> txt(f, ax: 128.0, ay: 33.0, sz: 11.5, al: 0.62, s: "RIVE FIELD")
                    |> txt(f, ax: 48.0, ay: 58.0, sz: 12.0, al: 0.56, s: "facts on the bridge · views in the leaf")
                    |> txt(f, ax: 1030.0, ay: 33.0, sz: 11.0, al: 0.54, s: tickline)
                    |> libs/canvas:draw.rect(f, x: 48.0, y: 86.0, w: 1184.0, h: 1.0, r: 0.91, g: 0.81, b: 0.63, a: 0.16)
                    // ---- hero: the resident leaf ------------------------
                    |> pane(f, px: 48.0, py: 104.0, pw: 420.0, ph: 636.0, pr: 26.0)
                    |> libs/canvas:draw.rect(f, x: 82.0, y: 104.0, w: 352.0, h: 1.0, r: 0.95, g: 0.89, b: 0.74, a: 0.36)
                    |> libs/canvas:draw.gradient.radial(f, x: 78.0, y: 118.0, w: 360.0, h: 400.0, radius: 180.0, cx: 258.0, cy: 300.0, cr: 190.0, r0: 0.91, g0: 0.81, b0: 0.63, a0: 0.075, r1: 0.91, g1: 0.81, b1: 0.63, a1: 0.0)
                    |> txt(f, ax: 78.0, ay: 126.0, sz: 10.5, al: 0.60, s: "RESIDENT")
                    |> txt(f, ax: 392.0, ay: 126.0, sz: 10.5, al: 0.38, s: "leaf 01")
                    |> libs/canvas:transform.push(f, a: 0.84, b: 0.0, c: 0.0, d: 0.84, e: 92.9, g: 125.3)
                    |> kr/rive:ops(r: r_sp, ab: 109, frame: @as(i64, @intCast(i)))
                      ! op o |> kr/probe:step(o, f)
                      | done _
                    |> libs/canvas:transform.pop(f)
                    |> txt(f, ax: 78.0, ay: 512.0, sz: 20.0, al: 0.93, s: "the resident leaf")
                    |> txt(f, ax: 78.0, ay: 546.0, sz: 11.5, al: 0.62, s: "a whole state machine, decoded and evaluated by ours")
                    |> txt(f, ax: 78.0, ay: 586.0, sz: 10.5, al: 0.50, s: "spotify_kids_demo.riv · Artboard CH · 369 × 781")
                    |> txt(f, ax: 78.0, ay: 606.0, sz: 10.5, al: 0.50, s: "no input driven · State Machine 1")
                    |> txt(f, ax: 78.0, ay: 694.0, sz: 10.5, al: 0.42, s: "the leaf is a view — the store is the fact")
                    // ---- the bridge record ------------------------------
                    |> pane(f, px: 492.0, py: 104.0, pw: 740.0, ph: 112.0, pr: 20.0)
                    |> txt(f, ax: 516.0, ay: 116.0, sz: 10.5, al: 0.60, s: "WORLD")
                    |> txt(f, ax: 950.0, ay: 116.0, sz: 10.5, al: 0.38, s: "std/store · one row")
                    |> txt(f, ax: 516.0, ay: 138.0, sz: 10.5, al: 0.50, s: "lights")
                    |> txt(f, ax: 690.0, ay: 138.0, sz: 10.5, al: 0.50, s: "open")
                    |> txt(f, ax: 864.0, ay: 138.0, sz: 10.5, al: 0.50, s: "hover")
                    |> txt(f, ax: 1038.0, ay: 138.0, sz: 10.5, al: 0.50, s: "press")
                    |> txt(f, ax: 516.0, ay: 154.0, sz: 19.0, al: if (world.lights == 1) 0.95 else 0.30, s: vs_l)
                    |> txt(f, ax: 690.0, ay: 154.0, sz: 19.0, al: if (world.open == 1) 0.95 else 0.30, s: vs_o)
                    |> txt(f, ax: 864.0, ay: 154.0, sz: 19.0, al: if (world.hover == 1) 0.95 else 0.30, s: vs_h)
                    |> txt(f, ax: 1038.0, ay: 154.0, sz: 19.0, al: if (world.press == 1) 0.95 else 0.30, s: vs_p)
                    |> if (world.writer == 1)
                        | then |> txt(f, ax: 516.0, ay: 190.0, sz: 10.0, al: 0.46, s: "writer · agent      the world writes the row · the leaf only reads it")
                    |> if (world.writer == 2)
                        | then |> txt(f, ax: 516.0, ay: 190.0, sz: 10.0, al: 0.46, s: "writer · remote     the world writes the row · the leaf only reads it")
                    |> if (world.writer == 0)
                        | then |> txt(f, ax: 516.0, ay: 190.0, sz: 10.0, al: 0.46, s: "writer · —          the world writes the row · the leaf only reads it")
                    // ---- three bound leaves -----------------------------
                    |> pane(f, px: 492.0, py: 228.0, pw: 232.0, ph: 398.0, pr: 22.0)
                    |> pane(f, px: 746.0, py: 228.0, pw: 232.0, ph: 398.0, pr: 22.0)
                    |> pane(f, px: 1000.0, py: 228.0, pw: 232.0, ph: 398.0, pr: 22.0)
                    |> rim(f, px: 492.0, py: 228.0, pw: 232.0, ph: 398.0, pr: 22.0, world.focus, me: 0)
                    |> rim(f, px: 746.0, py: 228.0, pw: 232.0, ph: 398.0, pr: 22.0, world.focus, me: 1)
                    |> rim(f, px: 1000.0, py: 228.0, pw: 232.0, ph: 398.0, pr: 22.0, world.focus, me: 2)
                    |> txt(f, ax: 512.0, ay: 242.0, sz: 11.0, al: 0.60, s: "LIGHTS")
                    |> txt(f, ax: 766.0, ay: 242.0, sz: 11.0, al: 0.60, s: "LOCK")
                    |> txt(f, ax: 1020.0, ay: 242.0, sz: 11.0, al: 0.60, s: "LAUNCH")
                    // clipped viewports: each artboard brings its own material
                    |> libs/canvas:draw.clip.push.round(f, x: 502.0, y: 268.0, w: 212.0, h: 212.0, radius: 18.0)
                    |> libs/canvas:transform.push(f, a: 0.46, b: 0.0, c: 0.0, d: 0.46, e: 502.0 + 106.0 - 281.5 * 0.46, g: 268.0 + 106.0 - 186.0 * 0.46)
                    |> kr/rive:ops(r: r_light, ab: 1, frame: @as(i64, @intCast(i)))
                      ! op o |> kr/probe:step(o, f)
                      | done _
                    |> libs/canvas:transform.pop(f)
                    |> libs/canvas:draw.roundrect(f, x: 502.0, y: 268.0, w: 212.0, h: 212.0, radius: 18.0, r: 0.031, g: 0.027, b: 0.020, a: 0.18)
                    |> libs/canvas:draw.clip.pop(f)
                    |> libs/canvas:draw.clip.push.round(f, x: 756.0, y: 268.0, w: 212.0, h: 212.0, radius: 18.0)
                    |> libs/canvas:transform.push(f, a: 1.30, b: 0.0, c: 0.0, d: 1.30, e: 756.0 + 106.0 - 249.5 * 1.30, g: 268.0 + 106.0 - 233.5 * 1.30)
                    |> kr/rive:ops(r: r_lock, ab: 1, frame: @as(i64, @intCast(i)))
                      ! op o |> kr/probe:step(o, f)
                      | done _
                    |> libs/canvas:transform.pop(f)
                    |> libs/canvas:draw.roundrect(f, x: 756.0, y: 268.0, w: 212.0, h: 212.0, radius: 18.0, r: 0.031, g: 0.027, b: 0.020, a: 0.18)
                    |> libs/canvas:draw.clip.pop(f)
                    |> libs/canvas:draw.clip.push.round(f, x: 1010.0, y: 268.0, w: 212.0, h: 212.0, radius: 18.0)
                    |> libs/canvas:transform.push(f, a: 1.25, b: 0.0, c: 0.0, d: 1.25, e: 1010.0 + 106.0 - 299.5 * 1.25, g: 268.0 + 106.0 - 302.5 * 1.25)
                    |> kr/rive:ops(r: r_rock, ab: 1, frame: @as(i64, @intCast(i)))
                      ! op o |> kr/probe:step(o, f)
                      | done _
                    |> libs/canvas:transform.pop(f)
                    |> libs/canvas:draw.roundrect(f, x: 1010.0, y: 268.0, w: 212.0, h: 212.0, radius: 18.0, r: 0.031, g: 0.027, b: 0.020, a: 0.18)
                    |> libs/canvas:draw.clip.pop(f)
                    // state, in the leaf's own words
                    |> if (world.lights == 1)
                        | then |> txt(f, ax: 512.0, ay: 492.0, sz: 22.0, al: 0.95, s: "ON")
                        | else |> txt(f, ax: 512.0, ay: 492.0, sz: 22.0, al: 0.35, s: "OFF")
                    |> txt(f, ax: 512.0, ay: 526.0, sz: 10.5, al: 0.50, s: "input On ← world.lights")
                    |> txt(f, ax: 512.0, ay: 552.0, sz: 10.0, al: 0.32, s: "light_switch.riv")
                    |> if (world.open == 1)
                        | then |> txt(f, ax: 766.0, ay: 492.0, sz: 22.0, al: 0.95, s: "OPEN")
                        | else |> txt(f, ax: 766.0, ay: 492.0, sz: 22.0, al: 0.35, s: "CLOSED")
                    |> txt(f, ax: 766.0, ay: 526.0, sz: 10.5, al: 0.50, s: "input isOpen ← world.open")
                    |> txt(f, ax: 766.0, ay: 552.0, sz: 10.0, al: 0.32, s: "lock_icon_demo.riv")
                    |> if (world.press == 1)
                        | then |> txt(f, ax: 1020.0, ay: 492.0, sz: 22.0, al: 0.95, s: "PRESS")
                        | else |> if (world.hover == 1)
                            | then |> txt(f, ax: 1020.0, ay: 492.0, sz: 22.0, al: 0.95, s: "HOVER")
                            | else |> txt(f, ax: 1020.0, ay: 492.0, sz: 22.0, al: 0.35, s: "READY")
                    |> txt(f, ax: 1020.0, ay: 526.0, sz: 10.5, al: 0.50, s: "inputs Hover, Press ← world")
                    |> txt(f, ax: 1020.0, ay: 552.0, sz: 10.0, al: 0.32, s: "rocket.riv")
                    // ---- view-model numbers: the same store as bars -----
                    |> libs/canvas:transform.push(f, a: 1.0, b: 0.0, c: 0.0, d: 1.0, e: 492.0, g: 634.0)
                    |> kr/rive:ops(r: r_pill, ab: 1, frame: @as(i64, @intCast(i)))
                      ! op o |> kr/probe:step(o, f)
                      | done _
                    |> libs/canvas:transform.pop(f)
                    |> txt(f, ax: 880.0, ay: 646.0, sz: 10.5, al: 0.55, s: "VIEW MODEL")
                    |> txt(f, ax: 880.0, ay: 668.0, sz: 17.0, al: 0.92, s: "same store, as numbers")
                    |> txt(f, ax: 880.0, ay: 700.0, sz: 10.5, al: 0.48, s: "vm.setn → LevelVM → five bar scaleY values")
                    |> txt(f, ax: 880.0, ay: 720.0, sz: 10.5, al: 0.34, s: "vm numbers live on the leaf · written by name each tick")
                    // footer
                    |> txt(f, ax: 48.0, ay: 762.0, sz: 10.0, al: 0.35, s: "OMNI · demos/rive_field/field.k · one std/store row · four authored .riv leaves · one fromgraph spec")
                    |> txt(f, ax: 980.0, ay: 762.0, sz: 10.0, al: 0.35, s: "1280 × 800 · 30 Hz · deterministic")
                  | done _
                |> libs/canvas:offscreen.wait(s): _
                |> framepath(i): pp
                |> libs/canvas:offscreen.snap(s, path: pp)
            |> kr/rive:free(r: r_pill)
            |> kr/rive:free(r: r_rock)
            |> kr/rive:free(r: r_lock)
            |> kr/rive:free(r: r_light)
            |> kr/rive:free(r: r_sp)
            |> libs/canvas:offscreen.close(s)
          | failed e |> std/io:print.ln("pill.spec failed: {{ e:s }}")
        | failed e |> std/io:print.ln("rocket.riv failed: {{ e:s }}")
      | failed e |> std/io:print.ln("lock_icon_demo.riv failed: {{ e:s }}")
    | failed e |> std/io:print.ln("light_switch.riv failed: {{ e:s }}")
  | failed e |> std/io:print.ln("spotify_kids_demo.riv failed: {{ e:s }}")
| err e |> std/io:print.ln("offscreen failed: {{ e:s }}")
