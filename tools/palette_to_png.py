#!/usr/bin/env python3
"""art/palettes/*.hex -> assets/palettes/*.png (N x 1 strip for the palette-swap shader)."""
import pathlib
from PIL import Image

root = pathlib.Path(__file__).resolve().parent.parent
for hexfile in sorted((root / "art/palettes").glob("*.hex")):
    cols = [l.strip().lstrip("#") for l in hexfile.read_text().splitlines() if l.strip()]
    img = Image.new("RGB", (len(cols), 1))
    img.putdata([tuple(int(c[i:i + 2], 16) for i in (0, 2, 4)) for c in cols])
    out = root / "assets/palettes" / (hexfile.stem + ".png")
    img.save(out)
    print(out.relative_to(root), len(cols), "colors")
