"""Where every monster's eyes are (docs/factions.md "Frenzy"): data/monsters/eyes.json, read by GoblinRig.eyes().

The painted heads of those on two legs have their eyes in a few set colors (make_goblins, make_bodies): found by those; OWN corrects what is not found, or is
an earring. Animals (px of the net, with the bones each hangs on) and spiders (px of the body's picture) are measured by hand.
Run it again after making a body anew:  python3 tools/make_eyes.py
"""
import glob
import json

import numpy as np
from PIL import Image
from scipy.ndimage import label

TONES = [(255, 214, 70), (250, 214, 74), (150, 226, 255), (206, 130, 255), (255, 70, 40), (255, 60, 40), (255, 210, 90), (255, 190, 60), (255, 170, 60),
         (240, 226, 120), (250, 220, 90), (226, 232, 214), (190, 240, 255), (132, 226, 96)]
VIEWS = ("south", "south_east", "east")

# (body, look): what is seen from the south, the south east, the east; None = as found; px of the piece
OWN = {
    ("corpse", 1): (None, [(26, 14), (34, 14)], [(30, 14)]),
    ("necro", 2): ([(16, 38), (24, 38)], [(24, 42), (30, 42)], [(30, 42)]),
    ("wraith", 0): ([(18, 18), (23, 18)], [(18, 18), (24, 18)], [(26, 18)]),
    ("wraith", 1): (None, None, [(22, 18)]),
    ("wraith", 2): (None, None, [(46, 30)]),
    ("brute", 1): (None, None, [(26, 18)]),
    ("chief", 1): ([(30, 34), (46, 34)], [(42, 34), (54, 34)], None),
    ("grunt", 0): ([(22, 14), (34, 14)], [(26, 14), (36, 14)], [(22, 14)]),
    ("grunt", 1): (None, None, [(34, 30)]),
    ("grunt", 2): ([(22, 26), (34, 26)], [(26, 26), (34, 26)], [(26, 30)]),
    ("shaman", 0): ([(26, 38), (38, 38)], [(30, 34)], [(26, 38)]),
    ("shaman", 1): ([(26, 22), (38, 22)], [(34, 22)], None),
    ("mireman", 0): ([(14, 14), (34, 14)], [(22, 14), (38, 16)], [(26, 14)]),
    ("mireman", 1): ([(14, 14), (34, 14)], None, None),
    ("mireman", 2): ([(10, 22), (30, 22)], [(22, 26), (30, 26)], [(26, 26)]),
    ("mirebrute", 0): (None, [(32.5, 12.5), (62, 12.5)], [(36, 10)]),
    ("treant", 0): ([(93.5, 72.5), (116.5, 72.5)], [(106, 73.5), (124.5, 73.5)], [(105, 74.5)]),
    ("troll", 0): (None, [(101.5, 43.5)], None),
    ("ogre", 0): ([(26, 20), (40.5, 20)], [(24, 17), (37, 17)], [(28, 19)]),
    ("ogre", 1): ([(32.5, 26.5), (55, 25.5)], [(35.5, 26.5), (55.5, 27.5)], [(42.5, 24.5)]),
    ("orc", 2): ([(18, 22), (30, 22)], [(22, 22), (30, 22)], None),
    ("orcspecial", 2): (None, [(34, 30), (44, 30)], None),
    ("forgotten", 0): ([(25, 33), (36, 33)], [(25, 30), (32, 33)], [(43, 27)]),
    ("drowned", 0): ([(25, 40), (34, 41)], [(24, 39), (32, 40)], [(34, 36)]),
    ("ancient", 0): ([(82, 104), (98, 104)], [(102, 104), (115, 104)], [(83, 104)]),
    ("overlord", 0): ([(31, 29), (43, 29)], [(26, 28), (36, 28)], [(36, 26)]),
}
# px of the body's picture
SPIDERS = {
    "woodland": ([(26, 50), (42, 50), (31, 56), (36, 56)], [(63, 49), (78, 49), (70, 55)], [(95, 45), (103, 46)]),
    "venom": ([(29, 61), (47, 61), (35, 67), (41, 67)], [(74, 57), (90, 57), (83, 63)], [(114, 53), (123, 56)]),
    "webspinner": ([(19, 79), (35, 79), (24, 84), (30, 84)], [(70, 71), (84, 71), (79, 76)], [(109, 63), (118, 66)]),
    "armored": ([(38, 78), (60, 78), (47, 73), (53, 73), (46, 85), (54, 85)], [(90, 78), (104, 76), (99, 84), (98, 71)], [(141, 70), (149, 74)]),
    "brood": ([(76, 204), (110, 204), (85, 217), (102, 217), (93, 206)], [(178, 206), (196, 206), (189, 219)], [(232, 195), (243, 193), (240, 203)]),
}
# px of the net, from its feet
ANIMALS = {
    "ancientbear": ([(-11, -109), (13, -109)], [(83, -111), (103, -106)], [(157, -114)]),
    "grizzly": ([(-7, -65), (8, -65)], [(49, -65), (60, -67)], [(93, -69)]),
    "hopper": ([(-11, -64), (15, -64)], [(11, -63), (29, -66)], [(30, -65)]),
    "hopper_leap": ([(-13, -64), (13, -64)], [(3, -64), (18, -66)], [(25, -65)]),
    "direwolf": ([(-7, -122), (7, -122)], [(39, -123), (52, -123)], [(79, -130)]),
    "shellback": ([(-30, -108), (21, -108)], [(113, -107)], [(197, -122)]),
    "spore": ([(-6, -44), (6, -44)], [(30, -42), (40, -44)], [(62, -42)]),
    "toad": ([(-20, -101), (24, -101)], [(17, -98), (46, -101)], [(48, -101)]),
    "wildboar": ([(-7, -39), (7, -39)], [(22, -38)], [(53, -41)]),
    "stalker": ([(-7, -48), (8, -48)], [(35, -52)], [(69, -56)]),
    "warboar": ([(-10, -58), (10, -58)], [(32, -57)], [(79, -61)]),
    "wildwolf": ([(-5, -78), (5, -78)], [(25, -78), (33, -78)], [(50, -82)]),
}


def found(piece):
    on = np.zeros(piece.shape[:2], bool)
    for t in TONES:
        on |= (np.abs(piece[..., :3] - t).max(-1) < 14) & (piece[..., 3] > 200)
    lab, n = label(on, np.ones((3, 3)))
    out = []
    for i in range(1, n + 1):
        y, x = np.nonzero(lab == i)
        if len(y) == 32:  # two eyes side by side
            out += [(x.min() + 2.0, y.mean() + 0.5), (x.max() - 1.0, y.mean() + 0.5)]
        elif len(y) >= 6:
            out.append((x.mean() + 0.5, y.mean() + 0.5))
    return out


def main():
    eyes = {}
    for f in sorted(glob.glob("data/monsters/*/*.json")):
        d = json.load(open(f))
        if not isinstance(d, dict) or "looks" not in d:
            continue
        body = f.split("/")[-1][:-5]
        sheet = np.array(Image.open(f.replace("data/", "assets/art/").replace(".json", ".png")).convert("RGBA")).astype(int)
        eyes[body] = []
        for i, look in enumerate(d["looks"]):
            by_view = {}
            for v, own in zip(VIEWS, OWN.get((body, i), (None,) * 3)):
                x, y, w, h = look["views"][v]["head"]["at"]
                got = own if own is not None else found(sheet[y:y + h, x:x + w])
                if not 1 <= len(got) <= 2:
                    print("look at", body, i, v, got)
                by_view[v] = [[round(float(a), 1), round(float(b), 1)] for a, b in got]
            eyes[body].append(by_view)
    for body, q in SPIDERS.items():
        eyes[body] = [{v: [list(p) for p in at] for v, at in zip(VIEWS, q)}]
    for body, q in ANIMALS.items():
        d = json.load(open(f"data/monsters/wild/{body}.json"))
        eyes[body] = [{}]
        for v, at in zip(VIEWS, q):
            net = d["views"][v]["parts"]["body"]
            pos = np.array(net["pos"], float).reshape(-1, 2)
            out = []
            for p in at:
                i = int(np.abs(pos - p).sum(1).argmin())
                out.append([p[0], p[1], net["a"][i], net["b"][i], round(net["w"][i] / 255.0, 3)])
            eyes[body][0][v] = out
    json.dump(eyes, open("data/monsters/eyes.json", "w"), separators=(",", ":"))
    print(len(eyes), "bodies")


main()
