"""The trades' pieces for the town (forge, ore seam, alchemy table, stall, bins, racks, signs): drawn here, some on
top of the house's own pictures. tools/make_home_art.py calls trade_parts(cut, parts) and puts them in home.png."""
import os, random
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def hx(s):
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


OUT = hx("140c08")
OAK = [hx(c) for c in ("23150d", "332014", "452c1b", "573823", "6b472d", "80593a")]
STONE = [hx(c) for c in ("1b1c1c", "2e2f2e", "434442", "555652", "686963", "7b7b73")]
IRON = [hx(c) for c in ("14161a", "2c3036", "474d55", "6b727a", "949aa0")]
C = {".": None, "k": OUT, "1": OAK[0], "2": OAK[1], "3": OAK[2], "4": OAK[3], "5": OAK[4], "6": OAK[5], "i": IRON[1], "I": IRON[2], "s": IRON[3],
     "S": IRON[4], "w": hx("efe3c0"), "W": hx("cdb98c"), "r": hx("9c4030"), "R": hx("6a261c"), "g": hx("5f7f3e"), "G": hx("3b5228"),
     "b": hx("4f6a90"), "B": hx("32435f"), "y": hx("d9ae52"), "Y": hx("f2d489"), "o": hx("d9772e"), "O": hx("9c4a1e"), "v": hx("7a5a9c"),
     "V": hx("4c3766"), "c": hx("b0714f"), "x": hx("2a2522"), "X": hx("3c3631"), "t": hx("8a9f97"), "T": hx("586e6b"), "p": hx("d9a08c"), "l": hx("a87a4c")}


def drawn(*rows):
    im = Image.new("RGBA", (max(map(len, rows)), len(rows)))
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if C.get(ch):
                im.putpixel((x, y), C[ch])
    return im


def box(im, x, y, w, h, col):
    for j in range(y, y + h):
        for i in range(x, x + w):
            if 0 <= i < im.width and 0 <= j < im.height:
                im.putpixel((i, j), col)


def outline(im):
    a = np.array(im)
    on = a[..., 3] > 0
    pad = np.pad(on, 1)
    near = pad[:-2, 1:-1] | pad[2:, 1:-1] | pad[1:-1, :-2] | pad[1:-1, 2:]
    a[~on & near] = OUT
    return Image.fromarray(a)


def plank(im, x, y, w, h, rng, base=3):
    for j in range(h):
        for i in range(w):
            s = base + (1 if j == 0 else 0) - (2 if j == h - 1 and h > 2 else 0) - (1 if rng.random() < 0.12 else 0)
            im.putpixel((x + i, y + j), OAK[max(0, min(5, s))])


FLASK_R = drawn(".kk.", ".tk.", "ktTk", "krrk", "rprR", "krRk")
FLASK_G = drawn(".kk.", ".tk.", "ktTk", "kggk", "ggYG", "kgGk")
FLASK_V = drawn(".kk..", ".tT..", ".tT..", "kvvVk", "kvpVk", ".kkk.")
MORTAR = drawn("..S....", "...S...", "sSSsSSs", "IsssssI", ".IsssI.", "..III..")
ALEMBIC = drawn("..kkk......", ".kyyYk.....", "kyYyylkkk..", "kyyyylyyylk", ".kyylk..kyk", "..yly...kyk", ".kyylk..kvk", "kyyYylk.kvk", "kyyyylk..k.", ".kkkkk.....")
CABBAGE = drawn(".ggg.", "gYggG", "ggGgG", ".GGG.")
APPLES = drawn(".r.r.", "rprrR", "rRrRr")
LOAF = drawn(".lll.", "lylcl", "ccccc")
FISH = drawn(".tt...", "tkttTt", "TttTTt", ".TT...")
FISH_UP = drawn(".tt", "tkt", "ttT", "ttT", "tTT", ".T.", "tTt")


def forge(cut, parts):
    im = parts["hearth"].copy()
    w, h = im.size
    a = np.array(im)
    # colder, sootier stone than the house's hearth
    rgb = a[..., :3].astype(float)
    grey = rgb.mean(axis=2, keepdims=True)
    a[..., :3] = np.clip((grey + (rgb - grey) * 0.45) * 0.86 + np.array([0, 1, 4]), 0, 255)
    im = Image.fromarray(a.astype("uint8"))
    rng = random.Random(5)
    # the bed of coals at working height
    box(im, 13, h - 17, 22, 14, STONE[2])
    for j in range(14):
        for i in range(22):
            if (j % 5 == 4) or ((i + (j // 5) * 4) % 8 == 7):
                im.putpixel((13 + i, h - 17 + j), STONE[1])
            elif j % 5 == 0:
                im.putpixel((13 + i, h - 17 + j), STONE[3])
    box(im, 12, h - 18, 24, 2, STONE[4])
    for i in range(20):
        im.putpixel((14 + i, h - 19), C[rng.choice("xXoxOX")])
        if rng.random() < 0.75:
            im.putpixel((14 + i, h - 20), C[rng.choice("xXOx")])
    # an iron hood's edge, tools hung from it
    box(im, 10, h - 36, 28, 2, IRON[2]); box(im, 10, h - 34, 28, 1, IRON[0])
    tongs = drawn("s.s", "s.s", ".s.", "s.s", "s.s", "S.S")
    im.alpha_composite(tongs, (3, h - 28))
    hammer = drawn("SSs", "sSI", ".5.", ".5.", ".4.", ".4.", ".3.")
    im.alpha_composite(hammer, (w - 8, h - 28))
    out = Image.new("RGBA", (w + 15, h)); out.paste(im, (0, 0))
    bellows = drawn("...........kk", "........kkcck", ".....kkccOOck", "..kk55555555k", "SS4kccOOccOck", "..kkOccccOcck", ".....kk44444k", "........k3k3k", "........k2k2k", "........k2k2k")
    out.alpha_composite(bellows, (w + 1, h - 13))
    return out


def ore_seam():
    im = Image.open(os.path.join(HERE, "assets/art/environment/forest/boulder_large.png")).convert("RGBA")
    a = np.array(im); rng = random.Random(9)
    g = a[..., 1].astype(int) - a[..., 0].astype(int)
    grey = a[..., :3].mean(axis=2)
    moss = (a[..., 3] > 0) & (g > 4)
    a[moss, 0] = grey[moss]; a[moss, 1] = grey[moss] * .97; a[moss, 2] = grey[moss] * .95
    im = Image.fromarray(a)
    rust = [hx("9a5c36"), hx("b87c4c"), hx("7c4429"), hx("5e3324")]
    for (x, y, dx, dy, n) in ((12, 18, 1, .7, 15), (28, 9, 1, .5, 16), (20, 30, 1, .35, 20), (38, 24, .8, .9, 11), (8, 28, .8, .6, 8)):
        for k in range(n):
            px, py = int(x + dx * k), int(y + dy * k + rng.choice((0, 0, 1)))
            for t in range(rng.choice((1, 2, 2))):
                if 0 <= px < im.width and 0 <= py + t < im.height and im.getpixel((px, py + t))[3] > 200:
                    im.putpixel((px, py + t), rust[rng.randrange(3) if t == 0 else 3])
    pick = drawn("..SSS.....", "Ss...5Ss..", ".....54.S.", "....54...s", "...54.....", "..54......", ".54.......", "54........")
    im.alpha_composite(pick, (im.width - 13, im.height - 13))
    return im


def alchemy(cut):
    d = cut("table")
    im = Image.new("RGBA", (d.width, d.height + 9)); im.paste(d, (0, 9))
    for pic, x, y in ((ALEMBIC, 4, 1), (FLASK_R, 17, 6), (FLASK_G, 23, 7), (MORTAR, 29, 8), (FLASK_V, 39, 5), (FLASK_G, 46, 8)):
        im.alpha_composite(pic, (x, y))
    herbs = drawn("g.g.g", "gGgGg", ".GgG.", "..l..")
    im.alpha_composite(herbs, (34, 12))
    return im


def cloth(im, x, y, w, h, light, dark):
    for j in range(h):
        for i in range(w):
            c = light if (i // 4) % 2 == 0 else dark
            r, g, b, _ = c
            k = 1.0 - 0.10 * (j / max(h, 1)) - (0.16 if i % 4 == 3 else 0)
            im.putpixel((x + i, y + j), (int(r * k), int(g * k), int(b * k), 255))


def counter(cut):
    d = cut("table")
    im = Image.new("RGBA", (d.width, d.height + 5)); im.paste(d, (0, 5))
    w = d.width
    cloth(im, 2, 15, w - 4, 9, hx("7c3a2e"), hx("b89a68"))
    for i in range(2, w - 2):
        im.putpixel((i, 24), OUT)
        if (i // 4) % 2 == 0:
            im.putpixel((i, 24), hx("5a261d")); im.putpixel((i, 25), OUT)
    for pic, x, y in ((CABBAGE, 6, 5), (CABBAGE, 11, 7), (APPLES, 18, 7), (LOAF, 26, 6), (LOAF, 30, 8), (FLASK_R, 38, 4), (FISH, 43, 7)):
        im.alpha_composite(pic, (x, y))
    scale = drawn("..y..", "yyyyy", "y.y.y", "Y.y.Y", "..y..", ".yyy.")
    im.alpha_composite(scale, (47, 1)) if False else None
    return im


def stall(cut):
    base = counter(cut)
    w = base.width
    im = Image.new("RGBA", (w + 4, 54)); im.paste(base, (2, 54 - base.height))
    rng = random.Random(3)
    for x in (2, w - 1):
        for y in range(10, 54):
            im.putpixel((x, y), OAK[4]); im.putpixel((x + 1, y), OAK[2])
            if im.getpixel((x - 1, y))[3] == 0: im.putpixel((x - 1, y), OUT)
            if x + 2 < im.width and im.getpixel((x + 2, y))[3] == 0: im.putpixel((x + 2, y), OUT)
    top = Image.new("RGBA", (w + 4, 20))
    cloth(top, 1, 1, w + 2, 13, hx("8c3f30"), hx("c9b283"))
    for i in range(1, w + 3):
        n = [2, 3, 3, 2][i % 4]
        for j in range(n):
            c = top.getpixel((i, 13)); top.putpixel((i, 14 + j), (int(c[0] * .82), int(c[1] * .82), int(c[2] * .82), 255))
    im.alpha_composite(outline(top), (0, 0))
    return im


def bin_of(w, fill, seed, bits=()):
    rng = random.Random(seed)
    im = Image.new("RGBA", (w, 27))
    for i in range(1, w - 1): # the heap
        top = 9 - int(5.5 * np.sin(np.pi * (i - 1) / (w - 3))) + rng.choice((0, 0, 1))
        for j in range(top, 14):
            im.putpixel((i, j), fill[0] if j == top else fill[1 if rng.random() < .6 else 2])
    for r in range(3):
        plank(im, 1, 12 + r * 5, w - 2, 5, rng)
    for x in (1, w // 2 - 1, w - 4):
        box(im, x, 11, 3, 16, OAK[2]); box(im, x, 11, 1, 16, OAK[4])
        im.putpixel((x + 1, 14), IRON[3]); im.putpixel((x + 1, 23), IRON[3])
    for pic, x, y in bits:
        im.alpha_composite(pic, (x, y))
    return outline(im)


def stockpile(cut):
    logs, crate = cut("log_stack"), cut("crate")
    im = Image.new("RGBA", (62, 30))
    im.alpha_composite(logs, (0, 30 - logs.height)); im.alpha_composite(logs, (7, 30 - logs.height - 7))
    rng = random.Random(8)
    for row, (y, n, x0) in enumerate(((24, 6, 25), (19, 5, 27), (14, 3, 30))): # squared stones
        for i in range(n if row else 4):
            x = x0 + i * 6
            if x + 6 > 48: continue
            box(im, x, y, 6, 6, OUT); box(im, x + 1, y + 1, 4, 4, STONE[3]); box(im, x + 1, y + 1, 4, 1, STONE[5]); im.putpixel((x + 4, y + 4), STONE[2])
    im.alpha_composite(crate, (46, 30 - crate.height))
    return im


def fish_rack():
    im = Image.new("RGBA", (42, 28))
    for x in (2, 38):
        for y in range(1, 28):
            im.putpixel((x, y), OAK[4]); im.putpixel((x + 1, y), OAK[2])
    for y0 in (3, 14):
        for x in range(0, 42):
            im.putpixel((x, y0), OAK[5]); im.putpixel((x, y0 + 1), OAK[2])
        for i in range(6):
            im.alpha_composite(FISH_UP, (6 + i * 5 + (i % 2), y0 + 2))
    return outline(im)


def hide_rack():
    im = Image.new("RGBA", (28, 28))
    for x in (2, 24):
        for y in range(0, 28):
            im.putpixel((x, y), OAK[4]); im.putpixel((x + 1, y), OAK[2])
    for x in range(1, 27):
        for y0 in (2, 22):
            im.putpixel((x, y0), OAK[5]); im.putpixel((x, y0 + 1), OAK[2])
    pelt = drawn("..cc......cc..", ".cccc.cc.cccc.", "..cclccccccc..", "...ccccccOc...", "...cclccccO...", "...ccccccOO...", "...clccccOO...", "...ccccccOO...", "..ccccccccOO..", ".ccccccOOcOOO.", ".cc..cOOO..OO.", "......OO......")
    im.alpha_composite(pelt, (7, 7))
    for a, b in (((4, 5), (8, 8)), ((23, 5), (19, 8)), ((4, 20), (8, 17)), ((23, 20), (19, 17))):
        for k in range(5):
            im.putpixel((a[0] + (b[0] - a[0]) * k // 4, a[1] + (b[1] - a[1]) * k // 4), C["W"])
    return outline(im)


MARKS = {
    "farm": ("..Y.Y..", ".YyYyY.", "..yYy..", ".YyYyY.", "..yYy..", "...y...", "...y..."),
    "fish": (".......", ".ttt..t", "tktttTt", "ttTTTTt", ".TTT..T", ".......", "......."),
    "smith": ("SSSSss.", "sSSSsss", "..SSs..", "..IsI..", ".IIsII.", ".......", "......."),
    "wood": ("...SS..", "..5SSs.", ".5.SS..", "5......", ".5.....", "..5....", "...5..."),
    "mine": (".SSSS..", "S..5.S.", "...5..s", "...5...", "...5...", "...4...", "...4..."),
    "hunt": (".5.....", ".W5....", ".W.5SSS", ".Wllll5", ".W.5..S", ".W5....", ".5....."),
    "alch": ("..TT...", "..tT...", "..tT...", ".tttT..", ".vpvV..", ".vvVV..", "..VV..."),
    "tavern": (".www...", "wwwww..", "4545455", "545454.", "4545455", "545454.", "33333.."),
    "trade": ("...y...", ".yyyyy.", ".y.y.y.", "yY.y.yY", ".y.y.y.", "...y...", "..yyy.."),
    "lamp": ("..III..", ".I.o.I.", ".IoYoI.", ".IYYYI.", ".I.o.I.", ".IIIII.", "......."),
    "grain": ("..ll...", "..WW...", ".WwwW..", "WwYywW.", "WwyywW.", "WWwwWW.", ".WWWW.."),
    "stock": ("33.33..", "5lk5lk.", "llkllk.", "33.33.3", "5lk5lk5", "llkllkl", "......."),
}


def sign(mark):
    im = Image.new("RGBA", (15, 17))
    box(im, 1, 0, 13, 1, IRON[2]); box(im, 1, 1, 13, 1, IRON[0])
    for x in (3, 11):
        im.putpixel((x, 2), IRON[3]); im.putpixel((x, 3), IRON[2])
    rng = random.Random(len(mark))
    plank(im, 1, 4, 13, 12, rng, 2)
    for i in range(13):
        im.putpixel((1 + i, 4), OAK[5]); im.putpixel((1 + i, 15), OAK[1])
    im.alpha_composite(drawn(*MARKS[mark]), (4, 6))
    return outline(im)


def lamp_post():
    """A cresset: an iron basket of fire on a post; the flame is drawn by the game."""
    im = Image.new("RGBA", (13, 40))
    for y in range(10, 39):
        im.putpixel((5, y), OAK[5]); im.putpixel((6, y), OAK[3]); im.putpixel((7, y), OAK[1])
    for r, row in enumerate(("i.i.i.i.i", "s.s.s.s.s", "iIsIsIsIi", ".xOxoxOx.", ".iIsIsIi.", "..iIIIi..", "...iIi...")):
        for x, ch in enumerate(row):
            if C.get(ch):
                im.putpixel((2 + x, 4 + r), C[ch])
    for x in range(3, 10):
        im.putpixel((x, 38), STONE[3 if x % 2 else 4]); im.putpixel((x, 37), STONE[4] if x in (4, 8) else im.getpixel((x, 37)))
    return outline(im)


ITEMS = {
    "coin": ("....yyy...", "...yYYYy..", "..yYyyyYo.", ".yyYyYyyo.", "yYYyyyyo..", "yYyyYyyyy.", "yyyyyoyYYy", ".oyyoyYyyo", "..oo.oyyo."),
    "iron_ore": ("...SSs....", "..SssOs...", ".SsoOsssS.", ".sOosssoss", "sssssOooss", "IsoOssossI", ".IIsssIII.", "...III...."),
    "iron_ingot": ("...SSSSSSS.", "..SSSSSSSs.", ".sSSSSSSss.", "sssssssssI.", "sIIIIIIsII.", "sIIIIIIsI..", "sssssssI..."),
    "iron_tools": ("SSs.....sS.", "SSSs...sSSs", ".sS5..5.sSs", "...55.5..s.", "....555....", "....455....", "...45.54...", "..45...54..", ".45.....54.", ".4.......4."),
    "leather": (".cc....cc..", "cccccccccc.", ".clcccccO..", ".cccccccO..", ".clccccOO..", ".cccccccO..", "ccccccOOOO.", "cc.OOO..OO."),
    "salve": ("...ll....", "..llcl...", "..WWWW...", ".wWWWWv..", ".wgggWv..", ".wgGgWv..", ".wgggWv..", "..WWvv..."),
    "ale": ("..www.....", ".wwwwww...", ".wwWwww5..", ".45454.55.", ".45454..5.", ".45454..5.", ".45454.55.", ".45454.5..", ".33333...."),
}
NEEDS = {
    "shelter": ("....5....", "...555...", "..55555..", ".5555555.", "555555555", ".WWWWWWW.", ".WW444WW.", ".WW444WW.", ".WW444WW."),
    "food": ("..llll...", ".lyylll..", "lyyllllc.", "lylllllcc", "llylylccc", "ccccccccc", ".ccccccc."),
    "warmth": ("....o....", "...oo....", "...ooo.o.", ".o.oYoo..", ".ooYYYoo.", ".oYYwYYo.", ".OoYwYoO.", "..OoYoO.."),
    "safety": ("sSSSSSSSs", "sSbbbbbBs", "sbbbYbbBs", "sbbYYYbBs", "sbbbYbbBs", ".sbbbbBs.", "..sbbBs..", "...sBs..."),
    "supplies": ("SSSSss...", "SSSSsss..", "SSSSss...", "...55....", "...54....", "...54....", "...54....", "...54...."),
    "recreation": (".wwww....", "wwwwww...", "4545455..", "4545454..", "454545.5.", "4545455..", "333333..."),
    "luxury": ("...tTt...", "..tYYYt..", "...yyy...", "..y...y..", ".y.....y.", ".y.....y.", ".oy...yo.", "..oyyyo.."),
    "equipment": ("...SSS...", "..S...S..", ".SSSSSSS.", ".SsssssS.", ".SsYYYsS.", ".SssYssS.", ".SsssssS.", ".SSSSSSS."),
}
FACES = {
    "face_happy": ("..yyyyy..", ".yyyyyyy.", "yykyyykyy", "yyyyyyyyy", "ykyyyyyky", "yykyyykyy", ".yykkkyy.", "..yyyyy.."),
    "face_fair": ("..yyyyy..", ".yyyyyyy.", "yykyyykyy", "yyyyyyyyy", "yyyyyyyyy", "yykkkkkyy", ".yyyyyyy.", "..yyyyy.."),
    "face_sad": ("..ooooo..", ".ooooooo.", "ookoookoo", "ooooooooo", "oookkkooo", "ookoookoo", ".ooooooo.", "..ooooo.."),
}


def small_pictures():
    """The bag's icons for what the town makes, and the marks of the townsfolk's needs and moods."""
    items = os.path.join(HERE, "assets/art/items")
    for n, rows in ITEMS.items():
        im = Image.new("RGBA", (max(map(len, rows)) + 2, len(rows) + 2))
        im.alpha_composite(drawn(*rows), (1, 1))
        outline(im).save(os.path.join(items, n + ".png"))
    ui = os.path.join(HERE, "assets/art/ui/town")
    os.makedirs(ui, exist_ok=True)
    for n, rows in list(FACES.items()) + [("need_" + k, v) for k, v in NEEDS.items()]:
        im = Image.new("RGBA", (11, 11))
        d = drawn(*rows)
        im.alpha_composite(d, ((11 - d.width) // 2, (11 - d.height) // 2))
        outline(im).save(os.path.join(ui, n + ".png"))


def conquest_table():
    """The table for Crown & Conquest: an oak top with the board of hexagons let into it, a stool on each side. ConquestTableView
    puts the little figures on the board: its field is 40 x 20 px from (12, 4) on."""
    im = Image.new("RGBA", (64, 34)); rng = random.Random(12)
    for x in (13, 46):  # legs
        plank(im, x, 27, 5, 6, rng, 2)
    plank(im, 8, 0, 48, 25, rng, 4)
    box(im, 8, 25, 48, 3, OAK[2]); box(im, 8, 25, 48, 1, OAK[5]); box(im, 8, 28, 48, 1, OAK[0])
    box(im, 10, 2, 44, 22, hx("2a1a12"))
    box(im, 11, 3, 42, 20, hx("d9ae52"))
    box(im, 12, 4, 40, 18, hx("5c3f29"))
    for r in range(8):  # rows run from left to right here, as the two sit left and right of it
        for c in range(8):
            x, y = 12 + r * 5, 4 + int(round((c + 0.5 * (r % 2)) * 2.15))
            col = [hx("8a6540"), hx("775336"), hx("654630")][(c - r) % 3]
            for j in range(2):
                for i in range(1 if j else 0, 4 if j else 5):
                    if x + i < 52 and y + j < 22:
                        im.putpixel((x + i, y + j), col)
    for x in (0, 53):  # stools
        box(im, x, 22, 11, 3, OAK[4]); box(im, x, 22, 11, 1, OAK[5]); box(im, x, 25, 11, 1, OAK[1])
        for lx in (x + 1, x + 8):
            box(im, lx, 26, 2, 7, OAK[2])
    return outline(im)


def trade_parts(cut, parts):
    out = {"conquest_table": conquest_table(), "forge": forge(cut, parts), "ore_seam": ore_seam(), "alchemy_table": alchemy(cut), "shop_counter": counter(cut), "market_stall": stall(cut),
           "grain_bin": bin_of(46, [hx("f0cf7a"), hx("d9ae52"), hx("b5883a")], 4), "stock_rack": stockpile(cut), "fish_rack": fish_rack(), "hide_rack": hide_rack(),
           "lamp_post": lamp_post(),
           "fuel_bin": bin_of(26, [hx("4a4440"), hx("2a2522"), hx("1c1816")], 6)}
    im = Image.open(os.path.join(HERE, "assets/art/environment/camp/stump_axe.png")).convert("RGBA")
    out["chopping_block"] = im.crop(im.getbbox())
    for m in MARKS:
        out["sign_" + m] = sign(m)
    return out


if __name__ == "__main__":
    import sys
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    from make_home_art import cut, hearth_cold
    p = trade_parts(cut, {"hearth": hearth_cold()})
    W = Image.new("RGBA", (330, 140), hx("4a4436")); x = y = 4; row = 0
    for n, im in p.items():
        if x + im.width > 326: x, y, row = 4, y + row + 4, 0
        W.alpha_composite(im, (x, y)); x += im.width + 5; row = max(row, im.height)
    W.resize((1320, 560), 0).save(sys.argv[1])
    print({n: im.size for n, im in p.items()})
