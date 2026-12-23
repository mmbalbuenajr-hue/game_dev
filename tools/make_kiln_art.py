"""Charcoal kiln and burnt-out bonfire art (forest palette plus the camp's fire colours).

  assets/art/crafting/charcoal_kiln.png   a beehive charcoal kiln of rough fieldstone with a short
                                          stone chimney and an arched fire mouth: 4 frames of 40x52
                                          in a row (0 cold, 1-3 burning: the mouth glows and flickers
                                          and lights the stones round it). Base point (20, 48).
  assets/art/environment/camp/bonfire_out.png
                                          the bonfire gone out (from bonfire_burning.png's first
                                          frame): flames gone, the logs charred to ash. 32x32, base
                                          point (16, 27), like the burning strip.

Original drawings (not copies of any game's sprites). Run: python3 tools/make_kiln_art.py
"""
import math
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
KILN_OUT = ROOT / "assets" / "art" / "crafting" / "charcoal_kiln.png"
CAMP = ROOT / "assets" / "art" / "environment" / "camp"

W, H = 40, 52
BASE = (20, 48)
FIRE = ["8c2a14", "c4461b", "e8792a", "f6b347", "fde08a"]
STONE = ["3e331f", "554c38", "79747a", "8b878e", "b0abb3"]
MORTAR = "2c2416"
OUTLINE = "141210"


def c(h: str, a: int = 255) -> tuple[int, int, int, int]:
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def mix(a: tuple, b: tuple, t: float) -> tuple[int, int, int, int]:
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3)) + (255,)


def hsh(x: int, y: int, s: int = 0) -> float:
    n = (x * 374761393 + y * 668265263 + s * 2147483647) & 0xFFFFFFFF
    n = (n ^ (n >> 13)) * 1274126177 & 0xFFFFFFFF
    return (n & 0xFFFF) / 65535.0


# ---------------------------------------------------------------- the kiln's shape

DOME_TOP, DOME_MID, CX, RX = 14, 31, 20.0, 15.5


def half_width(y: float) -> float:
    """The kiln's half width at row y: a beehive dome over a slightly flared wall."""
    if y < DOME_TOP:
        return 0.0
    if y < DOME_MID:
        k = (DOME_MID - y) / (DOME_MID - DOME_TOP)
        return RX * math.sqrt(max(0.0, 1.0 - k * k))
    return RX + (y - DOME_MID) * 0.12


def in_kiln(x: int, y: int) -> bool:
    return y <= 47 and abs(x + 0.5 - CX) <= half_width(y + 0.5)


def in_chimney(x: int, y: int) -> bool:
    return 22 <= x <= 28 and 4 <= y <= 18 and not (y < 6 and x in (22, 28))


MOUTH_CX, MOUTH_W, MOUTH_TOP, MOUTH_BOT = 20.0, 6.0, 36, 47


def in_mouth(x: int, y: int) -> bool:
    """The arched fire mouth at the front."""
    if y > MOUTH_BOT or y < MOUTH_TOP:
        return False
    dx = x + 0.5 - MOUTH_CX
    spring = MOUTH_TOP + MOUTH_W  # where the arch's curve meets the straight sides
    if y + 0.5 < spring:
        return dx * dx + ((y + 0.5) - spring) ** 2 <= MOUTH_W * MOUTH_W
    return abs(dx) <= MOUTH_W


def stone_at(x: int, y: int, sx: int) -> tuple[bool, float]:
    """(mortar?, stone shade noise) for a stone wall: courses 4 px high, stones 4-7 px wide."""
    course = (y - 2) // 4
    if (y - 2) % 4 == 3:
        return True, 0.0
    off = int(hsh(course, 7, sx) * 6)
    xx = x + off
    k = 0
    edge = 0
    while edge <= xx:
        width = 4 + int(hsh(course, k, sx + 3) * 4)
        if edge + width > xx:
            break
        edge += width
        k += 1
    if xx == edge and edge > 0:
        return True, 0.0
    return False, hsh(course, k, sx + 9)


def kiln_frame(burn: int) -> Image.Image:
    """burn 0: cold; 1-3: burning flicker frames."""
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = img.load()
    # ground shadow
    for y in range(44, 51):
        for x in range(W):
            dx, dy = (x + 0.5 - CX) / 19.0, (y + 0.5 - 47.5) / 3.2
            if dx * dx + dy * dy <= 1.0:
                px[x, y] = c("141210", 110)
    glow_at = (MOUTH_CX, 44.0)
    for y in range(H):
        for x in range(W):
            body = in_kiln(x, y)
            chim = in_chimney(x, y)
            if not (body or chim):
                continue
            mortar, n = stone_at(x, y, 1 if chim else 0)
            if chim:
                light = 0.62 - (x - 22) / 6.0 * 0.45
            else:
                hw = max(half_width(y + 0.5), 1.0)
                nx = (x + 0.5 - CX) / hw
                ny = (y - DOME_TOP) / (47 - DOME_TOP)
                light = 0.72 - 0.42 * nx - 0.38 * ny
            light = light * 0.84 + (n - 0.5) * 0.34
            col = c(MORTAR) if mortar else c(STONE[max(0, min(4, int(light * 5)))])
            # soot: the stones above the mouth are blackened
            sd = math.hypot((x + 0.5 - MOUTH_CX) / 7.0, (y + 0.5 - 33.0) / 6.0)
            if body and sd < 1.0 and not mortar:
                col = mix(col, c("1f1910"), 0.55 * (1.0 - sd))
            # the fire lights the stones round the mouth
            if burn and body:
                gd = math.hypot(x + 0.5 - glow_at[0], (y + 0.5 - glow_at[1]) * 1.3)
                flick = (0.85, 1.0, 0.7)[burn - 1]
                if gd < 13.0:
                    col = mix(col, c(FIRE[1] if mortar else FIRE[2]), 0.45 * (1.0 - gd / 13.0) * flick)
            px[x, y] = col
    # the chimney's dark opening, and its rim
    for x in range(23, 28):
        px[x, 4] = c(OUTLINE)
        px[x, 5] = c("1f1910")
    for x in (22, 28):
        px[x, 6] = c(STONE[3])
    # the mouth
    for y in range(H):
        for x in range(W):
            if not in_mouth(x, y):
                continue
            depth = (y - MOUTH_TOP) / (MOUTH_BOT - MOUTH_TOP)
            dx = abs(x + 0.5 - MOUTH_CX) / MOUTH_W
            if burn == 0:
                col = c("1f1910") if depth < 0.75 else c("2c2416")
                if y >= 45 and (x + y) % 3 == 0:
                    col = c("3e331f")  # charred logs inside
            else:
                heat = (depth * 0.8 + (1.0 - dx) * 0.6) - 0.35
                heat += (hsh(x, y, burn) - 0.5) * 0.45
                i = max(0, min(4, int(heat * 5)))
                col = c(FIRE[i])
                if depth < 0.18:
                    col = c("1f1910") if burn != 2 else c(FIRE[0])  # the arch's dark top
            px[x, y] = col
    # the arch stones: a lighter ring with a keystone
    for y in range(MOUTH_TOP - 2, MOUTH_BOT + 1):
        for x in range(W):
            if in_mouth(x, y) or not in_kiln(x, y):
                continue
            near = any(in_mouth(x + dx, y + dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1))
            if near:
                px[x, y] = c(STONE[3]) if (x + y) % 4 else c(STONE[2])
                if burn:
                    px[x, y] = mix(px[x, y], c(FIRE[3]), 0.3)
    for x in (19, 20):
        px[x, MOUTH_TOP - 2] = c(STONE[4])
    # a few lumps of charcoal at the mouth
    for (x, y) in ((13, 47), (14, 47), (27, 47), (28, 46), (26, 47)):
        px[x, y] = c("1f1910")
    px[14, 46] = c("554c38")
    px[27, 46] = c("554c38")
    # outline round everything solid
    out = img.copy()
    op = out.load()
    for y in range(H):
        for x in range(W):
            if px[x, y][3] == 255:
                continue
            if px[x, y][3] > 0 and y >= 44:
                pass
            solid = False
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                xx, yy = x + dx, y + dy
                if 0 <= xx < W and 0 <= yy < H and px[xx, yy][3] == 255 and (in_kiln(xx, yy) or in_chimney(xx, yy)):
                    solid = True
            if solid:
                op[x, y] = c(OUTLINE)
    return out


def kiln_sheet() -> Image.Image:
    sheet = Image.new("RGBA", (W * 4, H), (0, 0, 0, 0))
    for f in range(4):
        sheet.paste(kiln_frame(f), (f * W, 0))
    return sheet


# ---------------------------------------------------------------- the bonfire, gone out

def bonfire_out() -> Image.Image:
    src = Image.open(CAMP / "bonfire_burning.png").convert("RGBA").crop((0, 0, 32, 32))
    px = src.load()
    fire = {c(h)[:3] for h in FIRE}
    ash = [c("2c2416"), c("3e331f"), c("554c38"), c("79747a")]
    for y in range(32):
        for x in range(32):
            r, g, b, a = px[x, y]
            if a == 0 or (r, g, b) not in fire:
                continue
            if y < 15:
                px[x, y] = (0, 0, 0, 0)  # the flames are gone
            else:
                lum = (r + g + b) / 765.0
                px[x, y] = ash[min(3, int(lum * 4.2 + hsh(x, y) * 0.8))]
    # clean up leftover flame fringe (dark edge pixels floating above the logs)
    for y in range(15):
        for x in range(32):
            if px[x, y][3] and not any(px[x + dx, y + dy][3] for dx in (-1, 0, 1) for dy in (1, 2)
                                       if 0 <= x + dx < 32 and y + dy < 32 and (dx or dy)):
                px[x, y] = (0, 0, 0, 0)
    for y in range(32):  # and any lone pixel (a spark)
        for x in range(32):
            if px[x, y][3] and not any(px[x + dx, y + dy][3] for dx in (-1, 0, 1) for dy in (-1, 0, 1)
                                       if (dx or dy) and 0 <= x + dx < 32 and 0 <= y + dy < 32):
                px[x, y] = (0, 0, 0, 0)
    return src


def main() -> None:
    KILN_OUT.parent.mkdir(parents=True, exist_ok=True)
    kiln_sheet().save(KILN_OUT)
    bonfire_out().save(CAMP / "bonfire_out.png")
    print("kiln", KILN_OUT.name, "bonfire_out")


if __name__ == "__main__":
    main()
