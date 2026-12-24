"""Identify an isolated light digit on a flat dark key from paired captures."""
import sys
from pathlib import Path
from time import perf_counter

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "6digit-vision"))
from eyes.ocria import text_records
from PIL import Image, ImageChops, ImageDraw, ImageOps


def identify(pointed, clean):
    diff = ImageChops.difference(pointed, clean)
    bounds = diff.getbbox()
    if not bounds:
        raise ValueError("No cursor difference")
    x, y, right, bottom = bounds
    if right-x > 80 or bottom-y > 100:
        raise ValueError("Too much changed to isolate an arrow")
    # Approximate a standard arrow tip by the top left of its shadow.
    gray = clean.convert("L")
    region = gray.copy()
    ImageDraw.floodfill(region, (x, y), 255, thresh=6)
    key = ImageChops.difference(region, gray).getbbox()
    if not key or not (30 <= key[2]-key[0] <= 180 and 30 <= key[3]-key[1] <= 180):
        raise ValueError("Could not isolate a key")
    ink = gray.crop(key).point(lambda v: 255 if v > 165 else 0)
    if not ink.getbbox():
        raise ValueError("No bright glyph")
    glyph = ImageOps.invert(ink.crop(ink.getbbox()))
    # OCRia's line detector skips single glyphs. Repeat the same pixels,
    # then require agreement across the entire recognized string.
    pitch = glyph.width + glyph.height // 2
    strip = Image.new("L", (5*pitch+40, glyph.height+60), 255)
    for i in range(5):
        strip.paste(glyph, (20+i*pitch, 30))
    results = text_records(strip)
    if len(results) != 1:
        raise ValueError("No unique OCR line")
    line = results[0]["string"].replace(" ", "")
    if len(line) != 5 or len(set(line)) != 1 or not line.isdigit():
        raise ValueError(f"Inconclusive read {line!r}")
    return dict(cursor=bounds, key=key, ocr=line, digit=line[0])


if __name__ == "__main__":
    start = perf_counter()
    result = identify(*(Image.open(path).convert("RGB") for path in sys.argv[1:]))
    print(result, round((perf_counter()-start)*1000), "ms")
