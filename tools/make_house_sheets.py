#!/usr/bin/env python3
"""The houses' furniture, tools and yard pieces, and the stuffs their walls, floors and roofs are made of: cut from the sheets
assets/art/home/source/oa_*.png (OpenArt, ids in ../SOURCE.md) and made as small as they are beside the knight (15 px to the metre).
make_home_art.py asks for pieces() and surfaces(), make_house_art.py for stuff(). Where flames, pillows and shelves are is given in the
sheets' own pixels (ANCHORS), so a piece can change its size: write_data() puts them into data/home/*.tres."""
import os, re, sys, zlib
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_forest_art as F

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(HERE, "assets/art/home/source")
_sheets, _cells = {}, {}

# sheet: rows, columns
GRID = {"furniture": (5, 6), "objects": (5, 6), "works": (4, 4), "parts": (4, 6), "trades": (5, 6), "rooms": (5, 6), "sheds": (3, 3)}
# name: sheet, cell, width in px, height (0: as it comes), see-through (its gaps stay open)
PIECES = {
    "single_bed": ("furniture", (0, 0), 28, 43, 0), "double_bed": ("furniture", (0, 1), 46, 44, 0), "straw_bed": ("furniture", (0, 2), 30, 22, 0),
    "wardrobe": ("furniture", (0, 3), 30, 41, 0), "nightstand": ("furniture", (0, 4), 11, 21, 0), "chest": ("furniture", (0, 5), 23, 16, 0),
    "chest_open": ("furniture", (1, 0), 23, 22, 0), "table_laid": ("furniture", (1, 1), 58, 33, 1), "table": ("furniture", (1, 2), 58, 27, 1),
    "round_table": ("furniture", (1, 3), 21, 23, 1), "bench": ("furniture", (1, 4), 47, 14, 1), "stool": ("furniture", (1, 5), 12, 13, 1),
    "chair_front": ("furniture", (2, 0), 13, 22, 1), "chair_side": ("furniture", (2, 1), 12, 22, 1), "chair_back": ("furniture", (2, 2), 13, 22, 1),
    "desk": ("furniture", (2, 3), 40, 35, 1), "bookshelf": ("furniture", (2, 4), 42, 50, 0), "dresser": ("furniture", (2, 5), 42, 50, 0),
    "hearth": ("furniture", (3, 0), 62, 52, 0), "candle_stand": ("furniture", (3, 1), 13, 27, 1), "books": ("furniture", (3, 2), 14, 17, 0),
    "spinning_wheel": ("furniture", (3, 3), 20, 25, 1), "bear_rug": ("furniture", (3, 4), 52, 42, 0), "wall_torch": ("furniture", (4, 0), 8, 21, 0),
    "wall_shelf": ("furniture", (4, 1), 28, 15, 0), "cloth_shelf": ("furniture", (4, 2), 28, 14, 0), "herbs": ("furniture", (4, 3), 28, 20, 1),
    "sausages": ("furniture", (4, 4), 28, 20, 1), "antlers": ("furniture", (4, 5), 23, 22, 1),
    "counter": ("objects", (0, 0), 58, 32, 0), "cauldron": ("objects", (0, 1), 18, 22, 1), "wash_stand": ("objects", (0, 2), 22, 23, 1),
    "wash_tub": ("objects", (0, 3), 26, 17, 0), "churn": ("objects", (0, 4), 10, 24, 0), "keg": ("objects", (0, 5), 22, 21, 0),
    "basket": ("objects", (1, 0), 18, 14, 0), "veg_crate": ("objects", (1, 1), 23, 16, 0), "grain_sacks": ("objects", (1, 2), 27, 16, 0),
    "broom": ("objects", (1, 3), 11, 23, 0), "crate": ("objects", (1, 4), 18, 14, 0), "crate_plain": ("objects", (1, 5), 18, 14, 0),
    "barrel": ("objects", (2, 0), 15, 19, 0), "armour_stand": ("objects", (2, 1), 17, 28, 0), "weapon_rack": ("objects", (2, 2), 22, 28, 1),
    "sword_barrel": ("objects", (2, 3), 17, 22, 0), "anvil": ("objects", (2, 4), 19, 21, 0), "log_stack": ("objects", (2, 5), 27, 19, 0),
    "bucket": ("objects", (3, 0), 10, 12, 0), "potted_herb": ("objects", (3, 1), 14, 17, 0), "shield_plaque": ("objects", (3, 2), 24, 21, 1),
    "banner": ("objects", (3, 3), 20, 20, 0), "fuel_bin": ("objects", (3, 4), 27, 20, 0), "grain_bin": ("objects", (3, 5), 46, 27, 0),
    "chopping_block": ("objects", (4, 0), 25, 27, 0), "fish_rack": ("objects", (4, 1), 42, 34, 1), "hide_rack": ("objects", (4, 2), 28, 31, 1),
    "training_dummy": ("objects", (4, 3), 22, 29, 0), "stock_rack": ("objects", (4, 5), 60, 46, 0),
    "forge": ("works", (0, 0), 64, 56, 0), "alchemy_table": ("works", (0, 1), 58, 44, 1), "shop_counter": ("works", (0, 2), 58, 50, 0),
    "market_stall": ("works", (0, 3), 62, 54, 0), "carpenters_bench": ("works", (1, 0), 62, 38, 0), "loom": ("works", (1, 1), 45, 46, 1),
    "cutting_table": ("works", (1, 2), 48, 31, 0), "jewellers_bench": ("works", (1, 3), 48, 36, 0), "ore_seam": ("works", (2, 2), 50, 42, 0),
    "chicken_coop": ("works", (3, 0), 47, 42, 0), "goat_shed": ("works", (3, 1), 52, 43, 0), "cattle_barn": ("works", (3, 2), 98, 60, 0),
    "pigsty": ("works", (3, 3), 62, 44, 0),
    # new in the yards
    "woodshed": ("parts", (2, 2), 50, 39, 0), "lean_to": ("parts", (2, 3), 48, 41, 0), "canvas_pile": ("parts", (2, 5), 46, 32, 0),
    "rain_barrel": ("parts", (2, 4), 15, 20, 0), "clothes_line": ("parts", (3, 0), 47, 31, 1), "cart_wheel": ("parts", (3, 1), 20, 21, 1),
    "crest": ("parts", (3, 2), 15, 20, 0), "yard_tools": ("parts", (3, 4), 22, 25, 1), "tool_board": ("parts", (3, 5), 18, 18, 1),
    "ladder": ("parts", (1, 5), 10, 42, 1),
    # each trade's own, out of doors
    "grindstone": ("trades", (0, 0), 30, 0, 1), "quench_trough": ("trades", (0, 1), 36, 0, 0), "iron_rack": ("trades", (0, 2), 30, 0, 1), "smith_stump": ("trades", (0, 3), 26, 0, 0),
    "ore_barrow": ("trades", (0, 4), 36, 0, 1), "pick_rack": ("trades", (0, 5), 28, 0, 1), "pit_props": ("trades", (1, 0), 34, 0, 0), "sawhorse": ("trades", (1, 1), 32, 0, 1),
    "shaving_horse": ("trades", (1, 2), 32, 0, 1), "plank_stack": ("trades", (1, 3), 36, 0, 0), "wheelwright": ("trades", (1, 4), 36, 0, 1), "saw_log": ("trades", (1, 5), 36, 0, 0),
    "net_poles": ("trades", (2, 0), 36, 0, 1), "upturned_boat": ("trades", (2, 1), 50, 0, 1), "eel_baskets": ("trades", (2, 2), 30, 0, 0), "oar_barrel": ("trades", (2, 3), 25, 0, 1),
    "candle_rack": ("trades", (2, 4), 31, 0, 1), "tallow_kettle": ("trades", (2, 5), 22, 0, 1), "dye_tubs": ("trades", (3, 0), 40, 0, 0), "yarn_frame": ("trades", (3, 1), 36, 0, 1),
    "saddle_rail": ("trades", (3, 2), 33, 0, 1), "manger": ("trades", (3, 3), 36, 0, 1), "cheese_press": ("trades", (3, 4), 28, 0, 1), "milk_yoke": ("trades", (3, 5), 31, 0, 1),
    "wool_sacks": ("trades", (4, 0), 34, 0, 0), "notice_board": ("trades", (4, 1), 29, 0, 1), "town_bell": ("trades", (4, 2), 28, 0, 1), "archery_butt": ("trades", (4, 3), 28, 0, 1),
    "herb_beds": ("trades", (4, 4), 46, 0, 0), "rose_trellis": ("trades", (4, 5), 28, 0, 1),
    # rooms
    "small_hearth": ("rooms", (0, 0), 42, 0, 0), "box_bed": ("rooms", (0, 1), 46, 0, 0), "bunk_bed": ("rooms", (0, 2), 42, 0, 1), "high_chair": ("rooms", (0, 3), 17, 0, 0),
    "lectern": ("rooms", (0, 4), 20, 0, 1), "strongbox": ("rooms", (0, 5), 25, 0, 0), "ale_stand": ("rooms", (1, 0), 42, 0, 1), "tavern_table": ("rooms", (1, 1), 46, 0, 1),
    "handcart": ("rooms", (1, 2), 44, 0, 1), "cloth_bales": ("rooms", (1, 3), 36, 0, 0), "great_scales": ("rooms", (1, 4), 26, 0, 1), "gem_cabinet": ("rooms", (1, 5), 36, 0, 0),
    "smoke_rack": ("rooms", (2, 0), 34, 0, 1), "skull_poles": ("rooms", (2, 1), 28, 0, 1), "bow_stand": ("rooms", (2, 2), 27, 0, 1), "dovecote": ("rooms", (2, 3), 23, 0, 1),
    "loft_stair": ("rooms", (2, 4), 31, 0, 1), "hen_basket": ("rooms", (2, 5), 20, 0, 0),
    "sword_shield": ("rooms", (3, 0), 27, 0, 1), "boar_head": ("rooms", (3, 1), 17, 0, 0), "bottle_shelf": ("rooms", (3, 2), 27, 0, 1), "wall_lute": ("rooms", (3, 3), 27, 0, 1),
    "tapestry": ("rooms", (3, 4), 28, 0, 0), "harness": ("rooms", (3, 5), 27, 0, 1), "ore_shelf": ("rooms", (4, 0), 30, 0, 1), "smith_board": ("rooms", (4, 1), 26, 0, 1),
    "wall_net": ("rooms", (4, 2), 28, 0, 1), "cheese_shelf": ("rooms", (4, 3), 30, 0, 1), "onions": ("rooms", (4, 4), 24, 0, 1), "candle_shelf": ("rooms", (4, 5), 30, 0, 1),
    # roofs on posts, and cloth on poles, to stand and work under (Furnishing.Layer.COVER)
    "shed_shingle": ("sheds", (0, 0), 104, 0, 1), "shed_thatch": ("sheds", (0, 1), 106, 0, 1), "shed_stone": ("sheds", (0, 2), 102, 0, 1),
    "awning_canvas": ("sheds", (1, 0), 88, 0, 1), "awning_red": ("sheds", (1, 1), 76, 0, 1), "awning_blue": ("sheds", (1, 2), 76, 0, 1),
}
NEW = ("trades", "rooms", "sheds")  # sheets whose pieces have their dark line already
# In the sheet's own pixels.
FIRES = {"nightstand": [(1341, 58)], "table_laid": [(594, 345)], "round_table": [(1136, 344)], "desk": [(1138, 577)], "hearth": [(180, 1048)],
         "candle_stand": [(440, 869), (484, 838), (528, 869)], "books": [(736, 874)], "wall_torch": [(131, 1152)], "forge": [(190, 236)], "kitchen": [(318, 925)], "small_hearth": [(160, 236)]}
BEDS = {"box_bed": ([(425, 152), (487, 152)], 168), "bunk_bed": ([(682, 190)], 196), "single_bed": ([(144, 84)], 124), "double_bed": ([(398, 86), (505, 86)], 112)}  # heads; where the blanket begins
SHELVES = {"bookshelf": ("furniture", [1294, 1330, 1367, 1403], [619, 692, 763], 8), "dresser": ("furniture", [1576, 1614, 1652, 1690], [614, 680], 8)}
TWIGS = np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in "0f0a08 1a120d 2a1d12 7a5a28 a8823e cda858 e6ca80".split()], float)


def sheet(name):
    if name not in _sheets:
        _sheets[name] = F.sheet(os.path.join(SRC, "oa_" + name))
    return _sheets[name]


def boxes(name):
    """(row, column) -> the thing's box on its sheet and its pixels."""
    if name not in _cells:
        a, (rows, cols) = sheet(name), GRID[name]
        on = a[..., 3] > 0
        lab, n = nd.label(nd.binary_dilation(on, iterations=4))
        found = {}
        for i, s in enumerate(nd.find_objects(lab), 1):
            if ((lab[s] == i) & on[s]).sum() < 150:
                continue
            key = int((s[0].start + s[0].stop) / 2 / on.shape[0] * rows), int((s[1].start + s[1].stop) / 2 / on.shape[1] * cols)
            found.setdefault(key, []).append(i)
        _cells[name] = {}
        for key, ids in found.items():
            m = np.isin(lab, ids) & on
            ys, xs = np.nonzero(m)
            b = ys.min(), xs.min(), ys.max() + 1, xs.max() + 1
            part = a[b[0]:b[2], b[1]:b[3]].copy()
            part[..., 3] *= m[b[0]:b[2], b[1]:b[3]]
            _cells[name][key] = (b, part)
    return _cells[name]


def fit(a, w, h, thr=0.42, sharp=0.6):
    """Made w x h px. Colours, and what is solid."""
    al = a[..., 3]

    def box(v):
        return np.asarray(Image.fromarray(v.astype("float32"), "F").resize((w, h), Image.BOX))
    cover = box(al)
    c = np.stack([box(a[..., i] * al) for i in range(3)], -1) / np.maximum(cover, 0.01)[..., None]
    soft = np.stack([nd.uniform_filter(c[..., i] * cover, 3) for i in range(3)], -1) / np.maximum(nd.uniform_filter(cover, 3), 0.01)[..., None]
    return np.clip(c + (c - soft) * sharp, 0, 255), cover > thr


def picture(c, on, n=52, light=1.08):
    g = F.light(c)[..., None]
    c = np.clip((g + (c - g) * 0.92) * light + 3, 0, 255)
    c = F.flat(c, on, n)
    out = np.zeros((*on.shape, 4), "uint8")
    out[..., :3], out[..., 3] = np.round(c), 255
    out[~on] = 0
    return Image.fromarray(out)


def piece(name):
    s, cell, w, h, open_ = PIECES[name]
    b, a = boxes(s)[cell]
    a = a.copy()
    if not open_:
        a[..., 3] = nd.binary_fill_holes(a[..., 3] > 0)
    a = MENDED[name](a, b) if name in MENDED else a
    c, on = fit(a, w, h or round(w * a.shape[0] / a.shape[1]), 0.30 if open_ else 0.42)
    im = picture(c, on)
    return meshed(im) if name == "net_poles" else im


def meshed(im):
    """The net between its poles, knot by knot (it is too fine to be made small)."""
    im = im.copy()
    q = im.load()
    w, h = im.size
    for x in range(5, w - 5):
        sag = 6 + round(5 * (1 - ((x - w / 2) / (w / 2 - 5)) ** 2))
        for y in range(sag, h - 6 - (x * 7 % 5)):
            rope = y == sag
            if rope or (x + y) % 5 == 0 or (x - y) % 5 == 0:
                q[x, y] = ((150, 122, 84) if rope else (128, 106, 76) if (x + y) % 2 else (98, 80, 58)) + (255,)
        if x % 7 == 3:
            q[x, sag + 1] = (186, 120, 78, 255); q[x, sag] = (206, 146, 100, 255)
    return im


def spot(name, x, y, sheet_=None, cell=None, size=None):
    """A place on the sheet -> on the small picture."""
    if name in PIECES:
        sheet_, cell, w, h, _ = PIECES[name]
    else:
        w, h = size
    b = boxes(sheet_)[cell][0]
    h = h or round(w * (b[2] - b[0]) / (b[3] - b[1]))
    return (x - b[1]) * w / (b[3] - b[1]), (y - b[0]) * h / (b[2] - b[0])


# ---------------------------------------------------------------- mending what the sheets have too much of

def emptied(*holes):
    """Nobody at home: the beasts are painted out of an open shed (the real ones walk about), straw on its floor."""
    def do(a, b):
        r = np.random.default_rng(7)
        for x0, y0, x1, y1 in holes:
            s = np.s_[y0 - b[0]:y1 - b[0], x0 - b[1]:x1 - b[1]]
            h, w = a[s].shape[:2]
            y = np.linspace(0, 1, h)[:, None]
            n = F.noise((h, w), 9, r)
            tone = np.clip(0.2 + y * 1.6 + (n - 0.5) * 0.8, 0, 2)
            i = np.minimum(tone.astype(int), 1)
            c = TWIGS[i] + (TWIGS[i + 1] - TWIGS[i]) * (tone - i)[..., None]
            straw = (y > 0.72 + (n - 0.5) * 0.25)
            lit = 3 + np.clip(F.noise((h, w), 4, r) * 3.4, 0, 3).astype(int)
            c = np.where(straw[..., None], TWIGS[lit] * 0.66, c)
            a[s][..., :3] = c
            a[s][..., 3] = 1
        return a
    return do


def rails(done, *bars):
    """The barn's front rails lie before its dark: they are put back."""
    def do(a, b):
        was = a.copy()
        a = done(a, b)
        for x0, y0, x1, y1 in bars:
            s = np.s_[y0 - b[0]:y1 - b[0], x0 - b[1]:x1 - b[1]]
            a[s] = was[s]
        return a
    return do


def hide_whole(a, b):
    y, x = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    a[(np.abs(x + b[1] - 744) < 58) & (np.abs(y + b[0] - 1175) < 82), 3] = 1
    return a


def barrel_only(a, b):
    a[:820 - b[0]] = 0
    return a


def largest(a, b):
    lab, n = nd.label(nd.binary_dilation(a[..., 3] > 0, iterations=2))
    a[..., 3] *= lab == 1 + int(np.argmax(nd.sum(a[..., 3] > 0, lab, range(1, n + 1))))
    return a


MENDED = {"archery_butt": largest, 
    "chicken_coop": emptied((93, 1130, 146, 1201), (180, 1130, 232, 1201), (264, 1130, 313, 1201)),
    "goat_shed": emptied((526, 1128, 686, 1290)),
    "pigsty": emptied((1532, 1158, 1628, 1290)),
    "cattle_barn": rails(emptied((888, 1160, 1084, 1296), (1118, 1160, 1312, 1296)), (888, 1228, 1084, 1250), (1118, 1228, 1312, 1250), (986, 1214, 1003, 1290), (1204, 1214, 1221, 1290)),
    "rain_barrel": barrel_only, "hide_rack": hide_whole,
}


# ---------------------------------------------------------------- the kitchen, in its layers

KITCHEN = (100, 46)


def kitchen():
    b, a = boxes("works")[(2, 0)]
    a = a.copy()
    a[..., 3] = nd.binary_fill_holes(a[..., 3] > 0)
    w, h = KITCHEN
    y, x = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    x, y = x + b[1], y + b[0]
    pot = (((x - 319) / 31) ** 2 + ((y - 858) / 27) ** 2 < 1) | ((np.abs(x - 319) < 27) & (y > 806) & (y < 850) & (F.light(a[..., :3]) > 34)) | ((np.abs(x - 319) < 3) & (y > 760) & (y < 812))
    bare = a.copy()
    dark = a[(slice(900 - b[0], 926 - b[0]), slice(262 - b[1], 288 - b[1]))][..., :3].reshape(-1, 3)
    r = np.random.default_rng(3)
    bare[pot, :3] = dark[r.integers(0, len(dark), pot.sum())] * 0.75
    only = a.copy()
    only[~pot, 3] = 0
    out = {"kitchen": picture(*fit(bare, w, h)), "kitchen_pot": picture(*fit(only, w, h, 0.4))}
    # logs on the hearth
    im = out["kitchen"]
    fx, fy = (round(v) for v in spot("kitchen", 318, 934, "works", (2, 0), KITCHEN))
    d = ImageDraw.Draw(im)
    for i, (dx, dy, n, c) in enumerate(((-7, 0, 13, "4a2f1c"), (-5, -1, 12, "7a5232"), (-6, -2, 10, "5a3a22"))):
        d.line([(fx + dx, fy + dy), (fx + dx + n, fy + dy)], "#" + c)
        im.putpixel((fx + dx, fy + dy), (190, 150, 104, 255))
    # the fire's light in its mouth
    x0, y0 = (round(v) for v in spot("kitchen", 250, 762, "works", (2, 0), KITCHEN))
    x1, y1 = (round(v) for v in spot("kitchen", 390, 944, "works", (2, 0), KITCHEN))
    glow = np.zeros((h, w, 4), "uint8")
    for yy in range(y0, y1):
        for xx in range(x0, x1):
            far = np.hypot((xx - fx) / ((x1 - x0) * 0.62), (yy - fy) / ((y1 - y0) * 0.95))
            glow[yy, xx] = (236, 110, 38, int(max(0.0, 1 - far) * 150))
    out["kitchen_glow"] = Image.fromarray(glow)
    # a joint on an iron spit, before the fire
    roast = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(roast)
    sy = fy - 7
    d.line([(x0, sy), (x1, sy)], "#5f676e"); d.line([(x0, sy + 1), (x1, sy + 1)], "#14100d")
    d.ellipse([fx - 5, sy - 3, fx + 5, sy + 3], "#7a4424", "#2a140b"); d.line([(fx - 3, sy - 2), (fx + 2, sy - 2)], "#c07c44"); d.line([(fx - 2, sy), (fx + 3, sy)], "#96562c")
    out["kitchen_roast"] = roast
    whole = im.copy()
    whole.alpha_composite(out["kitchen_pot"])
    out["kitchen_whole"] = whole
    spots = {"pot": spot("kitchen", 319, 834, "works", (2, 0), KITCHEN), "oven": spot("kitchen", 530, 846, "works", (2, 0), KITCHEN)}
    spots = {k: [round(v[0]), round(v[1])] for k, v in spots.items()}
    spots["spit"] = [fx, sy]
    return out, spots


# ---------------------------------------------------------------- pieces

def level(quad, w, h):
    """The rug, seen straight from above."""
    a = sheet("furniture")
    (ax, ay), (bx, by), (cx, cy), (dx, dy) = quad  # top left, top right, bottom right, bottom left
    v, u = (np.mgrid[0:h * 4, 0:w * 4] + 0.5) / np.array([h * 4, w * 4])[:, None, None]
    x = (1 - v) * ((1 - u) * ax + u * bx) + v * ((1 - u) * dx + u * cx)
    y = (1 - v) * ((1 - u) * ay + u * by) + v * ((1 - u) * dy + u * cy)
    c = a[np.round(y).astype(int), np.round(x).astype(int)]
    return fit(np.concatenate([c[..., :3], np.ones((h * 4, w * 4, 1))], -1), w, h)[0]


def rug(w, h):
    side = 47 if w < 60 else 63
    a = level([(1562, 864), (1743, 864), (1757, 1063), (1550, 1063)], side, side)

    def longer(a, n):  # the middle of its pattern again, or less of it
        m = a.shape[0]
        half = n // 2
        if n <= m:
            return np.concatenate([a[:half], a[m - (n - half):]])
        extra, mid = n - m, m // 2
        part = a[mid - extra // 2 - 1:mid - extra // 2 - 1 + extra]
        return np.concatenate([a[:mid - extra // 2 - 1 + extra], part, a[mid - extra // 2 - 1 + extra:]])
    a = longer(a, h)
    a = longer(a.transpose(1, 0, 2), w).transpose(1, 0, 2)
    return picture(a, np.ones((h, w), bool), 28)


def fold():
    """The sheep's: the goats' shed, wider, with hurdles of its own."""
    a = np.asarray(piece("goat_shed")).copy()
    return Image.fromarray(np.concatenate([a[:, :22], a[:, 16:34], a[:, 22:]], 1))


def edged(im, light=1.14):
    """Lit a little, with a dark line round it, so that oak shows on an oak floor."""
    a = np.asarray(im).astype(float)
    on = a[..., 3] > 0
    p = np.pad(on, 1)
    rim = on & ~(p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:])
    a[..., :3] = np.where(rim[..., None], a[..., :3] * 0.34, np.clip(a[..., :3] * light, 0, 255))
    return Image.fromarray(a.round().astype("uint8"))


OAK = ["chest", "chest_open", "chair_front", "chair_back", "chair_side", "stool", "bench", "crate", "crate_plain", "barrel", "keg", "table", "table_laid", "round_table",
       "nightstand", "wardrobe", "desk", "counter", "single_bed", "double_bed", "straw_bed", "bookshelf", "dresser", "bucket", "sword_barrel", "churn", "veg_crate", "grain_sacks",
       "spinning_wheel", "wash_stand", "wash_tub", "armour_stand", "weapon_rack"]


def pieces():
    """name -> picture, name -> where its flames stand, the kitchen's cooking places."""
    out = {n: piece(n) for n in PIECES}
    for n in OAK:
        out[n] = edged(out[n])
    kit, spots = kitchen()
    out.update(kit)
    out["sheep_fold"] = fold()
    out["rug_small"], out["rug_big"] = rug(48, 32), rug(96, 64)
    fires = {}
    for n, at in FIRES.items():
        size = (n, "works", (2, 0), KITCHEN) if n == "kitchen" else (n,)
        ps = [spot(size[0], x, y, *size[1:]) for x, y in at]
        fires[n] = [[int(x), int(y) + (1 if n not in ("hearth", "forge", "kitchen") else 0)] for x, y in ps]
    return out, fires, spots


def write_data():
    """Pillows, blankets and shelf boards, from ANCHORS into the pieces' resources."""
    def put(n, key, value):
        p = os.path.join(HERE, "data/home/%s.tres" % n)
        if not os.path.exists(p):
            return  # (home_data_builder.gd makes it: run this once more after it)
        s = open(p).read()
        assert re.search(r"^%s = .*$" % key, s, re.M), (n, key)
        open(p, "w").write(re.sub(r"^%s = .*$" % key, lambda _: "%s = %s" % (key, value), s, flags=re.M))
    vec = lambda ps: "PackedVector2Array(%s)" % ", ".join("%d, %d" % (round(x), round(y)) for x, y in ps)
    for n, (heads, row) in BEDS.items():
        put(n, "places", vec([spot(n, *h) for h in heads]))
        put(n, "blanket", round(spot(n, 0, row)[1]))
    for n, (_, xs, ys, tall) in SHELVES.items():
        put(n, "shelf_at", vec([(spot(n, x, 0)[0] + 0.5, round(spot(n, 0, y)[1]) - tall) for y in ys for x in xs]))


# ---------------------------------------------------------------- stuffs

def swatch(name, col, row, n, inset=5):
    a = np.asarray(Image.open(os.path.join(SRC, "oa_%s.png" % name)).convert("RGB")).astype(float)
    return a[row * n + inset:(row + 1) * n - inset, col * n + inset:(col + 1) * n - inset]


def shrunk(a, w, h, sharp=0.6):
    return fit(np.concatenate([a, np.ones((*a.shape[:2], 1))], -1), w, h, 0.1, sharp)[0]


def sewn(sample, w, h, block, lap, seed, down=True):
    """w x h of a stuff, without a seam where it goes on (down as well, if `down`): patches that fit each other best, cut along the line where they
    differ least. Everything is looked through, so courses of straw and rows of stone run on."""
    r = np.random.default_rng(seed)
    H, W = sample.shape[:2]
    bh, bw = block
    out, done = np.zeros((h, w, 3)), np.zeros((h, w), bool)
    ny, nx = max(1, round(h / (bh - lap))), max(1, round(w / (bw - lap)))
    ys = np.round(np.arange(ny) * h / ny).astype(int) if bh < h else np.array([0])
    for y in ys:
        for x in np.round(np.arange(nx) * w / nx).astype(int):
            iy, ix = (y + np.arange(bh)) % h, (x + np.arange(bw)) % w
            if not down:
                iy = np.minimum(y + np.arange(bh), h - 1)
            there, was = done[np.ix_(iy, ix)], out[np.ix_(iy, ix)]
            best, cost = (r.integers(0, H - bh + 1), r.integers(0, W - bw + 1)), 1e18
            if there.any():
                all_ = [(a, b) for a in range(0, H - bh + 1) for b in range(0, W - bw + 1)]
                if len(all_) > 1500:
                    all_ = [all_[i] for i in r.choice(len(all_), 1500, replace=False)]
                ty, tx = np.nonzero(there)
                want = was[ty, tx]
                for a, b in all_:
                    d = ((sample[a + ty, b + tx] - want) ** 2).sum() * (1 + r.random() * 0.12)
                    if d < cost:
                        best, cost = (a, b), d
            new = sample[best[0]:best[0] + bh, best[1]:best[1] + bw]
            use = np.ones((bh, bw), bool)
            if there.any():
                d = ((new - was) ** 2).sum(-1)
                for side in range(4):
                    dd, tt = np.rot90(d, side), np.rot90(there, side)
                    if not tt[:, :max(lap - 2, 1)].all() or tt.shape[1] <= lap:
                        continue
                    e = dd[:, :lap].copy()
                    for i in range(1, len(e)):
                        p = np.pad(e[i - 1], 1, constant_values=1e18)
                        e[i] += np.minimum(np.minimum(p[:-2], p[1:-1]), p[2:])
                    cut = np.zeros(len(e), int)
                    cut[-1] = int(e[-1].argmin())
                    for i in range(len(e) - 2, -1, -1):
                        lo = max(cut[i + 1] - 1, 0)
                        cut[i] = lo + int(e[i, lo:cut[i + 1] + 2].argmin())
                    keep = np.zeros(dd.shape, bool)
                    keep[:, :lap] = np.arange(lap)[None] < cut[:, None]
                    use &= ~np.rot90(keep, -side)
            use |= ~there
            block_ = was.copy()
            block_[use] = new[use]
            out[np.ix_(iy, ix)] = block_
            done[np.ix_(iy, ix)] = True
    return out


def few(a, n=40):
    a = np.clip(a, 0, 255)
    return np.round(F.flat(a, np.ones(a.shape[:2], bool), n)).astype("uint8")


def _toned(a, tint, grey):
    g = (a @ [0.3, 0.59, 0.11])[..., None]
    return np.clip((g + (a - g) * (1 - grey)) * tint, 0, 255)


def stuff():
    """name -> colours: slopes 320 x 208, the boards of a gable 224 x 96, walls 128 x 44, floors 128 x 128, tops of walls 64 x 16."""
    out = {}
    s = shrunk(swatch("roofs", 0, 0, 680), 136, 136) * np.array([0.96, 0.95, 0.88])
    out["thatch"] = few(sewn(s, 320, 208, (64, 64), 18, 11) * np.array([1.12, 1.10, 1.06]) + 6)
    s = shrunk(swatch("roofs", 1, 0, 680), 112, 112)
    out["shingle"] = few(sewn(s, 320, 208, (58, 58), 16, 12) * 1.12 + 4)
    s = shrunk(swatch("roofs", 0, 1, 680), 84, 104)
    out["board"] = few(sewn(s, 320, 208, (104, 40), 10, 13) * np.array([1.16, 1.06, 0.96]) + 5)
    s = shrunk(swatch("roofs", 1, 1, 680), 62, 96)
    out["gable"] = few(sewn(s, 224, 96, (96, 34), 7, 14, False) * np.array([1.20, 1.08, 0.98]) + 5)
    s = shrunk(swatch("walls", 0, 0, 672), 88, 52)
    out["wall_log"] = few(sewn(s, 128, 44, (44, 50), 12, 15, False) * np.array([1.04, 0.92, 0.82]) + 4)
    s = shrunk(swatch("walls", 1, 0, 672), 74, 66)[20:]
    out["wall_stone"] = few(sewn(s, 128, 44, (44, 40), 12, 16, False) * np.array([1.16, 1.12, 1.04]) + 4)
    s = shrunk(swatch("walls", 2, 0, 672), 72, 72)
    out["plaster"] = few(sewn(s, 224, 96, (44, 44), 12, 17), 44)
    s = shrunk(swatch("walls", 1, 1, 672), 58, 58)
    out["floor_stone"] = few(sewn(s, 128, 128, (32, 32), 9, 18) * np.array([1.0, 0.96, 0.9]), 36)
    s = shrunk(swatch("walls", 2, 1, 672), 64, 64)
    out["top_stone"] = few(sewn(s, 64, 16, (16, 24), 6, 19) * 0.72, 24)
    # boards of all lengths, laid by hand
    a = swatch("walls", 0, 1, 672, 0)
    rows = [(4, 117), (122, 245), (252, 386), (394, 522), (534, 640)]
    r = np.random.default_rng(20)
    f = np.zeros((128, 128, 3))
    y = 0
    k = 0
    while y < 128:
        h = 8
        x = int(r.integers(0, 40))
        end = x + 128
        while x < end:
            n = min(int(r.integers(30, 70)), end - x)
            if end - x - n < 16:
                n = end - x
            top, bottom = rows[int(r.integers(0, 5))]
            w = n * 9
            board = a[top:bottom, 20:652]
            if w < 632:
                at = int(r.integers(0, 632 - w))
                board = board[:, at:at + w]
            b = shrunk(board, n, h - 1, 0.7) * (0.80 + 0.16 * r.random())
            b[:, 0] *= 0.45
            for j in range(n):
                f[y:y + h - 1, (x + j) % 128] = b[:, j]
            for j in (2, n - 3):
                f[y + 2, (x + j) % 128] = (34, 27, 22); f[y + 5, (x + j) % 128] = (34, 27, 22)
            x += n
        f[y + h - 1] = f[y + h - 2] * 0.32
        y += h
        k += 1
    out["floor_plank"] = few((f * 0.84 + f.mean((0, 1)) * 0.16) * np.array([0.98, 0.91, 0.85]), 36) # quiet, so that what stands on it shows
    s = shrunk(swatch("roofs", 0, 1, 680)[120:480], 84, 44)
    # the nine of oa_stuffs (3 x 3, 453 px each)
    of = lambda c, r, w, h, tint=1.0, grey=0.0: _toned(shrunk(swatch("stuffs", c, r, 453, 6), w, h), tint, grey)
    out["grey"] = out["shingle"]
    tinted = lambda a, r, g, b: np.clip(a * np.array([r, g, b]), 0, 255).astype("uint8")
    out["shingle"], out["red"], out["grey"] = tinted(out["grey"], 1.20, 1.02, 0.90), tinted(out["grey"], 1.27, 0.99, 0.84), tinted(out["grey"], 1.10, 1.10, 1.08)
    out["turf"] = few(sewn(of(0, 0, 104, 104, np.array([1.0, 0.98, 0.92]), 0.12), 320, 208, (54, 54), 16, 32), 52)
    out["slab"] = few(sewn(of(1, 0, 88, 88, np.array([0.96, 0.94, 0.90]), 0.1), 320, 208, (46, 46), 14, 33), 44)
    out["wall_board"] = few(sewn(of(0, 1, 64, 64, np.array([0.98, 0.93, 0.86]), 0.1), 128, 44, (44, 34), 8, 34, False))
    out["wall_ochre"] = few(sewn(of(1, 1, 88, 88, np.array([0.90, 0.93, 1.06]), 0.30), 224, 96, (48, 48), 14, 35), 44)
    out["wall_white"] = few(sewn(of(2, 1, 96, 96, np.array([0.96, 0.94, 0.90]), 0.05), 128, 44, (44, 48), 14, 36, False), 48)
    out["wall_ashlar"] = few(sewn(of(1, 2, 74, 74, np.array([1.0, 0.97, 0.90]), 0.1), 128, 44, (44, 38), 10, 37, False))
    out["footing"] = few(sewn(of(2, 2, 62, 62, np.array([1.0, 0.97, 0.9]), 0.15), 128, 32, (32, 30), 9, 38, False))
    out["top_wood"] = few(sewn(s, 64, 16, (16, 24), 6, 21) * 0.62, 20)
    return out


if __name__ == "__main__":
    out, fires, spots = pieces()
    print(fires, spots)
    W = Image.new("RGBA", (560, 420), (74, 62, 44, 255)); x = y = 3; row = 0
    k = Image.open(os.path.join(HERE, "assets/art/characters/peasant/paperdoll/body_idle.png")).convert("RGBA").crop((10, 8, 38, 44))
    out["him"] = k
    for n, im in sorted(out.items(), key=lambda i: -i[1].height):
        if x + im.width > 556:
            x, y, row = 3, y + row + 4, 0
        W.alpha_composite(im, (x, y)); x += im.width + 4; row = max(row, im.height)
    W.resize((1680, 1260), 0).save("/tmp/p.png")
    st = stuff()
    W = Image.new("RGB", (700, 640)); x = y = 0; row = 0
    for n, a in st.items():
        if x + a.shape[1] > 700:
            x, y, row = 0, y + row + 4, 0
        W.paste(Image.fromarray(a), (x, y)); x += a.shape[1] + 4; row = max(row, a.shape[0])
    W.resize((2100, 1920), 0).save("/tmp/st.png")
