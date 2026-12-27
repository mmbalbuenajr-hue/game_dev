"""Heads and clothes drawn by hand, pixel by pixel, for the town's people (make_townsfolk_art.py): five views each, south, south-east, east,
north-east and north; the west ones are the east ones turned round. The model for each is a turnaround sheet in
assets/art/characters/townsfolk/source/. No outline here: it is put round them afterwards.

A head: "ink" letter -> colour, "views" name -> (left column's x, top row's y, rows) in a 48 x 48 square in which the middle of his
skull is (24, 24); "west" what is different on the west views: view -> [(x, y, letters), ...] in that view's own columns.

CLOTHES: what the front of him looks like from each of the eight sides, 11 x 10: the middle column is his neck's, the third row its
height. It is laid on his trunk and goes with it in every clip; his arms and legs are painted along their bones.
"""

# The knight's hand (his body_* and knight_* sheets) is the measure for all of them: eyes are a dark dash of two pixels with the iris
# under it, never whites; pale, quiet colours, two or three shades of a thing, no hard contrasts; the outline is a dark shade of
# what it goes round (soft_outline in make_townsfolk_art.py), not black.
SKIN = {"s": "6a4234", "t": "94664e", "u": "bd8f70", "v": "d2a888", "V": "dcb798", "r": "c48c72", "R": "bd7a64", "K": "220e0d", "E": "583f37"}

HEADS = {
    # Osric, about the year 1300: a rough straw hat of plaited braids, frayed, a cord of straw and an ear of wheat, pushed back from his
    # face; under it a linen coif tied below the chin, his hair out at the nape; tired kind eyes, a brown beard gone grey at the chin
    "osric": {
        "ink": SKIN | {"a": "3a281e", "b": "4c382a", "c": "624c3a", "g": "7c7064", "G": "968a7a",
                       "h": "5c431f", "i": "7c602c", "j": "a08044", "l": "bc9e60", "m": "d0b67e", "n": "b88939", "N": "dcb453",
                       "x": "9a8e76", "y": "bdb196", "w": "d4c9b0"},
        "views": {
            "south": (16, 16, """
.....jlmllj.....
....jlmlljji.N..
....jjlljjjinnN.
...hiijjjiihini.
.ijlllljjjjljji.
ijhywwwwwwwwyhij
jhxyyuvVVvuyyxhj
.ixytuvVVvutyxij
.ixyKKvvvvKKyxi.
..xyuEvuuvEuyx..
..xybrvrrvrbyx..
...ybbcccbbby...
...ycbbuubbcy...
....bbcggcbb....
.....bcgGcb.....
"""),
            "south_east": (16, 16, """
.....jlmlj.......
....jlmlljj.N....
...jlllljjjinn.j.
...jlljjjiihjllmj
...ijjiihjllmlhbi
..jiihjllmlhywwyb
.ijjllljhywwwwwyb
jllljhxwyyuvVVvub
ljihxwytuvvutb...
.h.xwwyKKvvKKv...
..bxwwyvEvvEuv...
..baxwyuvvvvurv..
...baxybvrbcccb..
....aaybbccbuub..
......ybbcggcb...
.........bcgG....
"""),
            "east": (15, 16, """
....jlmllj.......
...jlmllljj..N...
..jlllljjjj.nn.j.
..jlljjjjjjiijlmi
..jjjjjjiihjllmj.
..ijjiihhjllmlhb.
hi.hhhjjllmljhyy.
ijjjjllllljhwwwy.
iljlllljhxwytuvv.
.hiljjhxwwyKKv...
..hhbxwwwyvvEvv..
...babxwwyvvvvru.
...aaabxwybvruv..
....aaabxybbcccb.
....a.a..ybbcub..
.........abbcgc..
..........bcgG...
"""),
            "north_east": (15, 16, """
....jlmljj......
...jlmmljjj.N...
..jlllljjjj.nn.j
..jlljjjjjjiilmi
..jljjjjjiijlmi.
..ijjjiiihjlljb.
.hiiihhjjllljab.
hijjjjllllljhav.
jljlljllljhwyvu.
.ijljjihhxwwyvu.
..hhxywwwwwwyvr.
...xyywwwwwyybb.
...abbxyyyyxabc.
....abaabbaa.bb.
.....a.aba......
"""),
            "north": (16, 16, """
.....jlmllj.....
..N.jlmmlljj....
.nNnjllllljjj...
..n.jlljljjjj...
.ijjjjljjjjjjji.
ijljiijjjjiijlji
jllljiiiiiijlllj
jlljlljjjjlljllj
.ljlljllljlljll.
.hijlljljlljjih.
..hxihjjihjixh..
...xwwwwwwwwx...
...xyywwwwyyx...
....aabaabaa....
.....a.ab.a.....
"""),
        },
        "west": {
            "south_west": [(4, 1, "."), (3, 2, ".."), (14, 0, "N"), (13, 1, "nN"), (13, 2, "n")],
        },
    },
}

CLOTHES = {
    # a coarse olive tunic with a round neck and a slit, no collar; the strings of his coif; a strap of a belt with an iron ring and its
    # loose end hanging down, a pouch of seeds at his left hip, the sickle in the belt behind him, a patch on the shoulder. Sleeves
    # pushed up, linen wound round his shins, soft flat shoes
    "osric": {
        "ink": SKIN | {"D": "2e2e1e", "O": "44452c", "P": "575939", "Q": "6a6b48", "X": "a89878", "Y": "cfc0a0", "e": "3a2416", "f": "5e4028",
                       "z": "987a44", "Z": "c4a664", "n": "b88939", "M": "7a828a", "N": "a8b0b6", "C": "80694f", "k": "22160f"},
        "sleeve": "DOPQ", "cuff": "XY", "arm": "tuuv", "legs": ["2a1c16", "42302a", "544036", "685244"], "patch": "87744f",
        "wrap": ["75694f", "a69a7e"], "boots": ["22150d", "4e3a2a", "685038", "7c6448"],
        "views": {
            "south": """
...XYYYX...
.CCPYkYPPO.
.CCPPkPPPO.
.QPPPkPPPO.
.PPPPPPPOO.
.PPPPPPPOD.
.OPPPPPPOD.
.efffMfffe.
.OPPfPPXnX.
.DOPfPOYYX.
""",
            "south_east": """
....XYYYX..
.CCPPPYkYO.
.CCPPPPkPO.
.QPPPPPkPO.
.QPPPPPPPO.
.PPPPPPPPO.
.OPPPPPPPD.
.effffffMe.
.OPPPPfPnX.
.DOOPPfOYX.
""",
            "east": """
....PXYv...
...QPPYk...
...QPPPk...
...QPPPO...
...PPPPO...
...PPPPO...
...OPPPO...
...efffM...
...OPPfO...
...DOOfD...
""",
            "north_east": """
...OPPPPQ..
.OPPPPPPCC.
.OPPPPPPCC.
.OPPPPPPPQ.
.OPPPPPPPP.
.OPPNNPPPO.
.DPPPPMOPO.
.eefffNfff.
.OPPPPMPPO.
.DOPPfOOOD.
""",
            "north": """
...OPPPO...
.QPPPOPPPO.
.QPPPOPPPO.
.QPPPOPPPO.
.PPPPOPPPO.
.PPNNPPPOD.
.ONMPPPPOD.
.eNfffffee.
.OMPPPPPOD.
.DOfOPOOOD.
""",
            "north_west": """
..QPPPPO...
.CCPPPPPPO.
.CCPPPPPPO.
.QPPPPPPPO.
.QPPPPPPPO.
.PPPPNNPPO.
.OPPPPPMOD.
.fffffNffe.
.OPPPPMPPD.
.DOOOfOOOD.
""",
            "west": """
...vYXP....
...kYPPQ...
...kPPPQ...
...OPPPQ...
...OPPPP...
...OPPPP...
...OPPPO...
...Mfffe...
...XnXPO...
...YYXOD...
""",
            "south_west": """
..XYYYX....
.OYkYPPPPQ.
.OPkPPPPPQ.
.OPkPPPPPQ.
.OPPPPPPPQ.
.OPPPPPPPP.
.DPPPPPPPO.
.eMffffffe.
.OPfPXnXPO.
.DOfOYYXOD.
""",
        },
    },
}


def rgb(c: str) -> tuple:
    return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))


def pixels(rows: str, ink: dict) -> list:
    """[(x, y, colour)] of a drawing in letters."""
    return [(x, y, rgb(ink[c])) for y, l in enumerate(rows.strip("\n").split("\n")) for x, c in enumerate(l) if c != "."]
