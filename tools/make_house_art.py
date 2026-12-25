"""The outside of the houses: walls of logs, stone and plaster (house_parts: into the house's sheet, make_home_art.py), and the roofs'
sheet (assets/art/home/roofs.png, data/home/roofs.json): thatch, shingles and boards as big swatches Roof (game/home/roof.gd) cuts its
slopes from, each also under snow, with ridges, eaves, chimney, dormer windows and ivy. All drawn here."""
import json, os, random
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
H = 44           # px a wall stands (Home.WALL)
SW, SH = 320, 208   # a swatch for a slope towards us
DW, DH = 112, 224   # one for the slopes either side of a gable: across = down the slope, down = along the ridge


def ramp(*cs):
    return np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in cs], np.uint8)


THATCH = ramp("291a0e", "48311a", "694a26", "866333", "a07a41", "b79255", "cbae72")
WOOD = ramp("140c09", "241712", "38251b", "4c3326", "5f4131", "73513d", "88644c")
GREY = ramp("151817", "242a27", "363d38", "4a524b", "5f675e", "757c71", "8c9286")
LOG = ramp("150d08", "2a1b11", "40291a", "583924", "6d4a30", "81593b", "9a6f4b")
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


# ---------------------------------------------------------------- roofs

def thatch(w, h, seed):
    """Tufts laid from the eaves up, each over the one below, in broad courses that sag a little."""
    rng = random.Random(seed)
    p = Img(w, h)
    p.a[..., :3] = THATCH[2]; p.a[..., 3] = 255
    course = 34
    wave = [rng.uniform(0, 6.28) for _ in range(3)]
    sag = lambda x: 3.0 * np.sin(x / 23 + wave[0]) + 2.0 * np.sin(x / 9.0 + wave[1])
    for y in range(h + 8, -14, -4):
        x = -rng.randrange(5)
        while x < w:
            tw, n = rng.choice((3, 3, 4, 5)), rng.randrange(9, 15)
            yy = y + rng.randrange(-2, 3)
            at = ((yy + n + sag(x)) % course) / course   # 0 just under a course's lip, 1 on its edge
            tone = 4.2 if at > 0.3 else 2.2 + at * 6
            if at > 0.93:
                tone -= 1.2
            tone += rng.choice((-1, -0.6, 0, 0, 0.4, 0.9))
            lean = rng.choice((-1, 0, 0, 0, 1))
            for j in range(n):
                k = j / n
                half = tw if k < 0.65 else max(1, tw - int((k - 0.65) / 0.35 * tw))
                for i in range(half):
                    s = tone + (0.7 if i == 0 else 0) - (1.3 if i == half - 1 and tw > 2 else 0) - (1.8 if j == n - 1 else 0) - (0.5 if k > 0.7 else 0)
                    c = pick(THATCH, round(s))
                    xx, yyy = x + i + (lean if k > 0.5 else 0), yy + j
                    if 0 <= xx < w and 0 <= yyy < h:
                        p.a[yyy, xx, :3] = c
            x += tw - rng.choice((0, 0, 1))
    return p


def shingles(w, h, seed):
    """Split shingles in courses, uneven, a few slipped or paler."""
    rng = random.Random(seed)
    p = Img(w, h)
    p.a[..., :3] = WOOD[1]; p.a[..., 3] = 255
    step = 13
    for row in range(h // step + 1, -2, -1):
        x = -rng.randrange(9)
        while x < w:
            sw = rng.randrange(7, 14)
            drop = rng.choice((0, 0, 0, 1, 1, 2, -1)) + (3 if rng.random() < 0.03 else 0)
            y0, y1 = row * step - 3, (row + 1) * step + drop
            tone = 3.4 + rng.choice((-0.9, -0.4, 0, 0, 0.4, 0.8))
            grain = [rng.choice((0, 0, 0, -1, 0.7)) for _ in range(sw)]
            for j in range(y0, y1):
                for i in range(sw - 1):
                    k = j - y0
                    s = tone + grain[i] + (0.9 if i == 0 else 0) - (2.2 if k < 5 else 0) + (0.8 if j == y1 - 3 else 0)
                    if j >= y1 - 1:
                        s = 0
                    elif rng.random() < 0.05:
                        s -= 1
                    if 0 <= x + i < w and 0 <= j < h:
                        p.a[j, x + i, :3] = pick(WOOD, round(s))
                if 0 <= x + sw - 1 < w and 0 <= j < h:
                    p.a[j, x + sw - 1, :3] = WOOD[0 if j > y0 + 3 else 1]
            x += sw
    moss(p, rng, w * h // 5200)
    return p


def boards(w, h, seed):
    """Long boards from ridge to eaves, nailed in rows, here and there a joint or a patch."""
    rng = random.Random(seed)
    p = Img(w, h)
    x = 0
    while x < w:
        bw = rng.randrange(7, 12)
        tone = 3.3 + rng.choice((-0.8, -0.4, 0, 0.3, 0.8))
        grain = [rng.choice((0, 0, -0.8, 0.5)) for _ in range(bw)]
        joint = rng.randrange(30, h) if rng.random() < 0.6 else -9
        for j in range(h):
            t = tone + (0.8 if j > joint > 0 else 0)
            if rng.random() < 0.03:
                k = rng.randrange(bw)
                grain[k] = rng.choice((0, 0, -0.9, 0.6))
            for i in range(bw):
                s = t + grain[i] + (1.0 if i == 0 else 0) - (1 if i == bw - 2 else 0)
                if i == bw - 1 or j == joint:
                    s = 0
                elif j == joint + 1:
                    s += 1
                if x + i < w:
                    p.a[j, x + i, :3] = pick(WOOD, round(s)); p.a[j, x + i, 3] = 255
            if j % 46 == 22 and x + bw // 2 < w:
                p.a[j, x + bw // 2, :3] = WOOD[0]
        x += bw
    for y in range(40, h, 46):  # battens
        for i in range(w):
            for j, s in ((0, 4.6), (1, 3.6), (2, 3), (3, 0)):
                if y + j < h and (i // 90 + y) % 5:
                    p.a[y + j, i, :3] = pick(WOOD, round(s - (1 if rng.random() < 0.15 else 0)))
    moss(p, rng, w * h // 9000)
    return p


def moss(p, rng, n):
    h, w = p.a.shape[:2]
    for _ in range(n):
        cx, cy, r = rng.randrange(w), rng.randrange(h), rng.randrange(3, 8)
        for _ in range(r * r):
            x, y = int(rng.gauss(cx, r * 0.7)), int(rng.gauss(cy, r * 0.45))
            if 0 <= x < w and 0 <= y < h:
                p.a[y, x, :3] = IVY[rng.choice((1, 1, 2, 2, 3))]


def snowed(p, seed, sides):
    """The same under snow: thick near the ridge, the rows still showing through."""
    a = p.a.copy()
    rng = np.random.default_rng(seed)
    h, w = a.shape[:2]
    luma = a[..., :3].astype(float).mean(axis=2)
    lo, hi = np.percentile(luma, (5, 95))
    k = np.clip((luma - lo) / (hi - lo), 0, 1)
    down = np.linspace(0, 1, w)[None, :] if sides else np.linspace(0, 1, h)[:, None]
    bare = (k < 0.16) | (rng.random((h, w)) < 0.02 + 0.10 * down)
    s = np.clip(np.round(1.4 + k * 2.6 - 0.8 * down), 0, 4).astype(int)
    a[..., :3] = np.where(bare[..., None], a[..., :3], SNOW[s])
    q = Img(1, 1); q.a = a
    return q


# ---------------------------------------------------------------- the roof's other parts

def eave(kind, seed):
    """The lower edge of a slope, 128 wide: what hangs over the wall. Drawn over the slope's last rows."""
    rng = random.Random(seed)
    p = Img(128, 10)
    if kind == "thatch":
        for x in range(0, 128):
            n = 5 + (x // 3 * 7 % 4) + rng.choice((0, 0, 1))
            for j in range(n):
                p.put(x, j, pick(THATCH, (4 if (x // 2) % 3 else 5) - (2 if j > n - 3 else 0) - (1 if x % 3 == 2 else 0)))
            p.put(x, n, THATCH[0])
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


def chimney():
    rng = random.Random(5)
    p = Img(20, 34)
    y = 5
    while y < 34:
        x = 2 - rng.randrange(4)
        n = rng.choice((5, 6, 6))
        while x < 18:
            w = rng.randrange(5, 9)
            t = rng.choice((3, 3, 4, 2))
            for j in range(n):
                for i in range(w):
                    if 2 <= x + i < 18 and y + j < 34:
                        s = t + (1 if j == 0 or i == 0 else 0) - (1 if x + i > 13 else 0)
                        p.put(x + i, y + j, GREY[0] if j == n - 1 or i == w - 1 else pick(GREY, s))
            x += w
        y += n
    p.rect(0, 1, 20, 5, GREY[0]); p.rect(1, 1, 18, 1, GREY[6]); p.rect(1, 2, 18, 3, GREY[4]); p.rect(5, 2, 10, 2, GREY[0])
    for y in range(5, 34):
        p.put(1, y, GREY[0]); p.put(18, y, GREY[0])
    for x in range(2, 18):  # where it meets the roof
        p.put(x, 33 - (x * 5 % 3 == 0), GREY[0])
    return p


def dormer_front():
    """The little window in a dormer, 18 x 14."""
    p = Img(18, 14)
    p.rect(0, 0, 18, 14, LOG[0]); p.rect(1, 1, 16, 13, LOG[3])
    for y in range(1, 13):
        p.rect(1, y, 16, 1, LOG[4 if y % 4 else 1])
    p.rect(4, 3, 10, 9, LOG[0]); p.rect(5, 4, 8, 7, AMBER[0])
    for i in range(8):
        for j in range(7):
            if (i % 4 != 0) and (j % 3 != 2):
                p.put(5 + i, 4 + j, AMBER[2 if j < 3 else 1])
    p.rect(3, 12, 12, 1, LOG[6])
    return p


def ivy(w, h, seed, top):
    """Leaves climbing from below (or hanging from the top)."""
    rng = random.Random(seed)
    p = Img(w, h)
    stems = [(rng.uniform(w * 0.25, w * 0.75), rng.uniform(-0.35, 0.35)) for _ in range(4)]
    pts = []
    for x, lean in stems:
        n = int(h * rng.uniform(0.6, 1.0))
        for k in range(n):
            x += lean + rng.uniform(-0.6, 0.6)
            pts.append((x, k if top else h - 1 - k, 1 - k / h))
    rng.shuffle(pts)
    for x, y, k in pts:
        for _ in range(3):
            cx, cy = int(x + rng.gauss(0, 1.5 + 5 * k)), int(y + rng.gauss(0, 2))
            s = rng.choice((1, 2, 2, 3))
            for dx, dy, t in ((0, 1, -1), (1, 1, -1), (0, 0, 0), (1, 0, 0), (0, -1, 1)):
                p.put(cx + dx, cy + dy, pick(IVY, s + t))
    return p


def gable_boards(seed):
    """The boarding of a gable, 224 x 96."""
    rng = random.Random(seed)
    p = Img(224, 96)
    x = 0
    while x < 224:
        w = rng.choice((5, 6, 6, 7))
        t = rng.choice((2.6, 3, 3, 3.5))
        for i in range(w):
            for y in range(96):
                s = 0 if i == w - 1 else t + (1 if i == 0 else 0) - (1 if rng.random() < 0.08 else 0)
                if x + i < 224:
                    p.put(x + i, y, pick(WOOD, round(s)))
        x += w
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

def wall_log():
    rng = random.Random(21)
    p = Img(64, H)
    y = 4
    n = 0
    while y < H:
        h = 8
        t = rng.choice((3.0, 3.4, 3.8))
        for x in range(64):
            for j in range(h):
                s = t + (1.6, 1.0, 0.4, 0, -0.3, -0.8, -1.6, -9)[j]
                if rng.random() < 0.06:
                    s -= 1
                p.put(x, y + j, pick(LOG, round(s)))
        for _ in range(3):  # cracks and knots
            cx, cj = rng.randrange(64), rng.randrange(2, 6)
            for i in range(rng.randrange(4, 12)):
                p.put((cx + i) % 64, y + cj, LOG[1])
        kx = rng.randrange(60)
        p.rect(kx, y + 3, 2, 2, LOG[1]); p.put(kx, y + 2, LOG[5])
        y += h
        n += 1
    beam(p, LOG)
    return p


def beam(p, r):
    for x in range(p.a.shape[1]):
        for j, s in enumerate((0, 5, 4, 2, 0)):
            p.put(x, j, r[s])


def wall_stone():
    rng = random.Random(33)
    p = Img(64, H)
    p.rect(0, 0, 64, H, GREY[0])
    y = 0
    while y < H:
        n = min(rng.choice((6, 7, 8)), H - y)
        off, x, widths = rng.randrange(12), 0, []
        while sum(widths) < 64:
            widths.append(rng.randrange(8, 15))
        widths[-1] -= sum(widths) - 64
        if widths[-1] < 5:
            widths[-2] += widths.pop()
        for w in widths:
            t = rng.choice((2.4, 3, 3, 3.5, 4))
            for j in range(n - 1):
                for i in range(w - 1):
                    if (i, j) in ((0, 0), (w - 2, 0), (0, n - 2), (w - 2, n - 2)) and rng.random() < 0.7:
                        continue
                    s = t + (1 if j == 0 else 0) + (0.6 if i == 0 else 0) - (1 if j == n - 2 or i == w - 2 else 0) - (1 if rng.random() < 0.08 else 0)
                    p.put((x + i + off) % 64, y + j, pick(GREY, round(s)))
            x += w
        y += n
    for x in range(64):  # moss at the foot, and in the joints
        for j in range(rng.choice((0, 1, 1, 2, 3))):
            p.put(x, H - 1 - j, IVY[rng.choice((1, 2, 2))])
    for _ in range(26):
        x, y = rng.randrange(64), rng.randrange(H)
        p.put(x, y, IVY[rng.choice((1, 2))])
    return p


def wall_daub():
    rng = random.Random(44)
    p = Img(64, H)
    for x in range(64):
        for y in range(H):
            s = 3.4 + 0.7 * np.sin(x * 2 * np.pi / 64 * 3 + y * 0.2) * np.sin(y * 0.33) - (1.2 if y < 9 else 0)
            p.put(x, y, pick(DAUB, round(s - (1 if rng.random() < 0.07 else 0))))
    for _ in range(4):  # cracks; the wattle shows
        x, y = rng.randrange(6, 56), rng.randrange(10, 26)
        for k in range(rng.randrange(4, 9)):
            p.put(x, y, DAUB[1]); x += rng.choice((-1, 0, 1)); y += 1
    for i in range(24):  # braces
        for w in range(4):
            c = LOG[(0, 4, 3, 0)[w]]
            p.put(4 + i + w, 29 - i, c)
            p.put(60 - i - w, 29 - i, c)
    for x0 in (0, 32):  # posts
        for y in range(H):
            for i, s in enumerate((0, 5, 4, 3, 0)):
                p.put((x0 - 2 + i) % 64, y, pick(LOG, s - (1 if 0 < i < 4 and rng.random() < 0.1 else 0)))
    for x in range(64):
        for j, s in enumerate((0, 5, 4, 0)):
            p.put(x, 31 + j, LOG[s])
    st = wall_stone()
    p.a[35:] = st.a[H - 9:]
    p.a[35, :, :3] = GREY[5]
    beam(p, LOG)
    return p


FACES = {"log": wall_log, "stone": wall_stone, "daub": wall_daub}


def top(look, v):
    """What one sees of a wall from above, inside: 16 x 16."""
    rng = random.Random(80 + v)
    p = Img(16, 16)
    r = GREY if look == "stone" else LOG
    for y in range(16):
        for x in range(16):
            p.put(x, y, r[2 if rng.random() < 0.85 else 1])
    if look == "stone":
        for _ in range(3):
            x, y, w = rng.randrange(1, 9), rng.randrange(2, 12), rng.randrange(4, 7)
            p.rect(x, y, w, 3, r[3]); p.rect(x, y + 3, w, 1, r[0])
    else:
        for _ in range(3):
            x, y = rng.randrange(9), rng.randrange(2, 14)
            p.rect(x, y, rng.randrange(3, 7), 1, r[3])
    return p


def window(look):
    p = Img(16, H)
    if look == "stone":  # a narrow arch in dressed stone
        p.rect(3, 14, 10, 15, GREY[5]); p.rect(4, 12, 8, 2, GREY[5]); p.rect(5, 11, 6, 1, GREY[6])
        p.rect(5, 15, 6, 13, GREY[0]); p.rect(6, 13, 4, 2, GREY[0])
        x0, y0, w, h = 6, 15, 4, 12
        p.rect(3, 29, 10, 2, GREY[6]); p.rect(3, 31, 10, 1, GREY[0])
    else:
        p.rect(2, 11, 12, 16, LOG[0]); p.rect(3, 12, 10, 14, LOG[5]); p.rect(4, 13, 8, 12, LOG[0])
        x0, y0, w, h = 4, 13, 8, 12
        p.rect(1, 27, 14, 2, LOG[6]); p.rect(1, 29, 14, 1, LOG[0])
        for y in range(11, 27):  # shutters, folded back
            p.put(0, y, LOG[4]); p.put(1, y, LOG[2]); p.put(14, y, LOG[4]); p.put(15, y, LOG[2])
    for y in range(h):
        for x in range(w):
            if (x + y) % 4 and (x - y) % 4:
                p.put(x0 + x, y0 + y, AMBER[2 if y < h * 0.35 else 1])
            else:
                p.put(x0 + x, y0 + y, AMBER[0])
    return p


def door(look, kind, face):
    """The frame round a doorway, 16 x H: one, or left and right of a wide one. The way through is cut out."""
    p = Img(16, H)
    p.a[:] = face.a[:, 16:32] if look != "daub" else face.a[:, 8:24]
    if look == "daub":
        p.a[4:, :, :3] = DAUB[3]
    wide = 32 if kind != "one" else 16
    shift = 16 if kind == "right" else 0
    c, r = wide / 2, wide / 2 - (4 if kind != "one" else 2)
    rise = 8 if kind != "one" else 5
    for y in range(4, H):
        for x in range(16):
            xx = x + shift + 0.5 - c
            if look == "stone":
                t = 9 + rise * (1 - max(0.0, 1 - (xx / r) ** 2) ** 0.5) if abs(xx) < r else 99
                outer = 5 + (rise + 1) * (1 - max(0.0, 1 - (xx / (r + 4)) ** 2) ** 0.5) if abs(xx) < r + 4 else 99
                if y >= t:
                    p.clear(x, y)
                elif y >= outer:
                    k = int(np.arctan2(H * 0.55 - y, xx) * 5) if y < 18 else y // 6
                    p.put(x, y, GREY[(5, 4)[k % 2]] if (y % 6 or y < 18) else GREY[1])
                    if y >= t - 1 or abs(abs(xx) - r) < 1:
                        p.put(x, y, GREY[1])
            elif abs(xx) < r and y >= 9:
                p.clear(x, y)
            elif abs(xx) < r + 3 and y >= 5:
                edge = abs(xx) >= r + 2 or y == 5
                p.put(x, y, LOG[0] if edge or y == 8 and abs(xx) < r else LOG[5 if xx < 0 or y < 9 else 3])
    return p


def leaf(w, flip):
    """A door's leaf, H - 9 tall: planks with iron straps."""
    rng = random.Random(7)
    n = H - 9
    p = Img(w, n)
    for x in range(w):
        for y in range(n):
            s = (5, 4, 4, 0)[x % 4] - (1 if rng.random() < 0.12 else 0) - (1 if y > n - 5 else 0)
            p.put(x, y, pick(LOG, s - 0.4))
    for y in (6, 26):
        for x in range(w):
            p.put(x, y, GREY[4]); p.put(x, y + 1, GREY[1])
    rx = 1 if flip else w - 4
    p.rect(rx, 16, 2, 4, GREY[5]); p.put(rx, 18, GREY[0])
    return p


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
    if look == "log":
        e = log_end(4)
        for k, y in enumerate(range(3, H - 6, 8)):
            for j in range(9):
                for i in range(9):
                    if e.a[j, i, 3]:
                        p.put(1 + i, y + j, e.a[j, i, :3])
    elif look == "stone":
        for k, y in enumerate(range(0, H, 9)):
            w = 11 if k % 2 == 0 else 8
            p.rect(0, y, w, 9, GREY[0]); p.rect(1, y, w - 2, 8, GREY[4]); p.rect(1, y, w - 2, 1, GREY[6]); p.rect(1, y + 7, w - 2, 1, GREY[3])
    else:
        p.rect(1, 0, 7, H, LOG[0]); p.rect(2, 0, 2, H, LOG[5]); p.rect(4, 0, 2, H, LOG[4]); p.rect(6, 0, 1, H, LOG[2])
    return p


def house_parts():
    out = {}
    for look, make in FACES.items():
        f = make()
        for v in range(4):
            out["face_%s_%d" % (look, v)] = f.im.crop((v * 16, 0, v * 16 + 16, H))
            out["top_%s_%d" % (look, v)] = top(look, v).im
        out["window_" + look] = window(look).im
        for k in ("one", "left", "right"):
            out["door_%s_%s" % (look, k)] = door(look, k, f).im
        out["post_" + look] = post(look).im
        out["edge_h_" + look], out["edge_v_" + look] = edges(GREY if look == "stone" else LOG)
    out["leaf_one"], out["leaf_l"], out["leaf_r"] = leaf(12, False).im, leaf(13, False).im, leaf(13, True).im
    out["leaf_open_l"], out["leaf_open_r"] = leaf_open(False).im, leaf_open(True).im
    return out


def edges(r):
    a, b = Img(16, 3), Img(3, 16)
    for i in range(16):
        for j, s in enumerate((0, 6, 4)):
            a.put(i, j, r[s]); b.put(j, i, r[s])
    return a.im, b.im


def roofs():
    parts = {}
    for n, make in (("thatch", thatch), ("shingle", shingles), ("board", boards)):
        slope = make(SW, SH, 3)
        side = make(DH, DW, 9)
        q = Img(1, 1); q.a = side.a.transpose(1, 0, 2).copy()
        parts[n], parts[n + "_side"] = slope.im, q.im
        parts[n + "_snow"], parts[n + "_side_snow"] = snowed(slope, 4, False).im, snowed(q, 5, True).im
        parts[n + "_eave"] = eave(n, 6).im
    e = np.array(parts["thatch_eave"])
    e[:3][e[:3, :, 3] > 0] = list(SNOW[3]) + [255]
    parts["thatch_eave_snow"] = Image.fromarray(e)
    for n in ("shingle", "board"):
        e = np.array(parts[n + "_eave"]); e[0:3, :, :3] = SNOW[3]; e[3, :, :3] = SNOW[0]
        parts[n + "_eave_snow"] = Image.fromarray(e)
    parts.update({"ridge": ridge(2).im, "ridge_up": ridge_up(2).im, "log_end": log_end().im, "crossed": crossed().im, "chimney": chimney().im, "dormer": dormer_front().im,
                  "gable": gable_boards(4).im, "vent": vent().im, "ivy_0": ivy(34, 58, 1, False).im, "ivy_1": ivy(26, 40, 2, False).im, "ivy_2": ivy(40, 30, 5, True).im})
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
            if part == "window": W.alpha_composite(p["window_" + look], (xx, 200))
            if part in ("left", "right", "one"):
                W.alpha_composite(p["leaf_" + {"left": "l", "right": "r", "one": "one"}[part]], (xx + {"left": 3, "right": 0, "one": 2}[part], 209))
                W.alpha_composite(p["door_%s_%s" % (look, part)], (xx, 200))
        W.alpha_composite(p["post_" + look], (x - 3, 200)); W.alpha_composite(p["post_" + look].transpose(0), (x + 160 - 8, 200))
    x = 4
    for n in ("ridge", "ridge_up", "log_end", "crossed", "chimney", "dormer", "vent", "ivy_0", "ivy_1", "ivy_2", "thatch_eave", "shingle_eave"):
        a, b, w, h = r[n]; W.alpha_composite(s.crop((a, b, a + w, b + h)), (x, 256)); x += w + 6
    W.crop((0, 0, 640, 325)).resize((1920, 975), 0).save("/tmp/h.png")
