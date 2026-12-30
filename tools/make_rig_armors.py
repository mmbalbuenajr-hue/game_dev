#!/usr/bin/env python3
"""The element armors as pieces for the shared skeleton (docs/character.md, docs/elements.md), Manny's choice: nine of twenty designs, then fourteen of twenty-five.

Each has two OpenArt sheets in assets/art/rig/source/<set>/: oa_turnaround (painted over the raven's turnaround: the same man in the same pose, so
the raven's outlines cut them all) and oa_arms (sword, scabbard, shield from the front, the side and behind; below, what hangs on the back from five
sides). Made: assets/art/rig/<set>/, data/rig/<set>.json, assets/art/items/<set>_*.png.
  python3 tools/make_rig_armors.py [look]      then import     (`look`: /tmp/armors.png)
"""
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import label

import make_rig_sets as R

## set -> heads: for each side a box, the row under which only what lies between two columns counts (the shoulders reach in), size in px (and where the
## middle of the head is, if a plume or a snout makes it lopsided);
## light of the body, cloth in the gaps, outline, crispness, light of the head, the shield's size, what hangs on the back
DARK, PALE = "120f16", "2b1d16"
ARMORS = {
    "thorn": {"heads": [((142, 152, 348, 350), 300, 174, 318, 17, 16), ((612, 152, 821, 350), 300, 641, 793, 17, 16), ((1067, 152, 1271, 348), 300, 1089, 1244, 17, 16),
                        ((1501, 152, 1722, 332), 300, 1530, 1692, 17, 15), ((1980, 152, 2191, 332), 300, 2010, 2162, 17, 15)],
              "light": 1.5, "head": 1.4, "cloth": ["1f1a1e", "2a1518"], "ink": DARK, "back": {"wide": 0.056, "tall": 0.033, "at": 3}},
    "grave": {"heads": [((116, 133, 371, 368), 320, 145, 342, 16, 15), ((587, 133, 845, 368), 320, 605, 840, 16, 15), ((1032, 133, 1291, 366), 325, 1161, 1276, 16, 15),
                        ((1489, 133, 1746, 356), 330, 1504, 1737, 16, 15), ((1966, 133, 2219, 356), 330, 1981, 2204, 16, 15)],
              "light": 1.45, "head": 1.35, "cloth": ["1d1d20", "1d1d20"], "ink": DARK, "back": {"wide": 0.056, "tall": 0.034, "at": 3}},
    "bear": {"heads": [((109, 185, 379, 370), 330, 165, 322, 17, 14), ((575, 183, 831, 370), 330, 622, 819, 17, 14), ((1030, 182, 1289, 370), 330, 1089, 1257, 17, 14),
                       ((1503, 184, 1751, 368), 330, 1524, 1742, 17, 14), ((1968, 185, 2219, 368), 330, 1991, 2193, 17, 14)],
             "light": 1.3, "head": 1.1, "cloth": ["26262b", "26262b"], "ink": "1d181a", "back": {"wide": 0.058, "tall": 0.036, "at": 4}},
    "lantern": {"heads": [((57, 172, 405, 363), 298, 171, 301, 20, 14), ((524, 168, 874, 363), 298, 607, 773, 20, 14), ((1001, 168, 1325, 360), 300, 1068, 1241, 19, 14),
                          ((1437, 168, 1782, 350), 300, 1504, 1692, 20, 13), ((1906, 168, 2254, 350), 300, 2001, 2173, 20, 13)],
                "light": 1.5, "head": 1.5, "cloth": ["1c1a1c", "1c1a1c"], "ink": DARK, "back": {"wide": 0.050, "tall": 0.028, "at": -1}},
    "furnace": {"heads": [((160, 147, 319, 303), 280, 160, 319, 14, 15), ((622, 147, 788, 303), 280, 622, 788, 14, 15), ((1060, 147, 1227, 303), 280, 1060, 1227, 14, 15),
                          ((1497, 147, 1667, 300), 280, 1497, 1667, 14, 15), ((2003, 147, 2167, 300), 280, 2003, 2167, 14, 15)],
                "light": 1.35, "head": 1.3, "cloth": ["2a211d", "2a1f19"], "ink": DARK, "back": {"wide": 0.092, "tall": 0.056, "at": 14, "stiff": True}},
    "pyre": {"heads": [((163, 123, 334, 365), 290, 165, 335, 14, 19), ((640, 123, 816, 365), 290, 642, 812, 14, 19), ((1070, 123, 1248, 366), 250, 1125, 1248, 14, 19),
                       ((1507, 123, 1692, 336), 255, 1507, 1688, 14, 17), ((2002, 123, 2181, 332), 260, 2002, 2181, 14, 17)],
             "light": 1.4, "head": 1.3, "cloth": ["211c1b", "211c1b"], "ink": DARK, "back": {"wide": 0.052, "tall": 0.032, "at": 3}},
    "beetle": {"heads": [((148, 143, 363, 360), 310, 180, 330, 16, 17), ((618, 142, 823, 360), 310, 640, 805, 16, 17), ((1065, 141, 1262, 362), 315, 1120, 1252, 15, 17),
                         ((1503, 143, 1705, 332), 320, 1503, 1705, 16, 15), ((1980, 143, 2196, 332), 320, 1980, 2196, 16, 15)],
               "light": 1.1, "head": 1.08, "cloth": ["2b2320", "2b2320"], "ink": PALE, "back": {"wide": 0.056, "tall": 0.033, "at": 3, "stiff": True}},
    "lion": {"heads": [((110, 146, 366, 362), 310, 160, 318, 17, 15), ((567, 147, 823, 362), 310, 640, 812, 17, 15), ((1013, 144, 1281, 358), 310, 1080, 1272, 17, 15),
                       ((1487, 145, 1743, 362), 310, 1505, 1622, 17, 15), ((1963, 145, 2218, 365), 310, 1990, 2185, 17, 15)],
             "light": 1.05, "head": 1.1, "cloth": ["3a332e", "3a332e"], "ink": PALE, "shield": (11, 11, 6), "back": {"wide": 0.056, "tall": 0.033, "at": 3}},
    "dawn": {"heads": [((152, 87, 348, 336), 290, 170, 326, 15, 19), ((635, 87, 834, 336), 290, 650, 812, 15, 19), ((1083, 87, 1289, 336), 270, 1105, 1270, 15, 19),
                       ((1535, 87, 1727, 306), 285, 1545, 1702, 15, 17), ((2003, 87, 2198, 306), 285, 2003, 2198, 15, 17)],
             "light": 1.05, "head": 1.05, "cloth": ["302a28", "302a28"], "ink": PALE, "back": {"wide": 0.050, "tall": 0.034, "at": 9}},
    # the fourteen of 30 Dec 2026 (nature, wind, bone, poison, water)
    "ivy": {"heads": [((145, 153, 341, 338), 322, 168, 322, 16, 15), ((608, 153, 812, 338), 322, 634, 795, 16, 15), ((1048, 147, 1260, 345), 330, 1075, 1245, 17, 15),
                      ((1492, 153, 1700, 332), 318, 1510, 1682, 17, 14), ((1980, 153, 2182, 332), 318, 2005, 2160, 16, 14)],
            "light": 1.45, "head": 1.35, "cloth": ["1d221c", "1b231a"], "ink": DARK, "back": {"wide": 0.054, "tall": 0.033, "at": 3}},
    "mushroom": {"heads": [((80, 133, 420, 334), 292, 175, 325, 21, 16), ((548, 133, 890, 334), 292, 650, 805, 21, 16), ((1008, 135, 1302, 334), 292, 1085, 1250, 19, 16),
                           ((1434, 135, 1772, 325), 292, 1512, 1690, 21, 15), ((1922, 133, 2258, 325), 292, 2005, 2180, 21, 15)],
                 "light": 1.35, "head": 1.2, "cloth": ["2a1f18", "2a1f18"], "ink": DARK, "shield": (9, 12, 6), "back": {"wide": 0.052, "tall": 0.033, "at": 3}},
    "steppe": {"heads": [((158, 93, 385, 345), 302, 160, 302, 17, 19, 236), ((572, 93, 816, 345), 302, 665, 812, 19, 19, 735), ((1028, 93, 1268, 348), 318, 1125, 1262, 18, 19, 1180),
                         ((1465, 93, 1715, 335), 308, 1565, 1712, 19, 18, 1632), ((2005, 93, 2167, 340), 306, 2010, 2155, 13, 18)],
               "light": 1.15, "head": 1.1, "cloth": ["2c2723", "2c2723"], "ink": PALE, "shield": (11, 11, 5), "back": {"wide": 0.054, "tall": 0.034, "at": 3, "turn": [1]}},
    "jade": {"heads": [((118, 105, 376, 350), 318, 185, 310, 20, 19), ((590, 105, 846, 356), 318, 685, 797, 20, 19), ((1030, 105, 1288, 348), 312, 1165, 1248, 20, 19),
                       ((1505, 105, 1760, 338), 314, 1555, 1660, 20, 18), ((1978, 105, 2232, 338), 314, 2040, 2170, 20, 18)],
             "light": 1.5, "head": 1.35, "cloth": ["1a2420", "18221d"], "ink": DARK, "back": {"wide": 0.050, "tall": 0.032, "at": 3, "turn": [1, 2]}},
    "ossuary": {"heads": [((163, 157, 314, 350), 268, 172, 306, 14, 16), ((638, 157, 798, 352), 268, 660, 795, 14, 16), ((1085, 157, 1254, 352), 288, 1172, 1254, 15, 16),
                          ((1520, 157, 1682, 340), 270, 1522, 1628, 14, 15), ((2008, 157, 2162, 340), 268, 2020, 2148, 14, 15)],
                "light": 1.2, "head": 1.12, "cloth": ["221f22", "221f22"], "ink": PALE, "back": {"wide": 0.054, "tall": 0.033, "at": 3}},
    "ram": {"heads": [((75, 178, 400, 358), 322, 170, 305, 21, 15), ((543, 178, 862, 360), 322, 655, 805, 21, 15), ((1060, 178, 1256, 362), 332, 1175, 1256, 15, 15),
                      ((1455, 178, 1750, 345), 322, 1518, 1668, 20, 14), ((1918, 178, 2243, 345), 322, 2008, 2148, 21, 14)],
            "light": 1.3, "head": 1.15, "cloth": ["241d1a", "241d1a"], "ink": DARK, "shield": (11, 11, 5), "back": {"wide": 0.056, "tall": 0.034, "at": 4}},
    "alchemist": {"heads": [((150, 178, 345, 342), 275, 160, 335, 16, 14), ((625, 178, 835, 345), 275, 652, 825, 16, 14), ((1060, 176, 1265, 340), 292, 1182, 1262, 16, 14),
                            ((1512, 176, 1724, 330), 288, 1520, 1650, 16, 13), ((2000, 178, 2194, 330), 275, 2005, 2188, 16, 13)],
                  "light": 1.4, "head": 1.3, "cloth": ["22241a", "22241a"], "ink": DARK, "shield": (10, 13, 6), "back": {"wide": 0.078, "tall": 0.046, "at": 14, "stiff": True}},
    "plague": {"heads": [((78, 170, 397, 385), 318, 160, 315, 21, 16), ((558, 170, 876, 388), 322, 655, 810, 21, 16), ((1016, 170, 1314, 390), 332, 1200, 1295, 20, 16),
                         ((1462, 170, 1778, 362), 322, 1528, 1700, 21, 15), ((1932, 170, 2254, 362), 322, 2005, 2185, 21, 15)],
               "light": 1.6, "head": 1.6, "cloth": ["1a1f1a", "1a1f1a"], "ink": DARK, "back": {"wide": 0.052, "tall": 0.033, "at": 3}},
    "toad": {"heads": [((130, 173, 360, 338), 294, 175, 325, 19, 14), ((600, 173, 834, 338), 294, 650, 828, 19, 14), ((1048, 173, 1280, 340), 292, 1165, 1272, 19, 14),
                       ((1492, 173, 1714, 328), 298, 1505, 1645, 18, 13), ((1985, 173, 2206, 328), 298, 2010, 2190, 18, 13)],
             "light": 1.25, "head": 1.15, "cloth": ["232417", "232417"], "ink": DARK, "shield": (10, 12, 6), "back": {"wide": 0.054, "tall": 0.033, "at": 3}},
    "deepsea": {"heads": [((108, 98, 378, 342), 306, 190, 300, 20, 19), ((610, 98, 856, 342), 306, 695, 805, 19, 19), ((1075, 98, 1282, 342), 306, 1185, 1275, 16, 19),
                          ((1490, 98, 1726, 328), 306, 1535, 1675, 18, 18), ((1962, 98, 2233, 328), 306, 2032, 2166, 20, 18)],
                "light": 1.35, "head": 1.3, "cloth": ["191f2c", "191f2c"], "ink": DARK, "shield": (10, 14, 5), "back": {"wide": 0.054, "tall": 0.032, "at": 3}},
    "drowned": {"heads": [((125, 155, 360, 360), 294, 168, 320, 19, 16), ((590, 155, 828, 360), 294, 655, 808, 19, 16), ((1050, 155, 1294, 360), 294, 1170, 1288, 19, 16),
                          ((1488, 155, 1726, 345), 294, 1512, 1690, 19, 15), ((1970, 155, 2211, 345), 294, 2000, 2188, 19, 15)],
                "light": 1.4, "head": 1.3, "cloth": ["1e2226", "1e2226"], "ink": DARK, "shield": (10, 13, 5), "back": {"wide": 0.054, "tall": 0.033, "at": 3}},
    "turtle": {"heads": [((160, 155, 332, 360), 322, 198, 305, 14, 16), ((625, 155, 802, 360), 320, 695, 800, 15, 16), ((1048, 155, 1255, 360), 318, 1138, 1235, 17, 16),
                         ((1512, 155, 1702, 345), 320, 1535, 1688, 15, 15), ((1998, 155, 2170, 345), 326, 2030, 2150, 14, 15)],
               "light": 1.4, "head": 1.3, "cloth": ["1f2623", "1f2623"], "ink": DARK, "shield": (11, 13, 6), "back": {"wide": 0.052, "tall": 0.032, "at": 4, "stiff": True}},
    "tide": {"heads": [((155, 97, 316, 368), 320, 172, 302, 14, 20), ((625, 97, 793, 365), 314, 692, 790, 14, 20), ((1070, 97, 1256, 368), 316, 1168, 1256, 15, 20),
                       ((1528, 97, 1692, 338), 322, 1538, 1682, 14, 19), ((2008, 97, 2176, 338), 322, 2018, 2164, 14, 19)],
             "light": 1.1, "head": 1.08, "cloth": ["222a3a", "222a3a"], "ink": PALE, "shield": (10, 13, 6), "back": {"wide": 0.054, "tall": 0.034, "at": 3, "turn": [1]}},
    "pike": {"heads": [((138, 85, 345, 355), 322, 192, 288, 17, 20), ((593, 85, 878, 358), 334, 675, 800, 22, 20, 738), ((1030, 85, 1322, 360), 322, 1145, 1258, 22, 20, 1190),
                       ((1498, 85, 1750, 345), 326, 1575, 1690, 19, 19, 1640), ((2010, 85, 2192, 348), 330, 2052, 2150, 15, 19)],
             "light": 1.3, "head": 1.25, "cloth": ["1a2130", "1a2130"], "ink": DARK, "shield": (8, 14, 5), "back": {"wide": 0.052, "tall": 0.033, "at": 3}},
}


# Sheets where the painter gave the back view the open face of the front: where the hood goes.
HOODS = {"drowned": [(1522, 268, 1690, 318), (2024, 272, 2162, 324)]}


def parts(on: np.ndarray, least: int) -> list:
    """The separate things on a sheet: boxes."""
    named, n = label(on)
    out = []
    for j in range(1, n + 1):
        y, x = np.nonzero(named == j)
        if len(y) > least:
            out.append((int(x.min()), int(y.min()), int(x.max()) + 1, int(y.max()) + 1))
    return out


def places(on: np.ndarray) -> list:
    """Middle and feet of the five men."""
    out = []
    for x0, y0, x1, y1 in sorted(parts(on, 20000)):
        low = np.nonzero(on[430:y1, x0:x1].any(0))[0]
        out.append((x0 + (int(low.min()) + int(low.max())) / 2, y1))
    return out


def opened(path: str) -> tuple:
    a = Image.open(R.ART / "source" / path).convert("RGBA")
    grey = Image.new("RGBA", a.size, (128, 128, 128, 255))
    if a.getextrema()[3][0] < 128:  # (one sheet came without its grey: only what is solid counts, not the glow round it)
        a.putalpha(a.getchannel("A").point(lambda v: 0 if v < 200 else 255))
    grey.alpha_composite(a)
    im = np.asarray(grey.convert("RGB")).astype(float)
    return im, R.solid(im)


# Fronts drawn by hand, where the painter turned the head aside: 15 x 16 px, the neck's middle at x 7.
FRONTS = {"turtle": ("""
......bHb......
......BHB......
.....dBHBd.....
...dmmbHbmmd...
..dmlhlBlhlmd..
.dmlhhlBlhhlmd.
.dmllmmBmmllmd.
.dmkkkmBmkkkmd.
.dmkOkBHBkOkmd.
dBmmdBHhHBdmmBd
.dmmmBHHHBmmmd.
.dmdkBBHBBkdmd.
..dmkkBHBkkmd..
..dlmkkBkkmld..
...dmdkkkdmd...
....ddkkkdd....""", {"d": "2a453b", "m": "4b7263", "l": "7da68c", "h": "b8d2b0", "b": "7a5632", "B": "bd8f55", "H": "ecd2a2", "k": "0f1214", "O": "f0b850"})}


def drawn(rows: str, tones: dict) -> np.ndarray:
    lines = rows.split()
    out = np.zeros((len(lines), len(lines[0]), 4), np.uint8)
    for y, line in enumerate(lines):
        for x, c in enumerate(line):
            if c != ".":
                out[y, x] = [int(tones[c][k:k + 2], 16) for k in (0, 2, 4)] + [255]
    return out


def hooded(set_: str, im: np.ndarray, on: np.ndarray) -> np.ndarray:
    im = im.copy()
    for x0, y0, x1, y1 in HOODS.get(set_, []):  # seen from behind there is his hood, not an open face
        yy, xx = np.mgrid[y0:y1, x0:x1]
        dark = (im[y0:y1, x0:x1].max(2) < 62) & on[y0:y1, x0:x1]
        mid = (x0 + x1) / 2
        fold = np.sin((yy - y0 + ((xx - mid) / 22.0) ** 2) / 15.0 * 2 * np.pi) * 0.16  # it hangs in folds like his scarf
        light = (0.72 + 0.4 * np.clip((yy - y0) / 26.0, 0, 1) + fold) * (1 - 0.35 * np.abs(xx - mid) / (x1 - mid))
        im[y0:y1, x0:x1][dark] = (np.array([40, 46, 52.0]) * light[..., None])[dark]
    return im


def heads(set_: str, spec: dict):
    def make(im, on):
        im = hooded(set_, im, on)
        for i, ((x0, y0, x1, y1), row, a, b, w, h, *mid) in enumerate(spec["heads"]):
            only = on.copy()
            only[row:, :a] = False
            only[row:, b:] = False
            c = np.zeros((48, 48, 4), np.uint8)
            R.put(c, R.down(im, only, (x0, y0, x1, y1), w, h, 0.8, spec["head"]),
                  R.NECK[0] - (round((mid[0] - x0) / (x1 - x0) * w) if mid else w // 2) - (1 if w % 2 else 0) + (i == 2), R.NECK[1] - h)
            if i == 0 and set_ in FRONTS:
                c[:] = 0
                px = drawn(*FRONTS[set_])
                R.put(c, px, R.NECK[0] - 8, R.NECK[1] - len(px))
            yield R.crop(c)
    return make


def back(set_: str, im: np.ndarray, on: np.ndarray, boxes: list, spec: dict) -> None:
    sheet = Image.new("RGBA", (40 * 5, 24))
    fine = []
    for i, (x0, y0, x1, y1) in enumerate(boxes):
        top = np.nonzero(on[y0:y0 + max((y1 - y0) // 14, 6), x0:x1].any(0))[0]
        mid = (int(top.min()) + int(top.max())) / 2 if not spec.get("stiff") else (x1 - x0) / 2
        px = R.down(im, on, (x0, y0, x1, y1), round((x1 - x0) * spec["wide"]), min(round((y1 - y0) * spec["tall"]), 20), 0.8, 1.25)
        if i in spec.get("turn", []):  # painted blowing the wrong way
            px, mid = px[:, ::-1], x1 - x0 - mid
        sheet.alpha_composite(R.edged(px), (max(40 * i + round(20 - mid * spec["wide"]) - 1, 40 * i), 2))
        whole = np.dstack([np.clip(im * 1.25, 0, 255), on * 255.0])[y0:y1, x0:x1]
        fine.append([whole[:, ::-1] if i in spec.get("turn", []) else whole, max(20 - mid * spec["wide"], 0), 3, (x1 - x0) * spec["wide"], min((y1 - y0) * spec["tall"], 20)])
    sheet.save(R.ART / set_ / "back.png", optimize=True)
    R.fine_cape(fine, R.ART / set_ / "cape_fine.png")


def arms(set_: str, im: np.ndarray, on: np.ndarray, boxes: list, spec: dict) -> None:
    for name, (x0, y0, x1, y1), down_, long_, wide in ((f"{set_}_sword", boxes[0], 0.15, 19.0, 1.25), (f"{set_}_sword_sheathed", boxes[1], 0.25, 18.0, 1.0)):
        cols = np.nonzero(on[y0 + round((y1 - y0) * 0.75), x0:x1])[0]
        hand = (x0 + float(cols.mean()), y0 + (y1 - y0) * down_)
        got = R.turned(im, on, (x0, y0, x1, y1), hand, long_, wide)
        R.edged(np.dstack([np.clip(got[..., :3] * 1.2, 0, 255), got[..., 3]]).astype(np.uint8), 90).save(R.ITEMS / f"{name}_held.png")
        if not name.endswith("sheathed"):
            R.icon(got.astype(np.uint8), name)
    w, h, side = spec.get("shield", (9, 13, 5))
    for name, box, wide in ((f"{set_}_shield_held", boxes[2], w), (f"{set_}_shield_side", boxes[3], side), (f"{set_}_shield_back", boxes[4], w)):
        R.edged(R.down(im, on, box, wide, h, 1.0, 1.25)).save(R.ITEMS / f"{name}.png")
    x0, y0, x1, y1 = boxes[2]
    R.icon(np.dstack([im, on * 255.0])[y0:y1, x0:x1].astype(np.uint8), f"{set_}_shield")


def icons(set_: str, im: np.ndarray, on: np.ndarray, front: dict, spec: dict) -> None:
    (x0, y0, x1, y1), row, a, b, *_ = spec["heads"][0]
    only = on.copy()
    only[row:, :a] = False
    only[row:, b:] = False
    R.icon(np.dstack([im, only * 255.0])[y0:y1, x0:x1].astype(np.uint8), f"{set_}_helm")
    for name, pieces in (("plate", ["torso", "plate_r", "plate_l"]), ("greaves", ["tabard", "thigh_r", "thigh_l", "shin_r", "shin_l", "boot_r", "boot_l"])):
        m = Image.new("L", (im.shape[1], im.shape[0]))
        for p in pieces:
            for q in front[p][0]:
                ImageDraw.Draw(m).polygon(q, fill=255)
        keep = (np.asarray(m) > 0) & on
        keep[:300 if name == "plate" else 0] = False
        R.icon(np.dstack([im, keep * 255.0]).astype(np.uint8), f"{set_}_{name}")


def main() -> None:
    raven = places(opened("raven/oa_turnaround.png")[1])
    for set_, spec in ARMORS.items():
        im, on = opened(f"{set_}/oa_turnaround.png")
        views = []
        for view, (x, y), (rx, ry) in zip(R.RAVEN, places(on), raven):
            at = lambda p: (p[0] + x - rx, p[1] + y - ry)
            views.append({n: ([[at(p) for p in q] for q in polys], at(a), at(b)) for n, (polys, a, b) in view.items()})
        R.SETS[set_] = (f"rig/source/{set_}", views, R.MAN, {"": spec["light"]}, spec["cloth"], spec["ink"], 0.9)
        R.HEADS[set_] = heads(set_, spec)
        b = spec["back"]
        R.CAPES[set_] = {"picture": f"res://assets/art/rig/{set_}/back.png", "cell": [40, 24], "at": [20, b["at"]], "top": 4, "long": 13, "storm": 0.0}
        if b.get("stiff"):
            R.CAPES[set_]["stiff"] = True
        R.cut(set_)
        icons(set_, im, on, views[0], spec)
        im, on = opened(f"{set_}/oa_arms.png")
        boxes = sorted(parts(on, 1500), key=lambda q: (q[1] > 480, q[0]))
        assert len(boxes) == 10, (set_, boxes)
        arms(set_, im, on, boxes[:5], spec)
        back(set_, im, on, boxes[5:], b)
    if "look" in sys.argv:
        look()
    print("made")


def look() -> None:
    im = Image.new("RGBA", (1900, len(ARMORS) * 170), (96, 88, 74, 255))
    for r, set_ in enumerate(ARMORS):
        x = 4
        for v in R.VIEWS:
            got = R.edged(np.asarray(Image.open(R.ART / set_ / v / "helm.png")))
            im.alpha_composite(got.resize((got.width * 7, got.height * 7), 0), (x, r * 170 + 4))
            x += 165
        for n in ("sword", "shield", "helm", "plate", "greaves", "sword_held", "sword_sheathed_held", "shield_held", "shield_side", "shield_back"):
            got = Image.open(R.ITEMS / f"{set_}_{n}.png").convert("RGBA")
            im.alpha_composite(got.resize((got.width * 5, got.height * 5), 0), (x, r * 170 + 4))
            x += got.width * 5 + 8
        got = Image.open(R.ART / set_ / "back.png")
        im.alpha_composite(got.resize((got.width * 3, got.height * 3), 0), (830, r * 170 + 98))
    im.convert("RGB").save("/tmp/armors.png")


if __name__ == "__main__":
    main()
