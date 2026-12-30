#!/usr/bin/env python3
"""His body and every suit as pieces for the shared skeleton, at the size and in the pixels of the townsfolk (docs/character.md).

Four OpenArt turnarounds of one man in one pose (SOURCE.md there), five sides in a row, are cut along the outlines below ->
assets/art/rig/<set>/<view>/<piece>.png and data/rig/<set>.json. All outlines and joints are px of those pictures.
He is brought to a townsman's build: the head large, the body short (SIZE: across and down apart). Body, arms and legs are kept FINE px to one of
the world: the game turns them on the bones and only then brings them down to the world's px (rig_stage.gdshader), which gives the soft, uneven shading.
Heads and helms are brought down here, once, and touched up by hand (HEADS, face, visor): they are never turned, so they never shimmer.
Also: the capes, the raven sword and shield, the item pictures, the storm-stones and him asleep.
  python3 tools/make_rig_sets.py [look]       then import    (`look`: heads in /tmp/heads.png)
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import binary_dilation, binary_erosion, binary_fill_holes, gaussian_filter, label

sys.path.insert(0, str(Path(__file__).parent))
from make_sovereign_armor import K, VIEWS as SOVEREIGN_VIEWS  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / "assets/art/rig"
ITEMS = ROOT / "assets/art/items"
FINE = 6  # px of a piece for one of the world
VIEWS = ["south", "south_east", "east", "north_east", "north"]


def flip(v: dict, mid: float, a: str, b: str) -> dict:
    """The other side's pieces: the same outlines, mirrored (what is in them is the picture's own)."""
    for n in list(v):
        if n.endswith("_" + a) and n[:-1] + b not in v:
            polys, one, two = v[n]
            m = lambda p: (2 * mid - p[0], p[1])
            v[n[:-1] + b] = ([[m(p) for p in poly] for poly in polys], m(one), m(two))
    return v


def far(v: dict) -> dict:  # from the side the far arm and leg are the near ones
    return v | {n[:-1] + "l": v[n] for n in v if n.endswith("_r")}


## piece: ([outlines], where it hangs, where the next joint is)
RAVEN = [
    flip({"helm": ([[(100, 300), (150, 200), (210, 130), (285, 130), (340, 200), (388, 300), (380, 345), (345, 378), (330, 405), (245, 422), (165, 405), (145, 378), (110, 345)]], (245, 440), (245, 240)),
          "torso": ([[(130, 380), (360, 380), (350, 560), (382, 570), (378, 652), (330, 612), (180, 612), (118, 654), (116, 580), (145, 555)]], (245, 440), (245, 640)),
          "tabard": ([[(172, 596), (356, 596), (360, 745), (330, 765), (270, 797), (200, 782), (176, 720)]], (245, 640), (245, 790)),
          "plate_r": ([[(8, 370), (75, 325), (140, 335), (165, 380), (172, 420), (168, 532), (125, 532), (105, 515), (20, 515), (8, 440)]], (112, 440), (112, 520)),
          "upper_r": ([[(45, 480), (140, 480), (128, 575), (40, 560)]], (112, 440), (75, 545)),
          "fore_r": ([[(12, 515), (108, 515), (114, 580), (102, 692), (8, 692)]], (75, 545), (55, 650)),
          "thigh_r": ([[(92, 610), (185, 600), (190, 700), (180, 775), (108, 775), (92, 725)]], (182, 640), (145, 735)),
          "shin_r": ([[(98, 694), (186, 694), (186, 850), (95, 850)]], (145, 735), (130, 836)),
          "boot_r": ([[(62, 818), (190, 818), (190, 888), (62, 888)]], (130, 834), (130, 878))}, 245, "r", "l"),
    {"helm": ([[(568, 300), (620, 200), (690, 130), (758, 130), (830, 200), (864, 300), (862, 340), (836, 375), (832, 410), (770, 420), (690, 408), (660, 360), (586, 342)]], (752, 440), (752, 240)),
     "torso": ([[(655, 380), (845, 380), (850, 480), (840, 560), (870, 568), (866, 656), (846, 612), (680, 612), (655, 656), (603, 652), (600, 575), (640, 555), (640, 430)]], (752, 440), (760, 640)),
     "tabard": ([[(682, 596), (850, 596), (868, 748), (780, 792), (700, 782), (682, 720)]], (762, 640), (767, 790)),
     "plate_r": ([[(494, 370), (560, 325), (640, 335), (668, 380), (692, 420), (692, 535), (640, 535), (620, 515), (500, 515)]], (620, 440), (620, 520)),
     "plate_l": ([[(818, 385), (850, 345), (908, 350), (920, 500), (880, 522), (835, 485), (820, 440)]], (862, 440), (862, 520)),
     "upper_r": ([[(525, 480), (645, 480), (628, 580), (518, 560)]], (620, 440), (560, 545)),
     "upper_l": ([[(832, 470), (918, 470), (918, 560), (848, 560)]], (862, 440), (892, 545)),
     "fore_r": ([[(496, 515), (594, 515), (602, 590), (594, 696), (496, 696)]], (560, 545), (545, 650)),
     "fore_l": ([[(845, 512), (930, 512), (930, 692), (850, 692)]], (892, 545), (890, 650)),
     "thigh_r": ([[(572, 620), (684, 600), (690, 700), (682, 775), (582, 775), (568, 720)]], (670, 640), (627, 735)),
     "thigh_l": ([[(795, 600), (870, 610), (878, 740), (862, 776), (788, 776), (795, 700)]], (820, 640), (828, 745)),
     "shin_r": ([[(576, 694), (684, 694), (676, 850), (574, 850)]], (627, 735), (610, 836)),
     "shin_l": ([[(762, 738), (862, 738), (862, 822), (850, 848), (758, 848)]], (828, 745), (812, 830)),
     "boot_r": ([[(548, 822), (668, 822), (668, 888), (548, 888)]], (610, 834), (610, 878)),
     "boot_l": ([[(744, 812), (896, 812), (896, 882), (744, 882)]], (802, 830), (802, 874))},
    far({"helm": ([[(1018, 275), (1060, 170), (1095, 130), (1180, 138), (1270, 200), (1306, 250), (1306, 418), (1275, 418), (1255, 405), (1200, 402), (1180, 348), (1030, 348)]], (1160, 440), (1160, 240)),
         "torso": ([[(1050, 350), (1185, 350), (1268, 400), (1276, 480), (1274, 612), (1180, 652), (1145, 652), (1142, 600), (1060, 600), (1035, 520), (1040, 400)]], (1150, 440), (1155, 640)),
         "tabard": ([[(1183, 600), (1274, 600), (1277, 792), (1240, 797), (1188, 745)], [(1015, 590), (1092, 590), (1085, 770), (1015, 776)]], (1155, 640), (1155, 790)),
         "plate_r": ([[(1003, 350), (1045, 338), (1150, 338), (1190, 390), (1220, 410), (1222, 532), (1188, 532), (1180, 502), (1120, 522), (1040, 522), (1003, 470)]], (1115, 440), (1115, 520)),
         "upper_r": ([[(1045, 480), (1150, 480), (1148, 560), (1045, 560)]], (1115, 440), (1100, 545)),
         "fore_r": ([[(1048, 512), (1150, 512), (1162, 600), (1172, 692), (1078, 692), (1052, 600)]], (1100, 545), (1122, 650)),
         "thigh_r": ([[(1076, 620), (1188, 620), (1190, 695), (1178, 775), (1115, 775), (1076, 745)]], (1140, 640), (1142, 735)),
         "shin_r": ([[(1086, 694), (1182, 694), (1182, 850), (1064, 850), (1064, 760)]], (1142, 735), (1112, 836)),
         "boot_r": ([[(1054, 822), (1212, 822), (1212, 888), (1054, 888)]], (1108, 834), (1108, 878))}),
    {"helm": ([[(1478, 330), (1520, 230), (1570, 130), (1620, 130), (1720, 200), (1762, 260), (1757, 332), (1745, 358), (1700, 362), (1660, 402), (1618, 436), (1522, 436), (1494, 372)]], (1600, 440), (1600, 240)),
     "torso": ([[(1488, 380), (1702, 360), (1722, 540), (1716, 602), (1500, 602), (1493, 560), (1500, 520)]], (1600, 440), (1600, 640)),
     "tabard": ([[(1496, 590), (1668, 590), (1658, 738), (1570, 792), (1496, 747)]], (1592, 640), (1592, 790)),
     "plate_l": ([[(1393, 395), (1440, 355), (1490, 338), (1506, 400), (1506, 430), (1522, 522), (1480, 527), (1393, 515)]], (1455, 440), (1455, 520)),
     "plate_r": ([[(1640, 380), (1680, 343), (1742, 343), (1788, 390), (1800, 502), (1760, 522), (1660, 544), (1610, 544), (1606, 420)]], (1745, 440), (1745, 520)),
     "upper_l": ([[(1412, 480), (1504, 480), (1502, 560), (1410, 560)]], (1455, 440), (1435, 545)),
     "upper_r": ([[(1695, 480), (1795, 480), (1795, 560), (1695, 560)]], (1745, 440), (1765, 545)),
     "fore_l": ([[(1393, 515), (1492, 515), (1498, 600), (1488, 692), (1393, 692)]], (1435, 545), (1440, 650)),
     "fore_r": ([[(1690, 512), (1802, 512), (1820, 692), (1728, 692), (1700, 610)]], (1765, 545), (1775, 650)),
     "thigh_l": ([[(1464, 600), (1562, 600), (1564, 775), (1452, 775), (1462, 720)]], (1540, 640), (1507, 740)),
     "thigh_r": ([[(1640, 600), (1718, 600), (1748, 720), (1742, 775), (1632, 775), (1640, 700)]], (1665, 640), (1688, 740)),
     "shin_l": ([[(1453, 738), (1558, 738), (1545, 850), (1453, 850)]], (1507, 740), (1492, 834)),
     "shin_r": ([[(1626, 738), (1748, 700), (1742, 836), (1632, 850)]], (1688, 740), (1686, 836)),
     "boot_l": ([[(1442, 818), (1572, 818), (1572, 882), (1442, 882)]], (1490, 832), (1490, 876)),
     "boot_r": ([[(1632, 822), (1782, 822), (1782, 888), (1632, 888)]], (1686, 834), (1686, 878))},
    flip({"helm": ([[(1958, 310), (2000, 210), (2060, 130), (2125, 130), (2185, 210), (2228, 310), (2218, 342), (2180, 378), (2150, 418), (2092, 442), (2035, 418), (2005, 378), (1963, 342)]], (2092, 440), (2092, 240)),
          "torso": ([[(1988, 380), (2198, 380), (2202, 560), (2202, 602), (1978, 602), (1978, 560)]], (2092, 440), (2092, 640)),
          "tabard": ([[(2003, 590), (2183, 590), (2184, 742), (2092, 797), (2003, 742)]], (2092, 640), (2092, 790)),
          "plate_l": ([[(1858, 390), (1910, 330), (1985, 343), (2005, 395), (2025, 420), (2030, 522), (1990, 532), (1868, 512)]], (1955, 440), (1955, 520)),
          "plate_r": ([[(2155, 395), (2200, 338), (2272, 328), (2327, 390), (2320, 512), (2200, 552), (2138, 552), (2136, 415)]], (2229, 440), (2229, 520)),
          "upper_l": ([[(1875, 480), (1980, 480), (1978, 560), (1874, 560)]], (1955, 440), (1908, 545)),
          "fore_l": ([[(1853, 518), (1966, 518), (1962, 692), (1853, 692)]], (1908, 545), (1893, 650)),
          "thigh_l": ([[(1933, 600), (2010, 600), (2062, 640), (2047, 775), (1943, 775), (1933, 720)]], (2032, 640), (1997, 740)),
          "shin_l": ([[(1943, 738), (2053, 738), (2040, 850), (1946, 850)]], (1997, 740), (1990, 836)),
          "boot_l": ([[(1912, 822), (2036, 822), (2036, 888), (1912, 888)]], (1990, 834), (1990, 878))}, 2092, "l", "r"),
]
BODY = [
    flip({"helm": ([[(145, 135), (330, 135), (328, 290), (285, 328), (262, 345), (215, 345), (188, 325), (150, 290)]], (238, 375), (238, 175)),
          "torso": ([[(172, 300), (205, 318), (238, 335), (272, 318), (305, 300), (352, 345), (337, 420), (337, 520), (362, 640), (312, 640), (310, 672), (270, 672), (265, 640), (114, 640), (142, 520), (137, 420), (126, 345)]], (238, 375), (238, 610)),
          "upper_r": ([[(128, 320), (152, 332), (152, 430), (138, 480), (112, 522), (38, 502), (58, 420), (92, 345)]], (117, 375), (82, 475)),
          "fore_r": ([[(22, 450), (134, 450), (122, 580), (112, 676), (18, 676)]], (82, 475), (66, 622)),
          "thigh_r": ([[(103, 610), (240, 610), (240, 662), (206, 740), (203, 770), (98, 770)]], (178, 620), (150, 735)),
          "shin_r": ([[(88, 692), (207, 692), (197, 852), (88, 852)]], (150, 735), (128, 834)),
          "boot_r": ([[(62, 815), (188, 815), (188, 888), (62, 888)]], (128, 832), (128, 876))}, 238, "r", "l"),
    {"helm": ([[(622, 135), (805, 135), (802, 290), (768, 325), (738, 345), (690, 340), (655, 310), (622, 290)]], (715, 375), (715, 175)),
     "torso": ([[(640, 300), (690, 325), (735, 342), (768, 305), (832, 345), (807, 420), (807, 520), (842, 640), (797, 640), (795, 672), (755, 672), (752, 640), (590, 640), (612, 520), (610, 420), (598, 350)]], (715, 375), (718, 610)),
     "upper_r": ([[(600, 330), (628, 340), (628, 430), (607, 490), (587, 522), (512, 502), (538, 420), (568, 345)]], (592, 375), (556, 475)),
     "upper_l": ([[(798, 330), (838, 350), (867, 440), (872, 502), (808, 512), (798, 430)]], (825, 375), (850, 475)),
     "fore_r": ([[(494, 450), (608, 450), (600, 580), (597, 676), (506, 676)]], (556, 475), (552, 622)),
     "fore_l": ([[(806, 455), (888, 450), (906, 560), (906, 676), (826, 676), (823, 580)]], (850, 475), (866, 622)),
     "thigh_r": ([[(578, 610), (717, 610), (714, 662), (682, 740), (678, 770), (566, 770)]], (652, 620), (622, 735)),
     "thigh_l": ([[(710, 610), (832, 610), (840, 700), (834, 770), (723, 770), (710, 680)]], (778, 620), (786, 735)),
     "shin_r": ([[(558, 692), (678, 692), (667, 852), (558, 852)]], (622, 735), (608, 834)),
     "shin_l": ([[(733, 692), (842, 692), (838, 842), (738, 847)]], (786, 735), (793, 828)),
     "boot_r": ([[(548, 815), (662, 815), (662, 888), (548, 888)]], (608, 832), (608, 876)),
     "boot_l": ([[(738, 810), (892, 810), (892, 880), (738, 880)]], (790, 828), (790, 872))},
    far({"helm": ([[(1066, 135), (1254, 135), (1254, 300), (1218, 325), (1190, 350), (1130, 325), (1098, 308), (1072, 290)]], (1135, 375), (1135, 175)),
         "torso": ([[(1083, 300), (1130, 320), (1190, 340), (1232, 400), (1245, 520), (1247, 668), (1220, 668), (1220, 640), (1040, 640), (1045, 560), (1040, 440), (1048, 340)]], (1135, 375), (1140, 610)),
         "upper_r": ([[(1043, 340), (1110, 335), (1152, 380), (1152, 470), (1132, 522), (1026, 502), (1033, 420)]], (1097, 385), (1086, 480)),
         "fore_r": ([[(1026, 455), (1130, 455), (1142, 580), (1172, 600), (1167, 676), (1078, 676), (1050, 590), (1026, 500)]], (1086, 480), (1120, 622)),
         "thigh_r": ([[(1053, 610), (1224, 610), (1224, 655), (1172, 770), (1053, 770)]], (1130, 620), (1118, 735)),
         "shin_r": ([[(1048, 692), (1177, 692), (1160, 852), (1052, 852)]], (1118, 735), (1108, 834)),
         "boot_r": ([[(1048, 815), (1207, 815), (1207, 888), (1048, 888)]], (1102, 832), (1102, 876))}),
    {"helm": ([[(1528, 135), (1704, 135), (1702, 290), (1662, 324), (1550, 312), (1532, 280)]], (1605, 375), (1605, 175)),
     "torso": ([[(1530, 298), (1672, 298), (1718, 345), (1667, 400), (1662, 470), (1687, 520), (1718, 640), (1484, 640), (1498, 520), (1498, 420), (1478, 350)]], (1605, 375), (1600, 610)),
     "upper_l": ([[(1480, 330), (1507, 345), (1507, 440), (1502, 512), (1416, 502), (1436, 420)]], (1480, 375), (1455, 475)),
     "upper_r": ([[(1698, 335), (1738, 370), (1752, 470), (1742, 522), (1662, 522), (1648, 440), (1662, 370)]], (1705, 380), (1722, 480)),
     "fore_l": ([[(1402, 450), (1510, 450), (1498, 580), (1498, 676), (1410, 676)]], (1455, 475), (1455, 622)),
     "fore_r": ([[(1662, 470), (1778, 470), (1784, 590), (1800, 676), (1722, 676), (1712, 590), (1678, 570)]], (1722, 480), (1763, 622)),
     "thigh_l": ([[(1478, 610), (1600, 610), (1600, 662), (1564, 770), (1462, 770)]], (1547, 620), (1516, 735)),
     "thigh_r": ([[(1596, 610), (1716, 610), (1736, 770), (1626, 770), (1598, 680)]], (1660, 620), (1682, 735)),
     "shin_l": ([[(1453, 692), (1568, 692), (1558, 848), (1453, 848)]], (1516, 735), (1494, 830)),
     "shin_r": ([[(1618, 692), (1738, 692), (1734, 852), (1628, 852)]], (1682, 735), (1686, 834)),
     "boot_l": ([[(1448, 812), (1572, 812), (1572, 880), (1448, 880)]], (1492, 830), (1492, 874)),
     "boot_r": ([[(1628, 815), (1780, 815), (1780, 888), (1628, 888)]], (1684, 834), (1684, 878))},
    flip({"helm": ([[(2015, 135), (2184, 135), (2182, 290), (2147, 314), (2050, 314), (2028, 290)]], (2097, 375), (2097, 175)),
          "torso": ([[(2030, 298), (2164, 298), (2232, 350), (2197, 420), (2200, 520), (2224, 640), (1970, 640), (1996, 520), (1998, 420), (1963, 350)]], (2097, 375), (2097, 610)),
          "upper_l": ([[(1960, 330), (1987, 345), (2000, 430), (1997, 500), (1962, 522), (1890, 502), (1916, 420)]], (1972, 375), (1938, 475)),
          "fore_l": ([[(1880, 450), (1998, 450), (1958, 600), (1958, 676), (1876, 676)]], (1938, 475), (1916, 622)),
          "thigh_l": ([[(1963, 610), (2099, 610), (2097, 667), (2054, 770), (1948, 770)]], (2037, 620), (2002, 735)),
          "shin_l": ([[(1943, 692), (2058, 692), (2042, 852), (1948, 852)]], (2002, 735), (1986, 834)),
          "boot_l": ([[(1918, 815), (2038, 815), (2038, 888), (1918, 888)]], (1986, 832), (1986, 876))}, 2097, "l", "r"),
]
KNIGHT_HELM = [
    ([[(128, 225), (180, 140), (240, 118), (300, 140), (348, 225), (338, 280), (300, 272), (292, 310), (262, 330), (238, 338), (212, 330), (183, 305), (178, 278), (133, 280)]], (238, 375), (238, 175)),
    ([[(595, 225), (640, 145), (705, 118), (770, 145), (818, 205), (810, 238), (782, 242), (777, 300), (755, 326), (715, 330), (650, 300), (638, 282), (598, 280)]], (715, 375), (715, 175)),
    ([[(1040, 270), (1075, 165), (1140, 118), (1215, 158), (1278, 195), (1262, 222), (1237, 238), (1240, 300), (1210, 327), (1180, 326), (1095, 298), (1083, 282), (1043, 288)]], (1135, 375), (1135, 175)),
    ([[(1500, 240), (1550, 145), (1612, 118), (1680, 145), (1733, 205), (1717, 228), (1687, 242), (1682, 300), (1662, 324), (1538, 308), (1538, 262), (1504, 258)]], (1605, 375), (1605, 175)),
    ([[(1984, 235), (2035, 145), (2095, 118), (2160, 145), (2212, 230), (2202, 252), (2177, 257), (2167, 290), (2147, 308), (2050, 308), (2024, 290), (2018, 257), (1988, 252)]], (2097, 375), (2097, 175)),
]
KNIGHT_PLATES = [
    flip({"plate_r": ([[(63, 325), (158, 325), (162, 400), (150, 424), (63, 414)]], (117, 375), (117, 455))}, 238, "r", "l"),
    {"plate_r": ([[(528, 322), (642, 322), (642, 400), (600, 424), (528, 414)]], (592, 375), (592, 455)), "plate_l": ([[(783, 328), (854, 358), (854, 414), (830, 414), (788, 392)]], (825, 375), (825, 455))},
    far({"plate_r": ([[(1033, 330), (1153, 330), (1158, 420), (1036, 420)]], (1097, 385), (1097, 465))}),
    {"plate_l": ([[(1433, 326), (1503, 326), (1503, 400), (1490, 424), (1433, 405)]], (1480, 375), (1480, 455)), "plate_r": ([[(1648, 332), (1753, 336), (1753, 420), (1653, 414)]], (1705, 380), (1705, 460))},
    flip({"plate_l": ([[(1918, 326), (2008, 326), (2008, 400), (1996, 424), (1918, 420)]], (1972, 375), (1972, 455))}, 2097, "l", "r"),
]
KNIGHT = [b | {"helm": h} | p for b, h, p in zip(BODY, KNIGHT_HELM, KNIGHT_PLATES)]

def sovereign() -> list:
    """The Sovereign's outlines as they were taken for his first frames, with the boots cut off the shins."""
    out = []
    for view in SOVEREIGN_VIEWS:
        v = {}
        for n, (poly, bone) in view.items():
            big = lambda p: (p[0] * K, p[1] * K)
            if n[:4] == "shin":
                ankle = bone[1][1] - 8
                low = [(x, max(y, ankle - 9)) for x, y in poly]
                high = [(x, min(y, ankle + 7)) for x, y in poly]
                v["boot" + n[4:]] = ([[big(p) for p in low]], big((bone[1][0], ankle)), big((bone[1][0], ankle + 30)))
                v[n] = ([[big(p) for p in high]], big(bone[0]), big((bone[1][0], ankle)))
            elif n != "helm":
                v[n] = ([[big(p) for p in poly]], big(bone[0]), big(bone[1]))
        out.append(v)
    return out


MAN = {"": (0.0370, 0.0250)}
## set -> source, outlines, px of the world for one of the picture (across, down; by piece), light, the cloth that shows in a gap (arms and body, legs),
## its outline's color, how crisp its shading is
SETS = {"knight_body": ("rig/source/body", BODY, MAN, {"": 1.2, "thigh": 1.35, "shin": 1.35, "boot": 1.35}, ["8d8171", "3b2d27"], "2c1814", 0.8),
        "knight": ("rig/source/knight", KNIGHT, MAN | {"plate": (0.039, 0.028)}, {"": 1.25, "torso": 1.5, "plate": 1.45}, ["272c42", "23273a"], "181418", 0.9),
        "raven": ("rig/source/raven", RAVEN, MAN, {"": 1.4}, ["1b181c", "1c1a1e"], "120f16", 0.9),
        "sovereign": ("characters/peasant/paperdoll/source/sovereign", sovereign(), {"": (0.041, 0.031), "torso": (0.042, 0.034), "plate": (0.042, 0.034), "thigh": (0.041, 0.025), "shin": (0.041, 0.024),
                      "boot": (0.041, 0.024), "tabard": (0.041, 0.027)}, {"": 1.12}, ["18192c", "18192c"], "14121e", 0.45)}
CAPES = {"raven": {"picture": "res://assets/art/rig/raven/cloak.png", "cell": [40, 24], "at": [20, 3], "top": 4, "long": 13, "storm": 0.0},
         "sovereign": {"picture": "res://assets/art/rig/sovereign/cape.png", "cell": [36, 24], "at": [18, 3], "top": 4, "long": 15, "storm": 1.0}}


def solid(im: np.ndarray, tolerance: float = 20.0) -> np.ndarray:
    ground = np.median(im[:40].reshape(-1, 3), 0)
    on = np.abs(im - ground).max(-1) > tolerance
    # the ground is what hangs together with the picture's edge (grey steel is near the ground's grey)
    parts, _n = label(~on)
    edge = np.unique(np.concatenate([parts[0], parts[-1], parts[:, 0], parts[:, -1]]))
    size = np.bincount(parts.ravel())
    off = np.isin(parts, edge) | (size > 900)[parts]
    return ~(off & ~on)


def shrink(px: np.ndarray, size: tuple, sharp: float) -> np.ndarray:
    px = px.astype(np.float32).copy()
    px[..., :3] *= px[..., 3:] / 255
    n = np.dstack([np.asarray(Image.fromarray(px[..., c]).resize(size, Image.BOX)) for c in range(4)])
    al = n[..., 3:] / 255
    rgb = n[..., :3] / np.maximum(al, 0.02)
    soft = np.dstack([gaussian_filter(n[..., c], 1.6) / np.maximum(gaussian_filter(al[..., 0], 1.6), 0.02) for c in range(3)])
    return np.dstack([np.clip(rgb + (rgb - soft) * sharp, 0, 255) * (al > 0), n[..., 3]]).astype(np.uint8)


def of(table: dict, piece: str):
    return table.get(piece.split("_")[0], table[""])


def down(im: np.ndarray, on: np.ndarray, box: tuple, w: int, h: int, sharp: float, light: float) -> np.ndarray:
    """A part of the picture as w x h px, whole or nothing. (Its ink lines count for little: they would only muddy the colors.)"""
    x0, y0, x1, y1 = box
    a = on[y0:y1, x0:x1] * 1.0
    ink = a * np.where(im[y0:y1, x0:x1].max(-1) < 30, 0.25, 1.0)
    small = lambda z: np.asarray(Image.fromarray(z.astype(np.float32)).resize((w, h), Image.BOX))
    much = np.maximum(small(ink), 1e-3)
    rgb = np.dstack([small(im[y0:y1, x0:x1, c] * ink) / much for c in range(3)])
    soft = np.dstack([gaussian_filter(rgb[..., c], 1.1) for c in range(3)])
    return np.dstack([np.clip((rgb + (rgb - soft) * sharp) * light, 0, 255), (small(a) > 0.5) * 255]).astype(np.uint8)


def cut(set_: str) -> None:
    source, views, sizes, light, cloth, ink, crisp = SETS[set_]
    im = np.asarray(Image.open(ROOT / "assets/art" / source / "oa_turnaround.png").convert("RGB")).astype(float)
    on = solid(im)
    data = {"fine": FINE, "cloth": cloth, "ink": ink, "crisp": crisp, "views": {}}
    if set_ in CAPES:
        data["cape"] = CAPES[set_]
    heads = HEADS[set_](im, on)
    for view, pieces, (head, seat) in zip(VIEWS, views, heads):
        (ART / set_ / view).mkdir(parents=True, exist_ok=True)
        Image.fromarray(head).save(ART / set_ / view / "helm.png", optimize=True)
        table = {"helm": {"a": seat, "b": [seat[0], seat[1] - 8]}}
        for name, (polys, a, b) in pieces.items():
            if name == "helm":
                continue
            xs, ys = [p[0] for q in polys for p in q], [p[1] for q in polys for p in q]
            x0, y0, x1, y1 = max(int(min(xs)) - 1, 0), int(min(ys)) - 1, int(max(xs)) + 2, int(max(ys)) + 2
            m = Image.new("L", (x1 - x0, y1 - y0))
            for q in polys:
                ImageDraw.Draw(m).polygon([(x - x0, y - y0) for x, y in q], fill=255)
            here = on[y0:y1, x0:x1]
            keep = (np.asarray(m)[:here.shape[0], :here.shape[1]] > 0) & here
            yy, xx = np.nonzero(keep)
            x0, y0, w0, h0 = x0 + xx.min(), y0 + yy.min(), xx.max() + 1 - xx.min(), yy.max() + 1 - yy.min()
            keep = keep[yy.min():yy.max() + 1, xx.min():xx.max() + 1]
            sx, sy = (v * FINE for v in of(sizes, name))
            px = im[y0:y0 + h0, x0:x0 + w0]
            ink_ = keep * np.where(px.max(-1) < 30, 0.25, 1.0)
            size = (max(round(w0 * sx), 3), max(round(h0 * sy), 3))
            small = lambda z: np.asarray(Image.fromarray(z.astype(np.float32)).resize(size, Image.BOX))
            much = np.maximum(small(ink_), 1e-3)
            rgb = np.dstack([np.clip(small(px[..., c] * ink_) / much * of(light, name), 0, 255) for c in range(3)])
            got = np.dstack([rgb, small(keep * 255.0)]).astype(np.uint8)
            Image.fromarray(np.pad(got, ((2, 2), (2, 2), (0, 0)))).save(ART / set_ / view / f"{name}.png", optimize=True)
            at = lambda p: [round((p[0] - x0) * sx + 2, 1), round((p[1] - y0) * sy + 2, 1)]
            table[name] = {"a": at(a), "b": at(b)}
        data["views"][view] = table
    (ROOT / f"data/rig/{set_}.json").write_text(json.dumps(data, indent=1))


# ------------------------------------------------------------------ heads: px of the world

## On a frame of 48 x 48: NECK is where his neck is; the lowest row of a head is the one above it.
NECK = (25, 23)
SKIN, LASH, BROW, IRIS, LIP = (232, 178, 138), (52, 34, 34), (164, 112, 62), (112, 122, 136), (190, 128, 102)


def put(c: np.ndarray, p: np.ndarray, x: int, y: int) -> None:
    h, w = p.shape[:2]
    top = max(0, -y)
    s = c[y + top:y + h, x:x + w]
    m = p[top:, :, 3] > 0
    s[m] = p[top:][m]


def dot(c: np.ndarray, spots: list, color: tuple) -> None:
    for x, y in spots:
        c[y, x] = [*color, 255]


def face(c: np.ndarray, i: int, x: int, y: int) -> None:
    """Rested eyes, as the townsfolk have them: a brow, the dark of the eye, a hint of its color. (x: the head's left edge; y: the eyes' row)"""
    if i == 0:
        dot(c, [(x + q, y + r) for q in range(2, 11) for r in (-1, 0, 1)], SKIN)
        dot(c, [(x + q, y - 1) for q in (3, 4, 8, 9)], BROW)
        dot(c, [(x + q, y) for q in (4, 8)], LASH)
        dot(c, [(x + q, y) for q in (3, 9)], (214, 206, 202))
        dot(c, [(x + q, y + 3) for q in (5, 6, 7)], LIP)
        dot(c, [(x + 6, y + 1)], (246, 198, 158))
    elif i == 1:
        dot(c, [(x + q, y + r) for q in range(4, 12) for r in (-1, 0, 1)], SKIN)
        dot(c, [(x + q, y - 1) for q in (5, 6, 10)], BROW)
        dot(c, [(x + q, y) for q in (6, 10)], LASH)
        dot(c, [(x + 5, y)], (214, 206, 202))
        dot(c, [(x + q, y + 3) for q in (7, 8, 9)], LIP)
        dot(c, [(x + 9, y + 1)], (246, 198, 158))
    elif i == 2:
        dot(c, [(x + q, y + r) for q in (8, 9, 10) for r in (-1, 0, 1)], SKIN)
        dot(c, [(x + q, y - 1) for q in (8, 9)], BROW)
        dot(c, [(x + 9, y)], LASH)
        dot(c, [(x + 8, y)], (214, 206, 202))
        dot(c, [(x + q, y + 3) for q in (9, 10)], LIP)


def no_ink(h: np.ndarray, rows: slice, hair: tuple) -> None:
    """Specks of the painted outline and of the ground inside a head: as the hair round them."""
    p = h[rows][..., :3].astype(int)
    m = (h[rows][..., 3] > 0) & ((p.max(-1) < 60) | (p[..., 2] >= p[..., 0]))
    h[rows][m] = [*hair, 255]


def golden(h: np.ndarray, i: int) -> None:
    where = np.ones(h.shape[:2], bool)
    if i < 4:
        where[6:, {0: 0, 1: 0, 2: 4, 3: 8}[i]:] = False
    p = h[..., :3].astype(float)
    m = where & (h[..., 3] > 0) & (p[..., 2] < p[..., 1] * 0.74) & (p[..., 0] > 90)
    p[m] *= [1.04, 1.08, 0.72]
    h[..., :3] = np.clip(p, 0, 255)


def crop(c: np.ndarray) -> tuple:
    ys, xs = np.nonzero(c[..., 3])
    x0, y0 = int(xs.min()), int(ys.min())
    return c[y0:ys.max() + 1, x0:xs.max() + 1], [NECK[0] - x0, NECK[1] - y0]


def body_heads(im, on):
    for i, box in enumerate([(160, 152, 318, 318), (632, 152, 794, 318), (1072, 152, 1246, 318), (1530, 152, 1696, 314), (2020, 152, 2176, 312)]):
        h = down(im, on, box, 13, 13, 0.8, 1.2)
        golden(h, i)
        no_ink(h, slice(0, 13), (138, 96, 46))
        c = np.zeros((48, 48, 4), np.uint8)
        x = 18 + (i == 2)
        put(c, h, x, 10)
        face(c, i, x, 18)
        yield crop(c)


def knight_heads(im, on):
    for i, box in enumerate([(136, 126, 340, 325), (600, 126, 812, 325), (1048, 126, 1268, 325), (1508, 126, 1726, 312), (1994, 126, 2202, 310)]):
        h = down(im, on, box, 16, 15, 0.9, 1.12)
        no_ink(h[:, 3:13], slice(10, 13), (112, 72, 38))
        for y, x in zip(*np.nonzero(binary_fill_holes(h[..., 3] > 0) & ((h[..., 3] == 0) | (h[..., 1] < 56)))):  # rivet holes that became gaps in the steel
            if 1 < y < 7 and 3 < x < 13:
                h[y, x] = [*(h[y - 1, x, :3] * 0.9), 255]
        c = np.zeros((48, 48, 4), np.uint8)
        x = 16 + (i == 2)
        put(c, h, x, 8)
        if i < 3:
            face(c, i, [18, 18, 19][i], 19)
        yield crop(c)


def raven_heads(im, on):
    for i, box in enumerate([(112, 138, 378, 422), (580, 138, 864, 422), (1016, 138, 1306, 420), (1478, 138, 1762, 436), (1958, 138, 2228, 442)]):
        c = np.zeros((48, 48, 4), np.uint8)
        put(c, down(im, on, box, 16, 15, 0.9, 1.35), 16 + (i == 2), 8)
        yield crop(c)


## The slit in the Sovereign's helm, by hand: lost at this size.
SLIT = [[(20, 17), (21, 18), (22, 19), (23, 19), (24, 20), (25, 19), (26, 19), (27, 18), (28, 17)],
        [(24, 16), (25, 17), (26, 17), (27, 18), (28, 18), (29, 19), (30, 18), (31, 17)], [(26, 16), (27, 16), (28, 17), (29, 17), (30, 18), (31, 18)], [], []]


def sovereign_heads(im, on):
    calm = np.dstack([gaussian_filter(im[..., k] * on, 5) / np.maximum(gaussian_filter(on * 1.0, 5), 0.05) for k in range(3)]) * 0.55 + im * 0.45
    for i, ((x0, y0, x1, y1), (a, b)) in enumerate([((98, 116, 392, 436), (140, 346)), ((592, 108, 858, 434), (646, 832)), ((1046, 96, 1272, 440), (1072, 1272)),
                                                     ((1488, 110, 1742, 404), (1550, 1714)), ((1954, 116, 2250, 404), (2020, 2186))]):
        only = on.copy()
        only[330:, x0:a] = False
        only[330:, b:x1] = False
        w, h = [19, 18, 16, 17, 19][i], [20, 20, 21, 18, 18][i]
        c = np.zeros((48, 48, 4), np.uint8)
        put(c, down(calm, only, (x0, y0, x1, y1), w, h, 0.7, 0.88), 24 - (w + 2) // 2 + 1, 23 - h)
        slit = SLIT[i]
        for dy in (-1, 1, 2):
            dot(c, [(x, y + dy) for x, y in slit if c[y + dy, x, 3] and y + dy < 23], (23, 21, 28))
        dot(c, slit, (142, 122, 255))
        dot(c, [(x, y) for x, y in slit[1:-1] if i == 2 or (x + y) % 2], (238, 234, 255))
        yield crop(c)


HEADS = {"knight_body": body_heads, "knight": knight_heads, "raven": raven_heads, "sovereign": sovereign_heads}


# ------------------------------------------------------------------ cloak, arms, item pictures

CLOAKS = [(15, 500, 265), (512, 955, 778), (965, 1350, 1255), (1395, 1860, 1655), (1880, 2340, 2106)]


def fine_cape(cells: list, path: Path) -> None:
    """A cape FINE px to one of the world, five sides in a row of 40 x 24 (in the world's px): the game moves it smoothly and only then brings it down, as
    it does with him (CharacterRig). `cells`: [picture (RGBA), px to its left, px above it, wide, tall], in the world's px. A dark line within its edge."""
    sheet = Image.new("RGBA", (40 * FINE * 5, 24 * FINE))
    for i, (px, left, up, wide, tall) in enumerate(cells):
        px = np.asarray(px).astype(np.float32).copy()
        px[..., :3] *= px[..., 3:] / 255
        size = (max(round(wide * FINE), 1), max(round(tall * FINE), 1))
        n = np.dstack([np.asarray(Image.fromarray(px[..., c]).resize(size, Image.BOX if px.shape[1] > size[0] else Image.BILINEAR)) for c in range(4)])
        a = n[..., 3]
        rgb = n[..., :3] / np.maximum(a[..., None] / 255, 0.02)
        soft = np.dstack([gaussian_filter(rgb[..., c], 5) for c in range(3)])
        rgb = rgb + (rgb - soft) * 0.5
        on = np.pad(a > 110, 1)
        deep = np.zeros(on.shape)
        left_ = on
        for k in range(5):
            left_ = binary_erosion(left_)
            deep += left_
        rgb *= (0.38 + 0.62 * np.clip(deep[1:-1, 1:-1] / 4.0, 0, 1))[..., None]
        part = Image.fromarray(np.dstack([np.clip(rgb, 0, 255), (a > 110) * 255.0]).astype(np.uint8))
        cell = Image.new("RGBA", (40 * FINE, 24 * FINE))
        cell.paste(part, (round(left * FINE), round(up * FINE)))
        sheet.paste(cell, (40 * FINE * i, 0))
    sheet.quantize(96, method=Image.Quantize.FASTOCTREE).convert("RGBA").save(path, optimize=True)


def cloak() -> None:
    im = np.asarray(Image.open(ART / "source/raven/oa_cloaks.png").convert("RGB")).astype(float)
    on = solid(im)
    sheet = Image.new("RGBA", (40 * 5, 24))
    fine = []
    for i, (x0, x1, mid) in enumerate(CLOAKS):
        w, h = 0.0335, 0.0215
        fine.append([np.dstack([np.clip(im * 1.3, 0, 255), on * 255.0])[192:828, x0:x1], 20 - (mid - x0) * w, 3, (x1 - x0) * w, 636 * h])
        px = down(im, on, (x0, 192, x1, 828), round((x1 - x0) * w), round(636 * h), 0.8, 1.3)
        sheet.alpha_composite(edged(px), (40 * i + round(20 - (mid - x0) * w) - 1, 2))
    sheet.save(ART / "raven/cloak.png", optimize=True)
    fine_cape(fine, ART / "raven/cape_fine.png")


def storm() -> None:
    """The Sovereign's cape and storm-stones, drawn before 3 px to one of the world: brought to the world's."""
    old = ROOT / "assets/art/characters/peasant/paperdoll"
    for name, to in (("sovereign_cape", "cape"), ("sovereign_stones", "stones")):
        px = np.asarray(Image.open(old / f"{name}.png").convert("RGBA")).astype(float)
        if to == "cape":
            w = px.shape[1] // 5
            fine_cape([[px[:, w * i:w * (i + 1)], 2, 0, w / 3, px.shape[0] / 3] for i in range(5)], ART / "sovereign/cape_fine.png")
        a = px[..., 3:] / 255
        put_ = lambda z: z.reshape(z.shape[0] // 3, 3, z.shape[1] // 3, 3, -1).mean((1, 3))
        al = put_(a)
        rgb = put_(px[..., :3] * a) / np.maximum(al, 0.02)
        Image.fromarray(np.dstack([rgb, (al > 0.45) * 255]).astype(np.uint8)).save(ART / f"sovereign/{to}.png", optimize=True)


def edged(px: np.ndarray, least: int = 105) -> Image.Image:
    px = np.pad(px, ((1, 1), (1, 1), (0, 0)))
    on = px[..., 3] > least
    out = np.zeros_like(px)
    out[on] = px[on]
    out[on, 3] = 255
    out[binary_dilation(on) & ~on] = [15, 13, 20, 255]
    return Image.fromarray(out)


GRIP = np.array([4.5, 13.5])  # where the hand is in a small picture of a blade; one more both ways with its outline


def turned(im: np.ndarray, on: np.ndarray, box: tuple, hand: tuple, long_: float, wide: float) -> np.ndarray:
    """A blade painted point down, brought down to the world's px, `long_` px long, point up right, the hand at GRIP. (Colors as they are, and how much is covered.)"""
    x0, y0, x1, y1 = box
    px = np.dstack([im, on * 255.0])[y0:y1, x0:x1].copy()
    px[..., :3] *= px[..., 3:] / 255
    s = long_ / (y1 - y0)
    side, up = 18, 16
    ang = np.radians(135)
    inv = np.linalg.inv(np.array([[np.cos(ang), np.sin(ang)], [-np.sin(ang), np.cos(ang)]]) @ np.diag([s * wide, s]) * up)
    off = np.array([hand[0] - x0, hand[1] - y0], float) - inv @ (GRIP * up)
    got = np.dstack([np.asarray(Image.fromarray(px[..., k].astype(np.float32)).transform((side * up, side * up), Image.AFFINE,
                     (inv[0, 0], inv[0, 1], off[0], inv[1, 0], inv[1, 1], off[1]), Image.BILINEAR)) for k in range(4)])
    small = got.reshape(side, up, side, up, 4).mean((1, 3))
    return np.dstack([np.clip(small[..., :3] / np.maximum(small[..., 3:] / 255, 0.02), 0, 255), small[..., 3]])


def arms() -> None:
    """Sword, scabbard and shield: as the other weapons are, the world's px, grip below left and point up right."""
    im = np.asarray(Image.open(ART / "source/raven/oa_arms.png").convert("RGB")).astype(float)
    on = solid(im)
    for name, (x0, y0, x1, y1), hand, long_, wide in (("raven_sword", (30, 88, 246, 930), (138, 215), 19.0, 1.15), ("raven_sword_sheathed", (256, 88, 452, 930), (354, 300), 18.0, 1.0)):
        small = turned(im, on, (x0, y0, x1, y1), hand, long_, wide)
        al = 1.0
        edged(np.dstack([np.clip(small[..., :3] / al * 1.3, 0, 255), small[..., 3]]).astype(np.uint8), 90).save(ITEMS / f"{name}_held.png")
        if name == "raven_sword":
            icon(np.dstack([np.clip(small[..., :3] / al, 0, 255), small[..., 3]]).astype(np.uint8), name)
    for name, box, w in (("raven_shield_held", (505, 182, 858, 910), 9), ("raven_shield_side", (906, 182, 1104, 910), 5), ("raven_shield_back", (1155, 192, 1510, 910), 9)):
        edged(down(im, on, box, w, 13, 1.0, 1.6)).save(ITEMS / f"{name}.png")


def icon(px: np.ndarray, name: str) -> None:
    ys, xs = np.nonzero(px[..., 3] > 60)
    px = px[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    s = 14 / max(px.shape[:2])
    got = edged(shrink(px, (max(round(px.shape[1] * s), 2), max(round(px.shape[0] * s), 2)), 0.9))
    out = Image.new("RGBA", (16, 16))
    out.alpha_composite(got, ((16 - got.width) // 2, (16 - got.height) // 2))
    out.save(ITEMS / f"{name}.png")


def worn_icons() -> None:
    for set_, source, views in (("raven", "raven", RAVEN), ("knight", "knight", KNIGHT)):
        im = np.asarray(Image.open(ART / f"source/{source}/oa_turnaround.png").convert("RGB")).astype(float)
        on = solid(im)
        for name, pieces in ((("helm", ["helm"]), ("plate", ["torso", "plate_r", "plate_l"]), ("greaves", ["tabard", "thigh_r", "thigh_l", "shin_r", "shin_l", "boot_r", "boot_l"]))):
            m = Image.new("L", (im.shape[1], im.shape[0]))
            for p in pieces:
                for q in views[0].get(p, ([], 0, 0))[0]:
                    ImageDraw.Draw(m).polygon(q, fill=255)
            keep = (np.asarray(m) > 0) & on
            if set_ == "knight" and name == "helm":
                keep[:, :] &= (np.arange(im.shape[0])[:, None] < 232) | (im.min(-1) > im.max(-1) - 14)  # the hat alone, not his face
                keep[262:] = False
            icon(np.dstack([im, keep * 255.0]).astype(np.uint8), {"raven": "raven_" + name, "knight": {"helm": "knight_helm", "plate": "knight_breastplate", "greaves": "knight_greaves"}[name]}[set_])


def asleep() -> None:
    """Him in a bed (Home._draw_sleepers): head on the pillow, eyes shut."""
    im = np.asarray(Image.open(ART / "source/body/oa_turnaround.png").convert("RGB")).astype(float)
    on = solid(im)
    head = np.asarray(Image.open(ART / "knight_body/south/helm.png")).copy()
    dot(head, [(x, 7) for x in (3, 4, 8, 9)] + [(x, 9) for x in range(3, 10)], SKIN)
    dot(head, [(x, 8) for x in range(3, 10)], SKIN)
    dot(head, [(x, 8) for x in (3, 4, 8, 9)], (120, 76, 58))
    out = Image.new("RGBA", (48, 30))
    out.alpha_composite(edged(down(im, on, (24, 308, 444, 612), 15, 9, 0.8, 1.2)), (16, 20))
    out.alpha_composite(edged(head), (17, 9))
    out.save(ART / "asleep.png", optimize=True)


def look() -> None:
    im = Image.new("RGBA", (5 * 260, 4 * 260), (96, 88, 74, 255))
    for r, set_ in enumerate(SETS):
        for i, v in enumerate(VIEWS):
            got = edged(np.asarray(Image.open(ART / set_ / v / "helm.png")))
            im.alpha_composite(got.resize((got.width * 10, got.height * 10), 0), (i * 260 + 10, r * 260 + 10))
    im.convert("RGB").save("/tmp/heads.png")


if __name__ == "__main__":
    for one in SETS:
        cut(one)
    cloak()
    storm()
    arms()
    worn_icons()
    asleep()
    if "look" in sys.argv:
        look()
    print("made")
