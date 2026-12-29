#!/usr/bin/env python3
"""The storm knight's gear: black steel, old gold and blue storm-stones, for every clip the knight has.

The look follows two OpenArt sheets (paperdoll/source/storm/, SOURCE.md); they are a guide only: everything here is drawn
at the game's own size.
  helm    a closed helm drawn by hand from five sides (HELMS; the other three mirrored), seated on his head in every frame
          the way tools/make_knight_helm.py seats the knight's
  plate, greaves   the knight's breastplate and greaves are the cut; steel and cloth get their own colours, and gold is
          laid where it belongs on each frame: the pauldrons' rims, cuffs, belt, knee caps and the skirt's hem, found from
          the joints of the skeleton. What the knight leaves bare (hands, thighs) is covered: the suit is closed.
Writes storm_helm_*, storm_chest_*, storm_legs_* and headless_* (the body with no head: a closed helm hides all of it,
ItemData.hides_head), the item pictures, and the SpriteFrames. Run after adding or changing any body_* clip:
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
PAL = {"k": "0c0e16", "0": "141823", "1": "222938", "2": "343e51", "3": "50607a", "4": "8494ac",
       "g": "5e451f", "G": "a87f38", "Y": "e2c072", "b": "1c4fae", "B": "3f9cf2", "W": "cdeeff",
       "w": "5d6a80", "h": "a3b0c2", "L": "3a2a20", "l": "5a4230"}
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
PLATE = """
...kk......kk...
..k33k0000k32k..
.k3432kggk3322k.
.k332Gk22kG221k.
kGG2GG3332GG2GGk
.kGGk34GG32kGGk.
.k2kk3GBWG2kk2k.
..kk.33GG32.kk..
.....k3322k.....
.....k2222k.....
....kGGYGGGk....
....k1kGGk1k....
....k21gg11k....
...k211gg110k...
...kGGGkkGGGk...
................"""
GREAVES = """
................
...kkkkkkkkkk...
...kGGGYYGGGk...
...k111gg110k...
..k1111gg1100k..
..k111gkkg110k..
..kGGGk..kGGGk..
...kYYk..kYGk...
...kGGk..kGGk...
...k32k..k21k...
...k32k..k21k...
...k32k..k21k...
..k332k..k221k..
.k3321k..k2110k.
.kkkkkk..kkkkkk.
................"""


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


def lum(px: np.ndarray) -> np.ndarray:
    return px[..., :3].astype(int).sum(-1) // 3


def steel(px: np.ndarray, cloth: str = "") -> np.ndarray:
    """The knight's steel in black: his five greys to ours. Cloth and outlines (navy) go nearly black."""
    out = np.zeros_like(px)
    on = px[..., 3] > 0
    v = lum(px)
    blue = px[..., 2].astype(int) - px[..., 0] > 26
    for lo, c in ((0, "0"), (92, "1"), (118, "2"), (160, "3"), (205, "4")):
        out[on & (v >= lo)] = COL[c]
    out[on & (v < 80)] = COL["k"]
    inner = on & shift(on, 1, 0) & shift(on, -1, 0) & shift(on, 0, 1) & shift(on, 0, -1)
    out[inner & blue] = COL["1"] # the gorget
    if cloth:
        out[on & blue] = COL[cloth]
    return out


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
    bare = 0
    for path in sorted(DIR.glob("body_*.png")):
        anim = path.stem[5:]
        body_sheet = np.array(Image.open(path).convert("RGBA"))
        src = {p: np.array(Image.open(DIR / f"knight_{p}_{anim}.png").convert("RGBA")) for p in ("chest", "legs")}
        out = {p: np.zeros_like(body_sheet) for p in ("helm", "chest", "legs")}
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
                # the chest and the legs, in black steel
                chest, legs = steel(src["chest"][box]), steel(src["legs"][box], "1")
                con, lon = chest[..., 3] > 0, legs[..., 3] > 0
                # his head goes; the rest of him that shows is covered by the suit
                skull = shift(masks[row], dx, dy)
                for ox, oy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    skull |= shift(masks[row], dx + ox, dy + oy)
                hands = near((F, F), j("hand_r"), 3.2) | near((F, F), j("hand_l"), 3.2)
                under = nohead[box]
                skull &= (np.arange(F)[:, None] <= chin + dy + 1) & ~(hands & ~worn)
                under[skull & ~con] = 0
                show = (under[..., 3] > 0) & ~con & ~lon & ~worn
                hip = (j("hip_r")[1] + j("hip_l")[1]) / 2.0
                yy = np.arange(F)[:, None] * np.ones((1, F))
                low = yy > hip + 1
                low &= ~hands
                v = lum(under)
                for m, layer in ((show & ~low, chest), (show & low, legs)):
                    layer[m] = COL["k"]
                    layer[m & (v > 70)] = COL["1"]
                    layer[m & (v > 150)] = COL["2"]
                    layer[m & (v > 205)] = COL["3"]
                bare += int(show.sum())
                con, lon = chest[..., 3] > 0, legs[..., 3] > 0
                cv, lv = lum(chest), lum(legs)
                lit = con & (cv > 34)
                gold = lambda layer, m, c: layer.__setitem__(m, COL[c])
                # pauldrons: a gold rim along the lower edge of each shoulder plate
                for s in ("r", "l"):
                    at = j(f"shoulder_{s}")
                    plate = lit & near((F, F), at + [0, .4], 2.7)
                    chest[plate & ~shift(plate, 0, 1)] = COL["4"]
                    gold(chest, plate & ~shift(plate, 0, -1), "G")
                    # the cuff: across the forearm by the hand
                    cuff = j(f"hand_{s}") * .55 + j(f"elbow_{s}") * .45
                    gold(chest, con & near((F, F), cuff, .72) & ~near((F, F), at, 3.2), "g")
                # the belt: the row over the skirt
                top = lon & ~shift(lon, 0, 1) & (np.abs(yy - hip) < 4) & (np.abs(np.arange(F)[None] - (j("hip_r")[0] + j("hip_l")[0]) / 2) < 6)
                gold(legs, top, "g")
                belt = shift(top, 0, -1) & lit & ~hands
                gold(chest, belt, "G")
                # the storm-stone at his breast
                if front or d in ("east", "west"):
                    c = (j("neck") * .45 + (j("shoulder_r") + j("shoulder_l")) * .275)
                    side = {"south": 0, "south_east": 1.5, "south_west": -1.5, "east": 2.5, "west": -2.5}[d]
                    cx, cy = int(round(c[0] + side)), int(round(c[1] + 3.5))
                    for ox, oy, k in ((0, 0, "W"), (0, -1, "Y"), (-1, 0, "B"), (1, 0, "B"), (0, 1, "b")):
                        if 0 <= cy + oy < F and 0 <= cx + ox < F and con[cy + oy, cx + ox]:
                            chest[cy + oy, cx + ox] = COL[k]
                # knee caps, and the hem of the skirt
                for s in ("r", "l"):
                    k = j(f"knee_{s}") + [0, .5]
                    gold(legs, lon & (lv > 24) & near((F, F), k, .75), "G")
                    kx, ky = int(round(k[0])), int(round(k[1])) - 1
                    if 0 <= ky < F and 0 <= kx < F and lon[ky, kx] and lv[ky, kx] > 24:
                        legs[ky, kx] = COL["Y"]
                cloth = (src["legs"][box][..., 3] > 0) & (src["legs"][box][..., 2].astype(int) - src["legs"][box][..., 0] > 26) & (yy < hip + 6)
                hem = cloth & ~shift(cloth, 0, -1) & (yy > hip + 1)
                gold(legs, hem, "g")
                out["chest"][box], out["legs"][box] = chest, legs
        for p, sheet in out.items():
            Image.fromarray(sheet).save(DIR / f"storm_{p}_{anim}.png")
        Image.fromarray(nohead).save(DIR / f"headless_{anim}.png")
    print("covered", bare, "bare pixels")
    # pictures of the items
    for name, art in (("storm_sword", SWORD), ("storm_sword_sheathed", SHEATHED), ("storm_shield_held", SHIELD),
                      ("storm_plate", PLATE), ("storm_greaves", GREAVES)):
        Image.fromarray(pic(art)).save(ITEMS / f"{name}.png")
    Image.fromarray(np.pad(pic(SHIELD), ((0, 1), (2, 3), (0, 0)))).save(ITEMS / "storm_shield.png")
    Image.fromarray(pic(HELMS["south_east"])).save(ITEMS / "storm_helm.png")
    # the SpriteFrames: the knight's own, with these sheets
    for new, old in (("storm_helm", "knight_helm"), ("storm_chest", "knight_chest"), ("storm_legs", "knight_legs"), ("headless", "helmless")):
        text = (FRAMES / f"{old}_frames.tres").read_text().replace(f"paperdoll/{old}_", f"paperdoll/{new}_")
        text = re.sub(r' uid="uid://[a-z0-9]+"', "", text)
        (FRAMES / f"{new}_frames.tres").write_text(text)


if __name__ == "__main__":
    main()
