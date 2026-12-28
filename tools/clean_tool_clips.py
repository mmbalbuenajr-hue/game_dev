#!/usr/bin/env python3
"""Takes the ghost of the tool out of the body's digging clip (tool_dig): the animation was drawn with a tool in the hand and left a
brown shape of it behind, which looked like a second, blurry tool. Where it lay over him the skin or cloth beside it closes the gap. Run once after importing new
body_* / helmless_* clips, before tools/make_townsfolk_art.py. python3 tools/clean_tool_clips.py"""
from pathlib import Path
import json
import numpy as np
import scipy.ndimage as nd
from PIL import Image

DOLL = Path(__file__).resolve().parent.parent / "assets/art/characters/peasant/paperdoll"


J = json.loads((DOLL.parents[4] / "data/player/peasant_skeleton.json").read_text())
ROWS = ["south", "south_east", "east", "north_east", "north", "north_west", "west", "south_west"]
LIMBS = [("shoulder_r", "elbow_r"), ("elbow_r", "hand_r"), ("shoulder_l", "elbow_l"), ("elbow_l", "hand_l"), ("hip_r", "knee_r"), ("knee_r", "foot_r"), ("hip_l", "knee_l"), ("knee_l", "foot_l"), ("neck", "hip_r"), ("neck", "hip_l")]
YY, XX = np.mgrid[0:48, 0:48] + 0.5


def reach(row, col):
    """How far each pixel is from his limbs."""
    pts = [np.array(p) + [24, 40] for p in J["anims"]["tool_dig"][ROWS[row]][col]]
    at = {n: pts[i] for i, n in enumerate(J["names"])}
    d = np.full((48, 48), 99.0)
    for a, b in LIMBS:
        a, b = at[a], at[b]
        t = np.clip(((XX - a[0]) * (b - a)[0] + (YY - a[1]) * (b - a)[1]) / max(((b - a) ** 2).sum(), 0.01), 0, 1)
        d = np.minimum(d, np.hypot(XX - a[0] - t * (b - a)[0], YY - a[1] - t * (b - a)[1]))
    return d, at["neck"][1]


def clean(c, row, col):
    r, g, b = (c[..., i].astype(int) for i in range(3))
    on = c[..., 3] > 0
    ghost = on & (b >= 28) & (r <= 142) & (r - b >= 18) & (g - b >= 5) & (g - b < 34)
    d, neck = reach(row, col)
    ghost |= on & (YY > neck - 1) & (d > 2.6) & ~((r > 150) & (r - b > 24)) & ~((b < 25) & (r > 60))  # the iron of it, beyond his hands
    keep = on & ~ghost
    lab, n = nd.label(keep, np.ones((3, 3)))
    if n > 1:  # crumbs that fell off it
        size = nd.sum(keep, lab, range(1, n + 1))
        keep = np.isin(lab, [i + 1 for i in range(n) if size[i] == max(size)])
    out = c.copy()
    out[~keep] = 0
    dark = keep & (r < 60)
    flesh = keep & ~dark
    h, w = keep.shape
    for y, x in zip(*np.nonzero(ghost)):
        left, right = keep[y, max(x - 4, 0):x], keep[y, x + 1:x + 5]
        above = keep[max(y - 4, 0):y, x]
        if left.any() and right.any() and above.any():  # it lay over him
            best = None
            for v in range(max(y - 3, 0), min(y + 4, h)):
                for u in range(max(x - 3, 0), min(x + 4, w)):
                    if flesh[v, u] and (best is None or (v - y) ** 2 + (u - x) ** 2 < best[0]):
                        best = ((v - y) ** 2 + (u - x) ** 2, v, u)
            if best:
                out[y, x] = c[best[1], best[2]]
    return out


for kind in ("body", "helmless"):
    for clip in ("tool_dig",):
        p = DOLL / f"{kind}_{clip}.png"
        a = np.array(Image.open(p).convert("RGBA"))
        for y in range(0, a.shape[0], 48):
            for x in range(0, a.shape[1], 48):
                a[y:y + 48, x:x + 48] = clean(a[y:y + 48, x:x + 48].copy(), y // 48, x // 48)
        Image.fromarray(a).save(p)
