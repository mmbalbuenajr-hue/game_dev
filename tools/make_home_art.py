#!/usr/bin/env python3
"""The house: walls, floors, doors, rugs (drawn here, to the tile) and the furniture (PixelLab sheets in
assets/art/home/source/, see SOURCE.md) into assets/art/home/home.png, where each picture lies into
data/home/art.json (name -> [x, y, w, h]) and the bag's icons (assets/art/items/<id>.png)."""
import json, os, random
from PIL import Image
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


def cut(name):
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


def wall_top(v):
    """The beam on top of a wall, 16 x 16, plain: its edges are drawn over it (wall_edge_*)."""
    rng = random.Random(80 + v)
    p = pic(T, T)
    for j in range(T):
        for i in range(T):
            p.put(i, j, BEAM[2 if rng.random() < 0.88 else 1])
    for _ in range(3):
        x, y = rng.randrange(10), rng.randrange(2, 14)
        for i in range(rng.randrange(3, 7)):
            p.put(x + i, y, BEAM[3])
    return p


def edge(horizontal):
    if horizontal:
        p = pic(T, 3)
        for i in range(T):
            p.put(i, 0, BEAM[0]); p.put(i, 1, BEAM[5]); p.put(i, 2, BEAM[4])
    else:
        p = pic(3, T)
        for j in range(T):
            p.put(0, j, BEAM[0]); p.put(1, j, BEAM[5]); p.put(2, j, BEAM[3])
    return p


def wall_face(v):
    """The side of a wall: upright boards between a head beam and a sill. 16 x H."""
    rng = random.Random(100 + v)
    p = pic(T, H)
    x = 0
    for w in ([5, 6, 5], [6, 5, 5], [5, 5, 6], [4, 6, 6])[v]:
        tone = rng.choice([0, 0, -1, 1])
        for i in range(w):
            for y in range(H):
                s = 3 + tone + (1 if i == 0 else 0)
                if i == w - 1:
                    s = 0
                elif rng.random() < 0.09:
                    s -= 1
                if y < 8:
                    s -= 1 if y > 5 else 0
                p.put(x + i, y, OAK[max(0, min(5, s))])
        ky = rng.randrange(9, 24)
        if rng.random() < 0.5:
            p.put(x + 2, ky, OAK[1]); p.put(x + 2, ky + 1, OAK[2])
        x += w
    for i in range(T):
        for y, s in ((0, 0), (1, 5), (2, 4), (3, 3), (4, 0)):
            p.put(i, y, BEAM[s])
        for y, s in ((H - 5, 0), (H - 4, 5), (H - 3, 4), (H - 2, 3), (H - 1, 0)):
            p.put(i, y, BEAM[s])
    return p


def wall_window():
    """A small window of horn panes in an iron lattice, its shutters open. Laid over a wall_face."""
    p = pic(T, H)
    p.rect(3, 9, 10, 13, BEAM[0])
    for y in range(10, 21):
        for x in range(4, 12):
            lattice = (x + y) % 4 == 0 or (x - y) % 4 == 0
            t = (y - 10) / 11
            p.put(x, y, BEAM[1] if lattice else AMBER[3 if t < 0.25 else 2 if t < 0.7 else 1])
    for y in range(9, 22):
        for x0 in (0, 13):
            for i in range(3):
                p.put(x0 + i, y, OAK[[5, 4, 2][i]] if y not in (9, 21) else BEAM[0])
        if y in (12, 18):
            for x0 in (0, 13):
                p.rect(x0, y, 3, 1, IRON[2])
    p.rect(2, 21, 12, 1, BEAM[5]); p.rect(2, 22, 12, 1, BEAM[1])
    return p


def door(kind):
    """The frame round a doorway: one, left, right (a double door). 16 x H, the way through cut out."""
    p = wall_face(1)
    l, r = {"one": (2, 14), "left": (3, 16), "right": (0, 13)}[kind]
    p.rect(l, 6, r - l, H - 6, CLEAR)
    for x in ([1, 14] if kind == "one" else [2] if kind == "left" else [13]):
        for y in range(5, H):
            p.put(x, y, BEAM[5 if x < 8 else 3]); p.put(x - 1 if x < 8 else x + 1, y, BEAM[1])
    for i in range(T):
        p.put(i, 5, BEAM[4]); p.put(i, 6, BEAM[1])
    return p


def door_leaf(w, flip):
    rng = random.Random(7)
    p = pic(w, H - 7)
    for i in range(w):
        for y in range(H - 7):
            k = i % 4
            s = [5, 4, 4, 1][k] - (1 if rng.random() < 0.1 else 0) - (1 if y > H - 11 else 0)
            p.put(i, y, OAK[max(0, s)])
    for y in (4, 18):
        for i in range(w):
            p.put(i, y, IRON[3]); p.put(i, y + 1, IRON[1])
    rx = w - 3 if not flip else 1
    p.rect(rx, 11, 2, 3, IRON[3]); p.put(rx, 12, IRON[0])
    return p


def door_open(flip):
    p = pic(4, H - 7)
    for y in range(H - 7):
        for i in range(4):
            c = OAK[[5, 3, 2, 0][i]] if y not in (4, 5, 18, 19) else IRON[max(0, 3 - i)]
            p.put(3 - i if flip else i, y, c)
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
    parts = {n: cut(n) for n in PIECES}
    for v in range(4):
        parts["floor_plank_%d" % v] = floor_planks(v).im
        parts["floor_stone_%d" % v] = floor_stone(v).im
        parts["wall_top_%d" % v] = wall_top(v).im
        parts["wall_face_%d" % v] = wall_face(v).im
    parts["wall_edge_h"], parts["wall_edge_v"] = edge(True).im, edge(False).im
    parts["window"] = wall_window().im
    for k in ("one", "left", "right"):
        parts["door_" + k] = door(k).im
    parts["leaf_one"], parts["leaf_l"], parts["leaf_r"] = door_leaf(12, False).im, door_leaf(13, False).im, door_leaf(13, True).im
    parts["leaf_open_l"], parts["leaf_open_r"] = door_open(False).im, door_open(True).im
    parts["rug_big"], parts["rug_small"] = rug(96, 64, 2, 3).im, rug(48, 32, 2, 3).im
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
    json.dump(where, open(os.path.join(HERE, "data/home/art.json"), "w"), indent=0, sort_keys=True)
    items = os.path.join(HERE, "assets/art/items")
    face = parts["wall_face_0"].copy()
    lit = face.copy(); lit.alpha_composite(parts["window"])
    shut = Image.new("RGBA", (16, 32)); shut.paste(parts["door_one"]); shut.paste(parts["leaf_one"], (2, 7))
    made = {"home_wall": face, "home_window": lit, "home_door": shut, "home_plank_floor": parts["floor_plank_0"],
            "home_stone_floor": parts["floor_stone_0"], "home_rug_big": parts["rug_big"], "home_rug_small": parts["rug_small"]}
    names = {"chair_front": "chair", "table_laid": "table"}
    for n in PIECES:
        if n not in ("chest_open", "crate_plain", "chair_back", "chair_side", "table"):
            made["home_" + names.get(n, n)] = parts[n]
    for n, im in made.items():
        icon(im).save(os.path.join(items, n + ".png"))
    print("home.png", sheet.size, len(where)); print({n: parts[n].size for n in PIECES})


if __name__ == "__main__":
    main()
