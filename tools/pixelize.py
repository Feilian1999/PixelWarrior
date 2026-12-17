#!/usr/bin/env python3
"""Turn an AI-generated "pixel art" image into a clean, palette-locked sprite.

Pipeline:
  1. remove background (existing alpha, or a flat color sampled from the corners)
  2. snap every pixel to the nearest palette color (perceptual Lab distance)
  3. detect the logical pixel grid and downsample with a per-block majority vote
  4. crop to content and place on the target canvas (centered, feet at bottom)
  5. validate: canvas size, <= palette colors, colors all in palette, binary alpha

Usage:
  tools/.venv/bin/python tools/pixelize.py IN.png --palette art/palettes/red_anger.hex \
      --canvas 32x32 --out OUT.png [--grid auto|N] [--bg auto|none|RRGGBB] \
      [--pad-bottom 1] [--index-out OUT_index.png]

--index-out writes a grayscale map (gray = palette index * 17) for the palette-swap shader.
Exit code 1 if validation fails.
"""
import argparse
import sys
from collections import Counter

import numpy as np
from PIL import Image


def load_palette(path):
    cols = []
    with open(path) as f:
        for line in f:
            line = line.strip().lstrip("#")
            if not line or line.startswith(";"):
                continue
            cols.append(tuple(int(line[i:i + 2], 16) for i in (0, 2, 4)))
    if not 1 <= len(cols) <= 256:
        sys.exit(f"palette {path}: expected 1..256 colors, got {len(cols)}")
    return np.array(cols, dtype=np.uint8)


def rgb_to_lab(rgb):
    c = rgb.astype(np.float64) / 255.0
    c = np.where(c > 0.04045, ((c + 0.055) / 1.055) ** 2.4, c / 12.92)
    m = np.array([[0.4124, 0.3576, 0.1805],
                  [0.2126, 0.7152, 0.0722],
                  [0.0193, 0.1192, 0.9505]])
    xyz = c @ m.T / np.array([0.95047, 1.0, 1.08883])
    f = np.where(xyz > 0.008856, np.cbrt(xyz), 7.787 * xyz + 16 / 116)
    return np.stack([116 * f[..., 1] - 16,
                     500 * (f[..., 0] - f[..., 1]),
                     200 * (f[..., 1] - f[..., 2])], axis=-1)


def remove_background(rgba, mode, tol):
    alpha = rgba[..., 3] >= 128
    if mode == "none":
        return alpha
    if mode == "auto":
        if not alpha.all():          # image already has transparency
            return alpha
        h, w = alpha.shape
        corners = [tuple(rgba[y, x, :3]) for y, x in ((0, 0), (0, w - 1), (h - 1, 0), (h - 1, w - 1))]
        bg = np.array(Counter(corners).most_common(1)[0][0], dtype=np.int32)
    else:
        bg = np.array([int(mode[i:i + 2], 16) for i in (0, 2, 4)], dtype=np.int32)
    dist = np.abs(rgba[..., :3].astype(np.int32) - bg).sum(axis=-1)
    return alpha & (dist > tol)


def detect_grid(idx, mask, max_block=64):
    """Largest block size whose per-block majority reproduces the image well."""
    h, w = idx.shape
    lab = np.where(mask, idx, -1)
    best = 1
    for s in range(2, min(max_block, h, w) + 1):
        hs, ws = h // s, w // s
        if hs < 4 or ws < 4:
            break
        # sample block centers, upsample, compare
        cy = (np.arange(hs) * s + s // 2)
        cx = (np.arange(ws) * s + s // 2)
        centers = lab[np.ix_(cy, cx)]
        up = np.repeat(np.repeat(centers, s, 0), s, 1)
        crop = lab[:hs * s, :ws * s]
        if (up == crop).mean() >= 0.85:
            best = s
    return best


def downsample(idx, mask, s):
    h, w = idx.shape
    hs, ws = h // s, w // s
    out = np.full((hs, ws), -1, dtype=np.int32)
    for by in range(hs):
        for bx in range(ws):
            m = mask[by * s:(by + 1) * s, bx * s:(bx + 1) * s]
            if m.mean() < 0.5:
                continue
            vals = idx[by * s:(by + 1) * s, bx * s:(bx + 1) * s][m]
            out[by, bx] = np.bincount(vals).argmax()
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("input")
    ap.add_argument("--palette", required=True)
    ap.add_argument("--canvas", required=True, help="WxH, e.g. 32x32")
    ap.add_argument("--out", required=True)
    ap.add_argument("--grid", default="auto")
    ap.add_argument("--bg", default="auto")
    ap.add_argument("--bg-tol", type=int, default=60)
    ap.add_argument("--pad-bottom", type=int, default=1)
    ap.add_argument("--index-out")
    a = ap.parse_args()

    pal = load_palette(a.palette)
    cw, ch = (int(v) for v in a.canvas.lower().split("x"))
    rgba = np.array(Image.open(a.input).convert("RGBA"))

    mask = remove_background(rgba, a.bg, a.bg_tol)
    # Avoid an H × W × palette × channels temporary for full-scene atlases.
    lab_palette = rgb_to_lab(pal)
    idx = np.empty(mask.shape, dtype=np.int32)
    for y in range(0, len(rgba), 64):
        block = rgb_to_lab(rgba[y:y+64, :, :3])
        d = ((block[..., None, :] - lab_palette) ** 2).sum(-1)
        idx[y:y+64] = d.argmin(-1)

    s = detect_grid(idx, mask) if a.grid == "auto" else int(a.grid)
    small = downsample(idx, mask, s) if s > 1 else np.where(mask, idx, -1)

    ys, xs = np.nonzero(small >= 0)
    if len(ys) == 0:
        sys.exit("no content left after background removal")
    small = small[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    sh, sw = small.shape

    # content still too large for the canvas: shrink further by majority vote
    extra = max(1, int(np.ceil(max(sw / cw, sh / ch))))
    if extra > 1:
        print(f"warn: content {sw}x{sh} exceeds canvas, extra downscale x{extra}")
        sub_mask = small >= 0
        small = downsample(np.where(sub_mask, small, 0), sub_mask, extra)
        sh, sw = small.shape

    canvas = np.full((ch, cw), -1, dtype=np.int32)
    ox = (cw - sw) // 2
    pad = min(a.pad_bottom, ch - sh)   # drop the padding rather than shrink the art
    oy = ch - pad - sh
    canvas[oy:oy + sh, ox:ox + sw] = small

    out = np.zeros((ch, cw, 4), dtype=np.uint8)
    opaque = canvas >= 0
    out[opaque, :3] = pal[canvas[opaque]]
    out[opaque, 3] = 255
    Image.fromarray(out).save(a.out)

    if a.index_out:
        gray = np.zeros((ch, cw, 2), dtype=np.uint8)
        gray[opaque, 0] = (canvas[opaque] * 17).astype(np.uint8)
        gray[opaque, 1] = 255
        Image.fromarray(gray).save(a.index_out)

    # ---- validation ----
    check = np.array(Image.open(a.out).convert("RGBA"))
    problems = []
    if check.shape[:2] != (ch, cw):
        problems.append(f"size {check.shape[1]}x{check.shape[0]} != {cw}x{ch}")
    if not np.isin(check[..., 3], (0, 255)).all():
        problems.append("non-binary alpha")
    used = {tuple(c) for c in check[check[..., 3] == 255][:, :3]}
    palset = {tuple(c) for c in pal}
    if used - palset:
        problems.append(f"{len(used - palset)} colors outside palette")
    if len(used) > 16:
        problems.append(f"{len(used)} colors > 16")
    print(f"grid={s}px  content={sw}x{sh}  canvas={cw}x{ch}  colors={len(used)}/{len(pal)}  -> {a.out}")
    if problems:
        print("FAIL: " + "; ".join(problems))
        sys.exit(1)
    print("OK")


if __name__ == "__main__":
    main()
