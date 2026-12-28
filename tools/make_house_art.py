"""The outside of the houses: walls of logs, stone and plaster (house_parts: into the house's sheet, make_home_art.py), and the roofs'
sheet (assets/art/home/roofs.png, data/home/roofs.json): thatch, shingles and boards as big swatches Roof (game/home/roof.gd) cuts its
slopes from, each also under snow, with ridges, eaves, chimneys, dormer windows and ivy. The stuffs and the doors, windows and dormers come from
the sheets of make_house_sheets.py; ridges, posts and eaves are drawn here in their colours."""
import json, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
import make_house_sheets as S

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
H = 44           # px a wall stands (Home.WALL)
SW, SH = 320, 208   # a swatch for a slope towards us
DW, DH = 112, 224   # one for the slopes either side of a gable: across = down the slope, down = along the ridge


def ramp(*cs):
    return np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in cs], np.uint8)


STUFF = S.stuff()


def tones(name, dark=0.45, lift=1.0, n=7):
    """Seven tones, dark to light, of a stuff: what is drawn beside it is of the same wood, straw or stone."""
    p = STUFF[name].reshape(-1, 3).astype(float)
    p = p[np.argsort(p @ [0.3, 0.59, 0.11])]
    r = np.array([p[int(q * (len(p) - 40)):int(q * (len(p) - 40)) + 40].mean(0) for q in np.linspace(0.01, 0.985, n)]) * lift
    r[0] *= dark
    return np.clip(r, 0, 255).astype(np.uint8)


THATCH = tones("thatch")
WOOD = tones("shingle", 0.6, 1.05)
GREY = tones("wall_stone", 0.6, 0.95)
LOG = tones("wall_log", 0.5, 1.0)
DAUB = ramp("4d463a", "72685a", "8d826f", "a49984", "b7ac95", "c7bda6")
IVY = ramp("1a2413", "2a3a1c", "3d5427", "557034", "718c46")
SNOW = ramp("7f8fa6", "a5b2c4", "c6d0dc", "dfe6ec", "f3f6f8")
AMBER = ramp("3a1d0c", "7a4416", "c07428", "e2a54a")


class Img:
    def __init__(self, w, h):
        self.a = np.zeros((h, w, 4), np.uint8)

    def put(self, x, y, c):
        if 0 <= x < self.a.shape[1] and 0 <= y < self.a.shape[0]:
            self.a[y, x, :3] = c
            self.a[y, x, 3] = 255

    def rect(self, x, y, w, h, c):
        for j in range(y, y + h):
            for i in range(x, x + w):
                self.put(i, j, c)

    def clear(self, x, y):
        if 0 <= x < self.a.shape[1] and 0 <= y < self.a.shape[0]:
            self.a[y, x] = 0

    @property
    def im(self):
        return Image.fromarray(self.a)


def pick(r, s):
    return r[max(0, min(len(r) - 1, int(s)))]


def of(name):
    p = Img(1, 1)
    c = STUFF[name]
    p.a = np.concatenate([c, np.full((*c.shape[:2], 1), 255, np.uint8)], -1)
    return p


def cell(where, w, h, crop=None, leaves=False, whole=True):
    """A part of a house off the sheet, made w x h. `crop`: only that much of it (the sheet's pixels)."""
    b, a = S.boxes("parts")[where]
    a = a.copy()
    if whole:
        a[..., 3] = S.nd.binary_fill_holes(a[..., 3] > 0)
    if leaves:
        a[..., 3] *= S.nd.binary_dilation(S.F.leafy(a), iterations=3)
    if crop:
        x0, y0, x1, y1 = crop
        a = a[y0 - b[0]:y1 - b[0], x0 - b[1]:x1 - b[1]]
    p = Img(1, 1)
    p.a = np.asarray(S.picture(*S.fit(a, w, h, 0.4), 40)).copy()
    return p


# ---------------------------------------------------------------- roofs

def snowed(p, seed, sides):
    """The same under snow: a blanket over the courses, thin at their lips, thinner toward the eaves."""
    a = p.a.copy()
    rng = np.random.default_rng(seed)
    h, w = a.shape[:2]
    luma = a[..., :3].astype(float).mean(axis=2)
    soft = S.nd.gaussian_filter(luma, 1.2, mode="wrap")
    k = np.clip((soft - np.percentile(soft, 4)) / (np.percentile(soft, 90) - np.percentile(soft, 4)), 0, 1)
    down = np.linspace(0, 1, w)[None, :] if sides else np.linspace(0, 1, h)[:, None]
    drift = S.F.noise((h, w), 26, rng) * 0.7 + S.F.noise((h, w), 7, rng) * 0.3
    bare = k < 0.10 + 0.16 * down + (drift < 0.30) * 0.35
    s = np.clip(np.round(2.0 + k * 1.5 + (drift - 0.5) * 1.6 - 0.5 * down), 1, 4).astype(int)
    a[..., :3] = np.where(bare[..., None], (a[..., :3] * 0.8 + SNOW[0] * 0.2).astype(np.uint8), SNOW[s])
    q = Img(1, 1); q.a = a
    return q


# ---------------------------------------------------------------- the roof's other parts

def ragged(name, seed):
    """The lower edge of a slope of shingles, boards, slabs or turf, 128 wide: each hangs down as far as it likes, none like the next."""
    r = random.Random(seed)
    t = STUFF[name].astype(float)
    p = Img(128, 12)
    x = 0
    row = {"slab": 60, "turf": 40}.get(name, 90)
    while x < 128:
        n = min({"slab": r.randrange(7, 15), "board": r.randrange(5, 8), "turf": r.randrange(2, 4)}.get(name, r.randrange(3, 7)), 128 - x)
        if 128 - x - n < 3:
            n = 128 - x
        d = r.choice((4, 5, 5, 6, 6, 7, 8) if name != "slab" else (6, 6, 7, 7, 8))
        k = r.uniform(0.86, 1.18)
        for i in range(n):
            deep = d - (r.random() < 0.2) - (1 if name == "slab" and i in (0, n - 1) else 0)
            for j in range(deep):
                c = t[(row + j) % 200, (x * 3 + i) % 320] * k * (1.12 if j == deep - 2 else 0.62 if j == deep - 1 else 1.0) * (0.72 if i == n - 1 and name != "turf" else 1)
                p.put(x + i, j, np.clip(c, 0, 255))
            p.put(x + i, deep, (22, 15, 11))
        x += n
    return p


def eave(kind, seed):
    """The lower edge of a slope, 128 wide: what hangs over the wall. Drawn over the slope's last rows."""
    rng = random.Random(seed)
    p = Img(128, 10)
    if kind == "thatch":  # the last course's tips
        t = STUFF["thatch"].astype(float)
        row = int(np.argmax([t[y:y + 8].mean() for y in range(100)]))
        for x in range(128):
            n = 6 + (x // 3 * 7 % 4) + rng.choice((0, 0, 1)) - (x % 5 == 0)
            for j in range(min(n, 9)):
                p.put(x, j, np.clip(t[row + j, x] * (1.0 if j < n - 3 else 0.72), 0, 255))
            p.put(x, min(n, 9), THATCH[0])
    else:
        for x in range(128):
            for j, s in ((0, 0), (1, 5), (2, 4), (3, 3), (4, 0)):
                p.put(x, j, pick(WOOD, s - (1 if 0 < j < 4 and rng.random() < 0.15 else 0)))
        for x in range(6, 128, 16):  # rafter ends
            p.rect(x, 5, 4, 3, WOOD[3]); p.rect(x, 5, 1, 3, WOOD[5]); p.rect(x, 8, 4, 1, WOOD[0]); p.rect(x + 4, 5, 1, 4, WOOD[0])
    return p


def ridge(seed):
    """The pole along the top, 64 wide, tied down."""
    rng = random.Random(seed)
    p = Img(64, 7)
    for x in range(64):
        for j, s in enumerate((0, 5, 6, 4, 3, 1, 0)):
            p.put(x, j, pick(LOG, s - (1 if 0 < j < 6 and rng.random() < 0.14 else 0)))
    for x in (12, 44):
        p.rect(x, 0, 3, 7, LOG[1]); p.rect(x + 1, 0, 1, 7, THATCH[4])
    return p


def ridge_up(seed):
    """The same seen from its end, running away from us: 7 wide, 64 long."""
    rng = random.Random(seed)
    p = Img(7, 64)
    for y in range(64):
        for i, s in enumerate((0, 5, 6, 5, 3, 2, 0)):
            p.put(i, y, pick(LOG, s - (1 if 0 < i < 6 and rng.random() < 0.14 else 0)))
    return p


def log_end(r=4):
    p = Img(2 * r + 1, 2 * r + 1)
    for y in range(2 * r + 1):
        for x in range(2 * r + 1):
            d = ((x - r) ** 2 + (y - r) ** 2) ** 0.5
            if d <= r + 0.3:
                p.put(x, y, LOG[0] if d > r - 0.7 else LOG[3] if d > r - 1.7 else LOG[6] if int(d) % 2 == 0 else LOG[5])
    return p


def crossed():
    """Two sticks pegged over the ridge of a thatched gable."""
    p = Img(17, 10)
    for i in range(17):
        for y0 in (int(i * 0.5), 8 - int(i * 0.5)):
            p.put(i, y0, LOG[5]); p.put(i, y0 + 1, LOG[1])
    return p


def timber(n, wide=5, seed=0):
    """A squared beam, `wide` across and n long, standing."""
    t = S.swatch("roofs", 1, 1, 680)
    x = (84, 168, 292, 364, 524)[seed % 5]
    b = S.shrunk(np.concatenate([t[:, x:x + 62]] * 2)[(seed * 97) % 300:][:max(n * 9, 60)], wide, n, 0.8) * 1.22 + 6
    b[:, 0], b[:, -1] = b[:, 0] * 0.4, b[:, -1] * 0.3
    return np.clip(b, 0, 255).astype(np.uint8)


def braced(p, x, y, dx, dy, seed):
    """A slanting timber from (x, y), four across."""
    t = timber(max(abs(dx), abs(dy)) + 1, 5, seed)
    n = len(t)
    for k in range(n):
        for i in range(5):
            p.put(int(round(x + dx * k / (n - 1))) + i - 2, int(round(y + dy * k / (n - 1))), t[k, i])


def gable_daub(stuff_="plaster"):
    """A gable's front of timber and plaster, 224 x 96, the same to both sides of its middle post (x 0)."""
    p = Img(1, 1)
    p.a = of(stuff_).a.copy()
    p.a[..., :3] = (p.a[..., :3] * 0.93).astype(np.uint8)
    for k, y in enumerate((30, 62)):
        t = timber(224, 5, k + 3)
        for x in range(224):
            for i in range(5):
                p.put(x, y + i, t[x, i])
    for k, x in enumerate((0, 28, 56, 84, 112, 140, 168, 196)):
        t = timber(96, 5, k)
        for y in range(96):
            for i in range(5):
                p.put((x - 2 + i) % 224, y, t[y, i])
    for m in (28, -28):
        braced(p, 112 + m + (3 if m > 0 else -3), 61, 22 if m > 0 else -22, -26, 2)
        braced(p, (m + (3 if m > 0 else -3)) % 224, 61, 22 if m > 0 else -22, -26, 4)
    return p


def vent():
    p = Img(9, 9)
    for y in range(9):
        for x in range(9):
            d = abs(x - 4) + abs(y - 4)
            if d <= 4:
                p.put(x, y, WOOD[5] if d == 4 else WOOD[0])
    return p


# ---------------------------------------------------------------- walls (64 px that go on without a seam)

LONG = 128  # px before a wall repeats itself (8 tiles)


def wall_log():
    p = of("wall_log")
    beam(p, LOG)
    return p


def beam(p, r):
    t = timber(p.a.shape[1], 5, 1)
    for x in range(p.a.shape[1]):
        for j in range(5):
            p.put(x, j, t[x, j])


def wall_stone():
    p = of("wall_stone")
    for x in range(p.a.shape[1]):
        p.put(x, 0, GREY[0]); p.put(x, 1, GREY[6]); p.put(x, 2, GREY[4])
    return p


def wall_daub():
    p = Img(LONG, H)
    p.a[..., :3], p.a[..., 3] = STUFF["plaster"][20:20 + H, 10:10 + LONG], 255
    for x in range(LONG):  # damp under the eaves
        for y in range(5, 10):
            p.a[y, x, :3] = (p.a[y, x, :3] * (0.62 + 0.07 * (y - 5))).astype(np.uint8)
    foot = of("wall_stone").a
    p.a[34:] = foot[H - 10:, :]
    for x0, way in ((32, 1), (64, -1), (96, 1), (128, -1)):
        if x0 in (32, 128):
            braced(p, x0 - 3 if way > 0 else x0 - 29, 29 if way > 0 else 8, -24 if way > 0 else 24, -21 if way > 0 else 21, x0 // 32)
    for k, x0 in enumerate((0, 32, 64, 96)):  # posts
        t = timber(H, 5, k)
        for y in range(34):
            for i in range(5):
                p.put((x0 - 2 + i) % LONG, y, t[y, i])
    t = timber(LONG, 5, 4)
    for x in range(LONG):
        for j in range(5):
            p.put(x, 30 + j, t[x, j])
    beam(p, LOG)
    return p


def wall_ochre():
    """Yellow limewash between dark timbers, a sill of field stone."""
    p = Img(LONG, H)
    p.a[..., :3], p.a[..., 3] = STUFF["wall_ochre"][30:30 + H, 20:20 + LONG], 255
    for y in range(5, 10):
        p.a[y, :, :3] = (p.a[y, :, :3] * (0.62 + 0.07 * (y - 5))).astype(np.uint8)
    p.a[36:, :, :3] = STUFF["footing"][8:16, :]
    for k, (x, y, dx, dy) in enumerate(((3, 32, 12, -26), (45, 32, -12, -26), (67, 32, 26, -25), (125, 32, -12, -26))):
        braced(p, x, y, dx, dy, k)
    for k, x0 in enumerate((0, 24, 48, 64, 96, 112)):
        t = timber(H, 5, k + 1)
        for y in range(36):
            for i in range(5):
                p.put((x0 - 2 + i) % LONG, y, t[y, i])
    t = timber(LONG, 5, 3)
    for x in range(LONG):
        for j in range(4):
            p.put(x, 33 + j, t[x, j])
    beam(p, LOG)
    return p


def wall_white():
    p = of("wall_white")
    p.a[35:, :, :3] = STUFF["footing"][6:15, :]
    p.a[35, :, :3] = (p.a[35, :, :3] * 0.6).astype(np.uint8)
    beam(p, LOG)
    return p


def wall_board():
    p = of("wall_board")
    p.a[37:, :, :3] = STUFF["footing"][10:17, :]
    p.a[37, :, :3] = (p.a[37, :, :3] * 0.5).astype(np.uint8)
    beam(p, LOG)
    return p


def wall_raised():
    """A store on staddle stones: boards, a sill, and under it the dark where no mouse gets up."""
    p = of("wall_board")
    for y in range(32, H):
        for x in range(LONG):
            p.put(x, y, (24, 18, 13) if y < 40 else (38, 30, 21))
    for x0 in (5, 37, 69, 101):
        for y in range(33, H):
            half = 7 if y < 36 else 3 if y < 39 else 4
            for i in range(-half, half + 1):
                c = GREY[5 if y in (33, 36) else 4 if i < 0 else 3] if abs(i) < half else GREY[1]
                p.put(x0 + i, y, c)
    t = timber(LONG, 5, 4)
    for x in range(LONG):
        for j in range(4):
            p.put(x, 29 + j, t[x, j])
    beam(p, LOG)
    return p


def wall_ashlar():
    p = of("wall_ashlar")
    for x in range(LONG):
        p.put(x, 0, GREY[0]); p.put(x, 1, GREY[6]); p.put(x, 2, GREY[5]); p.put(x, 3, GREY[1])
    p.a[37:, :, :3] = STUFF["footing"][10:17, :]
    return p


FACES = {"log": wall_log, "stone": wall_stone, "daub": wall_daub, "ochre": wall_ochre, "white": wall_white, "board": wall_board, "raised": wall_raised, "ashlar": wall_ashlar}
STONES = ("stone", "white", "ashlar")  # their doorways are arches of stone


def top(look, v):
    """What one sees of a wall from above, inside: 16 x 16."""
    p = Img(16, 16)
    p.a[..., :3], p.a[..., 3] = STUFF["top_stone" if look in STONES else "top_wood"][:, v * 16:v * 16 + 16], 255
    return p


# window: its cell, size, px of the wall over it, and where its panes are (the sheet's pixels)
WINDOWS = {"log": ((0, 4), 24, 18, 12, (1362, 112, 1461, 226)), "stone": ((0, 5), 13, 23, 10, (1642, 84, 1696, 242)), "white": ((0, 5), 13, 23, 10, (1642, 84, 1696, 242)), "ashlar": ((0, 5), 13, 23, 10, (1642, 84, 1696, 242)),
           "board": ((0, 4), 24, 18, 12, (1362, 112, 1461, 226)), "raised": ((0, 4), 20, 15, 10, (1362, 112, 1461, 226)), "ochre": ((1, 0), 19, 23, 9, (92, 440, 197, 548)), "daub": ((1, 0), 19, 23, 9, (92, 440, 197, 548))}


def window(look, how=""):
    """how: "" by day, "lit" only its panes with a light behind them, "winter" snow where its flowers were."""
    where, w, h, up, pane = WINDOWS[look]
    b = S.boxes("parts")[where][0]
    p, q = cell(where, w, h), Img(w, H)
    kx, ky = w / (b[3] - b[1]), h / (b[2] - b[0])
    if how == "lit":
        x0, y0, x1, y1 = round((pane[0] - b[1]) * kx), round((pane[1] - b[0]) * ky), round((pane[2] - b[1]) * kx), round((pane[3] - b[0]) * ky)
        for y in range(y0, y1):
            for x in range(x0, x1):
                if look in STONES and y - y0 < 2 and abs(x + 0.5 - (x0 + x1) / 2) > 1 + (y - y0) * 0.8:
                    continue
                line = (x + y) % 4 == 0 or (x - y) % 4 == 0
                q.put(x, y + up, AMBER[0 if line else 3 if y - y0 < (y1 - y0) * 0.3 else 2])
        return q
    if how == "winter" and look in ("daub", "ochre"):
        for y in range(h):
            for x in range(w):
                sy = b[0] + y / ky
                r, g, bl, al = (int(v) for v in p.a[y, x])
                if 536 < sy < 596 and al and (g > r * 0.98 or max(r, g, bl) > 120):
                    p.a[y, x, :3] = SNOW[2 + (x * 7 + y) % 3]
    q.a[up:up + h] = p.a
    return q


# doorway: its cell, size, and its opening on the sheet: (middle, half its width, its top, where its arch begins or 0)
DOORWAYS = {("wood", "one"): ((0, 0), 16, 39, (144, 59, 70, 0)), ("wood", "two"): ((0, 1), 32, 39, (445, 111, 70, 0)),
            ("stone", "one"): ((0, 2), 16, 42, (750, 57, 78, 138)), ("stone", "two"): ((0, 3), 32, 42, (1073, 114, 80, 178))}


def door(look, kind, face):
    """The frame round a doorway, 16 x H: one, or left and right of a wide one. The way through is cut out."""
    where, w, h, (mid, half, top_, arch) = DOORWAYS["stone" if look in STONES else "wood", "one" if kind == "one" else "two"]
    b = S.boxes("parts")[where][0]
    p = Img(w, H)
    p.a[:] = face.a[:, 16:16 + w] if look not in ("daub", "ochre") else face.a[:, 6:6 + w] if w == 16 else np.concatenate([face.a[:, 36:52], face.a[:, 36:52]], 1)
    f = cell(where, w, h).a
    on = f[..., 3] > 0
    p.a[H - h:][on] = f[on]
    kx, ky = (b[3] - b[1]) / w, (b[2] - b[0]) / h
    for y in range(h):
        for x in range(w):
            sx, sy = b[1] + (x + 0.5) * kx - mid, b[0] + (y + 0.5) * ky
            if abs(sx) < half and sy > top_ and (not arch or sy > arch or (sx / half) ** 2 + ((sy - arch) / (arch - top_)) ** 2 < 1):
                p.clear(x, y + H - h)
    if kind != "one":
        p.a = p.a[:, 16:] if kind == "right" else p.a[:, :16]
    return p


def leaf(w, flip):
    """A door's leaf, H - 9 tall."""
    if w == 12:
        return cell((0, 0), 12, H - 9, (87, 72, 203, 305))
    return cell((0, 1), 13, H - 9, (445, 72, 555, 305) if flip else (335, 72, 445, 305))


def leaf_open(flip):
    n = H - 9
    p = Img(4, n)
    for y in range(n):
        for i in range(4):
            c = LOG[(5, 3, 2, 0)[i]] if y not in (6, 7, 26, 27) else GREY[max(0, 4 - i)]
            p.put(3 - i if flip else i, y, c)
    return p


def post(look):
    """What stands at a house's front corners: crossed log ends, big quoins, or a beam."""
    p = Img(11, H)
    if look in ("log",):
        e = log_end(4)
        for k, y in enumerate(range(3, H - 6, 8)):
            for j in range(9):
                for i in range(9):
                    if e.a[j, i, 3]:
                        p.put(1 + i, y + j, e.a[j, i, :3])
    elif look in STONES:
        t = STUFF["wall_stone"].astype(float)
        for k, y in enumerate(range(0, H, 9)):
            w = 11 if k % 2 == 0 else 8
            for j in range(min(9, H - y)):
                for i in range(w):
                    c = t[(y + j) % 30 + 8, 20 + k * 13 + i] * 0.35 + GREY[4].astype(float) * 0.65
                    c = c * (0.35 if i in (0, w - 1) or j == 8 else 1.22 if j == 0 or i == 1 else 0.84 if j == 7 or i == w - 2 else 1.0)
                    p.put(i, y + j, np.clip(c, 0, 255))
    else:
        t = timber(H, 7, 2)
        for y in range(H):
            for i in range(7):
                p.put(1 + i, y, t[y, i])
    return p


def house_parts():
    out = {}
    for look, make in FACES.items():
        f = make()
        for v in range(LONG // 16):
            out["face_%s_%d" % (look, v)] = f.im.crop((v * 16, 0, v * 16 + 16, H))
        for v in range(4):
            out["top_%s_%d" % (look, v)] = top(look, v).im
        out["window_" + look], out["window_%s_lit" % look] = window(look).im, window(look, "lit").im
        for k in ("one", "left", "right"):
            out["door_%s_%s" % (look, k)] = door(look, k, f).im
        out["post_" + look] = post(look).im
        out["edge_h_" + look], out["edge_v_" + look] = edges(GREY if look in STONES else LOG)
    for look in ("daub", "ochre"):
        out["window_%s_winter" % look] = window(look, "winter").im
    for look, tint in PAINT.items():  # doors somebody has painted
        for n, im in (("one", leaf(12, False)), ("l", leaf(13, False)), ("r", leaf(13, True))):
            a = im.a.astype(float)
            g = (a[..., :3] @ [0.3, 0.59, 0.11])[..., None]
            wood = np.ptp(a[..., :3], axis=-1) > 9
            a[..., :3] = np.where(wood[..., None], np.clip(g * np.array(tint) * 1.25, 0, 255), a[..., :3])
            im.a = a.astype(np.uint8)
            out["leaf_%s_%s" % (n, look)] = im.im
    out["leaf_one"], out["leaf_l"], out["leaf_r"] = leaf(12, False).im, leaf(13, False).im, leaf(13, True).im
    out["leaf_open_l"], out["leaf_open_r"] = leaf_open(False).im, leaf_open(True).im
    return out


PAINT = {"ochre": (0.86, 1.02, 0.72), "white": (0.78, 0.94, 1.04), "ashlar": (1.0, 0.86, 0.72), "board": (1.18, 1.08, 0.92), "raised": (1.15, 1.06, 0.92), "daub": (1.24, 0.88, 0.70)}
UP = 30          # px an upper floor stands (Roof.STOREY)


def upper(look):
    """The face of an upper floor, 128 x UP, and its window (dark, lit)."""
    p = Img(1, 1)
    p.a = FACES[look]().a[3:3 + UP].copy()
    p.a[:3, :, :3] = (p.a[:3, :, :3] * 0.55).astype(np.uint8)
    return p


def upper_window(lit):
    p = cell((1, 4), 15, 16, (1344, 506, 1457, 630))
    if lit:
        a = p.a
        dark = (a[..., :3].max(-1) < 74) & (a[..., 3] > 0)
        q = Img(15, 16)
        for y in range(3, 13):
            for x in range(3, 12):
                if dark[y, x]:
                    q.put(x, y, AMBER[3 if y < 6 else 2])
        return q
    return p


def edges(r):
    a, b = Img(16, 3), Img(3, 16)
    for i in range(16):
        for j, s in enumerate((0, 6, 4)):
            a.put(i, j, r[s]); b.put(j, i, r[s])
    return a.im, b.im


ROOFS = ("thatch", "shingle", "board", "grey", "red", "slab", "turf")


def roofs():
    parts = {}
    for n in ROOFS:
        slope = of(n)
        q = Img(1, 1); q.a = np.concatenate([slope.a, slope.a], 0).transpose(1, 0, 2)[40:40 + DH, 6:6 + DW].copy()
        parts[n], parts[n + "_side"] = slope.im, q.im
        parts[n + "_snow"], parts[n + "_side_snow"] = snowed(slope, 4, False).im, snowed(q, 5, True).im
        parts[n + "_eave"] = eave(n, 6).im if n == "thatch" else ragged(n, 6).im
    e = np.array(parts["thatch_eave"])
    e[:3][e[:3, :, 3] > 0] = list(SNOW[3]) + [255]
    parts["thatch_eave_snow"] = Image.fromarray(e)
    for n in ROOFS[1:]:
        e = np.array(parts[n + "_eave"]); e[0:3, :, :3] = SNOW[3]; e[3, :, :3] = SNOW[0]
        parts[n + "_eave_snow"] = Image.fromarray(e)
    parts.update({"ridge": ridge(2).im, "ridge_up": ridge_up(2).im, "log_end": log_end().im, "crossed": crossed().im, "vent": vent().im, "gable": of("gable").im, "gable_daub": gable_daub().im, "gable_ochre": gable_daub("wall_ochre").im, "upwin": upper_window(False).im, "upwin_lit": upper_window(True).im,
                  "chimney": cell((1, 1), 20, 34, (351, 380, 526, 665)).im, "chimney_daub": cell((1, 2), 20, 36).im, "dormer": cell((1, 4), 17, 18, (1344, 506, 1457, 630)).im,
                  "dormer_thatch": cell((1, 3), 38, 29).im, "dormer_shingle": cell((1, 4), 34, 30).im, "dormer_board": cell((1, 4), 34, 30).im,
                  "ivy_0": cell((2, 0), 38, 42, None, True).im, "ivy_1": cell((2, 1), 26, 42).im, "ladder": cell((1, 5), 10, 44, whole=False).im})
    parts.update({"upper_" + look: upper(look).im for look in FACES if look != "raised"})
    for n, of_ in (("grey", "shingle"), ("red", "shingle"), ("slab", "shingle"), ("turf", "thatch")):
        parts["dormer_" + n] = parts["dormer_" + of_]
    for n in ROOFS: # snow lies on a dormer's two slopes: on what is near its upper edge
        d = parts["dormer_" + n].copy()
        q = d.load()
        for x in range(d.width):
            top = next((y for y in range(d.height) if q[x, y][3]), None)
            for y in range(top or 0, min((top if top is not None else d.height) + (6 if n == "thatch" else 5), d.height)):
                if q[x, y][3] and top < d.height - 5:
                    q[x, y] = tuple(int(c) for c in SNOW[3 if y - top < 3 else 1 if y - top < 5 else 0]) + (255,)
        parts["dormer_%s_snow" % n] = d
    parts.update({"post_" + look: post(look).im for look in FACES})
    W, x, y, row, where = 1024, 0, 0, 0, {}
    for n in sorted(parts, key=lambda n: (-parts[n].height, n)):
        im = parts[n]
        if x + im.width + 2 > W:
            x, y, row = 0, y + row + 2, 0
        where[n] = [x, y, im.width, im.height]
        x += im.width + 2; row = max(row, im.height)
    sheet = Image.new("RGBA", (W, y + row))
    for n, (px, py, _, _) in where.items():
        sheet.paste(parts[n], (px, py))
    sheet.save(os.path.join(HERE, "assets/art/home/roofs.png"))
    json.dump(where, open(os.path.join(HERE, "data/home/roofs.json"), "w"), indent=0, sort_keys=True)
    return sheet


if __name__ == "__main__":
    s = roofs(); print(s.size)
    p = house_parts()
    W = Image.new("RGBA", (640, 520), (86, 74, 50, 255))
    r = json.load(open(os.path.join(HERE, "data/home/roofs.json")))
    for i, n in enumerate(("thatch", "shingle", "board")):
        a, b, _, _ = r[n]; W.paste(s.crop((a, b, a + 200, b + 120)), (i * 212 + 4, 4))
        a, b, _, _ = r[n + "_snow"]; W.paste(s.crop((a, b, a + 100, b + 60)), (i * 212 + 4, 128))
        a, b, _, _ = r[n + "_side"]; W.paste(s.crop((a, b, a + 100, b + 60)), (i * 212 + 108, 128))
    for i, look in enumerate(("log", "stone", "daub")):
        x = 8 + i * 210
        for k, part in enumerate(("post", "f0", "window", "f2", "left", "right", "f1", "window", "f3", "one", "f0")):
            xx = x + (k - 1) * 16
            if part == "post": continue
            v = int(part[1]) if part[0] == "f" else k % 4
            W.alpha_composite(p["face_%s_%d" % (look, v)] if part not in ("left", "right", "one") else Image.new("RGBA", (16, H)), (xx, 200))
            if part == "window": W.alpha_composite(p["window_" + look], (xx + 8 - p["window_" + look].width // 2, 200))
            if part in ("left", "right", "one"):
                W.alpha_composite(p["leaf_" + {"left": "l", "right": "r", "one": "one"}[part]], (xx + {"left": 3, "right": 0, "one": 2}[part], 209))
                W.alpha_composite(p["door_%s_%s" % (look, part)], (xx, 200))
        W.alpha_composite(p["post_" + look], (x - 3, 200)); W.alpha_composite(p["post_" + look].transpose(0), (x + 160 - 8, 200))
    x = 4
    for n in ("ridge", "log_end", "crossed", "chimney", "chimney_daub", "dormer", "dormer_thatch", "dormer_shingle", "vent", "ivy_0", "ivy_1", "ladder", "thatch_eave", "shingle_eave"):
        a, b, w, h = r[n]; W.alpha_composite(s.crop((a, b, a + w, b + h)), (x, 256)); x += w + 6
    W.crop((0, 0, 640, 325)).resize((1920, 975), 0).save("/tmp/h.png")
