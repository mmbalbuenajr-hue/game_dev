#!/usr/bin/env python3
"""The griffin's nest and the shreds of cloud it flies among: assets/art/mounts/griffin/nest.png, clouds.png. (The griffin itself: tools/make_beasts.py.)"""
import math
from pathlib import Path

import numpy as np
from PIL import Image

ART = Path(__file__).resolve().parent.parent / "assets/art/mounts/griffin"


def nest() -> None:
    """A wide ring of branches with straw and moss inside, flat on the ground."""
    rng = np.random.default_rng(9)
    w, h = 84, 54
    a = np.zeros((h, w, 4), np.uint8)
    cx, cy = w / 2, h / 2
    for y in range(h):
        for x in range(w):
            q = ((x + 0.5 - cx) / 30) ** 2 + ((y + 0.5 - cy) / 18) ** 2
            if q < 1:
                a[y, x] = [(92, 74, 38, 255), (128, 104, 54, 255), (74, 58, 32, 255), (150, 126, 70, 255)][rng.choice(4, p=[0.35, 0.3, 0.25, 0.1])]
    bark = [(36, 22, 14), (62, 40, 25), (92, 62, 38), (122, 88, 56)]
    for ring in range(230):
        t = rng.random() * math.tau
        k = rng.uniform(0.82, 1.16)
        x, y = cx + math.cos(t) * 33 * k, cy + math.sin(t) * 20 * k
        d = t + math.pi / 2 + rng.normal(0, 0.45)
        n = int(rng.integers(6, 15))
        c = int(rng.integers(1, 4)) if k > 0.95 else int(rng.integers(0, 3))
        for i in range(-n // 2, n // 2):
            xx, yy = int(x + math.cos(d) * i), int(y + math.sin(d) * i * 0.62)
            if 0 <= xx < w and 0 <= yy < h - 1:
                a[yy, xx] = (*bark[c], 255)
                a[yy + 1, xx] = (*bark[0], 255)
    for _ in range(7):  # shed feathers
        x, y = int(cx + rng.normal(0, 14)), int(cy + rng.normal(0, 7))
        for i in range(5):
            a[y - i // 2, x + i] = (206, 188, 150, 255) if i < 3 else (90, 64, 44, 255)
    Image.fromarray(a).save(ART / "nest.png")


def clouds() -> None:
    """Four drifting shreds of cloud, in flat steps, 96x48 each."""
    rng = np.random.default_rng(21)
    out = np.zeros((48, 96 * 4, 4), np.uint8)
    yy, xx = np.mgrid[0:48, 0:96]
    for k in range(4):
        f = np.zeros((48, 96))
        for _ in range(16):
            x, y, r = rng.normal(48, 17), rng.normal(27, 4), rng.uniform(5, 13)
            f = np.maximum(f, 1 - np.hypot((xx - x) / r, (yy - y) / (r * 0.62)))
        for level, alpha, c in ((0.0, 60, (196, 206, 214)), (0.16, 105, (214, 222, 228)), (0.36, 150, (234, 239, 242))):
            m = f > level
            out[:, k * 96:k * 96 + 96][m] = (*c, alpha)
    Image.fromarray(out).save(ART / "clouds.png")


if __name__ == "__main__":
    nest()
    clouds()
