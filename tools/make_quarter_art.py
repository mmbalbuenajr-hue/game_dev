"""The new quarter's pieces (docs/town.md): loom, jeweller's bench, carpenter's bench, training dummy, the trades' signs, and the
bag's icons of gems, rings and amulets. tools/make_home_art.py calls quarter_parts() and jewel_icons()."""
import os, random
from PIL import Image

from make_trade_art import HERE, OAK, STONE, IRON, C, OUT, hx, drawn, box, outline, plank, MARKS, sign

C.update({"n": hx("3f6e6a"), "N": hx("2b4c4a"), "m": hx("7f8f5a"), "M": hx("58653d"), "h": hx("c9b27a"), "H": hx("a08a55"), "j": hx("d6483a"),
          "J": hx("8a221e"), "q": hx("bcd6e4"), "Q": hx("7c9fb8"), "a": hx("e09a34"), "A": hx("a86420"), "z": hx("7c6b52"), "Z": hx("54473a"), "e": hx("ffffff"),
          "d": hx("6a4a8e"), "D": hx("3c2858"), "u": hx("4a7a38"), "U": hx("2f5326")})
WOOL = (hx("8f9f66"), hx("7b8b55"), hx("cbb98a"), hx("a9563f"))


def leg(im, x, y, h, w=3):
    for j in range(h):
        for i in range(w):
            im.putpixel((x + i, y + j), OAK[4 if i == 0 else 3 if i < w - 1 else 1])


def loom():
    """An upright treadle loom: the web half done, the cloth rolled below."""
    im = Image.new("RGBA", (44, 42)); rng = random.Random(3)
    leg(im, 2, 1, 40, 4); leg(im, 38, 1, 40, 4)
    plank(im, 1, 1, 42, 4, rng, 4)
    for x in range(8, 36):  # the warp, pale threads
        for y in range(5, 27):
            im.putpixel((x, y), C["w"] if x % 2 else C["H"])
    box(im, 6, 11, 32, 2, OAK[5]); box(im, 6, 13, 32, 1, OAK[2])  # the heddle bar
    for x in range(8, 36):  # the cloth so far, striped
        for y in range(18, 29):
            col = WOOL[2] if y in (20, 25) else WOOL[3] if y == 22 else WOOL[(x + y) % 2]
            im.putpixel((x, y), col)
    plank(im, 5, 28, 34, 5, rng, 3)  # the roll
    for x in range(9, 35):
        im.putpixel((x, 29), WOOL[0]); im.putpixel((x, 30), WOOL[1]); im.putpixel((x, 31), hx("5e6b40"))
    im.alpha_composite(drawn("55555555.", "3llllll35", ".5555553."), (17, 16))  # the shuttle
    for x in (13, 24):
        plank(im, x, 37, 7, 3, rng, 3)
    return outline(im)


def bench_top(w, h, seed, base=4):
    im = Image.new("RGBA", (w, h)); rng = random.Random(seed)
    for x in (3, w - 7):
        leg(im, x, 17, h - 18, 4)
    plank(im, 4, h - 8, w - 8, 3, rng, 2)
    plank(im, 1, 9, w - 2, 7, rng, base)
    box(im, 1, 16, w - 2, 3, OAK[2]); box(im, 1, 16, w - 2, 1, OAK[1]); box(im, 1, 19, w - 2, 1, OAK[0])
    return im


def jewellers_bench():
    im = bench_top(46, 32, 8)
    im.alpha_composite(drawn("NNNNNNNNNNN", "NnnnnnnnnnN", "Nnjnqnanqun", "NnJnQnAnQUn", "NNNNNNNNNNN"), (4, 10))  # gems on a cloth
    im.alpha_composite(drawn("...yYy...", "..y...y..", "..y...y..", "...yYy...", "....y....", "..OyyyO.."), (18, 6))  # a glass on a stand
    im.alpha_composite(drawn("..Y..", ".YyY.", "..o..", ".www.", ".wwW.", "yyyyy"), (39, 4))  # a candle
    im.alpha_composite(drawn("s.5.S", "s.5.S", "s.5..", "I.4.3"), (30, 10))
    box(im, 28, 17, 13, 6, OAK[3]); box(im, 28, 17, 13, 1, OAK[5]); box(im, 34, 20, 1, 1, C["y"])  # a drawer
    return outline(im)


def carpenters_bench():
    im = bench_top(58, 34, 4, 5)
    plank(im, 6, 8, 25, 3, random.Random(2), 5)  # a board being planed
    im.alpha_composite(drawn("...5...", ".555556", "6444443", "3333333"), (20, 5))  # the plane
    im.alpha_composite(drawn("w.W..w", ".Ww.W."), (10, 6))  # shavings
    im.alpha_composite(drawn("...5555", "..4SSSs", ".SSSSs.", "SSSSs.."), (33, 9))  # a saw
    im.alpha_composite(drawn("66655", "65554", "44443", "..5..", "..5..", "..4.."), (45, 6))  # the mallet
    box(im, 52, 14, 5, 7, OAK[5]); box(im, 52, 20, 5, 1, OAK[1]); box(im, 53, 17, 3, 1, IRON[3])  # the vice
    im.alpha_composite(drawn("W..w.W.w", ".wW.Ww.."), (22, 31))
    for x in range(12, 44):  # boards stored below
        im.putpixel((x, 25), OAK[5 if x % 9 else 3])
    return outline(im)


def cutting_table():
    """The tailor's: bolts of cloth, a pattern cut out, shears."""
    im = bench_top(46, 28, 12)
    for x, y, a, b in ((3, 5, WOOL[0], hx("5e6b40")), (3, 9, hx("8c3a3a"), hx("5c2226")), (3, 1, hx("4f6f8c"), hx("33495e"))):
        box(im, x, y, 15, 4, a); box(im, x, y + 3, 15, 1, b); box(im, x + 14, y, 2, 4, C["w"]); im.putpixel((x + 14, y + 1), b); im.putpixel((x + 15, y + 2), b)
    im.alpha_composite(drawn("wwwwwwwwwwww", "wWwwwwwwwwWw", "wwwWWWWWWwww", ".wwwwwwwwww.", "..WWWWWWWW.."), (21, 10))
    im.alpha_composite(drawn("S...S", ".S.S.", "..I..", ".r.r.", "r.r.r"), (37, 10))
    return outline(im)


def training_dummy():
    """Straw in sacking on a post, a cross arm, an old shield nailed to it."""
    im = Image.new("RGBA", (23, 34)); rng = random.Random(6)
    leg(im, 10, 10, 23, 3)
    plank(im, 1, 13, 21, 3, rng, 3)
    im.alpha_composite(drawn("..hhhh.", ".hwhhHz", ".hhhHHz", ".hhhHHz", "..zzzz."), (8, 5))
    im.alpha_composite(drawn("..hhhhhhh..", ".hwhhhhhHH.", "hwhhrrhhHHz", "hhhrwwrhHHz", "hhhrwwrHHHz", "hhhhrrhHHHz", "zzzzzzzzzzz", "hhhhhhhHHHz", ".hhhhHHHHz.", "..zzzzzzz.."), (6, 11))
    im.alpha_composite(drawn("h.h", "hHh"), (0, 16)); im.alpha_composite(drawn("h.h", "hHH"), (20, 16))
    for x in range(6, 18):
        im.putpixel((x, 32), STONE[3 if x % 3 else 4])
    return outline(im)


MARKS.update({
    "carp": ("66655..", "65554..", "44443..", "..5....", "..5.SSS", "..4SSs.", "..4Ss.."),
    "guard": ("sSSSSSs", "sbbybbs", "sbyyybs", "sbbybbs", "sbbybbs", ".sbbbs.", "..sss.."),
    "tailor": (".S...S.", ".sS.Ss.", "..sSs..", "...I...", "..I.I..", ".r.r.r.", "..r.r.."),
    "horse": (".ss.ss.", "sS...Ss", "s.....s", "sS...Ss", "sS...Ss", ".sS.Ss.", "..s.s.."),
    "jewel": ("..yyy..", ".y...y.", ".y...y.", ".y...y.", "..yjy..", "..jpj..", "...J..."),
    "bard": (".....55", "....54.", "..ll4..", ".lyll..", "lyxxlc.", "llxxcc.", ".llcc.."),
})
SIGNS = ("carp", "guard", "tailor", "horse", "jewel", "bard")


def quarter_parts():
    out = {"loom": loom(), "jewellers_bench": jewellers_bench(), "carpenters_bench": carpenters_bench(), "cutting_table": cutting_table(), "training_dummy": training_dummy()}
    out.update({"sign_" + m: sign(m) for m in SIGNS})
    return out


def _ring(metal, stone):
    a, b, c = metal
    p, q, r = stone
    rows = ("....qqqq....", "...qepppq...", "...qpppprq..", "....qrrrq...", "...aabbaab..", "..ab....cb..", ".ab......cb.", ".ab......cb.", ".ab......cb.", "..ab....cb..", "...abbbcb...", "....bccb....")
    return rows, {"q": q, "p": p, "r": r, "a": a, "b": b, "c": c}


def _amulet(metal, stone):
    a, b, c = metal
    p, q, r = stone
    rows = ("..a......b..", ".a........b.", ".b........b.", ".a........c.", "..b......b..", "...a....c...", "....bbbb....", "...bqqqqc...", "..bqeppqqc..", "..bqpppprc..", "..bqpprrrc..", "...bqrrrc...", "....bccc....")
    return rows, {"q": q, "p": p, "r": r, "a": a, "b": b, "c": c}


def _gem(stone, rows):
    p, q, r = stone
    return rows, {"q": q, "p": p, "r": r}


GOLD = [hx(x) for x in ("f2d489", "d9ae52", "96702c")]
SILVER = [hx(x) for x in ("d4dade", "949aa0", "565c64")]
BONE = [hx(x) for x in ("efe3c0", "cdb98c", "8d7850")]
BARK = [hx(x) for x in ("a07a4a", "6b472d", "452c1b")]
RED = [hx(x) for x in ("e0604a", "b03028", "6a1a1c")]
PALE = [hx(x) for x in ("d8ecf4", "9cbccf", "5f7f98")]
AMBER = [hx(x) for x in ("f0b040", "c67a26", "7c4414")]
TOAD = [hx(x) for x in ("8a9a58", "5e6e38", "38441f")]
DUSK = [hx(x) for x in ("a07ac8", "64448c", "33204c")]
GREEN = [hx(x) for x in ("8ec460", "4f8a3c", "28502a")]
EYE = [hx(x) for x in ("f0d050", "a8842a", "2a2016")]
FACET = ("...qqqqq...", "..qeppppq..", ".qepppppqq.", "qqqqqqqqqqq", ".qpppprrrq.", "..qppprrq..", "...qpprq...", "....qrq....", ".....q.....")
PEBBLE = ("....qqqq...", "..qqepppq..", ".qeepppppq.", ".qeppppprq.", "qppppppprrq", "qpppppprrrq", ".qpppprrrq.", "..qqqqqqq..")
JEWELS = {
    "garnet": _gem(RED, FACET), "moonstone": _gem(PALE, PEBBLE), "toadstone": _gem(TOAD, PEBBLE),
    "ring_garnet": _ring(GOLD, RED), "ring_moonstone": _ring(SILVER, PALE), "ring_boar_tusk": _ring(BONE, BARK), "ring_wolf_eye": _ring(SILVER, EYE),
    "amulet_amber": _amulet(GOLD, AMBER), "amulet_toadstone": _amulet(SILVER, TOAD), "amulet_heartwood": _amulet(BARK, GREEN), "amulet_dusk": _amulet(SILVER, DUSK),
    # from what the peoples of the forest and their giants leave (docs/factions.md)
    "ring_captain": _ring(GOLD, TOAD),
    "ring_bone": _ring(BONE, PALE),
    "ring_ghost": _ring(SILVER, DUSK),
    "ring_alpha": _ring(BONE, EYE),
    "ring_ogre": _ring(BONE, AMBER),
    "ring_leech": _ring(SILVER, RED),
    "ring_brood": _ring(GOLD, GREEN),
    "ring_chitin": _ring(SILVER, TOAD),
    "ring_blood": _ring(GOLD, RED),
    "amulet_bear": _amulet(BARK, BONE),
    "amulet_sap": _amulet(BARK, AMBER),
    "amulet_troll": _amulet(SILVER, GREEN),
    "amulet_scale": _amulet(SILVER, PALE),
    "amulet_shell": _amulet(BARK, TOAD),
    "amulet_oath": _amulet(SILVER, PALE),
    "amulet_treant": _amulet(BARK, RED),
    "amulet_overlord": _amulet(GOLD, RED),
    "amulet_drowned": _amulet(GOLD, PALE),
}


def jewel_icons():
    for n, (rows, pal) in JEWELS.items():
        pal = dict(pal, e=hx("ffffff"))
        im = Image.new("RGBA", (16, 16))
        dx, dy = (16 - len(rows[0])) // 2, (16 - len(rows)) // 2
        for y, row in enumerate(rows):
            for x, ch in enumerate(row):
                if ch in pal:
                    im.putpixel((x + dx, y + dy), pal[ch])
        outline(im).save(os.path.join(HERE, "assets/art/items", n + ".png"))

    im = Image.new("RGBA", (16, 16))  # the bard's lute, neck up and right like the tools
    im.alpha_composite(drawn("............33", "...........3S.", "..........55S.", ".........54...", "........54....", ".......54.....", "...lll54......", "..lyyl4.......", ".lyyyyl.......",
                             "lyyxxyl.......", "lyyxxyc.......", "lyyyyyc.......", ".lyycc........", "..ccc........."), (1, 1))
    outline(im).save(os.path.join(HERE, "assets/art/items/lute.png"))


if __name__ == "__main__":
    import sys
    jewel_icons()
    p = quarter_parts()
    p.update({n: Image.open(os.path.join(HERE, "assets/art/items", n + ".png")) for n in list(JEWELS) + ["lute"]})
    W = Image.new("RGBA", (260, 110), hx("4a4436")); x = y = 4; row = 0
    for n, im in p.items():
        if x + im.width > 256: x, y, row = 4, y + row + 4, 0
        W.alpha_composite(im, (x, y)); x += im.width + 5; row = max(row, im.height)
    W.resize((1300, 550), 0).save(sys.argv[1])
