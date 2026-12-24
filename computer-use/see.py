"""Keep OCRia warm. Each request contains one PNG in memory."""
import base64
import io
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "6digit-vision"))
from eyes.ocria import text_records
from PIL import Image
from liteparse import models

if not any(m.name == "ocria-nano" and m.complete for m in models.list()):
    sys.exit("Install OCRia in 6digit-vision first with lit models pull ocria-nano")

for line in sys.stdin:
    with Image.open(io.BytesIO(base64.b64decode(line))) as frame:
        print(json.dumps(text_records(frame)), flush=True)
