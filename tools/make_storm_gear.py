#!/usr/bin/env python3
"""The storm knight's sword and shield, and what the Storm Sovereign's armor (tools/make_sovereign_armor.py) needs of him.

Writes headless_* (the body with no head: a closed helm hides all of it, ItemData.hides_head), where his chin is in every
frame (source/sovereign/heads.json: a closed helm's outline, HELMS, is seated on his head the way
tools/make_knight_helm.py seats the knight's), and the item pictures of the sword and the shield, drawn by hand below in the
colors of the armor: dark cloth-blue, bronze, violet lightning. Run after adding or changing any body_* clip, before that tool:
  python3 tools/make_storm_gear.py
"""
import json
import re
from pathlib import Path

import numpy as np
from PIL import Image

import make_knight_helm as K

ROOT = Path(__file__).resolve().parent.parent
DIR = K.DIR
ITEMS = ROOT / "assets/art/items"
FRAMES = ROOT / "data/player/paperdoll"
F = 48
ROWS = ["south", "south_east", "east", "north_east", "north", "north_west", "west", "south_west"]
PAL = {"k": "0c0e16", "0": "141823", "1": "222938", "2": "343e51", "3": "4c537c", "4": "b9ae9f",
       "g": "5c3f28", "G": "a06f45", "Y": "dba879", "b": "3f33b4", "B": "8577f5", "W": "f1ecff",
       "w": "8f8478", "h": "e6dccd", "L": "3a2a20", "l": "5a4230"}
COL = {c: np.array([int(v[i:i + 2], 16) for i in (0, 2, 4)] + [255], np.uint8) for c, v in PAL.items()}

HELMS = {
    "south": """
........Y........
.......kGk.......
h....kk3G2kk....h
hw..k343G221k..wh
hhwk3433G2221kwhh
wh.k3332G2221k.hw
.hwk2222G2211kwh.
..kkGGGYYYGGGkk..
..kg000YYY000gk..
..k1bBWWWWWBb1k..
..k2100BWB0011k..
..k32100W00111k..
...k32g0B0g11k...
....kk2gGg1kk....
......kkkkk......""",
    "south_east": """
.........Y.......
hh......kGk......
whh...kk3GGkk....
.whh.k3432GG2k.h.
hhwhk34332GG21kh.
.whhwk3322GG21kh.
..kwhwk222GG21kw.
...kkwkGGGYYYGk..
...k2kg000Y00gk..
...k21bBWWWWBbk..
...k32100BWB0bk..
...k322100W001k..
....k3221gBg1k...
.....kk22gGkk....
.......kkkk......""",
    "east": """
........Y........
hh.....kGGk......
whh..kk33GGkk....
.whhk344332GGk...
hhwhhk34322GGk...
.whhwhk33221GGk..
..kwhhwk2221GGk..
...kkwwkkGGGYYk..
...k2kkk2g000Yk..
...k3221k1bBWWk..
...k3322110bBWk..
...k33222110bBk..
....k3322110bk...
.....kk2221gGk...
.......kkkkkk....""",
    "north_east": """
.......Y.........
......kGk......hh
....kkGG33kk..hhw
.h.k2GG34332khhw.
.hk2GG343322khwhh
.hk2GG33322khwhw.
.wk2gG33222kwhwk.
..k22g33222kwwk..
..k22233221kkk...
..k12233221110k..
..k11223222110k..
..k11122211100k..
...kGGGGGGGGgk...
....kkkkkkkkk....
.................""",
    "north": """
........Y........
.......kGk.......
h....kk3G3kk....h
hw..k343G232k..wh
hhwk3433G3221kwhh
khwk3333G3222kwhk
.khk2333G3221khk.
..kk2233G3221kk..
..k12222322211k..
..k11222322110k..
..k11122222110k..
..k11111111100k..
...kGGGGGGGGGk...
....kkkkkkkkk....
.................""",
}
SWORD = """
................WB
...............BWW
..............BWWB
.............BWWb.
............BWWb..
...........BWWb...
..........BWWb....
.........BWWb.....
....G...BWWb......
....YG.BWWb.......
.....GYWWb........
......GBGG........
.....LkGYGG.......
....Lk....GG......
..kLk.............
.GGk..............
.gG...............
.................."""
SHEATHED = """
..................
...............kk.
..............kGYk
.............k2Ggk
............k31gk.
...........k31gk..
..........k31k....
.........k31k.....
........k31k......
.....G.kYGk.......
.....YGYGk........
......GBG.........
.....LkGYG........
....Lk............
..kLk.............
.GGk..............
.gG...............
.................."""
SHIELD = """
Yk...k...kY
kGkkkYkkkGk
kYGGYYYGGYk
kG3322211Gk
kGG32G11GGk
kG3GgGgG1Gk
kG32BWB11Gk
kG3GBBBG1Gk
kGG32G11GGk
.kG32G11Gk.
.kG32211Gk.
..kG321Gk..
...kGGGk...
....kGk....
.....k....."""

def pic(text: str) -> np.ndarray:
    rows = text.strip("\n").split("\n")
    assert len({len(r) for r in rows}) == 1, [len(r) for r in rows]
    out = np.zeros((len(rows), len(rows[0]), 4), np.uint8)
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c != ".":
                out[y, x] = COL[c]
    return out


def helm(row: int) -> np.ndarray:
    d = ROWS[row]
    return pic(HELMS[d]) if d in HELMS else pic(HELMS[d.replace("west", "east")])[:, ::-1]


def near(shape: tuple, at: np.ndarray, r: float) -> np.ndarray:
    yy, xx = np.mgrid[:shape[0], :shape[1]]
    return np.hypot(xx - at[0], yy - at[1]) <= r


def shift(m: np.ndarray, dx: int, dy: int) -> np.ndarray:
    out = np.zeros_like(m)
    h, w = m.shape
    out[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = m[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return out


def main() -> None:
    skel = json.loads((ROOT / "data/player/peasant_skeleton.json").read_text())
    names = skel["joints"] if "joints" in skel else skel["names"]
    J = {n: i for i, n in enumerate(names)}
    rot = np.array(Image.open(K.SRC / "hair_rotations.png").convert("RGBA"))
    heads = np.stack(np.split(rot, 8, axis=1))
    masks = []
    for head in heads:
        m = np.zeros((F, F), bool)
        m[K.HEAD] = head[K.HEAD][..., 3] > 0
        rgb = head[..., :3].astype(int)
        masks.append(m & ~((rgb.max(-1) - rgb.min(-1) < 28) & (rgb.max(-1) > 90)))
    seats: dict = {}
    for path in sorted(DIR.glob("body_*.png")):
        anim = path.stem[5:]
        body_sheet = np.array(Image.open(path).convert("RGBA"))
        out = {"helm": np.zeros_like(body_sheet)}
        nohead = np.array(Image.open(DIR / f"helmless_{anim}.png").convert("RGBA"))
        for row, d in enumerate(ROWS):
            last = None
            hel = helm(row)
            hh, hw = hel.shape[:2]
            ys, xs = np.nonzero(masks[row])
            mid, chin = (xs.min() + xs.max()) / 2.0, ys.max()
            front = d.startswith("south")
            for col in range(body_sheet.shape[1] // F):
                box = np.s_[row * F:(row + 1) * F, col * F:(col + 1) * F]
                body = body_sheet[box]
                if not body[..., 3].any():
                    continue
                pts = np.array(skel["anims"][anim][d][col], float) + [F / 2, F - 12]
                j = lambda n: pts[J[n]]
                dx, dy, _ = K.find_head(body, heads[row], masks[row], last)
                last = (dx, dy)
                # the helm: its middle on the head's, its rim at the chin
                x0, y0 = int(round(mid + dx - (hw - 1) / 2.0)), chin + dy - hh + 2
                for y in range(hh):
                    for x in range(hw):
                        if hel[y, x, 3] and 0 <= y + y0 < F and 0 <= x + x0 < F:
                            out["helm"][box][y + y0, x + x0] = hel[y, x]
                worn = out["helm"][box][..., 3] > 0
                # his head goes; the rest of him that shows is covered by the suit
                skull = shift(masks[row], dx, dy)
                for ox, oy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    skull |= shift(masks[row], dx + ox, dy + oy)
                hands = near((F, F), j("hand_r"), 3.2) | near((F, F), j("hand_l"), 3.2)
                under = nohead[box]
                skull &= (np.arange(F)[:, None] <= chin + dy + 1) & ~(hands & ~worn)
                under[skull] = 0
                yy, xx = np.nonzero(worn)
                low = yy >= yy.max() - 4
                seats.setdefault(anim, {}).setdefault(d, {})[col] = [float((xx[low].min() + xx[low].max()) / 2 + 0.5), float(yy.max() + 0.6)]
        Image.fromarray(nohead).save(DIR / f"headless_{anim}.png")
    (DIR / "source/sovereign/heads.json").write_text(json.dumps(seats, separators=(",", ":")))
    # pictures of the items
    for name, art in (("storm_sword", SWORD), ("storm_sword_sheathed", SHEATHED), ("storm_shield_held", SHIELD)):
        Image.fromarray(pic(art)).save(ITEMS / f"{name}.png")
    Image.fromarray(np.pad(pic(SHIELD), ((0, 1), (2, 3), (0, 0)))).save(ITEMS / "storm_shield.png")
    # the SpriteFrames: the helmless one, with these sheets
    text = (FRAMES / "helmless_frames.tres").read_text().replace("paperdoll/helmless_", "paperdoll/headless_")
    (FRAMES / "headless_frames.tres").write_text(re.sub(r' uid="uid://[a-z0-9]+"', "", text))


if __name__ == "__main__":
    main()
