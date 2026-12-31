#!/usr/bin/env python3
"""Icons of what the peoples of the forest leave behind (assets/art/items/<id>.png, 16x16), cut from one painted sheet (dead/source/items.png)."""
from pathlib import Path

import cv2
import numpy as np
from PIL import Image
from scipy.ndimage import binary_dilation, binary_fill_holes, find_objects, label

ROOT = Path(__file__).resolve().parent.parent
NAMES = [["old_bone", "grave_iron", "ghost_dust", "broken_oath", "venom_gland", "chitin_plate"],
         ["brood_fang", "foul_spore", "weeping_sap", "treant_heart", "bear_pelt", "bear_claw"],
         ["alpha_fang", "orc_iron", "troll_blood", "ogre_tooth", "overlord_crown", "hobgoblin_badge"],
         ["mire_scale", "leech_gland", "shell_plate", "bog_pearl", "drowned_crown", "blood_shard"]]
a = np.asarray(Image.open(ROOT / "assets/art/monsters/dead/source/items.png").convert("RGB")).astype(np.float32)
H, W = a.shape[:2]
fg = np.abs(a - np.median(a.reshape(-1, 3), 0)).max(2) > 22
for y, row in enumerate(NAMES):
    for x, name in enumerate(row):
        s = (slice(y * H // 4, (y + 1) * H // 4), slice(x * W // 6, (x + 1) * W // 6))
        on = fg[s]
        lab, _n = label(binary_dilation(on, iterations=6))
        big = np.bincount(lab.ravel())[1:].argmax() + 1
        on = binary_fill_holes(on & (lab == big))
        ys, xs = np.nonzero(on)
        t, b, l, r = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
        k = 14.0 / max(b - t, r - l)
        size = (max(round((r - l) * k), 1), max(round((b - t) * k), 1))
        al = on[t:b, l:r].astype(np.float32)
        A = cv2.resize(al, size, interpolation=cv2.INTER_AREA)
        c = np.dstack([cv2.resize(a[s][t:b, l:r, i] * al, size, interpolation=cv2.INTER_AREA) for i in range(3)]) / np.maximum(A, 0.05)[..., None]
        soft = cv2.GaussianBlur(c, (0, 0), 0.9)
        c = np.clip((c + (c - soft) * 0.8) * 1.12, 0, 255)
        out = np.zeros((16, 16, 4), np.uint8)
        oy, ox = (16 - size[1]) // 2, (16 - size[0]) // 2
        out[oy:oy + size[1], ox:ox + size[0], :3] = c
        out[oy:oy + size[1], ox:ox + size[0], 3] = (A > 0.42) * 255
        o = out[..., 3] > 0
        out[binary_dilation(o) & ~o] = (23, 19, 15, 255)
        Image.fromarray(out).save(ROOT / f"assets/art/items/{name}.png")
