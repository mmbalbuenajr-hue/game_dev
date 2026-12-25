"""The farm animals (docs/animals.md): small models of balls like the griffin's (make_griffin_art.py), turned to five views.

Output per look: assets/art/animals/<look>.png, one sheet: five blocks down (views s, se, e, ne, n), in each a row of frames:
stand 2, walk 6, eat 4, lie 2 (COLUMNS); data/animals/sheets.json (cell, foot). Young ones are the same models smaller, with
bigger heads. Also their houses, troughs and fences (parts for make_home_art.py: animal_parts) and the bag's pictures of them.
"""
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_griffin_art as g  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / "assets/art/animals"
CLIPS = [("stand", 2), ("walk", 6), ("eat", 4), ("lie", 2)]

g.RAMPS.update({
    "white": ["8c8a84", "b4b0a6", "d6d1c4", "ece8da", "fbf8ee"], "black": ["0e0c0e", "1a181b", "282529", "3a363b", "504b50"],
    "red": ["3c1a10", "5e2a18", "864024", "a85a34", "c87e50"], "dun": ["5a4430", "7e6244", "a4845c", "c4a67a", "dcc49c"],
    "pink": ["8a4a44", "b06a60", "cf8c80", "e6aca0", "f4cabe"], "horn": ["5a4c36", "88785a", "b4a480", "d6caa6", "eee6cc"],
    "hoof": ["14100e", "221b17", "342a24", "483b33", "5c4d43"], "fleece": ["8e877a", "b5ad9d", "d5cdbc", "e9e3d4", "f7f3e8"],
    "comb": ["5c0e10", "8a1a18", "b82c24", "d64a38", "ea7058"], "buff": ["6a4218", "946226", "c08a3c", "deae60", "f2ce8c"],
    "grey": ["34302e", "4e4844", "6c645e", "8c837b", "aaa198"], "eye": ["050404", "080606", "0c0909", "120e0e", "1a1515"],
    "brown": ["2c1a10", "46291a", "643e28", "825438", "a07050"],
})
g.NAMES = list(g.RAMPS)
g.INK = np.array([[tuple(int(c[i:i + 2], 16) for i in (0, 2, 4)) for c in g.RAMPS[n]] for n in g.NAMES], np.uint8)


def four_legs(m, hips, width, top, r, what, t, clip, stride, end="hoof", lower=None):
    """hips: x of the fore and the hind pair. A four-beat walk."""
    for f, x in enumerate(hips):
        for side in (-1, 1):
            swing = up = 0.0
            if clip == "walk":
                p = (t + (0.25 if side < 0 else 0.75) * (1 if f == 0 else 1) + (0.0 if f == 0 else -0.25)) % 1.0
                if p < 0.6:
                    swing = stride * (1 - 2 * p / 0.6)
                else:
                    q = (p - 0.6) / 0.4
                    swing = -stride * math.cos(math.pi * q)
                    up = stride * 0.7 * math.sin(math.pi * q)
            y = side * width
            if clip == "lie":
                m.rod((x, y, r * 1.6), (x + top * 0.45, y * 1.15, r), r, r * 0.8, what)
                m.ball((x + top * 0.5, y * 1.15, r * 0.9), r * 0.85, end)
                continue
            knee = (x + swing * 0.4 + (0.6 if f == 0 else -0.7) * r, y, top * 0.5 + up * 0.7)
            foot = (x + swing, y, r * 0.9 + up)
            m.curve([(x, y * 0.85, top), knee, foot], [r * 1.45, r * 1.05, r * 0.85], lower or what)
            m.ball((foot[0] + 0.3, foot[1], foot[2] - 0.2), r * 1.0, end)


def cow(look, clip, t, young):
    m = g.Model()
    k = 0.6 if young else 1.0
    coat, patch = {"red": ("red", "white"), "pied": ("white", "black")}[look]
    lie = clip == "lie"
    z = (6.4 if lie else 15.0) * k
    leg = 9.5 * k if not young else 7.6
    if young and not lie:
        z = 10.6
    breath = 0.25 * math.sin(math.tau * t) if clip in ("stand", "lie") else 0.0
    m.curve([(-12 * k, 0, z + 0.6 * k), (-5 * k, 0, z - 0.2), (4 * k, 0, z - 0.2), (10 * k, 0, z + 0.3)], [6.0 * k, (6.9 + breath) * k, (6.8 + breath) * k, 6.0 * k], coat)
    for x, y, zz, r in [(-9, 4.6, 2.6, 3.4), (3, -4.8, 2.2, 3.6), (-2, 5.4, 0.6, 2.6), (-5, -5.0, -1.0, 3.0), (8, 4.6, 1.8, 2.6), (-13, -2, 3, 2.8)]:
        m.ball((x * k, y * k, z + zz * k), (r + 0.4) * k, patch)
    m.rod((-12 * k, 0, z + 5.6 * k), (9 * k, 0, z + 5.6 * k), 1.5 * k, 1.5 * k, coat, 0.4)
    if not young and not lie:
        m.ball((-7.5, 0, z - 6.0), 3.2, "pink", 0.3)
        for y in (-1.3, 1.3):
            m.ball((-7.2, y, z - 8.6), 0.8, "pink")
    four_legs(m, (8.5 * k, -10.5 * k), 3.9 * k, leg, 1.65 * k if not young else 1.2, coat, t, clip, 3.6 * k)
    down = {"eat": 1.0, "lie": 0.15}.get(clip, 0.0)
    if clip == "eat":
        down -= 0.10 * (0.5 - 0.5 * math.cos(math.tau * t * 2))
    h = 3.6 if not young else 2.9
    head = np.array([(17.5 - 1.0 * down) * k, 0, z + (6.0 - 14.4 * down) * k])
    if young:
        head[2] = max(head[2], 2.6)
    m.curve([(9 * k, 0, z + 2.4 * k), tuple(head + (-2.0 * k, 0, 0.6))], [5.0 * k, 3.4 * k], coat)
    m.ball(head, h, coat if look == "red" else patch)
    nose = head + np.array([4.2 * k + 0.4, 0, -2.2 * k - 1.8 * down * k])
    m.rod(head + (1.0, 0, -0.6), nose, h * 0.86, h * 0.66, "white", 0.2)
    m.ball(nose + (0.7, 0, -0.2), h * 0.62, "pink")
    for s in (-1, 1):
        m.ball(head + (2.0 * k, s * h * 0.80, 0.9), 0.75, "eye")
        m.ball(nose + (1.6 * k, s * 0.9, 0.3), 0.45, "eye")
        m.rod(head + (-1.0, s * h * 0.8, 1.2), head + (-1.8, s * (h + 3.0), 0.8), 1.25, 0.8, coat if look == "red" else patch, 0.3)
        if not young:
            m.curve([head + (-0.4, s * 2.0, 2.8), head + (0.0, s * 4.6, 4.2), head + (1.0, s * 5.2, 6.4)], [1.0, 0.85, 0.5], "horn", 0.4)
    wag = 1.6 * math.sin(math.tau * t)
    m.curve([(-17 * k, 0, z + 4.4 * k), (-18.6 * k, wag * 0.4, z), (-18.4 * k, wag, max(z - 7.0 * k, 1.8))], [1.1 * k, 0.8 * k, 0.8 * k], coat)
    m.ball((-18.4 * k, wag, max(z - 8.0 * k, 1.4)), 1.5 * k, patch)
    return m


def sheep(look, clip, t, young):
    m = g.Model()
    k = 0.62 if young else 1.0
    lie = clip == "lie"
    z = (5.0 if lie else 9.6) * k + (0.8 if young and not lie else 0.0)
    wool = look == "woolly"
    r = (6.6 if wool else 4.7) * k
    breath = 0.2 * math.sin(math.tau * t) if clip in ("stand", "lie") else 0.0
    m.curve([(-6.5 * k, 0, z), (0, 0, z + 0.3), (5.5 * k, 0, z)], [r * 0.92, r + breath, r * 0.9], "fleece")
    if wool:  # tufts all over
        for i in range(46):
            a, b = i * 2.399963, math.acos(1 - 2 * (i + 0.5) / 46)
            m.ball((math.cos(a) * math.sin(b) * 11.0 * k, math.sin(a) * math.sin(b) * (r - 0.3), z + math.cos(b) * (r - 0.4)), 1.75 * k, "fleece", 0.7 * ((i % 3) - 1) * 0.6)
    four_legs(m, (5.2 * k, -5.6 * k), 2.7 * k, 5.6 * k + (0.8 if young else 0), 1.05 * k + 0.1, "black", t, clip, 2.6 * k)
    down = {"eat": 1.0, "lie": 0.1}.get(clip, 0.0)
    if clip == "eat":
        down -= 0.12 * (0.5 - 0.5 * math.cos(math.tau * t * 2))
    head = np.array([(11.6 - 0.8 * down) * k, 0, z + (4.6 - 9.8 * down) * k])
    head[2] = max(head[2], 2.2)
    h = 2.7 if not young else 2.2
    m.curve([(6 * k, 0, z + 1.6 * k), tuple(head + (-1.2, 0, 0.3))], [4.2 * k, 2.8 * k], "fleece")
    m.ball(head, h, "black", 0.3)
    m.rod(head, head + (3.0 * k + 0.4, 0, -1.6 * k - down * k), h * 0.9, h * 0.62, "black", 0.5)
    if wool:
        for y in (-1.4, 0, 1.4):
            m.ball(head + (-0.6, y * k, 2.3 * k), 1.5 * k, "fleece", 0.3)
    for s in (-1, 1):
        m.ball(head + (1.4, s * h * 0.78, 0.6), 0.6, "white", 0.8)
        m.ball(head + (1.8, s * h * 0.85, 0.55), 0.42, "eye")
        m.rod(head + (-0.6, s * h * 0.8, 0.6), head + (-1.2, s * (h + 2.2), -0.3), 1.0, 0.7, "black", 0.8)
    m.rod((-9.5 * k, 0, z + 0.8 * k), (-11.4 * k, 0.4 * math.sin(math.tau * t), z - 1.8 * k), 1.6 * k, 1.2 * k, "fleece", 0.2)
    return m


def pig(look, clip, t, young):
    m = g.Model()
    k = 0.52 if young else 1.0
    lie = clip == "lie"
    z = (5.2 if lie else 8.8) * k + (0.6 if young and not lie else 0.0)
    breath = 0.25 * math.sin(math.tau * t) if clip in ("stand", "lie") else 0.0
    m.curve([(-8 * k, 0, z + 0.4 * k), (-1 * k, 0, z), (6.5 * k, 0, z + 0.2 * k)], [5.7 * k, (6.5 + breath) * k, 5.6 * k], "pink")
    if look == "spotted":
        for x, y, zz, r in [(-7, 3.4, 3.2, 2.8), (2, -4.0, 3.0, 3.0), (-2, 5.0, 0.4, 2.2), (-9, -3.4, 1.2, 2.4), (6, 3.8, 2.4, 2.0)]:
            m.ball((x * k, y * k, z + zz * k), (r + 0.3) * k, "grey", -0.6)
    for i in range(8):  # bristles along its back, as pigs had then
        m.rod(((-9 + i * 2.2) * k, 0, z + 5.6 * k), ((-9.8 + i * 2.2) * k, 0, z + 7.2 * k), 0.75 * k, 0.4 * k, "red", 0.4)
    four_legs(m, (5.4 * k, -6.8 * k), 3.1 * k, 5.2 * k + (0.6 if young else 0), 1.35 * k + 0.1, "pink", t, clip, 2.4 * k)
    down = {"eat": 1.0, "lie": 0.2}.get(clip, 0.0)
    if clip == "eat":
        down -= 0.2 * (0.5 - 0.5 * math.cos(math.tau * t * 2))
    head = np.array([11.0 * k, 0, z + (1.4 - 4.0 * down) * k])
    m.ball(head, 4.5 * k + (0.4 if young else 0), "pink", 0.2)
    snout = head + np.array([4.8 * k, 0, -1.6 * k])
    m.rod(head + (2 * k, 0, -0.8 * k), snout, 3.0 * k, 2.2 * k + 0.1, "pink", 0.3)
    m.ball(snout + (0.9 * k, 0, 0), 2.0 * k + 0.1, "pink", -0.7)
    for s in (-1, 1):
        m.ball(snout + (2.6 * k, s * 0.8 * k, 0.3), 0.5, "eye")
        m.ball(head + (2.6 * k, s * 3.1 * k, 1.5 * k), 0.62, "eye")
        m.rod(head + (-0.4 * k, s * 2.9 * k, 3.2 * k), head + (2.4 * k, s * 4.4 * k, 3.0 * k), 1.7 * k, 0.9 * k, "pink", -0.4)
    a = math.tau * t
    for i in range(9):
        q = i / 8
        m.ball((-(13.4 + q * 2.0) * k, math.cos(q * 9 + a * 0.3) * 1.3 * k, z + (2.6 + math.sin(q * 9) * 1.3) * k), 0.7 * k + 0.1, "pink", -0.2)
    return m


def goat(look, clip, t, young):
    m = g.Model()
    k = 0.6 if young else 1.0
    coat = {"brown": "brown", "dun": "dun"}[look]
    lie = clip == "lie"
    z = (4.6 if lie else 10.8) * k + (0.8 if young and not lie else 0.0)
    breath = 0.2 * math.sin(math.tau * t) if clip in ("stand", "lie") else 0.0
    m.curve([(-7.5 * k, 0, z + 0.4 * k), (-1, 0, z), (6 * k, 0, z + 0.4 * k)], [4.4 * k, (4.9 + breath) * k, 4.5 * k], coat)
    m.rod((-8 * k, 0, z + 3.9 * k), (6 * k, 0, z + 4.1 * k), 1.2 * k, 1.2 * k, "black", 0.2)
    m.curve([(-5 * k, 0, z - 2.6 * k), (3 * k, 0, z - 2.8 * k)], [3.0 * k, 3.0 * k], "white", -0.6)
    if not young and not lie:
        m.ball((-5.0, 0, z - 4.6), 2.0, "pink")
    four_legs(m, (5.2 * k, -6.4 * k), 2.6 * k, 6.8 * k + (0.8 if young else 0), 1.05 * k + 0.1, coat, t, clip, 2.9 * k)
    down = {"eat": 1.0, "lie": 0.0}.get(clip, 0.0)
    if clip == "eat":
        down -= 0.12 * (0.5 - 0.5 * math.cos(math.tau * t * 2))
    head = np.array([(11.4 + 0.6 * down) * k, 0, z + (7.0 - 14.0 * down) * k])
    head[2] = max(head[2], 2.6)
    m.curve([(5.6 * k, 0, z + 1.8 * k), tuple(head + (-1.0, 0, 0))], [3.7 * k, 2.4 * k], coat)
    h = 2.5 if not young else 2.1
    m.ball(head, h, coat, 0.2)
    nose = head + np.array([3.4 * k + 0.3, 0, -1.6 * k - 0.8 * down * k])
    m.rod(head, nose, h * 0.9, h * 0.6, "white", 0.0)
    m.ball(nose + (0.6, 0, 0), h * 0.5, "grey")
    if not young:
        m.rod(nose + (-0.8, 0, -1.4), nose + (-1.4, 0, -4.2), 0.95, 0.4, "white", -0.4)  # its beard
        for s in (-1, 1):
            m.curve([head + (-0.4, s * 1.1, 2.2), head + (-1.8, s * 1.8, 5.4), head + (-4.4, s * 2.6, 6.8)], [1.0, 0.85, 0.5], "horn", 0.2)
    for s in (-1, 1):
        m.ball(head + (1.4, s * h * 0.82, 0.6), 0.6, "eye")
        m.rod(head + (-0.8, s * h * 0.8, 0.8), head + (-1.8, s * (h + 2.2), -0.6), 0.95, 0.6, coat, 0.5)
    m.rod((-11.2 * k, 0, z + 2.8 * k), (-12.8 * k, 0.5 * math.sin(math.tau * t), z + 5.2 * k), 1.1 * k, 0.8 * k, "black", 0.4)
    return m


def hen(look, clip, t, young):
    m = g.Model()
    if young:
        z = 2.7 if clip != "lie" else 1.9
        m.ball((-0.3, 0, z), 2.1, "buff", 0.7)
        dip = 1.7 if clip == "eat" and t % 0.5 < 0.25 else 0.0
        head = np.array([1.5 + dip * 0.5, 0, z + 1.9 - dip])
        m.ball(head, 1.5, "buff", 0.9)
        m.ball(head + (1.6, 0, -0.2), 0.7, "beak", 0.6)
        for s in (-1, 1):
            m.ball(head + (0.8, s * 1.0, 0.3), 0.5, "eye")
            if clip != "lie":
                m.rod((0 + (s * 0.8 * math.sin(math.tau * t) if clip == "walk" else 0), s * 0.8, 0.5), (0, s * 0.8, 1.6), 0.45, 0.45, "claw")
        return m
    coat, dark = {"white": ("white", "white"), "buff": ("buff", "red"), "black": ("black", "black")}[look]
    lie = clip == "lie"
    z = 3.6 if lie else 6.0
    m.curve([(-2.6, 0, z + 0.5), (0, 0, z), (2.2, 0, z + 0.6)], [3.0, 3.6, 3.0], coat)
    for s in (-1, 1):  # wings
        m.curve([(1.2, s * 3.0, z + 0.6), (-1.6, s * 3.2, z + 0.2), (-4.2, s * 2.4, z + 0.6)], [1.7, 1.9, 1.0], dark, 0.1)
    for y, zz in ((0, 5.0), (-0.9, 4.2), (0.9, 4.2), (0, 3.0)):  # tail feathers
        m.rod((-3.4, y, z + 1.2), (-6.0, y * 1.4, z + zz), 1.3, 0.8, dark, 0.3 if y else 0.6)
    peck = {"eat": [0.2, 1.0, 0.7, 1.0][int(t * 4) % 4]}.get(clip, 0.0)
    bob = 0.7 * math.sin(math.tau * t * 2) if clip == "walk" else 0.0
    head = np.array([4.0 + bob + 1.4 * peck, 0, z + 5.0 - 7.4 * peck])
    head[2] = max(head[2], 1.8)
    m.curve([(2.4, 0, z + 1.4), tuple(head)], [2.5, 1.7], coat, 0.3)
    m.ball(head, 1.85, coat, 0.5)
    m.rod(head + (1.3, 0, -0.1), head + (3.0, 0, -0.5), 0.85, 0.45, "beak", 0.6)
    for x, zz in ((-0.9, 1.9), (0.2, 2.4), (1.2, 1.9)):
        m.ball(head + (x, 0, zz), 0.95, "comb", 0.4)
    m.ball(head + (1.5, 0, -1.7), 0.8, "comb")
    for s in (-1, 1):
        m.ball(head + (0.9, s * 1.35, 0.4), 0.5, "eye")
        if not lie:
            p = math.sin(math.tau * (t + (0.5 if s > 0 else 0))) if clip == "walk" else 0.0
            foot = (0.4 + p * 1.7, s * 1.4, 0.7 + max(0.0, math.cos(math.tau * (t + (0.5 if s > 0 else 0)))) * (1.2 if clip == "walk" else 0))
            m.rod((0.2, s * 1.4, z - 2.4), foot, 0.6, 0.55, "claw")
            m.rod(foot, (foot[0] + 1.5, foot[1], 0.55), 0.55, 0.4, "claw", 0.4)
    return m


KINDS = {  # kind: (maker, looks, cell)
    "chicken": (hen, ["buff", "white", "black"], 32), "cow": (cow, ["red", "pied"], 64), "sheep": (sheep, ["woolly", "shorn"], 48),
    "pig": (pig, ["pink", "spotted"], 48), "goat": (goat, ["brown", "dun"], 48),
}


def sheets() -> None:
    ART.mkdir(parents=True, exist_ok=True)
    info = {}
    n = sum(c for _, c in CLIPS)
    for kind, (make, looks, cell) in KINDS.items():
        g.W = g.H = cell
        g.FOOT = (cell // 2, cell * 3 // 4)
        for young in (False, True):
            for look in looks:
                if young and kind in ("chicken",) and look != looks[0]:
                    continue
                img = np.zeros((cell * 5, cell * n, 4), np.uint8)
                col = 0
                for clip, count in CLIPS:
                    for i in range(count):
                        m = make(look, clip, i / count, young)
                        for r, deg in enumerate(g.VIEWS.values()):
                            out = g.draw(m, np.zeros(3), deg)[0]
                            img[r * cell:(r + 1) * cell, col * cell:(col + 1) * cell] = out
                        col += 1
                Image.fromarray(img).save(ART / f"{kind}_{look}{'_young' if young else ''}.png")
        info[kind] = {"cell": cell, "foot": g.FOOT, "looks": looks}
    (ROOT / "data/animals").mkdir(parents=True, exist_ok=True)
    (ROOT / "data/animals/sheets.json").write_text(json.dumps({"clips": {c: [sum(k for _, k in CLIPS[:i]), k] for i, (c, k) in enumerate(CLIPS)}, "kinds": info}, separators=(",", ":")) + "\n")


if __name__ == "__main__":
    sheets()
    print("animals drawn")
