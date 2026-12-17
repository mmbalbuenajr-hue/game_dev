"""Pixel art for the skill wheel and the skills' hit effects.

assets/art/ui/skills/
- socket_big.png    the big attack button: iron ring, brass rim, dark recess (inner radius 14)
- socket_small.png  a skill button (inner radius 9)
- icon_dash.png, icon_wide_slash.png, icon_piercing_thrust.png   16x16 skill icons
assets/art/fx/skills/
- wide_slash.png       6 frames of 72x72: a crescent sweeping around him (centre at 36,36, aimed right)
- piercing_thrust.png  6 frames of 84x24: a lance of light shooting ahead (starts at 4,12, aimed right)
assets/art/ui/potions/
- potion_health.png, potion_stamina.png   16x16 flasks for the potion buttons beside the orbs

Same iron / brass as the HUD bar (tools/make_hud_art.py), lit from the top-left. The effects are
drawn on black-free transparency and shown with additive blending in the game.
Run: python3 tools/make_skill_art.py
"""
from math import atan2, cos, degrees, hypot, pi, radians, sin
from pathlib import Path
import random

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
UI = ROOT / "assets/art/ui/skills"
FX = ROOT / "assets/art/fx/skills"


def c(h: str, a: int = 255) -> tuple[int, int, int, int]:
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


BLACK = c("0a0908")
IRON = [c("1a1816"), c("2b2723"), c("3d3731"), c("564e44"), c("776c5c")]
BRASS = [c("3e2d14"), c("6a4f24"), c("9a7638"), c("c9a35e"), c("ecd08f")]
RECESS = [c("070605"), c("0c0a09"), c("110e0c"), c("16120f"), c("1d1915")]


def ramp(colors: list, t: float) -> tuple:
    t = min(max(t, 0.0), 0.999)
    return colors[int(t * len(colors))]


def lit(nx: float, ny: float) -> float:
    return 0.5 + 0.5 * (nx * -0.7071 + ny * -0.7071)


# ---------------------------------------------------------------- sockets

def socket(inner: int, iron: float) -> Image.Image:
    outer = inner + 1.4 + 0.8 + iron + 1.0
    size = int(outer * 2 + 1)
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = img.load()
    cx = cy = (size - 1) / 2
    for y in range(size):
        for x in range(size):
            dx, dy = x - cx, y - cy
            r = hypot(dx, dy)
            nx, ny = (dx / r, dy / r) if r else (0, 0)
            if r < inner - 0.5:
                # the recess: darker at the top-left (shadow of the rim), a little lighter low right
                t = 0.35 + 0.35 * (r / inner) * (1.0 - lit(nx, ny)) - 0.1 * (r / inner) * lit(nx, ny)
                px[x, y] = ramp(RECESS, t)
            elif r < inner + 0.4:
                px[x, y] = BLACK
            elif r < inner + 1.8:
                px[x, y] = ramp(BRASS[1:], 1.0 - lit(nx, ny))  # brass rim, concave
            elif r < inner + 2.6:
                px[x, y] = BLACK
            elif r < inner + 2.6 + iron:
                px[x, y] = ramp(IRON[1:], lit(nx, ny))
            elif r < outer + 0.1:
                px[x, y] = BLACK
    # brass studs on the iron ring
    mid = inner + 2.6 + iron / 2
    for a in (pi * 0.75, pi * 1.75) if inner < 12 else (pi * 0.25, pi * 0.75, pi * 1.25, pi * 1.75):
        sx, sy = cx + cos(a) * mid, cy + sin(a) * mid
        for yy in range(int(sy) - 1, int(sy) + 2):
            for xx in range(int(sx) - 1, int(sx) + 2):
                if hypot(xx - sx, yy - sy) < 1.3:
                    px[xx, yy] = BRASS[4] if (xx < sx and yy < sy) else BRASS[2]
    return img


# ---------------------------------------------------------------- icons

class Canvas:
    """16x16 icon: shapes in colours, then a dark outline around everything."""

    def __init__(self, size: int = 16) -> None:
        self.size = size
        self.px: dict[tuple[int, int], tuple] = {}

    def dot(self, x: float, y: float, col: tuple) -> None:
        p = (int(round(x)), int(round(y)))
        if 0 <= p[0] < self.size and 0 <= p[1] < self.size:
            self.px[p] = col

    def line(self, x0: float, y0: float, x1: float, y1: float, col: tuple) -> None:
        n = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
        for i in range(n + 1):
            t = i / n
            self.dot(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, col)

    def image(self, outline: tuple = BLACK) -> Image.Image:
        img = Image.new("RGBA", (self.size, self.size), (0, 0, 0, 0))
        px = img.load()
        for (x, y) in list(self.px):
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                q = (x + dx, y + dy)
                if q not in self.px and 0 <= q[0] < self.size and 0 <= q[1] < self.size:
                    px[q] = outline
        for (x, y), col in self.px.items():
            px[x, y] = col
        return img


WIND = [c("2d5566"), c("4f8799"), c("86bccb"), c("c9e9ef"), c("f4fbfb")]
STEEL = [c("3a4a52"), c("62777f"), c("9fb3b8"), c("d6e2e2"), c("fbfaf3")]
GOLD = [c("5a3c12"), c("8f6426"), c("c99a43"), c("eccb7c"), c("fff4d6")]
WOOD = [c("3b2414"), c("5e3a1f"), c("7f5530")]


def icon_dash() -> Image.Image:
    cv = Canvas()
    # speed streaks behind (left), dim to bright
    for y, x0, x1, k in ((4, 1, 5, 1), (8, 0, 4, 2), (12, 1, 5, 1)):
        cv.line(x0, y, x1, y, WIND[k])
    # two chevrons pointing right, the front one brighter and thicker
    for ox, cols in ((5, (WIND[1], WIND[2])), (9, (WIND[3], WIND[4]))):
        cv.line(ox, 3, ox + 5, 8, cols[0])
        cv.line(ox, 13, ox + 5, 8, cols[0])
        cv.line(ox + 1, 3, ox + 6, 8, cols[1])
        cv.line(ox + 1, 13, ox + 6, 8, cols[1])
    return cv.image()


def icon_wide_slash() -> Image.Image:
    cv = Canvas()
    cx, cy, r = 4.0, 12.0, 10.0
    a0, a1 = -100.0, 5.0
    steps = 80
    for i in range(steps + 1):
        t = i / steps
        a = radians(a0 + (a1 - a0) * t)
        thick = 0.6 + 2.6 * sin(pi * min(t * 1.15, 1.0)) ** 1.2
        for k in range(int(thick * 2) + 1):
            rr = r - k * 0.5
            shade = STEEL[4] if k == 0 else STEEL[3] if k <= 2 else STEEL[2] if k <= 4 else STEEL[1]
            cv.dot(cx + cos(a) * rr, cy + sin(a) * rr, shade)
    # a glint where the edge leaves the sweep, and two small sparks
    cv.dot(14, 13, STEEL[4])
    cv.dot(13, 14, STEEL[2])
    cv.dot(15, 12, STEEL[2])
    cv.dot(11, 3, STEEL[3])
    return cv.image()


def icon_piercing_thrust() -> Image.Image:
    cv = Canvas()
    # shaft from the bottom left
    cv.line(1, 14, 8, 7, WOOD[1])
    cv.line(2, 14, 8, 8, WOOD[0])
    cv.line(1, 13, 7, 7, WOOD[2])
    # spearhead: a long diamond toward the top right
    tip = (14.5, 1.5)
    base = (8.0, 8.0)
    for i in range(0, 21):
        t = i / 20
        x = base[0] + (tip[0] - base[0]) * t
        y = base[1] + (tip[1] - base[1]) * t
        w = 2.2 * sin(pi * min(t * 1.4, 1.0)) * (1.0 - t) ** 0.3
        for k in range(-int(w * 2), int(w * 2) + 1):
            o = k / 2
            col = GOLD[4] if abs(o) < 0.3 else GOLD[3] if o < 0 else GOLD[2]
            cv.dot(x + o * 0.7071, y + o * 0.7071, col)
    cv.dot(*tip, GOLD[4])
    # speed lines along the thrust
    cv.line(3, 9, 6, 6, GOLD[1])
    cv.line(7, 13, 10, 10, GOLD[1])
    return cv.image()


POTION_LIQUIDS = {
    "health": [c("4a0707"), c("8e1515"), c("c02a22"), c("ee5a40")],
    "stamina": [c("12401a"), c("23692a"), c("3f9a3a"), c("8fd679")],
}
GLASS = [c("3b4a52"), c("6e8790"), c("b9ced2")]
CORK = [c("4a2e17"), c("7a5230"), c("a87a4c")]


def potion(kind: str) -> Image.Image:
    """A round-bellied flask with a cork, filled with the vital's colour, lit from the top-left."""
    liquid = POTION_LIQUIDS[kind]
    cv = Canvas()
    cx, cy, r = 7.5, 10.0, 5.2
    for y in range(16):
        for x in range(16):
            dx, dy = x - cx, y - cy
            d = hypot(dx, dy)
            if d <= r:
                if d > r - 0.9:
                    cv.px[(x, y)] = GLASS[0] if dx + dy > 0 else GLASS[1]  # the glass wall
                elif y >= cy - 2:
                    t = 0.55 - 0.4 * (dy / r) - 0.25 * (dx / r)  # liquid: lighter top-left
                    cv.px[(x, y)] = ramp(liquid, t)
                else:
                    cv.px[(x, y)] = c("1a2226")  # the empty top of the flask
    for y in range(2, 6):  # neck
        for x in (6, 7, 8, 9):
            cv.px[(x, y)] = GLASS[1] if x in (6, 9) else c("1a2226")
    for x in (6, 7, 8, 9):  # cork
        cv.px[(x, 1)] = CORK[2] if x < 8 else CORK[1]
        cv.px[(x, 2)] = CORK[1] if x < 8 else CORK[0]
    for p in ((5, 8), (4, 9), (4, 10)):  # highlight on the glass
        cv.px[p] = GLASS[2]
    cv.px[(9, 9)] = liquid[3]  # a bubble
    return cv.image()


# ---------------------------------------------------------------- hit effects

def put(px, w: int, h: int, x: int, y: int, col: tuple, alpha: float) -> None:
    if 0 <= x < w and 0 <= y < h and alpha > 0.02:
        r, g, b, _ = col
        a = int(min(alpha, 1.0) * 255)
        old = px[x, y]
        if old[3] < a:
            px[x, y] = (r, g, b, a)


SLASH = [c("4f6d7a"), c("8fb0ba"), c("cfe2e4"), c("fffbf0")]
LANCE = [c("7a5420"), c("c79a45"), c("f1d58e"), c("fffbe8")]


def wide_slash() -> Image.Image:
    fw = fh = 72
    cx, cy = 36, 36
    radius = 27.0
    # (tail angle, head angle, brightness) per frame; the sweep runs from -115 deg to +115 deg
    frames = [(-115, -60, 1.0), (-115, 0, 1.0), (-100, 70, 1.0), (-60, 115, 1.0), (0, 115, 0.65), (70, 115, 0.3)]
    sheet = Image.new("RGBA", (fw * len(frames), fh), (0, 0, 0, 0))
    rnd = random.Random(7)
    for f, (tail, head, bright) in enumerate(frames):
        img = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
        px = img.load()
        for y in range(fh):
            for x in range(fw):
                dx, dy = x - cx + 0.5, y - cy + 0.5
                r = hypot(dx, dy)
                a = degrees(atan2(dy, dx))
                if not (tail <= a <= head):
                    continue
                t = (a - tail) / max(head - tail, 1.0)  # 0 at the tail, 1 at the leading edge
                thick = 1.5 + 8.0 * t ** 1.3
                if f >= 4:
                    thick = 1.0 + 4.0 * t  # thinning as it fades
                depth = radius + 1.0 - r  # 0 at the outer edge, growing inward
                if depth < 0 or depth > thick:
                    continue
                u = depth / thick
                col = SLASH[3] if u < 0.18 else SLASH[2] if u < 0.45 else SLASH[1] if u < 0.75 else SLASH[0]
                alpha = bright * (0.55 + 0.45 * t) * (1.0 - 0.5 * u)
                put(px, fw, fh, x, y, col, alpha)
        # sparks off the leading edge
        if f <= 3:
            ha = radians(head)
            for _ in range(4):
                rr = radius + rnd.uniform(-3, 4)
                aa = ha - radians(rnd.uniform(0, 18))
                put(px, fw, fh, int(cx + cos(aa) * rr), int(cy + sin(aa) * rr), SLASH[3], bright)
        sheet.paste(img, (f * fw, 0))
    return sheet


def piercing_thrust() -> Image.Image:
    fw, fh = 84, 24
    ox, oy = 4, 12
    full = 70
    # (tail, tip, brightness): shoots out, holds, the tail catches up and fades
    frames = [(0, 26, 1.0), (0, 52, 1.0), (4, full, 1.0), (22, full, 0.85), (46, full, 0.5), (62, full, 0.25)]
    sheet = Image.new("RGBA", (fw * len(frames), fh), (0, 0, 0, 0))
    for f, (tail, tip, bright) in enumerate(frames):
        img = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
        px = img.load()
        span = max(tip - tail, 1)
        for i in range(tail, tip + 1):
            u = (i - tail) / span  # 0 at the tail, 1 at the tip
            # a lance: thin tail, widest just behind the tip, sharp point
            w = 0.6 + 2.6 * u ** 1.5 if u < 0.85 else 3.2 * (1.0 - u) / 0.15
            x = ox + i
            for k in range(-int(w + 0.5), int(w + 0.5) + 1):
                d = abs(k) / max(w, 0.6)
                col = LANCE[3] if abs(k) == 0 else LANCE[2] if d < 0.5 else LANCE[1] if d < 0.9 else LANCE[0]
                put(px, fw, fh, x, oy + k, col, bright * (0.45 + 0.55 * u) * (1.0 - 0.4 * d))
        # speed lines alongside, trailing
        for dy, lo, hi in ((-6, 0.15, 0.55), (6, 0.3, 0.7), (-9, 0.45, 0.65)):
            for i in range(int(tail + span * lo), int(tail + span * hi)):
                put(px, fw, fh, ox + i, oy + dy, LANCE[1], bright * 0.55)
        if f == 2:  # a flash at the tip as it lands
            for dx, dy in ((0, -3), (0, 3), (2, 0), (-2, -2), (-2, 2), (1, -1), (1, 1)):
                put(px, fw, fh, ox + tip + dx, oy + dy, LANCE[3], 1.0)
        sheet.paste(img, (f * fw, 0))
    return sheet


def main() -> None:
    UI.mkdir(parents=True, exist_ok=True)
    FX.mkdir(parents=True, exist_ok=True)
    (ROOT / "assets/art/ui/potions").mkdir(parents=True, exist_ok=True)
    for kind in POTION_LIQUIDS:
        potion(kind).save(ROOT / f"assets/art/ui/potions/potion_{kind}.png")
    socket(14, 3.4).save(UI / "socket_big.png")
    socket(9, 2.4).save(UI / "socket_small.png")
    icon_dash().save(UI / "icon_dash.png")
    icon_wide_slash().save(UI / "icon_wide_slash.png")
    icon_piercing_thrust().save(UI / "icon_piercing_thrust.png")
    wide_slash().save(FX / "wide_slash.png")
    piercing_thrust().save(FX / "piercing_thrust.png")
    for p in sorted(UI.glob("*.png")) + sorted(FX.glob("*.png")) + sorted((ROOT / "assets/art/ui/potions").glob("*.png")):
        print(p.relative_to(ROOT), Image.open(p).size)


if __name__ == "__main__":
    main()
