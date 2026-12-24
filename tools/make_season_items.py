"""Draws the seasons' small art: monster materials, crops, seeds, wild plants, snow and the season marks.

Materials recolour an existing icon (make_item_icons.py) or are drawn here from text maps. Crops give
assets/art/farming/<id>_<stage>.png, wild plants assets/art/seasons/forage/<id>.png (also their icon).
Run: python3 tools/make_season_items.py
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from make_monster_variants import BARK, EMBER, FUR, HIDE, ICE, MOSS, VENOM, ACID, crust, ramp, shade  # noqa: E402

ART = Path(__file__).resolve().parent.parent / "assets/art"
ITEMS, FARM, FORAGE, WEATHER = ART / "items", ART / "farming", ART / "seasons/forage", ART / "weather"
INK = "17130d"
P = {"k": INK, "g": "3f5a26", "G": "5f8234", "l": "8cae4c", "L": "bcd37a", "d": "26381a", "w": "f0ead8", "W": "ffffff",
     "p": "e6a0b8", "y": "e8c458", "Y": "f8e69a", "o": "c98a2e", "b": "4a3020", "B": "7a5232", "t": "a87c4c", "T": "d6b07a",
     "r": "a83a2a", "R": "d8604a", "v": "3c3a78", "V": "6a6ab0", "u": "8a4a86", "U": "c08ac0", "c": "7ab0cc", "C": "bfe2f0",
     "s": "8a8fa0", "S": "c6ccd8", "e": "dfe6cc", "m": "6f8f3a"}


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def draw(rows, w=16, h=16, outline=True):
    """Text map, set on the bottom middle; an ink outline round it."""
    img = Image.new("RGBA", (w, h))
    rows = [r for r in rows.strip("\n").split("\n")]
    wide = max(len(r) for r in rows)
    ox, oy = (w - wide) // 2, h - len(rows) - (1 if outline else 0)
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch not in " .":
                img.putpixel((ox + x, oy + y), rgb(P[ch]))
    if not outline:
        return img
    out = img.copy()
    for y in range(h):
        for x in range(w):
            if img.getpixel((x, y))[3] == 0 and any(0 <= x + a < w and 0 <= y + b < h and img.getpixel((x + a, y + b))[3]
                                                    for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out.putpixel((x, y), rgb(INK))
    return out


def tinted(name, colours, gain=1.4, base=0.08, cover=None):
    a = np.array(Image.open(ITEMS / f"{name}.png").convert("RGBA")).astype(float)
    v = shade(a[..., :3])
    solid = (a[..., 3] > 0) & (v > 0.1)
    v = (v - v[solid].min()) / max(0.01, v[solid].max() - v[solid].min()) * 0.75
    a[solid, :3] = ramp(colours, v * gain * 0.75 + 0.2 + base)[solid]
    if cover is not None:
        crust(a, cover, 5, 0.9)
    return Image.fromarray(np.clip(a, 0, 255).astype("uint8"), "RGBA")


SILK = """
...wWWWw...
.wWwwwwwWw.
wWwSwSwSwWw
wwSwWwWwSww
WwwWwSwWwwW
wwSwWwWwSww
wWwSwSwSwWw
.wWwwwwwWw.
...wwWww...
"""
LEATHER = """
.tT....Tt.
.tTTTTTTt.
..tTtTTt..
.tTTTTTTt.
tTTTtTTTTt
tTTTTTTtTt
.tTtTTTTt.
.tTTTTTTt.
.tB.tt.Bt.
"""
TUSK = """
.......wW
......wWW
.....wWWw
....wWWw.
..wwWWw..
.tWWWw...
BtTww....
BBtt.....
.BB......
"""
CROPS = {
    "cabbage": ["""
..l.l..
.GlGlG.
..GGG..
""", """
.lG..Gl.
GllGGllG
.GlGGlG.
..GGGG..
""", """
..lLLLl...
GlLeeLLlG.
GGLeLeLlGG
GlGLLLlGlG
.GGGGGGGG.
""".replace("e", "e")],
    "barley": ["""
G..G..G
.G.G.G.
.GGGGG.
..GGG..
""", """
.l..l..l.
.G.lG..G.
..GG.GG..
G.GG.G..G
.G.GGG.G.
..GGGGG..
""", """
.Y..Y...Y.
yYy.yY.yY.
.y.Yy..y.Y
oy.oyY.oyY
.o.o.y.oy.
.oo.oo.o..
..o.o.oo.o
.o.oo.o.o.
..ooooooo.
"""],
    "turnip": ["""
.l...l.
lG.l.Gl
.GGGGG.
..GGG..
""", """
.lG..l.Gl
lGGlGGlGG
.GGGlGGG.
..GGGGG..
...GGG...
""", """
lG..l..Gl
GGlGGlGGG
.GGGGGGG.
..GuGGu..
..uUUUu..
..wwwww..
"""],
    "leek": ["""
l..l..l
.G.G.G.
..GGG..
""", """
l...l..l
Gl..G.lG
.GG.GGG.
..GGGG..
...GG...
""", """
l...l...l
lG..G..Gl
.GG.G.GG.
..GGGGG..
...GGG...
...lLl...
...www...
...wWw...
"""],
}
GROWN_ICON = {
    "cabbage": """
...lLLl...
.lLeeLLLl.
lLeLLeLeLl
GLLeLLeLlG
GlLeLLeLlG
GGlLLLLlGG
.GGlllGGG.
...GGGG...
""",
    "barley": """
.Y..Y..Y.
yYyyYyyYy
.yYyyyYy.
yYyyYyyYy
.y.oyo.y.
..o.o.o..
...rrr...
..o.o.o..
.o..o..o.
""",
    "turnip": """
...l..l..
..GlGlG..
...GGG...
..uUUUu..
.uUUUUUu.
.wwUUwww.
.wWWWwww.
..wWwww..
...www...
....w....
""",
    "leek": """
.l..l...l
.Gl.G..lG
..GGGGGG.
...GGGG..
...lGG...
..lLl....
..wLl....
.wWw.....
.wWw.....
.ww......
""",
}
WILD = {
    "wild_garlic": """
...w..w...
.wWWwWWw..
..wWw.w.w.
..l.G.lWWw
.lGl.lG.w.
lGGlGlGGG.
.GGlGGlGG.
..GGGGGG..
""",
    "primrose": """
..Yy..Yy..
.YoY.YYoY.
..YyYy.yY.
..G.YoY.G.
lGGGYYlGGl
.lGGlGGGl.
..GGGGGG..
""",
    "bilberries": """
..l..G..l..
.lGlGlGlGl.
lGvGGlvVGGl
GvVvGvVvvGG
.GvGlGvGvVv
lGGvVGGlGv.
.GGGvGlGGG.
..GGGGGGG..
""",
    "sunwort": """
.y...y..y.
yYy.yYyyoy
.oy..o..y.
.G.y.G.lG.
.GyYyGlG..
..GyGGG.l.
.l.GGG.lG.
..GGGGGG..
""",
    "penny_bun": """
...tTTt....
.tTTTTTt...
tTTtTTTTt..
.tBttttB...
...eww..tTt
...eww.tTTTt
...wew..ew.
..Geww.Gew.
""",
    "hazelnuts": """
...l.....l.
..lGl.l.lG.
.lGGlGlGGl.
..tT.GtT.G.
.tTtBtTTtB.
.BtB.BtBtTt
..B...B.BtB
""",
    "rosehips": """
.b..R..b.R.
R.b.r.b.rRr
rR.b.b.R.r.
.r.bbbrRr..
..b.b.b.r..
R..bbb..b.R
rRb.b.bb.rR
.r..bbb...r
""",
    "frostbloom": """
....C.....
..C.W.C...
...CWC..C.
.CWWcWWCWC
...CWC..C.
..C.W.Cc..
.c..C.c.c.
..cscsc...
...sss....
""",
}


def seeds(kind):
    """The seed pouch with the crop on its front."""
    img = Image.open(ITEMS / "carrot_seeds.png").convert("RGBA").copy()
    a = np.array(img)
    orange = (a[..., 3] > 0) & (a[..., 0].astype(int) > a[..., 1].astype(int) + 60) & (a[..., 0] > 150)
    for y, x in zip(*np.nonzero(orange)):
        a[y, x, :3] = rgb({"cabbage": "9cc45a", "barley": "f0d070", "turnip": "c08ac0", "leek": "f0ead8"}[kind])[:3]
    return Image.fromarray(a, "RGBA"), int(orange.sum())


def flakes():
    """snowflake.png: three flake shapes in a row, 5x5 each (the storm picks one)."""
    img = Image.new("RGBA", (15, 5))
    for x, y in ((2, 2), (7, 2), (7, 1), (7, 3), (6, 2), (8, 2), (12, 2), (12, 0), (12, 4), (10, 2), (14, 2), (11, 1), (13, 1), (11, 3), (13, 3)):
        img.putpixel((x, y), (255, 255, 255, 255))
    img.putpixel((3, 2), (255, 255, 255, 150))
    img.putpixel((2, 3), (220, 232, 246, 150))
    img.save(ART / "weather/snowflake.png")
    streak = Image.new("RGBA", (32, 8))  # snow driven by a blizzard: two lengths, 16x8 each, slanting down
    for x0, n in ((0, 9), (16, 15)):
        for i in range(n):
            a = 70 + int(185 * i / (n - 1))
            streak.putpixel((x0 + i, 1 + i // 3), (255, 255, 255, a))
            if i > n - 6:
                streak.putpixel((x0 + i, 2 + i // 3), (235, 243, 252, a // 2))
    streak.save(ART / "weather/snow_streak.png")


DUSK = {
    "nightbell": """
...1....1.
..121..121
.12321.1W1
..1W1.g.1.
..g1g.g.g.
...g.gg.g.
.l.gGgGg..
lGlGgGgGl.
.lGGGGGl..
""",
    "nightbell_shut": """
..........
...g....g.
..gGg..gG.
...G..g.g.
...g..g.g.
...g.gg.g.
.l.gGgGg..
lGlGgGgGl.
.lGGGGGl..
""",
    "gloomcap": """
...3333....
.331W1133..
3112111213.
.3.4w4..3..
...4w4.333.
...4w4311W3
...4w4..4..
..44w44.4..
""",
    "gloomcap_shut": """
...........
...3333....
..333333...
...4w4.....
...4w4.33..
...4w43333.
...4w4..4..
..44w44.4..
""",
}
DUSK_COL = {"1": "9a6ad8", "2": "c8a0f4", "3": "4a3a68", "W": "f0e0ff", "4": "8a84a0", "w": "b8b2c8", "g": "3a4a4c", "G": "4e6664", "l": "6a8a80"}
DUSK_ITEMS = {
    "dusk_shard": """
......1....
.....121...
....12W21..
..1.12W21..
.121.1221..
.12211221.1
.1W21122.12
.12211221W1
..1221122 1
...11..11..
""",
    "wisp_essence": """
....444....
....3w3....
...3...3...
..3.2.2.3..
.3.21W12.3.
.32.1WW1.3.
.3122W1213.
.3.12121.3.
..3333333..
""",
    "duskwood": """
.......333.
.....33553.
...3355513.
.33555 1533
355515553..
35515553...
.3551533...
..33333....
""",
    "dusk_heart": """
..33...33..
.3123.3213.
312W1312213
31W1121W113
312112W1213
.3121W1213.
..312W213..
...31213...
....313....
.....3.....
""",
    "horn_lantern": """
....kkk....
...k...k...
...kkkkk...
..kSSSSSk..
..kyYWYyk..
..kyYWYyk..
..kyWWWyk..
..kyYWYyk..
..koyYyok..
..kSSSSSk..
...kkkkk...
""",
}


def dusk_items():
    cols = dict(DUSK_COL)
    cols["5"] = "6a5870"
    for name, rows in DUSK.items():
        img = draw_with(rows, cols)
        img.save(FORAGE / f"{name}.png")
        if not name.endswith("_shut"):
            img.save(ITEMS / f"{name}.png")
    for name, rows in DUSK_ITEMS.items():
        draw_with(rows, {} if name == "horn_lantern" else cols).save(ITEMS / f"{name}.png")
    held = Image.new("RGBA", (10, 16))
    lamp = draw_with(DUSK_ITEMS["horn_lantern"], {})
    held.alpha_composite(lamp.crop((3, 2, 13, 16)), (0, 1))
    held.save(ITEMS / "horn_lantern_held.png")
    shrine = Image.open(ART / "environment/shrine/source/shrine.png").convert("RGBA")
    a = np.array(shrine).astype(int)
    body = (a[..., 3] > 0) & (a[..., :3].max(-1) > 40)  # stray black twigs off
    near = np.zeros_like(body)
    for dy in range(-1, 2):
        for dx in range(-1, 2):
            near |= np.roll(np.roll(body, dy, 0), dx, 1)
    a[~near, 3] = 0
    cold, lit = a.copy(), a.copy()
    warm = (a[..., 3] > 0) & (a[..., 0] > a[..., 2] + 30)
    cold[warm, :3] = (58, 52, 74)  # its candles are out
    v = a[..., :3] @ np.array([0.3, 0.59, 0.11])
    rune = (a[..., 3] > 0) & (v > 168) & ~warm
    cold[rune, :3] = (np.array([96, 90, 122]) + (v[rune][:, None] - 168) * 0.3).astype(int)
    lit[rune, :3] = np.clip(np.array([150, 90, 226]) + (v[rune][:, None] - 168) * np.array([1.2, 1.7, 0.5]), 0, 255).astype(int)
    for n, p in (("shrine", cold), ("shrine_lit", lit)):
        Image.fromarray(np.clip(p, 0, 255).astype("uint8"), "RGBA").save(ART / f"environment/shrine/{n}.png")


def draw_with(rows, cols):
    keep = dict(P)
    P.update(cols)
    img = draw(rows)
    P.clear()
    P.update(keep)
    return img


CLOUD = """
...SSS....
.SSWWWSSS.
SWWWWWWWSS
sSSSSSSSSs
"""


def weather_icons():
    ref = Image.open(WEATHER / "icon_heavy_rain.png")
    w, h = ref.size
    print("weather icon", ref.size)
    for name, marks in (("snow", [(2, 7), (6, 6), (9, 8), (4, 9), (7, 10)]), ("blizzard", [(1, 6), (2, 6), (3, 6), (6, 7), (7, 7), (8, 7), (9, 7), (2, 9), (3, 9), (4, 9), (5, 9), (8, 10), (9, 10)])):
        img = Image.new("RGBA", (w, h))
        ox, oy = (w - 10) // 2, max(0, (h - 11) // 2)
        for y, r in enumerate(CLOUD.strip("\n").split("\n")):
            for x, ch in enumerate(r):
                if ch != ".":
                    img.putpixel((ox + x, oy + y), rgb(P[ch]))
        for x, y in marks:
            if oy + y < h and ox + x < w:
                img.putpixel((ox + x, oy + y), rgb("e8f4ff"))
        img.save(WEATHER / f"icon_{name}.png")


MARKS = {
    "spring": """
....pp.pp....
...pWpppWp...
...ppppppp...
.pp.ppYpp.pp.
pWpppYoYpppWp
.ppppoYoppp..
.pp.ppYpp.pp.
...ppppppp...
...pWp.pWp...
....pp.pp....
""",
    "summer": """
......y......
.y....y....y.
..y..yyy..y..
...yYYYYYy...
..yYYWWYYYy..
..yYWWYYYYy..
yyyYYYYYYYyyy
..yYYYYYYYy..
..yYYYYYYoy..
...yYYYYoy...
..y..yoo..y..
.y....y....y.
......y......
""",
    "autumn": """
......R......
.....RoR.....
..R..RoR..R..
..Ro.RoR.oR..
.RRoRRoRRoRR.
..RRooRooRR..
...RRooooR...
.RRooooooRRR.
..RRRRoRRRR..
.....RoR.....
......o......
......b......
""",
    "long_dusk": """
.....VVV.....
...VVvvvVV...
..Vvk...kvV..
.Vvk.....kvV.
.Vk.......kV.
Vvk.......kvV
Vvk.......kvV
Vvk.......kvV
.Vk.......kV.
.Vvk.....kvV.
..Vvk...kvV..
...VVvvvVV...
.....VVV.....
""".replace("v", "u").replace("V", "U").replace(".......", "kkkkkkk").replace("k.....k", "kkkkkkk").replace("k...k", "kkkkk"),
    "winter": """
......C......
....C.W.C....
.C...CWC...C.
..W...W...W..
.C.W..W..W.C.
....W.W.W....
CCWWWWWWWWWCC
....W.W.W....
.C.W..W..W.C.
..W...W...W..
.C...CWC...C.
....C.W.C....
......C......
""",
}


def main():
    for d in (FORAGE,):
        d.mkdir(parents=True, exist_ok=True)
    tinted("slime_gel", ICE).save(ITEMS / "frozen_gel.png")
    tinted("wolf_fang", ICE).save(ITEMS / "frost_fang.png")
    tinted("living_bark", EMBER, 1.2, 0.05).save(ITEMS / "amber_bark.png")
    tinted("wolf_pelt", BARK, 1.1).save(ITEMS / "boar_hide.png")
    tinted("wolf_pelt", HIDE, 1.1, 0.05, MOSS).save(ITEMS / "mossback_hide.png")
    draw(TUSK).save(ITEMS / "boar_tusk.png")
    draw(SILK).save(ITEMS / "spider_silk.png")
    draw(LEATHER).save(ITEMS / "tattered_leather.png")
    tinted("spider_silk", np.concatenate([VENOM[1:5], ACID[4:6]]), 1.3, 0.0).save(ITEMS / "toxic_silk.png")
    tinted("tattered_leather", FUR, 1.2, 0.05, ICE).save(ITEMS / "frostbound_leather.png")
    for kind, stages in CROPS.items():
        Image.open(FARM / "carrot_0.png").save(FARM / f"{kind}_0.png")
        for i, rows in enumerate(["\n..l.l..\n...G...\n"] + stages):
            draw(rows).save(FARM / f"{kind}_{i + 1}.png")
        draw(GROWN_ICON[kind]).save(ITEMS / f"{kind}.png")
        s, n = seeds(kind)
        s.save(ITEMS / f"{kind}_seeds.png")
        if n == 0:
            print("no mark on the seed pouch")
    for kind, rows in WILD.items():
        img = draw(rows)
        img.save(FORAGE / f"{kind}.png")
        if kind != "hazelnuts":
            img.save(ITEMS / f"{kind}.png")
    flakes()
    weather_icons()
    dusk_items()
    fog = Image.open(WEATHER / "icon_fog.png").convert("RGBA")
    f = np.array(fog)
    f[f[..., 3] > 0, :3] = (168, 128, 214)
    Image.fromarray(f, "RGBA").save(WEATHER / "icon_gloom.png")
    for season, rows in MARKS.items():
        draw(rows).save(ART / f"ui/hud/season_{season}.png")


if __name__ == "__main__":
    main()
