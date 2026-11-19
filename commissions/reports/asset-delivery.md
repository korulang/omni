# Asset delivery on bare-metal Koru OS — decision

Commission: `commissions/asset-delivery.md`. Surveyed 2026-11-14 against
`/Users/larsde/src/koru` (koru_std + src), `/Users/larsde/src/koru-os-m1`
(koru/native, koru/{ext2,silo,nid,spawn,surface,fb}, scripts, session
m1-dumb-kms), `/Users/larsde/src/oshun/canvas`. Every "exists" claim below
carries file:line; anything not read this session is marked `unmeasured`.

## Verdict

**Compile-time embed is the only shape that survives contact with the
target.** The wire has no receive path at all (TX-only by construction),
no storage driver runs on the T590 (the ext2 lift's only native binding is
virtio-blk, a QEMU paravirtual device), and `std/store` is a compile-time
data-structure transform, not a byte source. Embedding is also the
custody-correct answer for what is actually gated: fonts and renderer
icons are *vocabulary* — build-time, immutable, owned by the program —
not *facts*. User content ("later arbitrary assets") is facts and will
need a second leg; that leg does not exist on this hardware today and
this document names it as the open gap rather than designing it.

## What already exists (the decisive read)

### The program link surface (`-Mprogram`)

A freestanding program is a Zig module (`output_emitted.zig`) linked into
the kernel image beside `boot.zig`; `boot.zig`'s `kmain` calls
`prog.main()` then `user.run()` (`koru/native/boot.zig:452-454`). The
module list is fixed in `scripts/build-native.sh:38-56` and
`session/m1-dumb-kms/work/build-m1-small.sh:41-60` — `program`,
`runtime`, `virtio`, `aspace`, `user`, `pmm`, `kbd`, `pci`, `mmio`,
`virtiopci`, `mouse`, `comp`, `acpi`, `smp`, `ioapic`, `net`, `e1000e`,
`buildver`. There is **no assets/rodata section mechanism**: nothing in
the link surface carries file bytes. A program reaches kernel services
only through exported symbols it declares as `extern fn` — e.g. the
canvas part's `koruos_surface_*`, `koru_tick`, `koru_kbd_poll`,
`koru_pointer_state`, `koru_wire`, `koru_glyph8`
(`oshun/canvas/index.koru-native.kz:56-68`).

### The wire is TX-only — there is no inbound channel

`koru/native/net.zig:6` states it plainly: "UDP is stateless
fire-and-forget … no handshake, no retransmit, **no RX path**";
`e1000e.zig:11` — "no RX ring, no interrupts." All sends are
`udpSendTo`/`udpSendBc` broadcasts or fixed unicast
(`net.zig:166-182`), payloads capped at 400 bytes (`net.zig:114`).
`runtime.wire_sink` (`runtime.zig:66`) and `koru_wire`
(`runtime.zig:84-86`) are one-way mirrors *program → host*; `net.mirror`
(`net.zig:263-266`) is the UDP broadcast sink. There is no host→program
byte channel of any kind: program input arrives only as kbd scancodes and
pointer state (`index.koru-native.kz:184-223`), and `prog_pump`
(`runtime.zig:74-78`) is a program-registered callback the shell invokes —
the direction is still program-side. "Wire transfer" for assets would
require building an RX ring, an interrupt or poll path, an IP/UDP receive
stack, and a request/response protocol — none of which exists. Priced:
not hard, *absent*.

### A filesystem lift exists — but only over a QEMU paravirt disk

`koru/ext2/index.kz` is a real ext2 driver as a Koru lift (rev-1 ext2,
1 KiB blocks, path walk `lookupPath`/`dirFind` at `index.kz:206-240`,
indirect blocks to ~66 MiB per the header at `index.kz:10`). Its
`~std/realize:row` declares a `koru-native` bind via
`native-runtime` (`index.kz:34`), served by `koru/native/virtio.zig` —
"legacy virtio-blk (transitional PCI, I/O-port interface)" providing the
`uk_blkdev_*` externs (`virtio.zig:1-5,256-458`), force-emitted into every
image by `boot.zig:58-67`. Koru programs call it directly:
`koruos/ext2:mount(id: 0)` then `exec`/`create`/`verify`
(`koru/native/tests/boot_shell.k`, `koru/ext2/tests/boot_ext2.k`).
Children spawned via `koru_spawn_elf` can be "ext2-loaded for the disk
case, embedded for the no-disk case" (`user.zig:1706-1713`;
`ChildFsOps` view at `user.zig:953-993`).

The catch: virtio-blk is a QEMU device. The T590 target boots the El
Torito ISO (`scripts/build-iso.sh` → GRUB multiboot2; `work/build-iso.sh`
→ `isotree/boot/koru.elf` into `grub-mkrescue`). No AHCI/NVMe/USB-storage
driver exists in `koru/native/` (checked: `ls koru/native` — pci, mmio,
virtiopci, virtio, e1000e, xhci, i915, fb, surf, comp, net, kbd, mouse —
no storage stack besides virtio-blk). `build-disk.sh` does produce an
MBR+ext2 install disk, but through WSL/`grub-install` for the
`-drive if=ide` QEMU path — again paravirt-adjacent, and unverified
against the T590 boot. So: **the filesystem exists as code; it does not
exist on the target.** Whether `ext2:mount` has ever succeeded on
koru-native hardware is `unmeasured` — no session evidence found.

### std/store is a compile-time transform, not a service

`std/store:new` is a `[keyword|comptime|transform]` tor that synthesizes
SoA columns, handle tables, and accessors into the program's own emitted
code (`koru_std/store.new.kz:8-16,17-27`); `store:watch` transplants
bodies to write sites (`store.watch.kz:4-12`, the 690_006 purity check).
Rows live in the program's `__koru_bare` heap — the 3.75 MiB bump
allocator (`runtime.zig:169` `HEAP_SIZE = 4MiB - 256KiB`; `free` is a
no-op, `runtime.zig:193-195`). A store can *hold* asset bytes once they
exist, and its watch semantics fit custody — but it supplies no byte
source. "Store-backed assets" reduces to "embed, then copy into rows" —
pure overhead for delivery.

### Compile-time embed is already expressible — two routes

1. **Host zig bodies (`.kz`)**: `~proc f|zig { ... }` bodies are spliced
   verbatim into `output_emitted.zig`, which koruc writes *next to the
   source* (`build-m1-small.sh:4-5`). A body can declare
   `const font_ttf = @embedFile("assets/x.ttf");` or a `[N]u8` literal —
   plain Zig, no compiler work. Precedent: `koru_std/gpu.kz:212` already
   generates `@embedFile("shaders/{s}.spv")` wrappers. Whether
   `@embedFile`'s relative path resolves correctly through the
   emit-next-to-source layout on the koru-native link is `unmeasured`
   (no `.kz` in the tree calls it directly; only generated text does).
2. **`EmbedFile` tor field type**: the AST carries `is_embed_file`
   (`src/ast.zig:1548`, parser `src/parser.zig:11910-11911`), the Input
   struct spells it `[]const u8` (`src/visitor_emitter.zig:2590-2591`),
   and call-site arg typing knows the field kind
   (`src/emitter_helpers.zig:3175-3176`). But I found **no call-site
   machinery that turns a path argument into embedded bytes** — no
   `@embedFile` emission in the zig emitter. The field type is
   half-built: declared, typed, not delivered. (`File`/`is_file` =
   "compile-time file read, not embedded", `ast.zig:1547` — same status.)

### How the canvas receives parameters today

It doesn't — at runtime. `native_smoke.k` passes literals
(`width: 320, height: 200`); `prog.main()` takes no arguments; the only
runtime inputs are kbd/pointer polls. `image.load`/`font.load` are
**undeclared** on koru-native — the header lists them under UNDECLARED
and promises "a loud unknown-tor at compile time"
(`index.koru-native.kz:30-34`). Text today is the kernel's baked
128×8 bitmap face via `koru_glyph8` (`text.zig:13-18`) — itself a
compile-time embed precedent, hardcoded in Zig.

### The macOS contract the native part must match

`image.load { win, path: string } | img i64 | err string`
(`index.macos.kz:2798`) — path-keyed dedup, NSImage→CGImage→CGBitmapContext
decode to BGRA-premultiplied, packed into a per-window image atlas,
returns a 1-based opaque handle; `image.free/width/height` and
`draw.image/imagetint/imagecover` all take that `i64` handle
(`index.macos.kz:2861-2985`). `font.load { win, path: string } | font i64`
(`index.macos.kz:2995`) via `CGDataProviderCreateWithFilename` +
`CGFontCreateWithDataProvider` (`:105,3002-3006`). Consumers pass real
filesystem paths (`tests/commander.k:82,85`, `avatar_probe.k:22,25`).
Part gating is `~[build == macos]part` / `~[build == koru-native]part`
(`index.kz:16-17`) — signatures identical by contract.

## The four shapes, priced

### 1. Compile-time embed — SURVIVES

Bytes become read-only program data at build time. Two packagings, same
mechanism: (a) literals/`@embedFile` inside `.kz` host bodies → ELF
`.rodata`, works on every boot path (QEMU `-kernel`/PVH and GRUB/ISO
alike, since `pmm.init` accepts both info formats — `boot.zig:11-15`);
(b) GRUB multiboot2 module tags → ISO-carried files the kernel reads
from mb2 tags — only on the GRUB path, deferred until asset volume makes
ELF size hurt. Route (a) is the recommendation; (b) is the same custody
story with a different loader seam, not a second mechanism.

Custody: clean. The bytes are part of the program artifact — immutable,
program-owned, no runtime authority, nothing to discharge. Under SCENE
law 5 (derived, never authored) and law 3 (facts on the bridge), embed is
correct *for vocabulary*: a font or icon set is part of the toolset the
scene was built with, not a fact that arrives at runtime.

### 2. Wire transfer — DEAD (infrastructure absent, not merely hard)

No RX ring (`e1000e.zig:11`), no RX path (`net.zig:6`), 400-byte marker
cap (`net.zig:114`), fire-and-forget semantics both directions. Even with
RX built, this is a telemetry channel being asked to be a bulk data
plane; request/response over UDP broadcast with no ARP resolution
(`net.zig:8-13`) is a protocol design project on top of a driver project.
Rejected on cost, and it would make asset delivery depend on link state —
a renderer primitive gated on Wi-Fi is a bad law.

### 3. std/store backed — WRONG LAYER

Store rows are program-local SoA columns synthesized at compile time
(`store.new.kz`); they have no persistence and no byte source. Using store
for delivery means embed-then-copy — the delivery question is unchanged
and now pays row overhead plus the 3.75 MiB heap ceiling
(`runtime.zig:169`). Where store *does* belong: the scene-side table of
asset *references* (handle, nid, last_used) once assets are facts — that
is the S6 store↔kernel commission's territory, not this one.

### 4. Hybrid — the honest version of embed+disk

"Embed what's known at build, wire what's not" — the wire leg doesn't
exist (shape 2). "Embed + ext2 volume" — the ext2 leg doesn't run on the
target (virtio-blk is QEMU-only; no AHCI/NVMe/USB-storage driver in
`koru/native/`). The hybrid's second leg is vapor on the T590 today.
What survives of hybrid is a *temporal* split, not a mechanism split:
embed now for the gated categories; when a real storage driver or wire-RX
lands (separate commission), user content gets its own delivery leg.
Naming that gap is the deliverable, not papering it.

## The decision

**Mechanism: compile-time embed.** Asset bytes ship inside the program
image as read-only data, resolved by logical name at build time. The
renderer contract keeps the macOS shape verbatim — `image.load { win,
path }` / `font.load { win, path }` returning opaque `i64` handles —
with `path` reinterpreted per platform: a filesystem path on macOS, an
asset-manifest key on koru-native. No new kernel exports are required for
the first cut: a `.kz` part in the canvas native build (or a small
`koruos/asset` lift wrapping the embedded table) resolves name → bytes →
decoded handle, exactly where `index.koru-native.kz` currently declares
the verbs undeclared (`:30-34`).

### The five required answers

1. **Who owns the bytes.** The program artifact. They are constants —
   immutable, co-versioned with the code that draws them, owned by
   whoever built the image. No runtime custody, no bridge row, no
   discharge obligation: vocabulary, not facts. (When user content
   arrives, it arrives as facts through whatever delivery leg exists
   then — embed is not asked to carry it.)
2. **Size ceiling.** Per-asset: whatever fits the image budget. The hard
   bound is the real-hardware `_end` cliff — boot crashes when `_end`
   crosses ~0x6C9918 (`runtime.zig:170-173`), i.e. roughly 7 MiB total
   image+data. Practical budget: low single-digit MB of assets per
   program — enough for subsetted fonts (a Latin-subset TTF runs
   ~50-200 KB) and icons/backgrounds, not for photo libraries. Per
   *decoded* asset the bound is tighter: the program heap is a 3.75 MiB
   bump with no `free` (`runtime.zig:169,193`), so decoded RGBA buffers
   and any font atlas must live in static pools or pmm-backed memory —
   the same pattern the window pool already uses
   (`index.koru-native.kz:243-248`) and surfaces use via
   `koruos_surface_map` phys pointers (`:284-301`). Recommend: cap
   embedded assets ~2 MiB/program at v1, cap decoded residency ~2 MiB,
   refuse loudly past either.
3. **How the renderer references an asset.** Opaque `i64` handle —
   already the contract (`image.load` returns it, `draw.image` consumes
   it, `image.free` releases it; `index.macos.kz:2798-2920`). The name
   exists only at load. (nid object identity is the right *later* answer
   if assets become bridge facts — `koruos_nid_obj_pin` already mints
   durable identity, `runtime.zig:287-318` — but handles are per-process
   and per-window-atlas anyway; identity adds nothing at this layer.)
4. **Delivery timing.** Synchronous-at-open. `image.load`/`font.load`
   block until decoded and return the handle or `err` — identical on
   both platforms (macOS decodes inside the tor today,
   `index.macos.kz:2800-2855`). No streaming: at embed sizes there is
   nothing to stream, and the pump model tolerates a one-time decode.
5. **macOS parity.** Signature-identical already; the delta is path
   semantics. macOS resolves `path` against the host filesystem
   (later: bundle resources — `unmeasured` whether any bundle step
   exists); native resolves it against the embedded asset table. A
   consumer spelling `image.load(path: "assets/raft-bg.png")` works on
   both if the build stages that file into the macOS run context — which
   the scene's asset manifest (e.g. `visual-identity.json`'s background
   field, SCENE.md:76-78) already enumerates. Optional follow-up, not a
   blocker: teach the macOS loader to try a resource/asset root so bare
   relative names resolve there too.

### Implementation routes (priced, not chosen blindly)

- **Route A — `.kz` host body + `@embedFile`/byte literal.** Zero
  compiler work; works inside the existing `-Mprogram` link. Risk:
  `@embedFile` path resolution through the emit-next-to-source layout is
  `unmeasured` on this build shape; a first spike should compile a
  trivial `.kz` that embeds a file and links `--build=koru-native`
  before committing. Byte-array literals in host zig are the
  zero-risk fallback spelling.
- **Route B — finish `EmbedFile` call-site support.** The AST/parser/
  Input-struct lanes exist (`ast.zig:1548`, `parser.zig:11910`,
  `visitor_emitter.zig:2590`) but no emitter turns a path argument into
  `@embedFile`. This is the *language-clean* surface — `image.load(path:
  EmbedFile)` could spell asset loading natively — but it is `src/`
  compiler work and buys ergonomics, not capability. Route A first;
  Route B when a second consumer wants it.
- **Route C — GRUB mb2 modules.** Same mechanism, ISO packaging. Only
  when assets outgrow ELF-comfort; requires the kernel to claim module
  memory before pmm hands it out (mb2 spec obligation — `unmeasured`
  whether `pmm.init` already preserves it).

## Falsifier check

The commission's falsifier: if no shape survives the custody model, name
the violated law. Embed survives — it violates none. The laws it must
respect, stated so the next reader doesn't re-derive them: law 3 (facts
on the bridge — embed carries vocabulary only; user content is facts and
waits for a real delivery leg), law 5 (derived, never authored — asset
bytes are real bytes from the build context, never fabricated), and the
no-fallbacks rule (a missing asset is a loud `err` from `image.load`,
never a placeholder — matching the macOS tor's two-arm shape).

## Biggest unknown left open

**Whether a real storage path exists or is planned for the T590.** The
ext2 lift + virtio-blk + spawn-fs-view chain is real code bound on
`koru-native`, but virtio-blk is a QEMU paravirt device and no AHCI/NVMe/
USB-storage driver exists in `koru/native/`. If the T590 boot ever gains
a virtio-blk drive (or a real storage driver lands), "embed + mounted
volume" becomes the hybrid and user content stops waiting. Until then,
embed's ~2-7 MiB ceiling IS the platform's asset ceiling — and the
honest consequence is that Omni-on-native ships a bounded asset set per
image, rebuilt per scene, exactly like every other bare-metal artifact.
Secondary unknowns: `@embedFile` path resolution through the koru emit
pipeline (`unmeasured`), and whether mb2 module memory survives `pmm.init`
(`unmeasured`).
