#!/usr/bin/env python3
"""The pieces of a goblin camp out of their painted sheet (assets/art/monsters/goblins/source/camp.png) -> assets/art/environment/goblin_camp/*.png and
data/world/goblin_camp_props.json (how big, and the ground they take up). Then import, then tools/goblin_camp_builder.gd."""
import json
from pathlib import Path

import cv2
import numpy as np
from PIL import Image
from scipy.ndimage import binary_dilation, binary_erosion, find_objects, label

import make_goblins as G

OUT = G.ROOT / "assets/art/environment/goblin_camp"
# name: px wide in the world, half as wide and as deep as it stands on the ground
PIECES = {"tent": (112, 48, 26), "lean": (62, 26, 14), "totem": (44, 9, 9), "tower": (54, 23, 14), "wall": (56, 27, 8), "pot": (42, 18, 12), "loot": (50, 21, 12), "cage": (38, 17, 14)}


def main() -> None:
    im = Image.open(G.SRC / "camp.png").convert("RGB")
    a = np.asarray(im).astype(float)
    H, W = a.shape[:2]
    yy, xx = np.mgrid[0:H, 0:W]
    X = np.stack([np.ones(H * W), xx.ravel() / W, yy.ravel() / H, (xx.ravel() / W) ** 2, (yy.ravel() / H) ** 2, (xx * yy).ravel() / W / H], 1)
    m = (np.abs(a - np.median(a[:20].reshape(-1, 3), 0)).max(2) < 14).ravel()
    idx = np.nonzero(m)[0][::50]
    bg = np.stack([(X @ np.linalg.lstsq(X[idx], a[..., c].ravel()[idx], rcond=None)[0]).reshape(H, W) for c in range(3)], 2)
    near = G.binary_opening(np.abs(a - bg).max(2) < 9, iterations=2)
    lab, _n = label(near)
    keep = np.bincount(lab.ravel()) > 150
    keep[0] = False
    fg = G.binary_opening(~keep[lab], iterations=1)
    a = 255 * (a / 255) ** 0.78
    g = (a @ np.array([0.3, 0.59, 0.11]))[..., None]
    a = g + (a - g) * 1.06
    lab, _n = label(binary_dilation(fg, iterations=9))
    boxes = [(s[0].start, s[0].stop, s[1].start, s[1].stop, i + 1) for i, s in enumerate(find_objects(lab)) if (lab[s] == i + 1).sum() > 20000]
    boxes.sort(key=lambda b: ((b[0] + b[1]) / 2 > H * 0.52, b[2]))
    OUT.mkdir(parents=True, exist_ok=True)
    book = {}
    for (name, (wide, half, deep)), (t, b, l, r, who) in zip(PIECES.items(), boxes):
        on = binary_erosion(fg[t:b, l:r] & (lab[t:b, l:r] == who), iterations=1)
        ys, xs = np.nonzero(on)
        on, rgb = on[ys.min():ys.max() + 1, xs.min():xs.max() + 1], a[t:b, l:r][ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        c, A = G.down(rgb, on, on.shape[1] / wide)
        blur = cv2.GaussianBlur(c.astype(np.float32), (0, 0), 1.0)
        c = np.clip(c + (c - blur) * 0.55, 0, 255)
        out = np.zeros((c.shape[0] + 2, c.shape[1] + 2, 4))
        out[1:-1, 1:-1, :3] = c
        out[1:-1, 1:-1, 3] = (A > 0.42) * 255
        solid = out[..., 3] > 0
        out[binary_dilation(solid) & ~solid] = (24, 20, 20, 255)
        img = Image.fromarray(out.astype(np.uint8))
        img.save(OUT / f"goblin_{name}.png", optimize=True)
        book[f"goblin_{name}"] = {"size": list(img.size), "half": half, "deep": deep}
    (G.ROOT / "data/world/goblin_camp_props.json").write_text(json.dumps(book, indent=1))
    print(book)


main()
