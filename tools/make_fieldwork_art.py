#!/usr/bin/env python3
"""The pictures of the field work (docs/farm.md "The work"): tools as icons and in the hand, crops, seeds and dishes as icons, the plough ox, baskets,
sacks and sheaves, the handcart from eight sides, and the stages of the crops in the hunter's own field.
From two sheets made with OpenArt (assets/art/farming/source: tools_sheet, ox_goods_sheet; SOURCE.md); the cart is a little solid model.
python3 tools/make_fieldwork_art.py"""
import json, os
import numpy as np
import scipy.ndimage as nd
from PIL import Image
import make_farm_art as F

ITEMS = os.path.join(F.HERE, "assets/art/items")
OUT = F.OUT
INK = (26, 17, 13)


def box_small(rgba, w, h):
    pre = np.concatenate([rgba[..., :3] * rgba[..., 3:], rgba[..., 3:]], -1)
    ch = [np.asarray(Image.fromarray((np.clip(pre[..., i], 0, 1) * 255).astype("uint8")).resize((w, h), Image.BOX)).astype(float) / 255 for i in range(4)]
    return np.stack(ch[:3], -1) / np.maximum(ch[3], 1e-3)[..., None], ch[3]


def fine(a, size, lift=1.18, thr=0.34, iron=1.45, dull=0.9, ink=True):
    """Made small with clean edges: its own black rim is left out, and one dark line put round it at the new size."""
    k = size / max(a.shape[:2])
    w, h = max(1, round(a.shape[1] * k)), max(1, round(a.shape[0] * k))
    rgb = np.clip(a[..., :3], 0, 1)
    solid = np.concatenate([rgb, (a[..., 3] * (rgb.max(-1) > 0.09))[..., None]], -1)
    c, al = box_small(solid, w, h)
    c = np.clip((c - 0.42) * 1.25 + 0.42, 0, 1)
    grey = c.mean(-1, keepdims=True)
    metal = (np.ptp(c, axis=-1) < 0.10) & (grey[..., 0] < 0.62)  # iron must show against dark slots
    c = np.where(metal[..., None], np.clip(c * iron + 0.05, 0, 0.86), c * lift)
    grey = c.mean(-1, keepdims=True)
    c = np.clip(grey + (c - grey) * dull, 0, 1)
    c = np.round(c * 18) / 18
    o = np.zeros((h + 2, w + 2, 4), "uint8")
    o[1:-1, 1:-1, :3] = np.clip(c, 0, 1) * 255
    o[1:-1, 1:-1, 3] = (al > thr) * 255
    o[o[..., 3] == 0] = 0
    return rim(o) if ink else Image.fromarray(o)


def rim(o):
    s = o[..., 3] > 0
    g = np.zeros_like(s)
    g[1:] |= s[:-1]; g[:-1] |= s[1:]; g[:, 1:] |= s[:, :-1]; g[:, :-1] |= s[:, 1:]
    o = o.copy()
    o[g & ~s] = (*INK, 255)
    return Image.fromarray(o)


def squared(p, side):
    """In the middle of a square picture, so every slot shows it the same."""
    im = Image.new("RGBA", (side, side))
    im.paste(p, ((side - p.width) // 2, (side - p.height) // 2))
    return im


# ---------------------------------------------------------------- the sheets, cut up

TOOLS = [["axe", "pickaxe", "hoe", "shovel"], ["sickle", "scythe", "flail", "hay_fork"], ["bucket", "bucket_empty", "seed_basket", "basket"], ["basket_roots", "basket_green", "sack", "sheaf"]]
GOODS = [["walk0", "walk1", "walk2", "walk3", "walk4", "walk5"], ["stand", "low", "graze", "chew", "tail", "lie"], ["wheat", "pumpkin", "pea", "bean", "onion", "kale"],
         ["flax", "apple", "wheat_seeds", "pumpkin_seeds", "pea_seeds", "bean_seeds"], ["onion_seeds", "kale_seeds", "flax_seeds", "wheat_bread", "pumpkin_soup", "linen_cloth"]]


def cut_up(a, on, names):
    H, W = on.shape
    lab, _ = nd.label(nd.binary_dilation(on, iterations=3))
    parts = {}
    for i, s in enumerate(nd.find_objects(lab), 1):
        if ((lab[s] == i) & on[s]).sum() < 260:
            continue
        r = int((s[0].start + s[0].stop) / 2 / H * len(names))
        c = int((s[1].start + s[1].stop) / 2 / W * len(names[0]))
        parts.setdefault(names[r][c], []).append(i)
    out = {}
    for name, ids in parts.items():
        m = np.isin(lab, ids) & on
        ys, xs = np.nonzero(m)
        s = np.s_[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        out[name] = np.concatenate([a[s][..., :3], m[s][..., None].astype(float)], -1)
    return out


def sheets():
    t = np.asarray(Image.open(os.path.join(F.SRC, "tools_sheet.png")).convert("RGBA")).astype(float) / 255
    g = F.sheet("ox_goods_sheet")
    return cut_up(t, t[..., 3] > 0.9, TOOLS), cut_up(g, g[..., 3] > 0.5, GOODS)


def turned(a):
    return a[::-1, ::-1]


# ---------------------------------------------------------------- the handcart: a little solid model from eight sides

ROWS = ["south", "south_east", "east", "north_east", "north", "north_west", "west", "south_west"]
CART = 48
WOOD = [(34, 22, 16), (60, 41, 28), (86, 60, 39), (116, 84, 55)]
DARK = [(22, 15, 12), (28, 20, 15), (34, 25, 18), (40, 30, 22)]
STRAW = [(96, 66, 26), (146, 104, 42), (190, 145, 62), (222, 184, 96)]
LINEN = [(96, 86, 72), (140, 128, 108), (180, 168, 146), (210, 200, 178)]
ORANGE = [(104, 44, 16), (158, 72, 22), (200, 102, 32), (222, 136, 56)]
GREEN = [(34, 56, 26), (58, 88, 38), (92, 126, 54), (130, 160, 76)]


class Model:
    def __init__(self):
        self.p, self.n, self.c, self.r = [], [], [], []

    def add(self, pts, normal, ramp, shade=0.0):
        pts = np.asarray(pts, float).reshape(-1, 3)
        self.p.append(pts)
        self.n.append(np.broadcast_to(np.asarray(normal, float), pts.shape).copy())
        self.c.append(np.broadcast_to(np.asarray(shade, float).reshape(-1, 1) if np.ndim(shade) else np.full((1, 1), shade), (len(pts), 1)).copy())
        self.r += [ramp] * len(pts)

    def box(self, a, b, ramp, plank=None):
        a, b = np.array(a, float), np.array(b, float)
        for ax in range(3):
            u, v = [i for i in range(3) if i != ax]
            gu, gv = np.meshgrid(np.arange(a[u], b[u] + 0.01, 0.22), np.arange(a[v], b[v] + 0.01, 0.22))
            for side, at in ((-1, a[ax]), (1, b[ax])):
                q = np.zeros((gu.size, 3))
                q[:, u], q[:, v], q[:, ax] = gu.ravel(), gv.ravel(), at
                nrm = np.zeros(3); nrm[ax] = side
                sh = np.where((q[:, plank] - a[plank]) % 2.4 < 0.55, -1.5, 0.0) if plank is not None and plank != ax else 0.0
                self.add(q, nrm, ramp, sh)

    def ball(self, at, r, ramp, seed=0, rough=0.0, ribs=0):
        k = np.arange(900)
        ph = np.arccos(1 - 2 * (k + 0.5) / 900); th = np.pi * (1 + 5 ** 0.5) * k
        d = np.stack([np.cos(th) * np.sin(ph), np.sin(th) * np.sin(ph), np.cos(ph)], -1)
        rng = np.random.default_rng(seed)
        sh = rng.normal(0, rough, 900) if rough else np.zeros(900)
        if ribs:
            sh = sh - 0.8 * (np.cos(th * ribs) > 0.72)
        self.add(np.array(at) + d * np.array(r), [0, 0, 1], ramp, sh)
        self.n[-1] = d

    def tip(self, angle, z):
        """Everything so far leaned about the axle: over 0 the shafts go up."""
        a = np.radians(angle)
        for i, p in enumerate(self.p):
            q, n = p.copy(), self.n[i].copy()
            x, h = p[:, 0], p[:, 2] - z
            q[:, 0], q[:, 2] = x * np.cos(a) + h * np.sin(a), z + h * np.cos(a) - x * np.sin(a)
            n[:, 0], n[:, 2] = self.n[i][:, 0] * np.cos(a) + self.n[i][:, 2] * np.sin(a), self.n[i][:, 2] * np.cos(a) - self.n[i][:, 0] * np.sin(a)
            self.p[i], self.n[i] = q, n

    def wheel(self, y, r, turned=0.0):
        out = np.sign(y)
        q, th = np.meshgrid(np.arange(0, r - 0.6, 0.25), np.linspace(0, 2 * np.pi, 220, endpoint=False))
        self.add(np.stack([(np.cos(th) * q).ravel(), np.full(q.size, y - out * 0.5), (r + np.sin(th) * q).ravel()], -1), [0, out, 0.3], DARK)
        th = np.linspace(0, 2 * np.pi, 320, endpoint=False)
        for w in (-0.5, 0.0, 0.5):
            for k, sh in ((r, -0.6), (r - 0.5, 0.2), (r - 1.0, 0.5), (1.2, 0.9), (0.7, 0.9), (0.2, 0.9)):
                self.add(np.stack([np.cos(th) * k, np.full(320, y + w), r + np.sin(th) * k], -1), [0, out, 0.5], WOOD, sh)
        for s in range(3):
            k = np.linspace(-r + 0.5, r - 0.5, 90)
            a = s * np.pi / 3 + turned
            for d in (-0.3, 0.3):
                self.add(np.stack([np.cos(a) * k - np.sin(a) * d, np.full(90, y + out * 0.1), r + np.sin(a) * k + np.cos(a) * d], -1), [0, out, 0.5], WOOD, 0.6)

    def draw(self, row, size=CART, foot=30):
        turn = row * np.pi / 4  # south first, then towards the east
        fx = np.array([np.sin(turn), np.cos(turn)])  # forward on the ground: right, and toward us
        side = np.array([-np.cos(turn), np.sin(turn)])
        p, n = np.concatenate(self.p), np.concatenate(self.n)
        shade = np.concatenate(self.c)[:, 0]
        gx = p[:, 0] * fx[0] + p[:, 1] * side[0]; gy = p[:, 0] * fx[1] + p[:, 1] * side[1]
        nx = n[:, 0] * fx[0] + n[:, 1] * side[0]; ny = n[:, 0] * fx[1] + n[:, 1] * side[1]
        X = gx + size / 2; Y = foot + gy * 0.62 - p[:, 2] * 0.88
        near = gy * 0.8 + p[:, 2] * 0.6
        light = 1.35 + 1.15 * (0.75 * n[:, 2] + 0.32 * ny - 0.38 * nx) + shade
        S = 3
        buf = np.zeros((size * S, size * S, 4)); order = np.argsort(near)
        xi, yi = (X * S).astype(int), (Y * S).astype(int)
        ok = (xi >= 0) & (yi >= 0) & (xi < size * S - 1) & (yi < size * S - 1)
        ramps = {id(r): np.array(r, float) / 255 for r in {id(q): q for q in self.r}.values()}
        ids = np.array([id(q) for q in self.r])
        col = np.zeros((len(p), 3))
        for i, r in ramps.items():
            m = ids == i
            col[m] = r[np.clip(np.round(light[m]), 0, 3).astype(int)]
        order = order[ok[order]]
        for dy in (0, 1):
            for dx in (0, 1):
                buf[yi[order] + dy, xi[order] + dx, :3] = col[order]
                buf[yi[order] + dy, xi[order] + dx, 3] = 1
        c, al = box_small(buf, size, size)
        o = np.zeros((size, size, 4), "uint8")
        o[..., :3] = np.clip(np.round(c * 20) / 20, 0, 1) * 255
        o[..., 3] = (al > 0.4) * 255
        o[o[..., 3] == 0] = 0
        o = np.asarray(rim(o)).copy()
        ys, xs = np.mgrid[0:size, 0:size] + 0.5  # it stands on the ground: a soft shadow under it
        dx, dy = xs - size / 2, (ys - foot - 0.5) / 0.62
        ahead, across = dx * fx[0] + dy * fx[1], dx * side[0] + dy * side[1]
        under = (np.abs(ahead / 10.5) ** 3 + np.abs(across / 8.5) ** 3 < 1) & (o[..., 3] == 0)
        o[under] = (8, 6, 10, 84)
        return Image.fromarray(o)


def cart(load, held=True, turned=0.0):
    m = Model()
    m.box((-8, -4.4, 5.6), (8, 4.4, 6.6), WOOD, 1)
    for y in (-4.6, 4.6):
        m.box((-8, y - 0.35, 6.4), (8, y + 0.35, 10.4), WOOD, 2)
        m.box((-17, y - 0.45, 6.2), (-7, y + 0.45, 7.2), WOOD)
    m.box((7.6, -4.4, 6.4), (8.3, 4.4, 10.0), WOOD, 1)
    m.box((-8.3, -4.4, 6.4), (-7.6, 4.4, 9.0), WOOD, 1)
    for x in (-7.6, -0.2, 7.0):
        for y in (-5.1, 5.1):
            m.box((x, y - 0.3, 5.4), (x + 0.8, y + 0.3, 11.4), WOOD)
    if load == "sheaves":
        for i, (y, z) in enumerate(((-3, 10), (0, 10.6), (3, 10), (-1.6, 13), (1.8, 13.2))):
            m.ball((0, y, z), (8.6, 2.2, 2.0), STRAW, i, 0.75)
            m.ball((8.4, y, z), (2.0, 2.7, 2.4), STRAW, i + 9, 0.8)
            m.ball((-1, y, z), (0.7, 2.35, 2.2), WOOD, 0)
    elif load == "sacks":
        for i, (x, y, z) in enumerate(((-4, -2.2, 10), (-4, 2.2, 10), (3.6, -2.0, 10), (3.6, 2.2, 10), (0, 0, 13))):
            m.ball((x, y, z), (3.6, 2.6, 2.6), LINEN, i, 0.15)
            m.ball((x + 3.6, y, z + 0.6), (1.0, 1.0, 1.0), LINEN, i, 0.1)
    elif load == "pumpkins":
        for i, (x, y, z) in enumerate(((-4.6, -2.0, 9.6), (-4.4, 2.2, 9.6), (0.4, -2.2, 9.6), (0.2, 2.2, 9.8), (4.8, 0.2, 9.8), (-1.8, 0, 12.4))):
            m.ball((x, y, z), (2.7, 2.7, 2.2), ORANGE, i, 0.12, 6)
            m.ball((x, y, z + 2.2), (0.5, 0.5, 0.8), GREEN, i)
    elif load == "roots":
        for i in range(16):
            m.ball((-6 + (i % 5) * 3.0, -2.6 + (i * 7 % 6), 9.2 + (i % 3) * 0.9), (1.9, 1.7, 1.6), GREEN if i % 3 else ORANGE if i % 2 else LINEN, i, 0.4)
    m.tip(13 if held else -20, 6.4)  # in his hands the shafts are up at his hips; let go, their ends lie on the ground
    m.wheel(-6.2, 6.4, turned); m.wheel(6.2, 6.4, turned)
    return m


# ----------------------------------------------------------------

def crops_for_the_hunter():
    """The same plants as on the farm, five stages of each, a tile wide."""
    sheet = Image.open(os.path.join(OUT, "plants.png")).convert("RGBA")
    where = json.load(open(os.path.join(F.HERE, "data/town/farm_plants.json")))
    many = {"wheat": 3, "barley": 3, "flax": 3, "carrot": 2, "leek": 2, "onion": 2}
    for crop in F.CROPS_1 + F.CROPS_2:
        for stage in range(5):
            im = Image.new("RGBA", (32, 34))
            n = many.get(crop, 1)
            for i in range(n):
                x, y, w, h = where["%s_%d" % (crop, stage)]
                p = sheet.crop((x, y, x + w, y + h))
                if i % 2:
                    p = p.transpose(Image.FLIP_LEFT_RIGHT)
                at = (16 + round((i - (n - 1) / 2) * (5 if n == 3 else 7)) - w // 2, 33 - h - (2 if i % 2 else 0))
                im.alpha_composite(p, (max(at[0], 0), max(at[1], 0)), (0 if at[0] >= 0 else -at[0], 0 if at[1] >= 0 else -at[1]))
            im.save(os.path.join(OUT, "%s_%d.png" % (crop, stage)))


def broad(a):
    """The hoe with its blade half as big again: at 20 px it is what tells a hoe from a stick."""
    grey = (np.ptp(a[..., :3], axis=-1) < 0.09) & (a[..., 3] > 0) & (a[..., :3].max(-1) > 0.05)
    lab, n = nd.label(nd.binary_closing(grey, iterations=2))
    best = 1 + int(np.argmax(nd.sum(grey, lab, range(1, n + 1))))
    m = nd.binary_dilation(lab == best, iterations=3) & (a[..., 3] > 0)
    ys, xs = np.nonzero(m)
    s = np.s_[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    part = np.concatenate([a[s][..., :3], m[s][..., None]], -1)
    big = np.repeat(np.repeat(part, 3, 0), 3, 1)[::2, ::2]
    out = np.zeros((a.shape[0] + part.shape[0], a.shape[1] + part.shape[1], 4))
    out[:a.shape[0], :a.shape[1]] = a
    y, x = ys.min(), xs.min()
    q = big[..., 3] > 0
    out[y:y + big.shape[0], x:x + big.shape[1]][q] = big[q]
    ys, xs = np.nonzero(out[..., 3])
    return out[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def main():
    t, g = sheets()
    t["hoe"] = broad(t["hoe"])
    # tools: a clear icon (20 x 20), and in the hand as long as they are beside a man of 27 px (15 px to the metre)
    for item, name in {"axe": "axe", "pickaxe": "pickaxe", "hoe": "hoe", "shovel": "shovel", "sickle": "sickle", "scythe": "scythe", "flail": "flail", "hay_fork": "hay_fork"}.items():
        a = turned(t[name]) if name == "shovel" else t[name]
        squared(fine(a, 18), 20).save(os.path.join(ITEMS, item + ".png"))
        long = {"axe": 13, "pickaxe": 14, "hoe": 17, "shovel": 16, "sickle": 10, "scythe": 19, "flail": 15, "hay_fork": 18}[item]
        fine(a, long).save(os.path.join(ITEMS, item + "_held.png"))
    squared(fine(t["bucket"], 18), 20).save(os.path.join(ITEMS, "wooden_bucket.png"))
    squared(fine(t["bucket_empty"], 18), 20).save(os.path.join(ITEMS, "wooden_bucket_empty.png"))
    b = fine(t["bucket"], 9)
    held = Image.new("RGBA", (b.width, b.height + 3))
    held.paste(b, (0, 3))
    c = b.width // 2
    for x, y in ((1, 3), (1, 2), (2, 1), (b.width - 2, 3), (b.width - 2, 2), (b.width - 3, 1)) + tuple((x, 0) for x in range(3, b.width - 3)):
        held.putpixel((x, y), (122, 94, 58, 255))
    held.save(os.path.join(ITEMS, "wooden_bucket_held.png"))
    for name in sum(GOODS[2:], []):
        size = {"wheat": 17, "flax": 17, "apple": 13, "onion": 14, "pumpkin": 15, "wheat_bread": 15, "pumpkin_soup": 15, "linen_cloth": 15}.get(name, 14 if name.endswith("_seeds") else 16)
        squared(fine(g[name], size, lift=1.08, iron=1.1), 20 if size > 14 else 16).save(os.path.join(ITEMS, name + ".png"))
    Image.open(os.path.join(ITEMS, "wheat.png")).save(os.path.join(ITEMS, "any_grain.png"))
    # what is carried and what lies about
    up = nd.rotate(np.pad(t["sheaf"], ((60, 60), (60, 60), (0, 0))), 48, reshape=False, order=1)
    up[..., 3] = up[..., 3] > 0.5
    ys, xs = np.nonzero(up[..., 3])
    up = up[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    loads = {"sheaf": (t["sheaf"], 15), "sheaf_up": (up, 15), "basket": (t["basket"], 11), "basket_roots": (t["basket_roots"], 13), "basket_green": (t["basket_green"], 13), "sack": (t["sack"], 12),
             "seed_basket": (t["seed_basket"], 10), "pumpkin": (g["pumpkin"], 9), "flax": (g["flax"], 12), "wheat": (g["wheat"], 9), "apple": (g["apple"], 4)}
    where, x = {}, 0
    strip = Image.new("RGBA", (220, 24))
    for name, (a, size) in loads.items():
        p = fine(a, size, lift=0.96, dull=0.78)
        strip.paste(p, (x, 24 - p.height)); where[name] = [x, 24 - p.height, p.width, p.height]; x += p.width + 1
    strip.crop((0, 0, x, 24)).save(os.path.join(OUT, "loads.png"))
    # the ox: 36 px from muzzle to tail, all frames on one ground line
    frames = GOODS[0] + GOODS[1]
    k = 36.0 / g["stand"].shape[1]
    W, H = 48, 32
    ox = Image.new("RGBA", (W * len(frames), H))
    for i, name in enumerate(frames):
        p = fine(g[name], max(g[name].shape[:2]) * k, lift=0.95, iron=1.0, dull=0.62, thr=0.42)
        ox.paste(p, (i * W + (W - p.width) // 2, H - p.height))
    ox.save(os.path.join(OUT, "ox.png"))
    carts = Image.new("RGBA", (CART * 8, CART * 25))  # five loads, each: four turns of the wheel, then standing by itself
    for j, load in enumerate(("", "sheaves", "sacks", "pumpkins", "roots")):
        for f in range(5):
            m = cart(load, f < 4, -f * np.pi / 12 if f < 4 else 0.2)
            for row in range(8):
                carts.paste(m.draw(row), (row * CART, (j * 5 + f) * CART))
    carts = carts.quantize(96, Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE)
    carts.save(os.path.join(OUT, "handcart.png"))
    json.dump({"loads": where}, open(os.path.join(F.HERE, "data/town/field_loads.json"), "w"))
    crops_for_the_hunter()


if __name__ == "__main__":
    main()
