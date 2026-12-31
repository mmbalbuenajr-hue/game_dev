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

# The others' heads are cut out of their sheets and worked over (tools/cut_townsfolk.py, source/<who>_drawn.png); here are their clothes
# (five views; from the west they are the east ones turned round, "west" is what is different there) and what goes along their bones. "arms": how far down the arm (1 the elbow, 2 the wrist) in what colours; "mantle": so many rows of the drawing lie
# over his shoulders and arms.
CLOTHES |= {
    "perrin": {
        "arms": [(1.75, ["2c2e2a", "4a4c42", "5e6054", "727464"]), (9, ["6a4a3a", "94705a", "bb927a", "caa68c"])], "mantle": 4,
        "legs": ["201813", "3c3028", "4e4034", "625244"], "patch": "84765c", "boots": ["1e140e", "42322a", "584434", "6e5844"],
        "ink": {"d": "3a3c44", "h": "4c4f58", "H": "5c606a", "o": "46483e", "p": "5c5e52", "q": "707262", "a": "86745a", "y": "86704c", "Y": "b09868", "s": "5a3e28", "n": "cfc4ac", "k": "221a16"},
        "views": {"south": """
.hHHHHHHHh.
hHHHHHHHHHh
hHhHHsHHhHh
.hphHHsHph.
.qpppppspo.
.pppppppso.
.opppppppo.
.yYyYkYyYy.
.oapppnpYo.
.oappppYYo.
""", "south_east": """
..hHHHHHHh.
.hHHHHHHHHh
.HhHHHsHHhh
..phHHHsph.
.qppppppso.
.ppppppppo.
.opppppppo.
.yYyYyYkYy.
.oappppnYo.
.oapppppYo.
""", "east": """
..hHHHHh...
..HHHHHHh..
..hHsHHHh..
...hpsHp...
...qppsp...
...ppppp...
...opppo...
...yYyYk...
...opapn...
...opppo...
""", "north_east": """
..hHHHHHHh.
.hHHHHHHHHh
.HHHHdHHHHh
.hHhHHhHHh.
.opppppppp.
.opppppppp.
.opppppppo.
.yYyYyYyYy.
.oppppaapo.
.oppppaaoo.
""", "north": """
.hHHHHHHHh.
hHHHHdHHHHh
hHHHHdHHHHh
.HhHHHHhHh.
.pppppppp..
.ppppppppo.
.opppppppo.
.yYyYyYyYy.
.oaapppppo.
.oaappppoo.
"""}},
    "godric": {
        "arms": [(1.25, ["6e4632", "996a4e", "b98462", "cc9a76"]), (1.8, ["2a1c16", "46302a"]), (9, ["6a4432", "8f6249", "b07c5c", "c4906e"])],
        "legs": ["16110f", "2c2523", "3a322e", "4a413b"], "patch": "3a322e", "boots": ["1c120e", "3c2c24", "54402f", "68503c"],
        "ink": {"o": "2a211e", "p": "3a302a", "q": "4a3e36", "l": "3c2a21", "L": "4c362a", "M": "5e4433", "N": "d07a4a", "c": "74503a", "s": "6a4630", "i": "8c8e94", "I": "6a6c72", "k": "1a1210", "e": "8a5638", "g": "9a9c9c", "v": "bf8d6a"},
        "views": {"south": """
...pvvvp...
.qpsLLLspo.
.qpsMLLspo.
.pLLMMLLLo.
.pLMMMLLlo.
.lLLMeLLll.
.lLLLLLLll.
.iksskkssk.
.iLLMLeLll.
.ILiLLLLll.
""", "south_east": """
....pvvvp..
.qppsLLLso.
.qppsMLLso.
.ppLLMMLLl.
.ppLMMMLLl.
.pLLLMeLLl.
.pLLLLLLll.
.skisskkss.
.piLLMLeLl.
.pIiLLLLll.
""", "east": """
....pvv....
...qpsLs...
...qpLML...
...ppLML...
...ppLMe...
...ppLLL...
...opLLl...
...sikss...
...oiLMl...
...oILLl...
""", "north_east": """
...opppp...
.oppppppqq.
.oppppppqq.
.opppppppp.
.opppppppl.
.opppppppl.
.opppppppl.
.ssscssssk.
.opppcpiLl.
.oppppcILl.
""", "north": """
...opppo...
.qqpppppqo.
.qppppppqo.
.ppppppppo.
.ppppppppo.
.ppppppppo.
.opppppppo.
.sssscssss.
.lppppciil.
.lppppcIIl.
"""}},
    "hob": {
        "arms": [(0.6, ["3a2c1e", "5e4a36", "725a42", "866c50"]), (1.0, ["a4937a", "c8b89c"]), (9, ["7a5040", "a2745a", "c4937a", "d6a88c"])],
        "legs": ["201e1c", "45423e", "5a5650", "6e6a62"], "patch": "8a6440", "wrap": ["6a5238", "8a7050"], "boots": ["20160f", "46362a", "5c4836", "72593f"],
        "ink": {"o": "54422f", "p": "6c553e", "q": "826a4e", "r": "5e4a35", "b": "4a2e1e", "B": "6e4a30", "w": "3a3c40", "y": "8f7c5c", "i": "4e5054", "n": "d8c08c", "s": "8a6440", "S": "6e4e32", "g": "ac9c84", "k": "2a1a12", "v": "c99a7c", "z": "9a8c7a"},
        "views": {"south": """
.qrrvvvrrp.
.qqrrrrrqo.
.qpqqrqppo.
.pppppppoo.
.pppppppoo.
.pppppppoo.
.opppppppo.
.bBBBkBBbb.
.BzBppppio.
.BBBpppini.
""", "south_east": """
..prrvvvrr.
.qqqrrrrrp.
.qppqqrqpo.
.ppppppppo.
.ppppppppo.
.ppppppppo.
.opppppppo.
.bBBBBkBbb.
.SBzBpppio.
.oBBBppini.
""", "east": """
...rrvv....
..qrrrrr...
...qpppr...
...ppppp...
...ppppp...
...ppppo...
...oppoo...
...bBBBk...
...SBzpi...
...SBBin...
""", "north_east": """
..rrrrrp...
.prqqqrrpq.
.orrqqrrpq.
.oprrrrppp.
.opppppppp.
.opppppppp.
.opppppppo.
.bbBBBBBbb.
.iopSSsSBz.
.nioSsSSBB.
""", "north": """
...rrrrr...
.prqqqqrpq.
.prrqqqrrq.
.pprrrrrpp.
.pppppppoo.
.pppppppoo.
.opppppppo.
.bBBBBBBbb.
.zBoSsSoio.
.BBoSSSoni.
"""}},
    "rowan": {
        "arms": [(1.2, ["1c241c", "303c2e", "3e4c3a", "4e5c46"]), (1.8, ["37241a", "5c4030"]), (9, ["55352a", "7e523e", "a06c52", "b37e62"])], "mantle": 4,
        "legs": ["1e1a12", "3e3828", "4e4834", "605a42"], "patch": "4e4834", "boots": ["241a10", "4a3a28", "5e4c36", "726044"],
        "ink": {"o": "2c382c", "p": "3c4a38", "q": "4e5c46", "l": "4a3022", "L": "614232", "M": "7a5640", "f": "5c5248", "F": "82766a", "G": "9c9080", "s": "8a5e3a", "k": "1e1410", "i": "9aa0a4", "n": "5a4a30"},
        "views": {"south": """
.fFGFkFGFf.
fFGFlLlFGFf
fFFLlMlLFFf
.fqLMkLLqf.
.qpLMkLLpo.
.qpLLkLLpo.
.opLLLLLpo.
.osssissso.
.opplppiLo.
.oppnppiLo.
""", "south_east": """
..fFGFkFFf.
.fFGFFlLFGf
.fFFFLlMlFf
..fqpLMkLq.
.qppLLMkLo.
.qppLLLkLo.
.oppLLLLLo.
.oosssssis.
.oppLlnpiL.
.ooppppnio.
""", "east": """
..fFFGk....
..FGFFFf...
..FFGFLl...
..qfFLMk...
..qppLMk...
..qppLLk...
..oppLLl...
..oosssi...
..oppnpL...
..oopppo...
""", "north_east": """
..fFFFFFf..
.fFGFGFGFf.
.FFpqqqpFGf
.fppqqqppf.
.opppqqppp.
.oppppqppp.
.oppppqppp.
.oppppqppo.
.oppppqppo.
.oopppppoo.
""", "north": """
..fFFFFFf..
.fFGFGFGFf.
fFFpqqqpFFf
.fpqqqqqpf.
.ppqqqqppo.
.ppqqqppoo.
.ppqqqppoo.
.ppqqppppo.
.ppqqppppo.
.oppqpppoo.
"""}},
    "aldous": {
        "arms": [(1.6, ["241c26", "40343f", "50424f", "625260"]), (1.85, ["463420", "6a5236"]), (9, ["7a5c50", "a68476", "c8a692", "d8b8a2"])],
        "legs": ["201822", "383038", "463c46", "544854"], "patch": "463c46", "boots": ["1a100c", "3c2a20", "523c2c", "664c38"],
        "ink": {"o": "32282f", "p": "463943", "q": "584957", "s": "5a3e28", "S": "7a583a", "k": "d0b070", "g": "5c8a4c", "a": "c08a3a", "r": "b04a40", "c": "7a8258", "C": "5c663e", "w": "dcccb0", "B": "5e4430"},
        "views": {"south": """
...pqqqp...
.qpqqqqspo.
.qppqqsppo.
.qpppsqppo.
.qppsqpppo.
.ppspqpppo.
.osppqppoo.
.sSSkSSSSs.
.ogparpcCo.
.ogparpCco.
""", "south_east": """
....pqqqp..
.qppqqqqso.
.qpppqqspo.
.qpppsqqpo.
.pppspqqpo.
.ppspppppo.
.osppppppo.
.sSSSSkSSs.
.ooppgarpC.
.ooppgarpo.
""", "east": """
....pqq....
...qpqqs...
...qppsp...
...qpspp...
...ppspo...
...pspoo...
...osppo...
...sSSSk...
...opgar...
...opgar...
""", "north_east": """
...opppp...
.osppppqqq.
.oosppppqq.
.opospppqp.
.oppospppp.
.oppppsppp.
.wwopppspp.
.wBBSSSSss.
.oBBBopcCo.
.oBBBopCco.
""", "north": """
...opppo...
.qppppppso.
.qpppppspo.
.qppoosppo.
.pppospppo.
.ppospppoo.
.owswppppo.
.sBBBBSSSs.
.oBBBBpCco.
.oBBBBpcCo.
"""}},
    "bart": {
        "arms": [(0.8, ["8c7c66", "b6a68c", "cebfa4", "ddd0b6"]), (1.0, ["a4947a", "c4b498"]), (9, ["8a5642", "b07a60", "cc967a", "dcaa8c"])],
        "legs": ["1c1814", "3a342e", "4a443c", "5a544a"], "patch": "4a443c", "boots": ["20140e", "46342a", "5c4636", "705642"],
        "ink": {"l": "8a7a60", "L": "baaa8a", "M": "cfc0a3", "W": "ded0b6", "m": "a89474", "r": "6a2f28", "R": "84403a", "n": "5e2822", "s": "7a5234", "S": "5a3a26", "g": "d8d0bc", "v": "d0a084", "t": "b08a6a"},
        "views": {"south": """
.RMMvvvMWM.
.RMMMMMMWWm
.RMWWMMMWMm
.RMWWWMMWWm
.RMWMMMMMMr
.RMMLMMLMMr
.rLlLLLLlLr
.sWWWWWWWWg
.sMMLMMMMMg
.SMMMMLMLLg
""", "south_east": """
..RRMvvvMM.
.RRMMMMMWW.
.RRMWWWMWM.
.RRMWWWMMW.
.RRMWMMMMM.
.RRMMLMMLM.
.nrLlLLLLl.
.rsWWWWWWW.
.rsMMMLMMM.
.nSMMMMMLL.
""", "east": """
...WMvv....
..WWRMMM...
..WMRMWM...
..MWRMWMM..
..RRRMMMM..
..RRRMLMM..
..nRrLLLl..
..rWsWWWW..
..rRsMMLM..
..nrSMMMM..
""", "north_east": """
..rRRRRR...
.WWMRRRRRR.
.MWMRRRRRR.
.WMWRRRRRR.
.MWRRRRRRR.
.rRRRRRRRR.
.rRRRRRRRr.
.WWWWMWWWW.
.rRRRMRMRs.
.nrRRMRMRS.
""", "north": """
..rRRRRRr..
.WWMRRRRRr.
.MWMRRRRRr.
.WMWRRRRRr.
.MWRRRRRRr.
.RRRRRRRRr.
.rRRRRRRrr.
.WWWWMWWWW.
.rRRMRMRRr.
.nrRMRMRrr.
"""}},
    "jocelin": {
        "arms": [(1.45, ["8a7c6a", "b2a48e", "cabda6", "dacdb6"]), (9, ["2e1e18", "4a342a", "5c4436", "6c5242"])], "mantle": 3,
        "legs": ["280e12", "4c1e22", "5e282a", "6e3432"], "patch": "5e282a", "boots": ["1c100c", "3c281e", "503828", "644a36"],
        "ink": {"d": "352a22", "c": "463a2f", "C": "574a3c", "o": "48191f", "p": "642830", "q": "7a363e", "G": "c4a05c", "g": "a4804c", "n": "d4b878", "b": "4e3426", "i": "5e4634", "w": "cdbea6"},
        "views": {"south": """
.cCCcwcCCc.
cCCCcwcCCCc
cCCgnpGpCCc
.cCqpGpqcd.
.qqpqGpqpo.
.pqppGppqo.
.oppqGpppo.
.gGgbngGgg.
.iiqpGpgoo.
.iiqpGpGoo.
""", "south_east": """
..cCCcwcCc.
.cCCCCcwCCc
.cCCCgnGpCc
..cCqpqGpd.
.qqqppqGpo.
.pqqpppGqo.
.opppqpGpo.
.gGgGgbngg.
.oiippqGgo.
.oiippqGGo.
""", "east": """
..cCCcw....
..CCCCcw...
..cCCgnG...
..dCqppG...
..dqqppG...
..dpqppG...
..oppppG...
...gGgGn...
...opiiG...
...opiiG...
""", "north_east": """
..cCCCCCc..
.cCCCcCCCc.
.cCCcCCCCCc
.dcCCCCcCc.
.oppqqppqp.
.oppqqppqp.
.oppppppqo.
.ggGgGgGgg.
.oppqppgpo.
.oppqppGpo.
""", "north": """
..cCCCCCc..
.cCCCcCCCc.
cCCCcCCcCCc
.cCCCCCcCd.
.pqpqqppqo.
.pqpqqppqo.
.oppppppoo.
.gGgGgGgGg.
.gpqpqppio.
.Gpqpqppio.
"""}},
    "ansel": {
        "arms": [(0.8, ["7e7260", "a89a84", "beb09a", "cec2ac"]), (1.0, ["988a74", "b8aa92"]), (9, ["8a6050", "b88a74", "d6a88e", "e2b89e"])],
        "legs": ["2a2e26", "4e5446", "626858", "767c6a"], "patch": "86806a", "boots": ["20140e", "4a3428", "604838", "765a46"],
        "ink": {"o": "9a8a72", "p": "b8a88e", "q": "cdbfa7", "k": "6a4a30", "a": "8c6844", "A": "aa8258", "B": "be9868", "n": "dccaa0", "m": "50555e", "i": "9ca2a8", "s": "5e4028", "v": "dba98c", "e": "7a5634"},
        "views": {"south": """
...qvvvq...
.qaqqvqqap.
.qpaaaaaao.
.pAmAnAiAo.
.pAmAnAmAo.
.pAeAneAAo.
.oABAAAAAo.
.sasssssas.
.oABAAABAo.
.oAAABAAao.
""", "south_east": """
....qvvvq..
.qqaqqvqap.
.qppaaaaaa.
.pppmAnAiA.
.ppAmAnAmA.
.ppAeAneAa.
.opABAAAAa.
.ssassssas.
.opABAAABa.
.opAAABAAa.
""", "east": """
....qvv....
...qqaqv...
...qpaaa...
...ppAmA...
...ppAmn...
...ppAAA...
...opABa...
...sssss...
...opABA...
...opAAa...
""", "north_east": """
...ppqqq...
.opqqaqqqq.
.opqqqaqqq.
.oppqqqaqq.
.opppqqqap.
.opppppqpa.
.oppppppqa.
.sskssssss.
.oppkppeea.
.opkppkeea.
""", "north": """
...pqqqp...
.qaqqqqqap.
.qqaqqqaqp.
.pqqaqaqpo.
.pqqqaqqpo.
.ppqqqqppo.
.opppppppo.
.ssssksssss
.oppkpkeeo.
.opkpppeeo.
"""}},
    "tam": {
        "arms": [(1.75, ["18181a", "2e2e30", "3c3c3c", "4a4a48"]), (9, ["5e4030", "866048", "aa7e62", "bc9274"])],
        "legs": ["1a1410", "3a2e26", "4a3c32", "5a4a3e"], "patch": "4a3c32", "boots": ["1e140e", "44322a", "5a4436", "6e5442"],
        "ink": {"o": "242426", "p": "343436", "q": "454546", "r": "a88440", "R": "c8a254", "s": "5a3e28", "S": "7a583a", "w": "dcccaa", "W": "bcae90", "f": "f0c060", "F": "d89840", "i": "4a3c30", "n": "cfa060", "k": "161414"},
        "views": {"south": """
.pRRr.rRRp.
.qqpRRRpqo.
.qppsnspqo.
.qppnFnppo.
.pppsnsppo.
.pppppppoo.
.oFppkpppo.
.swSSkSSii.
.owpppppFf.
.oopkpppiF.
""", "south_east": """
..pRRr.rRp.
.qqqpRRRpo.
.qqppsnspo.
.qpppnFnpo.
.pppppsnpo.
.ppppppppo.
.opFpppkpo.
.sSwSSSkSi.
.oowppppFf.
.ooppppkiF.
""", "east": """
...RRr.....
..qqpRR....
...qqpsn...
...qppnF...
...ppppo...
...ppppo...
...oFppo...
...swSSk...
...owppF...
...oopoi...
""", "north_east": """
..RRRRRr...
.oqqqqqpqq.
.oqppppqpq.
.opqppqppp.
.oppqqpppp.
.opppppppp.
.oppppppFo.
.isSSSSSws.
.fFppkppwo.
.Fiopkppoo.
""", "north": """
..RRRRRRR..
.qqqqqqqqo.
.qqpppppqo.
.pqqpppqpo.
.ppqqqqppo.
.ppppppppo.
.oFpppppoo.
.swSSSSSSi.
.owppkppfF.
.ooppkppFi.
"""}},
    "wat": {
        "arms": [(0.6, ["8a7a64", "b4a48a", "cabba0", "d8cab0"]), (0.95, ["9c8c74", "bcac92"]), (9, ["8a523e", "b0765c", "cc9278", "dca68a"])], "mantle": 4,
        "legs": ["28241a", "4a4432", "5c5640", "6e684e"], "patch": "5c5640", "wrap": ["5c4632", "86785e"], "boots": ["20140e", "46342a", "5e4636", "745a44"],
        "ink": {"f": "4e443c", "F": "6c6054", "G": "8a7c6c", "o": "4a201c", "p": "6a322a", "q": "80423a", "s": "3c261a", "S": "6a4a30", "i": "a0a2a0", "n": "94683c", "w": "d8ccb4", "W": "a89c88", "k": "b0b2b0", "m": "b48a54"},
        "views": {"south": """
fFGFFpFFGFf
fGFGFpFGFGf
fFGFSpSFGFf
.fFfpSpfFf.
.qqpSpppqo.
.qpSppppqo.
.opppppppo.
.sSSSkSSSs.
.omqpppwWo.
.omqppppwo.
""", "south_east": """
.fFGFFpFGFf
.fGFGFFpFGf
.fFGFFSpSFf
..fFfppSpf.
.qqqppSppo.
.qqppSpppo.
.opppppppo.
.sSSSSSkSs.
.oomqppwWo.
.oomqpppwo.
""", "east": """
..fFGFF....
..FGFGFp...
.fFFGFFS...
..fFGfpS...
..fqqpSp...
...qqSpp...
...opppo...
...sSSSk...
...omqpw...
...omqpo...
""", "north_east": """
..fFGFGFf..
.fFGFFFGFFf
.FGFFGFFGFf
.fFGFFGFFf.
.opfFFFfqp.
.oppqqppqp.
.opppqpppo.
.sSSSSSSss.
.opqpppmpo.
.opqpppmpo.
""", "north": """
..fFGFGFf..
fFGFFFGFGFf
FGFFGFFFFGf
fFGFFGFFGFf
.fpFGFFfqo.
.qppfFfpqo.
.opppppppo.
.sSSSSSSSs.
.ompppqppo.
.ompppqppo.
"""}},
    "hodge": {
        "arms": [(1.75, ["242616", "3e4026", "4e5032", "5e603e"]), (9, ["7a5240", "a4785e", "c4967a", "d4aa8c"])],
        "legs": ["22180f", "443426", "564332", "685440"], "patch": "7c6450", "wrap": ["7c705a", "aca088"], "boots": ["22160e", "4a382a", "604a38", "765e46"],
        "ink": {"o": "3a3c24", "p": "4c4e30", "q": "5e603c", "l": "9a8c6e", "L": "b8ab8c", "M": "d0c4a4", "W": "ded4b8", "y": "86704c", "Y": "b09868", "b": "b88c48", "B": "e0b868", "w": "cfc6b0", "n": "6e4a2e", "a": "7a5e4c", "k": "241c12", "v": "cc9c7c"},
        "views": {"south": """
.LMMvvvMWl.
.WLMpkpWML.
.MWLpkpMWl.
.LMMpppLML.
.WLMpppMWl.
.lMLpppLll.
.olLppplLo.
.ynYybYyYy.
.onppBpwwo.
.onppppwlo.
""", "south_east": """
..LMMvvvMl.
.WMWLpkpML.
.LMMWpkpWl.
.WLMLpppML.
.MWLMpppLl.
.LLMLpppll.
.ollLpppLo.
.yYnyYbYyy.
.oqnpppBww.
.ooppppowl.
""", "east": """
...LMvv....
...WLMpk...
...MWLpp...
...LMMpp...
...WLMpo...
...lMLpo...
...olLpo...
...yYyYb...
...oqwwB...
...oowlo...
""", "north_east": """
..lLMLML...
.lMLWMLWML.
.LWMLMWLMW.
.lLWMLMWLL.
.lMLMWLMLM.
.lLMLLMLLl.
.oolllllpo.
.yyYyYyYny.
.opwwqppno.
.oowlqppoo.
""", "north": """
...LMLML...
.MLWMLWMLl.
.LMWLMWLWl.
.WLMLWMLML.
.MLWMLMWLl.
.lLMLMLLll.
.ollllllpo.
.ynYyYyYyy.
.onpqpwwpo.
.oopqpwloo.
"""}},
}

CLOTHES |= {
    "edmund": {
        "arms": [(0.7, ["7e705a", "a8987c", "beae90", "cfc0a4"]), (1.0, ["988a70", "bcac8e"]), (9, ["865a40", "b48466", "c79a79", "d3a98a"])],
        "legs": ["1e2218", "3c4430", "4c553c", "5e684a"], "patch": "5e684a", "boots": ["20140e", "4a3428", "604838", "765a46"],
        "ink": {"o": "a8987c", "p": "beae90", "q": "cfc0a4", "l": "2e2018", "L": "46332a", "M": "58443a", "s": "6a4a30", "k": "1c120c", "m": "b08a54", "i": "9ca2a8", "w": "d8c8a0", "v": "c79a79"},
        "views": {"south": """
...qvvvq...
.qppLLLppq.
.qpLLMLLpo.
.pLLMMLLLo.
.pLLMLLLLo.
.lLLLLLLll.
.lLLLLLLll.
.mmsskssws.
.lmLLLMLwl.
.liLMLLLwl.
""", "south_east": """
....qvvvq..
.qqppLLLpo.
.qqpLLMLLo.
.qpLLMMLLl.
.qpLLMLLLl.
.ppLLLLLLl.
.opLLLLLLl.
.ssmmsksws.
.oplmLLLwl.
.opliLMLwl.
""", "east": """
....qvv....
...qqpL....
...qppLL...
...qpLML...
...qpLML...
...ppLLL...
...opLLl...
...ssmmk...
...oplmL...
...opliL...
""", "north_east": """
...lppll...
.oqqqqqqqp.
.oqqppqqqq.
.opqqqqqqp.
.opqqqqqpp.
.opppqqppp.
.oppppppppo
.ssssmmsss.
.oppwpmLLl.
.oopwpmLLl.
""", "north": """
...lllll...
.qqqqqqqpo.
.qqqppqqqo.
.pqqqqqqpo.
.pqqqqqqpo.
.ppqqqqppo.
.oppppppoo.
.ssssssmss.
.lwpppppml.
.lwppoppml.
"""}},
    "garrick": {
        "arms": [(0.95, ["2e3236", "50565a", "6c7276", "8e9498"]), (9, ["22160f", "3e2a1e", "523a2a", "644a38"])],
        "legs": ["1a1a1e", "303034", "3e3e42", "4e4e52"], "patch": "6c7276", "wrap": ["50565a", "868c90"], "boots": ["1c120c", "3e2c22", "523c2e", "644c3c"],
        "ink": {"b": "2c3a50", "B": "3c4c66", "C": "4c5e7a", "i": "44484c", "I": "6c7276", "S": "949a9e", "s": "6a4a30", "k": "1c120c", "y": "b09050", "n": "8a5a38", "w": "5e4430", "v": "c99d82"},
        "views": {"south": """
..iIIIIIi..
.IiBCCBiSS.
.iIBCBBiSI.
.IBBCCBBIi.
.IBBCBBBbi.
.BBBCBBBb..
.bBBBBBBb..
.sssykssSs.
.bBBCBBnSb.
.bBCBBBbnb.
""", "south_east": """
...iIIIIi..
.IIiBCCBSS.
.iIiBCBBSI.
.IiBBCCBIi.
.iIBBCBBbi.
.iBBBCBBb..
.bBBBBBBb..
.ssssyksSs.
.bBBBCBnSb.
.bBBCBBbnb.
""", "east": """
...iIIi....
...IiBC....
...iIBCB...
...IiBCB...
...iIBBB...
...iBBBb...
...bBBBb...
...sssyk...
...bBBBb...
...bBCBb...
""", "north_east": """
...iIIIi...
.SSBCCBBiI.
.ISBCBBBIi.
.iIBBCBBiI.
.bBBBCBBIi.
.bBBBCBBBi.
.bBBBBBBBb.
.ssssssssss
.bBBCBBBBb.
.bBBCBBBbb.
""", "north": """
...iIIIi...
.SSBCCBBiI.
.ISBCBBBIi.
.iBBBCBBBi.
.bBBBCBBBb.
.bBBBCBBBb.
.bBBBBBBBb.
.sssssssss.
.bnBCBBBBb.
.bnBCBBBbb.
"""}},
    "edith": {
        "arms": [(0.6, ["343c2e", "4c5742", "626e54", "768264"]), (1.8, ["8e8268", "baae92", "d0c4a8", "e0d4ba"]), (9, ["94684e", "cc9c7c", "deb192", "e8bfa2"])],
        "legs": ["2c3326", "46503c", "58634c", "6a765c"], "patch": "58634c", "boots": ["20140e", "4a3428", "604838", "765a46"],
        "ink": {"g": "4c5742", "G": "626e54", "H": "768264", "r": "7c4644", "R": "985c58", "T": "b07468", "w": "dccfb4", "x": "4a3626", "s": "5c4228", "k": "1c120c", "y": "c8a860", "h": "5c3a24", "i": "8e949a", "p": "c8b48e", "v": "deb192"},
        "views": {"south": """
...wvvvw...
.GHRwwwRhG.
.GHRTwTRhG.
..RyTkTyhh.
..RTTkTTxh.
..rRTkTRhx.
..rRRRRRRr.
..sssksssp.
.gGiGGGGpp.
.gGiGHGGgg.
""", "south_east": """
....wvvvw..
.GGHRwwwRh.
.GHHRTwTRh.
..RRyTkTyh.
..RRTTkTxh.
..rRRTkThx.
..rRRRRRRR.
..ssssksss.
.gGGiGGGpp.
.gGGiGHGpg.
""", "east": """
....wvv....
...HGRw....
...HGRTw...
...GGRTk...
...gRRTh...
...rRRxh...
...rRRRx...
...ssssk...
...gGiGp...
...gGiGg...
""", "north_east": """
...GRRRR...
.GRRRRRRGH.
.GRTyRRRGH.
..RRRTyRR..
..RRTRRRR..
..rRRRRRR..
..rrRRRRR..
..ssssssss.
.gGGHGGHGG.
.gGGHGGGGg.
""", "north": """
...RRRRR...
.GRRRRRRRG.
.GRTyRyTRG.
.hRRRRRRR..
.xRRTyTRR..
.hRRRRRRr..
.xrRRRRrr..
..ssssssss.
.gGGHGHGGg.
.gGHGGGHGg.
"""}},
    "oswin": {
        "arms": [(0.95, ["5a4418", "8a6a24", "a8842e", "be9a40"]), (1.25, ["7a5a40", "a0744f", "b88a62", "c89c74"]), (9, ["2a1a12", "4a3224", "5e4232", "705040"])],
        "legs": ["1a1410", "2e2620", "3c322a", "4a3e34"], "patch": "3c322a", "boots": ["20140e", "4c3626", "644a36", "7a5c44"],
        "ink": {"o": "3a281c", "p": "4c3626", "q": "5e4634", "m": "8a6a24", "M": "a8842e", "N": "be9a40", "r": "6a2a24", "R": "8a3a30", "T": "a04c3e", "s": "6a4a30", "k": "1c120c", "w": "c8b080", "y": "9a7a48", "v": "b88a62"},
        "views": {"south": """
..rRRTRRr..
.MqRTTTRqM.
.MqpRTRpqM.
.mppkRkppo.
.qqppRpppo.
.pqppkpppo.
.oppppppoo.
.ssssykssy.
.wwMMNMMyM.
.wkwMMMMmm.
""", "south_east": """
...rRRTRRr.
.NMqRTTTRq.
.NMqpRTRpq.
.MmppkRkpp.
.qqqppRppo.
.pqqppkppo.
.oppppppoo.
.sssssykss.
.mwwMMNMyM.
.mwkwMMMmm.
""", "east": """
...rRRr....
...NMRTR...
...MqpTR...
...MqpkR...
...qqppp...
...pqppk...
...opppo...
...ssssy...
...wwMNM...
...wkwMm...
""", "north_east": """
..rRRRRRr..
.oqRRRRqMN.
.oqqqqqqMN.
.opqqqqqmM.
.oppqqqppq.
.opppqpppp.
.ooppppppo.
.ssssssssss
.mMMMMMwwM.
.mmMMMwkwm.
""", "north": """
..rRRRRRr..
.MqRRRRRqM.
.MqqRRRqqM.
.mqqqqqqqm.
.pqqqqqqpo.
.ppqqqqppo.
.oppppppoo.
.sssssssss.
.mMMMMMwwm.
.mMMMMwkwm.
"""}},
    "isolde": {
        "arms": [(1.8, ["122c34", "1e4450", "2c5a68", "3e707c"]), (9, ["9c7868", "d4b098", "e6c8b0", "f0d6c2"])],
        "legs": ["0e1418", "18222a", "222e36", "2c3a44"], "patch": "222e36", "boots": ["100c0c", "241c1c", "342a28", "443834"],
        "ink": {"d": "161e24", "D": "222e36", "E": "30404a", "t": "1e4450", "T": "2c5a68", "U": "3e707c", "y": "b09050", "Y": "d0b070", "g": "3aa8a8", "G": "80d8d0", "s": "6a5230", "k": "1c120c", "i": "9aa2a8", "w": "8a6a44", "v": "e6c8b0"},
        "views": {"south": """
...tTvTt...
.TyEyTyEyT.
.TyDyTyDyT.
.TDyEyDyDt.
.TDDygyDDt.
.tDDyGyDDt.
.tdDDyDDdt.
.yssYkssYy.
.dwDDtDiDi.
.dwyDtDiyi.
""", "south_east": """
....tTvTt..
.TUyEyTyEy.
.TUyDyTyDy.
.TTDyEyDyD.
.tTDDygyDd.
.tTDDyGyDd.
.tdDDDyDDd.
.yssssYkss.
.ddwDDtDid.
.ddwyDtDid.
""", "east": """
....tTv....
...TyEyT...
...TyDyT...
...TDDyD...
...TDDDg...
...tDDDG...
...dDDDd...
...ysssY...
...dDiDt...
...dyiDt...
""", "north_east": """
...tTTTt...
.dyEEEEyTU.
.dyDEEDyTU.
.dDDEEDDyT.
.dDDDEDDyT.
.dDDDEDDDt.
.ddDDDDDDd.
.yssssssss.
.dDiDyDDDd.
.dyiDyDDyd.
""", "north": """
...tTTTt...
.TyEEEEEyT.
.TyDEEEDyT.
.TDDEEEDDT.
.tDDEEEDDt.
.tDDDEDDDt.
.ddDDDDDdd.
.yssssssss.
.dDDDyDDid.
.dyDDyDyid.
"""}},
    "lucan": {
        "arms": [(1.75, ["341417", "4e2024", "6a2e32", "803e40"]), (9, ["90604a", "c8987c", "dab094", "e4bea4"])],
        "legs": ["4e3c26", "80684a", "9c825e", "b09670"], "patch": "9c825e", "boots": ["20140e", "4a3428", "604838", "765a46"],
        "ink": {"r": "4e2024", "R": "6a2e32", "T": "803e40", "g": "2a3c26", "G": "3c5234", "H": "4e6644", "y": "b89650", "Y": "d8b868", "s": "6a4a30", "k": "1c120c", "w": "d8ccb0", "x": "a89878", "n": "9a6a40", "v": "dab094"},
        "views": {"south": """
...RvvvgG..
.TRRyvyGHGg
.TRRRyGYGGg
.TRRTsRgGGg
.RRsRRRRgGg
.RsTRTRRRgg
.sRRRRRRRgg
.ssssyksss.
.nRRTRwxRr.
.rRTRRwxrr.
""", "south_east": """
....RvvvgG.
.TTRRyvyGHg
.TTRRRyGYGg
.TRRTRsRgGg
.RRRRsRRRGg
.RRsRTRRRgg
.RsRRRRRRrg
.sssssyksss
.nnRRTRwxr.
.rRRTRRwxr.
""", "east": """
....RvvG...
...TRRyvG..
...TRRRyG..
...TRTsR...
...RRsRR...
...RsRTR...
...sRRRr...
...ssssk...
...nRTwx...
...rRRwx...
""", "north_east": """
..gGGGRR...
gGHHGGRRRT.
gGHGGGsRRT.
gGHGGgRsRT.
gGGGGgRRsR.
ggGHGgRRRs.
gGGHGgRRRR.
gGGGGgssss.
ggGGgRTRRr.
.gGggRTRrr.
""", "north": """
...GGGRR...
gGHHGGRRRT.
gGHGGGRRRT.
gGHGGGsRRR.
gGGHGgRsRR.
ggGHGgRRsR.
gGGHGgRRRs.
gGGGGgssss.
ggGGgRRTRr.
.gGggRRTrr.
"""}},
}
CLOTHES["barnaby"] = {
    "arms": [(1.6, ["4a4234", "7c725e", "9e937c", "b8ad94"]), (9, ["96664c", "c8927a", "d8ab8e", "e4bca0"])],
    "legs": ["22281c", "3c4430", "4e583e", "5e694c"], "patch": "56623e", "boots": ["1c120c", "44301f", "5a402b", "6e5138"],
    "ink": {"b": "7c725e", "B": "9e937c", "C": "b8ad94", "w": "d8ceb8", "v": "d8ab8e", "k": "5a402b", "s": "6a4c30", "i": "4a4a4c", "g": "56623e"},
    "views": {"south": """
...CwvwC...
.bCBCkCBCb.
.bCBCkCBCb.
.bCBCBCBCb.
.bCBCBCBCb.
.bCBCBCBCb.
.bCBCBCBCb.
.sssssssss.
.biBCBCgCb.
.biBCBCgBb.
""", "south_east": """
....CwvwC..
.bCBCBkCBb.
.bCBCBkCBb.
.bCBCBCBCb.
.bCBCBCBCb.
.bCBCBCBCb.
.bCBCBCBCb.
.sssssssss.
.bCiBCBCgb.
.bCiBCBCbb.
""", "east": """
....CCw....
...bCBk....
...bCBCB...
...bCBCB...
...bCBCB...
...bCBCBb..
...bCBCBb..
...sssss...
...bCiCB...
...bCiCb...
""", "north_east": """
...bCCCb...
.bCBCBCBCb.
.bCBCBCBCb.
.bCBCBCBCb.
.bCBCBCBCb.
.bCBCBCBCb.
.bCBCBCBCb.
.sssssssss.
.bskBCBCBb.
.bskBCBCbb.
""", "north": """
...bCCCb...
.bCBCBCBCb.
.bCBCBCBCb.
.bCBCBCBCb.
.bCBCBCBCb.
.bCBCBCBCb.
.bCBCBCBCb.
.sssssssss.
.bskBCBCBb.
.bskBCBCbb.
"""}}
CLOTHES["wilkin"] = {
    "arms": [(1.35, ["3c2832", "5a3f4b", "745363", "8b6878"]), (9, ["8a5a48", "bd8468", "cf9a7a", "dcb090"])],
    "legs": ["1e1713", "382b23", "4c3b30", "5f4b3d"], "patch": "4c3b30", "boots": ["1c120c", "44301f", "5a402b", "6e5138"],
    "ink": {"p": "5a3f4b", "P": "745363", "Q": "8b6878", "y": "8a6430", "Y": "b0863f", "Z": "c89c50", "r": "5c1f28", "R": "722832", "s": "5e4128", "c": "7a5230", "C": "9a6c3e", "f": "9c6246", "v": "cf9a7a"},
    "views": {"south": """
..yYZvZYy..
.pyYYvYYyp.
.pPPyPyPPp.
.pPQrRrPPp.
.pPPRRRQPp.
.pPQPrPPPp.
.pPPPRPPPp.
.sssssssss.
.pCcQPPPfp.
.pccPPrPfp.
""", "south_east": """
..yYYZvZYy.
.pyYYYvYYp.
.pPPyYPyPp.
.pPPQrRrPp.
.pPPPRRRPp.
.pPPQPrPPp.
.pPPPPRPPp.
.sssssssss.
.pPCcQPPfp.
.pPccPPrpp.
""", "east": """
..yYYZv....
..yYYYYy...
...yYyPP...
...pPPrR...
...pPQRr...
...pPPPr...
...pPPPP...
...sssss...
...pCcPP...
...pccPp...
""", "north_east": """
..yYYZYYy..
.pyYYZYYyp.
.pPyYYYyPp.
.pPPyYyPPp.
.pPQPyPQPp.
.pPPPPPPPp.
.pPPQPPPPp.
.sssssssss.
.pfPPPQCcp.
.pfPPPPccp.
""", "north": """
..yYYZYYy..
.pyYYZYYyp.
.pPyYYYyPp.
.pPPyYyPPp.
.pPQPyPQPp.
.pPPPPPPPp.
.pPPQPPPPp.
.sssssssss.
.pfPPPQCcp.
.pfPPPPccp.
"""}}
CLOTHES["garrick"]["mantle"] = CLOTHES["lucan"]["mantle"] = 3


def rgb(c: str) -> tuple:
    return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))


def pixels(rows: str, ink: dict) -> list:
    """[(x, y, colour)] of a drawing in letters."""
    return [(x, y, rgb(ink[c])) for y, l in enumerate(rows.strip("\n").split("\n")) for x, c in enumerate(l) if c != "."]
