"""The kitchen: its picture taken apart (tools/make_home_art.py calls parts()), the cooking pot over the
bonfire, the dishes' and ingredients' icons, and the kitchen panel's marks. Source: one PixelLab picture,
assets/art/home/source/kitchen.png (see SOURCE.md). Run: python3 tools/make_kitchen_art.py"""
import os
from collections import deque

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(HERE, "assets/art")
CUT = 4                       # rows off the chimney's top
MOUTH = (32, 26, 63, 57)      # the fireplace in the source: left, top, right, bottom
FIRE = [47, 51]               # where its flames stand (after CUT)
SPOTS = {"pot": [47, 31], "oven": [73, 49], "spit": [80, 32]}  # where each cooks


def hx(c):
    return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def calm(a):
    """The picture came out brighter than the rest of the house."""
    rgb = a[..., :3].astype(float)
    grey = (rgb @ np.array([0.3, 0.59, 0.11]))[..., None]
    a[..., :3] = np.clip((grey + (rgb - grey) * 0.72) * 0.9, 0, 255).astype("uint8")
    return a


def parts():
    src = np.array(Image.open(os.path.join(ART, "home/source/kitchen.png")).convert("RGBA"))
    h, w = src.shape[:2]
    # the pot, its chain and handle: what isn't red in the fireplace, and the stew in it
    pot = np.zeros((h, w), bool)
    for y in range(27, 50):
        for x in range(39, 57):
            r, g, b, al = (int(v) for v in src[y, x])
            if y < 34:
                pot[y, x] = 45 <= x <= 50 and r < 60
            else:
                pot[y, x] = abs(r - b) < 34 and max(r, g, b) < 130
            if 40 <= y <= 42 and 43 <= x <= 53:
                pot[y, x] = True
            if 43 <= y <= 48 and 42 <= x <= 53:
                pot[y, x] = True
    img = src.copy()
    over = np.zeros_like(img)
    over[pot] = img[pot]
    glow = np.zeros_like(img)
    x0, y0, x1, y1 = MOUTH
    # the fireplace: everything warm in it, from the middle outward
    seen, todo = np.zeros((h, w), bool), deque([(47, 38)])
    while todo:
        x, y = todo.popleft()
        if not (x0 <= x < x1 and y0 <= y < y1) or seen[y, x]:
            continue
        r, g, b, al = (int(v) for v in src[y, x])
        if not (pot[y, x] or r - b > 22 or max(r, g, b) < 40):
            continue
        seen[y, x] = True
        todo.extend(((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))
    for y, x in zip(*np.nonzero(seen)):
        r, g, b, al = (int(v) for v in src[y, x])
        deep = max(0.0, 1.0 - abs(x - 47) / 16.0)
        cold = hx("17100d" if y < 34 else "1f1511" if y < 48 else "2c211b")
        if r > 150 or r - b > 90:       # the fire's light on the stones: only while it burns
            glow[y, x] = (r, g, b, 150) if y < 50 and not pot[y, x] else (0, 0, 0, 0)
        elif r - b > 22 and not pot[y, x] and y < 50:
            glow[y, x] = (min(255, r + 40), g, b, 120)
        img[y, x] = cold
    for x, y, c in [(x, 54, "2a1a10") for x in range(39, 56)] + [(x, 53, "5a3a22") for x in range(40, 55)] \
            + [(x, 52, "7a5232") for x in range(41, 54)] + [(x, 51, "4a2f1c") for x in range(43, 52)]:
        img[y, x] = hx(c)
    for x, y in ((40, 53), (54, 53), (43, 52), (51, 52), (47, 51)):  # cut ends of the logs
        img[y, x] = hx("b58a5a")
    # the roast lies on the oven only while there is one on the spit: take it off
    roast = np.zeros_like(img)
    for y in range(34, 43):
        for x in range(74, 87):
            r, g, b, al = (int(v) for v in src[y, x])
            if al and (r - b > 40 or (r > 200 and g > 200)) and y < 42:
                roast[y, x] = src[y, x]
    spit_y = 39
    for y in range(34, 42):
        for x in range(74, 87):
            if src[y, x][3]:
                wall = src[33 if y < 38 else 33, x]
                img[y, x] = (62, 64, 61, 255) if x < 84 and wall[3] else (0, 0, 0, 0)
    for x in range(72, 90):
        img[spit_y, x] = hx("5f676e")
        img[spit_y + 1, x] = hx("14100d")
    for y in range(37, 44):
        for x in (72, 89):
            img[y, x] = hx("39332e")
    out = {}
    for name, a in (("kitchen", img), ("kitchen_pot", over), ("kitchen_roast", roast)):
        out[name] = Image.fromarray(calm(a)[CUT:70])
    out["kitchen_glow"] = Image.fromarray(glow[CUT:70])
    box = out["kitchen"].getbbox()
    print("kitchen", out["kitchen"].size, box)
    return out


# ---------------------------------------------------------------- icons

INK = "17130d"
P = {"k": INK, "b": "4a3020", "B": "7a5232", "t": "a87c4c", "T": "d6b07a", "y": "e8c458", "Y": "f8e69a", "o": "c98a2e", "O": "e09a3a",
     "r": "8a2f22", "R": "c4513a", "p": "e09a8a", "w": "e8e0cc", "W": "ffffff", "g": "4e6e2c", "G": "8cae4c", "s": "5b5e60", "S": "8b9092",
     "d": "2e3133", "D": "43474a", "v": "3c3a78", "V": "7a6ab8", "c": "9a7a50", "C": "c8a878"}


def draw(rows, swap=None, outline=True):
    rows = rows.strip("\n").split("\n")
    img = Image.new("RGBA", (16, 16))
    ox, oy = (16 - max(map(len, rows))) // 2, 15 - len(rows)
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch in " .":
                continue
            c = (swap or {}).get(ch, P.get(ch))
            img.putpixel((ox + x, oy + y), hx(c))
    if not outline:
        return img
    out = img.copy()
    for y in range(16):
        for x in range(16):
            if img.getpixel((x, y))[3] == 0 and any(0 <= x + a < 16 and 0 <= y + b < 16 and img.getpixel((x + a, y + b))[3]
                                                    for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out.putpixel((x, y), hx(INK))
    return out


# 1 soup, 2 its light, 3 4 5 what floats in it
BOWL = """
...111111...
.1132111411.
131152113211
BTTTTTTTTTTB
BtttttttttB.
.BtttttttB..
..BBBBBBB...
"""
SOUPS = {
    "mushroom_broth": ("8a6844", "a8845a", "d6b07a", "c8a878", "5a3d28"),
    "carrot_soup": ("c4702a", "dc8c3c", "f0a850", "8cae4c", "f0a850"),
    "fish_soup": ("b8a888", "cec2a4", "e8e4d8", "c98a2e", "8cae4c"),
    "barley_porridge": ("d2ba88", "e4d0a2", "f0e2bc", "b8985e", "f0e2bc"),
    "marsh_tea": ("6a8a4a", "88a862", "b0c888", "4e6e2c", "b0c888"),
    "berry_compote": ("5a3468", "7a4a86", "a83a4a", "3c3a78", "c08ac0"),
    "hearty_stew": ("7a4420", "96582c", "e09a3a", "8cae4c", "d6b07a"),
    "boar_pottage": ("8a5a34", "a4713f", "c4513a", "e4d0a2", "8cae4c"),
}
BIG = {"hearty_stew", "boar_pottage"}
PIE = """
...tTTTTTt...
.tTTcTTTcTTt.
tTcTTT1TTTcTt
TTTT1121TTTTT
tCTcTT1TTcTCt
BcCcCcCcCcCcB
.BoooooooooB.
..BBBBBBBBB..
"""
PIES = {"mushroom_pie": {"1": "5a3d28", "2": "c8a878"}, "fish_pie": {"1": "8fa3b0", "2": "e8e4d8"}}
OTHER = {
    "berry_tart": """
..tTtTtTtTt..
.TvVvRvVvRvT.
tVvRvVvVvVvVt
TvVvVRvRvVvRT
tTtTtTtTtTtTt
BcCcCcCcCcCcB
.BBBBBBBBBBB.
""",
    "barley_bread": """
....tTTTTt...
..tTTYTTTTTt.
.tTTcTTcTTcTt
tTTcTTcTTcTTt
tTcTTcTTcTTtB
.ttTtttTtttB.
..BBBBBBBBB..
""",
    "roast_boar": """
..........ww.
...RRRRR.wWw.
..RpRRRRRwW..
.RppRRrRRRw..
.RpRRrRRRRr..
.RRRRRRrRRr..
GrRRrRRRRrgG.
gGgrrrrrrgGg.
.wwwwwwwwwww.
""",
    "spit_fish": """
S...........S
.S.ootTto...S
..otTYTTToo.o
.otkTTcTcTToo
.oTTTcTTcTTo.
..ooTTTTToo.o
.G.goooooG..S
wwwGgwwgGwww.
.wwwwwwwwww..
""",
    "flour": """
....wWWw....
...wWWWWw...
.TtTwwwwTtT.
.tTTTTTTTTt.
.tTTcYcTTCt.
tTTTcYcTTTCt
tTTTTcTTTTCt
tTTTTTTTTCCt
.tCCCCCCCCt.
""",
    "boar_meat": """
...RRRRR....
.RRpRRRpRR..
RRpwwpRRRRRw
RpwWWwpRRpRw
RpwWwpRRpRRw
RRpppRRRRRw.
.RRRRRpRRww.
..rrrrrrww..
""",
    "cooking_pot": """
....ddddd....
..dd.....dd..
.d.........d.
dDSSSSSSSSSDd
.DkkkkkkkkkD.
.dDDSDDDDDDd.
dDDSDDDDDDDdd
dDDDDDDDDDDdd
.dDDDDDDDDdd.
..ddddddddd..
..d.......d..
""",
    "any_veg": """
.G.G...gGg..
..GgG.GgGgG.
...O..gGLGg.
..OOo.GgGgG.
..OOo..gGg..
..Oo.VV.....
..Oo.wVVw...
...o..ww....
""".replace("L", "G"),
    "any_berries": """
..G....G....
.gGg..gGg...
.vV.vV.rR...
vVvvVvrRRr..
.vv.vv.RrR..
...vV.rRr...
..vVvv.r....
...vv.......
""",
    "any_herb": """
.G...w..G...
GgG.wWw.gG..
.gG..w.Gg.G.
..gG.g.GgGg.
.G.gGgGg.g..
.gG.gGg.G...
..gGgGgGg...
....tTt.....
....g.g.....
""",
}
MARKS = {
    "prepare": """
.........SS
........SWS
.......SWS.
......SWS..
.....SWS...
....SWS....
...SSS.....
..BB.......
.BB........
""",
    "pot": OTHER["cooking_pot"],
    "oven": """
...CCCCCC...
.CCcCCcCCCC.
CCckkkkkcCCC
Cckrrrrrkcc.
CckrOOOrkcCC
CckOyYyOkcCC
CCccccccccCC
""".replace("cc.", "ccC"),
    "spit": """
s..........s
ss........ss
.S..RRRR..S.
SSSRpRRRRSSS
.S.RRRRRr.S.
.S..rrrr..S.
.S...O....S.
.S.O.yO...S.
.S..OYyO..S.
""",
    "fire": """
.....r.....
....rR.....
....RO.r...
..r.OOrR...
..RrOyORr..
.rROyYyOR..
.RROYYyORr.
..RROyyORr.
...BBBBBB..
..BB....BB.
""",
}


def stand():
    """The pot over the bonfire: a tripod of green poles, its chain, the pot. 36 x 46, foot in the middle."""
    im = Image.new("RGBA", (36, 46))
    px = im.load()

    def pole(x0, y0, x1, y1, light, dark):
        n = max(abs(x1 - x0), abs(y1 - y0))
        for i in range(n + 1):
            x, y = round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n)
            for dx, c in ((-1, INK), (0, light), (1, dark), (2, INK)):
                if 0 <= x + dx < 36 and (dx in (0, 1) or px[x + dx, y][3] == 0):
                    px[x + dx, y] = hx(c)
    pole(17, 3, 15, 1, "6b4a2c", "4a3020")
    pole(17, 4, 3, 43, "7a5232", "4a3020")
    pole(17, 4, 32, 43, "7a5232", "4a3020")
    for y, c in ((3, "a87c4c"), (4, "7a5232"), (5, "a87c4c")):  # the binding
        for x in range(14, 22):
            px[x, y] = hx(c)
    for y in range(6, 15):
        px[17 + y % 2, y] = hx("8b9092" if y % 2 else "5b5e60")
    pot = draw(OTHER["cooking_pot"])
    im.alpha_composite(pot, (10, 13))
    return im


def main():
    items = os.path.join(ART, "items")
    for n, c in SOUPS.items():
        rows = BOWL if n not in BIG else BOWL.replace("...111111...", "....5211....\n..11141311..")
        draw(rows, dict(zip("12345", c))).save(os.path.join(items, n + ".png"))
    for n, swap in PIES.items():
        draw(PIE, swap).save(os.path.join(items, n + ".png"))
    for n, rows in OTHER.items():
        draw(rows).save(os.path.join(items, n + ".png"))
    for n, rows in MARKS.items():
        draw(rows).save(os.path.join(ART, "ui/hud/cook_%s.png" % n))
    stand().save(os.path.join(ART, "environment/camp/cooking_pot.png"))


if __name__ == "__main__":
    main()
    parts()
