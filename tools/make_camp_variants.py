#!/usr/bin/env python3
"""Others of the fences, shelters and posts of every people's camp (<piece>_b.png, _c.png beside them, on the same canvas; Seasons.kinds_of picks one by where it
stands): turned round or not, each stake, stone or bough a little higher or lower, one of them gone or broken. So no fence is the same piece in a row.
Run: python3 tools/make_camp_variants.py"""
import json
import os
import zlib

import numpy as np
from PIL import Image

HERE = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets/art/environment/goblin_camp")
PEOPLES = ["goblin", "dead", "orc", "grove", "mire", "den", "web"]


def another(a, seed, hole):
    """Each stake (columns between the dips of its upper rim) moves by itself."""
    r = np.random.default_rng(seed)
    h, w = a.shape[:2]
    solid = a[..., 3] > 200
    top = np.array([np.nonzero(solid[:, x])[0].min() if solid[:, x].any() else h for x in range(w)])
    cuts = [0]
    for x in range(2, w - 2):
        if x - cuts[-1] >= 5 and top[x] >= max(top[x - 1], top[x + 1]) and top[x] > min(top[max(0, x - 4):x + 5]) + 1:
            cuts.append(x)
    cuts.append(w)
    out = a.copy()
    gone = int(r.integers(1, max(2, len(cuts) - 2))) if hole and len(cuts) > 5 else -1
    for i, (x0, x1) in enumerate(zip(cuts, cuts[1:])):
        d = int(r.integers(-4, 4))
        part = a[:, x0:x1]
        rows = np.nonzero(part[..., 3].max(1) > 200)[0]
        if not len(rows):
            continue
        y0, y1 = rows.min(), rows.max() + 1
        high = y1 - y0
        new = max(4, high + d) if i != gone else max(4, int(high * 0.45))  # broken off
        src = y0 + np.clip((np.arange(new) * high / new).astype(int), 0, high - 1) if i != gone else np.arange(y1 - new, y1)
        keep = part[y1:].copy()
        out[:, x0:x1] = 0
        t = max(0, y1 - new)
        out[t:y1, x0:x1] = part[src[-(y1 - t):]]
        out[y1:, x0:x1] = keep
    return out


n = 0
for people in PEOPLES:
    for piece, hole in (("wall", True), ("lean", False), ("totem", False), ("tower", False), ("loot", False)):
        path = os.path.join(HERE, f"{people}_{piece}.png")
        a = np.asarray(Image.open(path).convert("RGBA"))
        for tail in "bc":
            seed = zlib.crc32(f"{people}{piece}{tail}".encode())
            if piece == "wall" and people in ("goblin", "dead", "orc", "mire"):  # (what grew by itself has no stakes)
                v = another(a, seed, hole)
            else:  # the same thing leaning a px or two another way
                v = np.zeros_like(a)
                lean = (1 if tail == "b" else -1) * 2.6
                for y in range(a.shape[0]):
                    s = int(round(lean * (1 - y / a.shape[0]) ** 1.3))
                    row = np.roll(a[y], s, 0)
                    if s > 0: row[:s] = 0
                    elif s < 0: row[s:] = 0
                    v[y] = row
            Image.fromarray(v).save(os.path.join(HERE, f"{people}_{piece}_{tail}.png"))
            n += 1
print(n, "pictures")
