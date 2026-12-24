#!/usr/bin/env python3
"""Check the captured frames: a world write moves exactly the leaf it binds.

Measured, not asserted: per-tile mean absolute pixel difference between two
frames. Each write should change its own leaf and leave the other leaves alone.
Run from demos/rive_field after field.k has produced out/frame_*.bmp:

    python3 verify.py
"""
from pathlib import Path
import sys

import numpy as np
from PIL import Image

OUT = Path(__file__).parent / 'out'
TILES = {
    'lights': (502, 268, 714, 480),
    'lock': (756, 268, 968, 480),
    'rocket': (1010, 268, 1222, 480),
    'bars': (500, 640, 840, 730),
}


def frame(i):
    return np.asarray(Image.open(OUT / f'frame_{i:04}.bmp').convert('RGB'), dtype=np.int32)


def diff(a, b, name):
    x0, y0, x1, y1 = TILES[name]
    return float(np.abs(frame(a)[y0:y1, x0:x1] - frame(b)[y0:y1, x0:x1]).mean())


def main():
    checks = [
        # (label, before, after, the one leaf that must move, the leaves that must not)
        ('agent writes lights = 1', 20, 40, 'lights', ('lock', 'rocket')),
        ('agent writes open = 1', 60, 80, 'lock', ('lights', 'rocket')),
        ('remote hovers launch', 100, 130, 'rocket', ('lights', 'lock')),
        ('agent writes lights = 0', 180, 200, 'lights', ('lock', 'rocket')),
        ('agent writes open = 0', 220, 240, 'lock', ('lights', 'rocket')),
        ('remote presses launch', 126, 140, 'rocket', ('lights', 'lock')),
        ('view-model bars follow the store', 20, 40, 'bars', ()),
    ]
    ok = True
    for label, a, b, moved, still in checks:
        d = diff(a, b, moved)
        good = d > 0.05
        ok = ok and good
        print(f'{"PASS" if good else "FAIL"}  {label:38s}  {moved:6s} diff={d:8.3f}')
        for s in still:
            ds = diff(a, b, s)
            g = ds < 0.01
            ok = ok and g
            print(f'{"PASS" if g else "FAIL"}    independent: {s:6s} ~unchanged  diff={ds:8.3f}')
    # the resident leaf is a free-running state machine: it should move with no inputs.
    whole0 = float(np.abs(frame(0) - frame(30)).mean())
    print(f'{"PASS" if whole0 > 0.1 else "FAIL"}  resident state machine runs with zero inputs   whole-frame diff={whole0:.3f}')
    ok = ok and whole0 > 0.1
    print(f'\n{sum(1 for _ in checks)} checks, verdict: {"PASS" if ok else "FAIL"}')
    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main())
