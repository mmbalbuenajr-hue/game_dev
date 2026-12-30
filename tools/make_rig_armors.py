#!/usr/bin/env python3
"""The nine element armors as pieces for the shared skeleton (docs/character.md, docs/elements.md), Manny's choice of twenty designs.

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

## set -> heads: for each side a box, the row under which only what lies between two columns counts (the shoulders reach in), size in px;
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
}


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
    im = np.asarray(Image.open(R.ART / "source" / path).convert("RGB")).astype(float)
    return im, R.solid(im)


def heads(spec: dict):
    def make(im, on):
        for i, ((x0, y0, x1, y1), row, a, b, w, h) in enumerate(spec["heads"]):
            only = on.copy()
            only[row:, :a] = False
            only[row:, b:] = False
            c = np.zeros((48, 48, 4), np.uint8)
            R.put(c, R.down(im, only, (x0, y0, x1, y1), w, h, 0.8, spec["head"]), R.NECK[0] - w // 2 - (1 if w % 2 else 0) + (i == 2), R.NECK[1] - h)
            yield R.crop(c)
    return make


def back(set_: str, im: np.ndarray, on: np.ndarray, boxes: list, spec: dict) -> None:
    sheet = Image.new("RGBA", (40 * 5, 24))
    for i, (x0, y0, x1, y1) in enumerate(boxes):
        top = np.nonzero(on[y0:y0 + max((y1 - y0) // 14, 6), x0:x1].any(0))[0]
        mid = (int(top.min()) + int(top.max())) / 2 if not spec.get("stiff") else (x1 - x0) / 2
        px = R.down(im, on, (x0, y0, x1, y1), round((x1 - x0) * spec["wide"]), min(round((y1 - y0) * spec["tall"]), 20), 0.8, 1.25)
        sheet.alpha_composite(R.edged(px), (max(40 * i + round(20 - mid * spec["wide"]) - 1, 40 * i), 2))
    sheet.save(R.ART / set_ / "back.png", optimize=True)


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
    (x0, y0, x1, y1), row, a, b, _, _ = spec["heads"][0]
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
        R.HEADS[set_] = heads(spec)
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
