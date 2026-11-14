# Commission S-next — i915 GPU render-path pricing spike

Pinned from docs/surface-contract.md open question 5, 2026-11-14.
Investigation, not implementation. Runnable cold by a sub-agent.

## The ask

Price the two GPU paths on bare-metal i915 (T590, HD 620 / KBL-GT2)
honestly enough that Lars can choose between them:

- **Full pipeline**: render targets, samplers, EU shaders — the
  Mesa-scale honest path
- **Thin subset**: "Lantern-sufficient GPU" — whatever minimal command
  stream produces gradients, alpha blends, blurs, transforms, and
  textured quads at 1080p60 without a general shader compiler

## What exists to stand on

`koru/native/i915/` — kms.zig, gpublt.zig (BCS blitter), regs.zig.
The BCS engine already does 2D copies/fills on real hardware (the
canvas app composites through it today, cpu=0 verified on the wire).
The question is what the RCS/3D pipe or extended BCS surface buys.

## What the spike must produce

1. Command-stream inventory: which i915 engines/registers the thin
   subset actually needs (draw, blend, sampler state if any)
2. A minimal proof: ONE gradient or alpha-blended quad rendered via
   the candidate path on the T590, verified by KSNAP samples
3. Honest scope estimate for each path in sessions/weeks, with the
   unknowns named (shader compiler? register docs? command parser?)
4. The fallback question answered explicitly: if thin-subset can't do
   blur, what does Lantern's wash become?

## Constraints

- No Mesa, no Linux driver code — bare-metal register-level work
- Every claim needs a hardware oracle (KSNAP/perf wire), not prose
- The deliverable is a decision document, not code — unless the spike
  finds the thin path is small enough to just build
