"""The riding horse's sheets, from the PixelLab pictures in assets/art/mounts/horse/source/ (SOURCE.md).

PixelLab gave the eight standing views and the gallop of the side and both diagonal views; this
script cuts them out and makes the rest from the standing views: the idle (breath, tail), the walk
(four-beat, each leg swung from the hip and bent when it lifts) and the gallop toward and away
from us. Western views are the eastern ones mirrored by the game.

Output: assets/art/mounts/horse/<clip>.png (rows: s, se, e, ne, n; columns: frames), <clip>_front.png (what
is drawn over the rider: head and neck), and data/mounts/horse_sheet.json (the saddle in every frame, from the
hooves' middle).
"""
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / "assets/art/mounts/horse"
BG = np.array([31, 37, 44])
CELL = 80
FOOT = (40, 62)  # the middle of its hooves in every cell
VIEWS = ["s", "se", "e", "ne", "n"]

# Per view, in the 64 px standing picture: its cell in the sheet, mirrored or not, the ground under its
# middle, the saddle, the way it walks on screen, and its legs: (hind?, near?, x0, x1, hip row, hoof row, the walk's beat).
# A leg with a `copy` borrows another leg's picture (hidden behind it), moved and darkened.
VIEW = {
    "s": dict(at=1, flip=False, ground=(33, 56), seat=(30, 29), go=(0.0, 1.0), legs=[
        dict(x=(25, 28), y=(44, 53), beat=0.0), dict(x=(33, 35), y=(44, 52), beat=0.5),
        dict(x=(28, 33), y=(45, 60), beat=0.25), dict(x=(35, 40), y=(45, 60), beat=0.75)]),
    "se": dict(at=2, flip=False, ground=(31, 54), seat=(28, 28), go=(0.8, 0.45), legs=[
        dict(x=(23, 28), y=(44, 53), beat=0.5), dict(x=(40, 45), y=(44, 57), beat=0.75),
        dict(x=(18, 23), y=(46, 56), beat=0.0), dict(x=(34, 39), y=(44, 60), beat=0.25)]),
    "e": dict(at=7, flip=True, ground=(31, 54), seat=(31, 29), go=(1.0, 0.0), legs=[
        dict(copy=2, shift=(4, -3), beat=0.5), dict(copy=3, shift=(3, -2), beat=0.75),
        dict(x=(19, 25), y=(47, 57), beat=0.0), dict(x=(37, 42), y=(44, 57), beat=0.25)]),
    "ne": dict(at=3, flip=False, ground=(32, 53), seat=(33, 28), go=(0.8, -0.45), legs=[
        dict(x=(36, 39), y=(43, 51), beat=0.75), dict(copy=2, shift=(-2, -3), beat=0.5),
        dict(x=(20, 28), y=(49, 58), beat=0.0), dict(x=(39, 45), y=(44, 55), beat=0.25)]),
    "n": dict(at=5, flip=False, ground=(33, 54), seat=(31, 28), go=(0.0, -1.0), legs=[
        dict(x=(24, 28), y=(43, 50), beat=0.25),
        dict(copy=3, shift=(8, -1), beat=0.5), dict(copy=0, shift=(11, 0), beat=0.75),
        dict(x=(28, 33), y=(48, 59), beat=0.0)]),
}
# What stands in front of the rider: pixels past this line (x at the seat's height, slope) and above `below`.
FRONT = {"s": (32, 0.0, 48), "se": (35, -0.5, 46), "e": (38, -0.5, 46), "ne": (99, 0.0, 0), "n": (99, 0.0, 0)}
TAIL = {"se": (13, 18), "e": (12, 18), "ne": (12, 19)}
CUTS = {"e": ("gallop_west.png", 72, 3, True), "se": ("gallop_south_east.png", 80, 3, False),
        "ne": ("gallop_north_east.png", 76, 3, False)}


def key(a: np.ndarray) -> np.ndarray:
    a = a.copy()
    a[(np.abs(a[..., :3].astype(int) - BG).sum(-1) <= 3)] = 0
    return a


def standing() -> dict:
    sheet = np.asarray(Image.open(ART / "source/rotations.png").convert("RGBA"))[18:]
    out = {}
    for v, d in VIEW.items():
        i = d["at"]
        c = key(sheet[i // 4 * 64:i // 4 * 64 + 64, i % 4 * 64:i % 4 * 64 + 64])
        out[v] = c[:, ::-1] if d["flip"] else c
    return out


def gallops() -> dict:
    out = {}
    for v, (name, size, cols, flip) in CUTS.items():
        a = np.asarray(Image.open(ART / "source" / name).convert("RGBA"))
        frames = []
        for i in range(8):
            y = i // cols * (size * 2 + 18) + 18
            x = i % cols * size * 2
            f = key(a[y:y + size * 2, x:x + size * 2][::2, ::2])
            f = f[:, ::-1] if flip else f
            m = (size - 64) // 2
            frames.append((f, m))
        out[v] = frames
    return out


def blit(dst: np.ndarray, src: np.ndarray, x: int, y: int, under: bool = False) -> None:
    for j in range(src.shape[0]):
        for i in range(src.shape[1]):
            if src[j, i, 3] and 0 <= y + j < dst.shape[0] and 0 <= x + i < dst.shape[1]:
                if not under or dst[y + j, x + i, 3] == 0:
                    dst[y + j, x + i] = src[j, i]


def darker(a: np.ndarray, k: float = 0.62) -> np.ndarray:
    a = a.copy()
    a[..., :3] = (a[..., :3] * k).astype(np.uint8)
    return a


def leg_picture(pic: np.ndarray, d: dict, i: int) -> tuple:
    leg = d["legs"][i]
    if "copy" in leg:
        src, x, y = leg_picture(pic, d, leg["copy"])
        return darker(src), x + leg["shift"][0], y + leg["shift"][1]
    (x0, x1), (y0, y1) = leg["x"], leg["y"]
    return pic[y0 - 3:y1, x0:x1].copy(), x0, y0 - 3


def bend(src: np.ndarray, dx: float, dy: float, lift: float, fold: float) -> tuple:
    """The leg with its hoof moved by (dx, dy), lifted, the knee pushed forward by `fold`."""
    h, w = src.shape[:2]
    pad = 9
    tall = max(4, int(round(h + dy - lift)))
    out = np.zeros((tall, w + pad * 2, 4), np.uint8)
    hoof = 3  # the hoof keeps its height
    for y in range(tall):
        if y >= tall - hoof:
            sy = h - (tall - y)
        else:
            sy = int(y * (h - hoof) / max(1, tall - hoof))
        t = min(1.0, max(0.0, (y - 2) / max(1, tall - 1 - 2)))
        off = int(round(dx * t + fold * math.sin(math.pi * t)))
        row = src[sy]
        for x in range(w):
            if row[x, 3]:
                out[y, x + pad + off] = row[x]
    return out, pad


def pose(view: str, pic: np.ndarray, phase: float, gait: str) -> tuple:
    d = VIEW[view]
    gx, gy = d["go"]
    body = pic.copy()
    for leg in d["legs"]:
        if "copy" not in leg:
            body[leg["y"][0]:leg["y"][1], leg["x"][0]:leg["x"][1]] = 0
    wipe = {"e": [(42, 46, 44, 57), (25, 28, 44, 54), (18, 19, 50, 57)], "se": [(39, 40, 45, 60), (18, 28, 46, 56)],
            "s": [(24, 40, 46, 60), (24, 25, 49, 53)], "ne": [(19, 28, 49, 58), (36, 46, 44, 55)],
            "n": [(24, 33, 49, 60), (33, 35, 53, 58), (39, 43, 53, 58), (24, 25, 45, 50)]}[view]
    for x0, x1, y0, y1 in wipe:
        body[y0:y1, x0:x1] = 0
    gallop = gait == "gallop"
    if gallop:
        beats = [0.0, 0.1, 0.5, 0.62]
        order = {"s": [0, 1, 2, 3], "n": [2, 1, 3, 0]}[view]
        swing, lift_most = 4.5, 7.0
        bob = int(round(1.6 * math.sin(math.tau * (phase + 0.1))))
    else:
        swing, lift_most = 3.6, 3.0
        bob = int(round(0.5 + 0.5 * math.cos(math.tau * phase * 2)))
    out = np.zeros((64 + 16, 64 + 16, 4), np.uint8)
    o = 8
    pieces = []
    for i, leg in enumerate(d["legs"]):
        beat = beats[order[i]] if gallop else leg["beat"]
        p = (phase + beat) % 1.0
        stance = 0.45 if gallop else 0.62
        if p < stance:
            s, lift, fold = 1.0 - 2.0 * p / stance, 0.0, 0.0
        else:
            q = (p - stance) / (1.0 - stance)
            s = -math.cos(math.pi * q)
            lift = lift_most * math.sin(math.pi * q)
            fold = (1.6 if gx else 0.0) * math.sin(math.pi * q)
        src, x, y = leg_picture(pic, d, i)
        top = bob
        far = 0.55 if gy else 1.0
        art, pad = bend(src, s * swing * gx, s * swing * gy * far - top, lift, fold * (1 if gx >= 0 else -1))
        pieces.append((art, x - pad + o, y + o + top, "copy" in leg))
    for art, x, y, _far in pieces[:2] if view != "n" else pieces[:3]:
        blit(out, art, x, y)
    rest = pieces[2:] if view != "n" else pieces[3:]
    moved = np.zeros_like(out)
    # the neck nods against the body, the tail swings after it
    nod = int(round(0.6 * math.sin(math.tau * (phase * (1 if gallop else 2) + 0.2))))
    if view in ("e", "se", "ne"):
        x0 = {"e": 40, "se": 38, "ne": 39}[view]
        for x in range(64):
            k = 0 if x < x0 else nod
            for y in range(64):
                if body[y, x, 3]:
                    yy = y + o + bob + (k if y < 40 else 0)
                    moved[yy, x + o] = body[y, x]
        fill_gaps(moved)
        sway(moved, TAIL[view], o, bob, phase)
    elif view == "s":
        blit(moved, body, o, o + bob)
        head = moved.copy()
        y0, y1, x0, x1 = 19 + o + bob, 39 + o + bob, 32 + o, 43 + o
        cut = head[y0:y1, x0:x1].copy()
        blit(moved, cut, x0, y0 + max(0, nod) * (2 if gallop else 1))
        if nod > 0:
            moved[y0:y0 + nod * (2 if gallop else 1), x0:x1] = 0
    else:
        blit(moved, body, o, o + bob)
    blit(out, moved, 0, 0)
    for art, x, y, _far in rest:
        # near legs go over the belly but their own hip rows sit under the outline
        blit(out, art, x, y)
    if view == "n":  # the tail hangs over its hind legs
        t = body[33:58, 33:41].copy()
        gray = (t[..., :3].max(-1).astype(int) - t[..., :3].min(-1)) < 10
        t[~gray] = 0
        blit(out, t, 33 + o + int(round(0.8 * math.sin(math.tau * phase))), 33 + o + bob)
    return out, bob


def fill_gaps(a: np.ndarray) -> None:
    for y in range(1, a.shape[0] - 1):
        for x in range(a.shape[1]):
            if a[y, x, 3] == 0 and a[y - 1, x, 3] and a[y + 1, x, 3]:
                a[y, x] = a[y - 1, x]


def sway(a: np.ndarray, cols: tuple, o: int, bob: int, phase: float) -> None:
    x0, x1 = cols[0] + o, cols[1] + o
    top = 33 + o + bob
    for y in range(top, 52 + o + bob):
        t = (y - top) / 18.0
        off = int(round(-1.6 * t * (0.5 + 0.5 * math.sin(math.tau * (phase - t * 0.2)))))
        if off:
            row = a[y, x0 - 4:x1].copy()
            a[y, x0 - 4:x1] = 0
            for i in range(row.shape[0]):
                if row[i, 3] and 0 <= x0 - 4 + i + off:
                    a[y, x0 - 4 + i + off] = row[i]
            for x in range(x1 + off, x1):  # no slit between tail and rump
                if a[y, x, 3] == 0 and a[y, x1 + off - 1, 3]:
                    a[y, x] = a[y, x1 + off - 1]


# Toward us and away from us PixelLab's views stand a little turned, so the rider sat beside the middle. These two are
# drawn here instead, dead straight: the left half, its last column the middle one, mirrored.
INK = {"K": (0, 0, 0), "D": (55, 19, 8), "d": (70, 27, 12), "m": (108, 45, 21), "b": (170, 84, 36), "c": (199, 105, 40),
       "o": (211, 119, 48), "g": (28, 29, 30), "h": (40, 41, 41), "i": (57, 58, 58), "j": (78, 80, 80), "s": (102, 102, 101),
       "w": (237, 236, 225), "v": (153, 147, 133), "y": (188, 129, 44)}
FACE = """

...KK.....
...KcK....
...KcmK...
...KbmKKKK
....KKihii
....Kbihji
....Kbbihj
....Kbcbiw
...KKKbcow
...KKKbcow
....Kbbcow
....Kmbcow
....Kmbbcw
.....Kmbbw
.....Kyyyy
.....KKvww
.....KKgvw
.....KKvvv
......KKvv
.......KKK
"""
CHEST = """

.....KKKKK
...KKmmddd
..KmbmdDDD
.KmbbbmDDD
.KhbbbbmDD
.KhbcbbmDD
.KhbccbbDD
.KibbcbbDD
.KKmbbbmDD
..KmDbbbbm
..KmbDDmbb
..KmbbbDDy
...KbbcbmD
...KbccbmD
...KKbcbKK
"""
RUMP = """

...KK.....
...KcK....
...KcmKKKK
...KbmihhK
....KKhgih
.....Kghhj
.....Kgihj
.....Kghhi
....KKgihj
...KmbghhK
..KmbbbgKK
..KmDDDDDD
.KhmDddddd
.KhbmmmdDD
.KjcbbbmmD
.KhhhbbbbD
.KmbhhhhhD
KmbbccccmD
KmbccooocK
KbbcoyooKh
KbbcooocKi
KbbcoooKhj
KmbccooKhs
KmbbcccKhs
KmbbcccKhj
KmmbbccKhs
.KmbbbcKhs
.KmmbbbKhj
.KKmmbKKhj
"""
LEG = {  # upper leg, shin, hoof: near ones light, those behind them dark
    "fore": "KbccK KbccK KbcbK KbcbK KbbmK KmbmK KmbmK .KmdK .KdDK .KdDK .KdDK .KdDK .KddK KdddK KjsjK KijiK KKKKK",
    "back": "KDddK KDddK KDdDK KDdDK .KdDK .KDDK .KDDK KDDDK KghgK KKKKK",
    "hind": "KmbbcbK KmbbcbK KmmbbmK .KmbbmK .KmbmK. ..KmdK. ..KmdK. ..KdDK. ..KdDK. ..KddK. .KdddK. .KjsjK. .KijiK. .KKKKK.",
}
TAIL_ROWS = ".Khjs .Khjs Kihjs Kihij Kghij Kghhi .Kghi .Kgih ..Kgh ...KK".split()


def half(text: str) -> np.ndarray:
    """The whole picture of a left half (its last column stands in the middle)."""
    rows = text.split()
    a = np.zeros((len(rows), len(rows[0]) * 2 - 1, 4), np.uint8)
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c != ".":
                a[y, x] = a[y, a.shape[1] - 1 - x] = (*INK[c], 255)
    return a


def side(text: str, right: bool) -> np.ndarray:
    rows = text.split()
    a = np.zeros((len(rows), len(rows[0]), 4), np.uint8)
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c != ".":
                a[y, x] = (*INK[c], 255)
    return a[:, ::-1] if right else a


def straight(view: str, clip: str, i: int) -> tuple:
    """A frame of the front or back view: the cell, what stands before the rider, and the saddle from the hooves' middle."""
    phase = i / 8.0
    mid, base = FOOT[0] - 1, FOOT[1] + 3  # the middle column, the row the near hooves stand on
    out = np.zeros((CELL, CELL, 4), np.uint8)
    over = out.copy()
    gallop = clip == "gallop"
    bob = 0
    nod = 0
    if clip == "walk":
        bob = [0, 1, 1, 0, 0, 1, 1, 0][i]
        nod = [0, 0, 1, 1, 0, 0, 1, 1][i]
    elif gallop:
        bob = [0, -2, -3, -2, 0, 1, 1, 1][i]
        nod = [0, 0, 1, 2, 2, 1, 0, 0][i]
    else:
        nod = 1 if i in (3, 4, 5, 6) else 0

    def leg(kind: str, right: bool, inner: int, top: int, beat: float, most: float, reach: float) -> None:
        """inner: columns between the middle and the leg. It lifts toward its belly and comes down again."""
        art = side(LEG[kind], right)
        p = (phase + beat) % 1.0
        up, dy = 0.0, 0.0
        if clip != "idle":
            stance = 0.45 if gallop else 0.6
            if p < stance:
                dy = reach * (1.0 - 2.0 * p / stance) * (1 if view == "s" else -1)
            else:
                q = (p - stance) / (1.0 - stance)
                up = most * math.sin(math.pi * q)
                dy = -reach * math.cos(math.pi * q) * (1 if view == "s" else -1)
        bent, pad = bend(art, 0.0, dy - bob, up, 0.0)
        x = mid + inner if right else mid - inner - art.shape[1] + 1
        blit(out, bent, x - pad, top + bob)

    if view == "s":
        top = base - 34  # the ears
        chest = base - 30
        for right in (False, True):
            leg("back", right, 1, base - 13, (0.5 if right else 0.0) if not gallop else (0.55 if right else 0.5), 3.0 if not gallop else 5.0, 1.0)
        for right in (False, True):
            leg("fore", right, 3, base - 16, (0.75 if right else 0.25) if not gallop else (0.12 if right else 0.0), 3.4 if not gallop else 8.0, 1.6)
        body = darker(half(CHEST), 0.74)  # in the shade of its head
        blit(out, body, mid - 9, chest + bob)
        face = half(FACE)
        blit(over, face, mid - 9, top + bob + nod)
        blit(out, over, 0, 0)
        seat = (0, chest + bob - FOOT[1])
    else:
        top = base - 42
        for right in (False, True):
            leg("back", right, 2, base - 14, (0.75 if right else 0.25) if not gallop else (0.12 if right else 0.0), 3.0 if not gallop else 5.0, 1.0)
        for right in (False, True):
            leg("hind", right, 2, base - 14, (0.5 if right else 0.0) if not gallop else (0.6 if right else 0.5), 3.2 if not gallop else 7.0, 1.6)
        body = half(RUMP)
        blit(out, body[:11], mid - 9, top + bob + nod)
        blit(out, body[11:], mid - 9, top + 11 + bob)
        for k, row in enumerate(TAIL_ROWS):  # it hangs over the legs and swings after them
            t = k / (len(TAIL_ROWS) - 1)
            swing = {"idle": 1.2, "walk": 1.4, "gallop": 2.2}[clip]
            off = int(round(swing * t * math.sin(math.tau * (phase - t * 0.25))))
            y = top + 29 + bob + k - (int(round(2 * t)) if gallop else 0)
            for x, c in enumerate(row):
                if c != ".":
                    out[y, mid - 4 + x + off] = out[y, mid + 4 - x + off] = (*INK[c], 255)
        seat = (0, top + 13 + bob - FOOT[1])
    return out, over, seat


def idle(view: str, pic: np.ndarray, i: int) -> tuple:
    """Eight frames: it breathes, and its tail swishes."""
    out = np.zeros((80, 80, 4), np.uint8)
    down = 1 if i in (3, 4, 5, 6) else 0
    split = 44
    blit(out, pic[split:], 8, 8 + split)
    blit(out, pic[:split], 8, 8 + down)
    if view in TAIL:
        sway(out, TAIL[view], 8, 0, i / 8.0)
    return out, down


def place(view: str, pic: np.ndarray, margin: int) -> np.ndarray:
    gx, gy = VIEW[view]["ground"]
    out = np.zeros((CELL, CELL, 4), np.uint8)
    blit(out, pic, FOOT[0] - gx - margin, FOOT[1] - gy - margin)
    return out


def find_seat(still: np.ndarray, frame: np.ndarray, seat: tuple, margin: int) -> tuple:
    """Where the saddle went in a drawn frame: the patch round it, looked for nearby."""
    x, y = seat
    patch = still[y - 3:y + 9, x - 7:x + 7].astype(int)
    best, at = 1e18, (0, 0)
    for dy in range(-10, 11):
        for dx in range(-9, 10):
            yy, xx = y + margin + dy, x + margin + dx
            if yy - 3 < 0 or xx - 7 < 0:
                continue
            f = frame[yy - 3:yy + 9, xx - 7:xx + 7].astype(int)
            if f.shape != patch.shape:
                continue
            e = np.abs(f - patch).sum() + 60 * (abs(dx) + abs(dy))
            if e < best:
                best, at = e, (dx, dy)
    return at


RIM, DARK, WOOD, LIGHT, PALE = (28, 17, 11), (42, 27, 18), (76, 49, 32), (110, 74, 48), (143, 101, 66)
STRAW = [(92, 74, 38), (128, 104, 54), (160, 134, 72), (188, 162, 94)]


def stable() -> None:
    """The lean-to in the town: a plank wall under a thatched roof, straw on the ground, a rack of hay, a trough."""
    rng = np.random.default_rng(5)
    w, h = 96, 62
    a = np.zeros((h, w, 4), np.uint8)

    def box(x0, y0, x1, y1, c):
        a[max(y0, 0):y1, max(x0, 0):x1] = (*c, 255)

    # the wall: upright planks in shade
    box(3, 26, w - 3, h, RIM)
    for x in range(4, w - 4, 6):
        c = [DARK, (50, 32, 21), (46, 29, 19)][rng.integers(3)]
        box(x, 26, x + 5, h - 1, c)
        for _ in range(3):
            y = int(rng.integers(34, h - 4))
            box(x + int(rng.integers(0, 4)), y, x + int(rng.integers(0, 4)) + 1, y + 3, WOOD)
    box(4, 44, w - 4, 47, WOOD)
    box(4, 47, w - 4, 48, RIM)
    # the hay rack on it
    box(12, 36, 40, 52, RIM)
    for x in range(13, 39):
        top = 35 - int(rng.integers(0, 4))
        for y in range(top, 51):
            a[y, x] = (*STRAW[int(np.clip(rng.normal(2.1 - (y - top) * 0.09, 0.7), 0, 3))], 255)
    for x in range(13, 40, 5):
        box(x, 36, x + 1, 51, WOOD)
    box(12, 36, 40, 37, LIGHT)
    box(12, 51, 40, 52, WOOD)
    # a halter and a horseshoe hung up
    for x, y in [(56, 37), (55, 38), (55, 39), (55, 40), (56, 41), (59, 37), (60, 38), (60, 39), (60, 40), (59, 41)]:
        a[y, x] = (138, 132, 120, 255)
    for y in range(36, 43):
        a[y, 72] = a[y, 76] = (*LIGHT, 255)
    a[43, 73:76] = (*LIGHT, 255)
    a[36, 73:76] = (138, 132, 120, 255)
    # posts
    for x in (3, 46, w - 8):
        box(x, 22, x + 5, h, RIM)
        box(x + 1, 22, x + 4, h - 1, WOOD)
        box(x + 1, 22, x + 2, h - 1, LIGHT)
    # the thatch: rows of straw, darker toward the eave, a ragged lower edge
    for x in range(w):
        low = 27 + int(rng.integers(0, 3))
        for y in range(2, low):
            row = (y - 2) % 7
            v = 2.4 - row * 0.28 - (y / 27.0) * 0.5 + rng.normal(0, 0.45)
            a[y, x] = (*STRAW[int(np.clip(round(v), 0, 3))], 255)
        a[low, x] = (*RIM, 255)
        a[1, x] = (*RIM, 255)
        if y > 6:
            a[2, x] = (*STRAW[3], 255)
    for y in range(1, 28):
        a[y, 0] = a[y, w - 1] = (*RIM, 255)
    box(0, 0, w, 1, RIM)
    for x in range(6, w, 14):  # the ridge's pegs
        box(x, 2, x + 6, 4, LIGHT)
    shade = a[29:36, 4:w - 4, :3].astype(int) * 7 // 10  # under the eave
    a[29:36, 4:w - 4, :3] = np.where(a[29:36, 4:w - 4, 3:] > 0, shade, a[29:36, 4:w - 4, :3])
    Image.fromarray(a).save(ART.parent / "stable.png")

    # the straw it stands on (flat)
    f = np.zeros((40, 104, 4), np.uint8)
    for _ in range(620):
        x, y = rng.normal(52, 25), rng.normal(18, 8)
        c = STRAW[int(rng.integers(0, 4))]
        dx, dy = [(1, 0), (1, 1), (1, -1), (0, 1)][int(rng.integers(4))]
        for k in range(int(rng.integers(2, 5))):
            xx, yy = int(x + dx * k), int(y + dy * k)
            if 0 <= xx < 104 and 0 <= yy < 40 and ((xx - 52) / 52) ** 2 + ((yy - 19) / 19) ** 2 < 1:
                f[yy, xx] = (*c, 255)
    Image.fromarray(f).save(ART.parent / "straw.png")

    # the water trough: a hollowed log
    t = np.zeros((15, 30, 4), np.uint8)
    t[2:14, 1:29] = (*RIM, 255)
    t[1:3, 2:28] = (*RIM, 255)
    t[2:6, 3:27] = (52, 84, 98, 255)
    t[3, 5:14] = t[4, 15:23] = (92, 132, 142, 255)
    t[6:7, 2:28] = (*PALE, 255)
    t[7:12, 2:28] = (*WOOD, 255)
    t[8, 4:17] = t[10, 12:25] = (*LIGHT, 255)
    t[12:13, 2:28] = (*DARK, 255)
    t[13:15, 4:7] = t[13:15, 23:26] = (*RIM, 255)
    Image.fromarray(t).save(ART.parent / "trough.png")


def hoofprints() -> None:
    """hoof.png beside the boot's sheet: 8 headings down, 11x11 cells, a horseshoe open at the heel."""
    out = np.zeros((11 * 8, 22, 4), np.uint8)
    for d in range(8):
        a = d * math.pi / 4
        for y in range(11):
            for x in range(11):
                sx, sy = x - 5, (y - 5) / 0.8
                u, v = sx * math.cos(a) + sy * math.sin(a), -sx * math.sin(a) + sy * math.cos(a)
                r = math.hypot(u, v)
                if 1.5 < r <= 3.1 and not (u < -0.9 and abs(v) < 1.7):
                    out[d * 11 + y, x] = out[d * 11 + y, x + 11] = (255, 255, 255, 255 if r < 2.7 else 170)
    Image.fromarray(out).save(ROOT / "assets/art/fx/footprints/hoof.png")


def main() -> None:
    stable()
    hoofprints()
    still, run = standing(), gallops()
    sheet = {"cell": CELL, "foot": FOOT, "views": VIEWS, "clips": {}}
    for clip, count in (("idle", 8), ("walk", 8), ("gallop", 8)):
        img = np.zeros((CELL * 5, CELL * count, 4), np.uint8)
        front = img.copy()
        seats = {}
        for r, v in enumerate(VIEWS):
            seats[v] = []
            seat = VIEW[v]["seat"]
            ground = VIEW[v]["ground"]
            for i in range(count):
                if v in ("s", "n"):
                    cell, over, at = straight(v, clip, i)
                    seats[v].append(at)
                    img[r * CELL:(r + 1) * CELL, i * CELL:(i + 1) * CELL] = cell
                    front[r * CELL:(r + 1) * CELL, i * CELL:(i + 1) * CELL] = over
                    continue
                if clip == "gallop" and v in run:
                    # the diagonal away starts from a standstill: leave that frame out
                    frame, m = run[v][[1, 2, 3, 4, 5, 6, 7, 7][i] if v == "ne" else i]
                    dx, dy = find_seat(still[v], frame, seat, m)
                elif clip == "idle":
                    frame, dy = idle(v, still[v], i)
                    m, dx = 8, 0
                else:
                    frame, dy = pose(v, still[v], i / count, clip)
                    m, dx = 8, 0
                cell = place(v, frame, m)
                at = (seat[0] - ground[0] + dx, seat[1] - ground[1] + dy)
                seats[v].append(at)
                img[r * CELL:(r + 1) * CELL, i * CELL:(i + 1) * CELL] = cell
                line, slope, below = FRONT[v]
                over = cell.copy()
                for y in range(CELL):
                    for x in range(CELL):
                        px, py = x - FOOT[0] + ground[0] - dx, y - FOOT[1] + ground[1] - dy
                        if px < line + slope * (py - seat[1]) or py >= below:
                            over[y, x] = 0
                front[r * CELL:(r + 1) * CELL, i * CELL:(i + 1) * CELL] = over
        Image.fromarray(img).save(ART / f"{clip}.png")
        Image.fromarray(front).save(ART / f"{clip}_front.png")
        sheet["clips"][clip] = {"frames": count, "seat": seats}
    (ROOT / "data/mounts").mkdir(parents=True, exist_ok=True)
    (ROOT / "data/mounts/horse_sheet.json").write_text(json.dumps(sheet, separators=(",", ":")) + "\n")
    print("horse sheets written")


if __name__ == "__main__":
    main()
