#!/usr/bin/env python3
"""The beasts to ride as painted layers on a skeleton (docs/mounts.md "Beasts"): assets/art/mounts/beasts/<id>.png (all layers of all five sides, FINE px to
one of the world) and data/mounts/beasts/<id>.json (the joints, and a little net over every layer that says which bones pull at it).
Each beast is one painted sheet (source/<id>.png, OpenArt): front, three-quarter, side, three-quarter from behind, behind. BEASTS says where its joints are in
the painting. Body with neck, head and tail is one layer; every leg is one of its own, those that can't be seen are painted after the one before them.
The moves: game/mounts/beast_gait.gd. The drawing: game/mounts/beast_rig.gd.
  python3 tools/make_beasts.py [id ...]      then import
"""
import json
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image
from scipy.ndimage import binary_dilation, binary_erosion, binary_opening, distance_transform_edt, find_objects, gaussian_filter, label

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets/art/mounts/beasts/source"
ART = ROOT / "assets/art/mounts/beasts"
DATA = ROOT / "data/mounts/beasts"
FINE = 4
NET = 9  # px (fine) from knot to knot
VIEWS = ["south", "south_east", "east", "north_east", "north"]
LEGS = ["fn", "ff", "hn", "hf"]  # front and hind, the near one (its right) and the far one
# the order they are drawn in, far to near ("body": all but the legs)
ORDER = {"south": ["hn", "hf", "body", "fn", "ff"], "south_east": ["hf", "hn", "ff", "body", "fn"], "east": ["hf", "ff", "body", "hn", "fn"],
         "north_east": ["ff", "fn", "hf", "body", "hn"], "north": ["fn", "ff", "body", "hn", "hf"]}
OVER = {"south": ["fn", "ff"], "south_east": ["fn", "ff", "hn"], "east": ["fn", "hn"], "north_east": ["hn", "hf", "fn"], "north": ["hn", "hf"]}  # whose thigh is seen on the body
BONES = {"pelvis": 0, "chest": 1, "neck": 2, "head": 3, "tail": 4, "tip": 5, "fn": 6, "ff": 9, "hn": 12, "hf": 15}


def L(*p):  # a leg: hip, knee, ankle, toe
    return [(p[i], p[i + 1]) for i in range(0, 8, 2)]


# px: of the painting for one of the world. wf, wh: half as thick as front and hind leg at hip, knee, ankle, toe. For each side: its legs (or [which one it is
# painted after, dx, dy]), `cut`: down to where the body goes (`cuts`: for one leg), `at`: the ground under its middle, `seat`: where he sits, neck, poll, tail
# (root, tip), `head`: what stands before the rider
BEASTS = {
    "stag": dict(px=17.8, wf=(46, 24, 22, 26), wh=(60, 30, 22, 28), tail=26, views=dict(
        south=dict(fn=L(165, 690, 175, 860, 172, 985, 172, 1035), ff=L(265, 690, 258, 860, 262, 985, 258, 1035), hn=["fn", -16, -30], hf=["ff", 16, -30], cut=770, at=(215, 1015), neck=(215, 620), poll=(215, 450),
                   head=[(30, 170), (400, 170), (400, 420), (280, 470), (285, 600), (262, 690), (170, 690), (145, 600), (150, 470), (30, 420)]),
        south_east=dict(fn=L(605, 690, 602, 850, 605, 985, 610, 1040), ff=L(690, 700, 683, 860, 682, 980, 692, 1030), hn=L(455, 650, 440, 830, 436, 960, 436, 1000), hf=L(540, 690, 528, 835, 545, 950, 552, 1000), cut=765,
                        at=(572, 1015), seat=(545, 580), neck=(680, 610), poll=(700, 440), head=[(480, 170), (830, 170), (830, 620), (740, 760), (690, 720), (640, 650), (595, 560), (640, 480), (600, 420), (480, 330)]),
        east=dict(fn=L(1265, 690, 1262, 850, 1265, 980, 1285, 1025), ff=L(1220, 720, 1217, 860, 1212, 970, 1222, 1000), hn=L(960, 640, 920, 840, 940, 970, 965, 1025), hf=L(905, 680, 865, 830, 860, 970, 870, 1015), cut=752,
                  at=(1090, 1012), seat=(1140, 580), neck=(1290, 600), poll=(1370, 440), tail=((885, 600), (872, 765)),
                  head=[(1150, 170), (1510, 170), (1510, 600), (1350, 760), (1300, 700), (1235, 600), (1235, 520), (1300, 420), (1150, 330)]),
        north_east=dict(hn=L(1660, 690, 1640, 870, 1632, 985, 1642, 1040), hf=L(1570, 680, 1553, 850, 1545, 975, 1545, 1025), fn=L(1770, 720, 1760, 860, 1762, 970, 1768, 995), ff=L(1690, 760, 1687, 870, 1685, 960, 1688, 985),
                        cut=770, at=(1660, 1010), seat=(1700, 575), neck=(1755, 560), poll=(1750, 440), tail=((1605, 610), (1595, 785))),
        north=dict(hn=L(2175, 690, 2165, 860, 2175, 985, 2178, 1040), hf=L(2060, 690, 2070, 860, 2060, 985, 2058, 1040), fn=["hn", 14, -30], ff=["hf", -14, -30], cut=780, at=(2118, 1018), neck=(2118, 540), poll=(2118, 440),
                   tail=((2118, 640), (2118, 825))))),
    "pig": dict(px=20.0, wf=(36, 32, 32, 36), wh=(48, 36, 34, 38), tail=40, views=dict(
        south=dict(fn=L(150, 680, 152, 710, 155, 750, 155, 780), ff=L(290, 680, 290, 710, 285, 750, 287, 780), hn=["fn", -12, -36], hf=["ff", 12, -36], cut=706, at=(221, 760), neck=(221, 600), poll=(221, 560),
                   head=[(40, 440), (400, 440), (400, 590), (330, 660), (110, 660), (40, 590)]),
        south_east=dict(fn=L(620, 680, 618, 720, 618, 760, 620, 795), ff=L(715, 670, 715, 700, 716, 745, 722, 775), hn=L(500, 640, 498, 690, 505, 720, 510, 740), hf=["hn", 85, 0], cut=708, cuts=dict(hn=668, ff=690), at=(610, 768),
                        seat=(600, 480), neck=(690, 550), poll=(740, 560), head=[(640, 470), (880, 440), (880, 690), (600, 690), (560, 590), (600, 490)]),
        east=dict(fn=L(1230, 650, 1228, 700, 1225, 745, 1235, 775), ff=["fn", 30, -26], hn=L(1020, 640, 1005, 700, 1005, 745, 1015, 775), hf=["hn", 28, -28], cut=706, at=(1130, 763), seat=(1140, 492), neck=(1250, 540), poll=(1300, 550),
                  tail=((950, 565), (930, 510)), head=[(1215, 430), (1440, 430), (1440, 690), (1330, 690), (1215, 600)]),
        north_east=dict(hn=L(1660, 680, 1655, 710, 1660, 750, 1668, 790), hf=L(1550, 660, 1550, 700, 1552, 735, 1553, 760), fn=L(1765, 650, 1765, 690, 1768, 715, 1770, 738), ff=["fn", -80, 2], cut=706, cuts=dict(fn=684), at=(1660, 763),
                        seat=(1690, 488), neck=(1770, 520), poll=(1790, 480), tail=((1575, 625), (1535, 570))),
        north=dict(hn=L(2155, 690, 2160, 720, 2165, 755, 2160, 790), hf=L(2025, 690, 2022, 720, 2022, 755, 2022, 790), fn=["hn", -26, -44], ff=["hf", 26, -44], cut=718, at=(2091, 768), neck=(2091, 490), poll=(2091, 440),
                   tail=((2110, 625), (2080, 565))))),
    "lizard": dict(px=17.0, wf=(40, 38, 36, 44), wh=(46, 38, 34, 46), tail=70, views=dict(
        south=dict(fn=L(75, 590, 68, 650, 70, 710, 68, 745), ff=L(240, 590, 248, 650, 248, 710, 248, 745), hn=["fn", -6, -44], hf=["ff", 6, -44], cut=652, at=(157, 725), neck=(157, 580), poll=(157, 540),
                   head=[(95, 485), (220, 485), (228, 610), (90, 610)]),
        south_east=dict(fn=L(480, 590, 475, 650, 480, 720, 490, 765), ff=L(635, 590, 630, 650, 635, 705, 655, 750), hn=L(405, 580, 395, 640, 390, 680, 390, 715), hf=["hn", 165, -20], cut=655, cuts=dict(hn=625), at=(522, 730),
                        seat=(525, 530), neck=(590, 550), poll=(660, 545), tail=((430, 555), (320, 575)), head=[(560, 470), (760, 470), (760, 650), (560, 650), (545, 540)]),
        east=dict(fn=L(1290, 570, 1285, 640, 1310, 710, 1325, 755), ff=L(1360, 600, 1355, 650, 1370, 695, 1395, 725), hn=L(1080, 580, 1065, 655, 1030, 695, 1040, 742), hf=["hn", 88, -34], cut=658, at=(1205, 742), seat=(1230, 550),
                  neck=(1350, 550), poll=(1430, 540), tail=((1020, 580), (720, 642)), head=[(1310, 470), (1560, 470), (1560, 650), (1400, 650), (1310, 560)]),
        north_east=dict(hn=L(1830, 600, 1835, 660, 1810, 700, 1825, 750), hf=["hn", -122, -34], fn=L(1925, 590, 1925, 630, 1925, 670, 1940, 692), ff=["fn", -60, 5], cut=658, cuts=dict(fn=612), at=(1795, 716), seat=(1850, 520),
                        neck=(1900, 500), poll=(1930, 480), tail=((1760, 600), (1490, 772))),
        north=dict(hn=L(2230, 590, 2245, 650, 2235, 690, 2250, 715), hf=L(2070, 590, 2060, 650, 2065, 690, 2050, 715), fn=["hn", -14, -40], ff=["hf", 14, -40], cut=645, at=(2152, 700), neck=(2152, 490), poll=(2152, 465),
                   tail=((2152, 610), (2152, 810))))),
    "wolf": dict(px=21.0, wf=(52, 36, 38, 46), wh=(60, 34, 34, 46), tail=60, views=dict(
        south=dict(fn=L(110, 660, 108, 760, 102, 880, 102, 930), ff=L(232, 660, 230, 760, 235, 880, 235, 930), hn=["fn", -12, -46], hf=["ff", 12, -46], cut=715, at=(168, 912), neck=(168, 580), poll=(168, 400), tail=((168, 720), (168, 840)),
                   head=[(50, 260), (280, 260), (305, 560), (230, 670), (105, 670), (30, 560)]),
        south_east=dict(fn=L(565, 680, 570, 770, 570, 880, 580, 935), ff=L(680, 660, 680, 760, 685, 870, 700, 925), hn=L(405, 680, 395, 790, 390, 870, 395, 900), hf=L(510, 700, 505, 780, 515, 860, 520, 890), cut=720, at=(548, 912),
                        seat=(515, 480), neck=(640, 520), poll=(690, 400), tail=((440, 700), (435, 835)), head=[(555, 260), (810, 260), (810, 520), (740, 650), (640, 630), (555, 520), (560, 380)]),
        east=dict(fn=L(1290, 640, 1270, 760, 1265, 870, 1290, 930), ff=L(1350, 660, 1320, 770, 1320, 860, 1345, 905), hn=L(950, 620, 905, 790, 905, 880, 930, 930), hf=L(1020, 640, 960, 770, 975, 860, 1000, 905), cut=715, at=(1140, 918),
                  seat=(1140, 490), neck=(1290, 490), poll=(1400, 390), tail=((880, 600), (815, 855)), head=[(1235, 260), (1560, 260), (1560, 480), (1430, 600), (1330, 600), (1245, 480)]),
        north_east=dict(hn=L(1720, 680, 1690, 800, 1700, 890, 1710, 935), hf=L(1590, 740, 1580, 840, 1582, 890, 1585, 935), fn=L(1855, 680, 1850, 790, 1855, 860, 1865, 895), ff=L(1775, 690, 1765, 800, 1770, 860, 1775, 895), cut=715,
                        at=(1733, 914), seat=(1770, 465), neck=(1810, 450), poll=(1850, 370), tail=((1640, 640), (1575, 860))),
        north=dict(hn=L(2225, 680, 2225, 790, 2225, 880, 2225, 935), hf=L(2065, 680, 2065, 790, 2065, 880, 2060, 935), fn=["hn", -10, -44], ff=["hf", 10, -44], cut=700, at=(2141, 912), neck=(2141, 460), poll=(2141, 360),
                   tail=((2141, 640), (2141, 895))))),
    "ram": dict(px=19.5, wf=(34, 26, 24, 30), wh=(36, 28, 24, 30), tail=34, views=dict(
        south=dict(fn=L(140, 690, 138, 780, 135, 860, 137, 905), ff=L(250, 690, 250, 780, 248, 860, 250, 905), hn=["fn", -8, -38], hf=["ff", 8, -38], cut=745, at=(194, 885), neck=(194, 580), poll=(194, 450),
                   head=[(50, 350), (340, 350), (340, 520), (285, 650), (105, 650), (50, 520)]),
        south_east=dict(fn=L(578, 700, 578, 790, 575, 870, 585, 915), ff=L(655, 690, 652, 780, 655, 860, 668, 905), hn=L(455, 680, 453, 770, 455, 840, 458, 875), hf=L(530, 690, 532, 780, 535, 840, 540, 868), cut=748, cuts=dict(hn=718),
                        at=(563, 888), seat=(540, 528), neck=(650, 580), poll=(680, 460), head=[(555, 350), (790, 350), (790, 600), (700, 660), (600, 630), (555, 540)]),
        east=dict(fn=L(1215, 690, 1208, 780, 1208, 860, 1222, 905), ff=L(1255, 690, 1245, 780, 1245, 850, 1262, 885), hn=L(930, 690, 890, 790, 895, 870, 910, 905), hf=L(975, 690, 955, 780, 960, 850, 980, 890), cut=748, at=(1090, 893),
                  seat=(1115, 528), neck=(1270, 570), poll=(1330, 450), tail=((890, 560), (865, 615)), head=[(1205, 350), (1460, 350), (1460, 620), (1340, 690), (1215, 610), (1205, 480)]),
        north_east=dict(hn=L(1650, 700, 1645, 790, 1645, 870, 1655, 915), hf=L(1555, 700, 1545, 790, 1545, 870, 1550, 910), fn=L(1790, 690, 1785, 770, 1790, 840, 1798, 875), ff=L(1712, 700, 1708, 780, 1710, 840, 1715, 872), cut=750,
                        at=(1680, 891), seat=(1710, 530), neck=(1790, 500), poll=(1790, 430), tail=((1595, 580), (1580, 655))),
        north=dict(hn=L(2168, 690, 2168, 780, 2172, 860, 2172, 910), hf=L(2055, 690, 2055, 780, 2053, 860, 2050, 910), fn=["hn", 8, -36], ff=["hf", -8, -36], cut=745, at=(2112, 888), neck=(2112, 490), poll=(2112, 420),
                   tail=((2112, 590), (2112, 655))))),
    "boar": dict(px=20.0, wf=(52, 40, 32, 34), wh=(56, 40, 30, 34), tail=26, views=dict(
        south=dict(fn=L(92, 690, 92, 770, 92, 840, 90, 885), ff=L(244, 690, 244, 770, 244, 840, 246, 885), hn=["fn", -6, -42], hf=["ff", 6, -42], cut=740, at=(168, 864), neck=(168, 640), poll=(168, 580),
                   head=[(95, 330), (240, 330), (305, 480), (295, 700), (168, 775), (45, 700), (30, 480)]),
        south_east=dict(fn=L(495, 700, 495, 780, 495, 840, 500, 890), ff=L(630, 700, 628, 770, 622, 840, 632, 880), hn=L(395, 640, 393, 760, 392, 810, 397, 845), hf=["hn", 112, 0], cut=738, cuts=dict(hn=705), at=(510, 863),
                        seat=(455, 470), neck=(590, 570), poll=(660, 590), head=[(520, 360), (790, 360), (790, 770), (600, 770), (510, 640), (480, 520)]),
        east=dict(fn=L(1180, 660, 1175, 760, 1180, 840, 1200, 885), ff=L(1240, 660, 1235, 760, 1230, 830, 1248, 865), hn=L(900, 660, 870, 760, 865, 840, 880, 880), hf=L(960, 680, 930, 780, 930, 830, 950, 860), cut=728, at=(1055, 873),
                  seat=(1095, 478), neck=(1260, 560), poll=(1360, 580), tail=((850, 530), (820, 745)), head=[(1170, 360), (1515, 360), (1515, 740), (1300, 710), (1210, 600), (1165, 480)]),
        north_east=dict(hn=L(1690, 680, 1680, 780, 1690, 850, 1700, 890), hf=L(1600, 680, 1595, 780, 1595, 840, 1600, 875), fn=L(1850, 660, 1845, 750, 1848, 810, 1860, 840), ff=L(1760, 700, 1755, 760, 1753, 800, 1760, 825), cut=730,
                        at=(1728, 856), seat=(1720, 470), neck=(1840, 510), poll=(1880, 540), tail=((1625, 560), (1580, 780))),
        north=dict(hn=L(2210, 680, 2208, 780, 2212, 850, 2212, 890), hf=L(2062, 680, 2065, 780, 2057, 850, 2055, 890), fn=["hn", -4, -44], ff=["hf", 4, -44], cut=735, at=(2136, 868), neck=(2136, 460), poll=(2136, 420),
                   tail=((2136, 560), (2136, 815))))),
    "goat": dict(px=20.5, wf=(44, 32, 30, 34), wh=(48, 34, 30, 34), tail=34, views=dict(
        south=dict(fn=L(140, 730, 142, 840, 140, 930, 140, 965), ff=L(258, 730, 255, 840, 258, 930, 257, 965), hn=["fn", -6, -34], hf=["ff", 6, -34], cut=780, at=(199, 950), neck=(199, 640), poll=(199, 420),
                   head=[(30, 220), (370, 220), (370, 420), (265, 480), (280, 600), (235, 730), (160, 730), (120, 600), (135, 480), (30, 420)]),
        south_east=dict(fn=L(592, 740, 597, 850, 598, 930, 602, 970), ff=L(680, 740, 677, 850, 678, 930, 685, 965), hn=L(435, 720, 432, 840, 432, 910, 433, 940), hf=L(545, 740, 540, 840, 545, 900, 550, 930), cut=775, cuts=dict(hn=752),
                        at=(568, 948), seat=(545, 545), neck=(660, 590), poll=(710, 420), head=[(450, 220), (820, 220), (820, 700), (700, 700), (600, 570), (640, 400), (450, 360)]),
        east=dict(fn=L(1245, 720, 1235, 830, 1228, 930, 1240, 965), ff=L(1275, 720, 1265, 830, 1262, 920, 1275, 950), hn=L(920, 700, 880, 830, 880, 920, 893, 960), hf=L(985, 720, 955, 830, 960, 910, 980, 940), cut=765, at=(1085, 952),
                  seat=(1130, 532), neck=(1270, 560), poll=(1360, 410), tail=((900, 585), (840, 575)), head=[(1080, 220), (1490, 220), (1490, 700), (1380, 710), (1300, 670), (1225, 570), (1290, 380), (1080, 360)]),
        north_east=dict(hn=L(1670, 720, 1662, 840, 1665, 920, 1678, 975), hf=L(1560, 720, 1548, 840, 1543, 920, 1545, 970), fn=L(1800, 720, 1800, 830, 1805, 900, 1815, 930), ff=L(1725, 740, 1720, 830, 1712, 890, 1718, 925), cut=770,
                        at=(1690, 948), seat=(1720, 530), neck=(1810, 520), poll=(1840, 400), tail=((1595, 600), (1560, 675))),
        north=dict(hn=L(2172, 720, 2172, 840, 2173, 920, 2174, 970), hf=L(2048, 720, 2048, 840, 2050, 920, 2048, 970), fn=["hn", -4, -36], ff=["hf", 4, -36], cut=775, at=(2112, 950), neck=(2112, 480), poll=(2112, 390),
                   tail=((2112, 610), (2112, 685))))),
    "bear": dict(px=17.0, wf=(56, 46, 44, 50), wh=(62, 50, 44, 50), tail=10, views=dict(
        south=dict(fn=L(112, 660, 110, 720, 110, 780, 112, 815), ff=L(250, 660, 250, 720, 252, 780, 252, 815), hn=["fn", -4, -36], hf=["ff", 4, -36], cut=684, at=(182, 795), neck=(182, 580), poll=(182, 520),
                   head=[(80, 420), (285, 420), (295, 640), (240, 700), (130, 700), (70, 640)]),
        south_east=dict(fn=L(550, 650, 555, 720, 560, 790, 575, 825), ff=L(690, 650, 690, 720, 690, 780, 700, 810), hn=L(440, 620, 440, 700, 437, 740, 445, 765), hf=["hn", 122, -8], cut=686, cuts=dict(hn=650), at=(535, 792), seat=(575, 450),
                        neck=(630, 540), poll=(700, 530), head=[(600, 390), (800, 390), (800, 660), (640, 700), (560, 600), (560, 480)]),
        east=dict(fn=L(1190, 640, 1190, 720, 1190, 780, 1215, 815), ff=L(1270, 650, 1260, 710, 1255, 760, 1275, 780), hn=L(915, 640, 900, 720, 890, 780, 910, 810), hf=L(1010, 660, 995, 720, 985, 750, 1005, 770), cut=672, at=(1085, 794),
                  seat=(1135, 455), neck=(1270, 530), poll=(1360, 530), head=[(1235, 380), (1500, 380), (1500, 640), (1310, 650), (1230, 540)]),
        north_east=dict(hn=L(1705, 660, 1700, 740, 1695, 790, 1705, 825), hf=L(1565, 650, 1565, 730, 1560, 780, 1565, 808), fn=L(1810, 620, 1808, 680, 1805, 710, 1812, 735), ff=["fn", -85, 8], cut=692, cuts=dict(fn=655), at=(1690, 790),
                        seat=(1715, 440), neck=(1800, 460), poll=(1830, 430)),
        north=dict(hn=L(2190, 670, 2190, 740, 2190, 790, 2190, 820), hf=L(2040, 670, 2040, 740, 2040, 790, 2040, 820), fn=["hn", -8, -36], ff=["hf", 8, -36], cut=704, at=(2115, 795), neck=(2115, 430), poll=(2115, 390)))),
    "hedgehog": dict(px=20.0, wf=(48, 42, 40, 46), wh=(48, 42, 40, 46), tail=10, views=dict(
        south=dict(fn=L(105, 700, 103, 760, 103, 800, 105, 830), ff=L(290, 700, 290, 760, 288, 800, 288, 830), hn=["fn", 6, -42], hf=["ff", -6, -42], cut=750, at=(197, 810), neck=(197, 650), poll=(197, 620),
                   head=[(20, 440), (380, 440), (380, 700), (300, 750), (100, 750), (20, 700)]),
        south_east=dict(fn=L(580, 700, 580, 760, 580, 800, 590, 830), ff=L(715, 690, 718, 745, 722, 775, 735, 800), hn=L(465, 690, 465, 730, 462, 760, 463, 780), hf=["hn", 125, 0], cut=738, cuts=dict(hn=712), at=(563, 804), seat=(600, 450),
                        neck=(670, 590), poll=(730, 620), head=[(620, 430), (825, 430), (825, 750), (640, 750), (570, 600), (590, 480)]),
        east=dict(fn=L(1215, 690, 1210, 750, 1205, 795, 1225, 825), ff=["fn", 45, -26], hn=L(950, 700, 935, 760, 935, 800, 950, 825), hf=["hn", 65, -38], cut=736, at=(1085, 812), seat=(1110, 460), neck=(1260, 580), poll=(1350, 620),
                  head=[(1205, 390), (1480, 390), (1480, 730), (1320, 730), (1205, 600)]),
        north_east=dict(hn=L(1722, 730, 1722, 780, 1715, 810, 1725, 835), hf=L(1562, 730, 1565, 780, 1560, 800, 1565, 825), fn=L(1822, 650, 1822, 710, 1818, 740, 1825, 760), ff=["fn", -90, 8], cut=768, cuts=dict(fn=698), at=(1690, 804),
                        seat=(1690, 445), neck=(1800, 500), poll=(1840, 500)),
        north=dict(hn=L(2200, 730, 2200, 780, 2200, 805, 2202, 835), hf=L(2010, 730, 2010, 780, 2005, 805, 2005, 835), fn=["hn", -8, -40], ff=["hf", 8, -40], cut=760, at=(2105, 810), neck=(2105, 450), poll=(2105, 420)))),
    "frog": dict(px=16.5, wf=(1, 1, 1, 1), wh=(1, 1, 1, 1), tail=10, views=dict(
        south=dict(cut=2000, at=(217, 778), neck=(217, 600), poll=(217, 470), head=[(80, 370), (360, 370), (360, 540), (300, 600), (130, 600), (70, 540)]),
        south_east=dict(cut=2000, at=(650, 778), seat=(560, 490), neck=(690, 570), poll=(720, 460), head=[(640, 370), (880, 370), (880, 560), (760, 620), (640, 560), (610, 480)]),
        east=dict(cut=2000, at=(1125, 776), seat=(1110, 490), neck=(1220, 540), poll=(1290, 460), head=[(1190, 370), (1400, 370), (1400, 600), (1260, 600), (1190, 520)]),
        north_east=dict(cut=2000, at=(1645, 778), seat=(1640, 480), neck=(1740, 480), poll=(1750, 430)),
        north=dict(cut=2000, at=(2085, 778), neck=(2085, 480), poll=(2085, 430)))),
    "frog_leap": dict(px=16.5, wf=(1, 1, 1, 1), wh=(1, 1, 1, 1), tail=85, views=dict(  # in the air: `tail` is its hind legs
        south=dict(cut=2000, at=(190, 770), neck=(190, 590), poll=(190, 470), head=[(30, 370), (340, 370), (340, 530), (280, 600), (110, 600), (30, 530)]),
        south_east=dict(cut=2000, at=(750, 762), seat=(660, 474), neck=(760, 560), poll=(790, 460), tail=((500, 620), (400, 730)), head=[(700, 370), (890, 370), (890, 560), (780, 620), (700, 560), (680, 480)]),
        east=dict(cut=2000, at=(1305, 768), seat=(1290, 482), neck=(1370, 540), poll=(1450, 460), tail=((1050, 610), (840, 760)), head=[(1345, 370), (1540, 370), (1540, 580), (1420, 600), (1345, 520)]),
        north_east=dict(cut=2000, at=(1785, 766), seat=(1780, 468), neck=(1850, 480), poll=(1860, 430)),
        north=dict(cut=2000, at=(2137, 762), neck=(2137, 480), poll=(2137, 430)))),
}


GRIFFIN = dict(px=17.0, rich=1.1, wf=(66, 44, 34, 62), wh=(54, 30, 28, 44), tail=34, views=dict(
    south=dict(fn=L(115, 640, 112, 770, 115, 880, 105, 935), ff=L(232, 640, 230, 770, 232, 880, 240, 935), hn=["fn", -6, -40], hf=["ff", 6, -40], cut=705, at=(174, 915), neck=(174, 540), poll=(174, 350),
               head=[(60, 250), (290, 250), (290, 480), (240, 620), (110, 620), (60, 480)]),
    south_east=dict(fn=L(560, 660, 560, 770, 560, 880, 565, 940), ff=L(655, 660, 650, 770, 655, 880, 690, 930), hn=L(425, 620, 405, 760, 412, 860, 410, 905), hf=L(490, 680, 488, 790, 492, 870, 510, 895), cut=715, at=(540, 915),
                    seat=(505, 405), neck=(640, 520), poll=(670, 340), tail=((395, 600), (345, 850)), head=[(560, 250), (770, 250), (770, 560), (660, 660), (560, 560), (535, 460), (555, 400)]),
    east=dict(fn=L(1320, 640, 1325, 770, 1325, 880, 1355, 932), ff=["fn", 26, -22], hn=L(980, 620, 890, 790, 900, 895, 945, 935), hf=L(1050, 640, 965, 800, 1000, 880, 1040, 915), cut=735, at=(1130, 925), seat=(1190, 418),
              neck=(1320, 520), poll=(1390, 330), tail=((930, 540), (785, 880)), head=[(1240, 250), (1520, 250), (1520, 600), (1400, 700), (1300, 640), (1250, 500), (1262, 400)]),
    north_east=dict(hn=L(1740, 640, 1680, 810, 1700, 890, 1725, 935), hf=L(1610, 640, 1600, 800, 1595, 890, 1600, 935), fn=L(1840, 700, 1835, 800, 1840, 870, 1865, 900), ff=L(1755, 760, 1745, 820, 1745, 870, 1760, 895), cut=735,
                    at=(1700, 915), seat=(1735, 400), neck=(1800, 450), poll=(1820, 330), tail=((1640, 520), (1555, 870))),
    north=dict(hn=L(2195, 640, 2210, 800, 2205, 890, 2215, 935), hf=L(2070, 640, 2060, 800, 2055, 890, 2045, 935), fn=["hn", -8, -36], ff=["hf", 8, -36], cut=735, at=(2134, 915), neck=(2134, 440), poll=(2134, 320),
               tail=((2134, 560), (2134, 890)))))
BEASTS["griffin"] = GRIFFIN  # on the ground, its wings folded
BEASTS["griffin_leap"] = GRIFFIN  # the same without wings: in the air GriffinRig gives it the painted ones (make_wing)


# eyes are too small to come through: put there a little larger than painted. Color, and where in each side
EYES = {
    "stag": ((24, 16, 12), dict(south=[(180, 465), (250, 465)], south_east=[(695, 455)], east=[(1408, 450)])),
    "pig": ((26, 16, 16), dict(south=[(162, 537), (280, 537)], south_east=[(702, 572), (793, 545)], east=[(1331, 542)])),
    "lizard": ((230, 170, 60), dict(south=[(127, 532), (190, 532)], south_east=[(661, 520)], east=[(1481, 516)])),
    "wolf": ((250, 176, 50), dict(south=[(137, 408), (197, 408)], south_east=[(711, 404), (762, 404)], east=[(1467, 381)])),
    "ram": ((214, 160, 70), dict(south=[(152, 462), (236, 462)], south_east=[(688, 468)], east=[(1370, 454)])),
    "boar": ((226, 120, 44), dict(south=[(123, 608), (212, 608)], south_east=[(650, 612)], east=[(1402, 605)])),
    "goat": ((40, 26, 14), dict(south=[(155, 432), (242, 432)], south_east=[(712, 432)], east=[(1390, 428)])),
    "bear": ((18, 12, 10), dict(south=[(157, 558), (211, 558)], south_east=[(716, 553)], east=[(1426, 545)])),
    "hedgehog": ((16, 12, 12), dict(south=[(152, 652), (240, 652)], south_east=[(714, 650)], east=[(1384, 636)])),
}
EYES["griffin"] = EYES["griffin_leap"] = ((250, 180, 44), dict(south=[(145, 314), (206, 314)], south_east=[(673, 314)], east=[(1427, 314)]))


def paper(name):
    """-> rgb, what isn't background, its patches"""
    a = np.asarray(Image.open(SRC / f"{name}.png").convert("RGB")).astype(float)
    H, W = a.shape[:2]
    yy, xx = np.mgrid[0:H, 0:W]
    X = np.stack([np.ones(H * W), xx.ravel() / W, yy.ravel() / H, (xx.ravel() / W) ** 2, (yy.ravel() / H) ** 2], 1)
    m = (np.abs(a - np.median(a[:20].reshape(-1, 3), 0)).max(2) < 14).ravel()
    idx = np.nonzero(m)[0][::50]
    bg = np.stack([(X @ np.linalg.lstsq(X[idx], a[..., c].ravel()[idx], rcond=None)[0]).reshape(H, W) for c in range(3)], 2)
    near = binary_opening(np.abs(a - bg).max(2) < 9, iterations=2)
    lab, _n = label(near)
    keep = np.bincount(lab.ravel()) > 260
    keep[0] = False
    fg = binary_opening(~keep[lab], iterations=1)
    lab, _n = label(fg)
    big = np.bincount(lab.ravel()) > 900
    big[0] = False
    return a, big[lab]


def bright(a, k, rich):
    a = 255 * (np.clip(a, 0, 255) / 255) ** k
    g = (a @ np.array([0.3, 0.59, 0.11]))[..., None]
    return np.clip(g + (a - g) * rich, 0, 255)


def lively(a, rich=1.34):
    """So much of a painting is lost on the way down: darker darks, richer colors, and the large shapes set off from each other."""
    a = a.astype(np.float32)
    a = a + (a - cv2.GaussianBlur(a, (0, 0), 26)) * 0.45
    t = np.clip(a, 0, 255) / 255
    t = t ** 0.86
    t = t * 0.62 + (t * t * (3 - 2 * t)) * 0.38
    return bright(t * 255.0, 1.0, rich)


def along(x, y, pts):
    """Of every px: how far from the line through pts, and how far along it (0..3)."""
    best, t_at = np.full(x.shape, 1e9), np.zeros(x.shape)
    for i in range(len(pts) - 1):
        a, b = np.array(pts[i], float), np.array(pts[i + 1], float)
        d = b - a
        t = ((x - a[0]) * d[0] + (y - a[1]) * d[1]) / max(d.dot(d), 1e-6)
        if i > 0:
            t = np.maximum(t, 0)
        if i < len(pts) - 2:
            t = np.minimum(t, 1)
        c = np.clip(t, -0.3, 1.6)
        q = np.hypot(x - a[0] - d[0] * c, y - a[1] - d[1] * c)
        m = q < best
        best[m] = q[m]
        t_at[m] = i + np.clip(t[m], 0, 1)
    return best, t_at


def inside(x, y, poly):
    """How deep in the polygon (px; negative: outside)."""
    q = cv2.pointPolygonTest
    c = np.array(poly, np.float32).reshape(-1, 1, 2)
    return np.array([q(c, (float(a), float(b)), True) for a, b in zip(np.ravel(x), np.ravel(y))]).reshape(np.shape(x))


def smooth(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Sheet:
    def __init__(self, wide=1024):
        self.wide, self.x, self.y, self.high, self.put = wide, 1, 1, 0, []

    def add(self, px):
        h, w = px.shape[:2]
        if self.x + w + 1 > self.wide:
            self.x, self.y, self.high = 1, self.y + self.high + 2, 0
        at = (self.x, self.y)
        self.put.append((px, at))
        self.x += w + 2
        self.high = max(self.high, h)
        return at

    def image(self):
        out = np.zeros((self.y + self.high + 1, self.wide, 4), np.uint8)
        for px, (x, y) in self.put:
            out[y:y + px.shape[0], x:x + px.shape[1]] = np.clip(px, 0, 255).astype(np.uint8)
        return Image.fromarray(out)


def layer(sheet, rgb, on, at, step, weights, mirror_front=None):
    """One layer: brought down to FINE, laid on the sheet, a net over it. `weights`(x, y of the painting) -> [(bone, share)] for each knot."""
    ys, xs = np.nonzero(on > 0.02)
    if len(ys) < 40:
        return None
    # the grid of its px starts so that `at` is on a line of it
    x0 = int(np.floor((xs.min() - at[0]) / step)) - 1
    y0 = int(np.floor((ys.min() - at[1]) / step)) - 1
    x1 = int(np.ceil((xs.max() + 1 - at[0]) / step)) + 1
    y1 = int(np.ceil((ys.max() + 1 - at[1]) / step)) + 1
    w, h = x1 - x0, y1 - y0
    m = np.array([[step, 0, at[0] + x0 * step + step / 2 - 0.5], [0, step, at[1] + y0 * step + step / 2 - 0.5]], np.float32)
    k = step / 2.4
    pre = np.dstack([gaussian_filter(rgb[..., c] * on, k) for c in range(3)] + [gaussian_filter(on.astype(float), k)]).astype(np.float32)
    lo = cv2.warpAffine(pre, m, (w, h), flags=cv2.INTER_LINEAR | cv2.WARP_INVERSE_MAP)
    A = lo[..., 3]
    px = np.dstack([lo[..., :3] / np.maximum(A, 0.02)[..., None], np.clip((A - 0.3) / 0.35, 0, 1) * 255])
    px[A < 0.06] = 0
    put = sheet.add(px)
    gx = np.unique(np.append(np.arange(0, w, NET), w))
    gy = np.unique(np.append(np.arange(0, h, NET), h))
    solid = px[..., 3] > 0
    number, pos, uv, idx = {}, [], [], []

    def knot(i, j):
        if (i, j) not in number:
            number[(i, j)] = len(pos)
            pos.append((int(x0 + gx[i]), int(y0 + gy[j])))
            uv.append((int(put[0] + gx[i]), int(put[1] + gy[j])))
        return number[(i, j)]

    for j in range(len(gy) - 1):
        for i in range(len(gx) - 1):
            if solid[gy[j]:gy[j + 1], gx[i]:gx[i + 1]].any():
                a, b, c, d = knot(i, j), knot(i + 1, j), knot(i + 1, j + 1), knot(i, j + 1)
                idx += [a, b, c, a, c, d]
    P = np.array(pos, float)
    bones = weights(at[0] + P[:, 0] * step, at[1] + P[:, 1] * step)  # (n, 18)
    first = bones.argmax(1)
    rest = bones.copy()
    rest[np.arange(len(P)), first] = 0
    second = rest.argmax(1)
    share = rest[np.arange(len(P)), second] / np.maximum(bones[np.arange(len(P)), first] + rest[np.arange(len(P)), second], 1e-6)
    return dict(pos=[v for p in pos for v in p], uv=[v for p in uv for v in p], tri=idx, a=first.tolist(), b=second.tolist(), w=(share * 255).round().astype(int).tolist()), px, put, (x0, y0)


def leg_weights(name, pts, body):
    base = BONES[name]

    def f(x, y):
        _d, t = along(x, y, pts)
        out = np.zeros((len(x), 18))
        k1, k2 = smooth(0.78, 1.22, t), smooth(1.8, 2.15, t)
        up = smooth(-0.1, 0.4, t)  # the top of the thigh goes with the body
        out[:, body] = 1 - up
        out[:, base] = up * (1 - k1)
        out[:, base + 1] = k1 * (1 - k2)
        out[:, base + 2] = k2
        return out

    return f


def body_weights(b, v, view, frog):
    def f(x, y):
        out = np.zeros((len(x), 18))
        if view == "south" or view == "north":
            c = np.full(len(x), 0.5) if view == "south" else np.full(len(x), 0.5)
            c = smooth(v["cut"] if not frog else v["at"][1], v["neck"][1], y) * 0.4 + (0.6 if view == "south" else 0.0)
        else:
            back, fore = v.get("rump"), v.get("breast")
            c = smooth(back, fore, x)
        out[:, 0], out[:, 1] = 1 - c, c
        nb, hd = np.array(v["neck"], float), np.array(v["poll"], float)
        d = hd - nb
        long = max(np.hypot(*d), 60.0)
        t = ((x - nb[0]) * d[0] + (y - nb[1]) * d[1]) / long / max(np.hypot(*d), 1.0)
        if "head" in v:
            n = smooth(0, 60, inside(x, y, v["head"]))
        else:
            n = smooth(-0.3, 0.5, t) * smooth(170, 90, np.abs((x - nb[0]) * d[1] - (y - nb[1]) * d[0]) / max(np.hypot(*d), 1.0))
        h = smooth(0.15, 0.95, t) if np.hypot(*d) > 90 else np.ones(len(x))
        out[:, :2] *= (1 - n)[:, None]
        out[:, 2] += n * (1 - h)
        out[:, 3] += n * h
        if "tail" in v:
            a, e = np.array(v["tail"][0], float), np.array(v["tail"][1], float)
            q = e - a
            l = np.hypot(*q)
            t = ((x - a[0]) * q[0] + (y - a[1]) * q[1]) / l / l
            side = np.abs((x - a[0]) * q[1] - (y - a[1]) * q[0]) / l
            s = smooth(0.0, 0.35, t) * smooth(b["tail"] * 1.7, b["tail"] * 0.9, side)
            k = smooth(0.35, 0.95, t)
            out *= (1 - s)[:, None]
            out[:, 4] += s * (1 - k)
            out[:, 5] += s * k
        if frog and b["tail"] == 10:  # what is on the ground stays there
            g = smooth(v["at"][1] - 110, v["at"][1] - 20, y)
            out *= (1 - g)[:, None]
            out[:, 12] += g
        return out

    return f


def make(name):
    b = BEASTS[name]
    step = b["px"] / FINE
    a, fg = paper(name)
    a = lively(a, b.get("rich", 1.34))
    H, W = fg.shape
    if name in EYES:
        ink, where = EYES[name]
        yy, xx = np.mgrid[0:H, 0:W]
        for spots in where.values():
            for x, y in spots:
                q = np.maximum(np.abs(xx - x), np.abs(yy - y) * 1.1) / (b["px"] * 0.62)
                if sum(ink) > 200:  # a bright one in a dark ring
                    a[(q >= 1) & (q < 1.7)] *= 0.55
                a[q < 1] = ink
    sheet = Sheet()
    data = {"_about": "Made by tools/make_beasts.py", "fine": FINE, "px": b["px"], "views": {}}
    east = b["views"]["east"]
    high = east["at"][1] - east["seat"][1]
    frog = name.startswith(("frog", "hopper", "toad"))
    for i, view in enumerate(VIEWS):
        v = dict(b["views"][view])
        x0, x1 = max(int(W * (i - 0.35) / 5), 0), min(int(W * (i + 1.35) / 5), W)
        lab, _n = label(binary_dilation(fg, iterations=1))
        who = lab[max(min(int(v["at"][1] - high * 0.78), H - 1), 0), int(v["at"][0])]
        on = fg & (lab == who)
        assert who > 0, (name, view)
        yy, xx = np.mgrid[0:H, 0:W]
        legs = {l: v[l] for l in LEGS if l in v}
        painted = {l: p for l, p in legs.items() if isinstance(p, list) and not isinstance(p[0], str)}
        near = {}
        for l, p in painted.items():
            w = b["wf"] if l[0] == "f" else b["wh"]
            d, t = along(xx, yy, p)
            near[l] = (d / np.interp(t, [0, 1, 2, 3], w), t)
        cut = {l: v.get("cuts", {}).get(l, v["cut"]) for l in painted}
        order = [l for l in reversed(ORDER[view]) if l in painted]
        owner = np.full((H, W), "", dtype="<U2")
        best = np.full((H, W), 1.45)
        for l in order:
            q = near[l][0]
            m = on & (yy >= cut[l]) & (q < best - (0.0 if l == order[0] else 0.08))
            owner[m] = l
            best = np.where(m, q, best)
        body = on & (owner == "")
        lab2, n2 = label(body)  # crumbs of the legs aren't body
        size = np.bincount(lab2.ravel())
        size[0] = 0
        body = (lab2 == size.argmax()) | (np.isin(lab2, np.nonzero(size > 500)[0]) & (yy < v["cut"]))
        if view not in ("south", "north") and not frog:
            v["breast"] = v["fn"][0][0]
            far = v["hf"] if view == "north_east" else v["hn"]
            v["rump"] = far[0][0] if not isinstance(far[0], str) else v["hn"][0][0] + far[1]
        elif frog and view in ("south_east", "east", "north_east"):
            v["rump"], v["breast"] = v["at"][0] - 160, v["at"][0] + 110
        parts = {}
        pics = {}
        for l, p in painted.items():
            q, t = near[l]
            mine = owner == l
            shape = (q < 1.0) & (yy >= cut[l])
            hide = shape & ~mine & on  # another leg is before it: painted in
            hide &= q < 0.86
            whole = (mine | hide).astype(np.uint8)
            rgb = cv2.inpaint(np.clip(a, 0, 255).astype(np.uint8), ((~mine) & binary_dilation(whole > 0, iterations=8)).astype(np.uint8), 5, cv2.INPAINT_TELEA).astype(float) if hide.any() else a.copy()
            al = whole.astype(float)
            if l in OVER[view]:  # its thigh, lying on the body, fading out at the edges
                top = body & (yy < cut[l] + 2) & (q < 1.15)
                fade = smooth(1.15, 0.7, q) * smooth(-0.02, 0.25, t)
                al = np.maximum(al, top * fade)
                rgb = np.where((top & ~mine)[..., None], a, rgb)
            else:  # goes on under the body
                up = on & (q < 0.95) & (yy < cut[l] + 3) & (yy > cut[l] - 60)
                al = np.maximum(al, up.astype(float))
                rgb = np.where((up & ~mine)[..., None], a, rgb)
            pics[l] = (rgb, al, p)
        for l in ORDER[view]:
            if l == "body":
                f = body_weights(b, v, view, frog)
                got = layer(sheet, a, body.astype(float), v["at"], step, f)
                parts["body"] = got[0]
                if "head" in v:  # once more only what stands before the rider
                    mesh, px, _put, org = got
                    gy, gx = np.mgrid[0:px.shape[0], 0:px.shape[1]]
                    deep = inside(v["at"][0] + (gx + org[0] + 0.5) * step, v["at"][1] + (gy + org[1] + 0.5) * step, v["head"])
                    p2 = px.copy()
                    p2[..., 3] = np.where(deep > 0, p2[..., 3], 0)
                    at2 = sheet.add(p2)
                    off = (at2[0] - got[2][0], at2[1] - got[2][1])
                    data["views"].setdefault(view, {})["front"] = off
                continue
            if l not in legs:
                continue
            q = legs[l]
            if l in pics:
                rgb, al, p = pics[l]
                shade = 1.0
            else:
                rgb, al, p0 = pics[q[0]]
                p = [(x + q[1], y + q[2]) for x, y in p0]
                M = np.float32([[1, 0, q[1]], [0, 1, q[2]]])
                rgb = cv2.warpAffine(rgb.astype(np.float32), M, (W, H))
                al = cv2.warpAffine(al.astype(np.float32), M, (W, H))
                rgb = rgb * 0.62
            got = layer(sheet, rgb, al, v["at"], step, leg_weights(l, p, 1 if l[0] == "f" else 0))
            if got:
                parts[l] = got[0]
            legs[l] = p
        o = data["views"].setdefault(view, {})
        w = lambda p: [round((p[0] - v["at"][0]) / b["px"], 2), round((p[1] - v["at"][1]) / b["px"], 2)]
        o["order"] = [l for l in ORDER[view] if l in parts]
        o["parts"] = parts
        o["legs"] = {l: [w(q) for q in legs[l]] for l in LEGS if l in legs}
        o["neck"], o["poll"] = w(v["neck"]), w(v["poll"])
        o["tail"] = [w(v["tail"][0]), w(v["tail"][1])] if "tail" in v else []
        o["seat"] = w(v["seat"]) if "seat" in v else [0, round(-high / b["px"], 2)]
    ART.mkdir(parents=True, exist_ok=True)
    DATA.mkdir(parents=True, exist_ok=True)
    im = sheet.image()
    im.save(ART / f"{name}.png", optimize=True)
    (DATA / f"{name}.json").write_text(json.dumps(data, separators=(",", ":")))
    print(name, im.size, sum(len(p["a"]) for q in data["views"].values() for p in q["parts"].values()), "knots")


def make_wing():
    """The griffin's right wing, root at the left, front edge up: above from its back, below from its belly side, each WING px of the finest picture."""
    W, H = 256, 112
    a, fg = paper("griffin_wing")
    a = lively(a * 1.06 * np.array([1.05, 0.98, 0.86]), 1.3)
    out = Image.new("RGBA", (W, H * 2))
    for i, (y0, y1) in enumerate(((20, 595), (640, 1220))):
        ys, xs = np.nonzero(fg[y0:y1])
        box = (slice(y0 + ys.min(), y0 + ys.max() + 1), slice(xs.min(), xs.max() + 1))
        rgb, on = a[box], fg[box].astype(float)
        if i == 1:  # the light lies on its back
            rgb = rgb * 0.84
        k = rgb.shape[1] / W / 2.2
        al = gaussian_filter(on, k)
        rgb = np.dstack([gaussian_filter(rgb[..., c] * on, k) / np.maximum(al, 0.02) for c in range(3)])
        px = np.dstack([np.clip(rgb, 0, 255), np.clip((al - 0.25) / 0.4, 0, 1) * 255]).astype(np.uint8)
        out.paste(Image.fromarray(px).resize((W - 4, H - 4), Image.BOX), (2, H * i + 2))
    out.save(ART / "griffin_wing.png", optimize=True)


def make_ball():
    """The hedgehog rolled up: from the side (it is turned as it rolls) and from before."""
    a, fg = paper("hedgehog_ball")
    a = lively(a)
    out = Image.new("RGBA", (184, 92))
    for i, (x0, x1) in enumerate(((267, 957), (1346, 2044))):
        c = (x0 + x1) // 2
        box = (slice(620 - 352, 620 + 352), slice(c - 352, c + 352))
        px = np.dstack([a[box], fg[box] * 255.0]).astype(np.uint8)
        out.paste(Image.fromarray(px).resize((92, 92), Image.BOX), (i * 92, 0))
    out.save(ART / "hedgehog_ball.png", optimize=True)


def make_small():
    """The board at the stable and the truffle, pixel by pixel."""
    ink, wood, lit, dark, iron = "17110d", "6b4a2c", "8c653e", "4a321e", "9aa0a4"
    board = Image.new("RGBA", (20, 26))
    p = board.load()
    c = lambda h: tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)
    for y in range(26):
        for x in range(20):
            if 13 <= y <= 25 and x in (3, 4, 15, 16):
                p[x, y] = c(lit if x in (3, 15) else dark)
            if 1 <= y <= 15 and 1 <= x <= 18:
                edge = y in (1, 15) or x in (1, 18)
                p[x, y] = c(ink if edge else (dark if y in (6, 11) else (lit if (x * 7 + y * 3) % 11 < 3 else wood)))
    for x, y in [(7, 4), (6, 5), (6, 6), (6, 7), (6, 8), (6, 9), (7, 10), (7, 11), (12, 4), (13, 5), (13, 6), (13, 7), (13, 8), (13, 9), (12, 10), (12, 11), (8, 3), (9, 3), (10, 3), (11, 3)]:
        p[x, y] = c(iron)
        if p[x, y + 1] != c(iron):
            p[x, y + 1] = c("3a2818")
    for x in (2, 3, 4, 5, 14, 15, 16, 17):
        if p[x, 25][3] == 0:
            p[x, 25] = (0, 0, 0, 70)
    board.save(ROOT / "assets/art/mounts/board.png")
    rng = np.random.default_rng(3)
    t = np.zeros((16, 16, 4), np.uint8)
    yy, xx = np.mgrid[0:16, 0:16]
    for cx, cy, r in ((6.2, 9.0, 4.4), (10.2, 9.6, 3.9), (8.2, 6.6, 3.4)):
        d = np.hypot(xx - cx, (yy - cy) * 1.08)
        for y in range(16):
            for x in range(16):
                if d[y, x] < r:
                    s = np.clip((-(x - cx) - (y - cy)) / r * 0.5 + 0.45 + rng.normal(0, 0.13), 0, 1)
                    t[y, x] = (*(np.array([38, 28, 24]) + s * np.array([72, 52, 40])).astype(int), 255)
    on = t[..., 3] > 0
    t[binary_dilation(on) & ~on] = (18, 13, 11, 255)
    Image.fromarray(t).save(ROOT / "assets/art/items/truffle.png")


if __name__ == "__main__":
    for n in sys.argv[1:] or [*BEASTS, "wing", "ball", "small"]:
        make_ball() if n == "ball" else make_wing() if n == "wing" else make_small() if n == "small" else make(n)
