#!/usr/bin/env python3
"""Paints the forest for each season from its own pictures (no PixelLab): assets/art/seasons/<season>/<name>.png,
same size as the original, so the game only swaps the texture (Seasons, game/seasons/seasons.gd).

Leaves, grass and moss are the olive pixels (green nearly as strong as red); they are repainted along a season's
colours by how light they are. Bark, dirt, stone and birch trunks stay. In winter snow lies on whatever faces up.
Run it again after changing a forest, pond, camp or fort picture.
"""
import json, os, random, sys
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, "assets/art")
OUT = os.path.join(ART, "seasons")


def ramp(s):
    return [tuple(int(c[i:i + 2], 16) for i in (0, 2, 4)) for c in s.split()]


SPRING = ramp("10231e 1b3a30 2a563d 3f7548 5f934f 8fb35f")
SUMMER = ramp("10220f 1d3a17 2f561e 467326 668f33 93ae49")
WINTER = ramp("1b2433 2c394c 485a71 7a8ea8 b3c4d8 e8f0f7")
FROST = ramp("28303c 3c4857 5c6c7e 8899ac b6c5d5 e2ebf3")
# The Long Dusk: colour gone out of everything but a violet cast; crowns and grass each a little apart
UMBRA = ramp("0d0a14 1c1628 2d2440 43365c 5e4d7a 82709c")
MURK = ramp("0e0d14 1e1d2a 302f42 474660 63627e 8887a0")
WITHER = ramp("120c12 251824 3a2636 54394c 725064 967086")
GLOWS = [(142, 96, 214), (108, 206, 196), (196, 120, 220)]
BLOSSOM = ramp("2e1a24 57303f 8a4e60 b97486 dca0ab f3cdd0")
RUSSET = ramp("271010 471a13 6e2a18 963f1f b95f2a d88a3d")
GOLD = ramp("2c180b 55300f 834915 ac6a1f cd902f e6b750")
CRIMSON = ramp("240f1a 431928 682434 8d333c b04f46 cd7a5a")
YELLOW = ramp("2f210d 5a4218 876923 b29232 d2b54c e8d379")
STRAW = ramp("221a0e 3d2f17 5e4a22 806a31 a18a47 bda968")

# tree -> [last row of the crown (0..1 of the height), half width of its trunk (0..1 of the width), autumn colours]
TREES = {
    "oak_large": (0.70, 0.13, RUSSET), "tree_round": (0.80, 0.13, GOLD), "birch": (0.62, 0.0, YELLOW), "birch_pair": (0.74, 0.0, YELLOW),
    "tree_tall": (0.70, 0.09, CRIMSON), "tree_young": (0.62, 0.05, RUSSET),
}
PLANTS = {"bush_round": GOLD, "shrub_leafy": RUSSET, "fern": STRAW, "fern_large": STRAW, "sapling": GOLD, "grass_tuft": STRAW,
          "twig_shrub": STRAW, "twig_shrub_large": STRAW, "bramble": CRIMSON, "bramble_large": CRIMSON}
PLANTS.update({"grass_clump_%d" % i: STRAW for i in range(1, 9)})
SOLID = ["stump_mossy", "stump_large", "stump_cut", "log_large", "boulder_large", "rock_small", "stones", "dead_tree", "dead_trunk_broken",
         "dead_sapling", "dead_bush", "branch", "sticks", "mushrooms"]
MOSSY = {"stump_mossy", "log_large", "boulder_large", "stump_large"}
POND = {"reeds": STRAW, "cattails": STRAW, "sedge": STRAW, "marshwort": STRAW, "pond_stone": None, "lily_pad": GOLD, "lily_flower": GOLD}


def load(path):
    return np.asarray(Image.open(os.path.join(ART, path)).convert("RGBA")).astype(int).copy()


def light(a):
    return a[..., 0] * 0.3 + a[..., 1] * 0.59 + a[..., 2] * 0.11


def olive(a):
    """The leafy pixels: green close behind red, and blue well behind both."""
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    return (a[..., 3] > 0) & (g > r * 0.74) & (b < g * 0.92) & (r > 20)


def paint(a, mask, colours, lo=20.0, hi=128.0):
    out = a.copy()
    t = np.clip((light(a) - lo) / (hi - lo), 0, 0.999)
    k = (t * len(colours)).astype(int)
    for i, c in enumerate(colours):
        out[mask & (k == i), :3] = c
    return out


def caps(a, depth=2, seed=1, amount=1.0):
    """Snow on every edge that faces the sky: `depth` px, a little uneven, blue underneath."""
    out, on = a.copy(), a[..., 3] > 0
    h, w = on.shape
    rng = random.Random(seed)
    for x in range(w):
        wave = depth + rng.choice((0, 0, 1)) - rng.choice((0, 0, 1))
        for y in range(h):
            if on[y, x] and (y == 0 or not on[y - 1, x]):
                run = 0
                while y + run < h and on[y + run, x]:
                    run += 1
                if rng.random() > amount:
                    continue
                n = min(wave, max(1, run // 2))
                for k in range(n):
                    out[y + k, x, :3] = (232, 240, 247) if k < n - 1 or n == 1 else (178, 196, 216)
    return out


def cool(a, mask, by=0.35):
    out = a.copy().astype(float)
    grey = light(a)[..., None] * np.array([0.92, 1.0, 1.16])
    out[mask, :3] = (out[..., :3] * (1 - by) + grey * by)[mask]
    return np.clip(out, 0, 255).astype(int)


def specks(a, mask, colours, share, seed):
    """Blossoms: single light pixels among the leaves."""
    out = a.copy()
    rng = random.Random(seed)
    ys, xs = np.where(mask & (light(a) > 60))
    for y, x in zip(ys, xs):
        if rng.random() < share:
            out[y, x, :3] = rng.choice(colours)
    return out


def save(a, season, name):
    folder = os.path.join(OUT, season)
    os.makedirs(folder, exist_ok=True)
    Image.fromarray(np.clip(a, 0, 255).astype("uint8"), "RGBA").save(os.path.join(folder, name + ".png"))


def leaves_of(a, crown, trunk):
    h, w = a.shape[:2]
    ys, xs = np.mgrid[0:h, 0:w]
    m = olive(a)
    m &= (ys < h * crown) | (ys > h * 0.9) & (light(a) > 45) & False
    if trunk > 0:
        m &= ~((ys > h * (crown - 0.16)) & (np.abs(xs - w / 2) < w * trunk))
    return m


def dusk(a, m, colours, lo, hi, name, glow=0.0):
    """The Long Dusk's look: greyed violet all over, the leaves in `colours`, and a few that glow."""
    out = a.copy()
    grey = light(a)
    tint = np.stack([grey * 0.80 + 6, grey * 0.72 + 3, grey * 0.98 + 12], -1)
    on = a[..., 3] > 0
    out[on, :3] = np.clip(tint * 0.75 + a[..., :3] * 0.13, 0, 255)[on].astype(int)
    if m.any():
        out[m] = paint(a, m, colours, lo, hi)[m]
        if glow:
            out = specks(out, m, GLOWS, glow, 11)
    save(out, "long_dusk", name)


def tree(name, crown, trunk, fall):
    a = load("environment/forest/%s.png" % name)
    m = leaves_of(a, crown, trunk)
    lo, hi = np.percentile(light(a)[m], [4, 97])
    if name == "tree_young":
        m |= (a[..., 3] > 0) & (np.mgrid[0:a.shape[0], 0:a.shape[1]][0] < a.shape[0] * crown) & (a[..., 0] > 90) & (a[..., 1] < a[..., 0] * 0.74)
        save(paint(a, m, BLOSSOM, lo, hi), "spring", name)
    else:
        s = paint(a, m, SPRING, lo, hi)
        save(specks(s, m, [(236, 226, 214), (226, 178, 190)], 0.025 if name != "oak_large" else 0.0, 3), "spring", name)
    save(paint(a, m, SUMMER, lo, hi), "summer", name)
    save(paint(a, m, fall, lo, hi), "autumn", name)
    w = paint(cool(a, a[..., 3] > 0, 0.3), m, WINTER, lo, hi)
    save(caps(w, 2, 5), "winter", name)
    dusk(a, m, {"oak_large": UMBRA, "tree_tall": UMBRA, "tree_round": MURK, "tree_young": WITHER}.get(name, WITHER), lo, hi, name, 0.006)


def plant(path, name, fall, blossom=0.0):
    a = load(path)
    m = olive(a)
    if not m.any():
        m = a[..., 3] > 0
    lo, hi = np.percentile(light(a)[m], [3, 97])
    hi = max(hi, lo + 30)
    s = paint(a, m, SPRING, lo, hi)
    if blossom:
        s = specks(s, m, [(236, 226, 214), (226, 178, 190), (226, 200, 110)], blossom, 7)
    save(s, "spring", name)
    save(paint(a, m, SUMMER, lo, hi), "summer", name)
    save(paint(a, m, fall, lo, hi), "autumn", name)
    save(caps(paint(a, m, FROST, lo, hi), 1, 5, 0.75), "winter", name)
    dusk(a, m, WITHER if fall in (CRIMSON, RUSSET) else MURK if fall is STRAW else UMBRA, lo, hi, name, 0.012)


def solid(path, name, mossy):
    a = load(path)
    if mossy:
        m = olive(a)
        lo, hi = np.percentile(light(a)[m], [3, 97])
        for season, col in (("spring", SPRING), ("summer", SUMMER)):
            p = paint(a, m, col, lo, hi)
            out = a.copy()
            out[..., :3] = np.where(m[..., None], (a[..., :3] * 0.55 + p[..., :3] * 0.45).astype(int), a[..., :3])
            save(out, season, name)
    save(caps(cool(a, a[..., 3] > 0), 3 if a.shape[0] > 24 else 2, 5), "winter", name)
    dusk(a, np.zeros(a.shape[:2], bool), UMBRA, 0, 1, name)


def ground():
    a = load("tilesets/forest/forest_grass_dirt_16.png")
    r, g = a[..., 0], a[..., 1]
    grass = g > r * 0.76
    # [grass colours, dirt colours], dark to light
    looks = {
        "spring": ("1c3327 27452f 335639 406543 4f764c 678b58", "33231a 45301f 553b28 644834 775a42 8d7257"),
        "summer": ("1c3016 2a431c 385623 47672b 587834 738f45", "38271a 4b3420 5f4329 725233 866543 a18257"),
        "autumn": ("2a2010 3f3017 55421f 6a5429 7f6733 99803f", "2e1a12 41241a 522f21 633c2a 764b36 8d6148"),
        "long_dusk": ("15121f 1f1b2e 2b263e 38324f 48415f 5d5576", "130e14 1f1720 2c212c 3b2d39 4e3d4a 6a5663"),
        "winter": ("8fa3bb a3b6cb b6c7d9 c6d5e3 d5e1ec e8f0f7", "4d5a6e 5a687d 68778d 76869c 8797ac a3b2c4"),
    }
    # the full grass tile has a darker last row, which shows as a grid on pale ground: level it
    full = a[48:64, 0:16].astype(float)
    row = light(full).mean(1)
    lift = np.tile((row.mean() - row)[:, None], (4, 64))
    a = np.clip(a + (lift * grass)[..., None] * np.array([1, 1, 1, 0]), 0, 255).astype(int)
    lum = light(a)
    for season, (gs, ds) in looks.items():
        lo, hi = np.percentile(lum[grass], [1, 99.5])
        out = paint(a, grass, ramp(gs), lo, hi)
        lo, hi = np.percentile(lum[~grass], [1, 99.5])
        save(paint(out, ~grass, ramp(ds), lo, hi), season, "forest_grass_dirt_16")


def fort():
    a = load("fort/fort.png")
    out = cool(a, a[..., 3] > 0, 0.2)
    regions = json.load(open(os.path.join(ROOT, "data/world/fort_art.json")))
    boxes = []

    def walk(v):
        if isinstance(v, dict):
            for x in v.values():
                walk(x)
        elif isinstance(v, list):
            if len(v) >= 4 and all(isinstance(q, (int, float)) for q in v[:4]):
                boxes.append([int(q) for q in v[:4]])
            else:
                for x in v:
                    walk(x)
    walk(regions)
    rng = random.Random(9)
    for x, y, w, h in boxes:
        out[y:y + h, x:x + w] = caps(out[y:y + h, x:x + w], 2, x + y, 0.9)
    # a thin drift on the lit boards
    lum = light(a)
    ys, xs = np.where((a[..., 3] > 0) & (lum > np.percentile(lum[a[..., 3] > 0], 72)))
    for y, x in zip(ys, xs):
        if rng.random() < 0.4:
            out[y, x, :3] = (190, 206, 222)
    save(out, "winter", "fort")
    return len(boxes)


def main():
    for n, (crown, trunk, fall) in TREES.items():
        tree(n, crown, trunk, fall)
    for n, fall in PLANTS.items():
        plant("environment/forest/%s.png" % n, n, fall, 0.05 if n in ("bush_round", "shrub_leafy") else 0.0)
    for n in SOLID:
        solid("environment/forest/%s.png" % n, n, n in MOSSY)
    for f in sorted(os.listdir(os.path.join(ART, "environment/pond"))):
        if f.endswith(".png"):
            n = f[:-4]
            fall = POND[n.rsplit("_", 1)[0]]
            if fall is None:
                solid("environment/pond/" + f, n, False)
            else:
                plant("environment/pond/" + f, n, fall)
    for i in range(1, 10):
        plant("environment/tall_grass/tall_grass_%d.png" % i, "tall_grass_%d" % i, STRAW, 0.03 if i > 6 else 0.0)
    for i in range(1, 5):
        plant("environment/tall_grass/stubble_%d.png" % i, "stubble_%d" % i, STRAW)
    for path in ("environment/camp/tent_old", "environment/camp/stump_axe", "environment/camp/log_seat", "environment/camp/firewood_pile",
                 "farming/well", "crafting/workbench"):
        if os.path.exists(os.path.join(ART, path + ".png")):
            solid(path + ".png", os.path.basename(path), False)
        else:
            print("no", path)
    for f in sorted(os.listdir(os.path.join(ART, "environment/graveyard"))):
        if f.endswith(".png"):
            solid("environment/graveyard/" + f, f[:-4], True)
    ground()
    print(fort(), "fort pieces")


if __name__ == "__main__":
    main()
