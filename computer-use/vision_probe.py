"""Compare both eyes text layers on saved frames, without OS metadata."""
import json
import os
import sys
from math import hypot
from pathlib import Path
from time import perf_counter

os.environ.update(CACTUS_TELEMETRY="0", HF_HUB_OFFLINE="1")
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "6digit-vision"))
from eyes import mirage
from PIL import Image, ImageChops
from liteparse import models


def observe(path):
    start = perf_counter()
    record = mirage.describe(path)
    print(json.dumps(dict(frame=path.name, ms=round(1000*(perf_counter()-start)),
                          scene=record.get("reasoning"), events=record.get("events"),
                          ocria=[t["string"] for t in record["text"]],
                          mirage=[t["string"] for t in record.get("_mirage_text", [])]),
                     ensure_ascii=False))
    return record


def compare(pointed, clean):
    observe(pointed)
    record = observe(clean)
    a, b = [Image.open(p).convert("RGB") for p in (pointed, clean)]
    if a.size != b.size:
        raise ValueError("Frame sizes differ")
    box = ImageChops.difference(a, b).getbbox()
    if not box or box[2]-box[0] > 80 or box[3]-box[1] > 100:
        raise ValueError("No isolated cursor-sized change")
    # The top left of the change includes the arrow shadow. This is a
    # proximity estimate, not proof that a button would receive a click.
    x, y = box[:2]
    candidates = []
    for item in record.get("_mirage_text", []):
        if not item.get("bbox"):
            continue
        l, t, r, d = item["bbox"]
        cx, cy = (l+r)*a.width/2000, (t+d)*a.height/2000
        candidates.append((round(hypot(x-cx, y-cy), 1), item["string"]))
    print(json.dumps(dict(change_px=box, nearest_centers_px=sorted(candidates)[:3]),
                     ensure_ascii=False))


if __name__ == "__main__":
    if not any(m.name == "ocria-nano" and m.complete for m in models.list()):
        sys.exit("Cached OCRia weights required")
    paths = list(map(Path, sys.argv[1:]))
    if not paths or len(paths) % 2:
        sys.exit("Usage: vision_probe.py WITH_CURSOR.png WITHOUT_CURSOR.png [PAIR ...]")
    for pair in zip(paths[::2], paths[1::2]):
        compare(*pair)
