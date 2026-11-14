# Commission — asset delivery on bare metal

Pinned from docs/surface-contract.md open question 3, 2026-11-14.
Runnable cold by a sub-agent.

## The ask

A mechanism for getting bytes (images, fonts, later arbitrary assets)
into a freestanding Koru-native program. No filesystem exists natively;
today the only delivery paths are compile-time embedding and the UDP
wire. This gates two entire primitive categories (image.*, real text).

## Step 0 — the decisive read

Survey what already exists before designing: `std/store` row capacity,
the `-Mprogram` link surface (what a program can legally declare),
`koru_wire`/wire_sink (runtime.zig), and how `build-m1-small.sh` bakes
programs into the image. The answer may already be half-built.

## Candidate shapes to price (not to pick blind)

- Compile-time embed: asset bytes as program constants — simplest,
  bloats image, fine for fonts/icons, wrong for user content
- Wire transfer: host pushes asset frames over the telemetry channel —
  needs a request/response protocol + buffer ownership story
- std/store backed: assets as store rows the scene reads — fits the
  custody model but needs a native store provider first
- Hybrid: embed what's known at build, wire what's not

## What it must answer

1. Who owns the bytes (custody — SCENE law: facts on the bridge)
2. Size ceiling per asset and per program
3. How the renderer references an asset (handle? path? row id?)
4. Whether delivery is synchronous-at-open or streamed

## Falsifier

If none of the four shapes survives contact with the custody model,
the commission reports which law it violates — that is a result, not a
failure.
