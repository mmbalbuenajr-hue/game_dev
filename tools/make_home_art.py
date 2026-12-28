#!/usr/bin/env python3
"""The house: walls, floors, doors, rugs (drawn here, to the tile) and the furniture (PixelLab sheets in
assets/art/home/source/, see SOURCE.md) into assets/art/home/home.png, where each picture lies into
data/home/art.json (name -> [x, y, w, h]) and the bag's icons (assets/art/items/<id>.png)."""
import json, os, random
import numpy as np
from PIL import Image
from make_kitchen_art import parts as kitchen_parts, FIRE as KITCHEN_FIRE
import make_house_sheets as sheets
from make_house_art import STUFF
from make_trade_art import trade_parts, small_pictures
from make_house_art import house_parts, roofs
from make_pasture_art import pasture_parts, pasture_icons
from make_farm_art import snowed, farm_parts
from make_fence_art import fence_parts
from make_quarter_art import quarter_parts, jewel_icons
from make_fort_art import Pic, hx, stake, BARK, MOSS, TIP, WOOD, IRON, CLEAR

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(HERE, "assets/art/home/source")
T, H = 16, 32
LOW = 9            # a front wall cut down to let us look in (Home.LOW)
OAK = [hx(c) for c in ("140c08", "23150d", "332014", "452c1b", "573823", "6b472d")]
BEAM = [hx(c) for c in ("120b07", "1f130c", "2d1c12", "3d2718", "4f3420", "644329")]
STONE = [hx(c) for c in ("1b1c1c", "2e2f2e", "434442", "555652", "686963", "7b7b73")]
GREEN = [hx(c) for c in ("1d2418", "2c3823", "3b4a2d", "4e5e39", "8a7a45", "b39a5c")]
AMBER = [hx(c) for c in ("7a4416", "c9782a", "eeae4e", "ffe09a")]

# name -> (sheet, cell size, index)
PIECES = {
    "wall_torch": ("small", 32, 0), "wall_shelf": ("small", 32, 2), "cloth_shelf": ("small", 32, 3), "herbs": ("small", 32, 4),
    "antlers": ("small", 32, 5), "shield_plaque": ("small", 32, 6), "banner": ("small", 32, 7), "stool": ("small", 32, 9),
    "basket": ("small", 32, 10), "potted_herb": ("small", 32, 12), "wash_stand": ("small", 32, 16), "broom": ("small", 32, 17),
    "sausages": ("small", 32, 18), "straw_bed": ("small", 32, 21), "books": ("small", 32, 23),
    "double_bed": ("big", 64, 0), "bookshelf": ("big", 64, 2), "dresser": ("big", 64, 3), "counter": ("big", 64, 6),
    "hearth": ("big", 64, 7),
    "crate": ("mansized", 32, 0), "crate_plain": ("mansized", 32, 1), "barrel": ("mansized", 32, 2), "chest": ("mansized", 32, 3),
    "chest_open": ("mansized", 32, 4), "chair_front": ("mansized", 32, 5), "chair_back": ("mansized", 32, 6),
    "chair_side": ("mansized", 32, 7), "armour_stand": ("mansized", 32, 8), "weapon_rack": ("mansized", 32, 9),
    "wash_tub": ("mansized", 32, 10), "spinning_wheel": ("mansized", 32, 11), "nightstand": ("mansized", 32, 12),
    "anvil": ("mansized", 32, 13), "grain_sacks": ("mansized", 32, 14), "keg": ("mansized", 32, 15), "veg_crate": ("mansized", 32, 16),
    "cauldron": ("mansized", 32, 17), "candle_stand": ("mansized", 32, 18), "round_table": ("mansized", 32, 19),
    "bucket": ("mansized", 32, 20), "log_stack": ("mansized", 32, 21), "sword_barrel": ("mansized", 32, 22), "churn": ("mansized", 32, 23),
    "table_laid": ("front", 64, 0), "table": ("front", 64, 1), "bench": ("front", 64, 2), "single_bed": ("front", 64, 10),
    "wardrobe": ("front", 64, 12), "desk": ("front", 64, 13), "bear_rug": ("front", 64, 15),
}


# How big each piece stands next to the knight (27 px tall, 15 px to the metre): [w, h]. The sheets came out
# man-high; squeeze() takes out the rows and columns nobody misses, so the pixels stay crisp.
SIZE = {
    "double_bed": (42, 50), "single_bed": (28, 44), "straw_bed": (30, 21), "table": (54, 29), "round_table": (21, 21), "bench": (48, 14),
    "chair_front": (13, 21), "chair_side": (12, 21), "chair_back": (13, 20), "stool": (14, 13), "nightstand": (14, 20), "desk": (40, 32),
    "spinning_wheel": (21, 22), "bear_rug": (46, 46),
    "counter": (52, 27), "cauldron": (18, 19), "wash_stand": (22, 21), "wash_tub": (22, 17), "churn": (11, 20), "keg": (21, 20),
    "basket": (18, 16), "veg_crate": (22, 17), "grain_sacks": (21, 18), "broom": (13, 23),
    "chest": (23, 18), "chest_open": (23, 23), "crate": (16, 21), "crate_plain": (16, 20), "barrel": (15, 20), "wardrobe": (36, 46),
    "bookshelf": (42, 48), "dresser": (42, 48),
    "hearth": (48, 54), "wall_torch": (10, 21), "candle_stand": (13, 24), "books": (15, 18),
    "wall_shelf": (26, 16), "cloth_shelf": (24, 22), "herbs": (24, 19), "sausages": (24, 22), "antlers": (22, 20),
    "shield_plaque": (23, 22), "banner": (19, 25),
    "armour_stand": (18, 26), "weapon_rack": (25, 24), "sword_barrel": (13, 23), "anvil": (19, 18), "log_stack": (24, 20),
    "bucket": (12, 13), "potted_herb": (14, 20),
}


def squeeze(im, size):
    """Takes out the rows and columns that differ least from the one before, never many side by side."""
    a = np.asarray(im).astype(int)
    for axis, goal in ((0, size[1]), (1, size[0])):
        a = a if axis == 0 else a.transpose(1, 0, 2)
        pen, idx = np.zeros(a.shape[0]), list(range(a.shape[0]))
        while len(idx) > goal:
            b = a[idx]
            on = (b[..., 3] > 0).astype(int)
            rgb = b[..., :3] * on[..., None]
            d = np.abs(rgb[1:] - rgb[:-1]).sum(axis=(1, 2)) + 400 * np.abs(on[1:] - on[:-1]).sum(axis=1)
            d = d / b.shape[1] + pen[idx][1:]
            d[0] += 60
            d[-1] += 60
            k = int(np.argmin(d)) + 1
            pen[max(0, idx[k - 1] - 2):idx[k - 1] + 3] += 25
            idx.pop(k)
        a = a[idx] if axis == 0 else a[idx].transpose(1, 0, 2)
    return Image.fromarray(a.astype("uint8"))


def cut(name):
    im = cell(name)
    return squeeze(im, SIZE[name]) if name in SIZE else im


def cell(name):
    sheet, size, i = PIECES[name]
    im = Image.open(os.path.join(SRC, sheet + ".png")).convert("RGBA")
    cols = im.width // size
    c = im.crop((i % cols * size, i // cols * size, (i % cols + 1) * size, (i // cols + 1) * size))
    return c.crop(c.getbbox())


def pic(w, h, fill=None):
    p = Pic(w, h)
    if fill:
        p.rect(0, 0, w, h, fill)
    return p


def floor_planks(v):
    """16 x 16: three long boards, their joints at different places in the four pictures."""
    rng = random.Random(40 + v)
    p = pic(T, T)
    for b, (y, h) in enumerate(((0, 5), (5, 6), (11, 5))):
        tone = [0, 1, 0, -1, 1, 0][(v * 2 + b) % 6]
        joint = [3, 11, 7, 14][(v + b) % 4] if (v + b) % 2 == 0 else -1
        for j in range(h):
            for i in range(T):
                s = 3 + tone + (1 if j == 0 else 0)
                if j == h - 1:
                    s = 1
                elif i == joint:
                    s = 1
                elif rng.random() < 0.07:
                    s -= 1
                p.put(i, y + j, OAK[max(0, min(5, s))])
        g = rng.randrange(8)
        for i in range(g, g + rng.randrange(4, 8)):
            p.put(i, y + 2 + rng.randrange(2) * 0, OAK[max(0, 2 + tone)])
        if joint > 1:
            p.put(joint - 2, y + 1, OAK[1])
    return p


def floor_stone(v):
    rng = random.Random(60 + v)
    p = pic(T, T, STONE[1])
    slabs = [[(0, 0, 9, 7), (10, 0, 6, 9), (0, 8, 5, 8), (6, 8, 9, 8 - 1)], [(0, 0, 6, 9), (7, 0, 9, 6), (7, 7, 9, 9), (0, 10, 6, 6)],
             [(0, 0, 15, 6), (0, 7, 7, 9), (8, 7, 8, 9)], [(0, 0, 7, 15), (8, 0, 8, 7), (8, 8, 8, 8)]][v]
    for (x, y, w, h) in slabs:
        t = rng.choice([0, 0, 1, -1])
        for j in range(h):
            for i in range(w):
                s = 3 + t + (1 if j == 0 or i == 0 else 0) - (1 if j == h - 1 or i == w - 1 else 0) - (1 if rng.random() < 0.1 else 0)
                p.put(x + i, y + j, STONE[max(1, min(5, s))])
    return p


def rug(w, h, deep, light):
    p = pic(w, h)
    for y in range(h):
        for x in range(w):
            d = min(x - 2, w - 3 - x, y, h - 1 - y)
            if d < 0:                      # fringe at both ends
                if y % 2 == 0 and 1 <= y < h - 1:
                    p.put(x, y, GREEN[5] if x in (1, w - 2) else GREEN[4])
                continue
            c = GREEN[deep]
            if d == 0:
                c = GREEN[0]
            elif d in (1, 5):
                c = GREEN[4]
            elif 2 <= d <= 4:
                c = GREEN[5] if (x + y) % 6 == 0 or (x - y) % 6 == 0 else GREEN[1]
            else:
                u, v = abs(x - (w - 1) / 2) / (w / 2 - 6), abs(y - (h - 1) / 2) / (h / 2 - 6)
                k = u + v
                if 0.86 < k < 1.0 or 0.36 < k < 0.46:
                    c = GREEN[4]
                elif k <= 0.36:
                    c = GREEN[light]
                elif (x * 3 + y * 5) % 11 == 0:
                    c = GREEN[2]
            p.put(x, y, c)
    return p


# ---------------------------------------------------------------- small things on tables and shelves

INK = {".": None, "k": hx("120b07"), "K": hx("2d1c12"), "w": hx("efe3c0"), "W": hx("cdb98c"), "v": hx("9a8560"),
       "r": hx("8c3a2c"), "R": hx("5f241d"), "g": hx("55703f"), "G": hx("34482a"), "b": hx("4b5f80"), "B": hx("2f3c55"),
       "n": hx("7d5636"), "N": hx("543621"), "y": hx("c9a14e"), "s": hx("a9adab"), "S": hx("747a78"), "d": hx("4c5150"),
       "c": hx("b0714f"), "C": hx("7f4b34"), "o": hx("d98a3c"), "O": hx("a85f24"), "l": hx("87a853"), "p": hx("d9a08c"),
       "P": hx("b06d5c"), "m": hx("8a6a4a"), "f": hx("c9ccc6"), "F": hx("8b9594"), "e": hx("e8dcc0")}


def drawn(*rows):
    p = pic(len(rows[0]), len(rows))
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if INK[c]:
                p.put(x, y, INK[c])
    return p.im


CANDLE = drawn(".ww.", ".wW.", ".wW.", ".wW.", "SssS", ".SS.")          # its flame is drawn by the game
BOWL = drawn(".nnnnnn.", "nNNNNNNn", "Nnnnnnn" + "N", ".NnnnNN.", "..kkkk..")
JUG = drawn("..CcC.", ".CkkC.", "..cC..", ".cccCC", "cpccCC", "ccccCC", ".cCCC.", "..kk..")
SPINES = {"book_red": ("r", "R"), "book_green": ("g", "G"), "book_blue": ("b", "B"), "book_brown": ("n", "N")}


def spines(light, dark, n):
    """n books side by side as they stand on a shelf, 9 x 8."""
    p = pic(9, 8)
    for i in range(n):
        top = (0, 1, 0)[i]
        for y in range(top, 8):
            p.put(i * 3, y, INK["k"]); p.put(i * 3 + 1, y, INK[light]); p.put(i * 3 + 2, y, INK[dark])
        for y in (top + 1, 6):
            p.put(i * 3 + 1, y, INK["y"])
        p.put(i * 3 + 1, top, INK["W"])
    return p.im


# What a shelf shows for the items on it: id -> pictures for 1, 2, 3 of them.
def shelf_things():
    out = {}
    for n, (a, b) in SPINES.items():
        out[n] = [spines(a, b, i) for i in (1, 2, 3)]
    out["scrolls"] = [drawn(".........", ".........", ".........", ".........", ".........", "..WwWwv..", ".vwwrwWv.", ".kvWrvvk."),
                      drawn(".........", ".........", "...Wwv...", "..vwrWv..", "..kvrvk..", ".WwwWwwv.", "vwwrwwrWv", "kvvrvvrvk"),
                      drawn("....Wv...", "...vwrv..", "..kWwrvk.", "..WwvWwv.", ".vwrWwrWv", ".WwwWwwvk", "vwwrwwrWv", "kvvrvvrvk")]
    out["great_tome"] = [drawn(".........", ".........", ".........", ".........", "rrrryrrr.", "RRRRyRRRk", "kWwWwWwWk", "RRRRRRRRk"),
                         drawn(".........", "..ggggygg", ".kGGGGyGG", ".kwWwWwWk", "rrrryrrrk", "RRRRyRRRk", "kWwWwWwWk", "RRRRRRRRk"),
                         drawn(".nnnnynn.", ".kNNNyNNk", ".kwWwWwWk", ".kggggygk", "rrrryrrrk", "RRRRyRRRk", "kWwWwWwWk", "RRRRRRRRk")]
    out["pewter_plate"] = [drawn("..ffff..", ".fFSSFf.", "fFSssSFf", "fSssssSS", "fSssssSS", "SFSssSFd", ".SFSSFd.", "..dddd..")]
    out["pewter_cup"] = [drawn("........", "........", "..fffF..", "..fsSS..", "..fsSd..", "..fsSd..", "..sSSd..", "..kddk.."),
                         drawn("........", "........", "fffFfffF", "fsSSfsSS", "fsSdfsSd", "fsSdfsSd", "sSSdsSSd", "kddkkddk")]
    out["clay_jug"] = [drawn("...CcC..", "...kkkC.", "...cC.C.", "..cccCC.", ".cpccCC.", ".cpccCC.", ".ccCCCC.", "..kkkk..")]
    out["wooden_bowl"] = [drawn("........", "........", "........", "........", ".nnnnnn.", "nNNNNNNn", ".NnnnNN.", "..kkkk.."),
                          drawn("........", "........", ".nnnnnn.", "nNNNNNNn", ".NnnnNN.", "nNNNNNNn", ".NnnnNN.", "..kkkk..")]
    return out


def bare(name):
    """The bookshelf and the dresser with nothing on them: only their dark backs."""
    p = pic(1, 1)
    p.im = cut(name).copy()
    px = p.im.load()
    rooms = ((3, 39, 7, 16), (3, 39, 19, 30), (3, 39, 33, 43)) if name == "bookshelf" else ((4, 38, 9, 18), (4, 38, 21, 30))
    rng = random.Random(5)
    for (x0, x1, y0, y1) in rooms:
        for y in range(y0, y1):
            for x in range(x0, x1):
                c = "1b1410" if y < y0 + 2 else "241a14" if y < y1 - 2 else "33241a" if y < y1 - 1 else "4a3322"
                if y1 - 2 > y > y0 + 1 and (x - x0) % 9 == 4 and rng.random() < 0.8:
                    c = "1d1511"
                px[x, y] = tuple(hx(c)[:3]) + (255,)
        for y in (y1, y1 + 1):             # the feet of what stood there, on the board's edge
            for x in range(x0, x1):
                if sum(px[x, y][:3]) < 60:
                    px[x, y] = tuple(OAK[3 if y == y1 else 4][:3]) + (255,)
    return p.im


def table_laid():
    im = cut("table").copy()
    for what, at in ((JUG, (10, 1)), (BOWL, (23, 7)), (CANDLE, (39, 4))):
        im.alpha_composite(what, at)
    return im


def hearth_cold():
    """The hearth with cold logs in it. The game draws the fire (flames.png)."""
    im = cut("hearth").copy()
    px = im.load()
    for y in range(27, 52):
        for x in range(8, 41):
            r, g, b, a = px[x, y]
            if r - b > 40:                 # the fire's glow on the stones round it
                v = int(r * 0.45 + g * 0.3 + b * 0.15)
                px[x, y] = (v, v, int(v * 0.94), 255)
    mouth = {28: 10, 29: 14, 30: 16, 31: 18, 32: 18, 33: 20}
    for y in range(28, 48):
        w = mouth.get(y, 22)
        for x in range(24 - w // 2, 24 + w // 2):
            c = "17100d" if y < 36 else "1f1511" if y < 44 else "2c211b"
            px[x, y] = tuple(hx(c)[:3]) + (255,)
    logs = drawn("....kkkkkk......", "..kknnnnnnkk....", ".knNnnnNnnnNkkk.", "kcCkNNNNNNkkcCck", "kCckNnnnnNNkCcCk", ".kkkkkkkkkkkkkk.")
    im.alpha_composite(logs, (16, 42))
    return im


# ---------------------------------------------------------------- flames

FIRE = [hx(c) for c in ("8a2f16", "c9501d", "ee8a2b", "f9c14e", "fff0a8")]
FRAMES = 8


def flame(w, h, base, cool, seed):
    """FRAMES pictures of a fire w x h that loop: heat rises from the bottom row and cools, with noise that
    comes round again every FRAMES steps."""
    rng = random.Random(seed)
    steps = FRAMES * 2
    noise = [[[rng.random() for _ in range(w)] for _ in range(h)] for _ in range(steps)]
    drift = [[[rng.choice((-1, 0, 0, 1)) for _ in range(w)] for _ in range(h)] for _ in range(steps)]
    heat = [[0.0] * w for _ in range(h)]
    out = []
    for t in range(steps * 6):
        k = t % steps
        new = [[0.0] * w for _ in range(h)]
        for x in range(w):
            u = abs(x - (w - 1) / 2) / (w / 2)
            new[h - 1][x] = max(0.0, 1.0 - u * u * base) * (0.8 + 0.35 * noise[k][h - 1][x])
        for y in range(h - 1):
            for x in range(w):
                s = min(w - 1, max(0, x + drift[k][y][x]))
                u = abs(x - (w - 1) / 2) / (w / 2)
                v = (heat[y + 1][s] * 2 + heat[y + 1][x]) / 3
                new[y][x] = max(0.0, v - cool * (0.4 + noise[k][y][x]) - 0.05 * u)
        heat = new
        if t >= steps * 5 and k % 2 == 0:
            p = pic(w, h)
            for y in range(h):
                for x in range(w):
                    v = heat[y][x]
                    i = 4 if v > 0.84 else 3 if v > 0.64 else 2 if v > 0.42 else 1 if v > 0.26 else 0 if v > 0.17 else -1
                    if i >= 0:
                        p.put(x, y, FIRE[i])
            out.append(p.im)
    return out


def candle_flame():
    o, y, w, r = FIRE[2], FIRE[3], FIRE[4], FIRE[1]
    pics = [[(1, 0, o), (1, 1, y), (1, 2, w), (0, 2, o), (1, 3, w), (0, 3, o), (2, 3, o)],
            [(1, 1, o), (1, 2, w), (2, 2, o), (1, 3, w), (0, 3, o), (2, 3, y)],
            [(2, 0, r), (2, 1, o), (1, 1, o), (1, 2, w), (2, 2, y), (1, 3, w), (0, 3, o), (2, 3, o)],
            [(1, 0, r), (1, 1, y), (1, 2, w), (2, 2, o), (0, 2, o), (1, 3, w), (0, 3, y), (2, 3, o)],
            [(0, 1, o), (1, 1, o), (1, 2, w), (0, 2, y), (1, 3, w), (0, 3, o), (2, 3, o)],
            [(0, 0, r), (0, 1, o), (1, 1, y), (1, 2, w), (0, 2, o), (1, 3, w), (0, 3, o), (2, 3, o)]]
    out = []
    for i in range(FRAMES):
        p = pic(3, 4)
        for (x, yy, c) in pics[i % len(pics)]:
            p.put(x, yy, c)
        out.append(p.im)
    return out


def unlit(name, im):
    """Takes the painted flames off a picture. Returns it and where they stood: [x of the middle, y of the foot]."""
    a = np.asarray(im).copy().astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    top = {"wall_torch": 10, "candle_stand": 10}.get(name, 6)
    lit = (a[..., 3] > 0) & (r >= 150) & (r - b >= 80)
    lit[top:] = False
    if name == "wall_torch":
        lit |= (a[..., 3] > 0) & (r >= 200) & (np.arange(a.shape[0])[:, None] < top)
    out, seen = [], np.zeros(lit.shape, bool)
    cols = [x for x in range(lit.shape[1]) if lit[:, x].any()]
    groups = []
    for x in cols:
        if groups and x - groups[-1][-1] <= 1:
            groups[-1].append(x)
        else:
            groups.append([x])
    for gr in groups:
        ys = np.where(lit[:, gr].any(axis=1))[0]
        out.append([int(round((gr[0] + gr[-1]) / 2)), int(ys.max())])
    a[lit] = 0
    return Image.fromarray(a.astype("uint8")), out


def icon(im):
    """A picture made small enough for a bag slot (at most 20 px)."""
    im = im.crop(im.getbbox())
    k = min(1.0, 20.0 / max(im.size))
    if k == 1.0:
        return im
    w, h = max(1, round(im.width * k)), max(1, round(im.height * k))
    a = im.convert("RGBa").resize((w, h), Image.LANCZOS).convert("RGBA")
    px = a.load()
    for y in range(h):
        for x in range(w):
            r, g, b, al = px[x, y]
            px[x, y] = (min(255, int(r * 1.12)), min(255, int(g * 1.12)), min(255, int(b * 1.12)), 255) if al > 110 else (0, 0, 0, 0)
    return a


def main():
    parts, fires = {}, {}
    for n in PIECES:
        parts[n] = cut(n)
        if n in ("wall_torch", "candle_stand", "nightstand", "round_table", "desk", "books"):
            parts[n], fires[n] = unlit(n, parts[n])
    parts["table_laid"], fires["table_laid"] = table_laid(), [[40, 3]]
    parts["hearth"], fires["hearth"] = hearth_cold(), [[24, 45]]
    parts.update(kitchen_parts())
    whole = parts["kitchen"].copy()
    whole.alpha_composite(parts["kitchen_pot"])
    parts["kitchen_whole"] = whole  # the ghost in his hand and the icon
    fires["kitchen"] = [KITCHEN_FIRE]
    parts["bookshelf_full"], parts["dresser_full"] = parts["bookshelf"], parts["dresser"]
    parts["bookshelf"], parts["dresser"] = bare("bookshelf"), bare("dresser")
    things = shelf_things()
    for n, pics in things.items():
        for i, im in enumerate(pics):
            parts["on_%s_%d" % (n, i + 1)] = im
    burning = {"candle": candle_flame(), "torch": flame(9, 13, 1.0, 0.078, 3), "hearth": flame(18, 17, 0.8, 0.062, 11)}
    for n, frames in burning.items():
        for i, im in enumerate(frames):
            parts["flame_%s_%d" % (n, i)] = im
    for n in ("plank", "stone"):  # eight tiles by eight that go on without a seam (Home._draw_floor)
        parts["floor_" + n] = Image.fromarray(STUFF["floor_" + n]).convert("RGBA")
        parts["floor_%s_0" % n] = parts["floor_" + n].crop((32, 32, 48, 48))
    parts.update(house_parts())
    roofs()
    trades = trade_parts(cut, parts)
    trades.update(pasture_parts())
    pasture_icons()
    trades.update(quarter_parts())
    trades.update(farm_parts())
    trades.update(fence_parts())
    jewel_icons()
    parts.update(trades)
    fires["forge"], fires["lamp_post"] = [[24, 35]], [[6, 7]]
    small_pictures()
    new, burns, cooks = sheets.pieces()  # everything the OpenArt sheets have
    parts.update(new); trades.update({n: im for n, im in new.items() if n in trades or sheets.PIECES.get(n, ("",))[0] in ("parts",) + sheets.NEW}); fires.update(burns)
    parts["bookshelf_full"], parts["dresser_full"] = parts["bookshelf"], parts["dresser"]
    for n, (cap, roof) in {"cattle_barn": (2, 22), "goat_shed": (2, 17), "sheep_fold": (2, 17), "pigsty": (2, 17), "chicken_coop": (2, 16), "woodshed": (1, 12), "lean_to": (1, 12),
                           "canvas_pile": (2, 9), "rain_barrel": (1, 3), "market_stall": (2, 14), "ore_seam": (3, 0), "training_dummy": (1, 0), "hide_rack": (1, 0), "fish_rack": (1, 0),
                           "log_stack": (2, 0), "chopping_block": (1, 0)}.items():
        parts[n + "_winter"] = snowed(parts[n], cap, roof)
    for n in ("shed_shingle", "shed_thatch", "shed_stone", "awning_canvas", "awning_red", "awning_blue"):  # snow on every roof one stands under
        parts[n + "_winter"] = snowed(parts[n], 2, 34 if n.startswith("shed") else 26)
    for n in ("dovecote", "notice_board", "upturned_boat", "plank_stack", "pit_props", "saw_log", "tavern_table", "handcart", "cloth_bales", "rose_trellis", "herb_beds"):
        parts[n + "_winter"] = snowed(parts[n], 2, 13 if n in ("dovecote", "notice_board", "herb_beds") else 0)
    sheets.write_data()
    W, x, y, row, where = 512, 0, 0, 0, {}
    for n in sorted(parts, key=lambda n: (-parts[n].height, n)):
        im = parts[n]
        if x + im.width + 2 > W:
            x, y, row = 0, y + row + 2, 0
        where[n] = [x, y, im.width, im.height]
        x += im.width + 2
        row = max(row, im.height)
    sheet = Image.new("RGBA", (W, y + row), CLEAR)
    for n, (px, py, w, h) in where.items():
        sheet.paste(parts[n], (px, py))
    sheet.save(os.path.join(HERE, "assets/art/home/home.png"))
    os.makedirs(os.path.join(HERE, "data/home"), exist_ok=True)
    where["fires"] = fires
    where["cooks"] = {"kitchen": cooks}
    json.dump(where, open(os.path.join(HERE, "data/home/art.json"), "w"), indent=0, sort_keys=True)
    items = os.path.join(HERE, "assets/art/items")
    made = {}
    for look, pre in [("log", "")] + [(k, k + "_") for k in ("stone", "daub", "ochre", "white", "board", "raised", "ashlar")]:
        face = Image.new("RGBA", (32, 44))
        for v in (0, 1):
            face.paste(parts["face_%s_%d" % (look, v)], (v * 16, 0))
        lit = parts["face_%s_1" % look].copy(); lit.alpha_composite(parts["window_" + look])
        shut = Image.new("RGBA", (16, 44)); shut.paste(parts.get("leaf_one_" + look, parts["leaf_one"]), (2, 9)); shut.alpha_composite(parts["door_%s_one" % look])
        made.update({"home_" + pre + "wall": face, "home_" + pre + "window": lit, "home_" + pre + "door": shut})
    made.update({"home_plank_floor": parts["floor_plank_0"],
            "home_stone_floor": parts["floor_stone_0"], "home_rug_big": parts["rug_big"], "home_rug_small": parts["rug_small"]})
    names = {"chair_front": "chair", "table_laid": "table"}
    for n in PIECES:
        if n not in ("chest_open", "crate_plain", "chair_back", "chair_side", "table"):
            made["home_" + names.get(n, n)] = parts[n]
    made["home_kitchen"] = parts["kitchen_whole"]
    PARTS_ONLY = ("_up", "_0", "_1", "_2", "_3", "_spring", "_autumn", "_winter", "_long_dusk")
    LOOSE = ("rail_post_", "gate_post")
    made.update({"home_" + n: im for n, im in trades.items() if not n.startswith("sign_") and (n == "farm_cart_full" or not n.endswith("_full")) and not n.endswith(PARTS_ONLY) and not n.startswith(LOOSE)})
    made["home_cattle_barn"] = parts["cattle_barn"]
    made["home_trade_sign"] = trades["sign_tavern"]
    for n, im in made.items():
        icon(im).save(os.path.join(items, n + ".png"))
    print("home.png", sheet.size, len(where)); print({n: parts[n].size for n in PIECES})


if __name__ == "__main__":
    main()
