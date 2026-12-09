#!/usr/bin/env python3
"""audit.py — measure a lantern render instead of squinting at it.

Reads a raw RGB24 dump (ffmpeg -pix_fmt rgb24), reports the things a human
would otherwise have to point at one by one: misalignment, contrast,
banding steps, overflow, z-order collisions.

  ffmpeg -i lantern.png -f rawvideo -pix_fmt rgb24 lantern.raw
  python3 audit.py lantern.raw 2400 1520
"""
import sys

W, H = int(sys.argv[2]), int(sys.argv[3])
buf = open(sys.argv[1], 'rb').read()
assert len(buf) == W * H * 3, f"got {len(buf)} for {W}x{H}"

def px(x, y):
    i = (y * W + x) * 3
    return buf[i], buf[i+1], buf[i+2]

def lum(x, y):
    r, g, b = px(x, y)
    return (0.2126*r + 0.7152*g + 0.0722*b) / 255.0

def srgb(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

def rel_lum(x, y):
    r, g, b = px(x, y)
    return 0.2126*srgb(r) + 0.7152*srgb(g) + 0.0722*srgb(b)

def contrast(a, b):
    la, lb = max(a, b), min(a, b)
    return (la + 0.05) / (lb + 0.05)

# source coords are 2x the Koru coords
S = 2
def s2(v): return int(round(v * S))

def left_edge(y0, y1, thresh):
    """leftmost x of a pixel brighter than thresh in a band"""
    best = None
    for y in range(y0, y1):
        for x in range(s2(360), s2(560)):
            if lum(x, y) > thresh:
                if best is None or x < best:
                    best = x
                break
    return best

def text_bbox(x0, y0, x1, y1, thresh):
    xs, ys = [], []
    for y in range(y0, y1):
        for x in range(x0, x1):
            if lum(x, y) > thresh:
                xs.append(x); ys.append(y)
    if not xs:
        return None
    return min(xs), min(ys), max(xs), max(ys)

print("== alignment (source px; all should share one left edge) ==")
bands = {
    "label":    (s2(150), s2(170), 0.30),
    "hero":     (s2(196), s2(270), 0.50),
    "caption":  (s2(280), s2(298), 0.28),
    "footnote": (s2(586), s2(602), 0.25),
}
edges = {}
for name, (y0, y1, t) in bands.items():
    e = left_edge(y0, y1, t)
    edges[name] = e
    print(f"  {name:9s} left edge = {e/S:7.1f} src px" if e else f"  {name:9s} NOT FOUND")
vals = [v for v in edges.values() if v is not None]
if vals:
    spread = (max(vals) - min(vals)) / S
    verdict = "OK" if spread <= 1.0 else ("optical (glyph bearing)" if spread <= 2.5 else "MISALIGNED")
    print(f"  -> spread {spread:.1f}px {verdict}")

print("\n== contrast (WCAG, vs pane; ink = p95 of band, pane = p5 of empty) ==")
def band_stat(x0, y0, x1, y1, pct):
    vals = sorted(rel_lum(x, y) for y in range(y0, y1, 2) for x in range(x0, x1, 2))
    return vals[int(len(vals) * pct)]
pane = band_stat(s2(400), s2(320), s2(700), s2(360), 0.05)
for name, (x0, y0, x1, y1) in {
    "label ink":    (s2(384), s2(150), s2(470), s2(170)),
    "caption ink":  (s2(384), s2(280), s2(700), s2(298)),
    "footnote ink": (s2(384), s2(586), s2(700), s2(602)),
    "hero ink":     (s2(384), s2(196), s2(720), s2(272)),
}.items():
    c = contrast(band_stat(x0, y0, x1, y1, 0.95), pane)
    verdict = "SKIMPY" if c < 3.0 else ("ok" if c < 7 else "strong")
    print(f"  {name:13s} {c:5.2f}:1  {verdict}")

print("\n== banding: vertical profile through the bloom (x = sun centre) ==")
x = s2(600)
prof = [(y, lum(x, y)) for y in range(s2(300), s2(470))]
deltas = []
for i in range(1, len(prof) - 1):
    d2 = abs(prof[i+1][1] - 2*prof[i][1] + prof[i-1][1])
    deltas.append((d2, prof[i][0]))
deltas.sort(reverse=True)
big = [d for d in deltas if d[0] > 0.0008]
print(f"  steps > 0.0008 luminance jump: {len(big)}")
for d, y in big[:6]:
    print(f"    y={y/S:6.1f} src  d2={d:.5f}")

print("\n== z-order: horizon line vs water band ==")
xl = s2(420)
print(f"  lum at y=469 {lum(xl, s2(469)):.4f} | y=470 {lum(xl, s2(470)):.4f} | y=471 {lum(xl, s2(471)):.4f} | y=474 {lum(xl, s2(474)):.4f}")

print("\n== chip: text inside pill? ==")
bb = text_bbox(s2(704), s2(145), s2(816), s2(170), 0.45)
if bb:
    x0, y0, x1, y1 = [v/S for v in bb]
    inside = x0 >= 704 and x1 <= 816 and y0 >= 145 and y1 <= 170
    print(f"  chip text bbox = ({x0:.1f},{y0:.1f})-({x1:.1f},{y1:.1f}) src  {'inside' if inside else 'OVERFLOW'}")
    print(f"  padding: left {x0-704:.1f}px  right {816-x1:.1f}px  top {y0-145:.1f}  bottom {170-y1:.1f}")

print("\n== presence: is the sun actually there? ==")
best = (0.0, 0, 0)
for y in range(s2(380), s2(500), 2):
    for x in range(s2(540), s2(660), 2):
        l = lum(x, y)
        if l > best[0]:
            best = (l, x, y)
ok = best[0] > 0.80
print(f"  brightest pixel in sun region: {best[0]:.3f} at ({best[1]/S:.0f},{best[2]/S:.0f}) src  {'PRESENT' if ok else 'MISSING'}")

print("\n== horizontal seams across the card (rows where many columns jump) ==")
seams = []
for y in range(s2(300), s2(620)):
    n = 0
    for x in range(s2(360), s2(840), 2):
        if abs(lum(x, y) - lum(x, y-2)) > 0.004:
            n += 1
    if n > 30:
        seams.append((n, y / S))
# intended edges, declared by the design: the horizon and the reflection
# streaks are hard edges on purpose. Everything else is a defect.
def intended(y):
    if abs(y - 470.0) <= 1.5:
        return "horizon (intended)"
    rel = (y - 476.0) % 8.0
    if 476.0 <= y <= 548.0 and (rel <= 3.5):
        return "reflection streak (intended)"
    return None
seams.sort(reverse=True)
unexplained = 0
for n, y in seams[:8]:
    why = intended(y)
    if why:
        print(f"  y={y:6.1f} src  columns: {n:4d}  {why}")
    else:
        unexplained += 1
        print(f"  y={y:6.1f} src  columns: {n:4d}  UNEXPLAINED")
print(f"  -> {unexplained} unexplained seam(s)")

print("\n== card inset consistency (bright rim pixels per edge) ==")
for name, (x0, y0, x1, y1) in {
    "top highlight": (s2(392), s2(110), s2(808), s2(112)),
}.items():
    print(f"  {name}: x {x0/S:.0f}..{x1/S:.0f}  margins L {(x0-s2(350))/S:.0f}px R {(s2(850)-x1)/S:.0f}px")
