#!/usr/bin/env python3
"""What lives and lies in the rivers (docs/rivers.md, "Alive"). Our own drawing, but for the rocks and logs, which are the
forest's own (PixelLab) pictures sunk into the water: what is under the waterline shows through it, dim and cool.

Out: assets/art/water/things/<name>.png and things.json (size, the row the water stands at, how wide it is there),
assets/art/water/twigs.png (11x9 frames), and assets/art/critters/{duck,duck_hen,duckling,heron,kingfisher,frog}/ (frames.json as
import_critters.py makes it). Run: python3 tools/make_river_art.py [--sheet /tmp/x.png]"""
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
FOREST = ROOT / "assets/art/environment/forest"
POND = ROOT / "assets/art/environment/pond"
THINGS = ROOT / "assets/art/water/things"
CRITTERS = ROOT / "assets/art/critters"
WATER = np.array([52, 74, 72])
MOSS = [np.array(c) for c in ([44, 62, 34], [66, 88, 42], [92, 114, 54])]


def load(path, box=None):
    im = Image.open(path).convert("RGBA")
    return np.array(im.crop(box) if box else im).astype(float)


def sink(a, deep, moss=0.0, seed=1, slope=0.0):
    """Puts the lowest `deep` px of every column under water (slope: the waterline tilts)."""
    rng = np.random.default_rng(seed)
    a = a.copy()
    a[a[..., 3] < 128] = 0
    h, w = a.shape[:2]
    solid = a[..., 3] > 0
    low = np.array([np.nonzero(solid[:, x])[0].max() if solid[:, x].any() else -1 for x in range(w)])
    cols = np.nonzero(low >= 0)[0]
    base = low[cols].max()
    line = np.full(w, -1)
    for x in cols:  # the outline of its foot, flattened: rounder than the stone itself
        k = (x - cols.mean()) / max((cols.max() - cols.min()) / 2, 1)
        round_ = base - 3.0 * (1 - math.sqrt(max(1 - k * k, 0)))
        line[x] = round(min(low[x], round_) - deep + slope * (x - cols.mean()))
    lum = a[..., :3].mean(-1)
    top = np.array([np.nonzero(solid[:, x])[0].min() if solid[:, x].any() else 0 for x in range(w)])
    if moss > 0:  # a cap of it, thicker where the top is flat
        for x in cols:
            thick = moss * (5.5 + 2.5 * math.sin(x * 0.5 + seed) + rng.uniform(-1.4, 1.4)) * (1 - 0.5 * abs((x - cols.mean()) / (len(cols) / 2)))
            for y in range(top[x] + 1, min(int(top[x] + thick), line[x] - 2)):
                a[y, x, :3] = MOSS[min(int(lum[y, x] / 62), 2)] * rng.uniform(0.94, 1.06)
    for x in cols:
        for y in range(h):
            if not solid[y, x]:
                continue
            if y > line[x]:
                d = y - line[x]
                a[y, x, :3] = a[y, x, :3] * 0.34 + WATER * 0.42
                a[y, x, 3] = 0 if d > deep + 5 or ((x + y) % 2 and d > deep - 1) else 215 - 22 * d
            elif y > line[x] - 3:  # wet
                a[y, x, :3] *= 0.62 + 0.08 * (line[x] - y)
    a[..., 3] = np.clip(a[..., 3], 0, 255)
    wide = [x for x in cols if top[x] < line[x]]
    return a, {"base": int(np.max(line[wide])), "left": int(min(wide)), "right": int(max(wide)), "top": int(top[wide].min()),
               "perch": int(np.median(top[wide][len(wide) // 3: max(len(wide) * 2 // 3, len(wide) // 3 + 1)]))}


def things():
    THINGS.mkdir(parents=True, exist_ok=True)
    out = {}
    big = load(FOREST / "boulder_large.png")
    small = load(FOREST / "rock_small.png")
    s1, s2 = load(POND / "pond_stone_1.png"), load(POND / "pond_stone_2.png")
    s1[17:] = 0
    s2[15:] = 0
    stones = load(FOREST / "stones.png")
    flat = np.array(Image.fromarray(big.astype(np.uint8)).resize((29, 23), Image.NEAREST)).astype(float)
    big = np.array(Image.fromarray(big.astype(np.uint8)).resize((43, 37), Image.NEAREST)).astype(float)  # (on land it is 57 wide)
    log = np.array(Image.fromarray(load(FOREST / "log_large.png").astype(np.uint8)).resize((46, 34), Image.NEAREST)).astype(float)  # a trunk to his hip
    level = np.array(Image.fromarray(log.astype(np.uint8)).rotate(18, Image.NEAREST, expand=True)).astype(float)
    snag = np.array(Image.fromarray(load(FOREST / "branch.png").astype(np.uint8)).resize((28, 23), Image.NEAREST)).astype(float)
    for name, a, deep, moss, slope in [
            ("boulder", big, 7, 0.0, 0), ("boulder_moss", big[:, ::-1], 9, 1.0, 0), ("rock", flat, 4, 0.0, 0),
            ("rock_moss", flat[:, ::-1], 5, 0.8, 0), ("stone_1", small, 4, 0.0, 0), ("stone_2", s1, 3, 0.0, 0), ("stone_3", s2, 3, 0.0, 0),
            ("pebbles", stones, 2, 0.0, 0), ("log", log, 6, 0.6, 0), ("log_level", level, 5, 0.7, 0), ("log_flat", level[:, ::-1], 8, 1.0, 0.05),
            ("snag", snag, 5, 0.0, 0)]:
        a = a.copy()
        a[a[..., 3] < 128] = 0
        ys, xs = np.nonzero(a[..., 3])
        a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        b, info = sink(a, deep, moss, len(out) + 3, slope)
        Image.fromarray(b.astype(np.uint8), "RGBA").save(THINGS / f"{name}.png")
        snow = b.copy()  # winter: snow lies on it
        for x in range(b.shape[1]):
            ys = np.nonzero(b[:, x, 3] > 230)[0]
            if len(ys):
                for k in range(int(3.5 + 1.8 * math.sin(x * 0.45) + (2 if name.startswith("boulder") else 0))):
                    y = ys[0] + k
                    if y < info["base"] - 3 and b[min(y, b.shape[0] - 1), x, 3] > 0:
                        snow[y, x, :3] = (206, 216, 228) if k < 3 else (156, 170, 190)
        Image.fromarray(snow.astype(np.uint8), "RGBA").save(THINGS / f"{name}_snow.png")
        out[name] = {"w": b.shape[1], "h": b.shape[0], **info}
    (THINGS / "things.json").write_text(json.dumps(out, indent=1) + "\n")


def twigs():
    """Bits of wood that drift by: two of them, four ways round each."""
    n = 8
    out = np.zeros((9, 11 * n, 4), np.uint8)
    for i in range(n):
        a = i % 4 * math.pi / 4
        size = 4.6 if i < 4 else 3.0
        for k in np.linspace(-1, 1, 40):
            x, y = 5 + k * size * math.cos(a), 4 + k * size * math.sin(a) * 0.72
            c = (112, 88, 60) if k * (1 if a < 2 else -1) < 0.1 else (86, 65, 45)
            out[round(y), 11 * i + round(x)] = (*c, 255)
        if i < 4:  # a side shoot
            for k in np.linspace(0, 1, 8):
                b = a - 0.9
                out[round(4 + 0.8 * math.sin(a) + 2.4 * k * math.sin(b) * 0.8), 11 * i + round(5 + math.cos(a) + 2.4 * k * math.cos(b))] = (98, 75, 50, 255)
    Image.fromarray(out, "RGBA").save(ROOT / "assets/art/water/twigs.png")


# ---------------------------------------------------------------- birds and the frog
# Sizes beside the knight (27 px): a duck 13 long, a duckling 6, a heron 20 tall (to his chest), a kingfisher and a frog 7-9.
# So small that every pixel is placed: a letter a colour, '.' nothing.

INKS = {
    "k": (24, 26, 28), "G": (32, 88, 62), "g": (62, 126, 84), "w": (212, 210, 198), "r": (94, 60, 46), "R": (118, 80, 58), "s": (152, 149, 142),
    "S": (184, 181, 172), "b": (96, 88, 78), "B": (118, 110, 98), "y": (204, 172, 70), "v": (62, 92, 138), "f": (74, 68, 62),
    # the heron's
    "1": (72, 82, 94), "2": (110, 122, 134), "3": (150, 160, 168), "p": (196, 200, 196), "P": (222, 224, 216), "i": (34, 38, 48), "o": (198, 156, 70), "l": (106, 92, 72),
    "z": (150, 166, 164),
    # the kingfisher's
    "u": (24, 82, 124), "U": (40, 126, 168), "c": (100, 194, 208), "t": (196, 104, 50), "T": (218, 142, 74),
    # the frog's
    "n": (44, 62, 34), "m": (82, 112, 50), "M": (122, 152, 70), "e": (206, 176, 84), "x": (168, 172, 116),
}
HEN = {"G": (104, 80, 54), "g": (138, 110, 76), "w": (128, 100, 68), "r": (104, 78, 52), "R": (134, 104, 70), "s": (112, 86, 60), "S": (140, 112, 78),
       "b": (80, 60, 42), "B": (104, 82, 58), "y": (170, 116, 58), "f": (66, 50, 36)}
CHICK = {"G": (120, 92, 46), "g": (212, 180, 96), "s": (196, 162, 82), "b": (104, 80, 46), "y": (92, 72, 50)}


def paint(rows, inks=None, cell=18, foot=None):
    """Rows of letters on a cell, middle over middle; the last row stands on `foot`."""
    a = np.zeros((cell, cell, 4), np.uint8)
    rows = [r for r in rows.strip("\n").split("\n")]
    w = max(len(r) for r in rows)
    top = (foot if foot is not None else cell - 4) - len(rows)
    left = (cell - w) // 2
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c not in ". ":
                a[top + y, left + x] = (*({**INKS, **(inks or {})}[c]), 255)
    return a


def down(a, n=1):
    b = np.zeros_like(a)
    b[n:] = a[:-n]
    return b


DUCK = """
.........kGk..
.........GgkG.
.........GGGyy
kw.......www..
.kfbBBBb.rR...
..sSSSSSBrRr..
..kssvvssrrk..
"""
DUCK_2 = """
..........kGk.
..........GgkG
..........GGyy
kw.......www..
.kfbBBBb.rR...
..sSSSSSBrRr..
..kssvvssrrk..
"""
DUCK_N = """
..kGk..
..GgG..
..GGG..
..www..
.sBBBs.
sSbBbSs
svbfbvs
.kfwfk.
"""
DUCK_S = """
..kGk..
.kGgGk.
..GyG..
..wyw..
.sRRRs.
sSrRrSs
.srrrs.
"""
DIP = ["""
....kf....
...kwwk...
..ksSSsk..
..sSSSss..
""", """
....kk....
....ffk...
...kwwk...
..ksSSsk..
..sSSSss..
""", """
....fk....
...kffk...
...kwwk...
..ksSSsk..
..sSSSss..
"""]
FLY = ["""
.....ff.........
.....fbf........
.....fvbf.......
......wbbf......
kw....sbBb....kk
.kfbBBBBBrRwGGgyy
...sSSSSsrrwGG..
""", """
................
....kffbf.......
.....vvbbf......
kw....wbBb....kk
.kfbBBBBBrRwGGgyy
...sSSSSsrrwGG..
""", """
kw............kk
.kfbBBBBBrRwGGgyy
...sSbbbsrrwGG..
.....wbbf.......
.....vbf........
.....ff.........
""", """
kw............kk
.kfbbbbbBrRwGGgyy
...swvvbfrrwGG..
................
"""]
CHICK_E = """
...gG.
...ggy
bbbgg.
.sssg.
"""
CHICK_N = """
.GG.
.bb.
bbbb
.ss.
"""
CHICK_S = """
.gg.
.yg.
sggs
.ss.
"""

# the heron: neck and head, then the body, then the legs in the water
H_UP = """
...........iii....
.........iiPkPoooo
...........Ppp....
..........pP......
..........pP......
...........pP.....
...........pP.....
..........pP......
"""
H_LOW = """
............iii...
..........iiPkPooo
............pP....
...........pP.....
..........ppP.....
"""
H_AIM = """
.............iii..
...........iiPkPooo
..........ppPP....
.........ppp......
"""
H_BODY = """
.....2333ppP......
...1223332pP......
.i11222222p.......
iii11111112.......
..i....11.........
"""
H_DOWN = """
.....23333p.......
...1223332Ppp.....
.i11222222.pPp....
iii1111111..piP...
..i....11....ikP..
"""
LEGS = [".......l.l........\n.......l.l........\n.......l.l........\n",
        ".......l.l........\n......l..l........\n......l...l.......\n",
        ".......ll.........\n.......ll.........\n.......ll.........\n",
        ".......l.l........\n.......l..l.......\n......l....l......\n"]


def heron(up, legs=0, body=H_BODY, fish=False, inwater=False):
    rows = (up.strip("\n") + "\n" if up else "") + body.strip("\n") + "\n" + LEGS[legs].strip("\n")
    if inwater:  # the bill is under
        rows = rows.split("\n")
        rows[-3] = rows[-3][:14] + "oo.."
        rows[-2] = rows[-2][:15] + "oo."
        rows = "\n".join(rows)
    if fish:
        r = rows.split("\n")
        r[2] = r[2][:16] + "zP"
        r[3] = r[3][:16] + "z" + r[3][17:]
        rows = "\n".join(r)
    return paint(rows, None, 30, 25)


H_FLY = ["""
........ii...........
........i22..........
........i222.........
.........2233........
.........22333....ii.
llll...12223333p.iPkoooo
...lli1122233333ppPP...
......i1111222...p.....
""", """
.......iii...........
.......i2222.........
........i22333....ii.
llll...12223333p.iPkoooo
...lli1122233333ppPP...
......i1111222...p.....
""", """
..................ii.
llll...12233333p.iPkoooo
...lli1122222333ppPP...
......i1122222...p.....
.......122222..........
.......i222............
.......iii.............
""", """
..................ii.
llll...12222333p.iPkoooo
...lli1112222233ppPP...
......iiii1222...p.....
"""]

KING = """
..uUu....
.uUckkkk.
.uUtw....
.cutT....
.UctT....
.uutt....
.u.t.....
"""
KING_UP = """
..uUu..kk
.uUckkk..
.uUtw....
.cutT....
.UctT....
.uutt....
.u.t.....
"""
KING_FISH = KING.replace(".uUckkkk.", ".uUckkkPz").replace(".uUtw....", ".uUtw..zP")
K_FLY = ["""
....cc....
....Ucc...
uuUccUUUkk
..uttTTw..
""", """
..........
...UccU...
uuUccUUUkk
..uttTTw..
""", """
uuUUUUUUkk
..uUcTTw..
....Uc....
....u.....
""", """
uuUUUUUUkk
..uttTTw..
"""]
K_DIVE = """
.u.
uU.
UcT
UcT
uUT
.Uw
.k.
.k.
"""

FROG = """
....Mke.
..mMMMMm
.mMMMMxx
nmmMmmxn
nnn.nn.n
"""
FROG_2 = """
....Mke.
..mMMMMm
.mMMMMMx
nmmMmmxx
nnn.nn.n
"""
F_MOVE = ["""
....Mke.
..mMMMMm
.mmMMxx.
nn.mm.n.
""", """
......Mke
...mMMMMm
..mmMxx.n
nnn......
n........
""", """
......Mke
..mmMMMMm
nnmmxx..n
n.......n
""", """
....Mke.
..mMMMMm
.mMMMMxx
nmmMmmxn
nnn.nn.n
"""]


def save(name, cell, base, anims):
    folder = CRITTERS / name
    folder.mkdir(parents=True, exist_ok=True)
    for old in folder.glob("*.png"):
        old.unlink()
    for clip, frames in anims.items():
        Image.fromarray(np.concatenate(frames, axis=1), "RGBA").save(folder / f"{clip}.png")
    (folder / "frames.json").write_text(json.dumps({"cell": [cell, cell], "anims": {k: len(v) for k, v in anims.items()}, "base": base}, indent=1) + "\n")
    return anims


def birds():
    out = {}
    for name, inks in (("duck", None), ("duck_hen", HEN)):
        d = lambda t, foot=15: paint(t, inks, 20, foot)
        bob = lambda a: np.concatenate([down(a)[:15], np.zeros_like(a[15:])])  # the water stands at row 15
        a, b, n, s = d(DUCK), d(DUCK_2), d(DUCK_N), d(DUCK_S)
        out[name] = save(name, 20, 15, {
            "idle": [a, a, bob(a), bob(a), b, b], "move": [a, b, bob(b), bob(a)], "move_n": [n, n, bob(n), bob(n)], "move_s": [s, s, bob(s), bob(s)],
            "dip": [d(DIP[k]) for k in (0, 1, 2, 1, 2, 0)], "flee": [d(f, 12) for f in FLY]})
    c = lambda t: paint(t, CHICK, 20, 15)
    dip = lambda a: np.concatenate([down(a)[:15], np.zeros_like(a[15:])])
    e, n, s = c(CHICK_E), c(CHICK_N), c(CHICK_S)
    out["duckling"] = save("duckling", 20, 15, {"idle": [e, e, dip(e), dip(e)], "move": [e, dip(e)], "move_n": [n, dip(n)], "move_s": [s, dip(s)]})
    up, aim = heron(H_UP), heron(H_AIM)
    stab = heron(None, 0, H_DOWN, False, True)
    out["heron"] = save("heron", 30, 25, {
        "idle": [up] * 6 + [heron(H_LOW)] * 2, "move": [heron(H_LOW, 0), heron(H_LOW, 1), heron(H_AIM, 2), heron(H_LOW, 3)],
        "strike": [aim, aim, stab, stab, heron(H_LOW, fish=True), heron(H_UP, fish=True), heron(H_UP, fish=True), up],
        "miss": [aim, aim, stab, stab, aim, up], "flee": [paint(f, None, 30, 20) for f in H_FLY]})
    k = lambda t, foot=13: paint(t, None, 16, foot)
    fly = [k(f, 11) for f in K_FLY]
    out["kingfisher"] = save("kingfisher", 16, 13, {"idle": [k(KING)] * 5 + [k(KING_UP)] + [k(KING)] * 3 + [k(KING_UP)], "fish": [k(KING_FISH)] * 2,
                                                    "move": fly, "flee": fly, "dive": [k(K_DIVE)]})
    f = lambda t: paint(t, None, 16, 13)
    out["frog"] = save("frog", 16, 13, {"idle": [f(FROG)] * 3 + [f(FROG_2)] * 3, "move": [f(t) for t in F_MOVE]})
    return out


if __name__ == "__main__":
    things()
    twigs()
    made = birds()
    if "--sheet" in sys.argv:
        o = Image.new("RGB", (1500, 1150), (58, 80, 78))
        x = y = high = 0
        ims = [Image.open(f) for f in sorted(THINGS.glob("*.png"))] + [Image.open(ROOT / "assets/art/water/twigs.png")]
        for clips in made.values():
            ims += [Image.fromarray(np.concatenate(f[:4] if len(f) > 8 else f, axis=1), "RGBA") for f in clips.values()]
        for im in ims:
            im = im.convert("RGBA").resize((im.width * 3, im.height * 3), 0)
            if x + im.width > 1500:
                x, y, high = 0, y + high + 4, 0
            o.paste(im, (x, y), im)
            x += im.width + 6
            high = max(high, im.height)
        knight = Image.open(ROOT / "assets/art/characters/peasant/paperdoll/body_idle_south.png") if (ROOT / "assets/art/characters/peasant/paperdoll/body_idle_south.png").exists() else None
        if knight:
            o.paste(knight.crop((0, 0, 48, 48)).resize((144, 144), 0), (x, y))
        o.save(sys.argv[-1])
