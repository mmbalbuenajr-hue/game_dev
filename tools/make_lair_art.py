#!/usr/bin/env python3
"""The lands round the giants' lairs (game/world/lairland.gd, docs/factions.md "Lairlands"): four trees, from a little changed to wholly his, and eight
things on the ground for each, cut from the sheets in assets/art/environment/lairs/source/ (OpenArt, ids in ../SOURCE.md), and the seven grounds.

- assets/art/environment/lairs/land_<id>_tree_<1..4>.png (and _b, another of its kind), land_<id>_<1..8>.png
- assets/art/seasons/{autumn,winter,long_dusk}/<the same>.png    what looks different then
- assets/art/environment/lairs/grounds.png                       7 floors of 128 px side by side
- source/bases.json                                              read by make_forest_catalog.py
Run: python3 tools/make_lair_art.py, make_forest_catalog.py, godot --import, tools/forest_props_builder.gd
"""
import json, os, zlib
import numpy as np
from PIL import Image
import make_forest_art as F
import make_ground_art as G

HERE = os.path.join(F.ART, "environment/lairs")
F.SRC = os.path.join(HERE, "source")
F.OUT = HERE
# id: heights of the four trees (px), [width of each thing (px), what it is] ; what: r rock, w wood, p plant, b bones and the like (solid), l low (walked over)
LANDS = {
    "web": ((112, 116, 116, 110), "38p 38r 50w 32p 44l 46b 40b 27t", "gg.."),
    "grove": ((112, 116, 112, 132), "46w 38p 24l 32p 44r 26p 34w 32p", "g..."),
    "bear": ((132, 134, 136, 118), "44r 48w 34p 40l 40p 26t 46r 34w", "...."),
    "moss": ((112, 116, 118, 124), "40r 38p 48b 36r 50w 28p 38p 36w", "g..."),
    "drowned": ((112, 114, 116, 112), "54b 36b 40b 38r 38l 36b 30b 44w", "gg.."),
    "ash": ((114, 110, 116, 104), "36w 46b 34b 36b 32b 40p 50w 32b", "...."),
    "silent": ((116, 114, 112, 124), "18b 40l 30b 44r 28p 32b 28r 36p", ".g.."),
}
CUT = {"web": 53, "grove": 54, "bear": 54.5, "moss": 52, "drowned": 52.5, "ash": 50, "silent": 51.5}  # % of the sheet where the trees end
bases = {}


def trees(land, C, tall, green):
    for i in range(4):
        a = C[(0, i)]
        name = f"land_{land}_tree_{i + 1}"
        k = tall[i] / a.shape[0]
        made = []
        for tail, v in (("", a), ("_b", F.other(np.pad(a, ((40, 0), (40, 40), (0, 0))), zlib.crc32(name.encode()) % 997, 0.80))):
            made.append((tail, F.small(v, k, 0.36, 0.7)))
        spots = [F.foot(m[1][1]) for m in made]
        half = 0
        for (t, m), p in zip(made, spots):  # how wide it stands
            row = m[1][max(0, p[1] - 5):p[1]].any(0)
            xs = np.nonzero(row)[0]
            half = max(half, min(int(np.ptp(xs)) / 2, 26))
        left = max(p[0] - np.nonzero(m[1][1])[1].min() for p, m in zip(spots, made)) + 4
        right = max(np.nonzero(m[1][1])[1].max() - p[0] for p, m in zip(spots, made)) + 5
        up = max(p[1] - np.nonzero(m[1][1])[0].min() for p, m in zip(spots, made)) + 1
        size = (left + right, up + 9, left, up)
        r = F.rng(name)
        bases[name] = {"base": [left, up], "oval": [int(max(10, half * 1.5)), int(max(6, half * 0.6))], "cut": 9}
        for (tail, (c, on, leaf)), base in zip(made, spots):
            m = on & (leaf > 0.22)
            shade = [(half * 1.25, 3, 4.5, 105, 0), ((left + right) * 0.36, 7, 8, 42 if m.sum() > 500 else 22, 2)]
            F.keep(F.finish(c, on, base, size, shade, 36), name + tail)
            if green[i] == "g":
                F.keep(F.finish(F.tint(c, m, F.GOLD, F.RUSSET, r, 11), on, base, size, shade, 36), name + tail, "autumn")
            F.keep(F.finish(F.snow(F.cold(c, on, 0.25), on, r, 2, 0.75, 3), on, base, size, shade, 34), name + tail, "winter")
            F.keep(F.finish(F.dusk(c, on, on & False, r), on, base, size, shade, 28), name + tail, "long_dusk")
            if not tail:
                top = base[1] - 9
                xs = np.nonzero(on[top])[0]
                xs = xs[np.abs(xs - base[0]) < half + 4]
                bases[name]["wide"] = int(np.ptp(xs)) + 1 if len(xs) else 8
        print(name, size, bases[name])


def things(land, C, what):
    for i, w in enumerate(what.split()):
        name, kind = f"land_{land}_{i + 1}", w[-1]
        a = C[(2 + i // 4, i % 4)]
        c, on, leaf = F.small(a, int(w[:-1]) / a.shape[1], 0.36, 0.6)
        base = F.foot(on, 3)
        ys, xs = np.nonzero(on)
        base = (int(round((xs.min() + xs.max()) / 2)) if kind != "t" else base[0], int(ys.max()) + (1 if kind in "tp" else -1))
        size = (int(np.ptp(xs)) + 9, base[1] - int(ys.min()) + 6, base[0] - int(xs.min()) + 4, base[1] - int(ys.min()) + 1)
        r = F.rng(name)
        bases[name] = {"base": [size[2], size[3]], "hull": max(5, min(14, int(np.ptp(ys) * 0.36))), "what": kind}
        F.keep(F.finish(c, on, base, size, "own", 30), name)
        F.keep(F.finish(F.snow(F.cold(c, on, 0.25), on, r, 1 if kind in "pl" else 2, 0.8, 2), on, base, size, "own", 28), name, "winter")
        F.keep(F.finish(F.dusk(c, on, on & False, r), on, base, size, "own", 24), name, "long_dusk")


def grounds():
    im = Image.open(os.path.join(F.SRC, "grounds.png")).convert("RGB")
    w, h = im.width // 4, im.height // 2
    out = np.zeros((128, 128 * 7, 3), "uint8")
    # how much of its own contrast and color each keeps, how light it is: things and fighters must stand out from it
    for i, (calm, sat, lit, k) in enumerate([(0.95, 0.8, 84, 128), (0.72, 0.85, 74, 140), (0.66, 0.85, 80, 140), (0.5, 0.95, 82, 130), (0.62, 0.9, 74, 140), (0.75, 0.9, 62, 140), (0.60, 0.85, 88, 140)]):
        x, y = i % 4 * w, i // 4 * h
        part = np.asarray(im.crop((x + 8, y + 8, x + w - 8, y + h - 8)).resize((k, k), Image.BOX)).astype(float)
        a = G.quilt(part, 128)
        g = a @ np.array([0.3, 0.59, 0.11])
        a = (g[..., None] + (a - g[..., None]) * sat)
        a = np.clip((a - g.mean()) * calm + lit, 0, 255)
        q = Image.fromarray(a.astype("uint8")).quantize(18, Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
        out[:, i * 128:(i + 1) * 128] = np.asarray(q)
    Image.fromarray(out).save(os.path.join(HERE, "grounds.png"))


if __name__ == "__main__":
    for land, (tall, what, green) in LANDS.items():
        a = F.sheet(land)
        y = int(a.shape[0] * CUT[land] / 100)
        up, low = F.cells(a[:y], 1, 4), F.cells(np.where((np.arange(a.shape[0]) >= y)[:, None, None], a, 0), 4, 4)
        C = {**up, **low}
        trees(land, C, tall, green)
        things(land, C, what)
    grounds()
    json.dump(bases, open(os.path.join(F.SRC, "bases.json"), "w"), indent=1, default=int)
