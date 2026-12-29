#!/usr/bin/env python3
"""(Only its outlines, VIEWS, are still used: tools/make_rig_sets.py. The frames it made are gone.)
The Storm Sovereign's armour for every clip the knight has (docs/combat.md "Storm Sovereign").

Manny chose the design (paperdoll/source/sovereign/oa_design_1.png) and wants it "exactly, as accurate and detailed as possible". So it
is not redrawn small: OpenArt turned that very design round (oa_turnaround.png: five sides, the other three mirrored), and here its pieces are
cut out (VIEWS: outlines and joints on that picture) and laid on the joints of his skeleton, frame by frame. FINE (3) px of
these pictures are one px of the world; the frame is wider than his (PAD), for horns and spines.
Writes sheets packed tight, sovereign_{helm,chest,legs}.png, and their SpriteFrames (every frame an AtlasTexture with its
margin). What moves by itself (cape, halo, storm-stones, sparks, shine) is drawn in the game: game/items/living_armor.gd.
Run after adding or changing any body_* clip: python3 tools/make_sovereign_armor.py [look]   (`look`: only a picture, /tmp/sov.png)
"""
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import binary_closing, binary_dilation, gaussian_filter, label

ROOT = Path(__file__).resolve().parent.parent
DIR = ROOT / "assets/art/characters/peasant/paperdoll"
SRC = DIR / "source/sovereign"
FRAMES = ROOT / "data/player/paperdoll"
F, PAD, FINE = 48, 12, 3
W = (F + 2 * PAD) * FINE  # px of one frame
ROOM = ("idle",)
UP = 2  # drawn so many times larger still, then brought down: smooth turns
ROWS = ["south", "south_east", "east", "north_east", "north", "north_west", "west", "south_west"]
VIEW_OF = {"south": 0, "south_east": 1, "east": 2, "north_east": 3, "north": 4, "north_west": 3, "west": 2, "south_west": 1}
K = 1.5  # px of the picture for one of the outlines below (they were taken from a view 1568 px wide)


def flip(poly, mid):
    return [(2 * mid - x, y) for x, y in poly]


def pair(view, mid, a, b):  # what is on one side, mirrored for the other
    for n in list(view):
        if n.endswith("_" + a):
            view[n[:-1] + b] = tuple(flip(p, mid) for p in view[n])
    return view


## part -> (outline, [where it hangs, where it ends])
VIEWS = [
    pair({"helm": ([(60, 60), (130, 60), (164, 130), (200, 60), (270, 60), (264, 195), (226, 218), (224, 258), (196, 292), (132, 292), (104, 258), (102, 218), (62, 200)], [(164, 288), (164, 150)]),
          "torso": ([(108, 262), (220, 262), (232, 300), (228, 380), (208, 412), (164, 426), (120, 412), (100, 380), (96, 300)], [(164, 292), (164, 408)]),
          "tabard": ([(128, 400), (200, 400), (200, 535), (164, 556), (128, 535)], [(164, 405), (164, 550)]),
          "plate_r": ([(20, 232), (98, 232), (124, 296), (120, 330), (96, 346), (20, 336)], [(82, 306), (82, 360)]),
          "upper_r": ([(56, 322), (112, 322), (108, 388), (56, 380)], [(78, 312), (68, 362)]),
          "fore_r": ([(18, 348), (86, 348), (84, 410), (76, 460), (18, 460)], [(66, 358), (48, 432)]),
          "thigh_r": ([(60, 392), (136, 380), (134, 470), (124, 504), (60, 502)], [(116, 402), (98, 494)]),
          "shin_r": ([(68, 474), (136, 474), (126, 560), (122, 606), (50, 606), (52, 572)], [(100, 490), (90, 574)])}, 164, "r", "l"),
    {"helm": ([(392, 62), (464, 62), (490, 140), (518, 62), (576, 62), (574, 200), (556, 216), (554, 262), (532, 294), (482, 264), (432, 262), (428, 214), (392, 190)], [(505, 280), (505, 145)]),
     "torso": ([(436, 262), (482, 262), (532, 292), (552, 268), (562, 300), (558, 380), (546, 408), (515, 422), (470, 412), (440, 390), (440, 300)], [(505, 292), (512, 408)]),
     "tabard": ([(478, 398), (540, 398), (540, 528), (510, 548), (478, 534)], [(510, 404), (510, 540)]),
     "plate_r": ([(358, 230), (438, 230), (476, 290), (478, 330), (440, 346), (358, 338)], [(425, 306), (425, 360)]),
     "plate_l": ([(546, 236), (614, 238), (614, 334), (574, 346), (552, 326), (546, 290)], [(572, 308), (572, 360)]),
     "upper_r": ([(384, 322), (444, 326), (440, 380), (386, 378)], [(422, 312), (404, 360)]),
     "upper_l": ([(556, 318), (610, 322), (608, 366), (560, 364)], [(576, 310), (588, 356)]),
     "fore_r": ([(354, 346), (428, 346), (428, 458), (354, 460)], [(402, 358), (384, 432)]),
     "fore_l": ([(562, 338), (618, 338), (620, 452), (566, 452)], [(588, 354), (594, 428)]),
     "thigh_r": ([(396, 388), (484, 382), (484, 474), (472, 504), (396, 502)], [(456, 402), (440, 494)]),
     "thigh_l": ([(528, 382), (580, 394), (582, 494), (528, 492)], [(544, 402), (552, 490)]),
     "shin_r": ([(396, 476), (480, 476), (464, 560), (458, 614), (390, 614)], [(438, 490), (426, 580)]),
     "shin_l": ([(524, 472), (582, 472), (572, 550), (598, 602), (506, 602), (512, 560)], [(552, 488), (546, 574)])},
    {"helm": ([(694, 58), (772, 58), (786, 62), (832, 68), (832, 140), (850, 168), (850, 246), (832, 286), (796, 282), (768, 254), (724, 238), (714, 182), (694, 166)], [(785, 276), (785, 145)]),
     "torso": ([(752, 248), (796, 280), (832, 288), (850, 308), (848, 352), (838, 408), (766, 414), (756, 345)], [(795, 292), (800, 406)]),
     "tabard": ([(798, 396), (838, 396), (836, 524), (815, 534), (802, 508)], [(818, 402), (818, 528)]),
     "plate_r": ([(688, 230), (746, 232), (802, 290), (806, 326), (770, 346), (688, 334)], [(752, 306), (752, 360)]),
     "upper_r": ([(708, 322), (772, 328), (768, 374), (706, 372)], [(748, 312), (738, 358)]),
     "fore_r": ([(696, 346), (766, 346), (764, 456), (698, 456)], [(738, 356), (734, 434)]),
     "thigh_r": ([(750, 372), (838, 396), (806, 474), (798, 494), (750, 494)], [(790, 398), (766, 492)]),
     "shin_r": ([(702, 468), (788, 468), (778, 560), (798, 620), (698, 616)], [(752, 486), (736, 582)]),
     "shin_l": ([(764, 498), (818, 498), (814, 558), (852, 594), (774, 594), (770, 560)], [(792, 500), (800, 574)])},
    {"helm": ([(990, 66), (1056, 68), (1072, 145), (1086, 68), (1162, 72), (1162, 190), (1142, 214), (1140, 256), (1088, 264), (1030, 256), (1028, 210), (992, 182)], [(1084, 258), (1084, 145)]),
     "torso": ([(1026, 248), (1142, 248), (1150, 292), (1130, 350), (1110, 392), (1070, 392), (1028, 372), (1018, 300)], [(1082, 268), (1064, 390)]),
     "tabard": ([(1024, 366), (1094, 368), (1094, 522), (1055, 554), (1026, 528)], [(1060, 372), (1056, 548)]),
     "plate_r": ([(1142, 236), (1202, 238), (1202, 342), (1120, 346), (1084, 336), (1084, 300), (1106, 284)], [(1130, 306), (1130, 360)]),
     "plate_l": ([(952, 234), (1012, 238), (1028, 300), (1022, 332), (1000, 346), (952, 336)], [(1002, 306), (1002, 360)]),
     "upper_r": ([(1094, 322), (1170, 332), (1166, 380), (1106, 380)], [(1132, 312), (1150, 362)]),
     "upper_l": ([(966, 326), (1026, 332), (1022, 374), (966, 372)], [(998, 310), (984, 356)]),
     "fore_r": ([(1118, 346), (1204, 346), (1204, 460), (1134, 460)], [(1150, 360), (1180, 434)]),
     "fore_l": ([(948, 340), (1012, 340), (1012, 454), (948, 454)], [(986, 354), (978, 426)]),
     "thigh_r": ([(1082, 372), (1154, 382), (1164, 488), (1088, 494)], [(1106, 394), (1126, 488)]),
     "thigh_l": ([(980, 384), (1040, 372), (1038, 480), (980, 486)], [(1018, 394), (1008, 486)]),
     "shin_r": ([(1088, 468), (1166, 468), (1158, 550), (1188, 610), (1092, 610), (1098, 560)], [(1128, 486), (1130, 580)]),
     "shin_l": ([(976, 466), (1040, 476), (1042, 560), (1054, 594), (974, 594), (982, 550)], [(1010, 486), (1010, 574)])},
    pair({"helm": ([(1300, 70), (1372, 72), (1402, 146), (1432, 72), (1506, 72), (1502, 195), (1456, 216), (1454, 258), (1402, 264), (1350, 258), (1348, 216), (1302, 195)], [(1402, 258), (1402, 148)]),
          "torso": ([(1348, 248), (1456, 248), (1466, 300), (1448, 360), (1430, 392), (1374, 392), (1356, 360), (1338, 300)], [(1402, 268), (1402, 390)]),
          "tabard": ([(1362, 366), (1442, 366), (1442, 524), (1402, 564), (1362, 524)], [(1402, 372), (1402, 555)]),
          "plate_l": ([(1262, 236), (1340, 238), (1368, 300), (1362, 336), (1338, 346), (1262, 338)], [(1326, 306), (1326, 360)]),
          "upper_l": ([(1286, 326), (1354, 332), (1352, 380), (1288, 378)], [(1322, 312), (1306, 360)]),
          "fore_l": ([(1260, 346), (1332, 346), (1328, 460), (1260, 460)], [(1306, 358), (1290, 434)]),
          "thigh_l": ([(1302, 384), (1374, 372), (1374, 494), (1302, 496)], [(1352, 398), (1336, 490)]),
          "shin_l": ([(1302, 468), (1374, 478), (1364, 560), (1362, 610), (1282, 610), (1298, 560)], [(1336, 486), (1330, 582)])}, 1402, "l", "r"),
]
# the side view shows one arm and one thigh: the far ones are the same, in shade
for far, near in (("plate_l", "plate_r"), ("upper_l", "upper_r"), ("fore_l", "fore_r"), ("thigh_l", "thigh_r")):
    VIEWS[2][far] = VIEWS[2][near]
## px of the world for one of the outline's
WIDE = {"helm": 0.09, "torso": 0.071, "tabard": 0.055, "plate": 0.074, "upper": 0.06, "fore": 0.057, "thigh": 0.056, "shin": 0.052}
FAR = {"south_east": "l", "east": "l", "north_east": "l", "north_west": "r", "west": "r", "south_west": "r"}
SUIT = np.array([24, 25, 44])


def cut() -> list[dict]:
    """The pieces: for each view, part -> (picture with see-through ground, its corner, its two points), brought to about twice the size it is used in."""
    im = np.asarray(Image.open(SRC / "oa_turnaround.png").convert("RGB")).astype(float)
    ground = im[:24, :24].reshape(-1, 3).mean(0)
    on_all = np.abs(im - ground).max(-1) > 24
    # light grey scales are near the ground's grey: small holes in the figure belong to it
    holes, _n = label(~on_all)
    on_all |= (np.bincount(holes.ravel()) < 220)[holes]
    out = []
    for view in VIEWS:
        parts = {}
        for name, (poly, bone) in view.items():
            xs, ys = [p[0] for p in poly], [p[1] for p in poly]
            x0, y0, x1, y1 = (int(v * K) for v in (min(xs) - 2, min(ys) - 2, max(xs) + 2, max(ys) + 2))
            m = Image.new("L", (x1 - x0, y1 - y0))
            ImageDraw.Draw(m).polygon([(x * K - x0, y * K - y0) for x, y in poly], fill=255)
            keep = (np.asarray(m) > 0) & on_all[y0:y1, x0:x1]
            px = np.dstack([im[y0:y1, x0:x1], keep * 255.0])
            px[..., :3] = np.where(keep[..., None], px[..., :3], 0)
            s = WIDE[name.split("_")[0]] * FINE * UP * 1.3 / K  # px kept for one of the picture's
            size = max(int(px.shape[1] * s), 2), max(int(px.shape[0] * s), 2)
            px[..., :3] *= px[..., 3:] / 255
            small = np.dstack([np.asarray(Image.fromarray(px[..., c].astype(np.float32)).resize(size, Image.BOX)) for c in range(4)])
            # what is lost in making it small is brought back: scales stay scales
            for c in range(3):
                small[..., c] += (small[..., c] - gaussian_filter(small[..., c], 2.4)) * 0.42
            small = np.clip(small, 0, 255)
            sx, sy = size[0] / px.shape[1], size[1] / px.shape[0]
            pts = [((x * K - x0) * sx, (y * K - y0) * sy) for x, y in bone]
            parts[name] = (small, pts, s * K)
        out.append(parts)
    return out


def lay(canvas: np.ndarray, part, a, b, wide: float, stretch: bool, shade: float, mirror: bool) -> None:
    """Puts a piece on `canvas` (premultiplied, UP x finer): its first point at `a`, its second toward `b`."""
    px, (p, q), s = part
    ax, ay = np.array(a) * FINE * UP, np.array(b) * FINE * UP
    v, u = np.array(q) - p, ay - ax
    across = wide * FINE * UP / s
    along = across
    if stretch and np.hypot(*u) > 0.5:
        along = np.clip(np.hypot(*u) / np.hypot(*v), across * 0.62, across * 1.25)
    turn = math.atan2(u[1], u[0])
    # picture -> canvas: to the first point, turned so that the piece's own line lies along x, scaled, turned to the bone
    if mirror:
        v = np.array([-v[0], v[1]])
    own = math.atan2(v[1], v[0])
    c1, s1, c2, s2 = math.cos(-own), math.sin(-own), math.cos(turn), math.sin(turn)
    m = np.array([[c2, -s2], [s2, c2]]) @ np.diag([along, across]) @ np.array([[c1, -s1], [s1, c1]]) @ np.diag([-1.0 if mirror else 1.0, 1.0])
    inv = np.linalg.inv(m)
    off = np.array(p) - inv @ ax
    n = canvas.shape[0]
    data = (inv[0, 0], inv[0, 1], off[0], inv[1, 0], inv[1, 1], off[1])
    got = [np.asarray(Image.fromarray(px[..., c].astype(np.float32)).transform((n, n), Image.AFFINE, data, Image.BILINEAR)) for c in range(4)]
    al = np.clip(got[3], 0, 255) / 255
    for c in range(3):
        canvas[..., c] = canvas[..., c] * (1 - al) + np.minimum(got[c], got[3]) * shade
    canvas[..., 3] = canvas[..., 3] * (1 - al) + al * 255


def finish(canvas: np.ndarray, line: bool = True) -> np.ndarray:
    n = canvas.shape[0] // UP
    small = canvas.reshape(n, UP, n, UP, 4).mean((1, 3))
    al = small[..., 3] / 255
    rgb = np.where(al[..., None] > 0.02, small[..., :3] / np.maximum(al[..., None], 0.02), 0)
    on = al > 0.42
    out = np.zeros((n, n, 4), np.uint8)
    out[on, :3] = np.clip(rgb[on], 0, 255)
    out[on, 3] = 255
    if line:  # his outline, dark as everybody's
        rim = binary_dilation(on, np.ones((3, 3))) & ~on
        out[rim] = [15, 13, 22, 255]
    return out


def frame(parts, joints: dict, d: str, head_at, body: np.ndarray, face: np.ndarray) -> dict:
    """The three layers of one frame. `head_at`: the middle of his chin. `face`: where his own head is (48 x 48): without the
    helm it shows, so collar and spines stop short of it; an arm before it doesn't."""
    view = parts[VIEW_OF[d]]
    mirror = d in ("north_west", "west", "south_west")
    side = (lambda n: n[:-1] + {"r": "l", "l": "r"}[n[-1]] if mirror and n[-2:] in ("_r", "_l") else n)
    j = lambda n: np.array(joints[n]) + [F / 2 + PAD, F - 12 + PAD]
    new = lambda: np.zeros((W * UP, W * UP, 4))
    far = FAR.get(d, "")
    order = [far, "l" if far == "r" else "r"] if far else ["r", "l"]

    def put(on, name, a, b, stretch=True):
        kind = name.split("_")[0]
        dark = 0.62 if far and name.endswith("_" + far) and d in ("east", "west") else 0.82 if far and name.endswith("_" + far) else 1.0
        lay(on, view[side(name)], a, b, WIDE[kind], stretch, dark, mirror)

    bare_head = np.zeros((F + 2 * PAD, F + 2 * PAD), bool)
    bare_head[PAD:PAD + F, PAD:PAD + F] = face
    bare_head = np.kron(bare_head, np.ones((FINE * UP, FINE * UP), bool))

    def under_face(draw) -> None:
        on = new()
        draw(on)
        on[bare_head] = 0
        al = on[..., 3:] / 255
        chest[:] = chest * (1 - al) + on

    hips, neck = (j("hip_r") + j("hip_l")) / 2, (j("shoulder_r") + j("shoulder_l")) / 2 + [0, -0.4]
    legs, chest, helm = new(), new(), new()
    for s in order:
        hip, knee, foot = j("hip_" + s), j("knee_" + s), j("foot_" + s) + [0, 0.6]
        put(legs, "shin_" + s, knee, foot)
        put(legs, "thigh_" + s, hip + [0, -0.6], knee)
    down = (j("foot_r") + j("foot_l")) / 2 - hips
    lean = np.array([np.clip(down[0] * 0.35, -2, 2), 5.6])
    put(legs, "tabard", hips + [0, -0.4], hips + lean, True)
    if far:
        s = far
        put(chest, "upper_" + s, j("shoulder_" + s), j("elbow_" + s))
        put(chest, "fore_" + s, j("elbow_" + s), j("hand_" + s) + [0, 0.4])
        under_face(lambda on: put(on, "plate_" + s, j("shoulder_" + s), j("shoulder_" + s) + (j("elbow_" + s) - j("shoulder_" + s)) * 0.3 + [0, 3], False))
    under_face(lambda on: put(on, "torso", neck, hips + [0, -0.2]))
    for s in ([order[1]] if far else order):
        put(chest, "upper_" + s, j("shoulder_" + s), j("elbow_" + s))
        put(chest, "fore_" + s, j("elbow_" + s), j("hand_" + s) + [0, 0.4])
    for s in ([order[1]] if far else order):
        under_face(lambda on: put(on, "plate_" + s, j("shoulder_" + s), j("shoulder_" + s) + (j("elbow_" + s) - j("shoulder_" + s)) * 0.3 + [0, 3], False))
    chin = np.round((np.array(head_at, float) + [PAD, PAD - 0.4]) * FINE) / FINE  # (on whole px: few different pictures)
    lay(helm, view["helm"], chin, chin + [0, -8], WIDE["helm"], False, 1.0, mirror)
    out = {"helm": finish(helm), "chest": finish(chest), "legs": finish(legs)}
    # small gaps between the plates show the dark suit under them (he himself isn't drawn under the whole armour: suit_frames)
    big = np.zeros((F + 2 * PAD, F + 2 * PAD), bool)
    big[PAD:PAD + F, PAD:PAD + F] = body[..., 3] > 0
    big = np.kron(big, np.ones((FINE, FINE), bool))
    worn = (out["chest"][..., 3] > 0) | (out["legs"][..., 3] > 0)
    bare = big & ~worn & binary_closing(worn, np.ones((3, 3)), iterations=4)
    yy = np.arange(W)[:, None] / FINE
    for name, m in (("chest", bare & (yy <= hips[1])), ("legs", bare & (yy > hips[1]))):
        out[name][m, :3] = SUIT
        out[name][m, 3] = 255
    return out


def head_place(anim: str, row: int, col: int, cache={}):
    """Where his chin is (tools/make_storm_gear.py found his head)."""
    if not cache:
        cache.update(json.loads((SRC / "heads.json").read_text()))
    return cache[anim][ROWS[row]].get(str(col))


def shrink(px: np.ndarray, size: tuple, sharp: float = 0.8, rim: bool = True) -> np.ndarray:
    """A piece (r, g, b, a) made `size` small, its details kept, with the dark outline if asked."""
    px = px.astype(np.float32).copy()
    px[..., :3] *= px[..., 3:] / 255
    n = np.dstack([np.asarray(Image.fromarray(px[..., c]).resize(size, Image.BOX)) for c in range(4)])
    al = n[..., 3] / 255
    rgb = np.where(al[..., None] > 0.05, n[..., :3] / np.maximum(al[..., None], 0.05), 0)
    soft = np.dstack([gaussian_filter(rgb[..., c] * al, 1.3) / np.maximum(gaussian_filter(al, 1.3), 0.05) for c in range(3)])
    rgb = np.clip(rgb + (rgb - soft) * sharp, 0, 255)
    out = np.zeros((size[1] + 2, size[0] + 2, 4), np.uint8)
    on = np.pad(al > 0.42, 1)
    out[1:-1, 1:-1, :3] = rgb
    out[~on] = 0
    out[on, 3] = 255
    if rim:
        out[binary_dilation(on) & ~on] = [15, 13, 22, 255]
    return out


## The cape: five views on oa_capes.png: x from, x to, where the middle of his shoulders is; mirrored to trail behind him.
CAPES = [(30, 525, 277, False), (548, 975, 737, True), (975, 1315, 1278, False), (1362, 1785, 1595, False), (1810, 2315, 2055, False)]
CAPE_TOP, CAPE_END = 198, 815
CAPE_CELL = (108, 72)  # fine px; the middle of his shoulders lies at (54, 10) in it
CAPE_WIDE, CAPE_HIGH = 0.048, 0.0265  # px of the world for one of the picture's


def capes() -> None:
    im = np.asarray(Image.open(SRC / "oa_capes.png").convert("RGB")).astype(float)
    sheet = Image.new("RGBA", (CAPE_CELL[0] * 5, CAPE_CELL[1]))
    for i, (x0, x1, mid, mirror) in enumerate(CAPES):
        part = im[CAPE_TOP:CAPE_END, x0:x1]
        on = np.abs(part - 127).max(-1) > 22
        holes, _n = label(~on)
        on |= (np.bincount(holes.ravel()) < 150)[holes]
        size = round((x1 - x0) * CAPE_WIDE * FINE), round((CAPE_END - CAPE_TOP) * CAPE_HIGH * FINE)
        px = Image.fromarray(shrink(np.dstack([part, on * 255.0]), size, 1.0, False))
        at = (mid - x0) * CAPE_WIDE * FINE
        if mirror:
            px, at = px.transpose(Image.FLIP_LEFT_RIGHT), size[0] - at
        sheet.alpha_composite(px, (CAPE_CELL[0] * i + round(54 - at) - 1, 9))
    sheet.save(DIR / "sovereign_cape.png", optimize=True)


def stones() -> None:
    """The storm-stones that hang round his shoulders, from the drawing itself: 3 on a strip of 12 px cells."""
    im = np.asarray(Image.open(SRC / "oa_design_1.png").convert("RGB")).astype(float)
    sheet = Image.new("RGBA", (36, 12))
    for i, (cx, cy, r, d) in enumerate([(98, 204, 20, 10), (537, 218, 17, 8), (98, 204, 20, 6)]):
        part = im[cy - r:cy + r, cx - r:cx + r]
        yy, xx = np.mgrid[-r:r, -r:r] + 0.5
        px = shrink(np.dstack([part * 1.15, (np.hypot(xx, yy) < r) * 255.0]), (d, d), 1.0, False)
        sheet.alpha_composite(Image.fromarray(px), (12 * i + (12 - d - 2) // 2, (12 - d - 2) // 2))
    sheet.save(DIR / "sovereign_stones.png", optimize=True)


def icons() -> None:
    im = np.asarray(Image.open(SRC / "oa_turnaround.png").convert("RGB")).astype(float)
    on = np.abs(im - im[:24, :24].reshape(-1, 3).mean(0)).max(-1) > 24
    holes, _n = label(~on)
    on |= (np.bincount(holes.ravel()) < 220)[holes]
    view = VIEWS[0]
    for name, parts, box in (("helm", ["helm"], (58, 58, 272, 294)), ("plate", ["torso", "plate_r", "plate_l", "upper_r", "upper_l"], (38, 232, 290, 428)),
                             ("greaves", ["tabard", "thigh_r", "thigh_l", "shin_r", "shin_l"], (46, 382, 282, 608))):
        m = Image.new("L", (im.shape[1], im.shape[0]))
        for p in parts:
            ImageDraw.Draw(m).polygon([(x * K, y * K) for x, y in view[p][0]], fill=255)
        x0, y0, x1, y1 = (int(v * K) for v in box)
        px = np.dstack([im, ((np.asarray(m) > 0) & on) * 255.0])[y0:y1, x0:x1]
        s = 14 / max(x1 - x0, y1 - y0)
        got = Image.fromarray(shrink(px, (round((x1 - x0) * s), round((y1 - y0) * s)), 1.1))
        out = Image.new("RGBA", (16, 16))
        out.alpha_composite(got, ((16 - got.width) // 2, (16 - got.height) // 2))
        out.save(ROOT / f"assets/art/items/storm_{name}.png")


def main() -> None:
    capes()
    stones()
    icons()
    skel = json.loads((ROOT / "data/player/peasant_skeleton.json").read_text())
    names, parts = skel["names"], cut()
    look = "look" in sys.argv
    clips = ["idle", "combat_idle", "walk", "shield_slam"] if look else list(skel["anims"])
    pictures = {p: {} for p in ("helm", "chest", "legs")}  # (anim, row, col) -> frame
    for anim in clips:
        bodies = np.asarray(Image.open(DIR / f"headless_{anim}.png").convert("RGBA"))
        whole = np.asarray(Image.open(DIR / f"helmless_{anim}.png").convert("RGBA"))
        for row, d in enumerate(ROWS):
            seq = skel["anims"][anim][d]
            for col in range(bodies.shape[1] // F):
                body = bodies[row * F:(row + 1) * F, col * F:(col + 1) * F]
                at = head_place(anim, row, col)
                if at is None or not body[..., 3].any() or col >= len(seq):
                    continue
                if look and col not in ((0, 5) if anim != "shield_slam" else (2, 5)):
                    continue
                for p, px in frame(parts, dict(zip(names, seq[col])), d, at, body, (whole[row * F:(row + 1) * F, col * F:(col + 1) * F, 3] > 0) & (body[..., 3] == 0)).items():
                    pictures[p][anim, row, col] = px
        print(anim, flush=True)
    if look:
        cols = sorted({(a, c) for a, _, c in pictures["helm"]}, key=lambda k: (clips.index(k[0]), k[1]))
        S = Image.new("RGBA", (W * 8, W * len(cols)), (86, 96, 60, 255))
        for i, (a, c) in enumerate(cols):
            for r in range(8):
                for p in ("legs", "chest", "helm"):
                    if (a, r, c) in pictures[p]:
                        S.alpha_composite(Image.fromarray(pictures[p][a, r, c]), (W * r, W * i))
        S.convert("RGB").save("/tmp/sov.png")
        return
    table = {}
    for p, frames in pictures.items():
        sheet, table[p], n = pack(frames)
        # (few colours: kept as a picture with a palette, a third the size)
        flat = np.asarray(sheet)
        keys, at = np.unique(flat.reshape(-1, 4), axis=0, return_inverse=True)
        small = Image.fromarray(at.reshape(flat.shape[:2]).astype(np.uint8), "P")
        small.putpalette(keys[:, :3].tobytes())
        small.save(DIR / f"sovereign_{p}.png", optimize=True, transparency=bytes(keys[:, 3].tolist()))
        print(p, sheet.size, n, "pictures for", len(frames), "frames")
    (SRC / "sheets.json").write_text(json.dumps({"fine": FINE, "frame": W, "parts": table}, separators=(",", ":")))


def pack(frames: dict) -> dict:
    """All of them on one sheet, 48 colours, equal ones once -> clip -> facing -> [[x, y, w, h, where its corner is in the frame], ..]."""
    some = np.concatenate([px[px[..., 3] > 0][:, :3] for px in list(frames.values())[::37]]).astype(int)
    lit = some[(some[:, 2] > some[:, 0] + 16) & (some[:, 2] > 90)]  # (the violet light: few px, but it must stay)
    colors = []
    for of, n in ((some, 48), (lit, 12)):
        flat = Image.fromarray(of[: len(of) // 64 * 64].reshape(-1, 64, 3).astype(np.uint8)).quantize(n, Image.MEDIANCUT, dither=Image.NONE)
        colors += flat.getpalette()[: 3 * n]
    pal = Image.new("P", (1, 1))
    pal.putpalette(colors)
    boxes, order = {}, {}
    for key, px in frames.items():
        rgb = np.asarray(Image.fromarray(px[..., :3]).quantize(palette=pal, dither=Image.NONE).convert("RGB"))
        px = np.dstack([np.where(px[..., 3:] > 0, rgb, 0), px[..., 3]]).astype(np.uint8)
        ys, xs = np.nonzero(px[..., 3])
        # (riding and sitting move parts of the standing picture by a shader: it needs room round it)
        m = 21 if key[0] in ROOM else 0
        x0, y0, x1, y1 = max(xs.min() - m, 0), max(ys.min() - m, 0), min(xs.max() + 1 + m, W), min(ys.max() + 1 + m, W)
        cut_ = px[y0:y1, x0:x1]
        name = (cut_.shape, cut_.tobytes())
        boxes.setdefault(name, None)
        order[key] = (name, x0, y0)
    wide, x, y, high = 2048, 0, 0, 0
    for name in sorted(boxes, key=lambda n: -n[0][0]):
        h, w = name[0][:2]
        if x + w > wide:
            x, y, high = 0, y + high + 2, 0
        boxes[name] = (x, y)
        x, high = x + w + 2, max(high, h)
    sheet = np.zeros((y + high, wide, 4), np.uint8)
    for name, (bx, by) in boxes.items():
        h, w = name[0][:2]
        sheet[by:by + h, bx:bx + w] = np.frombuffer(name[1], np.uint8).reshape(name[0])
    out: dict = {}
    for (anim, row, col), (name, x0, y0) in sorted(order.items()):
        out.setdefault(anim, {}).setdefault(ROWS[row], []).append([int(v) for v in (*boxes[name], name[0][1], name[0][0], x0, y0)])
    return Image.fromarray(sheet), out, len(boxes)


if __name__ == "__main__":
    main()
