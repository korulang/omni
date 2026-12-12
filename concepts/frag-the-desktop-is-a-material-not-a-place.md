---
type: belief
id: frag-the-desktop-is-a-material-not-a-place
provenance: session
ts: 2026-12-12
---

The desktop is a material, not a place.

Proven 2026-12-12: ScreenCaptureKit → IOSurface → Metal texture inside
the oshun pipeline (`desktop.watch`/`draw.desktop`). The overlay lens
renders the REAL desktop beneath it — magnified, barrel-bent, frosted —
verified visually against live text (legible through the lens, bent;
sharp outside it), no recursion, ~8% of one core in a debug build with
the heaviest materials on, zero cost when unsummoned.

The inversion that matters: every post-desktop pitch replaces the layer
and asks the user to leave the world their muscle memory lives in. This
system samples that world instead. The layer down is always there; you
stop needing to go there for the majority of interaction that was never
about pixels. Omni is not a window you enter — it is a lens you look
through, summon-gated, cost-zero at rest.

The load-bearing consequence: presence and attention-direction are ONE
primitive. The same texture that frosts can dim everything except a
region, rim-light the window the agent just touched, magnify the line
that changed. An agent on this surface can POINT — no other assistant
surface can reach into the user's visual field and say "here"; they can
only talk about it. Lars's estimate: directing attention is ~50% of the
reason anyone dives down to the desktop at all, and it fell out of the
capture primitive for free.

Composes with `frag-operable-without-looking` rather than competing:
operation stays haptic/vocal; the lens is what verification-and-pleasure
IS when it becomes real. Beauty remains optional, so it is allowed to
be gorgeous.

Terminal corollary, named because it orientates taste: the terminal
becomes the assembly layer of HCI — always present, occasionally
necessary, mostly invisible, loved by vintage connoisseurs.

Portability note: the primitive is platform-shaped, not macOS-shaped.
ScreenCaptureKit is one backend; on Linux the same capture is PipeWire
plus a compositor you can read the source of — no TCC to fight. The
bet on an open-compositor world costs nothing because the abstraction
already sits at the texture boundary.
