"""Read the main display once, or replay a local frame. No input events."""
import argparse
import statistics
import subprocess
import sys
import tempfile
from pathlib import Path
from time import perf_counter

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "6digit-vision"))
from eyes.ocria import text_records
from eyes.structure import induce_rows
from liteparse import models
from PIL import Image


def columns(records):
    # Look for a persistent empty gutter between two dense text columns.
    # Split only when no line would be cut in half.
    ordered = sorted(records, key=lambda item: item["bbox"][0])
    right = gap = split = 0
    for i, item in enumerate(ordered):
        left, _, end, _ = item["bbox"]
        if 5 <= i <= len(ordered) - 5 and left - right > max(10, gap):
            gap, split = left - right, i
        right = max(right, end)
    return [ordered[:split], ordered[split:]] if split else [ordered]


def read_frame(path, width):
    with Image.open(path) as image:
        w, h = image.size
        if width < w:
            image = image.convert("RGB").resize((width, round(h * width / w)),
                                                 Image.Resampling.BILINEAR)
            records = text_records(image)
        else:
            records = text_records(path)
    lines = []
    for group in columns(records):
        if not group:
            continue
        left = min(t["bbox"][0] for t in group)
        right = max(t["bbox"][2] for t in group)
        lines.append(f"\nHorizontal span {left/10:.0f}–{right/10:.0f}%")
        tolerance = statistics.median(t["bbox"][3]-t["bbox"][1] for t in group) * .4
        for row in induce_rows(group, row_tol=tolerance):
            text = "  |  ".join(("~" if t["score"] < .9 else "") + t["string"]
                                for t in row["items"])
            lines.append(f"{row['y']/10:4.1f}%  {text}")
    confident = sum(t["score"] >= .9 for t in records)
    return f"{w}×{h} → {min(w,width)}px, {confident}/{len(records)} scores ≥ 0.90", lines


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("image", nargs="?", type=Path)
    parser.add_argument("--width", type=int, default=1800)
    parser.add_argument("--repeat", type=int, default=1, help="reuse the same screenshot")
    args = parser.parse_args()
    if args.width < 1 or args.repeat < 1:
        parser.error("width and repeat must be positive")
    if not any(m.name == "ocria-nano" and m.complete for m in models.list()):
        sys.exit("Install the OCRia model in 6digit-vision first.")
    with tempfile.TemporaryDirectory() as folder:
        path = args.image
        if path is None:
            path = Path(folder) / "screen.png"
            start = perf_counter()
            subprocess.run(["/usr/sbin/screencapture", "-x", "-m", str(path)], check=True)
            print(f"Capture {(perf_counter()-start)*1000:.0f} ms")
        times = []
        for _ in range(args.repeat):
            start = perf_counter()
            summary, lines = read_frame(path, args.width)
            times.append((perf_counter()-start)*1000)
        print(summary, f"· first read {times[0]:.0f} ms")
        if len(times) > 1:
            print(f"Median of {len(times)-1} repeats {statistics.median(times[1:]):.0f} ms")
        print(*lines, sep="\n")


if __name__ == "__main__":
    main()
