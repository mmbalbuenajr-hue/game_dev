"""The farm animals' houses, troughs and hay rack (pieces of the house's sheet: make_home_art.py calls pasture_parts), the
herdsman's sign, and the bag's icons of all they give (pasture_icons) and of the young animals he sells."""
import os, random
import numpy as np
from PIL import Image
from make_trade_art import hx, box, outline, plank, drawn, OAK, STONE, IRON, C, OUT

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
THATCH = [hx(c) for c in ("48311a", "694a26", "866333", "a07a41", "b79255", "cbae72")]
DARK = [hx(c) for c in ("0f0a08", "1a120d", "261a12")]
STRAW = [hx(c) for c in ("7a5a28", "a8823e", "cda858", "e6ca80")]
WATER = [hx(c) for c in ("1c3440", "2a4c58", "3f6a74", "6c98a0")]


def put(im, x, y, c):
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((int(x), int(y)), c)


def thatch(im, x, y, w, h, slope, rng):
    """A roof's front: `w` wide at the eaves, drawn in by `slope` px at the ridge; ragged eaves, bundles row by row."""
    for j in range(h):
        inset = round(slope * (1 - j / max(h - 1, 1)))
        for i in range(inset, w - inset):
            band = j % 6
            s = 3 + (1 if band == 0 else 0) - (1 if band == 5 else 0) - (1 if j > h - 4 else 0) + (1 if j < h * 0.3 else 0)
            if (i * 7 + j // 6 * 3) % 5 == 0:
                s -= 1
            if rng.random() < 0.14:
                s += rng.choice((-1, 1))
            put(im, x + i, y + j, THATCH[max(0, min(5, s))])
    for i in range(0, w):  # eaves
        if rng.random() < 0.6:
            put(im, x + i, y + h, THATCH[1])
        put(im, x + i, y + h - 1, THATCH[1 if i % 3 else 2])
    inset = slope
    for i in range(inset - 1, w - inset + 1):  # the ridge, tied down
        put(im, x + i, y - 1, THATCH[4]); put(im, x + i, y, THATCH[5 if i % 4 else 2]); put(im, x + i, y + 1, THATCH[3])


def wattle(im, x, y, w, h, rng):
    for j in range(h):
        for i in range(w):
            over = ((i // 3) + j // 2) % 2
            s = 4 if over else 2
            if j % 2:
                s -= 1
            put(im, x + i, y + j, OAK[max(0, min(5, s - (1 if rng.random() < 0.1 else 0)))])
    for i in range(0, w, 6):
        box(im, x + i, y, 1, h, OAK[1])


def post(im, x, y, h, w=2):
    for j in range(h):
        put(im, x, y + j, OAK[5]); put(im, x + 1, y + j, OAK[3])
        if w > 2:
            put(im, x + 2, y + j, OAK[2])


def opening(im, x, y, w, h, rng, straw=True):
    for j in range(h):
        for i in range(w):
            put(im, x + i, y + j, DARK[0 if j < h * 0.5 else 1 if j < h * 0.8 else 2])
    if straw:
        for i in range(w):
            for j in range(rng.choice((1, 2, 2, 3))):
                put(im, x + i, y + h - 1 - j, STRAW[rng.choice((0, 1, 1, 2))])


def barn():
    rng = random.Random(1)
    im = Image.new("RGBA", (98, 66))
    wall = 38
    for i in range(8):
        plank(im, 4 + i * 0, wall + i * 3, 90, 3, rng, 3)
    opening(im, 32, 40, 34, 24, rng)
    for x in (4, 30, 66, 91):
        post(im, x, 34, 31, 3)
    box(im, 32, 38, 34, 2, OAK[4]); box(im, 32, 40, 34, 1, OAK[1])
    for x, w in ((10, 14), (74, 12)):  # a hay window either side
        box(im, x, 44, w, 8, DARK[0]); box(im, x, 49, w, 3, STRAW[1]); box(im, x, 48, w, 1, STRAW[2]); box(im, x - 1, 52, w + 2, 1, OAK[5])
    for i in range(34):  # a rail across the way in
        put(im, 32 + i, 56, OAK[5]); put(im, 32 + i, 57, OAK[2])
    thatch(im, 1, 2, 96, 36, 9, rng)
    return outline(im)


def shed(w, wall_h, roof_h, seed, stone=False):
    """An open-fronted shelter: thatch on posts, wattle (or stone) at the sides, straw inside."""
    rng = random.Random(seed)
    im = Image.new("RGBA", (w, wall_h + roof_h + 2))
    top = roof_h
    opening(im, 4, top, w - 8, wall_h + 1, rng)
    side = 9
    if stone:
        for j in range(wall_h + 1):
            for x0 in (3, w - 3 - side):
                for i in range(side):
                    put(im, x0 + i, top + j, STONE[3 if (i + (j // 4) * 3) % 6 and j % 4 else 1] if rng.random() > 0.12 else STONE[4])
        for i in range(3, w - 3):  # a low wall in front, for pigs
            for j in range(7):
                if not w * 0.55 < i < w * 0.8:
                    put(im, i, top + wall_h - 6 + j, STONE[1 if j % 4 == 3 or (i + j // 4 * 3) % 7 == 0 else 4 if j == 0 else 3])
    else:
        wattle(im, 3, top, side, wall_h + 1, rng); wattle(im, w - 3 - side, top, side, wall_h + 1, rng)
        post(im, w // 2 - 1, top, wall_h + 1)
    post(im, 2, top - 2, wall_h + 3); post(im, w - 4, top - 2, wall_h + 3)
    thatch(im, 1, 2, w - 2, roof_h, 6, rng)
    return outline(im)


def coop():
    rng = random.Random(8)
    im = Image.new("RGBA", (46, 46))
    for x in (6, 37):  # it stands on legs, out of the fox's reach
        post(im, x, 34, 11, 3)
    for j in range(5):
        plank(im, 5, 20 + j * 3, 36, 3, rng, 3)
    opening(im, 11, 23, 9, 11, rng)
    box(im, 10, 22, 11, 1, OAK[5]); box(im, 10, 23, 1, 11, OAK[1]); box(im, 20, 23, 1, 11, OAK[1])
    box(im, 26, 24, 11, 6, DARK[0]); box(im, 26, 28, 11, 2, STRAW[1]); box(im, 25, 30, 13, 1, OAK[5])  # nests
    for x in (28, 33):
        put(im, x, 27, hx("efe3c0")); put(im, x + 1, 27, hx("cdb98c"))
    for j in range(11):  # the ladder
        box(im, 11 - j // 3 + 1, 34 + j, 7, 1, OAK[4 if j % 3 else 1])
    thatch(im, 1, 2, 44, 19, 7, rng)
    return outline(im)


def trough(fill):
    """fill: None (dry), "water" or "feed"."""
    rng = random.Random(3)
    im = Image.new("RGBA", (30, 15))
    box(im, 1, 3, 28, 6, OAK[1])
    if fill == "water":
        box(im, 3, 4, 24, 4, WATER[1]); box(im, 3, 5, 24, 2, WATER[2]); box(im, 6, 5, 7, 1, WATER[3]); box(im, 18, 6, 5, 1, WATER[3])
    elif fill == "feed":
        for i in range(24):
            for j in range(4):
                put(im, 3 + i, 4 + j - (1 if 6 < i < 18 and j == 0 else 0), rng.choice((STRAW[1], STRAW[2], STRAW[3], hx("5f7f3e"))))
    else:
        box(im, 3, 4, 24, 4, OAK[0])
    plank(im, 1, 8, 28, 4, rng, 4)
    box(im, 1, 3, 28, 1, OAK[5]); box(im, 1, 3, 2, 9, OAK[4]); box(im, 27, 3, 2, 9, OAK[3])
    for x in (4, 23):
        box(im, x, 11, 3, 3, OAK[2])
    return outline(im)


def hay_rack(full):
    rng = random.Random(5)
    im = Image.new("RGBA", (32, 24))
    if full:
        for i in range(26):
            top = 3 + int(abs(i - 13) * 0.3) + rng.choice((0, 0, 1))
            for j in range(top, 15):
                put(im, 3 + i, j, STRAW[max(0, min(3, 2 + rng.choice((-1, 0, 0, 1)) - (1 if j > 11 else 0)))])
    for x in range(4, 29, 4):
        for j in range(12):
            put(im, x + (j // 6), 5 + j, OAK[4 if j < 6 else 3])
    box(im, 2, 5, 28, 1, OAK[5]); box(im, 2, 6, 28, 1, OAK[2]); box(im, 3, 16, 26, 2, OAK[3]); box(im, 3, 16, 26, 1, OAK[4])
    post(im, 2, 3, 20); post(im, 28, 3, 20)
    return outline(im)


def fence_icon(gate):
    im = Image.new("RGBA", (18, 18)); rng = random.Random(2)
    for y in (5, 10):
        box(im, 1, y, 16, 2, OAK[4]); box(im, 1, y + 2, 16, 1, OAK[1])
    if gate:
        for i in range(12):
            put(im, 3 + i, 12 - i * 7 // 12, OAK[5]); put(im, 3 + i, 13 - i * 7 // 12, OAK[2])
    for x in ((1, 15) if gate else (3, 12)):
        post(im, x, 2, 14)
    return outline(im)


def sign_herd():
    from make_trade_art import MARKS, sign
    MARKS["herd"] = ("k.....k", "kk...kk", ".kwwwk.", ".wkwkw.", "..www..", "..ppp..", "...p...")
    return sign("herd")


def scarecrow():
    """A cross of poles in a farmer's cast-off tunic: a stuffed sack for a head, his old straw hat, straw at the cuffs."""
    import numpy as np
    import make_townsfolk_art as T
    s = T.Solid()
    for z in range(-13, 4):
        s.ball((0, 0, z), 1.1, "leather", shade=-0.5)
    for y in range(-9, 10):
        s.ball((0, y, 1.2 - 0.02 * y * y), (1.5, 1.2, 1.7 if abs(y) < 8 else 1.1), "madder" if abs(y) < 8 else "leather", rough=0.4)
    for y in (-1, 1):  # straw out of the cuffs
        s.ball((0.6, 8.3 * y, -0.2), (1.2, 1.3, 1.9), "straw", rough=0.9)
        s.ball((0.8, 9.1 * y, -2.2), (0.7, 0.7, 1.2), "straw", rough=0.9)
    s.ball((0, 0, -1.8), (2.6, 4.0, 4.4), "madder", rough=0.35)
    s.ball((0, 0, -5.4), (2.9, 4.6, 2.6), "madder", lambda x, y, z: z > -6.6 + 0.9 * np.sin(y * 2.1), rough=0.35)
    s.ball((0, 0, -4.2), (3.1, 4.5, 0.8), "straw", shade=-0.6)
    s.ball((1.6, 1.8, -1.6), (1.6, 1.4, 1.5), "ochre")  # a patch
    s.ball((0, 0, 3.2), (2.7, 3.4, 1.4), "straw", rough=0.9)
    s.ball((0, 0, 7.6), (4.3, 4.4, 4.6), "linen", rough=0.2)
    s.ball((0, 0, 10.2), (7.6, 7.6, 1.1), "straw", rough=0.5)
    s.ball((-0.3, 0.6, 12.0), (4.0, 4.0, 3.3), "straw", rough=0.45)
    s.ball((-0.2, 0.3, 11.0), (4.4, 4.4, 0.8), "umber")
    a, _ = s.draw(0)
    for x, y in ((22, 17), (26, 17), (22, 18), (26, 18), (22, 20), (23, 21), (24, 21), (25, 21), (26, 20)):  # stitches
        a[y, x] = (*T.INK, 255)
    im = Image.fromarray(T.outline(a))
    return im.crop(im.getbbox())


def pasture_parts():
    return {"cattle_barn": barn(), "sheep_fold": shed(64, 21, 21, 11), "goat_shed": shed(50, 21, 19, 12), "pigsty": shed(64, 17, 19, 13, True), "chicken_coop": coop(),
            "water_trough": trough(None), "water_trough_full": trough("water"), "feed_trough": trough(None), "feed_trough_full": trough("feed"),
            "hay_rack": hay_rack(False), "hay_rack_full": hay_rack(True), "scarecrow": scarecrow(), "fence": fence_icon(False), "pen_gate": fence_icon(True), "sign_herd": sign_herd()}


# ---------------------------------------------------------------- the bag's icons

C.update({"e": hx("f3ead2"), "E": hx("d9c8a4"), "f": hx("b5a27e"), "h": hx("e6ca80"), "H": hx("a8823e"), "m": hx("a8443a"), "M": hx("6e2620"), "n": hx("d47a68"), "u": hx("fff7e4"),
          "q": hx("8f6c34"), "a": hx("cfd6d8"), "A": hx("8f999e"), "z": hx("e8c25a"), "Z": hx("b98a30"), "d": hx("5e4a34"), "D": hx("3c2c1e")})
ICONS = {
    "egg": ("....ee....", "...eeee...", "..eeueee..", "..euueeE..", ".eeueeeeE.", ".eeeeeeEE.", ".eeeeeeEE.", ".EeeeeEEf.", "..EEEEEf..", "...ffff..."),
    "feathers": (".........ee.", ".......eeue.", "......eeuee.", ".....eeueeE.", "....eeueeE..", ".ee.eueeE...", "eueeueEE....", "euueeEf.....", ".eueff......", "..eufe......", "..f..ee.....", ".f....e....."),
    "milk": ("..kkkkk...", "..keeek...", "...444....", "..uuuue...", ".4uuuueE..", ".4555553..", ".4444443..", ".IIIIIII..", ".4444443..", ".4444443..", ".IIIIIII..", "..33333..."),
    "wool": ("....eee.....", "..eeueeee...", ".eueeEeueE..", ".eeEeeeeeE..", "eeeeueeEeeE.", "eueEeeeeeEE.", "eeeeeEeueEE.", ".EeueeeeEEf.", ".EEeeEEEEf..", "..ffEEfff...", "....fff....."),
    "raw_hide": (".cc.....cc..", ".clc...clc..", "..clcccllc..", "..clllllc...", ".cclluullcc.", ".cllulullllc", ".clllllllllc", ".cclluullcc.", "..clllllc...", "..clcccllc..", ".clc...clc..", ".cc.....cc.."),
    "fowl": ("....nnn.....", "..nnppnnn...", ".nppppnnnn..", ".npuppnnnnm.", "nnpppnnnnnm.", "nnnnnnnnnmm.", ".nnnnnnnmm..", "..mmnnmmm...", "....mm.mee..", "........ee.."),
    "beef": ("..mmmmmm....", ".mmnnnmmmm..", "mmnnuunnmmm.", "mnnuEEunnmmE", "mnnuEEunnmEE", "mmnnuunnmmEE", ".mmnnnnmmEE.", ".MmmmmmmEE..", "..MMMMMEE..."),
    "mutton": ("......mmmm..", "....mmnnnmm.", "...mmnnnnnm.", "...mnnnnnmm.", "...mmnnnmmM.", "...MmmmmmM..", "..eEMMMMM...", ".eeE........", "ee..........", "ee.........."),
    "pork": (".pppppppp...", "ppuupppppp..", "pnnnnnnnnpp.", "nnuuuuuunnnp", "mmnnnnnnnmnn", "nnuuuuuunnmm", "mmmmmmmmmmm.", ".MMMMMMMMM.."),
    "animal_fat": ("....uuu.....", "..uueeuuu...", ".uueeeeuuE..", ".ueeuueeeE..", "uueeueeeEE..", "ueeeeeeeEEf.", ".EeeeeEEff..", "..EEEEfff..."),
    "hay": ("...hhh......", "..hHhhHh....", ".hhHhHhhHh..", ".HhhqhhHhhH.", "qqqqqqqqqqq.", ".HhHhhHhHhH.", "hhHhhHhhHhh.", "hHhhHhhHhHh.", ".HhHhHhhHH..", "..H.H.H.H..."),
    "butter": ("............", "..uuuuuuu...", ".uzzzzzzzu..", ".zzzzzzzzZ..", ".zzzzzzzzZ..", ".zzzzzzzZZ..", "44444444443.", ".333333333.."),
    "cheese": (".......zz...", ".....zzuuz..", "...zzuuuuz..", ".zzuuuuuuz..", "ZZzzzzzzzzz.", "zzzzZzzzzzz.", "zZzzzzzzZzz.", "zzzzzzZzzzz.", "ZZZZZZZZZZZ."),
    "tallow_candle": ("....y....", "...yYy...", "...yYo...", "....o....", "....x....", "...eue...", "...eeE...", "...eeE...", "...eeE...", "...euE...", "...eeE...", "...eeE...", "...EEf..."),
    "arrows": ("aa.......aa.", "aAa.....aAa.", ".Aa5...5aA..", "...55.55....", "....555.....", "....555.....", "...55.55....", "..55...55...", ".e5e...e5e..", "eee.....eee.", "ee.......ee."),
    "padded_gambeson": ("..ee...ee...", ".eeEeeeEee..", "eeEeEeEeEee.", "eEeEeEeEeEe.", "eE.EeEeE.Ee.", "eE.eEeEe.Ee.", "...EeEeE....", "...44444....", "...eEeEe....", "..eEeEeEe...", "..EeEeEeE..."),
    "herb_omelette": ("............", "...zzzzz....", "..zzuzgzzz..", ".zzgzzzzzzZ.", ".zzzzzgzzzZ.", "AzzgzzzzgzZA", "aAZZzzzzZZAa", ".aAAAAAAAAa.", "...aaaaaa..."),
    "roast_fowl": ("....ooo.....", "..oollooo...", ".ollllooOO..", ".olullooOOO.", "ooloooooOOO.", "oooooooOOO..", "AOoooooOOee.", "aAAOOOOAAAea", ".aAAAAAAAAa.", "...aaaaaa..."),
    "mutton_stew": ("............", "..cccccccc..", ".cOoOgOoOOc.", ".cOOmOOzOOc.", ".5cccccccc3.", ".555555553..", ".445555443..", "..4444443...", "...33333...."),
    "cheese_tart": ("............", "...lllll....", ".llzzuzzll..", ".lzuzzzzzl..", "llzzzuzzzll.", "lqzzzzzzzql.", ".qqllllqqq..", "..qqqqqqq..."),
}
YOUNG = {"live_hen": ("chicken_buff", 32), "live_calf": ("cow_red_young", 64), "live_lamb": ("sheep_woolly_young", 48), "live_piglet": ("pig_pink_young", 48), "live_kid": ("goat_brown_young", 48)}


def pasture_icons():
    items = os.path.join(HERE, "assets/art/items")
    for n, rows in ICONS.items():
        d = drawn(*rows)
        im = Image.new("RGBA", (16, 16))
        im.alpha_composite(d, ((16 - d.width) // 2, (16 - d.height) // 2))
        outline(im).save(os.path.join(items, n + ".png"))
    for n, (sheet, cell) in YOUNG.items():
        row = 1 if n == "live_calf" else 2  # (the calf half turned: it fits its slot)
        im = Image.open(os.path.join(HERE, "assets/art/animals", sheet + ".png")).crop((0, cell * row, cell, cell * (row + 1)))
        im = im.crop(im.getbbox())
        out = Image.new("RGBA", (max(im.width, 16), max(im.height, 16)))
        out.alpha_composite(im, ((out.width - im.width) // 2, (out.height - im.height) // 2))
        out.save(os.path.join(items, n + ".png"))


if __name__ == "__main__":
    pasture_icons()
    p = pasture_parts()
    W = Image.new("RGBA", (340, 200), hx("56683c")); x = y = 4; row = 0
    ic = {n: Image.open(os.path.join(HERE, "assets/art/items", n + ".png")) for n in list(ICONS) + list(YOUNG)}
    for n, im in list(p.items()) + list(ic.items()):
        if x + im.width > 336: x, y, row = 4, y + row + 4, 0
        W.alpha_composite(im, (x, y)); x += im.width + 5; row = max(row, im.height)
    W.resize((1360, 800), 0).save("/tmp/p.png")
    print({n: im.size for n, im in p.items()})
