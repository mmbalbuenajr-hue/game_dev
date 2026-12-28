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


BARK = [hx(c) for c in ("1a130e", "33261b", "4d3a29", "664d37", "806347", "9a7b5a")]
MOSS = [hx(c) for c in ("16160d", "2a2c17", "414322", "575a2e", "6d703a", "858748")]
TIP = [hx(c) for c in ("4d3a26", "775b3b", "9c7b52", "b99a6c", "d2b688")]
WOOD = [hx(c) for c in ("20160f", "382819", "543c26", "6c4f33", "7c5c3b", "93714a")]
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
KINDS = 8          # different stretches of wall (Fort._variant)
UP, DOWN = 7, 4    # px a front's tallest trunk stands over the usual points, and its stones lie below the wall's foot
_wood = {}


def timber_sheet():
    """The palisade, the gate and the cabin off the OpenArt sheets (assets/art/home/source/oa_stuffs.png, oa_sheds.png)."""
    if not _wood:
        import make_house_sheets as S
        _wood["S"] = S
        _wood["logs"] = S._toned(S.swatch("stuffs", 0, 2, 453, 3), S.np.array([1.02, 0.96, 0.90]), 0.34)
        _wood["stones"] = S.stuff()["footing"].astype(float)
        _wood["planks"] = S.stuff()["floor_plank"].astype(float)
        _wood["sheds"] = S.boxes("sheds")
    return _wood


TRUNKS = [(3, 64), (74, 149), (157, 207), (217, 302), (311, 369), (378, 446)]  # where each lies in the picture


def trunk(rng, w, n, which=None):
    """n rows of a real log w px wide: colours, its edges dark."""
    t = timber_sheet()
    S, np = t["S"], t["S"].np
    x0, x1 = TRUNKS[rng.randrange(6) if which is None else which]
    tall = min(int(n * (x1 - x0) / w * 0.8), 380)
    y0 = 62 + rng.randrange(max(1, 384 - tall))
    c = S.shrunk(t["logs"][y0:y0 + tall, x0:x1], w, n, 0.8) * rng.uniform(0.86, 1.12)
    c[:, 0] *= 0.55
    c[:, -1] *= 0.36
    if w > 4:
        c[:, -2] *= 0.72
        c[:, 1] *= 1.12
    return np.clip(c, 0, 255)


def post(pic, rng, x, top, bottom, w, tip=True, moss=0, which=None):
    """An upright trunk off the sheet, axed to a point, from row `top` to `bottom`. No two alike."""
    c = trunk(rng, w, bottom - top, which)
    n = {4: 4, 5: 5, 6: 6, 7: 7, 8: 8}[w]
    lean = rng.choice((0, 0, 1, -1)) * 0.5
    for y in range(bottom - top):
        for i in range(w):
            col = c[y, i]
            if tip and y < n:
                half = (y + 1) / n * w / 2 + 0.2
                if abs(i + 0.5 - w / 2 - lean * (1 - y / n)) > half:
                    continue
                k = 3 if i < w * 0.4 else 2 if i < w * 0.7 else 1
                col = TIP[max(0, min(4, k + (y < 2) - (rng.random() < 0.2)))]
                pic.put(x + i, top + y, tuple(col[:3]) + (255,))
                continue
            if tip and y == n:
                col = col * 0.6
            up = bottom - top - 1 - y
            if moss and up < moss and rng.random() < 1.15 - up / moss:
                g = float(sum(col)) / 3
                col = (g * 0.86 + 8, g * 0.94 + 12, g * 0.52)
            pic.put(x + i, top + y, tuple(int(max(0, min(255, v))) for v in col) + (255,))


def widths(rng, total):
    out = []
    while total > 0:
        w = rng.choice((5, 5, 6, 6, 7, 8, 4))
        if total - w < 4:
            w = total if total <= 8 else total - 4 if total - 4 <= 8 else w
        out.append(w)
        total -= w
    return out


def footing(pic, rng, x0, x1, y, deep, lump=2):
    """Field stones packed against the foot, and grass that nobody cuts there."""
    st = timber_sheet()["stones"]
    ox, h = rng.randrange(90), 0
    for x in range(x0, x1):
        if (x - x0) % 5 == 0:
            h = rng.randrange(lump + 1)
        low = rng.randrange(2)
        for j in range(y + lump - h, y + deep - low):
            c = st[(j * 1) % 32, (x + ox) % 128] * (0.62 if j == y + deep - low - 1 else 1.12 if j == y + lump - h else 0.95)
            pic.put(x, j, tuple(int(max(0, min(255, v))) for v in c) + (255,))
    for _ in range((x1 - x0) // 6):
        x, n = rng.randrange(x0, x1), rng.randrange(3, 7)
        for k in range(n):
            pic.put(x + (k > n // 2) * rng.choice((-1, 0, 1)), y + deep - 1 - k, hx(rng.choice(("4e5c30", "65733c", "7f8a48"))))


def front(v):
    """South side of a wall: trunks of every width, each as tall as it grew, a beam, ropes, stones at the foot. 32 x (UP + P + H + DOWN)."""
    rng = random.Random(100 + v)
    pic = Pic(C, UP + P + H + DOWN)
    foot = UP + P + H
    x = 0
    for w in widths(rng, C):
        post(pic, rng, x, UP + rng.choice((-6, -4, -3, -2, -1, 0, 0, 1, 2)), foot, w, moss=8 + rng.randrange(9))
        x += w
    at = UP + P + 7                         # the beam the walkway rests on, never quite level
    b = trunk(rng, 5, C, 3 if v % 2 else 1)
    for i in range(C):
        y = at + round(0.9 * ((i / C * 2 - 1) ** 2) * (1 if v % 3 else -1))
        for j in range(5):
            pic.put(i, y + j, tuple(int(max(0, min(255, q))) for q in b[i, j] * (1.18 if j == 1 else 1.0)) + (255,))
        r = pic.p[i, y + 5]
        pic.put(i, y + 5, tuple(int(c * 0.5) for c in r[:3]) + (255,))
    for bx in (rng.randrange(2, 7), rng.randrange(16, 26)):   # rope lashings
        for j in range(-1, 6):
            pic.put(bx + (j % 2), at + j, TIP[3 if j < 3 else 2])
            pic.put(bx + 2 - (j % 2), at + j, TIP[1])
    footing(pic, rng, 0, C, foot - 5, 5 + DOWN)
    return pic


def rail_n(v):
    """The points along the north edge, from inside. 32 x (UP + P + 5); its last row lies 5 px south of the edge."""
    rng = random.Random(200 + v)
    pic = Pic(C, UP + P + 5)
    x = 0
    for w in widths(rng, C):
        post(pic, rng, x, UP + rng.choice((-6, -4, -2, -1, 0, 0, 1, 2)), UP + P + 4, w)
        x += w
    for i in range(C):
        pic.put(i, UP + P + 4, WOOD[0])
    return pic


def rail_side(v):
    """The points along the west edge, one behind the other. 9 x (UP + C + P); mirrored for the east."""
    rng = random.Random(300 + v)
    pic = Pic(9, UP + C + P)
    y = 0
    while y < C - 2:
        w = rng.choice((5, 6, 6, 7))
        t = UP + y + rng.choice((-5, -3, -1, 0, 0, 2))
        post(pic, rng, rng.choice((0, 1, 1, 2, 2)), t, min(UP + y + P + 7, UP + C + P), w)
        y += rng.choice((4, 5, 5, 6))
    return pic


def deck(v):
    """The walkway: split planks, worn pale in the middle, their ends where they happened to break off."""
    rng = random.Random(700 + v)
    t = timber_sheet()["planks"]
    pic = Pic(C, C)
    y = 0
    while y < C:
        h = min(rng.choice((4, 5, 5, 6)), C - y)
        row, off, k = rng.randrange(16) * 8, rng.randrange(128), rng.uniform(1.0, 1.42)
        a, b = rng.choice((0, 0, 0, 1)), C - rng.choice((0, 0, 0, 1))
        for i in range(C):
            worn = 1.0 + 0.16 * (1 - abs(i - C / 2) / (C / 2))
            for j in range(h):
                c = t[(row + min(j, 6)) % 128, (off + i) % 128] * k * worn * (0.42 if j == h - 1 else 1.14 if j == 0 else 1.0)
                if not a <= i < b:
                    c = c * 0.62
                pic.put(i, y + j, tuple(int(max(0, min(255, q))) for q in c) + (255,))
        y += h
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
    pic = Pic(C, UP + P + H + DOWN)
    foot = UP + P + H
    x = 0
    for w in widths(rng, C):
        post(pic, rng, x, UP + rng.choice((-3, -1, 0, 1)), UP + P + 9, w)
        x += w
    l, r = {"one": (5, 27), "left": (6, 32), "right": (0, 26)}[kind]
    top = foot - OPEN_H
    pic.rect(l, top, r - l, OPEN_H, CLEAR)
    pic.rect(0, top, C, OPEN_H + DOWN, CLEAR)
    for px, w in ([(0, 6), (26, 6)] if kind == "one" else [(0, 7)] if kind == "left" else [(25, 7)]):
        post(pic, rng, px, UP + P - 4, foot + 2, w, tip=False, moss=9)
        footing(pic, rng, px, px + w, foot - 4, 4 + DOWN)
    b = trunk(rng, 7, C, 3)                    # lintel
    for i in range(C):
        for j in range(7):
            pic.put(i, top - 7 + j, tuple(int(max(0, min(255, q))) for q in b[i, j] * 1.1) + (255,))
    reach = 7 if kind == "one" else 11         # braces
    for k in range(reach):
        for t in range(4):
            c = [BARK[1], BARK[5], BARK[4], BARK[0]][t]
            if kind in ("one", "left"):
                pic.put(l + k, top + reach - k - 3 + t, c)
            if kind in ("one", "right"):
                pic.put(r - 1 - k, top + reach - k - 3 + t, c)
    for ex in ([1, 25] if kind == "one" else [1] if kind == "left" else [26]):
        end(pic, ex, top - 6, 5)
        for j in range(3):
            pic.put(ex + 1 + j, top + 3, IRON[3])
            pic.put(ex + 1 + j, top + 16, IRON[3])
    return pic


def off_sheet(cell_, crop, w, h, sharp=0.7):
    """A part of oa_sheds.png (crop: the sheet's own pixels), made w x h."""
    t = timber_sheet()
    S = t["S"]
    b, a = t["sheds"][cell_]
    x0, y0, x1, y1 = crop
    im = S.picture(*S.fit(a[y0 - b[0]:y1 - b[0], x0 - b[1]:x1 - b[1]].copy(), w, h, 0.42, sharp))
    pic = Pic(w, h)
    pic.im = im.convert("RGBA")
    pic.p = pic.im.load()
    return pic


def leaf(w, flip, seed):
    """One leaf of a gate, shut."""
    left = (708, 890) if w > 12 else (760, 890)
    right = (902, 1070) if w > 12 else (902, 1020)
    x0, x1 = right if flip else left
    return off_sheet((2, 1), (x0, 866, x1, 1262), w, OPEN_H)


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


def shade(col, k=1.0):
    return tuple(int(max(0, min(255, v * k))) for v in col[:3]) + (255,)


def halved(rng, n, w, which=None):
    """A split log to step on, n px long and w across (n x w colours): its flat side up, trodden pale in the middle."""
    np = timber_sheet()["S"].np
    c = trunk(rng, 8, n, which)[:, 1:7] * 0.55 + np.array([124.0, 98.0, 66.0]) * rng.uniform(0.38, 0.5)
    c = c[:, [min(5, int(k * 6 / w)) for k in range(w)]]
    worn = 0.86 + 0.32 * np.clip(1.25 - np.abs(np.arange(n) - n / 2 + rng.uniform(-2, 2)) / (n / 2) * 1.5, 0, 1)
    return np.clip(c * worn[:, None, None], 0, 255)


def pole(pic, rng, x0, y0, x1, y1, thick, sag=0.0):
    """A pole from one point to another, lit from above, hanging a little."""
    long = max(abs(x1 - x0), abs(y1 - y0), 1)
    c = trunk(rng, max(4, thick), long + 1, 3)
    flat = abs(x1 - x0) >= abs(y1 - y0)
    for k in range(long + 1):
        t = k / long
        x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t + sag * 4 * t * (1 - t)
        for q in range(thick):
            col = shade(c[k, 1 + q % 3], (1.45, 1.1, 0.75, 0.5, 0.35)[q if thick > 2 else q * 2])
            pic.put(round(x) + (0 if flat else q), round(y) + (q if flat else 0), col)


def lashing(pic, x, y, w):
    for j in range(3):
        for i in range(w):
            pic.put(x + i, y + j, TIP[3 if (i + j) % 3 else 1])


def stairs_s():
    """Climbs north to a wall: split logs let into two leaning trunks, a pole to hold on either side. Ground 32 x RUN
    south of the wall; the picture starts H + P above the wall's edge and ends DOWN below the last step."""
    rng = random.Random(503)
    pic = Pic(C, RUN + H + P + DOWN)
    foot = H + P + RUN
    top = P
    for x in (2, C - 7):                       # the trunks that carry it
        c = trunk(rng, 5, foot - top)
        for y in range(top, foot):
            for i in range(5):
                pic.put(x + i, y, shade(c[y - top, i], 0.8))
    for y in range(top, foot):                 # it is dark between the steps
        for i in range(7, C - 7):
            pic.put(i, y, shade((40, 30, 22), 0.8 + 0.25 * ((i * 7 + y * 3) % 5 == 0)))
    y = top
    while y < foot - 3:
        d = min(rng.choice((5, 6, 6, 7)), foot - y)
        a, b = rng.choice((0, 1, 1, 2, 3)), C - rng.choice((0, 1, 1, 2, 3))
        c = halved(rng, C, d)
        tilt = rng.choice((0, 0, 0, 1, -1))
        for i in range(a, b):
            yy = y + (tilt if i > C * rng.uniform(0.45, 0.55) else 0)
            for q in range(d):
                k = 1.22 if q == 0 else 1.0 if q < d - 2 else 0.68 if q == d - 2 else 0.42
                k *= 0.7 if i in (a, b - 1) else 1.0
                pic.put(i, yy + q, shade(c[i, q], k))
        if y > foot - 26:                      # moss where few feet go
            for _ in range(5):
                i = rng.choice((rng.randrange(3, 10), rng.randrange(C - 10, C - 3)))
                pic.put(i, y + rng.randrange(0, 3), MOSS[rng.randrange(3, 6)])
        y += d + rng.choice((1, 2, 2))
    footing(pic, rng, 3, C - 3, y - 3, foot - y + 5, 1) # a doorstep of flat stones
    for side in (0, 1):                        # posts, no two alike, and the pole along them
        x = 0 if side == 0 else C - 5
        ys = [top + 7, top + 33 + rng.randrange(-3, 4), top + 58 + rng.randrange(-3, 4), foot - 1]
        tops = []
        for n, at in enumerate(ys):
            t = at - 14 - rng.randrange(0, 4)
            post(pic, rng, x + (rng.choice((0, 1)) if side == 0 else -rng.choice((0, 1))), max(0, t), at + 1, 5, moss=6 if n > 1 else 0)
            tops.append(max(0, t) + 7)
        for a, b in zip(tops, tops[1:]):
            pole(pic, rng, x + 1, a, x + 1 + rng.choice((0, 1)), b, 3)
        for t in tops:
            lashing(pic, x, t - 1, 5)
    footing(pic, rng, 0, 7, foot - 3, 3 + DOWN)
    footing(pic, rng, C - 7, C, foot - 3, 3 + DOWN)
    return pic


def stairs_n():
    """Climbs south to a wall (the wall hides most of it). Ground 32 x RUN north of the wall; the picture ends at the wall's edge."""
    rng = random.Random(510)
    pic = Pic(C, RUN + P + 4)
    o = P + 4                                  # row of the low end on the ground
    pic.rect(1, o, C - 2, RUN, WOOD[0])
    y = o
    while y < o + RUN - H:
        a, b = rng.choice((0, 1, 2)), C - rng.choice((0, 1, 2))
        c = halved(rng, C, 4)
        for i in range(a, b):
            for q in range(3):
                pic.put(i, y + q, shade(c[i, q], (1.2, 0.95, 0.45)[q]))
        y += 3
    for x in (0, C - 5):
        tops = []
        for g in (2, RUN - 6):
            y = round(o + g - H * g / RUN)
            t = max(0, y - P - rng.randrange(0, 4))
            post(pic, rng, x, t, y + 4, 5)
            tops.append(t + 6)
        pole(pic, rng, x + 1, tops[0], x + 1, tops[1], 3)
    return pic


def stairs_e():
    """Climbs west to a wall. Ground RUN x 32 east of the wall. Two pictures: steps and far rail, near side."""
    rng = random.Random(524)
    back, near = Pic(RUN, C + H + P), Pic(RUN, H + P + 1 + DOWN)
    o = H + P                                  # row of the ground's north edge (back); near ends at its south edge
    line = lambda x: H * (1 - x / RUN)         # how high the steps lie at x
    tops = []
    for x in (1, 22, RUN - 6):                 # the far posts and their pole
        y = round(o - line(x + 2.5))
        t = max(0, y - P - 2 - rng.randrange(0, 3))
        post(back, rng, x, t, y + 8, 5)
        tops.append((x + 2, t + 6))
    for a, b in zip(tops, tops[1:]):
        pole(back, rng, a[0], a[1], b[0], b[1], 3, 1.0)
    for x, t in tops:
        lashing(back, x - 2, t, 5)
    ends = []
    x = 0
    while x < RUN:                             # split logs lying across
        w = min(rng.choice((5, 6, 6, 7)), RUN - x)
        w = w if RUN - x - w >= 4 else RUN - x
        y = round(o - line(x + w / 2)) + 2
        a, b = rng.choice((0, 0, 1, 2)), C + rng.choice((0, 1, 1, 2))
        c = halved(rng, C + 3, w)
        for j in range(-2, C + 2):             # the drop from the step above, in the shade
            back.put(x, y + j, shade((34, 25, 18)))
            back.put(x + w - 1, y + j, shade((58, 43, 30)))
        for j in range(a, b):
            for i in range(w):
                k = 0.26 if i == 0 else 0.55 if i == 1 else 1.3 if i == w - 1 else 1.05
                back.put(x + i, y + j, shade(c[j, i], k * (0.72 if j in (a, b - 1) else 1.0)))
        if x > 24:
            for _ in range(3):
                back.put(x + rng.randrange(1, w), y + rng.choice((1, 2, 3, C - 4, C - 3, C - 2)), MOSS[rng.randrange(3, 6)])
        ends.append((x, w, b - C))
        x += w
    foot = H + P
    for x in range(RUN):                       # under it: dark, with wood stacked in the dry
        for y in range(round(foot - line(x)) + 5, foot):
            near.put(x, y, (24, 18, 13, 215))
    y = foot - 5
    row = 0
    while y > foot - 24:
        x = 7 + row * 2 + rng.randrange(2)
        while y - 3 > foot - line(x + 6) + 7:
            end(near, x, y + rng.choice((0, 0, 1)), rng.choice((5, 5, 4)), rng.choice((0, 1, 1)))
            x += 5
        y -= 4
        row += 1
    for x, w in ((0, 6), (24, 5), (RUN - 6, 5)):   # the posts it stands on
        post(near, rng, x, min(round(foot - line(x + w / 2)) + 4, foot - 3), foot + 1, w, tip=False, moss=8)
    c = trunk(rng, 7, RUN + 4, 3)
    for x in range(RUN):                       # the leaning trunk the steps are let into
        y = round(foot - line(x + 0.5) + 0.7 * ((x / RUN * 2 - 1) ** 2)) + 3
        for q in range(6):
            if y + q <= foot:
                near.put(x, y + q, shade(c[x, q], (1.35, 1.2, 1.05, 0.85, 0.6, 0.35)[q]))
    for x, w, out in ends:                     # the steps' sawn ends on it
        y = round(foot - line(x + w / 2)) + 1
        for q in range(4):
            for i in range(w):
                if (q in (0, 3) and i in (0, w - 1)):
                    continue
                col = TIP[2] if 0 < q < 3 and 0 < i < w - 1 else TIP[3] if q == 0 else BARK[1]
                near.put(x + i, y + q + (out > 1), shade(col, rng.uniform(0.86, 1.04)))
    tops = []
    for x in (0, 23, RUN - 6):                 # the near posts and pole, up to the hip
        y = round(foot - line(x + 2.5)) + 3
        t = max(0, y - P - 2 - rng.randrange(0, 3))
        post(near, rng, x, t, min(y + 6, foot + 1), 5)
        tops.append((x + 2, t + 6))
    for a, b in zip(tops, tops[1:]):
        pole(near, rng, a[0], a[1], b[0], b[1], 3, 1.0)
    for x, t in tops:
        lashing(near, x - 2, t, 5)
    footing(near, rng, 0, 9, foot - 4, 4 + DOWN)
    footing(near, rng, 22, 31, foot - 3, 3 + DOWN)
    footing(near, rng, RUN - 9, RUN, foot - 3, 3 + DOWN)
    return back, near


CAB = 36        # the cabin's eaves over the walkway
RW, RH = 42, 46 # roof picture


def tower_front():
    """A tower's foot: the thickest trunks, braced, on a bed of stones. 38 x (H + 2 + DOWN)."""
    rng = random.Random(600)
    pic = Pic(38, H + 2 + DOWN)
    x = 0
    for w in (7, 6, 6, 6, 6, 7):
        post(pic, rng, x, 0, H + 2, w, tip=False, moss=12)
        x += w
    for n, (y, which) in enumerate(((3, 3), (20, 1))):
        b = trunk(rng, 6, 38, which)
        for i in range(38):
            for j in range(6):
                pic.put(i, y + j, tuple(int(max(0, min(255, q))) for q in b[i, j] * 1.08) + (255,))
            pic.put(i, y + 6, BARK[0])
        end(pic, 0, y, 6)
        end(pic, 32, y, 6)
    footing(pic, rng, 0, 38, H - 5, 7 + DOWN, 3)
    return pic


def railing(w):
    return off_sheet((2, 0), (142, 1108, 460, 1212), w, 13)


def railing_old(w):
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
    """The cabin's shingled hat."""
    return off_sheet((2, 0), (44, 766, 552, 1000), 52, 36)


def gate_roof(w, h):
    return off_sheet((2, 2), (1168, 922, 1778, 1216), w, h)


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
    for v in range(KINDS):
        out["front_%d" % v] = front(v)
        out["rail_n_%d" % v] = rail_n(v)
        out["rail_w_%d" % v] = rail_side(v)
        out["top_%d" % v] = deck(v)
    for k in ("one", "left", "right"):
        out["gate_" + k] = gate(k)
    out.update({"leaf_l": leaf(11, False, 71), "leaf_r": leaf(11, True, 72), "leaf_wide_l": leaf(24, False, 73),
        "leaf_wide_r": leaf(24, True, 74), "leaf_open_l": leaf_open(False), "leaf_open_r": leaf_open(True),
        "door_out": door_out(False), "stairs_s": stairs_s(), "stairs_n": stairs_n(), "stairs_e": e_back,
        "stairs_e_near": e_near, "tower_front": tower_front(), "railing": railing(C), "railing_side": railing_side(),
        "cab_post": cab_post(), "roof": roof(), "beam": beam(), "inner_post": inner_post(), "lantern": lantern(),
        "tower_floor": deck(20), "gate_roof": gate_roof(80, 38), "gate_roof_one": gate_roof(50, 30)})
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
