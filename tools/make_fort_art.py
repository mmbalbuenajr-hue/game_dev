#!/usr/bin/env python3
"""Draws the wooden fort's pieces (walls, gates, towers, stairs) into assets/art/fort/fort.png, with where
each one lies in data/world/fort_art.json (name -> [x, y, w, h]). Every piece keeps to the same measures as
game/fort/fort.gd: a cell is 32x32 px of ground, the walkway lies H px up, the stakes stand P px over it.
With `--mock out.png` it also puts a small fort together for a look.
The bag's icons (assets/art/items/wooden_*.png) too."""
import json, os, random, sys
from PIL import Image

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(HERE, "assets/art/fort")
C, H, P, RUN = 32, 36, 9, 48


def hx(s):
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


BARK = [hx(c) for c in ("17130f", "2a2118", "3d3022", "513f2c", "675038", "7f6546")]
MOSS = [hx(c) for c in ("14130d", "242316", "35331f", "45432a", "555234", "656042")]
TIP = [hx(c) for c in ("4d3a22", "7a5d35", "a07c49", "c19c62", "dcbd84")]
WOOD = [hx(c) for c in ("1c130d", "2f2015", "44301f", "573e28", "6a4d32", "80603f")]
ROOF = [hx(c) for c in ("14161a", "24282b", "363c3c", "4a514e", "606860", "7b8374")]
IRON = [hx(c) for c in ("14161a", "2c3036", "474d55", "6b727a")]
CLEAR = (0, 0, 0, 0)


class Pic:
    def __init__(self, w, h):
        self.im = Image.new("RGBA", (w, h), CLEAR)
        self.p = self.im.load()
        self.w, self.h = w, h

    def put(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.p[x, y] = c

    def rect(self, x, y, w, h, c):
        for j in range(y, y + h):
            for i in range(x, x + w):
                self.put(i, j, c)

    def paste(self, pic, x, y):
        self.im.alpha_composite(pic.im, (0, 0)) if False else None
        for j in range(pic.h):
            for i in range(pic.w):
                if pic.p[i, j][3]:
                    self.put(x + i, y + j, pic.p[i, j])


# columns of a round log lit from the upper left, by width
ROUND = {4: [2, 4, 3, 1], 5: [2, 4, 4, 2, 0], 6: [2, 4, 5, 3, 2, 0], 7: [1, 3, 5, 4, 3, 2, 0], 8: [1, 3, 5, 5, 4, 3, 2, 0]}


def bark(rng, w, n):
    """n rows of a log's bark: shade indexes, with long cracks and knots."""
    base = ROUND[w]
    rows = [list(base) for _ in range(n)]
    for _ in range(max(2, w * n // 22)):
        c, r, l = rng.randrange(1, w - 1), rng.randrange(n), rng.randrange(3, 9)
        d = rng.choice([-1, -1, -2, 1])
        for k in range(r, min(n, r + l)):
            rows[k][c] = max(0, min(5, rows[k][c] + d))
    return rows


def stake(pic, rng, x, top, bottom, w=5, tip=True, moss=0, dim=0):
    """An upright log from row `top` (its point) to `bottom` (one past its foot)."""
    y0 = top
    if tip:
        cone = {4: [1, 2, 2, 4], 5: [1, 1, 3, 3, 5], 6: [2, 2, 4, 4, 6], 7: [1, 3, 3, 5, 7]}[w]
        for k, cw in enumerate(cone):
            left = x + (w - cw) // 2
            for i in range(cw):
                t = i / max(cw - 1, 1)
                c = 4 if t < 0.3 and cw > 1 else 3 if t < 0.55 else 2 if t < 0.85 else 1
                if cw == 1:
                    c = 3
                pic.put(left + i, top + k, TIP[max(0, c - dim)])
        y0 = top + len(cone)
        for i in range(w):
            pic.put(x + i, y0, TIP[0] if i < w - 1 else BARK[0])
        y0 += 1
    rows = bark(rng, w, max(1, bottom - y0))
    for k, row in enumerate(rows):
        y = y0 + k
        if y >= bottom:
            break
        up = bottom - 1 - y
        for i, s in enumerate(row):
            ramp = BARK
            if moss and (up < moss * 0.6 or (up < moss and rng.random() < 0.45)):
                ramp = MOSS
            s = s - dim - (1 if up < 2 and moss else 0)
            pic.put(x + i, y, ramp[max(0, s)])


def lying(pic, rng, x, y, w, h=5, ramp=BARK, ends=False, dim=0):
    """A log lying along x."""
    prof = {4: [3, 4, 2, 0], 5: [3, 5, 4, 2, 0], 6: [3, 5, 4, 3, 2, 0], 3: [4, 3, 0]}[h]
    for j in range(h):
        run = 0
        for i in range(w):
            if run <= 0 and rng.random() < 0.09:
                run, d = rng.randrange(3, 9), rng.choice([-1, -1, 1])
            s = prof[j] + (d if run > 0 and 0 < j < h - 1 else 0)
            run -= 1
            pic.put(x + i, y + j, ramp[max(0, min(5, s - dim))])
    if ends:
        end(pic, x, y, h)
        end(pic, x + w - h, y, h)


def end(pic, x, y, d=5, dim=0):
    """A sawn log end, seen face on."""
    shape = {4: ["0110", "1231", "1221", "0110"], 5: ["01110", "13431", "14231", "13321", "01110"],
             6: ["011110", "134431", "142241", "142231", "133331", "011110"]}[d]
    for j, row in enumerate(shape):
        for i, ch in enumerate(row):
            if ch == "0":
                pic.put(x + i, y + j, BARK[0])
            else:
                pic.put(x + i, y + j, TIP[max(0, int(ch) - dim)] if ch != "1" else BARK[2])


WIDTHS = [5, 6, 5, 5, 6, 5]


def front(v):
    """South side of a wall: the log face and, over the walkway, the stakes' points. 32 x (H + P)."""
    rng = random.Random(100 + v)
    pic = Pic(C, H + P)
    x = 0
    ws = WIDTHS[v % 3:] + WIDTHS[:v % 3]
    for i, w in enumerate(ws):
        stake(pic, rng, x, rng.choice([0, 0, 1, 2]), H + P, w, moss=9 + rng.randrange(6))
        x += w
    lying(pic, rng, 0, P + 6, C, 4)          # the beam the walkway rests on
    for bx in (3, 14, 25):                   # rope lashings
        for j in range(4):
            pic.put(bx + (j % 2), P + 6 + j, TIP[2 - j // 2])
            pic.put(bx + 2 - (j % 2), P + 6 + j, TIP[1])
    for i in range(C):
        for j, k in ((P + 10, 2),):
            r = pic.p[i, j]
            pic.put(i, j, tuple(int(c * 0.6) for c in r[:3]) + (255,))
    if v == 2:                               # crossed log ends now and then
        for k in range(5):
            end(pic, 13, P + 11 + k * 5, 5, dim=0 if k < 3 else 1)
    return pic


def rail_n(v):
    """The stakes along the north edge, from inside. 32 x (P + 5); its last row lies 5 px south of the edge."""
    rng = random.Random(200 + v)
    pic = Pic(C, P + 5)
    x = 0
    ws = WIDTHS[v % 3:] + WIDTHS[:v % 3]
    for w in ws:
        stake(pic, rng, x, rng.choice([0, 0, 1, 2]), P + 4, w)
        x += w
    for i in range(C):
        pic.put(i, P + 4, WOOD[0])
    return pic


def rail_side(v):
    """The stakes along the west edge, one behind the other. 6 x (C + P); mirrored for the east."""
    rng = random.Random(300 + v)
    pic = Pic(6, C + P)
    for k in range(7):
        y = 1 + round(k * (C - 2) / 6.4)
        stake(pic, rng, rng.choice([0, 0, 1]), y, min(y + P + 6, C + P), 5)
    for y in range(P + 4, C + P):
        if pic.p[5, y][3] == 0:
            pic.put(5, y, WOOD[0])
    return pic


def planks(w, h, seed, ramp=WOOD, board=5, lift=0):
    rng = random.Random(seed)
    pic = Pic(w, h)
    y = 0
    while y < h:
        b = min(board + rng.choice([0, 0, 1]), h - y)
        tone = rng.choice([-1, 0, 0, 0, 1])
        cut = rng.randrange(5, w - 5)
        for j in range(b):
            for i in range(w):
                s = 3 + tone + lift
                if j == 0:
                    s += 1
                if j == b - 1:
                    s = 0
                elif i == cut:
                    s = 1
                elif rng.random() < 0.10:
                    s -= 1
                pic.put(i, y + j, ramp[max(0, min(5, s))])
        # grain
        for _ in range(2):
            gx, gy = rng.randrange(w - 8), y + rng.randrange(1, max(2, b - 1))
            for i in range(rng.randrange(4, 9)):
                if gy < y + b - 1:
                    pic.put(gx + i, gy, ramp[max(0, 2 + tone + lift)])
        y += b
    return pic


OPEN_W, OPEN_H = 22, 29


def gate(kind):
    """South side of a gate, with the way through cut out. kind: one, left, right (halves of a double gate)."""
    rng = random.Random({"one": 1, "left": 2, "right": 3}[kind] + 400)
    pic = Pic(C, H + P)
    x = 0
    for w in WIDTHS:
        stake(pic, rng, x, rng.choice([0, 1]) + (0 if kind == "one" else 0), P + 8, w)
        x += w
    l, r = {"one": (5, 27), "left": (6, 32), "right": (0, 26)}[kind]
    for jx in ([0, 27] if kind == "one" else [0] if kind == "left" else [27]):
        w = 5
        stake(pic, rng, jx, P + 4, H + P, w, tip=False, moss=7)
    if kind == "left":
        stake(pic, rng, 5, P + 6, H + P, 4, tip=False, moss=6, dim=1)
        l = 8
    if kind == "right":
        stake(pic, rng, 23, P + 6, H + P, 4, tip=False, moss=6, dim=1)
        r = 24
    top = P + H - OPEN_H
    pic.rect(l, top, r - l, OPEN_H, CLEAR)
    lying(pic, rng, 0, top - 5, C, 6)         # lintel
    # braces
    reach = 7 if kind == "one" else 11
    for k in range(reach):
        for t in range(3):
            if kind in ("one", "left"):
                pic.put(l + k, top + reach - k - 1 - 0 + t - 2, [BARK[4], BARK[3], BARK[0]][t])
            if kind in ("one", "right"):
                pic.put(r - 1 - k, top + reach - k - 1 + t - 2, [BARK[4], BARK[3], BARK[0]][t])
    for y in range(top, top + reach):
        for x in range(l, r):
            pass
    for ex in ([1, 26] if kind == "one" else [2] if kind == "left" else [25]):
        end(pic, ex, top - 5, 5)
        for j in range(3):
            pic.put(ex + 1 + j, top + 1, IRON[2])
            pic.put(ex + 1 + j, top + 14, IRON[2])
    return pic


def leaf(w, flip, seed):
    """One door leaf, shut: upright boards, iron bands and studs."""
    rng = random.Random(seed)
    pic = Pic(w, OPEN_H)
    x = 0
    while x < w:
        b = min(5, w - x)
        if w - x - b < 3:
            b = w - x
        tone = rng.choice([0, 0, 1])
        for i in range(b):
            for y in range(OPEN_H):
                s = 3 + tone + (1 if i == 0 else 0)
                if i == b - 1:
                    s = 0
                elif rng.random() < 0.12:
                    s -= 1
                if y > OPEN_H - 4:
                    s -= 1
                pic.put(x + i, y, WOOD[max(0, min(5, s))])
        x += b
    for y in (6, 20):
        for i in range(w):
            pic.put(i, y, IRON[3 if i % 4 else 2])
            pic.put(i, y + 1, IRON[2])
            pic.put(i, y + 2, IRON[0])
        for i in range(2, w, 5):
            pic.put(i, y, hx("a5abb0"))
    rx = w - 4 if not flip else 2             # ring by the meeting edge
    for (i, j) in ((0, 0), (1, 0), (0, 1), (1, 1), (0, 2), (1, 2)):
        if j != 1:
            pic.put(rx + i, 12 + j, IRON[3])
    pic.put(rx - 1, 13, IRON[2])
    pic.put(rx + 2, 13, IRON[1])
    return pic


def leaf_open(flip):
    """A leaf swung in against the side of the passage: only its edge and a sliver of its face show."""
    pic = Pic(5, OPEN_H)
    for y in range(OPEN_H):
        for i in range(5):
            s = [4, 3, 2, 1, 0][i]
            if y in (6, 7, 20, 21):
                c = IRON[max(0, 3 - i)]
            else:
                c = WOOD[max(0, s - (1 if y > OPEN_H - 5 else 0))]
            if y >= i // 2 and y < OPEN_H - (3 - i // 2 if i > 1 else 0):
                pic.put(4 - i if flip else i, y, c)
    return pic


def door_out(flip):
    """A leaf of a gate in a wall that runs north-south, swung out over the path: broad side to us."""
    src = leaf(16, flip, 77)
    return src


def tread(pic, x, y, w, h, tone=0):
    for j in range(h):
        for i in range(w):
            pic.put(x + i, y + j, WOOD[max(0, min(5, 4 + tone - (1 if j else 0)))])


def stairs_s():
    """Climbs north to a wall. Ground 32 x RUN south of the wall; the picture starts H + P above the wall's edge."""
    rng = random.Random(500)
    pic = Pic(C, RUN + H + P)
    o = H + P                                  # row of the wall's edge on the ground
    n = 12
    for k in range(n):                         # k = 0 at the top
        g0, g1 = k * RUN / n, (k + 1) * RUN / n
        h = H * (1 - (k + 0.5) / n)
        y0, y1 = round(o + g0 - H * (1 - k / n)), round(o + g1 - H * (1 - (k + 1) / n))
        tone = rng.choice([0, 0, -1, 1])
        for y in range(y0, y1):
            j = y - y0
            for i in range(C):
                s = 5 if j == 0 else 4 if j < 3 else 3 if j == 3 else 1 if j < y1 - y0 - 1 else 0
                s += tone if j < 4 else 0
                if j < 4 and rng.random() < 0.09:
                    s -= 1
                pic.put(i, y, WOOD[max(0, min(5, s))])
    for side in (0, 1):                        # stakes down both sides
        for k in range(10):
            g = 3 + k * (RUN - 3) / 9.0
            h = H * (1 - g / RUN)
            foot = round(o + g)
            top = round(o + g - h - P + 1)
            x = rng.choice([0, 0, 1]) if side == 0 else C - 5 - rng.choice([0, 0, 1])
            stake(pic, rng, x, top, min(foot, top + 17) if k < 9 else foot, 5, moss=4 if k > 6 else 0)
    return pic


def stairs_n():
    """Climbs south to a wall (the wall hides most of it). Ground 32 x RUN north of the wall; the picture ends at the wall's edge."""
    rng = random.Random(510)
    pic = Pic(C, RUN + P + 4)
    o = P + 4                                  # row of the low end on the ground
    n = 6
    for k in range(n):
        y0, y1 = round(o + k * (RUN - H) / n), round(o + (k + 1) * (RUN - H) / n)
        for y in range(y0, max(y1, y0 + 1)):
            for i in range(C):
                pic.put(i, y, WOOD[(5 if y == y0 else 1) - (1 if rng.random() < 0.1 and y == y0 else 0)])
    pic.rect(0, o + RUN - H, C, H, WOOD[0])
    for side in (0, 1):
        for k in range(5):
            g = 3 + k * (RUN - 5) / 4.0
            y = round(o + g - H * g / RUN)
            x = 0 if side == 0 else C - 5
            stake(pic, rng, x, y - P, y + 3, 5)
    return pic


def stairs_e():
    """Climbs west to a wall. Ground RUN x 32 east of the wall. Two pictures: steps and far rail, near side."""
    rng = random.Random(520)
    back, near = Pic(RUN, C + H + P), Pic(RUN, H + P + 1)
    o = H + P                                  # row of the ground's north edge (back); near ends at its south edge
    n = 8
    w = RUN // n
    for k in range(9):                         # far stakes first
        x = round(k * (RUN - 5) / 8.0)
        y = round(o - H * (1 - (x + 2.5) / RUN))
        stake(back, rng, x, y - P + rng.choice([0, 1]), y + 6, 5)
    for k in range(n):                         # each step: a pale board across, its high side in shadow
        y = round(o - H * (1 - (k + 0.5) / n)) + 2
        for j in range(C):
            for i in range(w):
                s = [0, 2, 4, 5, 5, 4][i]
                if i > 1 and (rng.random() < 0.07 or j < 2):
                    s -= 1
                if 1 < i and j in (4, C - 5):
                    s = 2                      # pegs
                back.put(k * w + i, y + j, WOOD[s])
    base = H + P
    for k in range(n):                         # near side: the steps' ends in profile over upright boards
        y = round(base - H * (1 - (k + 0.5) / n)) + 1
        for i in range(w):
            x = k * w + i
            near.put(x, y, WOOD[5])
            near.put(x, y + 1, WOOD[4 if i else 2])
            near.put(x, y + 2, WOOD[0])
            for yy in range(y + 3, base + 1):
                up = base - yy
                s = [3, 4, 3, 2, 1, 0][i] - (1 if yy < y + 5 else 0) - (1 if rng.random() < 0.12 else 0)
                near.put(x, yy, (MOSS if up < 6 + rng.randrange(3) else BARK)[max(0, s)])
    for x, k in ((0, 0), (RUN - 5, n - 1)):    # a post at each end
        y = round(base - H * (1 - (k + 0.5) / n)) + 1
        stake(near, rng, x, y - 7, base + 1, 5, moss=6)
    for x in range(5, RUN - 5):                # the beam that carries the steps
        y = round(base - H * (1 - x / RUN)) + 8
        for q, c in enumerate((BARK[4], BARK[3], BARK[0])):
            if y + q < base:
                near.put(x, y + q, c)
    return back, near


CAB = 36        # the cabin's eaves over the walkway
RW, RH = 42, 46 # roof picture


def tower_front():
    """South side of a tower's foot: lying logs, their crossed ends up both edges. 36 x (H + 2)."""
    rng = random.Random(600)
    pic = Pic(36, H + 2)
    y = 0
    while y < H + 2:
        lying(pic, rng, 0, y, 36, 5, ramp=MOSS if y > H - 12 and rng.random() < 0.8 else BARK)
        y += 5
    for k in range(8):
        end(pic, 0 if k % 2 == 0 else 1, k * 5, 5, dim=1 if k > 5 else 0)
        end(pic, 31 if k % 2 == 0 else 30, k * 5, 5, dim=1 if k > 5 else 0)
    return pic


def railing(w):
    """Upright boards with a hand rail. w x 13."""
    rng = random.Random(610 + w)
    pic = Pic(w, 13)
    for x in range(0, w, 4):
        t = rng.choice([0, 0, -1])
        for y in range(1, 13):
            for i in range(3):
                pic.put(x + i, y, WOOD[max(0, [4, 3, 2][i] + t - (1 if y > 10 else 0))])
            pic.put(x + 3, y, WOOD[0])
    for x in range(w):
        pic.put(x, 0, BARK[5])
        pic.put(x, 1, BARK[4])
        pic.put(x, 2, BARK[1])
        pic.put(x, 9, WOOD[1])
    return pic


def railing_side():
    pic = Pic(4, C + 11)
    for y in range(C + 11):
        for i in range(4):
            if y < C:
                pic.put(i, y, BARK[[2, 5, 4, 1][i]] if y % 6 else BARK[2])
            else:
                pic.put(i, y, WOOD[[2, 3, 2, 0][i]])
    return pic


def cab_post():
    pic = Pic(5, CAB + 1)
    stake(pic, random.Random(620), 0, 0, CAB + 1, 5, tip=False)
    return pic


def roof():
    """Logs laid from back to front, a little uneven, sawn ends to us."""
    rng = random.Random(630)
    pic = Pic(RW, RH)
    x = 0
    for w in (6, 7, 6, 5, 6, 7, 5):
        top, bot = rng.choice([0, 1, 2]), RH - 6 - rng.choice([0, 1, 2, 3])
        prof = ROUND[w]
        rows = bark(rng, w, bot - top)
        for k, row in enumerate(rows):
            for i, s in enumerate(row):
                ramp = ROOF
                shade = 0 if k > 5 else -1
                c = ramp[max(0, min(5, s + shade))]
                if rng.random() < 0.05 and s > 1:
                    c = MOSS[min(5, s)]
                pic.put(x + i, top + k, c)
        for j in range(5):
            for i in range(w):
                edge = (j in (0, 4) and i in (0, w - 1))
                if edge:
                    continue
                ring = min(i, w - 1 - i, j, 4 - j)
                pic.put(x + i, bot + j, BARK[1] if ring == 0 else TIP[3 if (i + j) % 3 else 2] if ring == 1 else TIP[1])
        x += w
    for i in range(RW):                        # a cross log holding them down
        for j, s in enumerate((4, 3, 1)):
            if pic.p[i, 12 + j][3]:
                pic.put(i, 12 + j, ROOF[s])
            if pic.p[i, 30 + j][3]:
                pic.put(i, 30 + j, ROOF[s])
    return pic


def beam():
    """Under the eaves, between the front posts. 36 x 4."""
    pic = Pic(36, 4)
    lying(pic, random.Random(640), 0, 0, 36, 4)
    return pic


def inner_post():
    """Where two walkways meet at an inside corner. 6 x (P + 7)."""
    pic = Pic(6, P + 7)
    stake(pic, random.Random(650), 0, 0, P + 7, 6)
    return pic


def lantern():
    pic = Pic(5, 8)
    rows = [".kkk.", "k...k", "kkkkk", "kyYyk", "kyYyk", "kyoyk", "kkkkk", ".kkk."]
    col = {"k": IRON[0], "y": hx("e8a13c"), "Y": hx("ffe28a"), "o": hx("c9702a")}
    for j, r in enumerate(rows):
        for i, ch in enumerate(r):
            if ch in col:
                pic.put(i, j, col[ch])
    return pic


def pieces():
    e_back, e_near = stairs_e()
    out = {}
    for v in range(4):
        out["front_%d" % v] = front(v)
        out["rail_n_%d" % v] = rail_n(v)
        out["rail_w_%d" % v] = rail_side(v)
        out["top_%d" % v] = planks(C, C, 700 + v)
    for k in ("one", "left", "right"):
        out["gate_" + k] = gate(k)
    out.update({"leaf_l": leaf(11, False, 71), "leaf_r": leaf(11, True, 72), "leaf_wide_l": leaf(24, False, 73),
        "leaf_wide_r": leaf(24, True, 74), "leaf_open_l": leaf_open(False), "leaf_open_r": leaf_open(True),
        "door_out": door_out(False), "stairs_s": stairs_s(), "stairs_n": stairs_n(), "stairs_e": e_back,
        "stairs_e_near": e_near, "tower_front": tower_front(), "railing": railing(C), "railing_side": railing_side(),
        "cab_post": cab_post(), "roof": roof(), "beam": beam(), "inner_post": inner_post(), "lantern": lantern(),
        "tower_floor": planks(C, C, 777, lift=1)})
    return out


def atlas(parts):
    W, x, y, row = 256, 0, 0, 0
    where = {}
    for name in sorted(parts, key=lambda n: (-parts[n].h, n)):
        p = parts[name]
        if x + p.w + 2 > W:
            x, y, row = 0, y + row + 2, 0
        where[name] = [x, y, p.w, p.h]
        x += p.w + 2
        row = max(row, p.h)
    im = Image.new("RGBA", (W, y + row), CLEAR)
    for name, (px, py, w, h) in where.items():
        im.paste(parts[name].im, (px, py))
    return im, where


def icons():
    """16x16 pictures for the bag."""
    from PIL import ImageDraw
    out = {}
    def finish(im):
        src, dst = im.copy().load(), im.load()
        for y in range(16):
            for x in range(16):
                if src[x, y][3] == 0 and any(0 <= x + a < 16 and 0 <= y + b < 16 and src[x + a, y + b][3]
                                             for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    dst[x, y] = hx("141210")
        return im
    def logs(im, x0, top, bottom):
        for k in range(3):
            pic = Pic(16, 16)
            stake(pic, random.Random(k), x0 + k * 4, top + (k % 2), bottom, 4)
            im.alpha_composite(pic.im)
    im = Image.new("RGBA", (16, 16), CLEAR); logs(im, 2, 1, 15); d = ImageDraw.Draw(im)
    d.line((2, 9, 13, 9), fill=BARK[5]); d.line((2, 10, 13, 10), fill=BARK[1]); out["wooden_wall"] = finish(im)
    im = Image.new("RGBA", (16, 16), CLEAR); d = ImageDraw.Draw(im)
    for k in range(4):
        d.rectangle((1 + k * 3, 11 - k * 3, 14, 14 - k * 3 + (0 if k else 0)), fill=WOOD[2])
        d.rectangle((1 + k * 3, 11 - k * 3, 14, 11 - k * 3), fill=WOOD[5]); d.line((1 + k * 3, 12 - k * 3, 14, 12 - k * 3), fill=WOOD[4])
    out["wooden_stairs"] = finish(im)
    im = Image.new("RGBA", (16, 16), CLEAR); d = ImageDraw.Draw(im)
    d.rectangle((3, 4, 12, 14), fill=WOOD[3]); d.line((7, 4, 7, 14), fill=WOOD[0])
    for x in (5, 10): d.line((x, 4, x, 14), fill=WOOD[2])
    for y in (6, 11): d.line((3, y, 12, y), fill=IRON[3])
    for x in (1, 13): d.rectangle((x, 2, x + 1, 14), fill=BARK[4]); d.line((x + 1, 2, x + 1, 14), fill=BARK[2]); d.line((x, 1, x + 1, 1), fill=TIP[3])
    d.rectangle((1, 2, 14, 3), fill=BARK[5]); d.line((1, 3, 14, 3), fill=BARK[2]); out["wooden_gate"] = finish(im)
    im = Image.new("RGBA", (16, 16), CLEAR); d = ImageDraw.Draw(im)
    d.rectangle((2, 1, 13, 4), fill=ROOF[4])
    for x in range(2, 14, 3): d.line((x, 1, x, 4), fill=ROOF[2])
    for x in range(3, 14, 3): d.line((x, 5, x + 1, 5), fill=TIP[3])
    for x in (3, 12): d.line((x, 5, x, 9), fill=BARK[4])
    d.rectangle((4, 6, 11, 8), fill=hx("e8a13c")); d.rectangle((4, 8, 11, 8), fill=WOOD[1])
    for k, y in enumerate((9, 11, 13)): d.line((3, y, 12, y), fill=BARK[5]); d.line((3, y + 1, 12, y + 1), fill=BARK[2])
    for y in (9, 11, 13): im.putpixel((3, y), TIP[3]); im.putpixel((12, y), TIP[3])
    out["wooden_tower"] = finish(im)
    for name, im in out.items():
        im.save(os.path.join(HERE, "assets/art/items", name + ".png"))


if __name__ == "__main__":
    icons()
    parts = pieces()
    im, where = atlas(parts)
    os.makedirs(OUT, exist_ok=True)
    im.save(os.path.join(OUT, "fort.png"))
    json.dump(where, open(os.path.join(HERE, "data/world/fort_art.json"), "w"), indent=0, sort_keys=True)
    print("fort.png", im.size, len(where), "pieces")
