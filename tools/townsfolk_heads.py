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
    # Osric: a faded straw hat pushed back from his face, frayed, an ear of wheat in its green band; bushy brows, tired kind eyes,
    # a red nose, a brown beard gone grey at the chin
    "osric": {
        "ink": SKIN | {"a": "3a281e", "b": "4c382a", "c": "624c3a", "g": "7c7064", "G": "968a7a",
                       "h": "644a22", "i": "86682f", "j": "a88848", "l": "c4a664", "m": "d8c088", "o": "3c4229", "p": "4e5636",
                       "n": "b88939", "N": "dcb453"},
        "views": {
            "south": (16, 16, """
.....jlmllj.....
....jlmlljji.N..
....oppppooonnN.
..ijlllljjjjini.
.ijlhhbbbbhhjji.
ilhbauvVVvuabhij
jhabuvVVVVvubahj
.iabtuvVVvutbaij
.iatKKvvvvKKtai.
..uvuEvuuvEuvu..
...abrvrrvrba...
...abbcccbbba...
...acbbuubbca...
....bbcggcbb....
.....bcgGcb.....
"""),
            "south_east": (16, 16, """
.....jlmlj.......
....jlmlljjnN....
...jllljjopnn.ji.
...jljjoppolllmji
...ioppoljmlhhbhi
..jopoljlhhbauvb.
.iljjljhbauvVVvb.
jljlihaabuvVVVvb.
ljihaabtuvvvutb..
.hiabuvKKvvKKv...
..aabuvvEvvEuv...
..aaabuvvvvurv...
...aabbvrbcccb...
....aabbccbuub...
......abbcggcb...
.........bcgG....
"""),
            "east": (15, 16, """
....jlmllj.......
...jlmlljjj...ji.
..jlllljjioi.jmli
..jlljjjioppjmlh.
..jjjjioppojllji.
..iijopppolljhb..
hi.opppojlljhab..
ijiooplljhhabvv..
iljlljlhaabtuvv..
.hiljhaabuvvKKv..
..haaabuvuvvEvv..
..aaaabuubvvvvru.
...aaaabubbvruv..
...aaaaab.bcccb..
....a.a..abbcub..
.........abbcgc..
..........bcgG...
"""),
            "north_east": (15, 16, """
....jlmljj.......
...jlmmljjj.iN...
..jlllljjjo.jmn..
..jlljjjjopjmli..
..jljjjjopplmla..
..ijjjiopplljb...
.hioipppollhab...
hijoppplljhaat...
jljlljlljaaabu...
.ijljjihaaauvu...
..hhhaaabaauvr...
...aabaabaabuc...
...aababaaaabb...
....abaabaa.bb...
.....a.aba.......
"""),
            "north": (16, 16, """
.....jlmllj.....
..N.jlmmlljj....
.nNnjlljjljji...
..nijljjjjjiij..
.ijojllllljjopi.
ijloojjjjjioolji
jljpoojjjjoopjlj
jljjpppooopppjlj
.ljlljpppppjll..
.hijlljljlljji..
..h.ihjjihji.h..
...abaabaabaa...
...aabaabaaba...
....aababaab....
.....a.ab.a.....
"""),
        },
        "west": {
            "south_west": [(11, 1, "N"), (11, 2, "nN"), (12, 3, "nN"), (4, 1, "."), (5, 2, "o"), (4, 2, "p"), (3, 1, "."), (3, 2, ".")],
            "west": [(9, 0, "."), (11, 3, "nN"), (12, 2, "nN"), (13, 1, "N")],
            "north_west": [(3, 1, "N"), (2, 2, "nN")],
        },
    },
}

CLOTHES = {
    # an olive tunic open at the neck over a linen shirt, laced; a broad belt with a brass buckle, a pouch of seeds at his left hip,
    # the sickle in the belt behind him, a patch on the shoulder. Sleeves rolled up, a patched knee, muddy boots
    "osric": {
        "ink": SKIN | {"D": "2e2e1e", "O": "44452c", "P": "575939", "Q": "6a6b48", "X": "a89878", "Y": "cfc0a0", "e": "3a2416", "f": "5e4028",
                       "z": "987a44", "Z": "c4a664", "n": "b88939", "M": "7a828a", "N": "a8b0b6", "C": "87794f", "k": "22160f"},
        "sleeve": "DOPQ", "cuff": "XY", "arm": "tuuv", "legs": ["2a1c16", "42302a", "544036", "685244"], "patch": "87744f",
        "boots": ["22150d", "4e3a2a", "685038", "7c6448"],
        "views": {
            "south": """
...YvvvY...
.QPXYvYXPO.
.QPPYkYPPO.
.PPPXYXPPO.
.PPPPkPPOO.
.PPPPOPPOD.
.OPPPPPPOD.
.effzZzfee.
.OPPPOPXnX.
.DOPPOOYYX.
""",
            "south_east": """
....XvvvY..
.CCPPXvvYO.
.CCPPPYkYO.
.QPPPPXYPO.
.QPPPPPkPO.
.PPPPPPOPO.
.OPPPPPOPD.
.efffffzZe.
.OPPPPPOnX.
.DOOPPPOYX.
""",
            "east": """
....PXvv...
...QPPXY...
...QPPPX...
...QPPPO...
...PPPPO...
...PPPPO...
...OPPPO...
...effzZ...
...OPPPO...
...DOOOD...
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
...vvXP....
...YXPPQ...
...XPPPQ...
...OPPPQ...
...OPPPP...
...OPPPP...
...OPPPO...
...Zzffe...
...XnXPO...
...YYXPO...
""",
            "south_west": """
..YvvvX....
.OYvvXPPQQ.
.OYkYPPPPQ.
.OPYXPPPPQ.
.OPkPPPPPQ.
.OPOPPPPPP.
.DPOPPPPPO.
.eZzfffffe.
.OPOPXnXPO.
.OPOPYYXPO.
""",
        },
    },
}


def rgb(c: str) -> tuple:
    return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))


def pixels(rows: str, ink: dict) -> list:
    """[(x, y, colour)] of a drawing in letters."""
    return [(x, y, rgb(ink[c])) for y, l in enumerate(rows.strip("\n").split("\n")) for x, c in enumerate(l) if c != "."]
