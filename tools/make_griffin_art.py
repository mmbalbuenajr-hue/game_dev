"""The griffin's sheets (docs/mounts.md): a little model made of balls, turned to five views and drawn pixel by pixel
in our flat, outlined way, so every direction is dead true and every wing beat matches.

Output: assets/art/mounts/griffin/<clip>.png (rows s, se, e, ne, n; columns: frames), <clip>_front.png (what stands
before the rider), <clip>_shadow.png (its shadow on the ground), data/mounts/griffin_sheet.json (the saddle in every
frame), nest.png and cloud.png. Units: pixels; x ahead, y to its right, z up.
"""
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / "assets/art/mounts/griffin"
W, H = 128, 128
FOOT = (64, 84)
TILT = math.radians(38)  # how far the view looks down
VIEWS = {"s": 90, "se": 45, "e": 0, "ne": -45, "n": -90}  # its heading on screen (degrees, clockwise from right)

RAMPS = {  # dark to light
    "lion": ["4a2c16", "7a4d24", "a87234", "cc9648", "e6bb6c"],
    "mane": ["3c2416", "5e3b22", "835732", "a87a48", "c89c64"],
    "wing": ["2c1c14", "4a3020", "6a4830", "8c6642", "ae8a5e"],
    "quill": ["1e1612", "33241a", "4c3626", "6a5038", "86694a"],
    "bar": ["6e5c44", "94805e", "b8a47c", "d6c69c", "ece0ba"],
    "head": ["7c6c54", "a89878", "cfc09c", "e8dcbc", "f8f2dc"],
    "beak": ["6c4210", "a06a18", "cf9428", "ecc050", "fbe28c"],
    "claw": ["5a3a10", "8a5e18", "b88424", "d8a840", "ecc868"],
    "dark": ["120c0a", "1c1412", "281e1a", "362a24", "443630"],
    "leather": ["2a130a", "461b0c", "6c2d15", "8a4424", "a85c34"],
    "cloth": ["1c2638", "2a3a54", "3a5274", "4c6a92", "6484ac"],
    "brass": ["6a4a18", "94681e", "bc812c", "d8a23c", "ecc868"],
}
NAMES = list(RAMPS)
INK = np.array([[tuple(int(c[i:i + 2], 16) for i in (0, 2, 4)) for c in RAMPS[n]] for n in NAMES], np.uint8)
LIGHT = np.array([-0.42, -0.35, 0.84])  # from the upper left, on screen axes (right, toward us, up)


class Model:
    def __init__(self) -> None:
        self.balls: list = []  # x, y, z, r, material, shade

    def ball(self, p, r, what, shade=0.0) -> None:
        self.balls.append((*p, r, NAMES.index(what), shade))

    def rod(self, a, b, ra, rb, what, shade=0.0, step=0.8) -> None:
        a, b = np.array(a, float), np.array(b, float)
        n = max(2, int(np.linalg.norm(b - a) / step))
        for i in range(n + 1):
            t = i / n
            self.ball(a + (b - a) * t, ra + (rb - ra) * t, what, shade)

    def curve(self, points, radii, what, shade=0.0) -> None:
        for i in range(len(points) - 1):
            self.rod(points[i], points[i + 1], radii[i], radii[i + 1], what, shade)


def wing(m: Model, side: int, up: float, hand: float, flex: float, sweep: float, fold: float, lift: float) -> None:
    """One wing. `up`: the arm's angle over level (radians), `hand`: the outer half's on top of it, `flex` 0 stretched .. 1 drawn in
    at the elbow and wrist (the way up), `sweep`: degrees the hand points back, `fold` 0 spread .. 1 folded along the flank."""
    root = np.array([7.0, side * 5.0, 22.5 + lift])
    if fold > 0.5:
        # folded: the wrist by the shoulder, long feathers back past the haunch, three rows overlapping
        wrist = root + np.array([3.0, side * 3.3, 1.6])
        m.curve([root, wrist, wrist + np.array([-6, side * 0.8, -0.5])], [3.4, 3.2, 2.6], "wing", 0.5)
        for row, (n, length, r, what) in enumerate([(5, 25, 1.7, "quill"), (5, 18, 1.8, "wing"), (4, 11, 1.9, "mane")]):
            for k in range(n):
                t = k / (n - 1)
                a = wrist + np.array([-2 - t * 2, side * (0.6 + row * 0.7), 1.0 - t * 7.0])
                b = a + np.array([-length * (1.0 - 0.18 * t), -side * 2.2, -1.5 - 3.0 * t - (1.5 if row == 0 else 0)])
                m.rod(a, b, r, r * 0.65, what, 0.55 * (k % 2) + row * 0.25)
        return

    def along(angle: float, back: float) -> np.ndarray:  # outward at that height, turned back by so much
        return np.array([-math.sin(back), side * math.cos(angle) * math.cos(back), math.sin(angle) * math.cos(back)])

    elbow = root + along(up, 0.10 + 0.75 * flex) * 13.0
    wrist = elbow + along(up + hand * 0.45, -0.20 - 0.95 * flex) * 13.5
    far = up + hand
    under = np.array([0.0, -side * math.sin(up), math.cos(up)])
    # the arm's feathers, straight back, closed like a fan's blades
    n = 13
    for k in range(n):
        t = k / (n - 1)
        base = root + (elbow - root) * (t * 2) if t < 0.5 else elbow + (wrist - elbow) * (t * 2 - 1)
        length = (14.5 + 4.0 * math.sin(math.pi * (0.15 + 0.7 * t))) * (1.0 - 0.10 * flex)
        tip = base + np.array([-length, side * (0.6 + 2.0 * t) * (1 - flex), -1.4 - 1.2 * flex])
        shade = 0.45 * (k % 2)
        m.rod(base, tip, 2.0, 1.75, "quill", shade)
        m.rod(base + (tip - base) * 0.74, base + (tip - base) * 0.88, 2.02, 1.95, "bar", -0.1)
        m.rod(base + under * 0.9, base + under * 0.7 + np.array([-9.5, side * 0.5, -0.6]), 2.0, 1.7, "wing", 0.15 + 0.4 * (k % 2))
        m.rod(base + under * 1.7, base + under * 1.4 + np.array([-5.0, side * 0.3, -0.3]), 1.9, 1.6, "mane", 0.35 + 0.35 * (k % 2))
    # the hand's: from beside the arm's round to the tip, the long ones outermost
    n = 9
    for k in range(n):
        t = k / (n - 1)
        turn = math.radians(84 - 88 * t + sweep * (0.4 + 0.6 * t) + 46 * flex * (0.35 + 0.65 * t))
        d = along(far + 0.10 * t, min(turn, math.radians(100)))
        length = 17.5 + 7.5 * math.sin(math.pi * (0.10 + 0.62 * t))
        base = wrist + along(far, 0.0) * (t * 3.0)
        lay = np.array([0, 0, 0.12 * k])  # each over the next
        m.rod(base + lay, base + d * length + lay, 2.0, 1.15, "quill", 0.45 * (k % 2))
        m.rod(base + d * length * 0.60 + lay, base + d * length * 0.74 + lay, 1.75, 1.6, "bar", -0.1)
        m.rod(base + under * 0.9, base + under * 0.7 + d * 10.0, 2.0, 1.5, "wing", 0.15 + 0.4 * (k % 2))
        m.rod(base + under * 1.5, base + under * 1.2 + d * 5.0, 1.8, 1.4, "mane", 0.35 + 0.35 * (k % 2))
    m.curve([root, elbow, wrist, wrist + along(far, 0.1 + 0.6 * flex) * 5], [3.4, 2.7, 2.5, 1.5], "mane", 0.6)


def stroke(t: float, wide: float, mid: float) -> tuple:
    """Where a wing is in its beat, 0 on top: (up, hand, flex). Down stretched, the tip bent up by the air; then the wrist leads the
    way up, the hand hanging, everything drawn in, and it opens again on top."""
    down = 0.54  # of the beat
    if t < down:
        q = t / down
        level = math.cos(math.pi * q)
    else:
        q = (t - down) / (1 - down)
        level = -math.cos(math.pi * q)
    late = math.cos(math.tau * (t - 0.10))
    flex = math.sin(math.pi * q) ** 1.2 * 0.72 if t >= down else 0.10 * (1 - math.sin(math.pi * q))
    hand = 0.24 * math.sin(math.pi * q) if t < down else -0.62 * math.sin(math.pi * q)
    return mid + wide * level, hand + 0.18 * (late - level), flex


def leg(m: Model, hip, side: int, fore: bool, swing: float, raised: float, tuck: float) -> None:
    """Fore legs are an eagle's, hind legs a lion's. `tuck` 1: drawn up in flight."""
    hx, hz = hip
    y = side * (4.2 if fore else 4.6)
    if tuck < 0:  # hanging in the air
        if fore:
            knee, foot = (hx + 5.5, y, hz - 4.5), (hx + 3.0 + swing * 0.3, y * 1.05, hz - 10.5)
        else:
            knee, foot = (hx + 1.5, y, hz - 7.5), (hx - 3.5 + swing, y * 0.95, hz - 15.5)
    elif tuck > 0.5:
        if fore:
            knee, foot = (hx + 5, y, hz - 6), (hx - 1.5, y * 1.05, hz - 9.5)
        else:
            knee, foot = (hx - 4, y, hz - 5), (hx - 14, y * 0.9, hz - 7.5)
    else:
        foot = (hx + swing + (1.0 if fore else 0.0), y, 1.6 + raised)
        knee = (hx + swing * 0.45 + (1.6 + raised * 0.5 if fore else -3.4), y, 9.0 + raised * 0.7)
    top = (hx, y * 0.8, hz)
    if fore:
        m.curve([top, knee], [4.0, 2.2], "mane", 0.2)
        m.rod(knee, foot, 1.5, 1.3, "claw", 0.2)
        for k in (-1, 0, 1):
            m.rod(foot, (foot[0] + 3.4, foot[1] + k * 1.7, foot[2] - 0.8), 1.2, 0.8, "claw", 0.5)
            m.ball((foot[0] + 4.3, foot[1] + k * 2.0, foot[2] - 1.0), 0.75, "dark")
    else:
        m.curve([top, knee], [5.0, 2.6], "lion", 0.2)
        m.rod(knee, foot, 2.1, 1.7, "lion")
        m.rod(foot, (foot[0] + 2.6, foot[1], foot[2] - 0.2), 2.0, 1.7, "lion", 0.3)


def griffin(clip: str, i: int, n: int) -> tuple:
    m = Model()
    t = i / n
    s = math.sin(math.tau * t)
    air = clip in ("fly", "glide", "hover")
    hover = clip == "hover"
    lean = math.radians(30 + 3 * math.sin(math.tau * (t - 0.1))) if hover else (math.radians(3 * math.sin(math.tau * (t + 0.05))) if clip == "fly" else 0.0)
    lift = 0.0
    if clip == "idle":
        lift = -0.6 * (0.5 - 0.5 * math.cos(math.tau * t))
    elif clip == "walk":
        lift = 0.6 * math.cos(math.tau * t * 2)
    elif clip == "fly":
        lift = -1.9 * math.cos(math.tau * (t - 0.12))  # the body rises on the downstroke
    elif hover:
        lift = -2.3 * math.cos(math.tau * (t - 0.12))
    z = 18.5 + lift
    # the body: a lion behind, an eagle before
    m.curve([(-13, 0, z + 0.6), (-7, 0, z + 0.4), (0, 0, z), (7, 0, z + 0.8)], [6.4, 6.6, 6.4, 7.2], "lion")
    m.curve([(4, 0, z + 0.6), (10, 0, z + 1.4)], [7.3, 6.8], "mane")
    for k in range(9):  # the ruff of feathers on its breast
        a = math.radians(-100 + 25 * k)
        m.ball((9.5 + 2.0 * math.cos(a * 0.6), 5.6 * math.sin(a), z + 1.6 + 5.2 * math.cos(a)), 2.4, "mane", 0.5 * (k % 2) - 0.2)
    head_from = len(m.balls)
    reach = 5.0 if air and not hover else 0.0  # the neck stretches out in flight
    nod = 0.8 * math.sin(math.tau * (t * 2 + 0.2)) if clip == "walk" else 0.0
    head = np.array([16.5 + reach + nod, 0, z + 15.0 - reach * 1.35])
    m.curve([(9, 0, z + 4), (13 + reach * 0.4, 0, z + 9.5 - reach * 0.5), tuple(head)], [5.6, 4.1, 4.2], "head", -0.3)
    for k in range(7):
        a = math.radians(-96 + 32 * k)
        m.rod((12 + reach * 0.3, 4.2 * math.sin(a), z + 8.0 + 3.6 * math.cos(a) - reach * 0.5), (8.0, 5.6 * math.sin(a), z + 4.0 + 5.0 * math.cos(a)), 1.7, 1.1, "head", -0.5 + 0.5 * (k % 2))
    m.ball(head, 4.9, "head", 0.4)
    m.curve([head + (3.0, 0, -0.2), head + (6.6, 0, -0.4), head + (8.4, 0, -2.6)], [2.7, 1.9, 0.9], "beak", 0.3)
    m.rod(head + (3.4, 0, -2.2), head + (6.0, 0, -2.6), 1.5, 0.9, "beak", -0.8)
    for side in (-1, 1):
        m.ball(head + (2.7, side * 3.5, 1.0), 1.35, "dark")
        m.ball(head + (3.3, side * 3.8, 1.5), 0.6, "head", 1.0)
        m.rod(head + (1.8, side * 3.4, 2.7), head + (4.0, side * 2.6, 2.2), 0.9, 0.8, "wing", -0.5)  # its stern brow
        m.rod(head + (-1.0, side * 2.8, 3.4), head + (-3.8, side * 4.0, 8.4), 1.7, 0.7, "mane", 0.4)  # ear tufts
    head_to = len(m.balls)
    wings = []
    for side in (-1, 1):
        fold = 0.0 if air else 1.0
        up, hand, flex, sweep = 0.0, 0.0, 0.0, 0.0
        if clip == "fly":
            up, hand, flex = stroke(t, 0.66, 0.14)
            sweep = 6.0
        elif hover:
            up, hand, flex = stroke(t, 0.80, 0.10)
            sweep = 2.0
        elif clip == "glide":
            up, hand, sweep = 0.17 + 0.025 * s, 0.08 + 0.03 * math.sin(math.tau * (t - 0.2)), 4.0
        first = len(m.balls)
        wing(m, side, up, hand, flex, sweep, fold, lift)
        wings.append((first, len(m.balls), np.array([7.0, side * 5.0, 22.5 + lift])))
        ph = {(-1, True): 0.25, (1, True): 0.75, (-1, False): 0.0, (1, False): 0.5}
        for fore in (True, False):
            swing = raised = 0.0
            if clip == "walk":
                p = (t + ph[(side, fore)]) % 1.0
                if p < 0.6:
                    swing = 5.0 * (1 - 2 * p / 0.6)
                else:
                    q = (p - 0.6) / 0.4
                    swing = -5.0 * math.cos(math.pi * q)
                    raised = 4.0 * math.sin(math.pi * q)
            leg(m, (8.5 if fore else -12.0, z - 2.5), side, fore, swing if not hover else 1.2 * math.sin(math.tau * (t + (0.0 if side < 0 else 0.12))), raised, -1.0 if hover else 1.0 if air else 0.0)
    # the tail and its tuft
    wag = 3.0 * math.sin(math.tau * t)
    if hover:
        tail = [(-18, 0, z + 1), (-24, wag * 0.3, z + 1), (-31, wag * 0.8, z - 2 + s), (-37, wag * 1.2, z - 3)]
    elif air:
        tail = [(-18, 0, z + 1), (-26, wag * 0.4, z + 1), (-34, wag, z - 1 + s), (-40, wag * 1.3, z)]
    else:
        tail = [(-18, 0, z + 1), (-24, wag * 0.3, z - 3), (-28, wag * 0.7, z - 7), (-32, wag, z - 5)]
    m.curve(tail, [2.0, 1.4, 1.2, 1.2], "lion", -0.2)
    m.rod(tail[-1], np.array(tail[-1]) + (-4.5, wag * 0.2, 1.5), 2.6, 1.0, "mane", -0.6)
    # saddle, cloth and girth
    for side in (-1, 1):
        m.rod((-4.5, side * 5.4, z + 4.2), (3.5, side * 5.4, z + 4.4), 2.3, 2.3, "cloth", 0.2)
        m.rod((-5.5, side * 6.6, z + 1.2), (3.5, side * 6.6, z + 1.4), 1.0, 1.0, "brass")
    m.rod((-4.5, 0, z + 6.6), (3.5, 0, z + 6.6), 2.6, 2.4, "leather", 0.4)
    m.rod((-6, -3, z + 7.6), (-6, 3, z + 7.6), 1.9, 1.9, "leather", 0.9)
    m.rod((4.3, -1.6, z + 8.0), (4.3, 1.6, z + 8.0), 1.5, 1.5, "leather", 0.9)
    seat = np.array([-0.5, 0.0, z + 7.6])
    if lean != 0.0:  # it rears: everything but the head turns about its middle, the head goes with its neck
        turn = lambda p: np.array([(p[0] + 2) * math.cos(lean) - (p[2] - 18.5) * math.sin(lean) - 2, p[1], (p[0] + 2) * math.sin(lean) + (p[2] - 18.5) * math.cos(lean) + 18.5])
        neck = np.array([9.0, 0.0, z + 4.0])
        carried = turn(neck) - neck
        for k, ball in enumerate(m.balls):
            at = np.array(ball[:3], float)
            blade = next((w for w in wings if w[0] <= k < w[1]), None)
            if blade is not None:  # they beat nearly level however it stands
                d, less = at - blade[2], lean * 0.2
                at = turn(blade[2]) + np.array([d[0] * math.cos(less) - d[2] * math.sin(less), d[1], d[0] * math.sin(less) + d[2] * math.cos(less)])
            else:
                at = at + carried if head_from <= k < head_to else turn(at)
            m.balls[k] = (*at, *ball[3:])
        seat = turn(seat)
    return m, seat


def spin(p: np.ndarray, deg: float) -> np.ndarray:
    a = math.radians(deg)
    out = p.copy()
    out[..., 0] = p[..., 0] * math.cos(a) - p[..., 1] * math.sin(a)
    out[..., 1] = p[..., 0] * math.sin(a) + p[..., 1] * math.cos(a)
    return out


def project(p: np.ndarray) -> tuple:
    return p[..., 0], p[..., 1] * math.sin(TILT) - p[..., 2] * math.cos(TILT), p[..., 1] * math.cos(TILT) + p[..., 2] * math.sin(TILT)


def draw(m: Model, seat: np.ndarray, deg: float) -> tuple:
    b = np.array(m.balls)
    pts = spin(b[:, :3], deg)
    u, v, d = project(pts)
    depth = np.full((H, W), -1e9)
    mat = np.full((H, W), -1)
    tone = np.zeros((H, W))
    shadow = np.zeros((H, W), bool)
    ca, sa = math.cos(TILT), math.sin(TILT)
    # a true mirror: pixel centres stand at half pixels round the middle column
    for k in range(len(b)):
        r = b[k, 3]
        cx, cy = u[k] + FOOT[0], v[k] + FOOT[1]
        x0, x1 = max(int(cx - r - 1), 0), min(int(cx + r + 2), W)
        y0, y1 = max(int(cy - r - 1), 0), min(int(cy + r + 2), H)
        if x0 >= x1 or y0 >= y1:
            continue
        yy, xx = np.mgrid[y0:y1, x0:x1]
        dx, dy = xx + 0.5 - cx, yy + 0.5 - cy
        q = r * r - dx * dx - dy * dy
        hit = q > 0
        dd = np.where(hit, d[k] + np.sqrt(np.maximum(q, 0)), -1e9)
        win = dd > depth[y0:y1, x0:x1]
        if win.any():
            nz = np.sqrt(np.maximum(q, 0)) / r
            nx, ny = dx / r, dy / r  # screen normal: right, down, toward the eye
            up = -ny * ca + nz * sa
            to = ny * sa + nz * ca
            l = nx * LIGHT[0] + to * LIGHT[1] * -0.4 + up * LIGHT[2]
            depth[y0:y1, x0:x1][win] = dd[win]
            mat[y0:y1, x0:x1][win] = int(b[k, 4])
            tone[y0:y1, x0:x1][win] = (l * 2.5 + 1.3 + b[k, 5])[win]
        # its shadow: straight down
        gx, gy = pts[k, 0] + FOOT[0], pts[k, 1] * sa + FOOT[1]
        gy0, gy1, gx0, gx1 = max(int(gy - r), 0), min(int(gy + r + 1), H), max(int(gx - r), 0), min(int(gx + r + 1), W)
        yy, xx = np.mgrid[gy0:gy1, gx0:gx1]
        shadow[gy0:gy1, gx0:gx1] |= (xx + 0.5 - gx) ** 2 + ((yy + 0.5 - gy) / sa) ** 2 < r * r
    out = np.zeros((H, W, 4), np.uint8)
    solid = mat >= 0
    idx = np.clip(np.round(tone), 0, 4).astype(int)
    # where something stands well before something else, a dark line on the one behind
    line = np.zeros((H, W), bool)
    for ax, s in ((0, 1), (0, -1), (1, 1), (1, -1)):
        near = np.roll(depth, s, ax)
        line |= solid & (np.roll(solid, s, ax)) & (near - depth > 3.4)
    idx = np.where(line, np.maximum(idx - 2, 0), idx)
    out[solid, :3] = INK[mat[solid], idx[solid]]
    out[solid, 3] = 255
    edge = np.zeros((H, W), bool)
    for ax, s in ((0, 1), (0, -1), (1, 1), (1, -1)):
        edge |= ~solid & np.roll(solid, s, ax)
    out[edge] = (12, 8, 8, 255)
    # what stands before the rider: he is an upright board through the saddle
    st = spin(seat, deg)
    su, sv, sd = project(st)
    rows = np.arange(H)[:, None] + 0.5 - FOOT[1]
    board = st[1] * ca + (st[1] * sa - rows) / ca * sa
    reach = depth.copy()
    for ax, s in ((0, 1), (0, -1), (1, 1), (1, -1)):
        reach = np.where(edge, np.maximum(reach, np.roll(np.where(solid, depth, -1e9), s, ax)), reach)
    before = (solid | edge) & (reach > board + 5.0)
    front = np.where(before[..., None], out, 0).astype(np.uint8)
    dark = np.zeros((H, W, 4), np.uint8)
    dark[shadow] = (0, 0, 0, 255)
    return out, front, dark, (float(su), float(sv))


CLIPS = {"idle": 8, "walk": 8, "fly": 16, "glide": 8, "hover": 16}


def nest() -> None:
    """A wide ring of branches with straw and moss inside, flat on the ground."""
    rng = np.random.default_rng(9)
    w, h = 84, 54
    a = np.zeros((h, w, 4), np.uint8)
    cx, cy = w / 2, h / 2
    for y in range(h):
        for x in range(w):
            q = ((x + 0.5 - cx) / 30) ** 2 + ((y + 0.5 - cy) / 18) ** 2
            if q < 1:
                a[y, x] = [(92, 74, 38, 255), (128, 104, 54, 255), (74, 58, 32, 255), (150, 126, 70, 255)][rng.choice(4, p=[0.35, 0.3, 0.25, 0.1])]
    bark = [(36, 22, 14), (62, 40, 25), (92, 62, 38), (122, 88, 56)]
    for ring in range(230):
        t = rng.random() * math.tau
        k = rng.uniform(0.82, 1.16)
        x, y = cx + math.cos(t) * 33 * k, cy + math.sin(t) * 20 * k
        d = t + math.pi / 2 + rng.normal(0, 0.45)
        n = int(rng.integers(6, 15))
        c = int(rng.integers(1, 4)) if k > 0.95 else int(rng.integers(0, 3))
        for i in range(-n // 2, n // 2):
            xx, yy = int(x + math.cos(d) * i), int(y + math.sin(d) * i * 0.62)
            if 0 <= xx < w and 0 <= yy < h - 1:
                a[yy, xx] = (*bark[c], 255)
                a[yy + 1, xx] = (*bark[0], 255)
    for _ in range(7):  # shed feathers
        x, y = int(cx + rng.normal(0, 14)), int(cy + rng.normal(0, 7))
        for i in range(5):
            a[y - i // 2, x + i] = (206, 188, 150, 255) if i < 3 else (90, 64, 44, 255)
    Image.fromarray(a).save(ART / "nest.png")


def clouds() -> None:
    """Four drifting shreds of cloud, in flat steps, 96x48 each."""
    rng = np.random.default_rng(21)
    out = np.zeros((48, 96 * 4, 4), np.uint8)
    yy, xx = np.mgrid[0:48, 0:96]
    for k in range(4):
        f = np.zeros((48, 96))
        for _ in range(16):
            x, y, r = rng.normal(48, 17), rng.normal(27, 4), rng.uniform(5, 13)
            f = np.maximum(f, 1 - np.hypot((xx - x) / r, (yy - y) / (r * 0.62)))
        for level, alpha, c in ((0.0, 60, (196, 206, 214)), (0.16, 105, (214, 222, 228)), (0.36, 150, (234, 239, 242))):
            m = f > level
            out[:, k * 96:k * 96 + 96][m] = (*c, alpha)
    Image.fromarray(out).save(ART / "clouds.png")


def main() -> None:
    ART.mkdir(parents=True, exist_ok=True)
    nest()
    clouds()
    sheet = {"cell": W, "foot": FOOT, "views": list(VIEWS), "clips": {}}
    for clip, n in CLIPS.items():
        pics = [np.zeros((H * 5, W * n, 4), np.uint8) for _ in range(3)]
        seats = {v: [] for v in VIEWS}
        for i in range(n):
            m, seat = griffin(clip, i, n)
            for r, (v, deg) in enumerate(VIEWS.items()):
                *got, at = draw(m, seat, deg)
                for pic, g in zip(pics, got):
                    pic[r * H:(r + 1) * H, i * W:(i + 1) * W] = g
                seats[v].append([round(at[0]), round(at[1])])
        for pic, end in zip(pics, ("", "_front", "_shadow")):
            Image.fromarray(pic).save(ART / f"{clip}{end}.png")
        sheet["clips"][clip] = {"frames": n, "seat": seats}
    (ROOT / "data/mounts/griffin_sheet.json").write_text(json.dumps(sheet, separators=(",", ":")) + "\n")
    print("griffin sheets written")


if __name__ == "__main__":
    main()
