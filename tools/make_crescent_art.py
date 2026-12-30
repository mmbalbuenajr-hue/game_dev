#!/usr/bin/env python3
"""The Crescent Slash's trails (docs/combat.md): the painted crescents unrolled into strips, so that CrescentSlash can lay them round him at any size
and uncover them as the blade goes. Steel from its own OpenArt picture (assets/art/fx/crescent/source/oa_steel.png), the elements from the Crushing
Slash's sheets (tools/make_element_slash_art.py). trails.png: 512 x 96 for each of KINDS, one under the other; x from the first tip to the last,
y from outside the edge (0) inward.
  python3 tools/make_crescent_art.py      then import"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter1d, map_coordinates

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_element_slash_art as slash

OUT = slash.HERE.parent / "crescent"
KINDS = ["steel"] + slash.KINDS
W, H = 512, 96


def picture(name: str) -> np.ndarray:
    if name == "steel":
        rgb = np.asarray(Image.open(OUT / "source/oa_steel.png").convert("RGB")).astype(float) / 255
        al = np.clip((rgb.max(-1) - 0.03) / 0.97, 0, 1)
        return np.dstack([rgb / np.maximum(rgb.max(-1), 1e-3)[..., None], al])
    a = slash.cut_out(name)
    b = slash.box(a[..., 3], 0, 0, 0.42, 0.55, 0.35)
    return a[max(b[1] - 40, 0):b[3] + 40, max(b[0] - 40, 0):b[2] + 40]


def unroll(a: np.ndarray, inner: float = 0.40) -> np.ndarray:
    al = a[..., 3]
    thick = al > 0.3
    ys = np.nonzero(thick.sum(1) > 3)[0]
    top, low = ys[0], ys[-1]
    cy = (top + low) / 2
    right = np.nonzero(thick.sum(0) > 3)[0][-1]
    half = (low - top) / 2
    cx = right - half * 1.32  # (a little left of where a circle through its edge would have its middle: the tips are in)
    angle = np.linspace(-1, 1, W) * np.arctan2(half, (np.nonzero(thick[top:top + 12].any(0))[0].mean() - cx))
    angle = np.linspace(-1, 1, W) * np.clip(abs(angle[0]), 1.2, 1.75)
    far = np.arange(0, half * 1.7)
    edge = np.zeros(W)
    for i, t in enumerate(angle):
        line = map_coordinates(al, [cy + far * np.sin(t), cx + far * np.cos(t)], order=1)
        hit = np.nonzero(line > 0.35)[0]
        edge[i] = hit[-1] if len(hit) else 0
    good = edge > half * 0.6
    edge = np.interp(np.arange(W), np.nonzero(good)[0], edge[good])
    edge = gaussian_filter1d(edge, 26, mode="nearest")
    out = np.zeros((H, W, 4))
    r = edge[None, :] * np.linspace(1.12, inner, H)[:, None]
    at = [cy + r * np.sin(angle)[None, :], cx + r * np.cos(angle)[None, :]]
    alpha = map_coordinates(al, at, order=1)
    for k in range(3):
        out[..., k] = map_coordinates(a[..., k] * al, at, order=1) / np.maximum(alpha, 0.004)
    out[..., 3] = alpha * np.clip(np.linspace(6, 0, H), 0, 1)[:, None]
    return out.clip(0, 1)


sheet = np.vstack([unroll(picture(k), 0.62 if k == "steel" else 0.40) for k in KINDS])
Image.fromarray((sheet * 255).round().astype(np.uint8)).save(OUT / "trails.png", optimize=True)
if "look" in sys.argv:
    im = Image.new("RGBA", (W, H * len(KINDS)), (96, 86, 66, 255))
    im.alpha_composite(Image.open(OUT / "trails.png"))
    im.save("/tmp/s.png")
