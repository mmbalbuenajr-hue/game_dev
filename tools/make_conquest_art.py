#!/usr/bin/env python3
"""The figurines of Crown & Conquest (docs/conquest.md), our own drawing: small, big-headed, thick dark outline, big weapons.
Each is put together from small letter pictures (head, body) and drawn weapons, and moved by a table of poses.

Out, in assets/art/conquest/: <id>.png, 16 frames of 60x40 in a row (idle 2, walk 4, attack 4, work 2, hurt 1, fall 3), looking
right, feet on row 35; <id>_team.png, the cloth alone in three greys (the same 16 frames, then the carved one, then the mini's two),
which the board paints in the side's colour and lays over him (TEAM); <id>_carved.png, the figurine as it stands in its box, on a turned foot, light then dark: of wood, bone, iron, silver,
gold or old green glass by its rarity; <id>_mini.png, idle and striking, as it stands on the table in the town;
tiles.png (hexagons), rim.png, cloth.png, fx.png, states.png. Run: python3 tools/make_conquest_art.py [--sheet /tmp/x.png]"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parent.parent / "assets/art/conquest"
W, H, FOOT, MID = 60, 40, 35, 27
INK = (20, 16, 20)
P = {  # letter -> colour; three of a kind: dark, middle, light
    "a": (62, 74, 92), "s": (112, 130, 148), "S": (190, 206, 212), "x": (40, 46, 58),
    "k": (170, 104, 78), "K": (226, 168, 126), "L": (248, 208, 168),
    "r": (104, 24, 30), "R": (172, 44, 42), "Q": (222, 92, 66),
    "b": (32, 44, 92), "B": (56, 88, 158), "C": (112, 160, 212),
    "g": (34, 62, 38), "G": (68, 112, 52), "H": (132, 172, 74),
    "w": (142, 128, 116), "W": (212, 200, 178), "V": (246, 240, 222),
    "y": (142, 88, 30), "Y": (220, 160, 52), "Z": (252, 218, 116),
    "n": (62, 38, 28), "N": (108, 68, 42), "M": (160, 108, 66),
    "d": (30, 26, 38), "D": (54, 48, 68), "E": (88, 80, 106),
    "p": (58, 32, 78), "O": (98, 58, 122), "o": (150, 100, 172),
    "i": (90, 150, 190), "I": (164, 216, 236), "J": (232, 250, 252),
    "e": (120, 60, 24), "f": (214, 104, 36), "F": (250, 176, 72),
    "u": (104, 92, 62), "U": (156, 142, 92), "T": (200, 186, 126),
    "#": INK, "!": (240, 70, 48), "*": (150, 240, 120),
    "1": (1, 2, 3), "2": (4, 5, 6), "3": (7, 8, 9),  # what is painted in a side's colour: dark, middle, light (only while TEAM)
}
TEAM = [False]  # is the cloth being marked? Every figurine is drawn twice, plain and marked; only colours may differ
GREYS = {"1": 112, "2": 188, "3": 255}


def cloth_of(rows, how):
    """The letters of `rows` that are cloth, marked ("r>1 R>2 Q>3")."""
    return dye(rows, how) if TEAM[0] else rows


def dye(rows, how):
    """Other cloth for the same picture: "R>B r>b" turns red into blue."""
    m = {ord(x[0]): x[2] for x in how.split()} if how else {}
    return [row.translate(m) for row in rows]


class Pen:
    def __init__(self):
        self.a = np.zeros((H, W, 4), np.uint8)

    def dot(self, x, y, c):
        x, y = int(math.floor(x + 0.5)), int(math.floor(y + 0.5))
        if 0 <= x < W and 0 <= y < H:
            self.a[y, x] = (*(P[c] if isinstance(c, str) else c), 255)

    def grid(self, rows, x, y):
        for j, row in enumerate(rows):
            for i, c in enumerate(row):
                if c not in ". ":
                    self.dot(x + i, y + j, c)

    def line(self, x0, y0, x1, y1, c, wide=1):
        n = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
        for k in range(n + 1):
            x, y = x0 + (x1 - x0) * k / n, y0 + (y1 - y0) * k / n
            for o in range(wide):
                if abs(x1 - x0) > abs(y1 - y0):
                    self.dot(x, y + o, c)
                else:
                    self.dot(x + o, y, c)

    def blob(self, cx, cy, rx, ry, t):
        for y in range(H):
            for x in range(W):
                u, v = (x - cx) / rx, (y - cy) / ry
                if u * u + v * v <= 1.04:
                    light = -0.5 * u - 0.85 * v
                    self.dot(x, y, t[2 if light > 0.4 else (0 if light < -0.4 else 1)])

    def put(self, other):
        """Another drawing on top, with its own dark edge where it lies over this one."""
        solid = other.a[..., 3] > 0
        self.a[edge_of(solid) & (self.a[..., 3] > 0)] = (*INK, 255)
        self.a[solid] = other.a[solid]


def edge_of(solid):
    pad = np.pad(solid, 1)
    return (pad[:-2, 1:-1] | pad[2:, 1:-1] | pad[1:-1, :-2] | pad[1:-1, 2:]) & ~solid


def outlined(a):
    out = a.copy()
    out[edge_of(a[..., 3] > 0)] = (*INK, 255)
    return out


# ---------------------------------------------------------------- the poses
# lift: how high the body is, lean: how far forward (the head goes with it), legs: the two feet, arm: the weapon's angle
# (degrees, 0 forward, 90 up), hand: where the hand is, tip: how far he has fallen (degrees)

IDLE = [dict(), dict(lift=-1)]
WALK = [dict(legs=(-2, 2), up=(0, 0)), dict(legs=(0, 0), up=(1, 0), lift=1), dict(legs=(2, -2)), dict(legs=(0, 0), up=(0, 1), lift=1)]
STRIKE = [dict(lean=-1, arm=100, hand=(0, -4), legs=(-1, 1)), dict(lean=-2, arm=118, hand=(-1, -5), legs=(-1, 1)),
          dict(lean=3, arm=-8, hand=(4, -1), legs=(-2, 2), hit=1), dict(lean=2, arm=-35, hand=(3, 1), legs=(-2, 2))]
WORK = [dict(arm=80, hand=(1, -4), work=1), dict(arm=90, hand=(1, -6), lift=1, work=1)]
HURT = [dict(lean=-2, arm=60, hand=(-1, 0), legs=(-1, 1))]
FALL = [dict(lean=-2, tip=30, arm=70), dict(tip=65, arm=70), dict(tip=90, arm=70)]
FRAMES = IDLE + WALK + STRIKE + WORK + HURT + FALL


def weapon(kind, hx, hy, a, f):
    d = Pen()
    c, s = math.cos(math.radians(a)), -math.sin(math.radians(a))
    at = lambda k, o=0.0: (hx + c * k - s * o, hy + s * k + c * o)

    def bar(k0, k1, col, o=0.0):
        d.line(*at(k0, o), *at(k1, o), col)

    if kind in ("sword", "old_sword", "king_sword"):
        n = {"sword": 12, "old_sword": 10, "king_sword": 14}[kind]
        bar(-2, 0, "N")
        bar(3, n, "S" if kind != "old_sword" else "W")
        bar(3, n - 1, "s" if kind != "old_sword" else "w", 1)
        d.line(*at(1.6, -2), *at(1.6, 3), "Y" if kind != "old_sword" else "n")
        if kind == "king_sword":
            bar(3, n - 1, "S", -1)
            d.dot(*at(-2.5), "R")
    elif kind == "longsword":
        bar(-3, 0, "N")
        bar(3, 16, "S")
        bar(3, 14, "s", 1)
        d.line(*at(1.6, -2.4), *at(1.6, 3.4), "Y")
    elif kind == "spear":
        bar(-7, 9, "M")
        bar(10, 13, "S")
        d.line(*at(10, -1), *at(10, 1.6), "s")
    elif kind == "fork":
        bar(-7, 8, "M")
        d.line(*at(8.5, -2), *at(8.5, 2.6), "s")
        for o in (-2, 0.3, 2.6):
            bar(9, 12, "S", o)
    elif kind in ("axe", "great_axe", "halberd"):
        n = {"axe": 8, "great_axe": 11, "halberd": 13}[kind]
        bar(-3 if kind == "axe" else -7, n + 1, "N")
        wide = {"axe": 4, "great_axe": 5, "halberd": 4}[kind]
        for o in range(1, wide + 1):
            bar(n - 1.5 - o * 0.55, n + o * 0.45, "S" if o >= wide - 1 else "s", o)
        if kind == "great_axe":
            for o in range(1, wide):
                bar(n - 1.5 - o * 0.5, n + o * 0.4, "s", -o)
        if kind == "halberd":
            bar(n + 1, n + 5, "S")
            bar(n - 2, n - 1, "s", -2)
    elif kind == "sling":
        k = 7 if f.get("hit") else 5
        bar(0, k, "M")
        x, y = at(k + 1.5)
        d.blob(x, y, 1.9, 1.9, "asS")
    elif kind == "crossbow":
        bar(-3, 7, "N")
        bar(-3, 6, "M", 1)
        d.line(*at(6, -5), *at(8, 0), "s")
        d.line(*at(8, 0), *at(6, 5), "s")
        if not f.get("hit"):
            d.line(*at(6, -5), *at(2, 0), "V")
            d.line(*at(2, 0), *at(6, 5), "V")
            bar(2, 10, "S")
        else:
            d.line(*at(6, -5), *at(6, 5), "V")
    elif kind == "net":
        x, y = at(6)
        for i in range(-4, 5):
            for j in range(-4, 5):
                if i * i + j * j <= 18 and (i + j) % 2 == 0:
                    d.dot(x + i, y + j, "W" if i * i + j * j < 10 else "M")
        bar(0, 3, "M")
    elif kind == "rock":
        x, y = at(6)
        d.blob(x, y, 4.6, 4.2, "asw")
    elif kind == "bell":
        bar(-6, 6, "n")
        x, y = hx + c * 7, hy + s * 7
        d.grid([".YY.", "YZZY", "YZZY", "YYYY", ".nn."], x - 1, y + 1)
    elif kind == "knife":
        bar(-1, 1, "n")
        bar(1.5, 7, "S")
        bar(1.5, 5, "H", 1)
    elif kind == "pike":
        bar(-9, 13, "N")
        bar(-9, 13, "n", 1)
        bar(14, 18, "S")
        d.line(*at(14, -1.4), *at(14, 1.8), "s")
        d.line(*at(12, -1), *at(12, 1.6), "R")
    elif kind == "lance":
        bar(-6, 15, "V")
        bar(-6, 13, "R", 1)
        bar(16, 18, "S")
        d.line(*at(1, -2), *at(1, 3), "Y")
    elif kind == "mace":
        bar(-2, 6, "N")
        x, y = at(8, 0.3)
        d.blob(x, y, 2.6, 2.6, "asS")
        for o in ((-3, 0), (3, 0), (0, -3), (0, 3)):
            d.dot(x + o[0], y + o[1], "S")
    elif kind == "club":
        bar(-3, 5, "n")
        for o, col in ((-1.6, "M"), (-0.6, "N"), (0.4, "N"), (1.4, "n"), (2.2, "n")):
            bar(5 + abs(o) * 0.3, 14 - abs(o) * 0.5, col, o)
        for k, o in ((7, -2.4), (10, 3), (12, -2.4), (14.5, 0.4)):
            d.dot(*at(k, o), "V")
    elif kind in ("bow", "bone_bow"):
        t = "NMn" if kind == "bow" else "WVw"
        pull = f.get("pull", 0)
        for k in range(-8, 9):
            bend = 4.5 - (k * k) / 14.0
            d.dot(*at(bend, k), t[0])
            d.dot(*at(bend - 1, k), t[1] if abs(k) < 6 else t[2])
        d.line(*at(0, -8), *at(-pull, 0), "W")
        d.line(*at(-pull, 0), *at(0, 8), "W")
        if pull:
            bar(-pull, 8, "V" if kind == "bow" else "H")
            d.dot(*at(8.5), "S")
    elif kind == "crook":
        bar(-8, 9, "M")
        bar(-8, 8, "N", 1)
        for k, o in ((10, 0), (11, 1), (11, 2), (10, 3), (9, 3)):
            d.dot(*at(k, o), "Y")
    elif kind == "ice_staff":
        bar(-8, 9, "E")
        x, y = at(11)
        for r, col in ((3, "i"), (2, "I"), (1, "J")):
            for k in range(-r, r + 1):
                for j in range(-r + abs(k), r - abs(k) + 1):
                    d.dot(x + k, y + j, col)
    elif kind == "skull_staff":
        bar(-8, 8, "n")
        x, y = at(10)
        d.grid([".VVV.", "VVVVV", "V#V#V", ".VVV.", ".*.*."], x - 2, y - 3)
    elif kind == "banner":
        bar(-8, 17, "M")
        x, y = at(17)
        wave = f.get("wave", 0)
        for i in range(12):
            dy = int(round(math.sin(i * 0.7 + wave) * 1.1))
            long = 9 - (2 if i % 4 in (1, 2) and i > 8 else 0)
            for j in range(long):
                col = "R" if j not in (0, long - 1) else "Y"
                if i in (4, 5, 6) and 2 <= j <= 6 or 3 <= i <= 7 and j == 4:
                    col = "Z"
                d.dot(x - 1 - i, y + 1 + j + dy, col)
        d.dot(x, y - 1, "Z")
    elif kind == "pot":
        x, y = at(4)
        d.blob(x, y, 2.8, 2.6, "efF")
        d.dot(x, y - 3, "N")
        d.dot(x + 1, y - 4, "F")
        d.dot(x + 1, y - 5, "Z")
    elif kind == "stick":
        bar(0, 7, "M")
        d.blob(*at(8), 1.7, 1.7, "wWV")
    elif kind == "shovel":
        bar(-8, 8, "M")
        d.line(*at(-8, -2), *at(-8, 2.4), "N")
        for o in range(-2, 3):
            bar(9, 14 - abs(o), "S" if o < 1 else "s", o)
        d.dot(*at(15), "s")
    elif kind == "falcon":
        x, y = at(4)
        up = f.get("hit") or f.get("work")
        d.grid((["N....N...", "MN..NM...", ".MMNM.VY.", ".NMMMVV#Y", "..WWVVV..", ".n.WW...."] if up else ["..MMM.", ".NM#MY", ".NVVVY", "NMWVW.", "NMMWV.", "NNMVW.", ".NN.Y.", "nn...."]), x - (4 if up else 2) + (4 if f.get("hit") else 0), y - (5 if up else 8))
    elif kind in ("lantern", "censer"):
        bar(0, 5, "n")
        x, y = at(6)
        d.line(x, y, x, y + 2, "s")
        d.grid([".sss.", "sZFZs", "sFVFs", "sZFZs", ".sss."] if kind == "lantern" else ["..Y..", ".YZY.", "YyyyY", ".YYY.", "..y.."], x - 2, y + 2)
        if kind == "censer":
            for k in range(5):
                d.dot(x + math.sin(k * 1.3 + f.get("wave", 0)) * 1.6, y - k * 1.6, "W" if k < 3 else "w")
    elif kind == "flask":
        x, y = at(3)
        d.grid([".N.", ".V.", "VQV", "QRQ", "RRR"], x - 1, y - 3)
    elif kind == "saw_sword":
        bar(-2, 0, "N")
        for k in range(3, 13):
            for o in range(-1, 2 if k % 3 else 3):
                d.dot(*at(k, o), "s" if o > 0 else "S")
        for k, o in ((13, -1), (14, -1), (13, 0)):
            d.dot(*at(k, o), "a")
        d.line(*at(1.6, -3), *at(1.6, 4), "y")
    elif kind == "candle":
        bar(-8, 6, "N")
        d.line(*at(6, -2), *at(6, 3), "y")
        x, y = at(8)
        d.grid([".Z.", "ZFZ", ".F.", "WVW", "WVW", "WVV"], x - 1, y - 5)
    elif kind == "chisel":
        x, y = at(3)
        d.grid(["uUUUUUu", "UTT*TTU", "UT*T*TU", "UTT*TTU", "UT***TU", "UTTTTTU", "uuuuuuu"], x - 2, y - 4)
        bar(-2, 2, "s")
    elif kind == "handmirror":
        bar(-2, 3, "y")
        x, y = at(7)
        d.blob(x, y, 4.4, 4.4, "yYZ")
        d.blob(x, y, 3, 3, "iIJ")
        d.dot(x - 1, y - 1, "V")
    elif kind == "hammer":
        bar(-4, 7, "M")
        for o in range(-3, 4):
            bar(7, 10, "s" if o > 0 else "S", o)
    elif kind == "powder":
        x, y = at(4)
        d.blob(x, y, 3.4, 3.2, "nNM")
        d.line(x - 3, y, x + 3, y, "s")
        d.line(x, y - 4, x + 1, y - 6, "W")
        d.dot(x + 1, y - 7, "Z")
        d.dot(x + 2, y - 7, "F")
    elif kind == "vine_bow":
        for k in range(-9, 10):
            bend = 5 - (k * k) / 15.0
            d.dot(*at(bend, k), "N")
            d.dot(*at(bend - 1, k), "G" if k % 4 else "H")
            if k % 5 == 0:
                d.dot(*at(bend + 1, k), "H")
        pull = f.get("pull", 0)
        d.line(*at(0, -8), *at(-pull, 0), "*")
        d.line(*at(-pull, 0), *at(0, 8), "*")
        if pull:
            bar(-pull, 9, "G")
            d.dot(*at(9.5), "Q")
    elif kind == "palm":
        x, y = at(2)
        d.grid(["..Z.", ".ZF.", "ZFFf", ".Ff."] if not f.get("hit") else [".Z.Z.", "ZFFZ.", "FFVFZ", "ZFFZ.", ".Z.Z."], x - 1, y - 2)
    elif kind == "claws":
        for o in (-1.4, 0, 1.4):
            bar(1, 4, "V", o)
    return d


def shield(kind, x, y, how=""):
    d = Pen()
    plain = d.grid
    d.grid = lambda rows, *at: plain(cloth_of(rows, {"tower": "b>1 B>2", "round": "r>1 R>2", "kite": "r>1 R>2", "boards": "N>1 M>2"}[kind]), *at)
    if kind == "tower":
        d.grid(["..SSSSS..", ".SBBBBBS.", "SBBBZBBBs", "SBBZZZBBs", "SBBBZBBBs", "SBBBZBBBs", "SBBBZBBBs", "SbBBZBBbs", "SbBBBBBbs", ".sbbbbbs.", "..sssss.."], x - 4, y - 5)
    elif kind == "round":
        d.grid([".NNN.", "NRRRN", "NRSRN", "NRRRn", ".nnn."], x - 2, y - 2)
    elif kind == "boards":
        d.grid([".MMMMMM.", "MNMMNMMN", "MNMMNMMN", "ssssssss", "MNMMNMMN", "MNMSSMMN", "MNMSSMMN", "ssssssss", "MNMMNMMN", "nNNNNNNn"], x - 4, y - 4)
    elif kind == "kite":
        d.grid(["RRRRRR", "RYRRYR", "RRYYRR", "RRYYRR", "RYRRYR", ".RRRR.", ".rRRr.", "..rr.."], x - 3, y - 3)
    if how:
        e = Pen()
        m = {P[a]: P[b] for a, b in ((q[0], q[2]) for q in how.split())}
        for j, i in zip(*np.nonzero(d.a[..., 3])):
            c = tuple(int(v) for v in d.a[j, i, :3])
            e.dot(int(i), int(j), m.get(c, c))
        d = e
    return d


HEADS = {
    "man_at_arms": (["....SSSS....", "..sSSSSSs...", ".aSSSSSSSs..", ".asSSSSSSs..", "aassssssSSs.", ".nKLLLLSLL..", ".nKLL#LS#L..", ".nkKLLLSLK..", "..nMMnnnM...", "...nMMMM...."], -6),
    "pikeman": (["....ssss....", "...sSSSSs...", "..asSSSSSs..", "aassssssssss", ".xNKKKKKKK..", ".NNKL#LL#L..", ".NNKLLLLLL..", "..NkKLLLK...", "...kkKKk...."], -6),
    "longbowman": ([".....GGG....", "...GGHHHG...", "..GHHHHHGG..", ".gGHGGGGGG..", ".gGGkKKKKK..", ".gGGKL#LL#..", ".gGGKLLLLL..", "..gGkKLLK...", "..ggGkkk...."], -6),
    "shield_warden": (["..aSSSSSSs..", ".aSSSSSSSSs.", ".aSSSSSYSSs.", ".asSSSSYSSs.", ".a#####Y###.", ".asSSSSYSSs.", ".asS#S#Y#Ss.", ".asSSSSYSSs.", "..assssssa.."], -6),
    "lancer": (["RR..........", "QRR.sSSSs...", ".QRsSSSSSs..", "..RaSSSSSSs.", "...assssssSs", "...a######S.", "...asSSSSSs.", "....assSSs.."], -7),
    "king": (["..Z..Z..Z...", "..ZY.ZY.ZY..", "..YZYRYZYY..", "..YYYYYYYY..", ".VWKLLLLLL..", ".VVKL#LL#L..", ".VVVKLLLLL..", ".WVVVVVVVV..", "..WVVVVVV...", "...WWVVW...."], -6),
    "standard_bearer": (["...NNNNNN...", "..NMMMMMMN..", ".nNMMMMMMM..", ".nNRRRRRRR..", ".nNKLLLLLL..", ".nNKL#LL#L..", "..nKLLLLLL..", "..nkKLLLK...", "....kkKk...."], -6),
    "monk": (["....LLLL....", "..KLLLLLLK..", ".NNLLLLLLNN.", ".nNNNNNNNN..", ".nKLLLLLLL..", ".nKL#LL#LL..", "..KLLLLLLL..", "..kKLkkLK...", "...kkKKk...."], -6),
    "frost_scholar": ([".C..........", ".BCC........", "..BCCCC.....", "..bBBCCCC...", ".bBBBBBCCC..", "VVVWVVVVVVV.", ".JIKLLLLLL..", ".JIKLBLLBL..", ".JJILLLLLL..", ".IJIkKLLK...", "..IJ.kk....."], -6),
    "fire_brewer": (["...fFFFF....", "..efFFFFFf..", ".eeffffffF..", ".rrKLLLLLL..", "RrRKL#LL#L..", "R.RKLLLLLL..", "..rrkKLLK...", "..NNNNNNN...", "...nNNNn...."], -6),
    "goblin_knife": (["....RRRR....", "..rRRRRRR...", ".rRRRQQRRR..", ".rRRGGGGGG..", "HrRGHHHHHH..", "GHGGH!HH!HH.", ".GGGHHHHHHGH", "..rGHVHHVG..", "..rrGGGGg..."], -6),
    "werewolf": ([".N...N......", ".NN.NNN.....", ".nMNMMMN....", "nNMMMMMMN...", "nNMMZ#MMMMM.", "nNNMMMMMMMMx", ".nNNMMMMMMM.", ".nnNNVnVnV..", "..nnNNNN...."], -5),
    "ogre": (["...nnn......", "...uTTTTu...", "..uUTTTTTU..", ".uUTTTTTTTU.", ".uUnnnTnnnU.", "uUUT!UTT!UU.", "uUUTTTTTTTT.", ".uUTTuuuuTU.", ".uUVUUUUUVU.", "..uuUUUUUu.."], -6),
    "bone_soldier": (["...WVVVVW...", "..WVVVVVVV..", ".wWVVVVVVV..", ".wWV##VV##..", ".wWV#!VV#!..", "..wWVVV#VV..", "...wWVVVV...", "...w#V#V#..."], -6),
    "bone_archer": (["...DDDDDD...", "..DEEEEEED..", ".dDEDDDDDD..", ".dDDVVVVVV..", ".dDV##VV##..", ".dDV#*VV#*..", ".dDwVVV#VV..", "..ddwVVVV...", "..dd#V#V#..."], -6),
    "necromancer": ([".....pOO....", "...pOOooO...", "..pOOoooOO..", ".pOOOOOOOO..", ".pOO######..", ".pO#*##*#...", ".pO######O..", ".ppO##W#OO..", "..ppOOWOO...", "...pppWO...."], -6),
}
HEADS.update({
    "bare": (["...NNNNN....", "..NNNNNNNN..", ".nNNNNNNNN..", ".nNNKLLLLL..", ".nNKLLLLLL..", ".nNKL#LL#L..", "..nKLLLLLL..", "...kKLLLK...", "....kkKk...."], -6),
    "boy": (["...FF.F.....", "..FFFFFFF...", ".fFFFFFFFF..", ".fFFLLLLLL..", ".fFKLLLLLL..", "..fKL#LL#L..", "...KLLLLLL..", "...kKLkLK...", "....kkKk...."], -6),
    "straw": (["....TTTT....", "...TTTTTT...", "...RRRRRR...", "uUTTTTTTTTTU", "..nKKKKKKK..", "..nKL#LL#L..", "..nKLLLLLL..", "..MMMkkMM...", "...MMMMM...."], -6),
    "feather": (["VV..........", ".VV.RRRRR...", "..VRRRRRRR..", ".rRRRRRRRRR.", "rrrrrrrrrrrr", "..nKLLLLLL..", "..nKL#LL#L..", "..nKLLLLLL..", "...MMkkMM...", "....MMMM...."], -6),
    "mask": (["....DDDD....", "..DDEEEDDD..", ".dDEEDDDDD..", ".dDDDDDDDD..", ".dDkKKKKKK..", ".dDKL#LL#L..", ".ddRRRRRRR..", "..drRRRRR...", "...drRRR...."], -6),
    "long": (["...NNNNNN...", "..NNMNNNNN..", ".nNNNNNNNN..", ".nNNKLLLLL..", ".nNKLLLLLL..", ".nNKL#LL#L..", ".nNKLLLLLL..", ".nNnKLLLK...", ".nN..kkk....", "..n........."], -6),
    "fur_hat": (["...NMNMN....", "..NMNMNMNM..", ".nNMNMNMNN..", ".nnnnnnnnnn.", "..nKLLLLLL..", "..nKL#LL#L..", "..nKLLLLLL..", "..MMMkkMM...", "...MMMMM...."], -6),
    "sallet": (["...SSSSS....", "..SSSSSSSS..", ".sSSSSSSSSs.", ".sSSSSSSSSs.", ".as########.", ".asSSSSSSSs.", ".aassssssss.", "...KLLLLK...", "....kkKk...."], -6),
    "visor": (["....QQ......", "...RRRR.....", "..RsSSSSs...", "..sSSSSSSs..", ".asSSSSSSSs.", ".as##S##S#s.", ".asSSSSSSSs.", ".aasS#S#Ss..", "..aassss...."], -6),
    "crowned_helm": (["..Y..Y..Y...", "..YY.YY.YY..", "..YYYYYYYY..", ".asSSSSSSs..", ".as#####Ss..", ".aS#!##!#s..", ".as#####Ss..", ".aasS#S#s...", "...aasss...."], -6),
    "goblin": (["....GGGG....", "...GHHHHG...", "..GHHHHHHG..", "HGGHHHHHHGGH", "GHGHHHHHHGHG", ".GGH!HH!HG..", "..GHHHHHHH..", "..gGVHHVG...", "...ggGGg...."], -6),
    "warlord": (["V...VVV...V.", "VV.VrrrV.VV.", ".VVVrrrVVV..", "..aSSSSSSa..", "HGassssssaGH", ".GHHHHHHHG..", ".GGH!HH!HG..", "..GHHHHHHH..", "..gVHVVHV...", "...ggGGg...."], -6),
    "orc": (["...nnn......", "..nnGGGGG...", "..GGHHHHHG..", ".GGHHHHHHHG.", ".gGnnnHnnnG.", ".gGH!HHH!HG.", ".gGHHHHHHHH.", ".gGVHHHHHV..", "..gVGHHGV...", "...ggGGg...."], -6),
    "hangman": (["....DDDD....", "...DDEEDDD..", "..DDEEDDDD..", ".dDDEDDDDD..", ".dDDDDDDDD..", ".dD#VD#VD...", ".dDDDDDDDD..", ".ddDDDDDD...", "..dDDDDDD...", "...ddddd...."], -6),
    "bone_king": (["..Y..Z..Y...", "..YYYZYYY...", "..YrYYYrY...", ".wWVVVVVVV..", ".wWV##VV##..", ".wWV#*VV#*..", "..wWVVV#VV..", "...wWVVVV...", "...w#V#V#..."], -6),
    "hood_skull": (["....CCCC....", "...BCCCCCB..", "..BBCCBBBB..", ".bBBVVVVVV..", ".bBV##VV##..", ".bBV#IVV#I..", ".bBwVVV#VV..", "..bbwVVVV...", "..bb#V#V#..."], -6),
    "antlers": ([".M..M...M..M", ".MM.M...M.MM", "..MMM...MMM.", "...NNNNNNN..", "..NNMMMMMN..", ".nNNKKKKKK..", ".nNKL#LL#L..", ".nNKBBLLBB..", "..nkKLLLK...", "...WkkKk...."], -6),
    "witch": ([".g..........", ".GGG........", "..GGGG......", "...gGGHG....", "..gGGGGGH...", "gGGGGGGGGGGG", ".EEKLLLLLL..", ".EEKL*LL*L..", ".EEKLLLLLL..", ".EDkKLLK....", "..D.kk......"], -6),
    "horns": (["V.........V.", "VV.......VV.", ".VVdDDDdVV..", "...DDEEDDD..", "..dDEEDDDDD.", "..dD######..", "..dD#!##!#..", "..dD######D.", "...dD####D..", "...ddDDDd..."], -6),
    "scale_hood": (["...R.R.R....", "..RRQQRRR...", ".rRQQRRRRR..", ".rRRNNNNNN..", ".rRNKLLLLL..", ".rRKL#LL#L..", ".rRKLLLLLL..", "..rrKLLLK...", "...rrkkk...."], -6),
    "flame_helm": (["...F..F.....", "..FfF.fF....", "..fFFfFf....", ".xaaaaaaa...", ".xaaaaaaaa..", ".xa######a..", ".xa#FF#FF...", ".xaaaaaaaa..", "..xxaxaxa...", "...xxaaa...."], -6),
    "ice_helm": (["....J..J....", "...JIJJIJ...", "..iIIIIIIi..", ".asSSSSSSs..", ".as######s..", ".as#II#II#..", ".asSSSSSSs..", ".aasSSSSs...", "...aasss...."], -6),
})
HEADS.update({
    "coif": (["....VVVV....", "..WVVVVVV...", ".WVVVVVVVV..", ".WVVWWWWWV..", ".WVKLLLLLL..", ".WVKL#LL#L..", ".WVKLLLLLL..", "..WkKLRLK...", "...WVVVV...."], -6),
    "hunter_hat": (["...DDDDD....", "..DEEDDDD...", "..DDDDDDD...", "..YYYZYYY...", "dDDDDDDDDDDD", ".dddddddddd.", "..nKKKKKK...", "..nKL#LL#...", "..DDDDDDD...", "...dDDDD...."], -6),
    "keeper": (["....EEEE....", "...EEEEEEE..", "..DEEDDDDD..", ".dDDKLLLLL..", ".dDKLLLLLL..", ".dDKL#LL#L..", ".dDKLLLLLL..", ".dDWWVVVWW..", "..dWVVVVW...", "...WWVVW...."], -6),
    "cowl": (["....wwww....", "..wwWWWWw...", ".nwWWWWWWw..", ".nwWWnnnnn..", ".nwWnkkkkk..", ".nwWnkKKkKK.", ".nwWnkk##k..", ".nwwnkkkkk..", "..nwwnnn....", "...nnww....."], -6),
    "broken_crown": (["..Y...Y.....", "..Y...Y..y..", ".YYY.YYY.yY.", ".yYYYYYYYYy.", ".xaaaaaaax..", ".xa#####aa..", ".xa#!##!#a..", ".xa#####aa..", ".xxa#a#aa...", "...xxaaa...."], -6),
    "sack": (["...U.T......", "...TUTT.....", "..UTTTTTT...", ".uTTTTTTTT..", ".uTT#T#T#T..", ".uTTT#TTT#..", ".uTT#T#T#T..", ".uTTTTTTTT..", "..NNNNNNN...", "...uTUTu...."], -6),
})
HEADS.update({
    "sentry": (["....sSSs....", "...sSSSSs...", "..aSSSSSSs..", "aassssssssss", ".rRnnnnnnR..", ".rRKL#LL#L..", ".rRKLLLLLL..", ".rRRkLLKRR..", "..rRRRRRR...", "...rrRRr...."], -6),
    "felt_hat": (["....MMM.....", "...MMMMM....", "..NMMMMMN...", "NNNNNNNNNNNN", "..wKKKKKK...", ".WwKL#LL#L..", ".WWKLLLLLL..", ".WVVVVVVV...", "..WVVVVVV...", "...WVVVV...."], -6),
    "candle_hood": ([".....Z......", ".....FV.....", "....WVW.....", "...eWVWe....", "..eefffffe..", ".eefKKKKKK..", ".eefKL#LL#..", ".eefLLLLLL..", "..eefkLLf...", "...eeeff...."], -6),
    "exile": (["...nn.nn....", "..nNNNNNn...", ".nNNNNNNNn..", ".nNaaaaaaa..", ".nNKLLLLLL..", ".nNKL#LL#L..", ".nnKLLLLQL..", "..nnnnnnnn..", "...nNNNNn...", "....nnn....."], -6),
    "maiden": (["..V.....V...", ".VSSSSSSSV..", "..SSSSSSSS..", ".ZYSSYSSSS..", ".ZYKLLLLLL..", ".ZYKL#LL#L..", ".ZYKLLLLLL..", ".YZkKLRLK...", ".ZY..kkk....", ".YZ.........", "..Y........."], -6),
    "wolf_hood": ([".n..n.......", ".Nn.Nn......", ".NMMNMM.....", "nNMMMMMMN...", "nNM#MMM#MN..", "nNNKKKKKKK..", "nNNKL#LL#L..", ".nNKLLLLLL..", "..nNkMMkN...", "...nMMMM...."], -6),
    "mushroom": (["....QRQQ....", "..QQRRVVRQ..", ".RVVRRVVRRR.", "RRVVRRRRRVRR", "rrrrrrrrrrrr", "..WKLLLLLL..", "..WKL#LL#L..", "..WKLLLLLL..", "..WWkLRLW...", "...Wkkk....."], -6),
    "goblin_cloth": (["....TTTT....", "...TUTTTT...", "..TTTTTTTT..", "HGGHHHHHHGGH", "GHGHHHHHHGHG", ".GGH!HH!HG..", "..GVVVVVVV..", "..gWVVVVW...", "...ggGGg...."], -6),
    "goblin_cap": (["....nNNn....", "...nNMMNN...", "..nNNNNNNn..", "HGnyyyyyynGH", "GHGHHHHHHGHG", ".GGH!HH!HG..", "..GHHHHHHH..", "..gGHVVHG...", "...ggGGg...."], -6),
    "pilgrim": (["...NNNNN....", "..NNNNNNN...", "..NNVWNNN...", "nNNNNNNNNNNN", "..nnnnnnnn..", "..DkKKKKK...", "..DkK#KK#...", "..DDwwwwww..", "..dDWwwwW...", "...dwWww...."], -6),
    "stone_hood": (["....aaaa....", "..aasssss...", ".aassSSSss..", ".assSSSSSs..", ".asaKKKKKa..", ".asKL*LL*L..", ".asKLLLLLL..", ".aaskLLLs...", "..aassssa...", "...aaaa....."], -6),
    "storm_hood": (["...BBBB.....", "..BBCCBBB...", ".bBCCBBBBB..", ".bBBVVVVV...", ".bBVKLLLLL..", ".bBVL#LL#L..", ".bBVLLLLLL..", "..bVkLLLV...", "...b.kk.V..."], -6),
    "red_mask": ([".d........d.", ".dDdDDDDdDd.", "..dDDEEDDD..", "..dDEDDDDDd.", "..dDDDDDDD..", "..dD!##!#D..", "..dRRRRRRR..", "..drRQRRQ...", "...drRRRR...", "....dddd...."], -6),
    "relic_helm": (["....HHH.....", "...HVVVH....", "..aSHHHSs...", ".aSSSSSSSs..", ".aS######s..", ".aS#*##*#s..", ".aSSSSSSSs..", ".aasS#S#s...", "..aasssa...."], -6),
    "fur_girl": (["..NMNMNMN...", ".NMNMNMNMN..", ".nNMNMNMNn..", ".eeKLLLLLL..", ".eeKL#LL#L..", ".eeKQLLLQL..", ".eekKLLLK...", ".eMMMkkMM...", "..MNMMMNM..."], -6),
    "tall_hat": ([".....p......", "....pOp.....", "...pOYOp....", "..pOYYYOp...", "..pOOYOOOp..", "..YYYYYYYY..", "..WVVVVVV...", "..WV##V##...", "..WV#*V#*...", "...WVVV#....", "...W#V#V...."], -6),
    "thorn_crown": (["n..N..n..N..", ".n.N.nN.N...", "..nNnNNnN...", ".NnNQNNQNn..", ".gGHHHHHH...", ".gGH*HH*HH..", ".gGHHHHHH...", ".gGgHRRH....", ".GG.ggg.....", ".G.........."], -6),
    "two_faced": (["....DDDD....", "..VVVDDDD...", ".VVVVVDDDD..", ".VVVVVDDDD..", ".VVLLLDKKK..", ".VVL#LD#KK..", ".VVLLLDKKK..", ".VWLLRDrK...", ".VW..Ld.D...", ".V......D..."], -6),
    "storm_helm": (["Z..........Z", ".ZZ.sSSs.ZZ.", "..ZsSSSSsZ..", "...sSSSSSs..", "...assssSSs.", "...a#Z##Z#..", "...asSSSSs..", "....assSs..."], -6),
    "stone_face": (["..uUUUUUUu..", ".uUTTTTTTUu.", ".uTTTTTTTTu.", ".uUuuuuuuUu.", ".uT*#TT*#Tu.", ".uTTTuTTTTu.", ".uUTTTTTTUu.", ".uUuTuTuTUu.", "..uuuuuuuu.."], -6),
    "marshal": (["..QQQ.......", ".QRRRSSS....", ".QRSSSSSSS..", ".RaSSYYSSSs.", ".RaSSSSSSSs.", "..aKLLLLLL..", "..aKL#LL#L..", "..aWLLLLL...", "..aWVVVVVV..", "...WWVVVV..."], -6),
    "weeper": (["....VVVV....", "..VVVVVVV...", ".WVVVVVVVV..", ".WVVWVVWVV..", ".WVLLLVLLL..", ".WVL#LL#LL..", ".WVLdLLdLL..", ".WVLdKKdL...", ".WV.KKKK.V..", ".WV......V..", "..W........."], -6),
    "leaf_hood": ([".H..H.......", "..HGH.H.....", ".GGHHHGG....", "gGHHGGGGG...", "gGGGGGGGGH..", "gGG######...", "gGG#*##*#...", "gGG######...", ".gGGG##G....", "..ggGGG....."], -6),
    "guard_skull": (["...ssss.....", "..sSSSSss...", ".aSSSSSSs...", "aassssssssss", ".wV##VV##V..", ".wV#*VV#*V..", "..WVVV#VV...", "...WV#V#V..."], -6),
})
HEADS["called_bones"] = (HEADS["bone_soldier"][0], -6)
BODIES = {
    "mail_red": ["..RRRRR..", ".sRRYRRs.", ".sRRYRRs.", ".aNNYNNa.", "..RRRRR..", "..rR.Rr.."],
    "mail_blue": [".xBBBBBx.", ".xCBBBBx.", ".xBCBBBx.", ".nNNYNNn.", "..BBBBB..", "..bB.Bb.."],
    "green": ["..GGGGG..", ".GGHGGGG.", ".gGGMGGg.", ".nNNNYNn.", "..GGGGG..", "..gG.Gg.."],
    "plate": [".sSSSSSs.", "aSSSSSSSs", "asSSSSSsa", ".aNNYNNa.", ".asSSSSa.", "..sS.Ss.."],
    "king": [".VWVWVWV.", "RRVVVVVRR", "rRRYYYRRr", "rRRYZYRRr", "rRRRYRRRr", "rrRRRRRrr"],
    "tabard": ["..RRRRR..", ".sRRZRRs.", ".sRZZZRs.", ".sRRZRRs.", "..RRRRR..", "..rR.Rr.."],
    "habit": ["..WVVVW..", ".WVVVVVW.", ".WVVYVVW.", ".wNNNNNw.", ".wWVVVWw.", ".wWVVVWw."],
    "robe_blue": ["..BVVVB..", ".BBCVBBB.", ".BBBCBBB.", ".bVVVVVb.", ".bBBBBBb.", "bbBBBBBbb"],
    "apron": ["..fFFFf..", ".ffNNNff.", ".fNMMMNf.", ".eNMMMNe.", "..NMMMN..", "..nN.Nn.."],
    "goblin": ["..RNRNR..", ".HNMMMNH.", ".GNNMNNG.", ".gNNYNNg.", "..nNNNn..", "..GG.GG.."],
    "bones": ["..WVVVW..", ".w#V#V#w.", ".wWVVVWw.", "..w#V#w..", "..nNNNn..", "..w#.#w.."],
    "bones_dark": ["..DEEED..", ".DDEDDDd.", ".d#V#V#d.", "..dNNNd..", "..dDDDd..", "..w#.#w.."],
    "robe_dark": ["..pOOOp..", ".pOOoOOp.", ".pOOYOOp.", ".pOoYoOp.", "ppOOYOOpp", "ppOOOOOpp"],
}
BODIES.update({
    "tunic": ["..MMMMM..", ".MMMMMMM.", ".NMMMMMN.", ".nnnYnnn.", "..MMMMM..", "..MM.MM.."],
    "dark": ["..DDDDD..", ".DEDDDDD.", ".dDDrDDd.", ".dnnYnnd.", "..DDDDD..", "..dD.Dd.."],
    "lord": [".aSsSsSa.", "rRSSSSSRr", "rRsSYSsRr", "rRnnYnnRr", "rRaSSSaRr", "rrRaSaRrr"],
})
RARE = ["common", "uncommon", "rare", "epic", "legendary", "mythic"]


def P_(rare, head, body, legs, kind, rest, guard=None, hc="", bc="", sc="", **more):
    return dict(rare=rare, head=head, body=body, legs=legs, weapon=kind, rest=rest, shield=guard, hc=hc, bc=bc, sc=sc, more=more)


# rarity, head, body, legs' letters, weapon, how he holds it at rest (degrees), shield; hc, bc, sc: other cloth for head, body, shield
WHO = {
    "militia": P_(0, "bare", "tunic", "NN", "spear", 82, None, bc="M>U N>u", thrust=1),
    "foot_soldier": P_(0, "man_at_arms", "mail_red", "aa", "sword", 35, "round"),
    "spearman": P_(0, "pikeman", "mail_blue", "NN", "spear", 80, "round", sc="R>B", thrust=1),
    "foot_archer": P_(0, "longbowman", "tunic", "NN", "bow", 0, hc="G>M g>N H>M", bow=1),
    "recruit_knight": P_(0, "sallet", "plate", "aa", "sword", 35),
    "shield_bearer": P_(0, "pikeman", "tunic", "NN", "mace", 60, "boards", hc="N>n"),
    "swordsman": P_(0, "bare", "mail_blue", "aa", "sword", 40, hc="N>F n>f"),
    "scout": P_(0, "long", "green", "NN", "knife", 15, hc="N>e n>n M>f", two=1),
    "slinger": P_(0, "boy", "tunic", "KK", "sling", 40),
    "axeman": P_(0, "fur_hat", "tunic", "NN", "axe", 55, bc="M>R N>r"),
    "pikeman": P_(0, "pikeman", "mail_red", "NN", "pike", 82, thrust=1),
    "peasant_levy": P_(0, "straw", "tunic", "NN", "fork", 82, bc="M>T N>u", thrust=1),
    "trapper": P_(0, "fur_hat", "green", "NN", "net", 40),
    "crossbow_recruit": P_(0, "man_at_arms", "mail_blue", "NN", "crossbow", 0, cross=1),
    "goblin_grunt": P_(0, "goblin", "goblin", "GG", "axe", 50, bc="R>N"),
    "royal_guard": P_(1, "visor", "tabard", "aa", "mace", 60, "tower"),
    "huntsman": P_(1, "feather", "green", "NN", "bow", 0, hc="R>G r>g", bow=1),
    "longswordsman": P_(1, "sallet", "mail_red", "aa", "longsword", 50),
    "battle_cleric": P_(1, "monk", "tabard", "aa", "mace", 60, bc="R>V r>W Z>R", cast=1),
    "goblin_archer": P_(1, "goblin_knife", "goblin", "GG", "bow", 0, hc="R>N r>n Q>M", bow=1),
    "goblin_spearman": P_(1, "goblin", "goblin", "GG", "spear", 80, thrust=1),
    "iron_spearman": P_(1, "shield_warden", "plate", "aa", "spear", 80, "kite", sc="R>a Y>S r>x", thrust=1),
    "mercenary": P_(1, "feather", "mail_red", "BB", "longsword", 50, hc="R>B r>b", bc="R>Y r>y"),
    "bandit_rogue": P_(1, "mask", "dark", "dd", "knife", 15, two=1),
    "halberdier": P_(1, "man_at_arms", "tabard", "aa", "halberd", 82, bc="R>B r>b", thrust=1),
    "village_champion": P_(1, "bare", "apron", "nn", "club", 55, hc="N>e n>n", bc="f>N F>M e>n"),
    "longbowman": P_(2, "longbowman", "green", "NN", "bow", 0, bow=1),
    "goblin_trickster": P_(2, "goblin_knife", "goblin", "GG", "pot", 30, hc="R>O r>p Q>o", bc="R>O"),
    "orc_warrior": P_(2, "orc", "lord", "gg", "great_axe", 55, bc="R>N r>n Y>V"),
    "battle_priest": P_(2, "battle", "habit", "nn", "crook", 88, bc="N>Y n>y", cast=1),
    "grave_knight": P_(2, "visor", "bones_dark", "ww", "old_sword", 40, "kite", hc="Q>E R>D S>w s>a", sc="R>D Y>w r>d"),
    "shield_captain": P_(2, "visor", "lord", "aa", "sword", 40, "tower", hc="Q>C R>B", bc="R>B r>b"),
    "duelist": P_(2, "long", "dark", "dd", "sword", 20, "round", hc="N>R n>r M>Q", bc="r>R", sc="R>s"),
    "herbalist": P_(2, "long", "habit", "nn", "crook", 88, hc="N>G n>g M>H", bc="W>H V>T w>G Y>R", cast=1),
    "bone_archer": P_(2, "bone_archer", "bones_dark", "WW", "bone_bow", 0, bow=1),
    "fire_acolyte": P_(2, "fire_brewer", "apron", "nn", "pot", 30),
    "shadowblade": P_(3, "mask", "robe_dark", "dd", "knife", 15, hc="R>p r>d L>* K>p", bc="p>d O>D o>E Y>*", two=1),
    "frost_knight": P_(3, "ice_helm", "plate", "aa", "longsword", 50, bc="S>I s>i Y>J", wc="S>J s>I"),
    "goblin_warlord": P_(3, "warlord", "lord", "GG", "great_axe", 55),
    "wraith": P_(3, "necromancer", "robe_dark", "", "knife", 20, hc="p>a O>s o>S W>I *>J", bc="p>a O>s o>S Y>J", ghost=1),
    "blood_reaver": P_(3, "hangman", "dark", "dd", "old_sword", 40, hc="D>R E>Q d>r", bc="D>r E>R d>d", two=1),
    "thunder_shaman": P_(3, "antlers", "habit", "nn", "ice_staff", 88, bc="W>B V>C w>b Y>Z", wc="i>y I>Y J>V", cast=1),
    "ancient_huntress": P_(3, "long", "green", "KK", "bow", 0, hc="N>W n>w M>V", bc="G>O g>p H>o N>Y", bow=1),
    "venom_witch": P_(3, "witch", "robe_dark", "pp", "skull_staff", 86, bc="p>g O>G o>H Y>O", cast=1),
    "ironclad_guardian": P_(4, "shield_warden", "plate", "aa", "mace", 60, "tower", hc="Y>Z", sc="B>s b>a", big=1),
    "crownless_king": P_(4, "king", "king", "nn", "king_sword", 50, hc="Z>N Y>M R>N V>N W>n", bc="V>D W>d R>B r>b"),
    "frost_revenant": P_(4, "hood_skull", "robe_blue", "bb", "ice_staff", 88, cast=1),
    "ember_knight": P_(4, "flame_helm", "lord", "xx", "longsword", 50, bc="S>x s>a R>e r>n Y>F a>x", wc="S>Z s>f"),
    "bone_sovereign": P_(4, "bone_king", "king", "ww", "skull_staff", 86, bc="V>V W>w R>O r>p", cast=1),
    "royal_executioner": P_(4, "hangman", "dark", "dd", "great_axe", 60, bc="E>R", big=1),
    "hollow_king": P_(5, "crowned_helm", "king", "xx", "king_sword", 50, hc="!>o Y>O", bc="V>D W>d R>p r>d Y>O Z>o", big=1),
    "dragon_warden": P_(5, "scale_hood", "lord", "aa", "pike", 82, bc="S>Y s>y", dragon=1, thrust=1),
    "herald_of_the_darkening": P_(5, "horns", "robe_dark", "dd", "bell", 70, bc="p>d O>D o>E Y>!", cast=1, big=1),
    "drummer": P_(0, "goblin", "goblin", "GG", "stick", 35, bc="R>B", drum=1),
    "watchman": P_(0, "pikeman", "tunic", "NN", "halberd", 82, bc="M>B N>b n>n", thrust=1, lamp=1),
    "field_medic": P_(0, "coif", "habit", "nn", "flask", 25, bc="W>V V>V w>W N>R n>r Y>V", bag=1),
    "falconer": P_(1, "feather", "green", "NN", "falcon", 20, hc="R>N r>n V>Q", bc="G>M g>N H>T"),
    "banner_bearer": P_(1, "man_at_arms", "tabard", "aa", "banner", 86, thrust=1),
    "grave_digger": P_(1, "straw", "dark", "dd", "shovel", 70, hc="T>D U>d u>d R>N M>k"),
    "frost_hexer": P_(2, "witch", "robe_blue", "bb", "ice_staff", 88, hc="G>B g>b H>C E>J D>I *>B", bc="V>I", cast=1),
    "witch_hunter": P_(2, "hunter_hat", "dark", "dd", "crossbow", 0, bc="r>Y", cross=1),
    "crypt_keeper": P_(3, "keeper", "robe_dark", "dd", "lantern", 60, bc="p>d O>D o>E Y>s", cast=1),
    "ashen_monk": P_(3, "cowl", "habit", "nn", "censer", 60, bc="W>w V>W w>n N>e Y>F", cast=1),
    "oathbreaker": P_(4, "broken_crown", "king", "xx", "saw_sword", 50, bc="V>a W>x R>r r>d Y>y Z>y", big=1),
    "town_sentry": P_(0, "sentry", "mail_blue", "NN", "spear", 80, "tower", sc="B>R b>r Z>V", thrust=1),
    "woodcutter": P_(0, "bare", "tunic", "NN", "great_axe", 55, hc="N>f n>e M>F K>f k>e", bc="M>G N>g"),
    "herdsman": P_(0, "felt_hat", "tunic", "NN", "crook", 86, bc="M>U N>u", cast=1),
    "bone_servant": P_(0, "bone_soldier", "tunic", "ww", "old_sword", 40, bc="M>D N>d"),
    "goblin_netter": P_(0, "goblin", "goblin", "GG", "net", 40, bc="R>B"),
    "candle_keeper": P_(0, "candle_hood", "habit", "nn", "candle", 86, bc="W>f V>f w>e N>n Y>Z", cast=1),
    "exiled_soldier": P_(0, "exile", "mail_red", "nn", "sword", 35, bc="R>n Y>w r>n", sc="R>n"),
    "shieldmaiden": P_(1, "maiden", "plate", "aa", "mace", 55, "round", bc="N>R n>r", sc="N>Y R>B n>y S>V r>b"),
    "wilderness_tracker": P_(1, "wolf_hood", "tunic", "NN", "bow", 0, bow=1),
    "mushroom_keeper": P_(1, "mushroom", "habit", "nn", "crook", 88, bc="W>M V>M w>N N>G Y>Q", cast=1, bag=1),
    "goblin_alchemist": P_(1, "goblin_cloth", "goblin", "GG", "flask", 25, bc="R>T", wc="Q>H R>G V>V"),
    "skeletal_pikeman": P_(1, "guard_skull", "bones", "ww", "pike", 82, thrust=1),
    "ember_monk": P_(1, "monk", "habit", "nn", "palm", 0, hc="N>n n>n", bc="W>R V>R w>r N>y Y>Z", two=1),
    "cursed_pilgrim": P_(1, "pilgrim", "robe_dark", "nn", "crook", 88, bc="p>n O>N o>M Y>V", cast=1, bag=1),
    "stone_scribe": P_(1, "stone_hood", "habit", "nn", "chisel", 20, bc="W>s V>s w>a N>x Y>*"),
    "royal_standard_bearer": P_(2, "visor", "lord", "aa", "banner", 86, hc="Q>Z R>Y", bc="R>B r>b", wc="R>B Y>V Z>Z", thrust=1),
    "goblin_sapper": P_(2, "goblin_cap", "goblin", "GG", "powder", 25, bc="R>x"),
    "storm_archer": P_(2, "storm_hood", "mail_blue", "aa", "bow", 0, bow=1),
    "blood_hunter": P_(2, "red_mask", "dark", "dd", "knife", 15, bc="D>d E>r r>R", two=1),
    "relic_guardian": P_(2, "relic_helm", "plate", "aa", "mace", 60, "tower", sc="B>G Z>* b>g", relic=1),
    "crypt_sorcerer": P_(3, "tall_hat", "robe_dark", "pp", "skull_staff", 86, bc="Y>Z", cast=1),
    "thorn_matriarch": P_(3, "thorn_crown", "robe_dark", "pp", "crook", 88, bc="p>g O>G o>H Y>Q", wc="Y>Q M>N N>n", cast=1),
    "mirror_witch": P_(3, "two_faced", "robe_dark", "pp", "handmirror", 60, bc="p>d O>D o>V Y>I", cast=1),
    "goblin_war_engineer": P_(3, "goblin_cap", "apron", "GG", "hammer", 50, hc="y>Y", bc="f>H F>H e>G", bag=1),
    "ancient_sentinel": P_(3, "stone_face", "plate", "ww", "great_axe", 60, bc="S>U s>u a>u N>g n>g Y>*", wc="S>T s>U N>u", big=1),
    "the_last_marshal": P_(4, "marshal", "king", "aa", "king_sword", 60, bc="V>S W>s", big=1),
    "the_weeping_witch": P_(4, "weeper", "robe_dark", "", "skull_staff", 86, bc="p>a O>s o>V Y>d", wc="*>I V>V", ghost=1, cast=1),
    "the_verdant_hunter": P_(4, "leaf_hood", "green", "NN", "vine_bow", 0, bow=1),
    "called_guard": P_(0, "guard_skull", "bones_dark", "ww", "old_sword", 40, "kite", sc="R>D Y>w r>d"),
    "called_doll": P_(0, "sack", "tunic", "NN", "stick", -20, bc="M>T N>U Y>N"),
    "called_bones": P_(0, "bone_soldier", "bones", "ww", "old_sword", 40),
    "called_shade": P_(1, "horns", "robe_dark", "", "knife", 20, hc="V>d W>d", bc="p>d O>d o>D Y>!", ghost=1),
}
HEADS["battle"] = (dye(HEADS["monk"][0], "N>Y n>y"), -6)
RIDERS = {  # rarity, head's cloth, the horse's coat, its blanket, the rider's, weapon
    "light_cavalry": (1, "bare", "", "n>n N>N", "B>N C>M Y>n b>n Z>M", "B>G Z>H", "spear"),
    "royal_cavalry": (2, "lancer", "", "", "", "", "lance"),
    "black_knight": (3, "lancer", "R>D Q>E S>a s>x a>d", "n>d N>D", "B>D C>r Y>r b>d Z>R", "S>a s>x a>d B>D Z>R", "lance"),
    "bear_rider": (2, "fur_girl", "", "N>N", "B>N C>M Z>M Y>M b>n M>T", "S>M s>N a>n B>R Z>V N>n", "axe"),
    "tempest_knight": (3, "storm_helm", "", "n>b N>a", "B>s C>S Y>Z b>a Z>Z M>S", "B>b Z>Z", "lance"),
    "dread_knight": (4, "bone_soldier", "", "n>a N>w", "B>p C>* Y>* b>d Z>*", "S>a s>x a>d B>p Z>*", "old_sword"),
}
BEASTS = {  # upright: rarity, look, colours of the skin, clothes
    "moonfang": (4, "wolf", "n>a N>s M>S W>V V>V Z>!", "B>r x>d b>d"), "siege_brute": (3, "ogre", "u>g U>G T>H", ""), "stone_golem": (3, "golem", "u>a U>s T>S", ""),
    "forest_guardian": (2, "tree", "", ""), "elder_treant": (4, "tree", "G>g H>G", "big"), "ancient_treant": (5, "tree", "n>w N>W M>V G>Y H>Z g>y", "big"), "rootling": (1, "tree", "", "small"),
    "the_bone_colossus": (4, "ogre", "u>w U>W T>V n>w N>W Y>W M>V", "skull"), "the_nameless_colossus": (5, "golem", "n>g N>G M>H Y>*", "old"),
    "abyssal_behemoth": (5, "ogre", "u>b U>p T>O V>V n>d N>d !>*", "sea"),
}
CRAWLERS = {  # on four legs or eight: rarity, shape, colours
    "wolf": (1, "wolf", ""), "dire_wolf": (2, "wolf", "a>d s>D S>E"), "war_hound": (1, "hound", ""), "wild_boar": (0, "boar", ""), "plague_rat": (2, "rat", ""),
    "iron_hound": (2, "hound", "N>x M>a T>s n>x R>e r>n Y>Z #>F S>Z"), "woodland_spider": (1, "spider", ""), "giant_spider": (3, "spider", "big"), "called_spider": (0, "spider", "small"),
    "bog_crawler": (0, "bog", ""), "grave_hound": (2, "hound", "N>w M>W T>V R>D r>d Y>s S>S n>d"), "white_stag": (2, "stag", ""), "the_blackwood_wyrm": (5, "wyrm", ""), "called_ballista": (1, "ballista", ""),
}
SKINS = {"G": "GHg", "W": "VWw"}


# what is cloth on each body and head (TEAM)
RED, BLUE, GREEN, DARK, VIOLET, PALE = "r>1 R>2 Q>3", "b>1 B>2 C>3", "g>1 G>2 H>3", "d>1 D>2 E>3", "p>1 O>2 o>3", "w>1 W>2 V>3"
BODY_CLOTH = {"mail_red": RED, "mail_blue": BLUE, "green": GREEN, "king": RED, "tabard": RED, "habit": PALE, "robe_blue": BLUE, "apron": "e>1 f>2 F>3 N>2 M>3",
              "goblin": "R>2 N>2 M>3", "bones_dark": DARK, "robe_dark": VIOLET, "tunic": "N>1 M>2", "dark": DARK + " r>3", "lord": RED, "plate": "", "bones": ""}
BODY_MARKED = {"plate": [".s22222s.", "aS23222Ss", "as22222sa", ".aNNYNNa.", ".a22222a.", "..s2.2s.."],
               "bones": ["..22222..", ".w#2#V#w.", ".wWV22Ww.", "..w#V#w..", "..12221..", "..2#.#2.."]}
HEAD_CLOTH = {"longbowman": GREEN, "lancer": RED, "man_at_arms": "M>2", "standard_bearer": RED, "fire_brewer": RED, "goblin_knife": RED, "bone_archer": DARK, "necromancer": VIOLET,
              "straw": "R>2 M>2", "feather": "r>1 R>2 M>2", "mask": DARK + " r>2 R>3", "visor": RED, "warlord": "r>2", "hangman": DARK, "hood_skull": BLUE, "witch": GREEN,
              "horns": DARK, "scale_hood": RED, "coif": PALE, "hunter_hat": DARK, "keeper": DARK, "cowl": "n>1 w>2 W>3", "sentry": RED, "felt_hat": "N>1 M>2", "candle_hood": "e>1 f>2",
              "exile": "n>1 N>2", "goblin_cloth": "U>2 T>3", "goblin_cap": "n>1 N>2 M>3", "pilgrim": "n>1 N>2", "stone_hood": "a>1 s>2 S>3", "storm_hood": BLUE,
              "red_mask": DARK + " r>2 R>3 Q>3", "tall_hat": "p>1 O>2", "marshal": RED, "leaf_hood": GREEN, "king": "R>2", "bone_king": "r>2", "sack": "N>2"}


# heads with no cloth of their own get a band: {head: {row: letters}}
HEAD_BAND = {"goblin": {2: "..22222222..", 3: "HG11111111GH"}, "pikeman": {3: "112222222222"}, "guard_skull": {3: "112222222222"}, "man_at_arms": {4: "11222222222."},
             "sallet": {0: "...S222S....", 1: "..SS222SSS..", 2: ".sSS222SSSs.", 3: ".sSS111SSSs."}, "shield_warden": {0: "..aSS22SSs..", 1: ".aSSS22SSSs.", 2: ".aSSS22YSSs.", 3: ".asSS11YSSs."},
             "stone_face": {2: ".u22222222u.", 3: ".u11111111u."}, "ice_helm": {2: "..12222221.."}, "bone_soldier": {2: ".122222222.."}, "bare": {2: ".122222222.."}, "boy": {2: ".122222222.."},
             "long": {2: ".122222222.."}, "monk": {3: ".122222222.."}, "battle": {3: ".122222222.."}, "fur_hat": {3: ".1222222221."}, "fur_girl": {2: ".122222222.."}, "antlers": {5: ".122222222.."},
             "maiden": {2: "..22222222.."}, "wolf_hood": {8: "..n1k22k1...", 9: "...12222...."}, "orc": {3: ".G22222222G."}, "weeper": {3: ".W22222222.."}, "relic_helm": {3: ".a22222222s."},
             "crowned_helm": {7: ".aa222222..."}, "called_bones": {2: ".122222222.."}, "thorn_crown": {8: ".G1.222....."}, "two_faced": {3: ".V22222222.."}, "storm_helm": {3: "...2222222.."}}


def head_of(name):
    rows = cloth_of(HEADS[name][0], HEAD_CLOTH.get(name, ""))
    if TEAM[0] and name in HEAD_BAND:
        rows = ["".join(n if o not in ". #" and n in "123" else o for o, n in zip(o_, HEAD_BAND[name].get(j, o_))) for j, o_ in enumerate(rows)]
    return rows


def arm(x0, y0, x1, y1, c, hand):
    d = Pen()
    d.line(x0, y0, x1, y1, c, 2)
    d.grid([hand[0] * 2, hand[1] * 2], x1, y1)
    return d


def tint(pen, how):
    out = Pen()
    m = {P[a]: P[b] for a, b in ((q[0], q[2]) for q in how.split())}
    for j, i in zip(*np.nonzero(pen.a[..., 3])):
        c = tuple(int(v) for v in pen.a[j, i, :3])
        out.a[j, i] = (*m.get(c, c), 255)
    return out


def person(who, f):
    w_ = WHO[who]
    body, legs, kind, rest, guard, more = w_["body"], w_["legs"], w_["weapon"], w_["rest"], w_["shield"], w_["more"]
    lift, lean = f.get("lift", 0), f.get("lean", 0)
    a = f.get("arm", rest)
    hx, hy = f.get("hand", (0, 0))
    if more.get("thrust") and "hand" in f and not f.get("work") and "tip" not in f:
        a = {100: 20, 118: 15, -8: -2, -35: -4}.get(a, rest)
        hx, hy = (-3, -1) if f["lean"] < 0 else (5, -1)
    if more.get("cross"):
        a, (hx, hy) = (0, (3 if f.get("lean", 0) > 0 else 1, -1)) if "tip" not in f else (40, (0, 0))
    if more.get("bow"):
        g = dict(f)
        pull = {100: 4, 118: 6}.get(f.get("arm"), 0)
        g["pull"] = pull if not f.get("work") else 5
        a, (hx, hy) = (25, (2, -2)) if f.get("work") else (0, (3 if f.get("lean") else 1, -1))
        f = g
    if more.get("cast") and "hand" in f and not f.get("work") and "tip" not in f:
        a = {100: 95, 118: 100, -8: 50, -35: 60}.get(a, rest)
    shirt = {"mail_red": "s", "mail_blue": "B", "green": "G", "plate": "s", "king": "R", "tabard": "R", "habit": "W", "robe_blue": "B", "apron": "f",
             "goblin": "G", "bones": "W", "bones_dark": "D", "robe_dark": "O", "tunic": "M", "dark": "D", "lord": "s"}[body]
    shirt = dye(cloth_of([shirt], BODY_CLOTH[body]), w_["bc"])[0]
    hand = {"goblin": "HG", "bones": "VW", "bones_dark": "VW", "robe_dark": "VW", "plate": "Ss", "mail_red": "LK"}.get(body, "LK")
    if w_["head"] in ("goblin", "goblin_knife", "warlord", "orc"):
        hand = "HG"
    elif w_["head"] in ("bone_king", "bone_soldier", "hood_skull"):
        hand = "VW"
    elif more.get("ghost"):
        hand = shirt * 2
    arms = lambda q: q if not w_.get("wc") else q
    top = FOOT - 8 - lift
    out = Pen()
    x, y = MID + lean // 2, top
    # behind him
    if more.get("bow"):
        q = Pen()
        t = "NMQ" if kind == "bow" else "xDW"
        q.line(x - 5, y - 2, x - 4, y + 4, t[0], 2)
        for i in range(3):
            q.dot(x - 6 + i, y - 3 - (i % 2), t[2])
        out.put(q)
    if body in ("king", "lord"):
        q = Pen()
        q.grid(dye(cloth_of(["RRRR", "RRRRR", "rRRRR", "rRRRR", "rRRRRR", "rrRRRR", "rrrRRR"], RED), w_["bc"]), x - 7, y)
        out.put(q)
    if more.get("two"):
        out.put(weapon(kind, x - 4 - hx * 0.4, y + 4, 200 if not f.get("hit") else 20, f))
    far = arm(x - 2, y + 2, x - 4, y + 4, shirt, hand)
    if not guard:
        out.put(far)
    # legs (a ghost has none: a torn hem)
    if more.get("ghost"):
        q = Pen()
        q.grid(dye(cloth_of(["pOOOOOp", ".pOOOOp", ".p.OO.p", "...p..."], VIOLET), w_["bc"]), x - 3 - (f.get("legs", (0, 0))[0]) // 2, FOOT - 4 - lift)
        out.put(q)
    for k in (0, 1) if legs else ():
        q = Pen()
        lx = MID + (-3 if k == 0 else 1) + f.get("legs", (0, 0))[k]
        up = f.get("up", (0, 0))[k]
        c = legs[k]
        dark = {"a": "a", "N": "n", "n": "n", "b": "b", "G": "g", "W": "w", "w": "w", "p": "p", "g": "g", "d": "d", "x": "x", "B": "b", "K": "k"}[c]
        if TEAM[0] and c in "NnBbpgd" and w_["head"] not in ("orc",):
            c = "2" if c in "NB" else "1"  # his hose, not his boots
        q.grid([c * 2, c * 2, dark * 2 + dark], lx, FOOT - 2 - up)
        out.put(q)
    q = Pen()
    q.grid(dye(BODY_MARKED[body] if TEAM[0] and body in BODY_MARKED else cloth_of(BODIES[body], BODY_CLOTH[body]), w_["bc"]), x - 4, y)
    out.put(q)
    # what he fights with, behind the head when it is raised
    ax, ay = x + 4 + hx, y + 3 + hy
    w = weapon(kind, ax + 1, ay + 0.5, a, f)
    held = arm(x + 2, y + 2, ax, ay, shirt, hand)
    if TEAM[0] and kind == "banner":
        w = tint(w, RED)
    if more.get("wc"):
        w = tint(w, more["wc"])
    rows, dx = HEADS[w_["head"]]
    rows = dye(head_of(w_["head"]), w_["hc"])
    head = Pen()
    head.grid(rows, MID + lean + dx + 1, y - len(rows) + 2 + (1 if f.get("lift", 0) < 0 else 0))
    if 60 <= a <= 170 and not more.get("thrust"):
        out.put(w)
        out.put(head)
        out.put(held)
    elif more.get("bow"):
        out.put(head)
        if f.get("pull"):
            out.put(arm(x - 2, y + 2, ax - f["pull"] - 1, ay, shirt, hand))
        out.put(w)
        out.put(held)
    else:
        out.put(head)
        out.put(w)
        out.put(held)
    if guard:
        out.put(shield(guard, x - 3 + (2 if f.get("hit") else 0) + (4 if f.get("work") else 0) + (0 if guard in ("tower", "boards") else -1), y + (4 if guard in ("tower", "boards") else 2) - (2 if f.get("work") else 0), w_["sc"]))
    if more.get("drum"): # at his belly
        q = Pen()
        q.grid(cloth_of([".VVVV.", "VWVWVV", "RYRYRY", "RRRRRR", "YRYRYR", ".rrrr."], RED), x - 1, y + 1 + (1 if f.get("hit") else 0))
        out.put(q)
        out.put(held)
        out.put(w)
    if more.get("lamp"):
        q = Pen()
        q.grid([".s.", "sZs", "ZVZ", "sZs", ".s."], x - 7, y + 4)
        out.put(q)
    if more.get("bag"):
        q = Pen()
        q.grid(["..n.", "NMMN", "MRRM", "NMMN"], x - 7, y + 4)
        out.put(q)
    if more.get("relic"): # the old stone on his back
        q = Pen()
        q.grid(["..uUUu.", ".uUT*TU", ".uT*T*U", ".UTT*TU", ".uT*TTU", ".uUUUUu"], x - 12, y - 4)
        q.put(out)
        out = q
    if more.get("dragon"): # a small one on her shoulder
        q = Pen()
        q.grid(["....HG.", "R..HH#H", "RR.GHHh".replace("h", "H"), ".RRGHH.", "..GGH..", ".GG....", "G......"], x - 10, y - 6 - (1 if f.get("lift") else 0))
        out.put(q)
        if f.get("work"):
            q = Pen()
            q.grid([".F", "FZ", ".F"], x - 2, y - 6)
            out.put(q)
    return out


def rider(who, f):
    """He and his horse are one figurine."""
    _, head_, hc, coat, cloth_, mail, arms = RIDERS[who]
    lift, lean = f.get("lift", 0), f.get("lean", 0)
    legs, up = f.get("legs", (0, 0)), f.get("up", (0, 0))
    out = Pen()
    y = FOOT - 12 - lift
    if who == "bear_rider":
        coat = "n>n N>N"
    hop = 2 if f.get("work") else 0
    for k, (lx, c) in enumerate(((MID - 9, "n"), (MID + 6, "n"), (MID - 6, "N"), (MID + 9, "N"))):
        q = Pen()
        s = legs[k % 2] * (1 if k < 2 else -1)
        h = hop * 2 if k in (1, 3) else 0
        q.grid(dye([c * 3, c * 3, c * 2, c * 2, "nn"], coat), lx - 1 + s, FOOT - 4 - up[k % 2] - h)
        out.put(q)
    q = Pen()
    q.grid(dye(["nn.", "Nnn", ".Nn", ".Nn", "..n"], coat), MID - 14, y + 2)  # tail
    out.put(q)
    q = Pen()
    blanket = [".BBBBBBBBBBBBBBBBBB.", "BBCBBBBCBBBBCBBBBCBB", "BCZCBBCZCBBCZCBBCZCB", "BBCBBBBCBBBBCBBBBCBB", "bBBBBBBBBBBBBBBBBBBb", "bBBBBBBBBBBBBBBBBBBb", "bYbYbYbYbYbYbYbYbYbY"]
    bare_ = who in ("light_cavalry", "bear_rider")  # no cloth to the knees: a blanket under the saddle
    if bare_ and TEAM[0]:
        blanket = [row[:4] + ("1" + "2" * 8 + "1" if j < 5 else "1" * 10) + row[14:] if j < 6 else row for j, row in enumerate(blanket)]
    q.grid(dye(blanket if bare_ else cloth_of(blanket, BLUE), cloth_), MID - 10, y + 1)
    out.put(q)
    q = Pen()  # neck and head
    q.grid(["..NN..NN.....", ".NMMNNMMN....", ".NMMMMMMN....", "nNMMMMMMMN...", "nNMM#MMM#MM..", "nNMMMMMTTT##.", "nNMMMMTTTTTT.", ".nNMMMMrrrr..", ".nNNNNNV.V..."] if who == "bear_rider" else [], MID + 6, y - 5 - hop)
    if who != "bear_rider":
        q.grid(dye(dye(cloth_of(["....n.n...", "...nBnB...", "..nBBBBB..", ".nBBZBBBBB", ".nBBB#BBMM", "nBBBBBBMMn", "nBBBB..nn.", "BBBBB.....", "BBBBB....."], "" if bare_ else BLUE), cloth_), coat), MID + 5, y - 6 - hop)
    out.put(q)
    q = Pen()
    x = MID - 3 + lean // 2
    q.grid(dye(cloth_of(["..sSSSs..", ".sSSSSSs.", ".sBBZBBs.", ".aBBZBBa.", "..nNNNn.."], "B>2"), mail), x - 4, y - 4)
    q.grid(dye(["ss", "aa", "aa"], mail), x - 1, y + 1)
    out.put(q)
    rows, dx = HEADS[head_]
    rows = dye(head_of(head_), hc)
    q = Pen()
    q.grid(rows, x + lean // 2 + dx + 1, y - 3 - len(rows))
    a = f.get("arm", 65)
    if "tip" not in f:
        a = {100: 35, 118: 20, -8: -8, -35: -4, 60: 50, 80: 75, 90: 88}.get(a, a)
    hx, hy = f.get("hand", (0, 0))
    w = weapon(arms, x + 5 + max(hx, 0), y - 1 + max(hy, -2) * 0.5, a, f)
    if TEAM[0] and arms == "lance":
        w = tint(w, RED)
    if who == "tempest_knight":
        w = tint(w, "R>B V>Z")
    out.put(w if a > 45 else q)
    out.put(q if a > 45 else w)
    out.put(arm(x + 2, y - 2, x + 4 + max(hx, 0), y - 1, dye(["s"], mail)[0], "Ss" if head_ == "lancer" else ("VW" if head_ == "bone_soldier" else "LK")))
    return out


def beast(who, f):
    """Broad ones who walk upright: long arms, small legs."""
    _, kind, skin, extra = BEASTS[who]
    wolf = kind == "wolf"
    t = "nNM" if wolf else "uUT"
    lift, lean = f.get("lift", 0), f.get("lean", 0)
    a = f.get("arm", 20 if wolf else 55)
    hx, hy = f.get("hand", (0, 0))
    top = FOOT - (12 if wolf else 14) - lift
    x = MID + lean // 2
    out = Pen()
    if wolf:
        q = Pen()
        q.grid(["n..", "NN.", "nNN", ".nN"], x - 9, top + 7)
        out.put(q)
    # the far arm
    q = Pen()
    reach = 3 if f.get("hit") else 0
    q.line(x - 5, top + 2, x - 7 + reach, top + 7, t[0], 3)
    q.grid([t[1] * 3, t[1] * 3] + (["V.V"] if wolf else []), x - 7 + reach, top + 8)
    out.put(q)
    for k in (0, 1):
        q = Pen()
        lx = MID + (-5 if k == 0 else 1) + f.get("legs", (0, 0))[k]
        u = f.get("up", (0, 0))[k]
        q.grid([t[1] * 4, t[1] * 3, t[0] * 4 + ("V" if wolf else "")], lx, FOOT - 2 - u)
        out.put(q)
    q = Pen()
    if wolf:
        q.grid(["..NMMMMN...", ".NMMWWWMMN.", "nNMMWVWWMMn", "nNMMWWWWMNn", ".nNMMWWMNn.", *cloth_of([".xBBBBBBBx.", ".xBBBxBBBx.", ".bBB..xBBb."], "x>1 b>1 B>2"), "..n....n..."], x - 5, top)
    else:
        chest = ["..UTTTTTTU...", ".UTTTTTTTTTu.", "uUTnTTTTTnTTu", "uUTTTTTTTTTTu", "uUTTTTTuTTTTu", "uUUTTTTTTTTUu"]
        if TEAM[0]:  # a broad sash from the shoulder to the belt
            chest = ["..222TTTTU...", ".U222TTTTTTu.", "uUT1222TTnTTu", "uUTTT1222TTTu", "uUTTTTT1222Tu", "uUUTTTTT1222u"]
        q.grid(chest + cloth_of([".nNNNNYYNNNn.", ".nMNNNNNMNNn.", "..nNNMNNNNn.."], "n>1 N>2 M>3") + ["..uuU..uUu..."], x - 6, top)
    out.put(q)
    rows, dx = HEADS["werewolf" if wolf else "ogre"]
    if kind == "golem" and extra != "old":
        rows = ["....TTTT....", "..uTTTTTTu..", "..UTTTTTTU..", ".uUTTTTTTU..", ".uU*TTT*TU..", ".uUTTTTTTU..", "..uUuuuuU...", "...uuUUu...."]
    elif extra == "sea":
        rows = ["U..n.n.n..U.", ".U.nnnnn.U..", "..uTTTTTu...", ".uTTTTTTTT..", ".uTT!T!T!T..", ".uUTTTTTTT..", ".uVnVnVnVnV.", ".uUnnnnnnnU.", ".uVUVUVUVU..", "..uuUUUUu..."]
    elif extra == "skull":
        rows = ["n.UTTTTU.n..", "nnTTTTTTTnn.", ".uTTTTTTTU..", ".uT###T###..", ".uT#!#T#!#..", ".uTT#TTT#T..", "..uTTT#TTT..", "..uU#T#T#T..", "...uTUTUT..."]
    elif extra == "old":
        rows = ["..G.GG.H....", ".GHGGHGGG...", ".uTTTTTTTU..", ".uTTTTTTTTu.", ".uuuuuuuuuu.", ".uT**TT**TU.", ".uTTTTTTTTU.", ".uTTuuuuTTU.", "..uTTTTTTU..", "...uuuuuu..."]
    if extra == "skull":  # bones and old swords stand out of its shoulders
        q = Pen()
        for bx, by, ex, ey, c in ((-6, 1, -11, -7, "s"), (-4, 0, -6, -9, "T"), (5, 0, 9, -8, "s"), (7, 2, 12, -4, "T")):
            q.line(x + bx, top + by, x + ex, top + ey, c, 1)
        q.put(out)
        out = q
    elif extra == "old":  # a broken pillar on each shoulder, and a small tree
        q = Pen()
        q.grid(["TUTU", "uTUu", ".TU.", ".TU.", ".TU.", "uTUu"], x - 11, top - 4)
        q.grid([".TT.", "TUTU", "uTUu", ".TU.", ".TU."], x + 7, top - 3)
        q.grid([".H..", "HGH.", ".GGH", "..N."], x - 10, top - 8)
        q.put(out)
        out = q
    head = Pen()
    head.grid(rows, MID + lean + dx + (3 if wolf else 1), top - len(rows) + (4 if wolf else 3))
    ax, ay = x + 7 + hx, top + 6 + hy
    q = Pen()
    q.line(x + 4, top + 2, ax, ay, t[1], 3)
    q.grid([t[2] * 3, t[1] * 3, t[1] * 3], ax - 1, ay)
    w = weapon("claws" if wolf else ({"golem": "", "ogre": "club"}[kind] if extra not in ("sea", "skull") else ("claws" if extra == "sea" else "club")) if who != "siege_brute" or f.get("hit") else "rock", ax + 1, ay + 1, a if not wolf else (-60 if a == 20 else a), f)
    if a > 60:
        out.put(w)
        out.put(head)
    else:
        out.put(head)
        out.put(w)
    out.put(q)
    how = " ".join(x for x in (skin, extra if ">" in extra else "") if x)
    return tint(out, how) if how else out


def tree(who, f):
    """What walks out of the wood: a trunk with a face, a crown of leaves, roots for feet."""
    _, _, how, size = BEASTS[who]
    tall = {"": 0, "big": 4, "small": -5}[size]
    lift, lean = f.get("lift", 0), f.get("lean", 0)
    x, top = MID + lean // 2, FOOT - 15 - tall - lift
    out = Pen()
    up = f.get("arm", 0) > 60
    hit = f.get("hit", 0)
    q = Pen()  # the far branch
    q.line(x - 4, top + 6, x - 9 + hit * 5, top + (1 if up else 10), "n", 2)
    q.grid(["G.G", ".H."], x - 10 + hit * 5, top - (1 if up else -9))
    out.put(q)
    for k in (0, 1):
        q = Pen()
        lx = MID + (-6 if k == 0 else 1) + f.get("legs", (0, 0))[k]
        q.grid(["NNNN.", "nNNN.", "nnNNN" if k else "NnnNN"], lx, FOOT - 2 - f.get("up", (0, 0))[k])
        out.put(q)
    q = Pen()
    rows = [".NNNMMN..", ".NMMMMMN.", "nNMMMMMMN", "nN##MM##N", "nN#F" + "MM#F" + "N", "nNMMMMMMN", "nNM####MN", "nNNM##MNN", "nNMMMMMNN"]
    rows = rows + ["nNMNMMNNN"] * (4 + tall)
    q.grid(rows, x - 4, top + 1)
    q.grid(["GG", "gG"], x - 4, top + 9)
    if TEAM[0]:  # a cloth tied round the trunk, its end hanging
        q.grid(["232222232", "222222222", "111111111", "....22...", "....21..."] if size != "small" else ["222222222", "111111111"], x - 4, top + (10 if size != "small" else 8))
    out.put(q)
    wide = {"": 0, "big": 3, "small": -3}[size]
    q = Pen()  # its crown
    for (cx, cy, r) in ((-4, -1, 4), (2, -4 - wide // 2, 5), (6, 0, 4)):
        q.blob(x + cx * (1 + wide * 0.1), top + cy, r + wide * 0.5, r - 0.8 + wide * 0.4, "gGH")
    for (cx, cy) in ((-3, -2), (4, -5), (7, 0)):
        q.dot(x + cx, top + cy, "Q" if size != "small" else "F")
    out.put(q)
    q = Pen()  # the near branch
    ax, ay = (x + 10, top + 7) if hit else ((x + 8, top - 1) if up else (x + 7, top + 11))
    q.line(x + 4, top + 6, ax, ay, "N", 2)
    q.line(ax, ay, ax + 3, ay - 2, "M", 1)
    q.line(ax, ay, ax + 3, ay + 2, "M", 1)
    out.put(q)
    return tint(out, how) if how else out


def crawler(who, f):
    """What goes on four legs, or eight."""
    _, kind, how = CRAWLERS[who]
    lift, lean = f.get("lift", 0), f.get("lean", 0)
    legs, up = f.get("legs", (0, 0)), f.get("up", (0, 0))
    out = Pen()
    if kind == "spider":
        k = {"": 1.0, "big": 1.45, "small": 0.72}[how]
        x, y = MID + lean, FOOT - 6 * k - lift
        for side in (-1, 1):
            for i in range(4):
                q = Pen()
                away = (i - 1.5) * 4.2 * k
                step = legs[i % 2] * 0.7
                kx, ky = x + away * 1.2 + side * 2, y - 5 * k + abs(i - 1.5)
                q.line(x + away * 0.4, y - 1, kx, ky, "d" if side < 0 else "D")
                q.line(kx, ky, x + away * 1.9 + side * 1.5 + step, FOOT + (0 if side > 0 else -1), "d" if side < 0 else "D")
                out.put(q)
        q = Pen()
        t = {"": "nNM", "big": "dDE", "small": "nNM"}[how]
        q.blob(x - 5 * k, y - 2.5 * k, 5.2 * k, 4.4 * k, t)
        q.line(x - 7 * k, y - 4 * k, x - 4 * k, y - 4 * k, "R")
        q.line(x - 6 * k, y - 2.5 * k, x - 4 * k, y - 2.5 * k, "R")
        if TEAM[0]:  # its back is painted
            for j, half in ((-5.4, 1.6), (-4.6, 2.8), (-3.8, 3.4), (-3.0, 3.6), (-2.2, 3.4), (-1.4, 2.8)):
                q.line(x - (5 + half) * k, y + j * k, x - (5 - half) * k, y + j * k, "3" if j < -5 else "2" if j < -1.6 else "1")
        out.put(q)
        q = Pen()
        q.blob(x + 2.5 * k, y - 0.5, 3.4 * k, 2.8 * k, t)
        for (ex, ey) in ((4, -1.5), (2.5, -2)):
            q.dot(x + ex * k, y + ey * k, "!")
        q.line(x + 5 * k, y + 1, x + 6 * k, y + 3, "V")
        out.put(q)
        return out
    if kind == "bog":  # a wide wet thing, half toad, half lizard
        x, y = MID + lean, FOOT - 6 - lift
        bite = f.get("hit") or f.get("work")
        for k, lx in enumerate((x - 9, x + 3, x - 5, x + 7)):
            q = Pen()
            s_ = legs[k % 2] * (1 if k < 2 else -1)
            q.grid(["uGG", "gG.", "ggGG"] if k >= 2 else ["ggg", "gg.", "ggg"], lx + s_, FOOT - 2 - up[k % 2])
            out.put(q)
        q = Pen()
        q.line(x - 9, y + 2, x - 15, y + 4 - (1 if lift else 0), "g", 2)
        q.blob(x - 2, y, 9.5, 5, "gGH")
        for (dx_, dy_, c) in ((-7, -4, "u"), (-4, -5, "U"), (-1, -5, "u"), (2, -4, "U"), (-5, -1, "u"), (0, 1, "g"), (-8, 1, "u")):
            q.dot(x + dx_, y + dy_, c), q.dot(x + dx_ + 1, y + dy_, c)
        if TEAM[0]:
            q.grid(["..33333..", ".2222222.", "222222222", "222222222", "122222221", ".1111111."], x - 7, y - 4)
        out.put(q)
        q = Pen()
        q.grid(["..HH.HH.....", ".GHZ#HZ#G...", ".GHHHHHHHG..", "gGHHHHHHHHG.", "g##########g", "gRQQV.VQQRg.", ".gTTTTTTTT..", "..gggggg...."] if bite else ["..HH.HH.....", ".GHZ#HZ#G...", ".GHHHHHHHG..", "gGHHHHHHHHG.", "g##########.", "gTTTTTTTTTg.", ".gTTTTTTTg..", "..gggggg...."], x + 1 + (2 if bite else 0), y - 5 - (1 if f.get("work") else 0))
        out.put(q)
        return out
    if kind == "stag":
        x, y = MID - 8 + lean, FOOT - 12 - lift
        bow_ = f.get("hit", 0)
        for k, lx in enumerate((x + 1, x + 10, x + 3, x + 12)):
            q = Pen()
            s_ = legs[k % 2] * (1 if k < 2 else -1)
            c = "wW" if k >= 2 else "ww"
            q.grid([c, c, ".w", ".w", ".w", "nn"], lx + s_, FOOT - 5 - up[k % 2])
            out.put(q)
        q = Pen()
        q.grid([".VVVVVVVVVVVV.", "VVVVVVVVVVVVVV", "VVWVVVVVVVVVVV", "WVVVVWVVVVVVVW", "WWVVVVVVVVVVWW", ".wWWWWVVVVWWw."], x, y + 1)
        q.grid(["VV", "WV"], x - 1, y)
        q.dot(x + 5, y + 2, "Z"), q.dot(x + 9, y + 4, "Z"), q.dot(x + 7, y + 3, "H")
        if TEAM[0]:
            q.grid(["3333333", "2222222", "2222222", "2222222", "1111111"], x + 3, y + 1)
        out.put(q)
        q = Pen()
        hx, hy = x + 11 + bow_ * 3, y - 6 + bow_ * 5 - (2 if f.get("work") else 0)
        q.line(x + 12, y + 3, hx + 2, hy + 5, "V", 4)
        q.grid(["YY....", "VVVV..", "VV#VVV", "WVVVVn", ".WWW.."], hx, hy)
        out.put(q)
        q = Pen()
        g = "Z" if f.get("work") else "Y"
        for (x0, y0, x1, y1) in ((1, 0, -3, -4), (-3, -4, -3, -9), (-3, -6, -6, -8), (-1, -2, 1, -6), (3, 0, 6, -3), (6, -3, 8, -8), (7, -5, 10, -6), (5, -2, 5, -7)):
            q.line(hx + x0, hy + y0, hx + x1, hy + y1, g)
        q.dot(hx - 3, hy - 7, "H"), q.dot(hx + 8, hy - 5, "H")
        out.put(q)
        return out
    if kind == "wyrm":  # bark and thorns, half of it still in the ground
        x = MID + lean
        rear = 4 if f.get("arm", 0) > 60 else 0
        bite = f.get("hit") or f.get("work")
        q = Pen()  # a loop behind
        for k in range(15):
            a = math.pi * k / 14
            q.blob(x - 13 - math.cos(a) * 6, FOOT - 1 - math.sin(a) * (10 + lift), 3.0, 3.0, "123" if TEAM[0] and k in (5, 6, 7, 8) else "nNM")
        for k in (3, 6, 9, 12):
            a = math.pi * k / 14
            px, py = x - 13 - math.cos(a) * 6, FOOT - 1 - math.sin(a) * (10 + lift)
            q.line(px, py - 2, px - math.cos(a) * 2, py - 6, "V")
        out.put(q)
        q = Pen()  # the neck
        hx, hy = x + 6 + (5 if bite else 0) - rear, FOOT - 23 - lift - rear * 0.5 + (7 if f.get("hit") else 0)
        for k in range(22):
            u = k / 21
            px = (1 - u) ** 2 * (x + 1) + 2 * u * (1 - u) * (x - 9 - rear) + u * u * (hx - 1)
            py = (1 - u) ** 2 * (FOOT - 1) + 2 * u * (1 - u) * (FOOT - 14) + u * u * (hy + 4)
            q.blob(px, py, 4.6 - u * 1.2, 4.6 - u * 1.2, "123" if TEAM[0] and k in (6, 7, 8, 9, 15, 16, 17) else "nNM")
            if k % 4 == 1:
                q.line(px - 3, py - 1, px - 7, py - 3, "V")
            if k % 5 == 3:
                q.dot(px + 1, py, "H"), q.dot(px + 2, py - 1, "G")
        out.put(q)
        q = Pen()
        q.grid(["V..V........", "NV.NV.......", ".NMNMNN.....", "nNMMMMMNN...", "nNM!ZMMMMMN.", "nNMMMMMMMMMN", ".nNVnVnVnVn.", "..r.........", ".nQRRR......", ".nNMVNVNV...", "..nNNNNN...."] if bite else ["V..V........", "NV.NV.......", ".NMNMNN.....", "nNMMMMMNN...", "nNM!ZMMMMMN.", "nNMMMMMMMMMN", ".nNVnVnVnVn.", ".nNMMMMMMN..", "..nNNNNNn..."], hx - 3, hy - 3)
        q.dot(hx - 2, hy + 1, "H"), q.dot(hx, hy, "G"), q.dot(hx - 1, hy, "G")
        out.put(q)
        q = Pen()  # broken ground at its feet
        for i in range(13):
            q.grid([["uU.", "nuU"], [".U.", "nuu"]][i % 2], x - 21 + i * 2.2, FOOT - (i % 3 == 0))
        out.put(q)
        return out
    if kind == "ballista":
        x, y = MID + (-1 if f.get("hit") else 0), FOOT - 9
        for (x0, x1) in ((-8, -4), (6, 2)):
            q = Pen()
            q.line(x + x0, FOOT + 1, x + x1, y + 1, "2" if TEAM[0] else "N", 2)
            out.put(q)
        q = Pen()
        q.line(x - 9, FOOT - 1, x + 8, FOOT - 1, "1" if TEAM[0] else "n", 2)
        out.put(q)
        q = Pen()
        q.grid(cloth_of(["MMMMMMMMMMMMMMMMMMMM", "NNNNNNNNNNNNNNNNNNNN", "nnnnnnnnnnnnnnnnnnnn"], "M>3 N>2 n>1"), x - 10, y - 1)
        q.blob(x - 8, y + 1, 2.4, 2.4, "asS")
        out.put(q)
        q = Pen()
        drawn = not f.get("hit")
        q.line(x + 7, y - 9, x + 9, y - 1, "3" if TEAM[0] else "M", 2), q.line(x + 9, y, x + 7, y + 8, "2" if TEAM[0] else "N", 2)
        q.line(x + 7, y - 9, x + (-3 if drawn else 7), y - 1, "V"), q.line(x + (-3 if drawn else 7), y - 1, x + 7, y + 8, "V")
        out.put(q)
        if drawn:
            q = Pen()
            q.line(x - 4, y - 2, x + 13, y - 2, "W")
            q.grid(["S.", "SS", "S."], x + 14, y - 3)
            q.dot(x - 5, y - 3, "R"), q.dot(x - 5, y - 1, "R")
            out.put(q)
        return out
    t = {"wolf": "asS", "hound": "NMT", "boar": "nNM", "rat": "wuU"}[kind]
    high = {"wolf": 9, "hound": 9, "boar": 8, "rat": 5}[kind]
    long_ = {"wolf": 13, "hound": 12, "boar": 14, "rat": 11}[kind]
    y = FOOT - high - lift
    x = MID - 7 + lean
    leap = 2 if f.get("hit") else 0
    for k, (lx, c) in enumerate(((x + 1, t[0]), (x + long_ - 4, t[0]), (x + 3, t[1]), (x + long_ - 2, t[1]))):
        q = Pen()
        s_ = legs[k % 2] * (1 if k < 2 else -1)
        n = max(high - 5, 2)
        q.grid([c * 2] * n + [c * 3], lx + s_, FOOT - n - up[k % 2] - (leap if k in (1, 3) else 0))
        out.put(q)
    q = Pen()  # tail
    if kind == "rat":
        q.line(x - 7, y + 4, x, y + 3, "Q")
    elif kind == "boar":
        q.line(x - 2, y - 1, x, y + 1, t[0])
    else:
        q.grid([t[1] + ".", t[1] * 2, t[0] + t[1], "." + t[0]], x - 3, y - (1 if lift else 0))
    out.put(q)
    q = Pen()
    deep = {"wolf": 6, "hound": 5, "boar": 8, "rat": 5}[kind]
    for j in range(deep):
        w0 = 0 if 0 < j < deep - 1 else 1
        q.line(x + w0, y - (2 if kind == "boar" else 0) + j, x + long_ - w0, y - (2 if kind == "boar" else 0) + j, t[2] if j < 2 else (t[1] if j < deep - 2 else t[0]))
    if kind == "wolf":
        for i in range(0, long_, 3):
            q.dot(x + i, y - 1, t[1])
    elif kind == "boar":
        for i in range(2, long_ - 1, 2):
            q.dot(x + i, y - 3, "d")
    elif kind == "hound":
        for i in range(2, long_ - 3):
            q.dot(x + i, y, "R"), q.dot(x + i, y + 1, "R"), q.dot(x + i, y + 2, "r")
    elif kind == "rat":
        for i in (3, 6, 8):
            q.dot(x + i, y + 1, "G"), q.dot(x + i + 1, y + 2, "H")
    if TEAM[0]:  # a cloth over its back, with a girth under the belly
        wide_ = {"wolf": 7, "hound": 7, "boar": 8, "rat": 5}[kind]
        y0 = y - (2 if kind == "boar" else 0)
        for j in range(min(deep, 5)):
            q.line(x + 2, y0 + j, x + 1 + wide_, y0 + j, "3" if j == 0 else ("1" if j == min(deep, 5) - 1 else "2"))
    out.put(q)
    q = Pen()  # head
    bite = f.get("hit") or f.get("work")
    head = {
        "wolf": ["s..s.....", "sS.sS....", "sSSSSS...", "aSS!SSSS.", "asSSSSSSx", "aasSVnV..", ".aassss.."],
        "hound": ["NM.......", "NMMMMM...", "NMMTMMMM.", "NNM#TMMMx", "nNMMTTT..", "YYSYYnn..", ".nn......"],
        "boar": ["n.n......", "NNNN.....", "NMMMNNN..", "NMM!MMMMQ", "nNMMMMMMQ", "nNMMVMVM.", ".nnnV.V.."],
        "rat": ["Q.Q.....", "UUUU....", "UU!UUU..", "uUUUUUUQ", ".uuVuu.."],
    }[kind]
    if who == "grave_hound":
        head[2] = "NNM*TMMMx"
    q.grid(head, x + long_ - 3 + (2 if bite else 0), y - (4 if kind != "rat" else 2) - (2 if f.get("work") else 0) + (1 if f.get("hit") else 0))
    out.put(q)
    return tint(out, how) if ">" in how else out


def frame(who, i):
    f = dict(FRAMES[i])
    f["wave"] = i * 1.4
    pen = rider(who, f) if who in RIDERS else (crawler(who, f) if who in CRAWLERS else ((tree if BEASTS[who][1] == "tree" else beast)(who, f) if who in BEASTS else person(who, f)))
    if "tip" in f:
        im = Image.fromarray(pen.a, "RGBA").rotate(f["tip"], Image.NEAREST, center=(MID, FOOT - 3), translate=(int(f["tip"] / 90 * 9), int(f["tip"] / 90 * -1)))
        a = np.array(im)
        rows = np.nonzero(a[..., 3].any(1))[0]
        if len(rows) and f["tip"] >= 60:
            a = np.roll(a, FOOT - rows.max(), 0)
        pen.a = a
    return outlined(pen.a)


STUFF = [  # carved wood, polished bone, bronze and iron, silver, gold, green glass of the old ones
    [(48, 28, 18), (104, 66, 38), (152, 104, 60), (198, 148, 92), (232, 190, 132)], [(66, 50, 42), (142, 118, 96), (190, 166, 134), (224, 206, 174), (248, 238, 214)],
    [(30, 28, 32), (92, 66, 52), (134, 100, 74), (164, 142, 118), (206, 196, 178)], [(36, 42, 58), (92, 104, 126), (140, 156, 176), (190, 204, 218), (240, 248, 252)],
    [(64, 34, 12), (146, 92, 24), (202, 146, 44), (242, 198, 84), (255, 240, 170)], [(18, 26, 44), (28, 84, 92), (48, 138, 128), (108, 204, 168), (212, 255, 226)]]


def theirs(tones):
    """The other side's pieces are of the same stuff, stained dark."""
    return [tuple(int(v * k + a) for v, k, a in zip(t, (0.50, 0.40, 0.42), (6, 2, 6))) for t in tones]


def rarity_of(who):
    for table in (RIDERS, BEASTS, CRAWLERS):
        if who in table:
            return table[who][0]
    return WHO[who]["rare"]


def marked(a, plain):
    """Only the cloth, in greys, where the plain picture has something too."""
    out = np.zeros_like(a)
    for c, v in GREYS.items():
        out[(a[..., :3] == P[c]).all(-1) & (a[..., 3] > 0) & (plain[..., 3] > 0)] = (v, v, v, 255)
    return out


def team_sheet(who, frames):
    TEAM[0] = True
    marks = [marked(frame(who, i), frames[i]) for i in range(len(FRAMES))]
    TEAM[0] = False
    wood = np.roll(marks[0], -3, 0)  # as it stands on its foot
    wood[-3:] = 0
    small = np.zeros((H, 2 * (W // 3), 4), np.uint8)
    for n, i in enumerate((0, 8)):
        for y in range(H // 3):
            for x in range(W // 3):
                cell = marks[i][y * 3 + 1:y * 3 + 4, x * 3:x * 3 + 3].reshape(-1, 4)
                on = cell[cell[:, 3] > 0]
                if len(on) >= 3:
                    small[y, n * (W // 3) + x] = (*[int(on[:, 0].mean())] * 3, 255)
    return np.concatenate(marks + [wood, small], 1)


def mini(frames):
    """As it stands on the table: a third as big, strong colours."""
    out = []
    for a in (frames[0], frames[8]):
        h, w = H // 3, W // 3
        b = np.zeros((h, w, 4), np.uint8)
        for y in range(h):
            for x in range(w):
                cell = a[y * 3 + 1:y * 3 + 4, x * 3:x * 3 + 3].reshape(-1, 4)
                on = cell[cell[:, 3] > 0]
                if len(on) >= 4:
                    c = on[:, :3].astype(float)
                    col = c[(np.abs(c - np.array(INK)).sum(1) > 20)]
                    m = col.mean(0) * 1.12 if len(col) >= 2 else np.array(INK) * 1.4
                    b[y, x] = (*np.clip(m, 0, 255).astype(int), 255)
        out.append(b)
    return np.concatenate(out, 1)


def carved(a, tones):
    """The same shape cut in wood: only light and dark are left, on a turned foot."""
    out = np.zeros_like(a)
    lum = a[..., :3].astype(float) @ np.array([0.3, 0.59, 0.11])
    solid = a[..., 3] > 0
    ink = solid & (np.abs(a[..., :3].astype(int) - np.array(INK)).sum(-1) < 6)
    level = np.clip((np.clip((lum - 30) / 200.0, 0, 1) ** 0.8 * 3 + 1.4).astype(int), 1, 4)
    grain = (np.add.outer(np.arange(H) * 3, np.arange(W)) % 11) == 0
    for y in range(H):
        for x in range(W):
            if solid[y, x]:
                out[y, x] = (*(tones[0] if ink[y, x] else tones[max(level[y, x] - (1 if grain[y, x] else 0), 1)]), 255)
    out = np.roll(out, -3, 0)  # up onto its foot
    out[-3:] = 0
    cols = np.nonzero(solid[FOOT - 3:FOOT + 1].any(0))[0]
    mid, half = (cols.min() + cols.max()) / 2, max((cols.max() - cols.min()) / 2 + 1, 7)
    base = np.zeros((H, W, 4), np.uint8)
    for cy, rx, ry, t in ((FOOT + 0.8, half + 1, 2.8, (1, 2, 3)), (FOOT - 1.2, half - 0.5, 2.2, (1, 3, 4))):
        for y in range(H):
            for x in range(W):
                u, v = (x - mid) / rx, (y - cy) / ry
                if u * u + v * v <= 1.04:
                    light = -0.4 * u - 0.9 * v
                    base[y, x] = (*tones[t[2 if light > 0.4 else (0 if light < -0.4 else 1)]], 255)
    base[edge_of(base[..., 3] > 0)] = (*tones[0], 255)
    base[out[..., 3] > 0] = out[out[..., 3] > 0]
    return base


def noise(w, h, cell, seed):
    r = np.random.default_rng(seed)
    g = r.random((int(h / cell) + 3, int(w / cell) + 3))
    y, x = np.mgrid[0:h, 0:w] / cell
    i, j = y.astype(int), x.astype(int)
    f, k = y - i, x - j
    return (g[i, j] * (1 - k) + g[i, j + 1] * k) * (1 - f) + (g[i + 1, j] * (1 - k) + g[i + 1, j + 1] * k) * f


HEX = (30, 32, 24)  # wide, high, from row to row


def hexagon():
    """Which pixels of its box belong to a tile: laid row on row they fit without a gap."""
    w, h, pitch = HEX
    m = np.zeros((h, w), bool)
    for y in range(h):
        t = (y + 0.5) / 8.0 if y < 8 else ((h - y - 0.5) / 8.0 if y >= pitch else 1.0)
        half = int(math.ceil(t * w / 2.0 - 1e-6)) if t < 1 else w // 2
        m[y, w // 2 - half:w // 2 + half] = True
    return m


def tiles():
    """Three woods of tile, four of each, and a last row: the bare ring of a tile, to light it up."""
    w, h, pitch = HEX
    m = hexagon()
    out = np.zeros((h * 4, w * 4, 4), np.uint8)
    inner = m & ~edge_of(~m)
    ring2 = inner & ~edge_of(~inner)
    for tone, base in enumerate(((132, 97, 64), (116, 82, 55), (99, 69, 48))):
        for v in range(4):
            wood = noise(w, h, 3.0, 10 + v + tone * 9) * 0.35 + np.repeat(noise(1, h, 1.5, 20 + v + tone * 7), w, 1) * 0.65
            a = np.array(base, float) * (0.86 + 0.26 * np.floor(wood * 6) / 6)[..., None]
            y = np.arange(h)[:, None] * np.ones(w)
            a[inner & ~ring2 & (y < h / 2)] *= 1.2
            a[inner & ~ring2 & (y >= h / 2)] *= 0.8
            a[m & ~inner] = np.array((34, 22, 18))
            for k in range(v):
                yy, xx = 10 + (k * 5 + v * 3) % 12, 6 + (k * 9 + v * 5) % 14
                a[yy, xx:xx + 4] *= 0.8
            out[tone * h:(tone + 1) * h, v * w:(v + 1) * w] = np.concatenate([np.clip(a, 0, 255), np.where(m, 255.0, 0.0)[..., None]], 2).astype(np.uint8)
    out[3 * h:, :w][m & ~ring2] = 255
    out[3 * h:, w:2 * w][m] = 255
    Image.fromarray(out, "RGBA").save(OUT / "tiles.png")
    # the rim: dark oak with an iron band and a brass line, cut in nine; its middle is the bed the tiles lie in
    s = 36
    a = np.zeros((s, s, 4))
    a[..., :3] = np.array((70, 47, 31)) * (0.8 + 0.4 * noise(s, s, 2.2, 5))[..., None]
    a[..., 3] = 255
    for k, c in ((0, (18, 14, 12)), (1, (108, 78, 50)), (4, (40, 26, 18)), (5, (176, 132, 62)), (6, (96, 68, 34)), (10, (112, 80, 52)), (11, (20, 15, 13))):
        a[k, k:s - k, :3] = a[s - 1 - k, k:s - k, :3] = c
        a[k:s - k, k, :3] = a[k:s - k, s - 1 - k, :3] = c
    a[12:-12, 12:-12, :3] = (46, 30, 23)
    for cx in (5, s - 6):
        for cy in (5, s - 6):
            a[cy - 3:cy + 4, cx - 3:cx + 4] = (70, 62, 54, 255)
            a[cy - 2:cy + 3, cx - 2:cx + 3] = (134, 122, 104, 255)
            a[cy - 1:cy + 2, cx - 1:cx + 2] = (84, 74, 62, 255)
            a[cy - 1, cx - 1] = (214, 202, 176, 255)
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA").save(OUT / "rim.png")


def cloth():
    """The linen over the other side's rows."""
    w, h = HEX[0] * 8 + HEX[0] // 2, HEX[2] * 3 + 10
    y, x = np.mgrid[0:h, 0:w].astype(float)
    fold = 0.5 + 0.5 * np.sin(x * 0.11 + 1.6 * noise(w, h, 60, 3) + y * 0.02)
    fold = fold ** 1.6 * 0.75 + noise(w, h, 30, 4) * 0.25
    dither = np.tile(np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0, (h // 4 + 1, w // 4 + 1))[:h, :w]
    a = np.zeros((h, w, 4))
    a[..., :3] = np.array((150, 134, 112)) * (0.72 + 0.30 * np.floor(fold * 5 + dither) / 5)[..., None]
    a[((x + y) % 2 == 0), :3] *= 0.96
    a[..., 3] = 255
    edge = h - 5 + 2.0 * np.sin(x[0] * 0.19) + 1.2 * np.sin(x[0] * 0.07 + 1)
    a[y > edge[None, :]] = 0
    for i in range(w):
        e = int(edge[i])
        a[e - 8:e - 5, i, :3] = (122, 34, 36)
        a[e, i, :3] = (72, 62, 52)
        if i % 4 == 0:
            a[e:min(e + 3, h), i] = (130, 114, 94, 255)
    cx, cy = w // 2, h // 2 - 4  # a crown sewn on
    for j, row in enumerate(["#...#...#", "#...#...#", "##.###.##", "#########", "#########", ".........", "#########"]):
        for i, c in enumerate(row):
            if c == "#":
                a[cy - 7 + j * 2:cy - 5 + j * 2, cx - 9 + i * 2:cx - 7 + i * 2, :3] = (122, 34, 36)
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA").save(OUT / "cloth.png")


def book():
    """The open book of figurines: leather, brass corners, two pages of old parchment; and a page's edge while it turns."""
    w, h = 616, 326
    a = np.zeros((h, w, 4))
    leather = noise(w, h, 5, 40) * 0.5 + noise(w, h, 2, 41) * 0.5
    a[..., :3] = np.array((92, 44, 30)) * (0.7 + 0.5 * leather)[..., None]
    a[..., 3] = 255
    yy, xx = np.mgrid[0:h, 0:w]
    near = np.minimum(np.minimum(xx, w - 1 - xx), np.minimum(yy, h - 1 - yy))
    a[near == 0, :3] = (22, 12, 10)
    a[near == 1, :3] = (142, 78, 50)
    a[(near == 5), :3] = (176, 132, 62)
    a[(near == 6), :3] = (74, 34, 24)
    for cx, cy in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)):  # brass corners
        d = np.abs(xx - cx) + np.abs(yy - cy)
        k = d < 24
        a[k, :3] = np.array((184, 138, 62)) * (0.75 + 0.45 * leather[k])[..., None]
        a[(d >= 24) & (d < 26), :3] = (40, 24, 14)
        a[(d > 9) & (d < 12), :3] = (240, 206, 122)
        a[k & (near == 0), :3] = (40, 24, 14)
    for side in (0, 1):  # the pages, a few sheets thick
        x0 = 12 if side == 0 else w // 2
        x1 = w // 2 if side == 0 else w - 12
        for k in (3, 2, 1, 0):
            xa, xb = (x0 - k, x1) if side == 0 else (x0, x1 + k)
            tone = noise(xb - xa, h - 22, 60, 50 + side) * 0.6 + noise(xb - xa, h - 22, 9, 52 + side) * 0.25 + noise(xb - xa, h - 22, 1.5, 54 + side) * 0.15
            page = np.array((226, 205, 164)) * (0.86 + 0.17 * np.floor(tone * 7) / 7)[..., None]
            if k:
                page[:] = (196 - k * 14, 172 - k * 14, 130 - k * 12)
            yp, xp = np.mgrid[0:h - 22, 0:xb - xa]
            rim = np.minimum(np.minimum(yp, h - 23 - yp), (xp if side == 0 else xb - xa - 1 - xp))
            page *= (1.0 - 0.28 * np.exp(-rim / 5.0))[..., None]
            fold = (xb - xa - 1 - xp) if side == 0 else xp
            page *= (1.0 - 0.45 * np.exp(-fold / 9.0))[..., None]
            a[11 + k:11 + k + h - 22 - k, xa:xb, :3] = page[:h - 22 - k]
    r = np.random.default_rng(9)
    for _ in range(26):  # stains and worm holes
        x, y, q = r.integers(20, w - 20), r.integers(20, h - 20), r.uniform(1, 4)
        k = (xx - x) ** 2 + (yy - y) ** 2 < q * q
        a[k, :3] *= 0.9
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA").save(OUT / "book.png")
    # shut, for the menu's page
    w, h = 150, 196
    yy, xx = np.mgrid[0:h, 0:w]
    leather = noise(w, h, 5, 60) * 0.5 + noise(w, h, 2, 61) * 0.5
    a = np.zeros((h, w, 4)); a[..., 3] = 255
    a[..., :3] = np.array((104, 46, 32)) * (0.7 + 0.5 * leather)[..., None]
    near = np.minimum(np.minimum(xx, w - 1 - xx), np.minimum(yy, h - 1 - yy))
    a[near == 0, :3] = (22, 12, 10); a[near == 1, :3] = (150, 84, 56); a[near == 9, :3] = (190, 144, 70); a[near == 11, :3] = (150, 106, 50)
    a[:, :8, :3] *= 0.62; a[:, 8, :3] = (30, 16, 12)
    a[h - 6:h - 1, 9:w - 4, :3] = (206, 184, 142); a[h - 4, 9:w - 4, :3] = (150, 128, 92)
    for cx, cy in ((w - 1, 0), (w - 1, h - 1), (9, 0), (9, h - 1)):
        d = np.abs(xx - cx) + np.abs(yy - cy)
        a[(d < 20) & (xx > 8), :3] = np.array((184, 138, 62)) * 0.95
        a[(d > 7) & (d < 10) & (xx > 8), :3] = (240, 206, 122); a[(d >= 20) & (d < 22) & (xx > 8), :3] = (40, 24, 14)
    cx, cy = w // 2 + 4, 66
    d = np.hypot(xx - cx, yy - cy)
    a[d < 36, :3] = (62, 26, 20); a[(d < 36) & (d >= 34), :3] = (214, 166, 80); a[(d < 31) & (d >= 30), :3] = (150, 106, 50)
    for j, row in enumerate(["#...#...#", "##..#..##", "#.#.#.#.#", "#..###..#", "#########", "#########", ".........", "#########"]):
        for i, c in enumerate(row):
            if c == "#":
                a[cy - 20 + j * 5:cy - 15 + j * 5, cx - 22 + i * 5:cx - 17 + i * 5, :3] = (226, 178, 88) if j % 2 else (242, 200, 110)
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA").save(OUT / "book_shut.png")


def small(rows, c=12):
    a = np.zeros((c, c, 4), np.uint8)
    oy, ox = (c - len(rows)) // 2, (c - max(len(r) for r in rows)) // 2
    for j, row in enumerate(rows):
        for i, l in enumerate(row):
            if l not in ". ":
                a[oy + j, ox + i] = (*P[l], 255)
    return a


def effects():
    """Things that fly and lie (12x12; the last: falcon, splinters, bolt, green flask, silver bolt): arrow, grave arrow, ice, fire pot, dark skull, holy light, stone, roots, lightning, stink pot, net, healing cross. And the small signs of the states (9x9)."""
    fly = [["n.........", "RNNNNNNNSS", "n........."], ["d.........", "HnnnnnnnVH", "d........."], ["...J...", "..JIJ..", ".JIiIJ.", "JIiIiIJ", ".JIiIJ.", "..JIJ..", "...J..."],
           ["....Z.", "...F..", "..NNN.", ".efFFf", ".effFf", ".eefff", "..eee."], ["..*..", ".*V*.", "*V#V*", ".VVV.", ".*V*.", "..*.."], ["..Z..", "..V..", "ZVVVZ", "..V..", "..Z.."],
           [".asa.", "asSsa", "assaa", ".aaa."],
           ["..HHH..", "..HVH..", "HHHVHHH", "HVVVVVH", "HHHVHHH", "..HVH..", "..HHH.."], ["..g...g..", ".gG.g.Gg.", "gG.gGg.Gg", ".gGg.gGg.", "..g...g.."],
           ["...ZZ", "..ZZ.", ".ZZZZ", "..ZZ.", ".ZZ..", ".Z..."], ["..N..", ".gGg.", "gGHGg", "gGGGg", ".ggg."], ["W.W.W", ".W.W.", "W.W.W", ".W.W.", "W.W.W"],
           ["N.....N", "MN...NM", ".MNMNM.", "..NMV#Y", "...WW..", "...N..."], ["..V..", "VVWVV", ".W.WV", "..V.."], ["n........", "MMMMNSSSS", "n........"], ["..H..", ".HVH.", "HVVVH", ".HVH.", "..H.."], ["n........", "WWWWWVVVZ", "n........"]]
    sheet = np.concatenate([outlined_small(small(r)) for r in fly], 1)
    Image.fromarray(sheet, "RGBA").save(OUT / "fx.png")
    signs = [  # stun freeze root taunt slow poison bleed burn haste might guard
        ["..Z..", ".ZZZ.", "ZZYZZ", ".ZZZ.", ".Z.Z."], ["J.J.J", ".JIJ.", "JIJIJ", ".JIJ.", "J.J.J"], ["G..G.", ".GG.G", "G.GG.", ".G..G"], ["RR.RR", "RRRRR", "RRRRR", ".RRR.", "..R.."],
        ["CCCCC", "CCCCC", ".CCC.", "..C.."], [".HHH.", "H#H#H", "HHHHH", ".H.H."], ["..R..", ".RRR.", "RQRRR", ".RRR."], ["..F..", ".FF..", "FfFF.", "fFZFf", ".fff."],
        ["Z.Z..", ".Z.Z.", "..Z.Z", ".Z.Z.", "Z.Z.."], ["....S", "...S.", "N.S..", ".N...", "N.N.."], ["SSSSS", "SBBBS", "SBBBS", ".SBS.", "..S.."],
        ["SS.SS", "SB.BS", "S.B.S", ".SBS.", "..S.."], ["..R..", "RRRRR", "..R..", "..R..", "V...V"],
        # silence chill plague brittle mark weak blind swift ward mending fury undying cover laid
        ["RR.RR", ".RRR.", "..R..", ".RRR.", "RR.RR"], ["..I..", "I.I.I", ".III.", "I.I.I", "..I.."], [".GG..", "GHGG.", "GGHGG", ".GGGH", "..GG."], ["SS.sS", "S.sS.", ".sSSS", "sS.SS", "SS.S."], [".RRR.", "R...R", "R.Z.R", "R...R", ".RRR."],
        ["N....", ".N..S", "..N..", "..N.S", ".N.S."], [".VVV.", "V#D#V", ".VVV.", "D...D"], ["Y.Y..", ".Y.Y.", "..Y.Y", ".Y.Y.", "Y.Y.."], [".ZZZ.", "ZVVVZ", "ZVVVZ", ".ZVZ.", "..Z.."], ["..H..", ".HVH.", "HVVVH", ".HVH.", "..H.."],
        ["Q...Q", ".QQQ.", ".Q!Q.", ".QQQ.", "Q...Q"], ["*...*", ".*.*.", "..V..", ".*.*.", "*...*"], ["MMMMM", "NNNNN", "MMMMM", "NNNNN", "..N.."], [".sss.", "sSSSs", "sS#Ss", "sSSSs", "sSSSs"],
        # trail prey ember dull defiant clear runed burden bones rally
        ["RR...", "RR.R.", "...RR", ".R.RR", "RR..."], ["R...R", "RR.RR", ".RVR.", "RR.RR", "R...R"], ["..Z..", ".ZFZ.", "ZF!FZ", ".ZFZ.", "..Z.."], ["o...o", ".o.o.", "..E..", ".o.o.", "o...o"], ["NBBB.", "NBZBB", "NBBB.", "N....", "N...."],
        ["..Z..", "..F..", ".WVW.", ".WVW.", ".WVW."], ["*.*.*", ".***.", "**V**", ".***.", "*.*.*"], [".RR.R", "RRRR.", "RRR.V", ".R.VV", "....V"], ["VV.VV", ".VVV.", "..V..", ".VVV.", "VV.VV"], ["Z....", "ZZZ..", "ZYYZZ", "ZZZ..", "Z...."]]
    sheet = np.concatenate([outlined_small(small(r, 9)) for r in signs], 1)
    Image.fromarray(sheet, "RGBA").save(OUT / "states.png")


# The coats of arms of the bonuses (FigurineArt.EMBLEMS keeps this order): [field, 9 x 9 drawing: # light, + shade].
ARMS = [
    ("kingdom", (52, 84, 142), [".........", "#...#...#", "##.###.##", "#########", "+#######+", "+#+###+#+", "#########", "+++++++++", "........."]),
    ("wildfolk", (142, 88, 38), [".........", "..##.##..", "..##.##..", "##.....##", "##.###.##", "..#####..", "..#####..", "..##+##..", "........."]),
    ("goblinkin", (74, 120, 44), [".........", "#.......#", "##.###.##", "+#######+", ".#+.#.+#.", ".#######.", "..#+++#..", "...###...", "........."]),
    ("undead", (86, 76, 112), ["..#####..", ".#######.", ".#..#..#.", ".#..#..#.", ".###+###.", "..#####..", "..#+#+#..", "..#+#+#..", "........."]),
    ("woodland", (34, 96, 66), ["....#....", "...###...", "..##+##..", "...###...", "..##+##..", ".###+###.", "....+....", "....+....", "...+++..."]),
    ("forsaken", (112, 34, 40), ["#.......#", "#.......#", "##.....##", ".#######.", ".##+++##.", ".#.#+#.#.", ".##+++##.", "..##.##..", "...#.#..."]),
    ("elemental", (176, 74, 30), ["....#....", "...##....", "..###.#..", "..######.", ".###+###.", ".##+++##.", ".##+.+##.", "..##.##..", "...###..."]),
    ("ancient", (28, 112, 112), [".........", "..#####..", ".##...##.", "##.###.##", "#..#+#..#", "##.###.##", ".##...##.", "..#####..", "........."]),
    ("guardian", (70, 72, 80), ["#########", "#+++#+++#", "#+++#+++#", "#########", "#+++#+++#", ".#++#++#.", ".#++#++#.", "..##+##..", "....#...."]),
    ("warrior", (70, 72, 80), [".......##", "......##+", ".....##+.", "....##+..", "#..##+...", ".###+....", "..##.....", ".#+.#....", "#+......."]),
    ("archer", (70, 72, 80), ["..###....", ".+..##...", ".+...##..", ".+....#..", "#########", ".+....#..", ".+...##..", ".+..##...", "..###...."]),
    ("assassin", (70, 72, 80), ["#.......#", "##.....##", ".##...##.", "..##.##..", "...###...", "..+#.#+..", ".++...++.", "+.+...+.+", "........."]),
    ("cavalry", (70, 72, 80), ["...#.....", "..####...", ".##.###..", "######+#.", "##.####+.", "...####+#", "..#####+.", ".######+.", ".######.."]),
    ("spearman", (70, 72, 80), ["....#....", "...###...", "..##+##..", "...###...", "....+....", "..+++++..", "....+....", "....+....", "....+...."]),
    ("support", (70, 72, 80), ["+######..", "+#######.", "+########", "+#######.", "+######..", "+........", "+........", "+........", "+........"]),
    ("healer", (70, 72, 80), ["...###...", "...###...", "...###...", "#########", "#########", "#########", "...###...", "...###...", "...###..."]),
    ("controller", (70, 72, 80), ["..#####..", ".#.....#.", "#..###..#", "#.#...#.#", "#.#.#.#.#", "#.#..##.#", "#.#....#.", "..#...#..", "...###..."]),
    ("summoner", (70, 72, 80), ["..#####..", ".#######.", ".###+###.", ".##+++##.", ".###+###.", ".###+###.", ".#######.", ".#######.", "+++++++++"]),
    ("commander", (70, 72, 80), ["....#....", "....#....", "...###...", "#########", ".#######.", "..#####..", "..##+##..", ".##...##.", ".#.....#."]),
    ("monster", (70, 72, 80), ["#..#..#..", "#..#..#..", "##.##.##.", ".#..#..#.", ".#..#..#.", ".##.##.##", "..#..#..#", "..+..+..+", "........."]),
    ("shield_wall", (120, 96, 48), [".........", ".........", "###.###.#", "#+###+###", "#+###+###", "#+###+###", ".#...#...", ".........", "........."]),
    ("bow_line", (120, 96, 48), [".#..#..#.", "#########", ".#..#..#.", ".#..#..#.", ".#..#..#.", ".#..#..#.", ".+..+..+.", "+++++++++", "........."]),
    ("bodyguard", (120, 96, 48), ["..##.##..", "..##.##..", "...###...", "##.###.##", "##.###.##", "...###...", "..##.##..", "..##.##..", "........."]),
    ("wedge", (120, 96, 48), ["...###...", "...###...", "...###...", ".........", ".........", "###...###", "###...###", "###...###", "........."]),
    ("free_company", (120, 96, 48), ["##..#..##", "##.###.##", "....#....", ".#.....#.", "###.+.###", ".#.....#.", "....#....", "##.###.##", "##..#..##"]),
    ("alliance", (120, 96, 48), [".........", "..##.##..", ".#######.", "####+####", "###+++###", "####+####", ".#######.", "..##.##..", "........."]),
]
RIMS = [None, (84, 80, 78), (186, 116, 62), (206, 216, 230), (250, 206, 96)]  # none (on a figurine's card); not yet; bronze, silver, gold


def arms():
    """emblems.png: a column for each, 13 x 14; rows: without a rim, then rims of iron, bronze, silver and gold."""
    shape = ["#############"] * 9 + [".###########."] * 2 + ["..#########..", "...#######...", ".....###....."]
    solid = np.array([[c == "#" for c in r] for r in shape])
    edge = solid & ~erode(solid)
    inner = erode(solid)
    rim = inner & ~erode(inner)
    sheet = np.zeros((14 * len(RIMS), 13 * len(ARMS), 4), np.uint8)
    for k, (_, field, rows) in enumerate(ARMS):
        for j, metal in enumerate(RIMS):
            a = np.zeros((14, 13, 4), np.uint8)
            f = np.array(field, float) * (0.45 if j == 1 else 1.0)
            for y in range(14):
                a[y, solid[y], :3] = np.clip(f * (1.18 - 0.035 * y), 0, 255)
            a[solid, 3] = 255
            if metal:
                a[rim, :3] = metal
                a[rim & (np.arange(14)[:, None] > 7), :3] = (np.array(metal) * 0.72).astype(np.uint8)
                a[1, 2:5, :3] = np.clip(np.array(metal) * 1.25, 0, 255)
            a[edge, :3] = (18, 12, 10)
            for y, row in enumerate(rows):
                for x, c in enumerate(row):
                    if c in "#+" and inner[y + 2, x + 2]:
                        light = np.array((250, 238, 208) if c == "#" else (196, 170, 122), float)
                        a[y + 2, x + 2, :3] = light * (0.55 if j == 1 else 1.0)
            sheet[j * 14:j * 14 + 14, k * 13:k * 13 + 13] = a
    Image.fromarray(sheet, "RGBA").save(OUT / "emblems.png")


def erode(m):
    p = np.pad(m, 1)
    return m & p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:]


def outlined_small(a):
    out = a.copy()
    out[edge_of(a[..., 3] > 0)] = (*INK, 255)
    return out


ORDER = [w for k in range(6) for t in (WHO, RIDERS, BEASTS, CRAWLERS) for w in t if rarity_of(w) == k]


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    rows = []
    for who in ORDER:
        frames = [frame(who, i) for i in range(len(FRAMES))]
        Image.fromarray(np.concatenate(frames, 1), "RGBA").save(OUT / f"{who}.png")
        Image.fromarray(team_sheet(who, frames), "RGBA").save(OUT / f"{who}_team.png")
        cut = np.concatenate([carved(frames[0], t) for t in (STUFF[rarity_of(who)], theirs(STUFF[rarity_of(who)]))], 1)
        Image.fromarray(cut, "RGBA").save(OUT / f"{who}_carved.png")
        Image.fromarray(mini(frames), "RGBA").save(OUT / f"{who}_mini.png")
        rows.append(np.concatenate(frames + [cut], 1))
    tiles()
    cloth()
    effects()
    arms()
    book()
    if "--sheet" in sys.argv:
        a = np.concatenate(rows, 0)
        im = Image.new("RGBA", (a.shape[1], a.shape[0]), (112, 104, 98, 255))
        im.alpha_composite(Image.fromarray(a, "RGBA"))
        im.convert("RGB").save(sys.argv[sys.argv.index("--sheet") + 1])


main()
