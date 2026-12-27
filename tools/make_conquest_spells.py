#!/usr/bin/env python3
"""What abilities look like in Crown & Conquest (docs/conquest.md), our own drawing, hard pixels in few colours.

Out, in assets/art/conquest/: spells.png, a row for each picture (LOOKS; ConquestSpells keeps the order), 8 frames of 48 x 48, its middle where
it strikes (feet on row 34); ground.png, a row for each kind of changed ground (GROUND), 4 frames of 30 x 32: one hexagon; dragon.png, 4 frames
of 96 x 64. Run: python3 tools/make_conquest_spells.py [--sheet /tmp/x.png]"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parent.parent / "assets/art/conquest"
S, N = 48, 8
INK = (22, 16, 20)
STEEL = [(70, 82, 100), (132, 150, 168), (204, 218, 224), (252, 252, 244)]
GOLD = [(120, 70, 24), (206, 140, 44), (248, 206, 104), (255, 246, 200)]
FIRE = [(112, 28, 24), (206, 72, 32), (248, 152, 52), (255, 236, 150)]
ICE = [(48, 84, 132), (96, 156, 196), (170, 222, 240), (240, 252, 255)]
LEAF = [(34, 58, 34), (68, 108, 48), (128, 166, 70), (204, 220, 128)]
WOOD = [(44, 28, 22), (86, 56, 36), (132, 92, 56), (180, 136, 86)]
SOUL = [(30, 70, 74), (56, 134, 124), (126, 212, 176), (228, 255, 238)]
DARK = [(26, 18, 36), (58, 38, 74), (106, 70, 130), (178, 136, 196)]
BLOOD = [(74, 14, 20), (142, 26, 32), (204, 58, 46), (246, 144, 110)]
VENOM = [(40, 54, 24), (86, 112, 34), (150, 182, 54), (222, 238, 128)]
ASH = [(44, 40, 42), (92, 86, 86), (150, 142, 136), (214, 206, 194)]
WEB = [(96, 92, 92), (160, 156, 150), (216, 212, 202), (252, 250, 242)]
EARTH = [(38, 26, 22), (84, 60, 44), (134, 104, 74), (190, 160, 120)]


class Pic:
    def __init__(self, w=S, h=S):
        self.w, self.h = w, h
        self.a = np.zeros((h, w, 4), np.uint8)

    def dot(self, x, y, c, big=1):
        for j in range(big):
            for i in range(big):
                u, v = int(math.floor(x + 0.5)) + i, int(math.floor(y + 0.5)) + j
                if 0 <= u < self.w and 0 <= v < self.h:
                    self.a[v, u] = (*c, 255)

    def line(self, x0, y0, x1, y1, c, big=1):
        n = int(max(abs(x1 - x0), abs(y1 - y0)) * 1.5) + 1
        for k in range(n + 1):
            self.dot(x0 + (x1 - x0) * k / n, y0 + (y1 - y0) * k / n, c, big)

    def ring(self, cx, cy, r, c, wide=1.0, flat=0.6, gap=None):
        for y in range(self.h):
            for x in range(self.w):
                d = math.hypot(x - cx, (y - cy) / flat)
                if abs(d - r) <= wide and (gap is None or gap(math.atan2((y - cy) / flat, x - cx))):
                    self.dot(x, y, c)

    def disc(self, cx, cy, r, tones, flat=1.0, hard=False):
        for y in range(self.h):
            for x in range(self.w):
                d = math.hypot(x - cx, (y - cy) / flat) / max(r, 0.1)
                if d <= 1.0:
                    k = 3 if d < 0.35 else (2 if d < 0.62 else (1 if d < 0.85 else 0))
                    self.dot(x, y, tones[0 if hard else k])

    def grid(self, rows, x, y, tones, extra=None):
        for j, row in enumerate(rows):
            for i, c in enumerate(row):
                if c in "0123":
                    self.dot(x + i, y + j, tones[int(c)])
                elif c == "#":
                    self.dot(x + i, y + j, INK)

    def edged(self, c=INK):
        on = self.a[..., 3] > 0
        pad = np.pad(on, 1)
        near = (pad[:-2, 1:-1] | pad[2:, 1:-1] | pad[1:-1, :-2] | pad[1:-1, 2:]) & ~on
        self.a[near] = (*c, 255)
        return self


def rnd(seed):
    return np.random.default_rng(seed)


def bits(p, k, cx, cy, n, far, tones, seed, up=0.0, big=2, flat=0.7):
    """Splinters that fly apart and fall."""
    r = rnd(seed)
    for i in range(n):
        w, v = r.uniform(0, math.tau), r.uniform(0.5, 1.0)
        d = far * v * (1 - (1 - k) ** 2)
        x, y = cx + math.cos(w) * d, cy + math.sin(w) * d * flat - up * math.sin(k * math.pi) * v
        if k < 0.55 + 0.45 * r.random():
            p.dot(x, y, tones[max(3 - int(k * 4), 0)], big if k < 0.6 else 1)


def cut(p, k, a0, a1, radius, tones, wide=5.0, cx=24, cy=28, flat=0.8):
    """The path of a blade: a crescent that runs on and thins out."""
    head = a0 + (a1 - a0) * min(k * 2.2, 1.0)
    tail = a0 + (a1 - a0) * max(k * 1.6 - 0.45, 0.0)
    if k > 0.95:
        return
    n = 90
    for i in range(n):
        q = i / (n - 1)
        a = tail + (head - tail) * q
        w = wide * math.sin(max(q, 0.06) * math.pi * 0.85) * (1 - k * 0.6)
        for j in np.arange(-w, w * 0.35, 0.5):
            t = 3 if j > -w * 0.25 and q > 0.35 else (2 if j > -w * 0.6 else 1)
            p.dot(cx + math.cos(a) * (radius + j), cy + math.sin(a) * (radius + j) * flat, tones[t])


def heavy(p, k):
    cut(p, k, -2.5, 0.75, 17, STEEL, 7)
    if k > 0.3:
        bits(p, (k - 0.3) / 0.7, 34, 34, 9, 13, GOLD, 3, 6)


def slash(p, k):
    cut(p, k, -2.3, 0.6, 15, STEEL, 4.5)
    if 0.25 < k < 0.8:
        cut(p, k - 0.15, 2.5, -0.5, 13, STEEL, 3.5)


def sweep(p, k):
    cut(p, k, -math.pi, math.pi * 0.95, 19, STEEL, 6, cy=26, flat=0.62)


def thrust(p, k):
    x = 6 + 38 * min(k * 2.4, 1.0)
    t = 6 + 38 * max(k * 1.7 - 0.6, 0)
    for o, c in ((-2, 0), (2, 0), (-1, 1), (1, 1), (0, 3)):
        if x - t > abs(o) * 5:
            p.line(t + abs(o) * 5, 26 + o, x - abs(o) * 2, 26 + o, STEEL[c])
    if 0.3 < k < 0.75:
        for a in range(6):
            w = a * math.tau / 6 + 0.4
            p.line(42 + math.cos(w) * 2, 26 + math.sin(w) * 2, 42 + math.cos(w) * 7 * (1.2 - k), 26 + math.sin(w) * 7 * (1.2 - k), GOLD[3])


def shield(p, k):
    rise = min(k * 3, 1.0)
    if k < 0.85:
        t = STEEL if k > 0.2 else [GOLD[3]] * 4
        g = ["..22222222222..", ".2333333333331.", "233111121111121", "231111232111121", "231112333211121", "231111232111121", "231111232111111", ".2111123211110.", ".2111123211110.", "..21112321110..", "...211232110...", "....2112110....", ".....21110.....", "......210......", ".......0......."]
        p.grid(g, 17, int(30 - 18 * rise), t)
        p.edged()
    p.ring(24, 36, 6 + 16 * k, STEEL[max(3 - int(k * 4), 1)], 0.8, 0.4)


def drum(p, k):
    for d in (0.0, 0.25, 0.5):
        q = k - d
        if 0 <= q < 0.5:
            p.ring(24, 32, 5 + q * 36, GOLD[3 - int(q * 6)], 1.1 - q, 0.5)
    for i in range(4):
        a = i * math.pi / 2 + 0.6
        y = 22 - (k * 14 + i * 3) % 14
        p.grid([".2", "22", ".2", "22"][:2], 24 + int(math.cos(a) * 13), int(y), GOLD)


def cry(p, k):
    for i in range(12):
        a = -math.pi * (0.08 + 0.84 * i / 11)
        r0, r1 = 8 + 14 * k, 8 + 14 * k + 7 * math.sin(min(k * 1.3, 1) * math.pi)
        c = FIRE[3 if i % 2 else 2]
        p.line(24 + math.cos(a) * r0, 26 + math.sin(a) * r0 * 0.9, 24 + math.cos(a) * r1, 26 + math.sin(a) * r1 * 0.9, c, 2 if k < 0.6 else 1)
    p.ring(24, 35, 8 + 13 * k, FIRE[max(2 - int(k * 3), 0)], 0.8, 0.4)


def heal(p, k):
    r = rnd(5)
    for i in range(7):
        x, y0, d = 12 + i * 4 + r.uniform(-1, 1), r.uniform(30, 38), r.uniform(0, 0.4)
        q = (k - d) / 0.6
        if 0 < q < 1:
            y = y0 - q * 20
            if i % 2:
                p.grid([".2.", "232", ".2."], x - 1, y - 1, LEAF)
            else:
                p.dot(x, y, LEAF[3], 2)
    p.ring(24, 36, 13 * min(k * 2, 1), LEAF[2 if k < 0.6 else 1], 0.8, 0.4)


def holy(p, k):
    """Light falls through a church window: three soft rays."""
    w = math.sin(min(k * 1.15, 1) * math.pi)
    for i, (x0, x1) in enumerate(((14, 18), (24, 24), (34, 30))):
        for y in range(0, 37):
            m = x0 + (x1 - x0) * y / 36
            half = (1.2 + 2.4 * y / 36) * w * (1.25 if i == 1 else 0.9)
            for x in range(int(m - half - 1), int(m + half + 2)):
                d = abs(x - m) / max(half, 0.3)
                if d < 1 and (d < 0.45 or (x + y) % 2 == 0):
                    p.dot(x, y, GOLD[3 if d < 0.4 else 2])
    p.ring(24, 36, 6 + 12 * k, GOLD[2], 1.0, 0.4)
    bits(p, k, 24, 28, 9, 17, GOLD, 8, 10, 2)


def roots(p, k):
    up = math.sin(min(k * 1.25, 1.0) * math.pi / 2) if k < 0.7 else 1 - (k - 0.7) / 0.35
    r = rnd(11)
    for i in range(7):
        x0 = 24 + (i - 3) * 5 + r.uniform(-1, 1)
        base = 38 - abs(i - 3) * 1.0
        tall = (17 - abs(i - 3) * 2.2) * up
        lean = (3 - i) * 0.9
        for j in range(int(tall)):
            q = j / max(tall, 1)
            x = x0 + lean * q * 2.4 + math.sin(j * 0.55 + i * 2) * 1.8 * q
            p.dot(x, base - j, WOOD[2 if (j + i) % 4 else 3], 3 if q < 0.35 else (2 if q < 0.8 else 1))
        if tall > 8 and i % 2 == 0:
            p.grid(["32", "21"], x0 + lean * 2 + 1, base - tall * 0.7, LEAF)
    p.edged(WOOD[0])
    bits(p, k, 24, 37, 8, 17, EARTH, 12, 10, 2, 0.3)


def web(p, k):
    q = min(k * 2.5, 1.0)
    if k > 0.88:
        return
    c = WEB[3 if k < 0.6 else 2]
    r = 20 * q
    pts = [(24 + math.cos(a) * r, 32 + math.sin(a) * r * 0.62) for a in [i * math.tau / 8 + 0.2 for i in range(8)]]
    for (x, y) in pts:
        p.line(24, 32, x, y, c)
    for f in (0.35, 0.65, 0.95):
        for i in range(8):
            (x0, y0), (x1, y1) = pts[i], pts[(i + 1) % 8]
            g = lambda v, m: m + (v - m) * f
            mx, my = (g(x0, 24) + g(x1, 24)) / 2, (g(y0, 32) + g(y1, 32)) / 2
            mx, my = mx + (24 - mx) * 0.16, my + (32 - my) * 0.16
            p.line(g(x0, 24), g(y0, 32), mx, my, c)
            p.line(mx, my, g(x1, 24), g(y1, 32), c)


def fire(p, k):
    r = rnd(21)
    for i in range(44):
        x, d = r.uniform(7, 40), r.uniform(0, 0.4)
        q = (k - d) / 0.65
        if 0 < q < 1:
            far = 1 - abs(x - 24) / 20
            y = 38 - r.uniform(0, 4) - q * (12 + 16 * far)
            big = max(int((1 - q) * (4 + 4 * far)), 1)
            p.dot(x + math.sin(q * 6 + i) * 1.6 - big / 2, y - big / 2, FIRE[3 if q < 0.25 else (2 if q < 0.55 else (1 if q < 0.8 else 0))], big)


def frost(p, k):
    up = min(k * 3.5, 1.0) if k < 0.75 else 1 - (k - 0.75) * 3
    for i, (x, h, lean) in enumerate(((11, 10, -3), (17, 16, -2), (24, 23, 0), (31, 17, 2), (37, 10, 3), (21, 9, -1), (28, 8, 1))):
        t = h * up
        for j in range(int(t)):
            q = j / max(t, 1)
            w = max((1 - q) * 3.2, 0.6)
            for o in np.arange(-w, w + 0.1, 0.5):
                p.dot(x + lean * q + o, 38 - (2 if i in (2, 1, 3) else 0) + (2 if i > 4 else 0) - j, ICE[3 if o < -w * 0.2 else (2 if o < w * 0.5 else 1)])
    p.edged(ICE[0])
    bits(p, k, 24, 26, 9, 19, ICE, 14, 4, 1)


def bolt(p, k):
    if k < 0.75:
        r = rnd(30 + int(k * 8))
        x, y = 24 + r.uniform(-5, 5), 0
        while y < 36:
            nx, ny = x + r.uniform(-6, 6), y + r.uniform(4, 8)
            if ny >= 36:
                nx, ny = 24, 36
            c = GOLD[3] if int(k * 8) % 2 == 0 else ICE[3]
            p.line(x, y, nx, ny, GOLD[2], 3)
            p.line(x + 0.6, y, nx + 0.6, ny, c, 2)
            if r.random() < 0.4:
                p.line(nx, ny, nx + r.uniform(-9, 9), ny + r.uniform(2, 7), GOLD[2])
            x, y = nx, ny
    p.ring(24, 36, 4 + 16 * k, GOLD[max(3 - int(k * 4), 1)], 1.0, 0.4)
    bits(p, k, 24, 35, 9, 16, GOLD, 31, 9, 2, 0.4)


SKULL = ["..222222..", ".23333332.", "2333333332", "2333333331", "2##33##331", "2##33##331", "2333#33331", ".23333331.", "..2#2#21..", "..2#2#21.."]


def skull(p, k, tones=None):
    if k < 0.9:
        t = tones or ([DARK[3]] * 4 if k < 0.12 else ASH)
        p.grid(SKULL, 19, int(24 - 14 * min(k * 1.6, 1)), t)
        p.edged(DARK[0])
    for i in range(9):
        a = i * math.tau / 9 + k * 3
        r = 6 + 13 * k
        p.dot(24 + math.cos(a) * r, 32 + math.sin(a) * r * 0.5, DARK[3 - int(k * 3)], 2)


def soul(p, k):
    r = rnd(44)
    for i in range(5):
        d = i * 0.1
        q = (k - d) / 0.6
        if 0 < q < 1:
            x = 24 + (i - 2) * 6 + math.sin(q * 7 + i) * 3
            y = 36 - q * 30
            p.grid([".22.", "2332", "3#3#", "2332", ".22.", ".1..", "..1."] if i % 2 == 0 else [".2.", "232", ".2.", "..1"], x - 2, y - 3, SOUL)
    p.ring(24, 36, 5 + 12 * k, SOUL[max(3 - int(k * 3), 1)], 0.8, 0.4)


def claw(p, k):
    for i in range(3):
        q = min(max(k * 2.6 - i * 0.25, 0), 1)
        t = max(k * 2.0 - 0.9 - i * 0.1, 0)
        if t < 1 and q > 0:
            x0, y0, x1, y1 = 33 - i * 7, 10 + i, 17 - i * 5 + 4, 36 + i
            for j in range(40):
                u = t + (q - t) * j / 39
                if u < 0 or q <= t:
                    continue
                w = 2.4 * math.sin((j / 39) * math.pi)
                p.dot(x0 + (x1 - x0) * u - w / 2 + math.sin(u * 3) * 3, y0 + (y1 - y0) * u, STEEL[3] if j > 10 else BLOOD[2], max(int(w), 1))


def crack(p, k):
    r = rnd(50)
    q = min(k * 3, 1)
    for i in range(8):
        a = i * math.tau / 8 + 0.25
        x, y = 24.0, 34.0
        for j in range(4):
            a2 = a + r.uniform(-0.5, 0.5)
            d = 6.2 * q
            nx, ny = x + math.cos(a2) * d, y + math.sin(a2) * d * 0.55
            if k < 0.95:
                p.line(x, y, nx, ny, EARTH[0], 2 if j < 2 else 1)
                p.line(x, y - 1, nx, ny - 1, EARTH[3 if k < 0.3 else 2])
            x, y = nx, ny
    bits(p, k, 24, 34, 16, 24, EARTH, 51, 16, 3, 0.5)
    p.ring(24, 34, 5 + 18 * k, EARTH[max(3 - int(k * 3), 1)], 1.2, 0.5)


def smoke(p, k, tones=ASH):
    r = rnd(60)
    for i in range(9):
        a = i * math.tau / 9
        d = 4 + 12 * k * r.uniform(0.6, 1.1)
        big = (6.5 - 4.5 * k) * r.uniform(0.7, 1.1)
        if big > 1:
            x, y = 24 + math.cos(a) * d, 29 + math.sin(a) * d * 0.6 - k * 7
            for yy in range(int(y - big), int(y + big) + 1):
                for xx in range(int(x - big), int(x + big) + 1):
                    dd = math.hypot(xx - x, yy - y)
                    if dd <= big and (k < 0.5 or (xx + yy) % 2 == 0):
                        p.dot(xx, yy, tones[2 if yy < y else 1])


def mark(p, k):
    """A hunter's sign in red paint, and three arrows that point at him."""
    n = int(46 * min(k * 2.4, 1.0))
    for i in range(n):
        a = -1.2 + i * math.tau / 44
        r = 10 + math.sin(i * 1.7) * 0.8
        p.dot(24 + math.cos(a) * r, 24 + math.sin(a) * r * 0.92, BLOOD[2 if i % 7 else 3], 3 if i % 5 else 2)
    if k > 0.35:
        for (x0, y0, x1, y1) in ((19, 19, 29, 29), (29, 19, 19, 29)):
            p.line(x0, y0, x1, y1, BLOOD[1], 3), p.line(x0, y0, x1, y1, BLOOD[2], 2)
    d = 9 * max(1 - k * 2.2, 0)
    for a in (-math.pi / 2, -math.pi / 2 - 1.1, -math.pi / 2 + 1.1):
        x, y = 24 + math.cos(a) * (15 + d), 24 + math.sin(a) * (15 + d)
        p.line(x, y, x + math.cos(a) * 8, y + math.sin(a) * 8, WOOD[2])
        p.dot(x, y, STEEL[3], 2)
        p.dot(x + math.cos(a) * 8, y + math.sin(a) * 8, GOLD[2], 2)


def banner(p, k):
    drop = 0 if k > 0.25 else int((0.25 - k) * 70)
    y0 = 4 - drop
    p.line(18, y0, 18, y0 + 33, WOOD[2], 2)
    p.dot(18, y0 - 2, GOLD[3], 2)
    for i in range(20):
        dy = round(math.sin(i * 0.5 - k * 14) * 1.4 * i / 14)
        for j in range(13 - (3 if i > 16 and 3 < j_mid(i) < 9 else 0)):
            c = BLOOD[2] if 1 < j < 11 else GOLD[2]
            if 6 <= i <= 12 and 4 <= j <= 8 and (j > 6 or (i % 3 == 0)):
                c = GOLD[3]
            p.dot(20 + i, y0 + 1 + j + dy, c)
    p.edged()
    if k > 0.25:
        p.ring(19, 37, (k - 0.25) * 28, GOLD[max(3 - int(k * 3), 1)], 1.0, 0.4)


def j_mid(i):
    return 6


def venom(p, k):
    r = rnd(70)
    for i in range(12):
        x, d = r.uniform(9, 39), r.uniform(0, 0.4)
        q = (k - d) / 0.6
        if 0 < q < 1:
            y = 37 - q * r.uniform(12, 26)
            b = r.uniform(1.5, 3.6)
            if q < 0.85:
                p.ring(x, y, b, VENOM[2], 0.5, 1.0)
                p.dot(x - 1, y - 1, VENOM[3])
            else:
                p.dot(x - b, y, VENOM[3]), p.dot(x + b, y, VENOM[3]), p.dot(x, y - b, VENOM[3])
    p.disc(24, 37, 15 * min(k * 2.5, 1) * (1 if k < 0.7 else 1.7 - k), VENOM[:2] + VENOM[1:3], 0.35)


def leaves(p, k):
    r = rnd(80)
    for i in range(18):
        a = i * math.tau / 18 + k * 4.0
        d = 17 * min(k * 1.8, 1) * r.uniform(0.75, 1.1)
        x, y = 24 + math.cos(a) * d, 30 + math.sin(a) * d * 0.55 - 6 * math.sin(k * math.pi) - r.uniform(0, 8)
        if k < 0.65 + 0.35 * r.random():
            p.grid([[".2", "31"], ["22", ".1"], ["3.", "21"]][i % 3], x, y, LEAF)
    p.ring(24, 37, 18 * min(k * 2, 1), LEAF[1], 0.8, 0.4)


def blood(p, k):
    cut(p, k, 0.9, -2.4, 17, BLOOD, 6.5)
    bits(p, k, 26, 26, 14, 20, BLOOD, 90, 7, 2)


def shadow(p, k):
    smoke(p, k, DARK)
    if k > 0.35:
        cut(p, (k - 0.35) / 0.65, -2.6, 0.9, 15, [DARK[1], DARK[2], DARK[3], STEEL[3]], 4.5)


def rupture(p, k):
    q = math.sin(min(k * 1.1, 1) * math.pi)
    p.disc(24, 30, 21 * q, [EARTH[1], BLOOD[0], DARK[0], (10, 6, 12)], 0.6)
    for i in range(10):
        a = i * math.tau / 10
        r0 = 21 * q
        r1 = r0 - 8 * q
        x, y = 24 + math.cos(a) * r0, 30 + math.sin(a) * r0 * 0.6
        for j in range(8):
            u = j / 7
            p.dot(x + (math.cos(a) * (r1 - r0)) * u, y + (math.sin(a) * (r1 - r0) * 0.6) * u, WEB[3 if u > 0.4 else 2], 2 if u < 0.5 else 1)
    for i in range(14): # it draws all in
        a = i * 2.4
        d = 24 * (1 - (k * 1.6 + i * 0.13) % 1)
        p.dot(24 + math.cos(a + k * 3) * d, 30 + math.sin(a + k * 3) * d * 0.6, DARK[3], 2 if d > 9 else 1)


def ash(p, k):
    r = rnd(100)
    for i in range(30):
        x, y0, v = r.uniform(4, 44), r.uniform(-10, 30), r.uniform(10, 22)
        y = y0 + k * v
        if 0 < k < 0.9 and y < 40:
            p.dot(x + math.sin(k * 5 + i) * 2, y, ASH[1 + i % 3], 1 + i % 2)
    p.ring(24, 34, 20 * min(k * 1.8, 1), SOUL[2 if k < 0.6 else 1], 0.9, 0.55, lambda a: math.sin(a * 6 + k * 8) > -0.3)


def night(p, k):
    q = math.sin(min(k * 1.05, 1) * math.pi)
    p.disc(24, 20, 15 * q, [DARK[2], DARK[1], DARK[0], (12, 8, 16)], 1.0)
    p.ring(24, 20, 15 * q + 1, BLOOD[3], 0.8, 1.0)
    for i in range(12):
        a = i * math.tau / 12
        p.line(24 + math.cos(a) * (16 * q + 2), 20 + math.sin(a) * (16 * q + 2), 24 + math.cos(a) * (16 * q + 2 + 5 * q * (1 + i % 2)), 20 + math.sin(a) * (16 * q + 2 + 5 * q * (1 + i % 2)), BLOOD[2])


def fortress(p, k):
    up = min(k * 3, 1.0) if k < 0.8 else 1 - (k - 0.8) * 4
    for i in range(9):
        a = math.pi * (0.0 + i / 8)
        for back in (1, 0):
            x, y = 24 + math.cos(a) * 19, 31 + (math.sin(a) * 9 if not back else -math.sin(a) * 9)
            t = 13 * up
            for j in range(int(t)):
                for o in range(-2, 3):
                    p.dot(x + o, y - j, GOLD[3 if o == -2 or j > t - 2 else (2 if back == 0 else 1)] if (j % 5 or o == -2) else GOLD[1])
    p.edged(GOLD[0])


def dust(p, k):
    smoke(p, k, EARTH)
    bits(p, k, 24, 34, 10, 20, EARTH, 110, 12, 2, 0.4)


def bone(p, k):
    bits(p, k, 24, 26, 16, 21, WEB, 120, 6, 2)
    if k < 0.4:
        for i in range(8):
            w = i * math.tau / 8
            p.line(24 + math.cos(w) * 3, 26 + math.sin(w) * 3, 24 + math.cos(w) * (5 + 18 * k), 26 + math.sin(w) * (5 + 18 * k), WEB[3])


def stone(p, k):
    bits(p, k, 24, 26, 12, 14, ASH, 130, 8, 3)
    if k < 0.35:
        p.disc(24, 26, 8 * (1 - k * 2), [GOLD[3]] * 4, 1.0, True)


def rain(p, k):
    r = rnd(140)
    for i in range(13):
        x, d, y1 = r.uniform(5, 43), r.uniform(0, 0.55), r.uniform(28, 41)
        q = (k - d) / 0.3
        if 0 < q:
            y = min(y1 - 34 * (1 - min(q, 1)), y1)
            if q < 1.0 or k < 0.95:
                p.line(x - 2, y - 8, x, y, WOOD[2])
                p.dot(x, y, STEEL[3])
                p.dot(x - 3, y - 9, BLOOD[2], 2)
            if 1 <= q < 1.8:
                p.dot(x - 3, y, EARTH[3]), p.dot(x + 3, y - 1, EARTH[3])


def chips(p, k):
    heavy(p, k)
    if k > 0.25:
        bits(p, (k - 0.25) / 0.75, 32, 28, 14, 19, WOOD, 301, 9, 3)


def whistle(p, k):
    for i in range(3):
        q = k * 1.5 - i * 0.22
        if 0 < q < 1:
            p.ring(24, 14, 4 + q * 17, GOLD[3 - int(q * 2.9)], 0.8, 0.55, lambda a: math.sin(a) < 0.35)
    for i in range(6):  # the paws that come running
        q = k * 1.6 - i * 0.13
        if 0 < q < 1:
            x, y = 5 + i * 7, 38 - (i % 2) * 4
            p.dot(x, y, WOOD[3], 2), p.dot(x - 1, y - 2, WOOD[2]), p.dot(x + 1, y - 3, WOOD[2]), p.dot(x + 3, y - 2, WOOD[2])


def mud(p, k):
    bits(p, k, 24, 35, 10, 12, EARTH, 303, 7, 2, 0.4)


def net(p, k):
    q = min(k * 2.6, 1.0)
    cy, w = 4 + 22 * q, 6 + 12 * q
    fade = 1 if k < 0.75 else (2 if k < 0.9 else 3)
    for i in range(-6, 7):
        for t in np.linspace(-1, 1, 30):
            for s in (-1, 1):
                x = i * w / 5 + s * t * w * 0.5
                y = t * w * 0.62
                if (x / w) ** 2 + (y / (w * 0.7)) ** 2 < 1 and (int(x + y * 2) % fade == 0):
                    p.dot(24 + x, cy + y + (x / w) ** 2 * 5 * q, WEB[2] if s > 0 else WOOD[3])
    if q >= 1 and k < 0.8:
        for i in range(7):
            a = math.pi * i / 6
            p.dot(24 - math.cos(a) * w, cy + 5 + math.sin(a) * w * 0.35, STEEL[2], 2)


def candle(p, k):
    r = 6 + 16 * min(k * 2, 1)
    for i in range(22):
        a = i * math.tau / 22 + k
        if (i + int(k * 8)) % 3:
            p.line(24 + math.cos(a) * (r - 3), 24 + math.sin(a) * (r - 3) * 0.8, 24 + math.cos(a) * r, 24 + math.sin(a) * r * 0.8, GOLD[3 if k < 0.5 else 2])
    t = 9 * math.sin(min(k * 1.3, 1) * math.pi) + 2
    for j in range(int(t)):
        u = j / t
        p.dot(23 + math.sin(j + k * 20) * 0.8, 24 - j, FIRE[3 if u < 0.4 else 2], 3 if u < 0.4 else 2)


def tracks(p, k):
    for i in range(6):
        q = k * 1.7 - i * 0.14
        if 0 < q < 1.1:
            x, y = 4 + i * 6.5, 37 - i * 2.2 + (i % 2) * 3
            p.disc(x, y, 2.2, [BLOOD[0], BLOOD[1], BLOOD[2], BLOOD[2]], 0.6)
            p.dot(x + 3, y - 1, BLOOD[1])
    if k > 0.45:
        q = (k - 0.45) / 0.55
        for a in range(4):
            w = a * math.pi / 2 + math.pi / 4
            p.line(36 + math.cos(w) * (13 - 6 * q), 20 + math.sin(w) * (13 - 6 * q), 36 + math.cos(w) * (8 - 4 * q), 20 + math.sin(w) * (8 - 4 * q), BLOOD[3], 2)


CAP = [(96, 28, 30), (172, 48, 42), (222, 96, 70), (250, 240, 220)]


def shroom(p, x, y, t):
    """A mushroom, t of its height."""
    h = int(7 * t)
    if h < 1:
        return
    p.line(x, y, x, y - h, WEB[2], 2)
    if t > 0.4:
        p.grid([".1221.", "123221", "011110"], x - 2, y - h - 2, CAP)


def spores(p, k):
    for i, (x, y) in enumerate(((13, 38), (24, 41), (34, 37), (20, 33))):
        shroom(p, x, y, min(max(k * 2.4 - i * 0.2, 0), 1) * (1 if k < 0.9 else 0.6))
    r = rnd(307)
    for i in range(16):
        q = (k * 1.4 - r.uniform(0, 0.5))
        x = r.uniform(8, 40)
        if 0 < q < 0.9:
            p.dot(x + math.sin(q * 7 + i) * 2, 34 - q * 26, LEAF[3 if i % 3 else 2], 2 if i % 4 == 0 else 1)


def acid(p, k):
    if k < 0.25:
        for i in range(8):
            a = i * math.tau / 8
            p.line(24, 30, 24 + math.cos(a) * 40 * k, 30 + math.sin(a) * 24 * k, VENOM[3])
    r = rnd(309)
    for i in range(11):
        x, y = 24 + r.uniform(-17, 17), 35 + r.uniform(-7, 6)
        q = (k * 1.5 + r.random()) % 1
        if k < 0.92:
            p.ring(x, y - q * 9, 1 + q * 3.2, VENOM[3 if q < 0.6 else 2], 0.6, 0.9)
    bits(p, k, 24, 30, 10, 18, VENOM, 310, 8, 2)


def pikes(p, k):
    up = min(k * 4, 1.0) if k < 0.8 else max((1 - k) * 5, 0)
    for i in range(7):
        x = 6 + i * 6
        t = (15 + (i * 5) % 6) * up
        for j in range(int(t)):
            p.dot(x + j * 0.25, 39 - j, WOOD[2 if j % 4 else 1], 2)
        if t > 4:
            p.grid([".3.", "232", "121"], x + t * 0.25 - 0.5, 39 - t - 2, STEEL)
    if k < 0.4:
        bits(p, k * 2, 24, 39, 10, 16, EARTH, 311, 6, 2, 0.4)


def palm(p, k):
    if k < 0.75:
        s = 1 if k > 0.12 else 0.6
        c = FIRE if k < 0.5 else [FIRE[0], FIRE[0], FIRE[1], FIRE[2]]
        p.grid(["..2.2.2..", "..3.3.3..", "2.3.3.3..", "3.33333.2", "333333333", ".33333332", ".3333333.", "..33333..", "..23332.."], 20, 15, c)
    if k > 0.2:
        q = (k - 0.2) / 0.8
        p.ring(24, 20, 7 + 14 * q, FIRE[3 - int(q * 3.2)], 1.0, 0.85, lambda a: math.sin(a * 6 + 1) > -0.3)
        bits(p, q, 24, 20, 12, 20, FIRE, 313, 8, 2)


def burden(p, k):
    for i in range(3):
        q = k * 1.4 - i * 0.15
        if 0 < q < 1:
            y = 32 - q * 20
            p.grid([".22.22.", "2332332", "1333332", ".12332.", "..121..", "...1..."], 8 + i * 11, y + (i % 2) * 5, [BLOOD[0], BLOOD[1], BLOOD[2], BLOOD[3]])
    if k > 0.35:
        for i in range(10):
            a = i * math.tau / 10
            p.dot(24 + math.cos(a) * 18 * (1.2 - k), 26 + math.sin(a) * 11 * (1.2 - k), DARK[3], 2)


def rune_sign(p, cx, cy, big, t, k):
    """An old sign: a ring, and lines in it that light up one by one."""
    p.ring(cx, cy, 9 * big, t[2], 0.8, 0.6, lambda a: (a + math.pi) / math.tau < k * 2.5)
    p.ring(cx, cy, 6 * big, t[1], 0.6, 0.6, lambda a: (a + math.pi) / math.tau < k * 2.5 - 0.3)
    n = int(k * 14)
    marks = [((0, -5), (0, 5)), ((-5, 0), (5, 0)), ((-3, -3), (3, 3)), ((3, -3), (-3, 3)), ((0, -5), (-4, -2)), ((0, -5), (4, -2))]
    for i, ((x0, y0), (x1, y1)) in enumerate(marks[:n]):
        p.line(cx + x0 * big, cy + y0 * big * 0.6, cx + x1 * big, cy + y1 * big * 0.6, t[3 if i % 2 == 0 else 2])


def rune(p, k):
    rune_sign(p, 24, 34, 1.3, SOUL, k if k < 0.8 else 0.8)
    if k > 0.4:
        for i in range(9):
            x = 10 + i * 3.5
            p.line(x, 34, x, 34 - 16 * math.sin((k - 0.4) / 0.6 * math.pi) * (0.5 + (i * 7 % 5) / 8), SOUL[2 if i % 2 else 3])


def dig(p, k):
    bits(p, k, 24, 37, 18, 17, EARTH, 317, 14, 3, 0.4)
    if 0.2 < k < 0.8:
        for j in range(12):
            p.dot(28 + j * 0.6, 34 - j, WOOD[3], 2)
        p.grid(["222", "232", ".2."], 27, 34, STEEL)


def relic(p, k):
    y = 26 - 14 * min(k * 2, 1)
    if k < 0.92:
        p.grid([".01110.", "0123210", "1232321", "1322231", "1232321", "0123210", ".01110."], 21, y, [EARTH[1], EARTH[3], SOUL[2], SOUL[3]])
    for i in range(12):
        a = i * math.tau / 12 + k * 2
        q = max(k * 1.4 - 0.3, 0)
        if 0 < q < 1:
            p.line(24 + math.cos(a) * (5 + q * 14), y + 3 + math.sin(a) * (4 + q * 11), 24 + math.cos(a) * (8 + q * 16), y + 3 + math.sin(a) * (6 + q * 13), SOUL[3 - int(q * 2.9)])


def thorn_stem(p, x, y, t, lean, seed):
    r = rnd(seed)
    a = -math.pi / 2 + lean
    for j in range(int(t)):
        a += math.sin(j * 0.45 + seed) * 0.16
        x, y = x + math.cos(a), y + math.sin(a)
        p.dot(x, y, WOOD[2 if j % 3 else 3], 3 if j < t * 0.45 else 2)
        if j % 4 == 2:
            s = 1 if (j // 4) % 2 else -1
            p.line(x, y, x + s * 4, y - 3, WOOD[3]), p.dot(x + s * 4, y - 3, WEB[3])
        if j % 6 == 4:
            p.dot(x - 2, y, LEAF[2], 2)
    if t > 9:
        p.dot(x, y, BLOOD[2], 2)


def hedge(p, k):
    up = min(k * 2.6, 1.0) if k < 0.85 else max((1 - k) * 6, 0)
    for i in range(7):
        thorn_stem(p, 5 + i * 6, 42, (15 + (i * 7) % 9) * up, (-0.5, 0.35, -0.2, 0.5, -0.35, 0.2, 0.6)[i], 320 + i)
    if k < 0.4:
        bits(p, k * 2, 24, 41, 10, 18, EARTH, 321, 6, 2, 0.4)


def mirror(p, k):
    if k < 0.8:
        w = 9 * min(k * 5, 1)
        p.ring(24, 21, 13, GOLD[2], 1.2, 1.25) if w > 8 else None
        for y in range(9, 34):
            for x in range(int(24 - w), int(24 + w) + 1):
                if ((x - 24) / 10) ** 2 + ((y - 21) / 14) ** 2 < 1:
                    p.dot(x, y, ICE[3 if (x + y + int(k * 40)) % 13 < 3 else (2 if x + y < 46 else 1)])
    if k > 0.45:  # it breaks
        q = (k - 0.45) / 0.55
        r = rnd(325)
        for i in range(12):
            a, v = r.uniform(0, math.tau), r.uniform(8, 22)
            x, y = 24 + math.cos(a) * v * q, 21 + math.sin(a) * v * q + q * q * 9
            p.grid([["3.", "32"], ["23", ".2"], ["33", "1."]][i % 3], x, y, ICE)


def build(p, k):
    if k < 0.9:
        for i in range(4):
            q = min(max(k * 3 - i * 0.4, 0), 1)
            if q:
                y = 40 - i * 4 - (1 - q) * 18
                p.line(10 + i * 3, y, 38 - i * 3, y + (1 - q) * 8, WOOD[2 + i % 2], 3)
    bits(p, k, 24, 38, 14, 19, WOOD, 327, 11, 2)
    for i in range(3):  # hammer blows
        if abs(k - 0.25 - i * 0.22) < 0.07:
            for a in range(8):
                w = a * math.tau / 8
                p.line(17 + i * 7 + math.cos(w) * 2, 28 + math.sin(w) * 2, 17 + i * 7 + math.cos(w) * 7, 28 + math.sin(w) * 7, GOLD[3])


def seal(p, k):
    p.ring(24, 30, 21 * min(k * 2, 1), SOUL[2], 1.0, 0.6)
    rune_sign(p, 24, 30, 1.8, SOUL, k)
    for i in range(6):
        a = i * math.tau / 6 + 0.3
        t = 13 * math.sin(min(max(k * 1.5 - 0.2, 0), 1) * math.pi)
        for j in range(int(t)):
            p.dot(24 + math.cos(a) * 18, 30 + math.sin(a) * 11 - j, SOUL[3 if j > t - 3 else 2], 2)


def horn(p, k):
    cry(p, k)
    for i in range(8):  # they all come to him
        a = i * math.tau / 8 + 0.2
        r = 24 - 17 * min(k * 1.4, 1)
        if k < 0.85:
            x, y = 24 + math.cos(a) * r, 30 + math.sin(a) * r * 0.55
            p.line(x, y, x + math.cos(a) * 5, y + math.sin(a) * 3, GOLD[3], 2)


def gather(p, k):
    r = rnd(331)
    for i in range(14):
        a, v, d = r.uniform(0, math.tau), r.uniform(15, 23), r.uniform(0, 0.4)
        q = min(max((k - d) * 2.2, 0), 1)
        if 0 < q < 1:
            x, y = 24 + math.cos(a) * v * (1 - q), 26 + math.sin(a) * v * (1 - q) * 0.8 - math.sin(q * math.pi) * 7
            p.grid([["33...", ".222.", "...33"], ["..33", ".22.", "33.."], [".33.", "3223", ".22."]][i % 3], x - 2, y - 1, WEB)
    if k > 0.6:
        p.ring(24, 24, 6 + 26 * (k - 0.6), WEB[3], 1.0, 1.0, lambda a: math.sin(a * 5) > -0.4)


def wail(p, k):
    for i in range(4):
        q = k * 1.6 - i * 0.2
        if 0 < q < 1:
            r = 4 + q * 20
            for a in np.linspace(0, math.tau, 110):
                rr = r + math.sin(a * 7 + k * 14 + i) * 1.8
                p.dot(24 + math.cos(a) * rr, 24 + math.sin(a) * rr * 0.72, [ICE[3], ICE[2], DARK[3], DARK[2]][int(q * 3.9)])
    if k < 0.7:  # a face that cries
        p.grid([".33333.", "3333333", "3#333#3", "3#333#3", "3233323", "32#1#23", ".3###3.", "..333.."], 21, 9 - k * 6, [DARK[1], ICE[1], ICE[2], ICE[3]])


def briar(p, k):
    up = min(k * 3, 1.0) if k < 0.85 else max((1 - k) * 6, 0)
    for i in range(4):
        thorn_stem(p, 13 + i * 7, 39 + (i % 2) * 2, (9 + (i * 5) % 5) * up, (-0.7, -0.2, 0.3, 0.8)[i], 340 + i)
    if k < 0.3:
        p.ring(24, 38, 4 + k * 50, LEAF[3], 0.9, 0.5)


def stones(p, k):
    up = min(k * 2.2, 1.0)
    t = int(27 * up)
    if k < 0.93:
        for j in range(t):
            for x in range(-5, 6):
                c = 3 if x < -3 else (2 if x < 1 else (1 if x < 4 else 0))
                if j > t - 4 and abs(x) > 3 + (t - j) % 2:
                    continue
                p.dot(24 + x, 40 - j, ASH[c if (j + (x > 0) * 4) % 9 else 0])
        if t > 16:
            p.grid(["33333", "3...3", "3.3.3", "3...3", "33333"], 21, 40 - t + 7, SOUL)
        for o in (-6, 6):
            p.line(24 + o, 40, 24 + o, 37, ASH[1], 1)
    bits(p, k, 24, 40, 16, 21, ASH, 345, 9, 3, 0.4)


def wyrm(p, k):
    if k < 0.5:  # the earth opens
        for i in range(8):
            a = i * math.tau / 8 + 0.2
            p.line(24, 34, 24 + math.cos(a) * 44 * k, 34 + math.sin(a) * 24 * k, EARTH[0], 2)
            p.line(24, 33, 24 + math.cos(a) * 40 * k, 33 + math.sin(a) * 22 * k, LEAF[2])
    bits(p, k, 24, 33, 26, 24, EARTH, 351, 20, 3, 0.55)
    bits(p, min(k * 1.2, 1), 24, 33, 12, 22, LEAF, 352, 16, 2, 0.5)
    if k > 0.15:
        for i in range(6):
            q = min((k - 0.15) * 2.4, 1) if k < 0.85 else (1 - k) * 6
            thorn_stem(p, 24 + (i - 2.5) * 5, 38, (13 + i * 4 % 7) * q, (i - 2.5) * 0.35, 355 + i)


def standard(p, k):
    """The king's own colours: blue."""
    banner(p, k)
    for old, new in zip(BLOOD, [(24, 36, 84), (44, 74, 146), (86, 128, 196), (178, 208, 240)]):
        on = (p.a[..., :3] == np.array(old, np.uint8)).all(-1) & (p.a[..., 3] > 0)
        p.a[on, :3] = new


LOOKS = [("heavy", heavy), ("slash", slash), ("sweep", sweep), ("thrust", thrust), ("shield", shield), ("drum", drum), ("cry", cry), ("heal", heal), ("holy", holy), ("roots", roots), ("web", web),
         ("fire", fire), ("frost", frost), ("bolt", bolt), ("skull", skull), ("soul", soul), ("claw", claw), ("crack", crack), ("smoke", smoke), ("mark", mark), ("banner", banner), ("venom", venom), ("leaves", leaves),
         ("blood", blood), ("shadow", shadow), ("rupture", rupture), ("ash", ash), ("night", night), ("fortress", fortress), ("dust", dust), ("bone", bone), ("stone", stone), ("rain", rain),
         ("chips", chips), ("whistle", whistle), ("mud", mud), ("net", net), ("candle", candle), ("tracks", tracks), ("spores", spores), ("acid", acid), ("pikes", pikes), ("palm", palm), ("burden", burden), ("rune", rune),
         ("dig", dig), ("relic", relic), ("hedge", hedge), ("mirror", mirror), ("build", build), ("seal", seal), ("horn", horn), ("gather", gather), ("wail", wail), ("briar", briar), ("stones", stones), ("wyrm", wyrm), ("standard", standard)]


# ---------------------------------------------------------------- the ground

def hexagon():
    w, h = 30, 32
    m = np.zeros((h, w), bool)
    for y in range(h):
        t = (y + 0.5) / 8.0 if y < 8 else ((h - y - 0.5) / 8.0 if y >= 24 else 1.0)
        half = int(math.ceil(t * w / 2.0 - 1e-6)) if t < 1 else w // 2
        m[y, w // 2 - half:w // 2 + half] = True
    return m


HEX = hexagon()


def soft(seed, cell):
    r = rnd(seed)
    g = r.random((32 // cell + 3, 30 // cell + 3))
    y, x = np.mgrid[0:32, 0:30] / cell
    i, j = y.astype(int), x.astype(int)
    f, k = y - i, x - j
    return (g[i, j] * (1 - k) + g[i, j + 1] * k) * (1 - f) + (g[i + 1, j] * (1 - k) + g[i + 1, j + 1] * k) * f


def patch(p, tones, seed, thick=0.52, dither=True):
    n = soft(seed, 6) * 0.7 + soft(seed + 1, 3) * 0.3
    for y in range(32):
        for x in range(30):
            if HEX[y, x] and n[y, x] < thick and (not dither or n[y, x] < thick - 0.08 or (x + y) % 2):
                p.dot(x, y, tones[0 if n[y, x] < thick - 0.22 else (1 if n[y, x] < thick - 0.1 else 2)])


def g_web(p, i):
    for a in range(8):
        w = a * math.tau / 8 + 0.2
        p.line(15, 16, 15 + math.cos(w) * 14, 16 + math.sin(w) * 13, WEB[1])
    for f in (5, 9, 13):
        for a in range(8):
            w0, w1 = a * math.tau / 8 + 0.2, (a + 1) * math.tau / 8 + 0.2
            m = (w0 + w1) / 2
            p.line(15 + math.cos(w0) * f, 16 + math.sin(w0) * f * 0.95, 15 + math.cos(m) * f * 0.8, 16 + math.sin(m) * f * 0.78, WEB[2])
            p.line(15 + math.cos(m) * f * 0.8, 16 + math.sin(m) * f * 0.78, 15 + math.cos(w1) * f, 16 + math.sin(w1) * f * 0.95, WEB[2])
    r = rnd(200)
    for k in range(5):
        x, y = r.integers(4, 26), r.integers(5, 27)
        if (k + i) % 4 == 0:
            p.dot(x, y, WEB[3], 2)


def g_roots(p, i, many=5, seed=210, tones=WOOD, thorn=False):
    r = rnd(seed)
    for k in range(many):
        a = k * math.tau / many + 0.5
        x, y = 15 + math.cos(a) * 3, 17 + math.sin(a) * 3
        for j in range(16):
            a += r.uniform(-0.4, 0.4)
            x, y = x + math.cos(a) * 0.9, y + math.sin(a) * 0.8
            p.dot(x, y + 1, tones[0], 2)
            p.dot(x, y, tones[2 if j % 3 else 3], 2 if j < 9 else 1)
            if j % 5 == 4:
                sway = math.sin(i * math.pi / 2 + k) * 1.2
                if thorn:
                    p.line(x, y, x + sway, y - 5, tones[2]), p.dot(x + sway, y - 5, tones[3])
                else:
                    p.dot(x + 1 + sway, y - 2, LEAF[2], 2), p.dot(x + 1 + sway, y - 2, LEAF[3])


def g_trap(p, i):
    for a in range(12):
        w = a * math.tau / 12
        x, y = 15 + math.cos(w) * 7, 18 + math.sin(w) * 4.5
        p.dot(x, y, STEEL[1], 2)
        p.line(x, y, 15 + math.cos(w) * 4.6, 18 + math.sin(w) * 2.4 - 2, STEEL[3 if (a + i) % 4 == 0 else 2])
    p.disc(15, 18, 2.4, [WOOD[1], WOOD[2], WOOD[2], WOOD[3]], 0.7)
    p.line(22, 18, 27, 21, STEEL[1])


def g_fire(p, i):
    patch(p, [EARTH[0], (60, 24, 18), FIRE[0]], 220, 0.6)
    r = rnd(221)
    for k in range(13):
        x, y = r.uniform(4, 25), r.uniform(9, 28)
        q = (i / 4 + r.random()) % 1
        t = 3 + 5 * math.sin(q * math.pi)
        for j in range(int(t)):
            u = j / t
            p.dot(x + math.sin(j * 0.8 + i * 1.6 + k), y - j, FIRE[3 if u < 0.3 else (2 if u < 0.7 else 1)], 2 if u < 0.6 else 1)


def g_frost(p, i, seed=230, deep=False):
    patch(p, [ICE[2], ICE[2], ICE[1]] if not deep else [ICE[3], ICE[2], ICE[1]], seed, 0.66 if deep else 0.58)
    r = rnd(seed + 2)
    for k in range(7 if deep else 5):
        x, y, t = r.integers(5, 25), r.integers(12, 27), r.integers(4, 9 if deep else 6)
        for j in range(t):
            p.dot(x + (1 if j < t / 2 else 0), y - j, ICE[3]), p.dot(x + 1, y - j, ICE[1])
    for k in range(6):
        x, y = r.integers(4, 26), r.integers(5, 27)
        if (k + i) % 4 == 0:
            p.line(x - 1, y, x + 1, y, ICE[3]), p.line(x, y - 1, x, y + 1, ICE[3])


def g_mire(p, i):
    patch(p, [EARTH[0], EARTH[1], (60, 46, 30)], 240, 0.6)
    r = rnd(241)
    for k in range(5):
        x, y = r.integers(6, 24), r.integers(7, 26)
        q = (i + k) % 4
        if q < 3:
            p.ring(x, y, 1 + q, EARTH[2], 0.5, 0.6)


def g_hush(p, i, tones=ASH):
    patch(p, [tones[1], tones[1], tones[0]], 250, 0.44)
    r = rnd(251)
    for k in range(14):
        x, y = r.uniform(3, 27), (r.uniform(2, 30) + i * 3) % 30
        if 0 <= int(y) < 32 and HEX[int(y), int(x)]:
            p.dot(x, y, tones[2 + k % 2])


RUNES = [["2.2", "222", ".2.", ".2."], ["222", "2..", "222", "..2"], [".2.", "2.2", "222", "2.2"], ["2..", "22.", "2.2", "22."]]


def g_stones(p, i):
    t = SOUL
    p.ring(15, 16, 11, t[2 if i % 2 else 1], 0.7, 0.9)
    p.ring(15, 16, 6, t[1], 0.5, 0.9)
    for k in range(4):
        a = k * math.pi / 2 + 0.78
        p.grid(RUNES[k], 14 + math.cos(a) * 8, 14 + math.sin(a) * 7.5, [t[3] if (k + i) % 4 == 0 else t[2]] * 4)


def edge_line(p, tones, i, every=3):
    pad = np.pad(HEX, 1)
    inner = HEX & pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:]
    pad = np.pad(inner, 1)
    in2 = inner & pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:]
    for y, x in zip(*np.nonzero(inner & ~in2)):
        p.dot(x, y, tones[2 if (x + y + i * 2) % 8 < every else 1])


def g_shelter(p, i):
    edge_line(p, LEAF, i)
    r = rnd(260)
    for k in range(9):
        a = k * math.tau / 9 + i * 0.12
        p.grid([[".2", "31"], ["22", ".1"], ["3.", "21"]][k % 3], 14 + math.cos(a) * 10, 15 + math.sin(a) * 10, LEAF)


def g_wall(p, i):
    edge_line(p, STEEL, i)
    p.grid(["22222", "21312", "21312", ".212.", "..2.."], 12, 13, STEEL)


def g_fortress(p, i):
    edge_line(p, GOLD, i, 5)
    for x in range(30):
        for y in range(32):
            if HEX[y, x] and (x + y * 2 + i * 2) % 11 == 0:
                p.dot(x, y, GOLD[1])
    p.grid(["2222222", "2113112", "2133312", "2113112", ".21312.", "..222.."], 11, 13, GOLD)


def g_grove(p, i):
    patch(p, [LEAF[1], LEAF[1], LEAF[0]], 270, 0.6)
    r = rnd(271)
    for k in range(12):
        x, y = r.integers(4, 26), r.integers(7, 28)
        s = round(math.sin(i * math.pi / 2 + k))
        p.line(x, y, x + s, y - 4, LEAF[2])
        if k % 3 == 0:
            p.dot(x + s, y - 5, GOLD[2] if k % 2 else (226, 214, 222), 2)


def g_flag(p, i, big=False):
    edge_line(p, GOLD, i, 2)


def g_ash(p, i):
    patch(p, [(34, 32, 38), (48, 46, 52), (62, 58, 62)], 280, 0.8)
    r = rnd(281)
    for k in range(5):  # cracks that glow
        x, y = r.uniform(7, 23), r.uniform(8, 25)
        for j in range(5):
            p.dot(x, y, SOUL[1 if (k + i) % 4 else 2])
            x, y = x + r.uniform(-0.5, 1.4), y + r.uniform(-1, 1)
    for k in range(3):
        x, y = r.uniform(6, 24), 27 - (r.uniform(0, 20) + i * 5) % 20
        p.dot(x, y, ASH[2])


def g_mud(p, i):
    patch(p, [(58, 42, 28), (78, 58, 38), (100, 76, 50)], 290, 0.56)
    r = rnd(291)
    for k in range(6):
        x, y = r.integers(5, 25), r.integers(7, 26)
        p.dot(x, y, (140, 112, 78) if (k + i) % 4 else (180, 150, 110), 2)


def g_bones(p, i):
    r = rnd(292)
    for k in range(15):
        x, y = 15 + r.normal(0, 5.5), 21 + r.normal(0, 3.5)
        p.grid([["33...", ".222.", "...33"], ["...33", ".222.", "33..."], ["3223"], [".3.", ".2.", ".2.", "3.3"]][k % 4], x - 2, y - 1, WEB)
    p.grid([".3333.", "333333", "3##3##", "3##3##", ".33#3.", ".3#3#."], 8, 8, WEB)
    p.grid([".3333.", "333333", "##3##3", "##3##3", ".3#33.", ".#3#3."], 16, 11, WEB)
    p.edged()


def g_pikes(p, i):
    patch(p, [EARTH[0], EARTH[0], EARTH[1]], 293, 0.42)
    for k, (x, y) in enumerate(((5, 24), (11, 28), (16, 23), (21, 28), (25, 23))):
        t = 16 + k * 3 % 5
        for j in range(t):
            p.dot(x + j * (0.18 if k % 2 else -0.12), y - j, WOOD[2 if j % 5 else 1], 2)
        tx = x + t * (0.18 if k % 2 else -0.12)
        p.grid([".3.", "232", ".1."], tx - 0.5, y - t - 2, STEEL)
    p.edged()


def g_hedge(p, i):
    patch(p, [LEAF[0], LEAF[0], EARTH[0]], 294, 0.6)
    for k in range(6):
        thorn_stem(p, 4 + k * 4.4, 28 - (k % 2) * 4, 13 + (k * 5) % 7, math.sin(i * math.pi / 2 + k) * 0.06 + (-0.5, 0.5, -0.3, 0.4, -0.6, 0.2)[k], 400 + k)
    p.edged()


def g_pillar(p, i):
    for j in range(23):
        for x in range(-6, 7):
            c = 3 if x < -4 else (2 if x < 1 else (1 if x < 4 else 0))
            if j < 3 or j > 19:
                q = x
            elif abs(x) > 5:
                continue
            p.dot(15 + x, 28 - j, ASH[c if (x + 6) % 4 or j < 3 or j > 19 else max(c - 1, 0)])
    p.grid(["333", "3.3", "333", ".3.", "333"], 13, 13, [SOUL[2 if i % 2 else 3]] * 4)
    p.dot(10, 6, LEAF[2], 3), p.dot(18, 26, LEAF[2], 2), p.dot(9, 25, LEAF[1], 2)
    p.edged()


def g_acid(p, i):
    patch(p, [VENOM[1], VENOM[1], VENOM[0]], 296, 0.6)
    r = rnd(297)
    for k in range(7):
        x, y = r.integers(5, 25), r.integers(7, 27)
        q = (i + k) % 4
        if q < 3:
            p.ring(x, y - q, 1 + q * 0.8, VENOM[3 if q < 2 else 2], 0.5, 0.9)
        p.dot(r.integers(4, 26), r.integers(6, 28), VENOM[2])


def g_cloud(p, i):
    r = rnd(298)
    for k in range(9):
        a = k * 0.7 + i * 0.25
        x, y = 15 + math.cos(a) * r.uniform(2, 10), 16 + math.sin(a) * r.uniform(2, 10) - i % 2
        p.disc(x, y, r.uniform(3, 5.5), [VENOM[1], (170, 130, 50), FIRE[2], FIRE[3]], 0.85)


def g_spores(p, i):
    patch(p, [LEAF[0], LEAF[1], EARTH[1]], 299, 0.46)
    for x, y, t in ((8, 24, 1.0), (15, 28, 0.75), (21, 23, 1.0), (14, 18, 0.7)):
        shroom(p, x, y, t)
    r = rnd(300)
    for k in range(7):
        x, y = r.uniform(4, 26), 26 - (r.uniform(0, 22) + i * 5.5) % 22
        p.dot(x, y, LEAF[3])


def g_rune(p, i):
    rune_sign(p, 15, 16, 1.25, SOUL if i % 2 else [SOUL[1], SOUL[2], SOUL[3], SOUL[3]], 1)


def g_seal(p, i):
    edge_line(p, SOUL, i, 4)
    p.ring(15, 16, 9, SOUL[1], 0.6, 0.95)
    for k in range(6):
        a = k * math.tau / 6 + 0.26
        if (k + i) % 3:
            p.line(15 + math.cos(a) * 3, 16 + math.sin(a) * 3, 15 + math.cos(a) * 8, 16 + math.sin(a) * 7.6, SOUL[2])
    p.grid(RUNES[i], 14, 14, [SOUL[3]] * 4)


def g_sanctuary(p, i):
    patch(p, [LEAF[2], LEAF[1], LEAF[1]], 302, 0.5)
    edge_line(p, GOLD, i, 3)
    r = rnd(303)
    for k in range(9):
        x, y = r.integers(5, 25), r.integers(7, 26)
        p.grid([".3.", "323", ".3."], x, y - ((k + i) % 4 == 0), [LEAF[2], LEAF[2], GOLD[2], (250, 246, 236)])


def g_defiance(p, i):
    edge_line(p, [ICE[0], (52, 84, 142), (112, 160, 212), ICE[3]], i, 4)


def g_charge(p, i):
    p.disc(15, 19, 6.5, [EARTH[0], EARTH[1], EARTH[1], EARTH[2]], 0.6)
    p.grid(["..3", ".2.", ".2."], 16, 12, [WEB[1], WEB[1], WEB[2], FIRE[3 if i % 2 else 2]])
    for x, y in ((9, 17), (20, 21), (12, 22)):
        p.dot(x, y, EARTH[3])


def g_briar(p, i):
    for k in range(4):
        thorn_stem(p, 7 + k * 5, 27 - (k % 2) * 6, 9 + (k * 3) % 4, (-0.8, 0.5, -0.4, 0.8)[k] + math.sin(i * math.pi / 2 + k) * 0.08, 410 + k)


def g_formation(p, i):
    edge_line(p, GOLD, i, 5)
    p.grid([".2...2.", ".22.22.", "..222..", "..232..", ".22.22.", ".2...2."], 12, 13, GOLD)


def g_tremor(p, i):
    r = rnd(306 + i)
    for k in range(6):
        a = k * math.tau / 6 + 0.4
        x, y = 15, 16
        for j in range(11):
            p.dot(x, y, EARTH[0], 2)
            x, y = x + math.cos(a) * 1.2 + r.uniform(-0.8, 0.8), y + math.sin(a) * 1.1 + r.uniform(-0.7, 0.7)
    edge_line(p, BLOOD, i * 2, 6)
    for k in range(8):
        p.dot(r.integers(4, 26), r.integers(5, 27), EARTH[3], 2)


GROUND = [("web", g_web), ("roots", g_roots), ("thorns", lambda p, i: g_roots(p, i, 7, 212, WOOD, True)), ("trap", g_trap), ("fire", g_fire), ("frost", g_frost), ("winter", lambda p, i: g_frost(p, i, 235, True)), ("mire", g_mire),
          ("hush", g_hush), ("stones", g_stones), ("shelter", g_shelter), ("wall", g_wall), ("fortress", g_fortress), ("grove", g_grove), ("flag", g_flag), ("banner", g_flag), ("ash", g_ash),
          ("mud", g_mud), ("bones", g_bones), ("pikes", g_pikes), ("hedge", g_hedge), ("pillar", g_pillar), ("acid", g_acid), ("cloud", g_cloud), ("spores", g_spores), ("rune", g_rune), ("seal", g_seal), ("sanctuary", g_sanctuary),
          ("defiance", g_defiance), ("charge", g_charge), ("briar", g_briar), ("formation", g_formation), ("tremor", g_tremor), ("wyrmroots", lambda p, i: g_roots(p, i, 6, 214, WOOD, True))]

def dragon():
    """The ghost of a dragon in flight, 4 beats of its wings."""
    from PIL import ImageDraw
    w, h = 96, 64
    sheet = np.zeros((h, w * 4, 4), np.uint8)
    for i in range(4):
        im = Image.new("RGBA", (w, h))
        d = ImageDraw.Draw(im)
        up = [1.0, 0.35, -0.55, 0.1][i]
        lift = [0, 1, 3, 1][i]
        y0 = 36 - lift

        def wing(x, y, k, near):
            tips = [(x - 6 - 4 * k, y - 26 * up), (x - 20, y - 21 * up + 3), (x - 31, y - 10 * up + 5), (x - 27, y + 1 - 2 * up)]
            hand = (x + 5, y - 17 * up)
            t = SOUL if near else [SOUL[0], SOUL[0], SOUL[1], SOUL[1]]
            poly = [(x + 2, y), hand]
            for a_, b_ in zip(tips, tips[1:] + [(x - 12, y + 2)]):
                poly += [a_, ((a_[0] + b_[0]) / 2 + 3, (a_[1] + b_[1]) / 2 + (3 if up > 0 else -2))]
            d.polygon(poly, fill=(*t[1], 255))
            for tip in tips[:3]:
                d.line([hand, tip], fill=(*t[3], 255), width=1)
            d.line([(x + 1, y), hand], fill=(*t[3], 255), width=2)
            d.line([hand, tips[0]], fill=(*t[3], 255), width=1)

        wing(50, y0 - 2, 1, False)
        pts = []
        for k in range(40):  # tail, body, neck
            q = k / 39
            x = 8 + q * 66
            y = y0 + math.sin(q * 6.0 + 0.6 + i * 0.5) * (4.5 * (1 - q)) + (0 if q < 0.72 else -((q - 0.72) / 0.28) ** 1.4 * 9)
            thick = 1.0 + 5.2 * math.exp(-((q - 0.6) / 0.2) ** 2) + 1.3 * q
            pts.append((x, y, thick))
        for tone, off, less in ((1, 1.0, 0.0), (2, -0.4, 1.2), (3, -1.6, 2.8)):
            for x, y, t in pts:
                r = max(t - less, 0)
                if r > 0:
                    d.ellipse([x - r, y + off - r, x + r, y + off + r], fill=(*SOUL[tone], 255))
        for k in range(6, 36, 4):  # spines
            x, y, t = pts[k]
            d.line([(x, y - t), (x - 2, y - t - 3)], fill=(*SOUL[1], 255))
        for x in (45, 56):  # its claws
            d.line([(x, y0 + 5), (x - 4, y0 + 10)], fill=(*SOUL[2], 255), width=2)
        hx, hy = pts[-1][0], pts[-1][1]
        d.polygon([(hx - 3, hy - 4), (hx + 5, hy - 5), (hx + 14, hy - 1), (hx + 14, hy + 1), (hx + 3, hy + 2), (hx - 3, hy + 4)], fill=(*SOUL[2], 255))
        d.polygon([(hx + 1, hy + 3), (hx + 11, hy + 6), (hx + 2, hy + 6)], fill=(*SOUL[1], 255))
        d.line([(hx, hy - 4), (hx - 8, hy - 9)], fill=(*SOUL[3], 255), width=2)
        d.line([(hx + 2, hy - 5), (hx - 4, hy - 11)], fill=(*SOUL[3], 255))
        d.rectangle([hx + 5, hy - 3, hx + 6, hy - 2], fill=(*FIRE[3], 255))
        wing(47, y0 - 2, 0, True)
        p = Pic(w, h)
        p.a = np.array(im)
        p.a[..., 3] = np.where(p.a[..., 3] > 100, 255, 0)
        p.edged(SOUL[0])
        sheet[:, i * w:i * w + w] = p.a
    Image.fromarray(sheet, "RGBA").save(OUT / "dragon.png")
    return sheet


def main():
    rows = []
    for name, draw in LOOKS:
        row = []
        for i in range(N):
            p = Pic()
            draw(p, (i + 0.35) / N)
            row.append(p.a)
        rows.append(np.concatenate(row, 1))
    a = np.concatenate(rows, 0)
    Image.fromarray(a, "RGBA").save(OUT / "spells.png")
    ground = []
    for name, draw in GROUND:
        row = []
        for i in range(4):
            p = Pic(30, 32)
            draw(p, i)
            p.a[~HEX] = 0
            row.append(p.a)
        ground.append(np.concatenate(row, 1))
    g = np.concatenate(ground, 0)
    Image.fromarray(g, "RGBA").save(OUT / "ground.png")
    d = dragon()
    if "--sheet" in sys.argv:
        half = (len(LOOKS) + 1) // 2 * S
        im = Image.new("RGBA", (S * N * 2 + 340, half), (112, 88, 66, 255))
        im.alpha_composite(Image.fromarray(a[:half], "RGBA"), (0, 0))
        im.alpha_composite(Image.fromarray(a[half:], "RGBA"), (S * N, 0))
        im.alpha_composite(Image.fromarray(g, "RGBA"), (S * N * 2 + 6, 0))
        im.alpha_composite(Image.fromarray(d, "RGBA").crop((0, 0, 192, 64)), (S * N * 2 + 140, 0))
        im.convert("RGB").save(sys.argv[sys.argv.index("--sheet") + 1])


main()
