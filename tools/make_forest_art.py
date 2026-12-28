#!/usr/bin/env python3
"""The wild things of the forest: trees and their stumps, rocks, wood on the ground, bushes, ferns, grass, for every season.
Cut from the sheets in assets/art/environment/forest/source/ (made with OpenArt, ids in ../SOURCE.md); docs/seasons.md "Wild things".

- assets/art/environment/forest/<name>.png           as it is in summer; <name>_b.png, _c: another one of its kind on the same canvas
- assets/art/environment/tall_grass/*.png            38 x 34
- assets/art/seasons/<season>/<name>.png             what looks different then
- assets/art/environment/forest/source/bases.json    where each stands on its picture (read by make_forest_catalog.py)

15 px are a metre (the knight is 27 px). A tree's stump is the foot of that very tree with its rings on top.
Run: python3 tools/make_forest_art.py , python3 tools/make_forest_catalog.py ,
     godot --headless --path . --import , godot --headless --path . --script res://tools/forest_props_builder.gd
"""
import json, os, zlib
import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, "assets/art")
OUT = os.path.join(ART, "environment/forest")
TALL = os.path.join(ART, "environment/tall_grass")
SRC = os.path.join(OUT, "source")
INK = (22, 16, 14)
SEASONS = ("spring", "autumn", "winter", "long_dusk")  # summer is the usual picture
bases = {}


def ramp(s):
    return np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in s.split()], float)


FRESH = ramp("16261a 27402a 44643a 648648 8fae5c b9cd7c")
APPLE = ramp("1b2a18 34491f 566f2c 7d963a a9ba55 d0d784")
BLOSSOM = ramp("3a2430 6b4552 a0707c c99aa2 e4c2c4 f5e4e0")
RUSSET = ramp("26120c 45200f 6c3417 93501f b5702f cf9650")
GOLD = ramp("2b1d0c 543714 85591c b07d28 cf9f3e e6c76a")
CRIMSON = ramp("250f10 47191a 702824 963e2c b55d3c cd8a5a")
YELLOW = ramp("2f240e 5a4518 8b6d22 b69434 d3b651 e7d483")
STILL = ramp("1a2413 2f3d1c 4b5a28 6b7a38 8f9850 b2b56e")
STRAW = ramp("211a10 3c301a 5f4e2a 857041 a99260 c9b88a")
BROWN = ramp("1d1410 34241a 523a28 72553b 93744f b3976f")
FROST = ramp("2a2a2e 44464a 676b6e 8f9698 b9c3c8 dfe8ee")
UMBRA = ramp("0d0a14 1c1628 2d2440 43365c 5e4d7a 82709c")
WITHER = ramp("120c12 251824 3a2636 54394c 725064 967086")
LUSH = ramp("1a2812 2c4018 466226 678436 8ca44c b3c270")
DEEP = ramp("17251a 263c20 3e5a2a 5a7838 7e9850 a6b878")
GLOWS = [(142, 96, 214), (108, 206, 196), (196, 120, 220)]


def light(c):
    return c[..., 0] * 0.3 + c[..., 1] * 0.59 + c[..., 2] * 0.11


def rng(name):
    return np.random.default_rng(zlib.crc32(name.encode()))


def noise(shape, cell, r):
    g = r.random((shape[0] // cell + 3, shape[1] // cell + 3))
    y, x = np.mgrid[0:shape[0], 0:shape[1]] / cell
    return nd.map_coordinates(g, [y, x], order=1)


# ---------------------------------------------------------------- the sheets

def sheet(name):
    """Colours 0..255 and how solid 0..1."""
    a = np.asarray(Image.open(os.path.join(SRC, name + ".png")).convert("RGBA")).astype(float)
    if a[..., 3].min() < 40:  # it came with its background taken out (what glows round things is thrown away)
        return np.concatenate([a[..., :3], (a[..., 3:] > 225) * 1.0], -1)
    bg = np.median(a[:12, :, :3].reshape(-1, 3), 0)
    like = (np.abs(a[..., :3] - bg).max(-1) < 13) & (np.ptp(a[..., :3], axis=-1) < 9)
    lab, n = nd.label(like)
    big = nd.sum(like, lab, range(n + 1)) > 14
    off = big[lab]
    # the blurred rim where a thing meets the grey
    lum = light(a)
    off |= nd.binary_dilation(off, iterations=2) & (np.ptp(a[..., :3], axis=-1) < 22) & (np.abs(lum - bg.mean()) < 34)
    a[..., 3] = ~off
    return a


def cells(a, rows, cols):
    """Each thing of a strict grid, by where its middle is: (row, col) -> slices."""
    on = a[..., 3] > 0
    lab, n = nd.label(nd.binary_dilation(on, iterations=5))
    boxes = {}
    for i, s in enumerate(nd.find_objects(lab), 1):
        if ((lab[s] == i) & on[s]).sum() < 120:
            continue
        key = int((s[0].start + s[0].stop) / 2 / on.shape[0] * rows), int((s[1].start + s[1].stop) / 2 / on.shape[1] * cols)
        b = boxes.setdefault(key, [9999, 9999, 0, 0, []])
        b[0], b[1], b[2], b[3] = min(b[0], s[0].start), min(b[1], s[1].start), max(b[2], s[0].stop), max(b[3], s[1].stop)
        b[4].append(i)
    out = {}
    for key, (y0, x0, y1, x1, ids) in boxes.items():
        part = a[y0:y1, x0:x1].copy()
        part[..., 3] *= np.isin(lab[y0:y1, x0:x1], ids)
        out[key] = part
    return out


def leafy(a):
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    return (a[..., 3] > 0) & (g > r * 1.03) & (g > b * 1.18)


def small(a, k, thr=0.42, sharp=0.55):
    """Reduced to game pixels. Gives colours, what is solid, how much of each pixel is leaf."""
    h, w = a.shape[:2]
    H, W = max(1, round(h * k)), max(1, round(w * k))
    al = a[..., 3]
    leaf = leafy(a) * al

    def box(v):
        return np.asarray(Image.fromarray(v.astype("float32"), "F").resize((W, H), Image.BOX))
    cover = box(al)
    c = np.stack([box(a[..., i] * al) for i in range(3)], -1) / np.maximum(cover, 0.01)[..., None]
    soft = np.stack([nd.uniform_filter(c[..., i] * cover, 3) for i in range(3)], -1) / np.maximum(nd.uniform_filter(cover, 3), 0.01)[..., None]
    c = np.clip(c + (c - soft) * sharp, 0, 255)
    on = cover > thr
    on &= nd.uniform_filter(on.astype(float), 3) * 9 > 1.5  # no loose dots
    return c, on, box(leaf) / np.maximum(cover, 0.01)


def flat(c, on, n=26):
    """Few colours, as if chosen."""
    if on.sum() < 2:
        return c
    px = Image.fromarray(np.clip(c[on], 0, 255).astype("uint8")[None])
    q = px.quantize(min(n, on.sum()), Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    out = c.copy()
    out[on] = np.asarray(q)[0]
    return out


def tint(c, m, first, second=None, r=None, cell=9, lo=None, hi=None):
    """The leaves `m` in a season's colours, by how light they are; two sets of colours in drifts."""
    if not m.any():
        return c
    lum = light(c)
    lo, hi = np.percentile(lum[m], [2, 98]) if lo is None else (lo, hi)
    t = np.round(np.clip((lum - lo) / max(hi - lo, 12), 0, 1) * 9) / 9 * 5
    i = np.clip(t.astype(int), 0, 4)
    f = (t - i)[..., None]
    a = first[i] * (1 - f) + first[i + 1] * f
    if second is not None:
        b = second[i] * (1 - f) + second[i + 1] * f
        n = noise(m.shape, cell, r) + (r.random(m.shape) - 0.5) * 0.25
        a = np.where((n > 0.52)[..., None], b, a)
    out = c.copy()
    out[m] = a[m]
    return out


def snow(c, on, r, depth=2, amount=1.0, least=3):
    """On whatever looks up and is thick enough to hold it."""
    c = c.copy()
    h, w = on.shape
    waves = nd.gaussian_filter1d(r.random(w + 8), 1.6)
    for x in range(w):
        deep = max(1, depth + int(np.round((waves[x] - 0.5) * 5)))
        y = 0
        while y < h:
            if on[y, x] and (y == 0 or not on[y - 1, x]):
                run = y
                while run < h and on[run, x]:
                    run += 1
                if run - y >= least and r.random() < amount or run - y < least and r.random() < amount * 0.18:
                    n = max(1, min(deep, (run - y + 1) // 2))
                    for i in range(n):
                        c[y + i, x] = (226, 234, 242) if i < n - 1 or n == 1 else (176, 192, 212)
                y = run
            else:
                y += 1
    return c


def cold(c, on, by=0.3):
    g = light(c)[..., None] * np.array([0.93, 1.0, 1.13])
    return np.where(on[..., None], c * (1 - by) + g * by, c)


def dusk(c, on, m, r, colours=UMBRA):
    g = light(c)
    out = np.stack([g * 0.80 + 6, g * 0.72 + 3, g * 0.98 + 12], -1) * 0.75 + c * 0.13
    out = tint(np.where(on[..., None], np.clip(out, 0, 255), c), m, colours)
    if m.any():
        spark = m & (r.random(m.shape) < 0.008)
        out[spark] = np.array(GLOWS)[r.integers(0, 3, spark.sum())]
    return out


# ---------------------------------------------------------------- pictures

def finish(c, on, base, size, shade, n=26):
    """On its canvas with its shadow on the ground. `base`: where it stands in (c, on); `size`: (w, h, bx, by) of the canvas.
    `shade`: ellipses (half width, up, down, how dark, dx)."""
    W, H, bx, by = size
    o = np.zeros((H, W, 4), "uint8")
    y, x = np.mgrid[0:H, 0:W]
    dark = np.zeros((H, W))
    if shade == "own":  # it lies on the ground: its own shape, a little to the right and below
        ys, xs = np.nonzero(on)
        for a, b in ((0, 1), (1, 1), (1, 2)):
            yy, xx = ys + by - base[1] + b, xs + bx - base[0] + a
            ok = (yy >= 0) & (yy < H) & (xx >= 0) & (xx < W)
            dark[yy[ok], xx[ok]] = np.maximum(dark[yy[ok], xx[ok]], 90 if b == 1 else 45)
        shade = []
    for half, up, down, strong, dx in shade:
        d = ((x - bx - dx + 0.5) / half) ** 2 + np.where(y < by, (y - by + 0.5) / max(up, 0.1), (y - by + 0.5) / down) ** 2
        rag = 1 + 0.5 * (noise((H, W), 3, np.random.default_rng(4)) - 0.5)
        dark = np.maximum(dark, (d * rag < 1) * strong)
    o[..., :3] = np.array([10, 9, 14])
    o[..., 3] = dark
    o[dark == 0] = 0
    green = on & (c[..., 1] > c[..., 0] * 1.02) & (c[..., 1] > c[..., 2] * 1.1)
    if green.sum() > 40:  # leaves and wood keep colours of their own
        c = flat(flat(c, green, n // 2), on & ~green, n - n // 2)
    else:
        c = flat(c, on, n)
    oy, ox = by - base[1], bx - base[0]
    ys, xs = np.nonzero(on)
    ys2, xs2 = ys + oy, xs + ox
    ok = (ys2 >= 0) & (ys2 < H) & (xs2 >= 0) & (xs2 < W)
    o[ys2[ok], xs2[ok], :3] = np.clip(c[ys[ok], xs[ok]], 0, 255)
    o[ys2[ok], xs2[ok], 3] = 255
    return Image.fromarray(o)


def keep(im, name, season=None, folder=None):
    d = folder or OUT
    if season:
        d = os.path.join(ART, "seasons", season)
        os.makedirs(d, exist_ok=True)
    im.save(os.path.join(d, name + ".png"))


def foot(on, rows=3):
    """The middle of what touches the ground."""
    ys, xs = np.nonzero(on)
    low = ys.max()
    return int(round(xs[ys > low - rows].mean())), int(low) + 1


# ---------------------------------------------------------------- trees

def slim(a, cx, y0, y1, k, near, far):
    """A trunk made slimmer: from row y0 (not yet) to y1 (all of it), what lies `near` the middle shrinks, what is `far` stays."""
    h, w = a.shape[:2]
    y, x = np.mgrid[0:h, 0:w].astype(float)
    d = np.abs(x - cx)
    full = np.where(d < near, d / k, np.where(d < far, near / k + (d - near) * (far - near / k) / (far - near), d))
    f = np.clip((y - y0) / max(y1 - y0, 1), 0, 1)
    f = f * f * (3 - 2 * f)
    to = np.clip(np.round(cx + np.sign(x - cx) * (d + (full - d) * f)), 0, w - 1).astype(int)
    return a[y.astype(int), to]


def other(a, seed, crown):
    """Another tree of its kind: turned round, its boughs and height a little different; the foot stays."""
    a = a[:, ::-1]
    h, w = a.shape[:2]
    y, x = np.mgrid[0:h, 0:w].astype(float)
    r = np.random.default_rng(seed)
    p = r.random(6) * 6.28
    up = np.clip((crown - y / h) / crown, 0, 1)
    free = np.clip(up * 3, 0, 1)
    sx = x + free * (15 * np.sin(y / 74 + p[0]) + 20 * np.sin(y / 165 + p[1]) + 9 * np.sin(x / 52 + p[2])) + up * up * r.choice([-26, 26])
    sy = y + free * (13 * np.sin(x / 61 + p[3]) + 10 * np.sin(x / 118 + p[4]) + 7 * np.sin(y / 50 + p[5])) - up * h * 0.055
    ok = (sx >= 0) & (sx < w - 1) & (sy >= 0) & (sy < h - 1)
    out = a[np.clip(np.round(sy), 0, h - 1).astype(int), np.clip(np.round(sx), 0, w - 1).astype(int)].copy()
    out[~ok] = 0
    return out


WOOD = {"oak": ((206, 168, 112), (170, 128, 78), (120, 84, 50)), "pale": ((222, 198, 150), (190, 160, 110), (138, 108, 72)), "grey": ((176, 150, 112), (138, 112, 80), (92, 72, 52))}
# name: cell, size, stump, px the axe leaves standing, wood, season colours, share of the crown's height without boughs below, half footprint
TREES = {
    "oak_large": ((0, 0), 0.250, "stump_oak", 10, "oak", (FRESH, None), (RUSSET, GOLD), (15, 10)),
    "tree_round": ((0, 1), 0.232, "stump_cut", 9, "oak", (APPLE, FRESH), (GOLD, STILL), (8, 6)),
    "birch": ((0, 2), 0.220, "stump_birch", 9, "pale", (APPLE, None), (YELLOW, GOLD), (6, 5)),
    "birch_pair": ((0, 3), 0.212, "stump_birches", 8, "pale", (APPLE, None), (YELLOW, GOLD), (9, 6)),
    "tree_tall": ((1, 0), 0.236, "stump_elm", 9, "oak", (FRESH, None), (CRIMSON, RUSSET), (9, 6)),
    "tree_young": ((1, 1), 0.165, "", 4, "pale", (BLOSSOM, None), (RUSSET, CRIMSON), (5, 4)),
    "dead_tree": ((1, 2), 0.225, "stump_dead", 9, "grey", None, None, (10, 8)),
    "dead_trunk_broken": ((1, 3), 0.180, "", 0, "grey", None, None, (12, 9)),
}


def stump_of(c, on, base, cut, wood):
    """The foot of the tree below the axe, and the rings where it went through."""
    top = base[1] - cut
    row = on[top]
    lab, n = nd.label(row)
    out, solid = c.copy(), on.copy()
    solid[:top] = False
    wide = 0
    for i in range(1, n + 1):
        xs = np.nonzero(lab == i)[0]
        if len(xs) < 4 or xs[-1] < base[0] - 30 or xs[0] > base[0] + 30:
            solid[top:top + 3, xs] &= len(xs) >= 4
            continue
        wide = max(wide, len(xs))
        cx, half = (xs[0] + xs[-1]) / 2, len(xs) / 2
        tall = max(2.0, half * 0.46)
        for y in range(int(top - tall) - 1, int(top + tall) + 2):
            for x in range(xs[0], xs[-1] + 1):
                d = ((x - cx) / half) ** 2 + ((y - top) / tall) ** 2
                if d > 1.0:
                    continue
                solid[y, x] = True
                ring = np.sqrt(d) * half
                pale, mid, bark = (np.array(v, float) for v in WOOD[wood])
                if d > (1 - 1.15 / half) ** 2:
                    out[y, x] = bark * (0.8 if y > top else 1.0)
                else:
                    out[y, x] = mid if int(ring + 0.5) % 3 == 1 else pale
                    if half > 5 and abs((x - cx) - (y - top) * 1.6) < 0.7 and x > cx:
                        out[y, x] = bark * 0.8  # a crack
    return out, solid, wide


def trees():
    green, bare = sheet("trees"), sheet("trees_bare")
    G = cells(green, 2, 4)
    H, W = green.shape[:2]
    for name, (cell, k, stump, cut, wood, spring, autumn, half) in TREES.items():
        y0, x0 = cell[0] * H // 2, cell[1] * W // 4
        # both sheets cut at the same place, so the bare boughs lie under their leaves
        box = {"oak_large": (0, 0, 640, 562), "tree_round": (0, 562, 640, 940), "birch": (0, 940, 640, 1330), "birch_pair": (0, 1340, 640, 1792),
               "tree_tall": (636, 0, 1300, 500), "tree_young": (636, 512, 1300, 912), "dead_tree": (636, 916, 1300, 1410), "dead_trunk_broken": (636, 1430, 1300, 1792)}[name]
        a, b = (s[box[0]:box[2], box[1]:box[3]].copy() for s in (green, bare))
        if name == "oak_large":
            a, b = (slim(v, 262, 400, 520, 0.66, 62, 260) for v in (a, b))
        if name == "dead_tree":
            a, b = (slim(v, 1137 - 916, 250, 460, 0.66, 62, 215) for v in (a, b))
        if name == "dead_trunk_broken":
            a, b = (slim(v, 1556 - 1430, -200, -100, 0.70, 70, 125) for v in (a, b))
        kinds = [("", a, b)]
        if spring:
            kinds.append(("_b", *(other(v, zlib.crc32(name.encode()) % 997, 0.86) for v in (a, b))))
        made = []
        for tail, a_, b_ in kinds:
            made.append((tail, small(a_, k, 0.40, 0.7), small(b_, k, 0.27, 0.5)))
        spots = [foot(m[1][1]) for m in made]
        ons = [m[1][1] | m[2][1] for m in made]
        left = max(p[0] - np.nonzero(o)[1].min() for p, o in zip(spots, ons)) + 4
        right = max(np.nonzero(o)[1].max() - p[0] for p, o in zip(spots, ons)) + 5
        up = max(p[1] - np.nonzero(o)[0].min() for p, o in zip(spots, ons)) + 1
        crown = (left + right) / 2
        below = 12 if spring else 7
        size = (left + right, up + below, left, up)
        bases[name] = {"base": [left, up], "oval": [half[0] * 2, half[1]], "cut": cut}
        under = [(half[0] * 1.5, 3, 4.5, 105, 0)]
        full = under + ([(crown * 0.72, min(cut, 7), below - 1, 46, 2)] if spring else [])
        thin = under + ([(crown * 0.62, min(cut, 6), below - 2, 24, 2)] if spring else [])
        for (tail, (c, on, leaf), (bc, bon, bleaf)), base in zip(made, spots):
            r = rng(name + tail)
            m = on & (leaf > 0.22)
            c = np.where(m[..., None], np.clip((c - 50) * 1.14 + 52, 0, 255) * np.array([0.93, 1.05, 0.86]), c)
            keep(finish(c, on, base, size, full, 34), name + tail)
            if spring:
                keep(finish(tint(c, m, *spring, r), on, base, size, full, 34), name + tail, "spring")
                # autumn: turned, and here and there already gone
                gone = m & (noise(on.shape, 5, r) + 0.35 * (r.random(on.shape) - 0.5) > (0.70 if name != "tree_young" else 0.62))
                ac = np.where((gone | ~on)[..., None], bc, tint(c, m, *autumn, r, 11))
                keep(finish(ac, (on & ~gone) | (gone & bon) | (bon & ~on), base, size, full, 38), name + tail, "autumn")
                left_on = m & (noise(on.shape, 6, r) + 0.3 * (r.random(on.shape) - 0.5) > 0.62)
                dc = np.where(left_on[..., None], c, bc)
                don = bon | left_on
                keep(finish(dusk(dc, don, left_on, r, UMBRA if name in ("oak_large", "tree_tall") else WITHER), don, base, size, thin, 30), name + tail, "long_dusk")
            else:
                keep(finish(dusk(bc, bon, m & False, r), bon, base, size, thin, 24), name + tail, "long_dusk")
            keep(finish(snow(cold(bc, bon, 0.2), bon, r, 1 if spring else 2, 0.8, 3), bon, base, size, thin, 30), name + tail, "winter")
            if stump and not tail:
                sc, son, wide = stump_of(c, on, base, cut, wood)
                far = np.abs(np.arange(on.shape[1]) - base[0]) > half[0] + 8
                son[:, far] = False
                ys, xs = np.nonzero(son)
                l, rr = base[0] - xs.min() + 3, xs.max() - base[0] + 4
                sz = (l + rr, base[1] - ys.min() + 6, l, base[1] - ys.min() + 1)
                sh = [((xs.max() - xs.min()) / 2 + 2, 3, 4, 95, 1)]
                bases[stump] = {"base": [sz[2], sz[3]], "hull": min(cut, 8)}
                bases[name]["wide"] = wide
                keep(finish(sc, son, base, sz, sh), stump)
                keep(finish(snow(cold(sc, son), son, r, 2), son, base, sz, sh), stump, "winter")
                keep(finish(dusk(sc, son, son & False, r), son, base, sz, sh), stump, "long_dusk")
                print(stump, "%d px" % wide, sz)
        print(name, size)


# ---------------------------------------------------------------- what lies and grows on the ground

# name: cell of floor.png, width in px (the picture's own), what it does through the year, hull band of its solid foot
FLOOR = {
    "stump_mossy": ((0, 3), 22, "solid", 9), "stump_large": ((0, 4), 33, "solid", 12), "log_large": ((0, 5), 44, "solid", 16),
    "boulder_large": ((1, 0), 30, "solid", 18), "boulder_large_b": ((1, 1), 33, "solid", 0),
    "rock_small": ((1, 2), 17, "solid", 8), "rock_small_b": ((1, 3), 19, "solid", 0), "rock_small_c": ((1, 4), 16, "solid", 0),
    "iron_rock": ((1, 5), 19, "solid", 8),
    "stones": ((2, 0), 12, "solid", 0), "stones_b": ((2, 1), 12, "solid", 0),
    "sticks": ((2, 3), 16, "solid", 0), "sticks_b": ((2, 2), 18, "solid", 0),
    "branch": ((2, 4), 24, "solid", 0), "branch_b": ((2, 5), 23, "solid", 0),
    "mushrooms": ((3, 0), 11, "solid", 0), "mushrooms_b": ((3, 1), 8, "solid", 0),
    "dead_bush": ((3, 2), 25, "solid", 0), "dead_sapling": ((3, 3), 15, "solid", 0),
    "twig_shrub": ((3, 4), 24, "rods", 0), "twig_shrub_large": ((3, 4), 31, "rods", 0),
    "bramble": ((3, 5), 25, "bramble", 0), "bramble_large": ((5 - 1, 5), 41, "bramble", 0),
    "fern": ((4, 1), 24, "fern", 0), "fern_large": ((4, 0), 34, "bracken", 0), "shrub_leafy": ((4, 2), 24, "evergreen", 0),
    "bush_round": ((4, 3), 30, "bush", 0), "bush_round_b": ((4, 4), 31, "bush", 0),
}
RED = lambda c: (c[..., 0] > 110) & (c[..., 1] < c[..., 0] * 0.55)


def floor():
    F = cells(sheet("floor"), 5, 6)
    group = {}
    for name in FLOOR:
        group.setdefault(name[:-2] if name[-2:] in ("_b", "_c") else name, []).append(name)
    for first, names in group.items():
        made = {}
        for n in names:
            cell, w, kind, band = FLOOR[n]
            a = F[cell]
            if first == "boulder_large":
                a = np.asarray([a[int(i / 0.84)] for i in range(int(a.shape[0] * 0.84))])  # sunk a little in the ground
            thin = kind == "rods" or n == "dead_bush"
            c, on, leaf = small(a, w / a.shape[1], 0.2 if thin else 0.3 if kind in ("bramble", "fern", "bracken") or "dead" in n or "branch" in n else 0.42, 0.9 if thin or kind == "solid" else 0.45)
            if kind == "rods":  # what hangs in the air by itself
                lab, k = nd.label(on, np.ones((3, 3)))
                on &= (nd.sum(on, lab, range(k + 1)) > 14)[lab]
            if n == "dead_sapling":
                on[-2:] &= np.abs(np.arange(on.shape[1]) - on.shape[1] * 0.36) < 3
            if n == "twig_shrub_large":
                c, on, leaf = c[:, ::-1], on[:, ::-1], leaf[:, ::-1]
            at = foot(on, 4 if band else 3)
            if kind == "solid" and "dead" not in n:  # it lies there: by its middle
                xs = np.nonzero(on)[1]
                at = int(round((xs.min() + xs.max()) / 2)), at[1]
            made[n] = (c, on, leaf, at)
        pad = 4 if FLOOR[first][2] != "solid" or "dead" in first else 2
        left = max(m[3][0] - np.nonzero(m[1])[1].min() for m in made.values()) + pad
        right = max(np.nonzero(m[1])[1].max() - m[3][0] for m in made.values()) + pad + 1
        up = max(m[3][1] for m in made.values()) + 1
        size = (left + right, up + 4, left, up)
        bases[first] = {"base": [left, up], **({"hull": FLOOR[first][3]} if FLOOR[first][3] else {})}
        for n, (c, on, leaf, base) in made.items():
            kind = FLOOR[n][2]
            r = rng(n)
            m = on & (leaf > 0.45)
            low = np.nonzero(on[max(0, base[1] - 5):base[1]].any(0))[0]
            if first in ("log_large", "branch"):
                low = np.nonzero(on.any(0))[0][2:-2]
            half, dx = (low.max() - low.min()) / 2 + 1.5, (low.max() + low.min()) / 2 - base[0]
            shade = [(half, 3, 4, 95 if kind == "solid" else 74, dx)]
            if first in ("sticks", "branch", "stones", "mushrooms"):
                shade = "own"

            def put(cc, o, season=None, sh=shade, b=base):
                keep(finish(cc, o, b, size, sh, 24), n, season)
            if kind == "bracken":  # the sheet has it as it is in autumn
                was = c
                every = on
                c = tint(c, on, ramp("14210f 263a19 3c5524 557233 76924a 9db46c"))
                m = on
                put(was, on, "autumn")
            elif kind != "solid":
                c = tint(c, m, DEEP if kind == "bramble" else LUSH, DEEP, r, 7)
            put(c, on)
            if kind == "solid":
                put(snow(cold(c, on, 0.25), on, r, 3 if on.shape[0] > 20 else 2, 0.9 if "dead" not in n else 0.35), on, "winter")
                put(dusk(c, on, m, r), on, "long_dusk")
                continue
            put(tint(c, m, FRESH if kind in ("evergreen", "bramble") else APPLE, FRESH, r), on, "spring")
            if kind == "rods":
                put(tint(c, m, GOLD), on, "autumn")
                o = on & ~(m & (r.random(on.shape) < 0.85))
                put(snow(cold(c, o, 0.2), o, r, 1, 0.3), o, "winter")
                put(dusk(c, o, m & o, r, WITHER), o, "long_dusk")
            elif kind in ("fern", "bracken"):
                if kind == "fern":
                    put(tint(c, m, STRAW, BROWN, r, 6), on, "autumn")
                k = 0.62  # beaten down by the snow
                h = on.shape[0]
                rows = np.clip(np.round(h - (h - np.arange(h)) / k), -1, h - 1).astype(int)
                wc, won = tint(c, on, BROWN)[rows], on[rows] & (rows >= 0)[:, None]
                put(snow(cold(wc, won, 0.15), won, r, 1, 0.5), won, "winter")
                put(dusk(c, on, m, r, WITHER), on, "long_dusk")
            elif kind == "bush":
                berries = RED(c) & on
                ac = tint(c, m & ~berries, GOLD if n[-2:] != "_b" else CRIMSON, RUSSET, r, 5)
                put(ac, on, "autumn")
                w = F[(3, 2)]  # bare
                wc, won, _ = small(w, (on.shape[1] - 2) / w.shape[1], 0.33, 0.6)
                wb = foot(won)
                if n[-2:] == "_b":
                    wc, won, wb = wc[:, ::-1], won[:, ::-1], (won.shape[1] - 1 - wb[0], wb[1])
                    haws = won & (r.random(won.shape) < 0.06)
                    wc[haws] = (150, 40, 34)
                put(snow(cold(wc, won, 0.1), won, r, 1, 0.4), won, "winter", b=wb)
                put(dusk(c, on, m, r), on, "long_dusk")
            else:
                put(tint(c, m, STILL, CRIMSON if kind == "bramble" else BROWN, r, 5), on, "autumn")
                put(snow(tint(cold(c, on, 0.3), m, FROST, STILL, r, 4), on, r, 1, 0.7), on, "winter")
                put(dusk(c, on, m, r, WITHER if kind == "bramble" else UMBRA), on, "long_dusk")


# ---------------------------------------------------------------- grass

# cell of grasses.png, width in px
TUFTS = [((0, 0), 11), ((0, 1), 15), ((0, 2), 11), ((0, 3), 14), ((0, 4), 13), ((0, 5), 11), ((1, 0), 11), ((1, 3), 13)]
TUFTS_B = [((0, 2), 12), ((1, 2), 14), ((0, 0), 12), ((1, 3), 13), ((1, 4), 15), ((1, 5), 12), ((1, 1), 12), ((0, 1), 14)]
BIG = [((3, 5), 21), ((4, 4), 21)]  # grass_tuft: bilberry; heather
YOUNG = [((3, 3), 14), ((3, 4), 12)]  # sapling
# tall grass: two clumps grown into one, each (cell, height in px, how far aside)
MEADOW = [[((2, 0), 28, 4), ((2, 3), 24, -7)], [((2, 1), 27, -4), ((2, 0), 22, 7)], [((2, 2), 27, 3), ((2, 1), 22, -6)],
          [((2, 3), 27, -5), ((2, 2), 25, 5)], [((2, 4), 28, 5), ((2, 0), 23, -6)], [((2, 0), 25, -6), ((2, 4), 22, 6)],
          [((2, 5), 28, -3), ((2, 2), 21, 7)], [((3, 0), 25, 4), ((2, 1), 22, -6)], [((3, 1), 27, -3), ((2, 3), 22, 7)]]
SHORN = [((4, 0), 17), ((4, 1), 24), ((4, 2), 24), ((4, 3), 19)]


def flowers(c, on, leaf):
    """Petals: neither leaf nor straw."""
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    return on & (leaf < 0.5) & ((np.minimum(r, b) > g * 1.05) & (np.maximum(r, b) > 80) | (r > 170) & (g > 110) & (b < 90) | (np.minimum(np.minimum(r, g), b) > 140))


def blades(names, parts, size, folder=None, tuft=True):
    c, on, leaf, base = parts
    r = rng(names)
    leaf = np.where((c[..., 1] > c[..., 0]) & (c[..., 1] > c[..., 2] * 1.05), 1.0, leaf)
    petals = flowers(c, on, leaf)
    m = on & ~petals
    lum = light(c)
    straw = m & (leaf < 0.35) & (lum > 70)
    ink = m & (lum < 34)
    green = m & ~straw
    low = np.nonzero(on[max(0, base[1] - 3):base[1]].any(0))[0]
    shade = [((low.max() - low.min()) / 2 + 1.5, 2, 3, 66, (low.max() + low.min()) / 2 - base[0])]
    c = tint(c, green, LUSH, DEEP, r, 7)
    keep(finish(c, on, base, size, shade, 20), names, None, folder)
    keep(finish(tint(c, green, FRESH, APPLE, r, 7), on, base, size, shade, 20), names, "spring")
    seed = np.where(petals[..., None], BROWN[4], c)
    keep(finish(tint(seed, green, STRAW, STILL, r, 6), on, base, size, shade, 20), names, "autumn")
    w = tint(seed, on, STRAW)
    keep(finish(snow(cold(w * 0.92 + 14, on, 0.35), on, r, 1 if tuft else 2, 0.5, 2), on, base, size, shade, 18), names, "winter")
    keep(finish(dusk(c, on, on, r, UMBRA if tuft else WITHER), on, base, size, shade, 16), names, "long_dusk")


def grass():
    S = cells(sheet("grasses"), 5, 6)

    def one(cell, w=0, h=0):
        a = S[cell]
        c, on, leaf = small(a, w / a.shape[1] if w else h / a.shape[0], 0.27, 0.5)
        return c, on, leaf, foot(on)

    def pair(first, both):
        left = max(m[3][0] - np.nonzero(m[1])[1].min() for m in both) + 4
        right = max(np.nonzero(m[1])[1].max() - m[3][0] for m in both) + 5
        up = max(m[3][1] for m in both) + 1
        bases[first] = {"base": [left, up]}
        for tail, m in zip(("", "_b"), both):
            blades(first + tail, m, (left + right, up + 3, left, up))
    for i, (p, q) in enumerate(zip(TUFTS, TUFTS_B), 1):
        pair("grass_clump_%d" % i, [one(p[0], p[1]), one(q[0], q[1])])
    pair("grass_tuft", [one(*p) for p in BIG])
    for tail, (cell, w) in zip(("", "_b"), YOUNG):
        c, on, leaf, base = one(cell, w)
        n = "sapling" + tail
        size = (26, 27, 13, 24)
        sh = [(4, 1.5, 2.5, 80, 0)]
        m = on & (leaf > 0.45)
        r = rng(n)
        c = tint(c, m, LUSH)
        bases["sapling"] = {"base": [13, 24]}
        keep(finish(c, on, base, size, sh), n)
        keep(finish(tint(c, m, APPLE), on, base, size, sh), n, "spring")
        keep(finish(tint(c, m, GOLD, RUSSET, r, 4), on, base, size, sh), n, "autumn")
        keep(finish(dusk(c, on, m, r), on, base, size, sh), n, "long_dusk")
        a = cells(sheet("floor"), 5, 6)[(3, 3)]
        wc, won, _ = small(a, 19 / a.shape[0], 0.33)
        won[-2:] = won[-2:] & (np.abs(np.arange(won.shape[1]) - foot(won)[0]) < 2)
        keep(finish(snow(cold(wc, won, 0.15), won, r, 1, 0.3), won, foot(won), size, sh), n, "winter")
    for i, clumps in enumerate(MEADOW, 1):
        H, W = 34, 38
        c, on, leaf = np.zeros((H, W, 3)), np.zeros((H, W), bool), np.zeros((H, W))
        for cell, h, aside in reversed(clumps):
            cc, o, l, b = one(cell, h=h)
            ys, xs = np.nonzero(o)
            y2, x2 = ys + 31 - b[1], xs + 19 + aside - b[0]
            ok = (y2 >= 0) & (x2 >= 2) & (x2 < W - 2)
            c[y2[ok], x2[ok]], on[y2[ok], x2[ok]], leaf[y2[ok], x2[ok]] = cc[ys[ok], xs[ok]], True, l[ys[ok], xs[ok]]
        blades("tall_grass_%d" % i, (c, on, leaf, (19, 31)), (W, H, 19, 31), TALL, False)
    for i, (cell, w) in enumerate(SHORN, 1):
        blades("stubble_%d" % i, one(cell, w), (38, 34, 19, 31), TALL)


def forage():
    """What can be gathered in its season, as it grows (Forage)."""
    F, S = cells(sheet("floor"), 5, 6), cells(sheet("grasses"), 5, 6)
    for name, a, w, colours, petal in (("mushrooms", F[(3, 0)], 12, None, None), ("penny_bun", F[(3, 0)][:, ::-1], 14, None, (196, 140, 82)), ("bilberries", S[(3, 5)], 19, LUSH, None),
                                       ("primrose", S[(0, 5)], 14, FRESH, (236, 214, 118)), ("wild_garlic", S[(0, 5)][:, ::-1], 14, DEEP, (240, 240, 232))):
        c, on, leaf = small(a, w / a.shape[1], 0.32, 0.8)
        base = foot(on)
        if colours is not None:
            petals = flowers(c, on, leaf) if name != "bilberries" else on & (c[..., 2] > c[..., 1])
            c = tint(c, on & ~petals, colours)
            if petal:
                petals |= nd.binary_dilation(petals) & on & (rng(name).random(on.shape) < 0.5)
                c[petals] = petal
            else:
                c[petals] = (72, 78, 140)
        elif petal:
            cap = on & (c[..., 0] > c[..., 1] * 1.35)
            c = np.where(cap[..., None], np.clip(light(c)[..., None] / 70 * np.array(petal), 0, 235), c)
        W, H = on.shape[1] + 6, base[1] + 4
        ys = np.nonzero(on[-3:].any(0))[0]
        im = finish(c, on, base, (W, H, W // 2, base[1] + 1), [((ys.max() - ys.min()) / 2 + 1.5, 2, 3, 70, 0)], 20)
        im.save(os.path.join(ART, "seasons/forage", name + ".png"))


if __name__ == "__main__":
    for s in os.listdir(os.path.join(ART, "seasons")):  # what was there before
        for f in os.listdir(os.path.join(ART, "seasons", s)) if s != "forage" and "." not in s else []:
            if f.endswith(".png") and (os.path.exists(os.path.join(OUT, f)) or os.path.exists(os.path.join(TALL, f))):
                os.remove(os.path.join(ART, "seasons", s, f))
    trees()
    floor()
    grass()
    forage()
    json.dump(bases, open(os.path.join(SRC, "bases.json"), "w"), indent=1, default=int)
