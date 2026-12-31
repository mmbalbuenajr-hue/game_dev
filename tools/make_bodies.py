#!/usr/bin/env python3
"""The other peoples of the forest on the goblins' skeleton (docs/factions.md): make_goblins.py does the cutting, here is only what each body measures.
  python3 tools/make_bodies.py [body ...]      then import (and make_goblin_moves.py for the bodies' clips)
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import binary_dilation, binary_erosion, binary_opening, find_objects, label

sys.path.insert(0, str(Path(__file__).parent))
import make_goblins as g  # noqa: E402

PEEL = 3  # px of the painted ink that go from round a head (the game draws its own)

ICE, VIO = (150, 226, 255), (206, 130, 255)
# family -> body -> its measures (make_goblins.KINDS; "head": over the ground, half as wide, how far before him from the side; "eyes": which light, largest patch, over his neck, color)
BODIES = {
    "goblins": {  # a scout, a shieldbearer and an assassin: a row each
        "special": dict(px=13.6, neck=218, shoulder=(52, 206), elbow=(70, 158), hand=(80, 106), hip=(25, 113), knee=(38, 68), ankle=(48, 22), r=(22, 25, 25, 25), chest=46, belly=52, hem=(84, 56, 30),
                        head=[(222, 95, 10), (222, 95, 10), (222, 95, 10)], eyes=("amber", 300, 20, (250, 214, 74)), bright=(0.70, 1.5), skin_head=True),
    },
    "dead": {
        "skeleton": dict(px=12.4, neck=238, shoulder=(52, 222), elbow=(74, 168), hand=(80, 105), hip=(26, 125), knee=(38, 72), ankle=(46, 24), r=(17, 20, 20, 22), chest=44, belly=44, hem=(88, 58, 22),
                         head=[(238, 60, 16), (238, 66, 16), (232, 60, 16)], eyes=("blue", 400, 8, ICE), bright=(0.80, 1.15)),
        "corpse": dict(px=11.2, neck=285, shoulder=(84, 262), elbow=(112, 190), hand=(118, 122), hip=(48, 125), knee=(52, 72), ankle=(56, 22), r=(38, 36, 42, 38), chest=84, belly=92, hem=(88, 62, 36),
                       head=[(288, 50, 34), (276, 54, 34), (288, 50, 34)], eyes=("pale", 300, 4, (226, 232, 214)), bright=(0.76, 1.2)),
        "dknight": dict(px=10.8, neck=278, shoulder=(82, 252), elbow=(100, 178), hand=(108, 118), hip=(34, 138), knee=(46, 76), ankle=(60, 26), r=(34, 30, 30, 34), chest=64, belly=62, hem=(96, 50, 26),
                        head=[(280, 56, 36), (282, 52, 36), (280, 56, 36)], eyes=("blue", 500, 6, ICE), bright=(0.72, 1.25)),
        "necro": dict(px=11.6, neck=262, shoulder=(60, 238), elbow=(84, 170), hand=(90, 112), hip=(25, 132), knee=(28, 70), ankle=(34, 14), r=(30, 28, 24, 24), chest=56, belly=64, hem=(10, 10, 60), robe=True,
                      head=[(264, 48, 40), (270, 48, 30), (270, 60, 30)], eyes=("violet", 300, 4, VIO), bright=(0.60, 1.4), sole=2),
        "wraith": dict(px=10.8, neck=290, shoulder=(50, 272), elbow=(92, 226), hand=(146, 168), hip=(20, 150), knee=(20, 80), ankle=(20, 14), r=(28, 30, 24, 24), chest=52, belly=66, hem=(10, 10, 60), robe=True,
                       mid={"south": 0.5, "south_east": 0.48, "east": 0.34, "north_east": 0.5, "north": 0.5}, head=[(294, 46, 34), (292, 48, 34), (296, 74, 34)], eyes=("pale", 260, 4, (190, 240, 255)), bright=(0.80, 1.2), sole=2,
                       **{"not": lambda view, X, up: (view == "east") & (X > 78) & (up < 262)}),
        # the giant (one of him, 170 px high): painted 3.3 times as large
        "forgotten": dict(rows=1, u=3.3, fine=2, px=6.6, neck=955, shoulder=(165, 890), elbow=(190, 715), hand=(196, 515), hip=(78, 505), knee=(100, 370), ankle=(142, 95), r=(74, 62, 72, 74), chest=150, belly=125,
                          hem=(430, 235, 62), hem_side=(250, 430, 62), head=(962, 100, 24), whole_head=True, bright=(0.78, 1.15), sole=8, holes=500),
    },
    "orcs": {
        "orc": dict(px=9.7, neck=285, shoulder=(78, 262), elbow=(102, 195), hand=(112, 125), hip=(36, 130), knee=(50, 78), ankle=(60, 24), r=(33, 32, 32, 34), chest=62, belly=58, hem=(86, 60, 30),
                    head=[(288, 56, 42), (288, 62, 42), (288, 54, 42)], eyes=("red", 300, 20, (255, 70, 40)), bright=(0.68, 1.3)),
        "orcspecial": dict(px=9.7, neck=288, shoulder=(82, 262), elbow=(104, 195), hand=(114, 130), hip=(38, 130), knee=(52, 78), ankle=(62, 24), r=(33, 32, 32, 34), chest=64, belly=60, hem=(88, 62, 30),
                           head=[(290, 66, 40), (292, 52, 34), (286, 80, 46)], eyes=("red", 300, 20, (255, 70, 40)), bright=(0.66, 1.3)),
        "ogre": dict(px=6.3, whole_head=True, only=[0, 1], neck=312, shoulder=(118, 285), elbow=(150, 200), hand=(152, 128), hip=(54, 120), knee=(74, 62), ankle=(82, 20), r=(52, 46, 46, 42), chest=104, belly=116, hem=(76, 42, 60),
                     head=[(314, 46, 52), (292, 56, 62)], eyes=("amber", 200, 4, (255, 210, 90)), bright=(0.80, 1.15), u=1.2),
        "troll": dict(px=6.3, whole_head=True, src="ogre", only=[2], neck=300, shoulder=(98, 300), elbow=(136, 200), hand=(150, 104), hip=(48, 140), knee=(64, 72), ankle=(80, 20), r=(40, 38, 40, 38), chest=84, belly=72, hem=(86, 62, 30),
                      head=(262, 52, 74, 335, 90), eyes=("amber", 200, 4, (255, 190, 60)), bright=(0.74, 1.2), u=1.2),
        "overlord": dict(rows=1, apart=1, u=3.3, fine=2, px=6.0, neck=815, shoulder=(172, 775), elbow=(182, 612), hand=(194, 420), hip=(82, 430), knee=(128, 285), ankle=(152, 88), r=(82, 66, 78, 74), chest=150, belly=125,
                         hem=(400, 180, 62), hem_side=(170, 400, 88), head=(828, 100, 62), whole_head=True, bright=(0.72, 1.15), sole=8, holes=500),
    },
    "nature": {
        "rootling": dict(px=13.0, neck=206, shoulder=(50, 190), elbow=(70, 140), hand=(82, 92), hip=(24, 100), knee=(34, 58), ankle=(48, 20), r=(21, 21, 22, 25), chest=44, belly=40, hem=(72, 62, 20),
                         head=[(207, 60, 18, 240, 110), (207, 60, 18, 240, 110), (216, 60, 14, 240, 120)], eyes=[("violet", 300, 10, VIO), ("violet", 300, 10, VIO), ("red", 300, 10, (255, 60, 40))], bright=(0.68, 1.3)),
        "bramble": dict(px=7.0, whole_head=True, src="hulk", only=[1], neck=290, shoulder=(110, 288), elbow=(146, 200), hand=(154, 112), hip=(56, 130), knee=(70, 72), ankle=(78, 22), r=(48, 44, 46, 42), chest=96, belly=84, hem=(90, 72, 30),
                        head=(290, 48, 66, 350, 80), eyes=("amber", 200, 4, (255, 170, 60)), bright=(0.66, 1.3), u=1.2),
        "treant": dict(px=5.8, whole_head=True, src="hulk", only=[2], neck=262, shoulder=(110, 280), elbow=(142, 190), hand=(152, 104), hip=(62, 130), knee=(82, 72), ankle=(94, 24), r=(46, 44, 54, 54), chest=92, belly=84, hem=(100, 88, 30),
                       head=(256, 54, 60, 330, 190), eyes=("violet", 260, 10, VIO), bright=(0.68, 1.3), u=1.2),
        "ancient": dict(rows=1, apart=1, u=3.4, fine=2, px=5.5, neck=690, shoulder=(150, 690), elbow=(178, 500), hand=(180, 292), hip=(80, 380), knee=(102, 232), ankle=(112, 105), r=(70, 72, 84, 96), chest=126, belly=110,
                        hem=(350, 330, 30), head=(700, 84, 55, 868, 270), whole_head=True, bright=(0.72, 1.2), sole=8, holes=300),
    },
    "mire": {
        "mireman": dict(px=11.4, neck=238, shoulder=(54, 215), elbow=(76, 165), hand=(90, 116), hip=(26, 120), knee=(34, 72), ankle=(46, 22), r=(23, 23, 25, 27), chest=50, belly=48, hem=(86, 74, 50),
                        head=[(236, 60, 22), (238, 60, 24), (262, 62, 24)], eyes=("amber", 500, 20, (240, 226, 120)), bright=(0.68, 1.3)),
        "mirebrute": dict(px=7.2, whole_head=True, src="hulk", only=[0], neck=292, shoulder=(110, 275), elbow=(150, 190), hand=(154, 126), hip=(58, 110), knee=(74, 62), ankle=(84, 20), r=(50, 44, 48, 42), chest=100, belly=112, hem=(80, 48, 60),
                          head=(294, 66, 58), eyes=("amber", 300, 4, (250, 220, 90)), bright=(0.72, 1.25), u=1.2),
        "drowned": dict(rows=1, apart=1, u=3.6, fine=2, px=6.8, neck=965, shoulder=(166, 942), elbow=(182, 745), hand=(194, 556), hip=(80, 600), knee=(100, 335), ankle=(132, 112), r=(70, 56, 66, 68), chest=130, belly=122,
                        hem=(400, 270, 52), hem_side=(340, 340, 40), head=(985, 86, 45), whole_head=True, bright=(0.76, 1.15), sole=8, holes=300),
    },
}
# what they carry: a column of source/weapons.png each: how long in the world, and where the hand is (0 the butt, 1 the tip); "shield": how high; big: things out of the same sheet for a giant's hand (column, row, how long, where the hand is, standing on its head)
ARMS = {
    "orcs": dict(rows=3, cols={"orc_arm": ([19, 18, 21], 0.14), "orc_great": ([35, 36, 32], 0.18), "orc_shield": ([24, 17, 21], 0.5), "mire_spear": ([39, 38, 38], 0.42), "wild_staff": ([36, 34, 35], 0.5), "wild_club": ([46, 40, 42], 0.12)}, bow="",
                 big={"giant_axe": (1, 0, 122, 0.16, False), "giant_anchor": (5, 1, 112, 0.10, True)}),
    "dead": dict(rows=3, cols={"old_sword": ([17, 16, 15], 0.12), "old_bow": ([25, 25, 25], 0.5), "great": ([33, 31, 30], 0.16), "dark_staff": ([32, 32, 33], 0.5), "scythe": ([34, 34, 34], 0.42), "old_shield": ([17, 14, 13], 0.5)}, bow="old_bow"),
}


def arms(family: str) -> None:
    q = ARMS[family]
    cols = q["cols"]
    im = Image.open(g.SRC / "weapons.png")
    cut_out = np.asarray(im)[..., 3] > 128 if im.mode == "RGBA" else None  # (painted without paper)
    im = im.convert("RGB")
    a = np.asarray(im).astype(float)
    H, W = a.shape[:2]
    yy, xx = np.mgrid[0:H, 0:W]
    X = np.stack([np.ones(H * W), xx.ravel() / W, yy.ravel() / H, (xx.ravel() / W) ** 2, (yy.ravel() / H) ** 2, (xx * yy).ravel() / W / H], 1)
    m = (np.abs(a - np.median(a.reshape(-1, 3), 0)).max(2) < 14).ravel()
    idx = np.nonzero(m)[0][::50]
    bg = np.stack([(X @ np.linalg.lstsq(X[idx], a[..., c].ravel()[idx], rcond=None)[0]).reshape(H, W) for c in range(3)], 2)
    fg = binary_opening(np.abs(a - bg).max(2) > 11, iterations=1) if cut_out is None else cut_out
    gaps, _n = label(~fg)
    tiny = np.bincount(gaps.ravel()) < 400
    tiny[0] = False
    fg |= tiny[gaps]
    lab, _n = label(binary_dilation(fg, iterations=6))
    found = []
    for i, s in enumerate(find_objects(lab)):
        ys, xs = np.nonzero(fg[s] & (lab[s] == i + 1))
        if len(ys) > 700:
            found.append((s[0].start + ys.min(), s[0].start + ys.max() + 1, s[1].start + xs.min(), s[1].start + xs.max() + 1, [i + 1]))
    sheet, out = g.Sheet(512), {}
    a = g.bright(a, 0.74, 1.2)
    for col, kind in enumerate(cols):
        mine = sorted([b for b in found if col * W / len(cols) <= (b[2] + b[3]) / 2 < (col + 1) * W / len(cols)], key=lambda b: b[0])
        for i in range(len(mine) - 1, 0, -1):  # (a loose string belongs to its bow)
            p, n = mine[i - 1], mine[i]
            if n[0] < p[1] - 20:
                mine[i - 1:i + 1] = [(min(p[0], n[0]), max(p[1], n[1]), min(p[2], n[2]), max(p[3], n[3]), p[4] + n[4])]
        assert len(mine) == q["rows"], (kind, len(mine))
        out[kind] = []
        for i, (t, b, l, r, who) in enumerate(mine):
            on = binary_erosion(fg[t:b, l:r] & np.isin(lab[t:b, l:r], who), iterations=1)
            long, at = cols[kind]
            step = (b - t) / (long[i] * g.FINE)
            c, A = g.down(a[t:b, l:r], on, step)
            px = np.dstack([c, np.clip(A * 1.3, 0, 1) * 255])
            h, w = px.shape[:2]
            if "shield" in kind:
                out[kind].append({"at": sheet.add(px), "a": [w / 2, h / 2]})
                continue
            grip = int((1 - at) * (b - t))
            xs = np.nonzero(on[max(grip - 6, 0):grip + 6].any(0))[0]
            x = (xs.max() - 7 if kind == q.get("bow") else (xs.min() + xs.max()) / 2) / step
            out[kind].append({"at": sheet.add(px), "a": [round(x, 1), round(h * (1 - at), 1)], "long": h})
        for name, (c_, r_, long, at, over) in q.get("big", {}).items():
            if c_ != col:
                continue
            t, b, l, r, who = mine[r_]
            on = binary_erosion(fg[t:b, l:r] & np.isin(lab[t:b, l:r], who), iterations=1)
            pic, on = (a[t:b, l:r][::-1], on[::-1]) if over else (a[t:b, l:r], on)
            c, A = g.down(pic, on, (b - t) / (long * 2))
            px = np.dstack([c, np.clip(A * 1.3, 0, 1) * 255])
            grip = int((1 - at) * (b - t))
            xs = np.nonzero(on[max(grip - 8, 0):grip + 8].any(0))[0]
            out[name] = [{"at": sheet.add(px), "a": [round((xs.min() + xs.max()) / 2 / ((b - t) / (long * 2)), 1), round(px.shape[0] * (1 - at), 1)], "long": px.shape[0]}]
    if family == "dead":  # the giant's things: his sword (2 px to one of the world, like himself), and what his bell looks like
        p = np.asarray(Image.open(g.SRC / "fk_props.png").convert("RGB")).astype(float)
        diff = binary_opening(np.abs(p - np.median(p[:12].reshape(-1, 3), 0)).max(2) > 16, iterations=1)
        lab, _n = label(binary_dilation(diff, iterations=5))
        big = sorted([(s[1].start, i + 1, s) for i, s in enumerate(find_objects(lab)) if (lab[s] == i + 1).sum() > 20000])
        assert len(big) == 4
        p = g.bright(p, 0.74, 1.2)
        for (name, high, fine), (_x, i, s) in zip((("giant_sword", 118, 2), ("bell", 104, 2), ("chain", 150, 2), ("grave", 46, 2)), big):
            on = diff[s] & (lab[s] == i)
            holes, _n = label(~on)
            small = np.bincount(holes.ravel()) < 1500
            small[0] = False
            on |= small[holes]
            c, A = g.down(p[s], on, on.shape[0] / (high * fine))
            px = np.dstack([c, np.clip(A * 1.2, 0, 1) * 255]).clip(0, 255)
            h, w = px.shape[:2]
            if name == "giant_sword":
                out[name] = [{"at": sheet.add(px), "a": [round(w / 2, 1), round(h * 0.86, 1)], "long": h}]
            else:  # pictures of the world of their own, in its px
                c, A = g.down(p[s], on, on.shape[0] / high)
                pic = np.dstack([c, (A > 0.45) * 255]).clip(0, 255)
                pic = np.pad(pic, ((1, 1), (1, 1), (0, 0)))
                o = pic[..., 3] > 0
                pic[binary_dilation(o) & ~o] = (22, 18, 20, 255)
                Image.fromarray(pic.astype(np.uint8)).save(g.ART / f"{name}.png", optimize=True)
    sheet.save(g.ART / "arms.png")
    (g.DATA / "arms.json").write_text(json.dumps({"_about": "Made by tools/make_bodies.py", "arms": out}, separators=(",", ":")))
    print(family, "arms", sheet.y + sheet.high)


if __name__ == "__main__":
    want = sys.argv[1:]
    for fam, bodies in BODIES.items():
        g.family(fam)
        g.DATA.mkdir(parents=True, exist_ok=True)
        g.KINDS.update({b: {"peel": PEEL} | k for b, k in bodies.items()})
        for b in bodies:
            if not want or b in want:
                g.cut(b)
        if fam in ARMS and (not want or fam in want):
            arms(fam)
