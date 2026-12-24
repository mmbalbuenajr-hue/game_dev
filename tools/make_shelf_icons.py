#!/usr/bin/env python3
"""Bag icons (16x16, assets/art/items/) of the books, the tableware and the food of the kitchen counter:
small pictures in letters (make_home_art.INK), a dark outline added round them."""
import os
from PIL import Image
from make_home_art import INK, HERE
from make_item_icons import outlined

BOOK = ("..aaaaaaaaa...", ".aaaaaaaaaab..", ".aayyyyyyaab..", ".aayaaaayaab..", ".aayaayaayab..".replace("aayab", "ayaab"),
        ".aayaaaayaab..", ".aayyyyyyaab..", ".aaaaaaaaaab..", ".aaaaaaaaaab..", ".bbbbbbbbbbb..", ".bwWwWwWwWwb..", ".bbbbbbbbbbb..")
PICS = {
    "scrolls": ("..............", "...wwwwwwwv...", "..wWWWWWWWvv..", "..vvwwwwwvvv..", "....wrrrwv....", "....wvvvwv....", "....wwwwwv....",
                "....wvvwwv....", "..wwwwwwwwvv..", ".wWWWWWWWWWvv.", ".vvvvvvvvvvvv.", ".............."),
    "great_tome": ("..rrrrrrrrrr..", ".rrrrrrrrrrRR.", ".ryrrrrrrryRR.", ".rrryyyyrrrRR.", ".rryrssryrrRR.", ".rryssssyrrRR.", ".rryrssryrrRR.",
                   ".rrryyyyrrrRR.", ".ryrrrrrrryRR.", ".rrrrrrrrrrRR.", ".RwWwWwWwWwRR.", ".RRRRRRRRRRR.."),
    "pewter_plate": ("....ffffff....", "..ffFFFFFFff..", ".fFFSSSSSSFFf.", ".fFSssssssSFf.", "fFSssssssssSFs", "fFSssssssssSFs", "fFSssssssssSFs",
                     ".fFSssssssSFs.", ".fFFSSSSSSFFs.", "..ssFFFFFFss..", "....ssssss...."),
    "pewter_cup": ("..............", "...ffffffFF...", "..fSSSSSSSSF..", "..ffffffffFF..", "...fsssSSSd...", "...fsssSSSd...", "...fsssSSSd...",
                   "...fssSSSSd...", "...fssSSSSd...", "..fssSSSSSSd..", "..dddddddddd.."),
    "clay_jug": ("....ccccC.....", "...cCCCCCC....", "....cccC.CC...", "....cccC..C...", "...ccccCC.C...", "..cpcccccCC...", ".cppcccccCC...",
                 ".cpccccccCC...", ".cccccccCCC...", "..ccccccCC....", "...CCCCCC....."),
    "wooden_bowl": ("..............", "..............", "..............", "..nnnnnnnnnn..", ".nNNNNNNNNNNn.", ".nnNNNNNNNNnn.", ".Nnnnnnnnnnn..".replace("..", "N.", 1)[:14],
                    "..NnnnnnnnNN..", "...NNnnnNNN...", "....KKKKKK...."),
    "any_fish": ("..............", "..............", "......SS......", "...sssssSS..S.", "..ssfffssSSSS.", ".sskffsssSSSS.", ".sssfssssSSS..",
                 "..ssssssSS.SS.", "....sSSS....S.", ".............."),
    "chopped_carrots": ("..............", "..............", "....oo...oo...", "...oOoo.oOoo..", "...oooo.oooo..", ".oo.oo...oo...", "oOoo..oo......",
                        "oooo.oOoo.oo..", ".oo..oooooOoo.", "...oo.oo.oooo.", "..oOoo....oo..", "..oooo........"),
    "cut_mushrooms": ("..............", "...PPP........", "..PpppP..PPP..", ".PppeppPPpppP.", "...ee...ppepp.", "...ee.....ee..", "..PPP.....ee..",
                      ".PpppP..PPP...", "PppeppPPpppP..", "..ee...ppepp..", "..ee.....ee...", ".........ee..."),
    "crushed_nuts": ("..............", "..............", "......yn......", "....nynyn.....", "...ynnynyn....", "..nynynnyny...", "nnnnnnnnnnnnnn",
                     "NnnnnnnnnnnnnN", ".NnnnnnnnnnnN.", "..NNnnnnnnNN..", "....KKKKKK...."),
    "fish_fillet": ("..............", ".........pp...", "......pppppp..", "....pppeppPP..", "..ppepppeppPP.", ".pppppeppppPP.", ".peppppppePPS.",
                    ".pppepppPPSS..", "..PPPPPPSSS...", "...SSSSSS.....", ".............."),
    "herb_salad": ("..............", "....l..g......", "..lgloggl.o...", ".glooglnglgl..", ".lggllgooglg..", "nnnnnnnnnnnnnn", "NnnnnnnnnnnnnN",
                   ".NnnnnnnnnnnN.", "..NNnnnnnnNN..", "....KKKKKK...."),
    "fish_platter": ("..............", "......l.......", "...pppplg.....", ".ppepppppgPP..", ".pepppepppPpP.", "fFPPPPPPPPFeFf", "fFFFFFFFFFFFFf",
                     ".sSSSSSSSSSSs.", "...dddddddd..."),
    "hunters_board": ("..............", "..oo....pp....", ".oOoo.pppepP..", ".oooopepppPPn.", "..oo.PPPPP.yny", ".l.gl.....nyny", "nnnnnnnnnnnnnn",
                      "nNnnnNnnnnNnnn", "NNNNNNNNNNNNNN", ".KKKKKKKKKKKK."),
    "stew_makings": ("......ss......", "....ss..ss....", "...s......s...", "..s.lgPPo..s..", ".sggpPpoOopls.", "dddddddddddddd", ".dSdddddddddd.",
                     ".dSdddddddddd.", ".dSdddddddddd.", "..ddddddddddd.", "...dddddddd...", "...k......k..."),
}
for name, (a, b) in {"book_red": "rR", "book_green": "gG", "book_blue": "bB", "book_brown": "nN"}.items():
    PICS[name] = tuple(row.replace("a", a).replace("b", b) if name != "book_blue" else
                       row.replace("b", "#").replace("a", "b").replace("#", "B") for row in BOOK)


def main():
    for name, rows in PICS.items():
        im = Image.new("RGBA", (16, 16))
        top = 1 + (14 - len(rows)) // 2
        for y, row in enumerate(rows):
            for x, ch in enumerate(row[:14]):
                if INK.get(ch):
                    im.putpixel((x + 1, y + top), INK[ch])
        outlined(im).save(os.path.join(HERE, "assets/art/items", name + ".png"))
    print(len(PICS), "icons")


if __name__ == "__main__":
    main()
