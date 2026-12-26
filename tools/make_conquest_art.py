#!/usr/bin/env python3
"""The figurines of Crown & Conquest (docs/conquest.md), our own drawing: small, big-headed, thick dark outline, big weapons.
Each is put together from small letter pictures (head, body) and drawn weapons, and moved by a table of poses.

Out, in assets/art/conquest/: <id>.png, 16 frames of 60x40 in a row (idle 2, walk 4, attack 4, work 2, hurt 1, fall 3), looking
right, feet on row 35; <id>_carved.png, the figurine as it stands in its box: carved wood on a turned foot, light then dark;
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
}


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
    elif kind == "claws":
        for o in (-1.4, 0, 1.4):
            bar(1, 4, "V", o)
    return d


def shield(kind, x, y):
    d = Pen()
    if kind == "tower":
        d.grid(["..SSSSS..", ".SBBBBBS.", "SBBBZBBBs", "SBBZZZBBs", "SBBBZBBBs", "SBBBZBBBs", "SBBBZBBBs", "SbBBZBBbs", "SbBBBBBbs", ".sbbbbbs.", "..sssss.."], x - 4, y - 5)
    elif kind == "round":
        d.grid([".NNN.", "NRRRN", "NRSRN", "NRRRn", ".nnn."], x - 2, y - 2)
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
# body, legs' letters, weapon, how he holds it at rest (degrees), shield, more
WHO = {
    "man_at_arms": ("mail_red", "aa", "sword", 35, "round", {}),
    "pikeman": ("mail_blue", "NN", "pike", 82, None, {"thrust": 1}),
    "longbowman": ("green", "NN", "bow", 0, None, {"bow": 1}),
    "shield_warden": ("plate", "aa", "mace", 60, "tower", {}),
    "king": ("king", "nn", "king_sword", 50, None, {}),
    "standard_bearer": ("tabard", "NN", "banner", 90, None, {"thrust": 1}),
    "monk": ("habit", "nn", "crook", 88, None, {"cast": 1}),
    "frost_scholar": ("robe_blue", "bb", "ice_staff", 88, None, {"cast": 1}),
    "fire_brewer": ("apron", "nn", "pot", 30, None, {}),
    "goblin_knife": ("goblin", "GG", "knife", 15, None, {"two": 1}),
    "bone_soldier": ("bones", "WW", "old_sword", 40, None, {}),
    "bone_archer": ("bones_dark", "WW", "bone_bow", 0, None, {"bow": 1}),
    "necromancer": ("robe_dark", "pp", "skull_staff", 86, None, {"cast": 1}),
    "called_bones": ("bones", "ww", "old_sword", 40, None, {}),
}
SKINS = {"G": "GHg", "W": "VWw"}


def arm(x0, y0, x1, y1, c, hand):
    d = Pen()
    d.line(x0, y0, x1, y1, c, 2)
    d.grid([hand[0] * 2, hand[1] * 2], x1, y1)
    return d


def person(who, f):
    body, legs, kind, rest, guard, more = WHO[who]
    lift, lean = f.get("lift", 0), f.get("lean", 0)
    a = f.get("arm", rest)
    hx, hy = f.get("hand", (0, 0))
    if more.get("thrust") and "hand" in f and not f.get("work") and "tip" not in f:
        a = {100: 20, 118: 15, -8: -2, -35: -4}.get(a, rest)
        hx, hy = (-3, -1) if f["lean"] < 0 else (5, -1)
    if more.get("bow"):
        g = dict(f)
        pull = {100: 4, 118: 6}.get(f.get("arm"), 0)
        g["pull"] = pull if not f.get("work") else 5
        a, (hx, hy) = (25, (2, -2)) if f.get("work") else (0, (3 if f.get("lean") else 1, -1))
        f = g
    if more.get("cast") and "hand" in f and not f.get("work") and "tip" not in f:
        a = {100: 95, 118: 100, -8: 50, -35: 60}.get(a, rest)
    shirt = {"mail_red": "s", "mail_blue": "B", "green": "G", "plate": "s", "king": "R", "tabard": "R", "habit": "W", "robe_blue": "B", "apron": "f",
             "goblin": "G", "bones": "W", "bones_dark": "D", "robe_dark": "O"}[body]
    hand = {"goblin": "HG", "bones": "VW", "bones_dark": "VW", "robe_dark": "VW", "plate": "Ss", "mail_red": "LK"}.get(body, "LK")
    top = FOOT - 8 - lift
    out = Pen()
    x, y = MID + lean // 2, top
    # behind him
    if who == "longbowman" or who == "bone_archer":
        q = Pen()
        t = "NMQ" if who == "longbowman" else "xDW"
        q.line(x - 5, y - 2, x - 4, y + 4, t[0], 2)
        for i in range(3):
            q.dot(x - 6 + i, y - 3 - (i % 2), t[2])
        out.put(q)
    if who == "king":
        q = Pen()
        q.grid(["RRRR", "RRRRR", "rRRRR", "rRRRR", "rRRRRR", "rrRRRR", "rrrRRR"], x - 7, y)
        out.put(q)
    if more.get("two"):
        out.put(weapon(kind, x - 4 - hx * 0.4, y + 4, 200 if not f.get("hit") else 20, f))
    far = arm(x - 2, y + 2, x - 4, y + 4, shirt, hand)
    if not guard:
        out.put(far)
    # legs
    for k in (0, 1):
        q = Pen()
        lx = MID + (-3 if k == 0 else 1) + f.get("legs", (0, 0))[k]
        up = f.get("up", (0, 0))[k]
        c = legs[k]
        dark = {"a": "a", "N": "n", "n": "n", "b": "b", "G": "g", "W": "w", "w": "w", "p": "p"}[c]
        q.grid([c * 2, c * 2, dark * 2 + dark], lx, FOOT - 2 - up)
        out.put(q)
    q = Pen()
    q.grid(BODIES[body], x - 4, y)
    out.put(q)
    # what he fights with, behind the head when it is raised
    ax, ay = x + 4 + hx, y + 3 + hy
    w = weapon(kind, ax + 1, ay + 0.5, a, f)
    held = arm(x + 2, y + 2, ax, ay, shirt, hand)
    rows, dx = HEADS[who]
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
        out.put(shield(guard, x - 3 + (2 if f.get("hit") else 0) + (4 if f.get("work") else 0) + (0 if guard == "tower" else -1), y + (4 if guard == "tower" else 2) - (2 if f.get("work") else 0)))
    return out


def rider(f):
    """The lancer: he and his horse are one figurine."""
    lift, lean = f.get("lift", 0), f.get("lean", 0)
    legs, up = f.get("legs", (0, 0)), f.get("up", (0, 0))
    out = Pen()
    y = FOOT - 12 - lift
    hop = 2 if f.get("work") else 0
    for k, (lx, c) in enumerate(((MID - 9, "n"), (MID + 6, "n"), (MID - 6, "N"), (MID + 9, "N"))):
        q = Pen()
        s = legs[k % 2] * (1 if k < 2 else -1)
        h = hop * 2 if k in (1, 3) else 0
        q.grid([c * 3, c * 3, c * 2, c * 2, "nn"], lx - 1 + s, FOOT - 4 - up[k % 2] - h)
        out.put(q)
    q = Pen()
    q.grid(["nn.", "Nnn", ".Nn", ".Nn", "..n"], MID - 14, y + 2)  # tail
    out.put(q)
    q = Pen()
    q.grid([".BBBBBBBBBBBBBBBBBB.", "BBCBBBBCBBBBCBBBBCBB", "BCZCBBCZCBBCZCBBCZCB", "BBCBBBBCBBBBCBBBBCBB", "bBBBBBBBBBBBBBBBBBBb", "bBBBBBBBBBBBBBBBBBBb", "bYbYbYbYbYbYbYbYbYbY"], MID - 10, y + 1)
    out.put(q)
    q = Pen()  # neck and head
    q.grid(["....n.n...", "...nBnB...", "..nBBBBB..", ".nBBZBBBBB", ".nBBB#BBMM", "nBBBBBBMMn", "nBBBB..nn.", "BBBBB.....", "BBBBB....."], MID + 5, y - 6 - hop)
    out.put(q)
    q = Pen()
    x = MID - 3 + lean // 2
    q.grid(["..sSSSs..", ".sSSSSSs.", ".sBBZBBs.", ".aBBZBBa.", "..nNNNn.."], x - 4, y - 4)
    q.grid(["ss", "aa", "aa"], x - 1, y + 1)
    out.put(q)
    rows, dx = HEADS["lancer"]
    q = Pen()
    q.grid(rows, x + lean // 2 + dx + 1, y - 11)
    a = f.get("arm", 65)
    if "tip" not in f:
        a = {100: 35, 118: 20, -8: -8, -35: -4, 60: 50, 80: 75, 90: 88}.get(a, a)
    hx, hy = f.get("hand", (0, 0))
    w = weapon("lance", x + 5 + max(hx, 0), y - 1 + max(hy, -2) * 0.5, a, f)
    out.put(w if a > 45 else q)
    out.put(q if a > 45 else w)
    out.put(arm(x + 2, y - 2, x + 4 + max(hx, 0), y - 1, "s", "Ss"))
    return out


def beast(who, f):
    """Broad ones who walk upright: long arms, small legs."""
    wolf = who == "werewolf"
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
        q.grid(["..NMMMMN...", ".NMMWWWMMN.", "nNMMWVWWMMn", "nNMMWWWWMNn", ".nNMMWWMNn.", ".xBBBBBBBx.", ".xBBBxBBBx.", ".bBB..xBBb.", "..n....n..."], x - 5, top)
    else:
        q.grid(["..UTTTTTTU...", ".UTTTTTTTTTu.", "uUTnTTTTTnTTu", "uUTTTTTTTTTTu", "uUTTTTTuTTTTu", "uUUTTTTTTTTUu", ".nNNNNYYNNNn.", ".nMNNNNNMNNn.", "..nNNMNNNNn..", "..uuU..uUu..."], x - 6, top)
    out.put(q)
    rows, dx = HEADS[who]
    head = Pen()
    head.grid(rows, MID + lean + dx + (3 if wolf else 1), top - len(rows) + (4 if wolf else 3))
    ax, ay = x + 7 + hx, top + 6 + hy
    q = Pen()
    q.line(x + 4, top + 2, ax, ay, t[1], 3)
    q.grid([t[2] * 3, t[1] * 3, t[1] * 3], ax - 1, ay)
    w = weapon("claws" if wolf else "club", ax + 1, ay + 1, a if not wolf else (-60 if a == 20 else a), f)
    if a > 60:
        out.put(w)
        out.put(head)
    else:
        out.put(head)
        out.put(w)
    out.put(q)
    return out


def frame(who, i):
    f = dict(FRAMES[i])
    f["wave"] = i * 1.4
    pen = rider(f) if who == "lancer" else (beast(who, f) if who in ("werewolf", "ogre") else person(who, f))
    if "tip" in f:
        im = Image.fromarray(pen.a, "RGBA").rotate(f["tip"], Image.NEAREST, center=(MID, FOOT - 3), translate=(int(f["tip"] / 90 * 9), int(f["tip"] / 90 * -1)))
        a = np.array(im)
        rows = np.nonzero(a[..., 3].any(1))[0]
        if len(rows) and f["tip"] >= 60:
            a = np.roll(a, FOOT - rows.max(), 0)
        pen.a = a
    return outlined(pen.a)


WOODS = [[(48, 28, 18), (104, 66, 38), (152, 104, 60), (198, 148, 92), (232, 190, 132)], [(16, 11, 12), (40, 28, 26), (64, 46, 40), (92, 68, 56), (124, 96, 78)]]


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


def small(rows, c=12):
    a = np.zeros((c, c, 4), np.uint8)
    oy, ox = (c - len(rows)) // 2, (c - max(len(r) for r in rows)) // 2
    for j, row in enumerate(rows):
        for i, l in enumerate(row):
            if l not in ". ":
                a[oy + j, ox + i] = (*P[l], 255)
    return a


def effects():
    """Things that fly and lie (12x12): arrow, grave arrow, ice, fire pot, dark skull, holy light, cross, ice block's half. And the small signs of the states (9x9)."""
    fly = [["n.........", "RNNNNNNNSS", "n........."], ["d.........", "HnnnnnnnVH", "d........."], ["...J...", "..JIJ..", ".JIiIJ.", "JIiIiIJ", ".JIiIJ.", "..JIJ..", "...J..."],
           ["....Z.", "...F..", "..NNN.", ".efFFf", ".effFf", ".eefff", "..eee."], ["..*..", ".*V*.", "*V#V*", ".VVV.", ".*V*.", "..*.."], ["..Z..", "..V..", "ZVVVZ", "..V..", "..Z.."],
           ["..HHH..", "..HVH..", "HHHVHHH", "HVVVVVH", "HHHVHHH", "..HVH..", "..HHH.."], ["..g...g..", ".gG.g.Gg.", "gG.gGg.Gg", ".gGg.gGg.", "..g...g.."]]
    sheet = np.concatenate([outlined_small(small(r)) for r in fly], 1)
    Image.fromarray(sheet, "RGBA").save(OUT / "fx.png")
    signs = [  # stun freeze root taunt slow poison bleed burn haste might guard
        ["..Z..", ".ZZZ.", "ZZYZZ", ".ZZZ.", ".Z.Z."], ["J.J.J", ".JIJ.", "JIJIJ", ".JIJ.", "J.J.J"], ["G..G.", ".GG.G", "G.GG.", ".G..G"], ["RR.RR", "RRRRR", "RRRRR", ".RRR.", "..R.."],
        ["CCCCC", "CCCCC", ".CCC.", "..C.."], [".HHH.", "H#H#H", "HHHHH", ".H.H."], ["..R..", ".RRR.", "RQRRR", ".RRR."], ["..F..", ".FF..", "FfFF.", "fFZFf", ".fff."],
        ["Z.Z..", ".Z.Z.", "..Z.Z", ".Z.Z.", "Z.Z.."], ["....S", "...S.", "N.S..", ".N...", "N.N.."], ["SSSSS", "SBBBS", "SBBBS", ".SBS.", "..S.."]]
    sheet = np.concatenate([outlined_small(small(r, 9)) for r in signs], 1)
    Image.fromarray(sheet, "RGBA").save(OUT / "states.png")


def outlined_small(a):
    out = a.copy()
    out[edge_of(a[..., 3] > 0)] = (*INK, 255)
    return out


ORDER = ["man_at_arms", "pikeman", "longbowman", "shield_warden", "lancer", "king", "standard_bearer", "monk", "frost_scholar", "fire_brewer", "goblin_knife", "werewolf", "ogre", "bone_soldier", "bone_archer", "necromancer", "called_bones"]


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    rows = []
    for who in ORDER:
        frames = [frame(who, i) for i in range(len(FRAMES))]
        Image.fromarray(np.concatenate(frames, 1), "RGBA").save(OUT / f"{who}.png")
        cut = np.concatenate([carved(frames[0], t) for t in WOODS], 1)
        Image.fromarray(cut, "RGBA").save(OUT / f"{who}_carved.png")
        rows.append(np.concatenate(frames + [cut], 1))
    tiles()
    cloth()
    effects()
    if "--sheet" in sys.argv:
        a = np.concatenate(rows, 0)
        im = Image.new("RGBA", (a.shape[1], a.shape[0]), (112, 104, 98, 255))
        im.alpha_composite(Image.fromarray(a, "RGBA"))
        im.convert("RGB").save(sys.argv[sys.argv.index("--sheet") + 1])


main()
