#!/usr/bin/env python3
"""The smallest animals of the wild (game/world/land_life.gd), drawn px by px: assets/art/critters/small_life.png, cells of 16 x 12, a row each: spiderling, beetle,
crab, rat, toad, moth (grey: it is tinted), bat. They look to the right; the ground is the lowest row.  python3 tools/make_small_life.py"""
import os
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets/art/critters/small_life.png")
INK = {".": None, "k": (22, 18, 18), "d": (44, 36, 32), "b": (78, 62, 50), "m": (112, 88, 68), "l": (150, 122, 94), "h": (190, 164, 130), "p": (176, 120, 110), "P": (140, 88, 84), "e": (240, 226, 190),
       "s": (0, 0, 0, 80), "n": (28, 34, 46), "N": (62, 82, 100), "G": (150, 176, 190), "r": (112, 52, 40), "R": (160, 80, 56), "o": (206, 124, 84), "O": (232, 170, 124),
       "t": (64, 62, 36), "T": (98, 94, 50), "u": (136, 130, 70), "U": (176, 166, 96), "y": (236, 196, 84), "w": (210, 210, 210), "W": (255, 255, 255), "g": (130, 130, 130), "v": (34, 30, 42), "V": (62, 54, 74)}
ART = {
    0: [["......", "k.kk.k", ".kddk.", "kkbdkk", "..ss.."], [".k..k.", "..kkk.", "kkddkk", ".kbdk.", "k.ss.k"]],  # spiderling
    1: [[".nNn.", "nGNnk", "kNnnn", "k.k.k", ".sss."], [".nNn.", "nGNnk", "kNnnn", ".k.k.", ".sss."]],  # beetle
    2: [["oR......Ro", "RrR.kk.RrR", ".rRRRRRRr.", "..RoOOoR..", "r.rRRRRr.r", ".r.ssss.r."], ["Ro......oR", "RrR.kk.RrR", ".rRRRRRRr.", "..RoOOoR..", ".rrRRRRrr.", "r..ssss..r"]],  # crab
    3: [["..........pp..", "....mmmm.bpb..", "..bmmllmmmmmb.", "P.bmmmmmmmbkmp", ".PdbbmmbbbbbhP", "...d.b..d.b...", "..ssssssssss.."],
        ["..........pp..", "....mmmm.bpb..", "P.bmmllmmmmmb.", ".Pbmmmmmmmbkmp", "..dbbmmbbbbbhP", "..d...b..d..b.", "..ssssssssss.."],
        ["..........pp..", "...mmmmm.bpb..", "..bmllmmmmmmb.", "..bmmmmmmmbkmp", "PPdbbmmbbbbbhP", "....bd...bd...", "..ssssssssss.."]],  # rat
    4: [["......ty.", "..TTTuUk.", ".TuuUuuUT", "tTuTuuuUt", "tTTtTuuet", ".tt.t.tt.", "..sssss.."], ["......ty.", "...TTuUk.", "..TuuuuUT", ".TTuuuUet", "tT.tuuTt.", "t....t.t.", "........."]],  # toad; in a hop
    5: [["W...W", "wW.Ww", ".wgw.", ".wgw.", "..g.."], ["..W..", ".Ww..", ".wg..", ".wg..", "..g.."], [".....", "WW.WW", "wwgww", "..g..", "..g.."]],  # moth
    6: [["v..........v", "vVv......vVv", ".vVVv..vVVv.", "..vVVvvVVv..", "....vVVv....", ".....vv....."], ["............", "....v..v....", "vvVVVvvVVVvv", "v.vVVVVVVv.v", "....vVVv....", ".....vv....."],
        ["............", "....v..v....", "...VvVVvV...", "..vVVVVVVv..", ".vVv.vv.vVv.", ".v........v."]],  # bat
}
im = Image.new("RGBA", (16 * 3, 12 * len(ART)))
for row, frames in ART.items():
    for f, lines in enumerate(frames):
        w, h = max(map(len, lines)), len(lines)
        for y, line in enumerate(lines):
            for x, c in enumerate(line):
                q = INK[c]
                if q:
                    im.putpixel((f * 16 + (16 - w) // 2 + x, row * 12 + 12 - h + y), q if len(q) == 4 else q + (255,))
im.save(OUT)
im.resize((im.width * 12, im.height * 12), 0).save("/tmp/small.png")
