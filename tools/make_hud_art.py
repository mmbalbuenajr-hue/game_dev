"""Pixel-art pieces of the Diablo-style bottom bar: assets/art/ui/hud/.

- bar.png         iron backplate behind the 10 hotbar slots, brass trim, rivets
- slot.png        one slot (iron bevel, dark recess); slot_selected.png (brass bevel, warm glow)
- orb_frame.png   iron ring with a brass inner rim and a spiked crest (drawn over the orb)
- orb_empty.png   the dark inside of an empty orb
- orb_health.png / orb_stamina.png   the liquid (a full disc; the game shows the part below the level)
- orb_glass.png   highlight and shading of the glass (drawn over the liquid)
- station_panel.png / station_tab.png   plate and title tab of the kiln / bonfire panels (stretched)
- station_arrow.png / station_arrow_full.png   what goes in -> what comes out, empty and glowing

Original drawings in the game's dark gothic mood (lit from the top-left).
Run: python3 tools/make_hud_art.py
"""
from math import atan2, cos, hypot, pi, sin
from pathlib import Path
import random

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/art/ui/hud"

# Layout (must match game/ui/hotbar.gd)
SLOT = 24
GAP = 2
SLOTS = 10
BAR_PAD = 10
BAR_W = SLOTS * SLOT + (SLOTS - 1) * GAP + BAR_PAD * 2
BAR_H = 34
ORB = 58  # frame width
ORB_H = 66  # frame height (ring + crest)
ORB_R = 20  # liquid radius


def c(h: str, a: int = 255) -> tuple[int, int, int, int]:
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


BLACK = c("0a0908")
IRON = [c("1a1816"), c("2b2723"), c("3d3731"), c("564e44"), c("776c5c")]  # dark -> light
BRASS = [c("3e2d14"), c("6a4f24"), c("9a7638"), c("c9a35e"), c("ecd08f")]
RECESS = [c("0c0a09"), c("15120f"), c("1d1915")]
LIQUIDS = {
    "health": [c("2a0505"), c("5a0b0b"), c("8e1515"), c("c02a22"), c("ee5a40")],
    "stamina": [c("08200c"), c("12401a"), c("23692a"), c("3f9a3a"), c("8fd679")],
}


def ramp(colors: list, t: float) -> tuple:
    t = min(max(t, 0.0), 0.999)
    return colors[int(t * len(colors))]


def lit(nx: float, ny: float) -> float:
    """0..1 brightness of a surface facing (nx, ny) with light from the top-left."""
    lx, ly = -0.7071, -0.7071
    return 0.5 + 0.5 * (nx * lx + ny * ly)


def bar() -> Image.Image:
    img = Image.new("RGBA", (BAR_W, BAR_H), (0, 0, 0, 0))
    px = img.load()
    rnd = random.Random(7)
    for y in range(BAR_H):
        for x in range(BAR_W):
            if y in (0, BAR_H - 1) or x in (0, BAR_W - 1):
                px[x, y] = BLACK
            elif y in (1, 2):  # brass top trim
                px[x, y] = BRASS[3] if y == 1 else BRASS[1]
            elif y in (BAR_H - 3, BAR_H - 2):  # brass bottom trim
                px[x, y] = BRASS[2] if y == BAR_H - 3 else BRASS[0]
            elif y == 3 or y == BAR_H - 4:
                px[x, y] = BLACK
            else:
                # iron plate, slightly lighter at the top, with a little grain
                t = 0.55 - (y - 4) / (BAR_H - 8) * 0.35 + rnd.uniform(-0.06, 0.06)
                px[x, y] = ramp(IRON[:4], t)
    # rivets along the trims
    for x in range(6, BAR_W - 4, 26):
        for y in (BAR_H // 2,):
            pass
    for x in range(5, BAR_W - 5, 13):
        px[x, 1] = BRASS[4]
        px[x, BAR_H - 3] = BRASS[3]
    # end caps (under the orbs)
    for y in range(4, BAR_H - 4):
        for x in (1, 2, BAR_W - 3, BAR_W - 2):
            px[x, y] = IRON[3] if x < BAR_W // 2 else IRON[1]
    return img


def slot(selected: bool) -> Image.Image:
    img = Image.new("RGBA", (SLOT, SLOT), (0, 0, 0, 0))
    px = img.load()
    rim = BRASS if selected else IRON
    for y in range(SLOT):
        for x in range(SLOT):
            edge = min(x, y, SLOT - 1 - x, SLOT - 1 - y)
            if edge == 0:
                px[x, y] = BLACK
            elif edge in (1, 2):
                # bevel: light on the top/left, dark on the bottom/right
                top_left = (x - edge == 0 or y - edge == 0) and not (SLOT - 1 - x == edge or SLOT - 1 - y == edge)
                if edge == 1:
                    px[x, y] = rim[4] if top_left else rim[1]
                else:
                    px[x, y] = rim[3] if top_left else rim[2]
            elif edge == 3:
                px[x, y] = BLACK
            else:
                # recess: darker toward the middle
                d = hypot(x - (SLOT - 1) / 2, y - (SLOT - 1) / 2) / (SLOT / 2)
                col = ramp(RECESS, d)
                if selected:
                    glow = max(0.0, 1.0 - (edge - 4) / 5)  # warm glow inside the rim
                    col = tuple(int(col[i] + (c("8a5a20")[i] - col[i]) * glow * 0.55) for i in range(3)) + (255,)
                px[x, y] = col
    if selected:  # corner sparks
        for (x, y) in ((1, 1), (SLOT - 2, 1), (1, SLOT - 2), (SLOT - 2, SLOT - 2)):
            px[x, y] = BRASS[4]
    return img


def orb_frame() -> Image.Image:
    img = Image.new("RGBA", (ORB, ORB_H), (0, 0, 0, 0))
    px = img.load()
    cx = (ORB - 1) / 2
    cy = ORB_H - 1 - (ORB - 1) / 2 - 1  # ring at the bottom, the crest above it
    for y in range(ORB_H):
        for x in range(ORB):
            dx, dy = x - cx, y - cy
            r = hypot(dx, dy)
            nx, ny = (dx / r, dy / r) if r else (0, 0)
            if ORB_R - 0.5 <= r < ORB_R + 0.6:
                px[x, y] = BLACK  # inner line against the glass
            elif ORB_R + 0.6 <= r < ORB_R + 2.4:
                px[x, y] = ramp(BRASS[1:], 1.0 - lit(nx, ny))  # brass rim, lit opposite (it is concave)
            elif ORB_R + 2.4 <= r < ORB_R + 3.2:
                px[x, y] = BLACK
            elif ORB_R + 3.2 <= r < ORB_R + 6.6:
                px[x, y] = ramp(IRON[1:], lit(nx, ny))  # iron ring
            elif ORB_R + 6.6 <= r < ORB_R + 7.6:
                px[x, y] = BLACK
    # studs on the ring
    for a in (pi * 0.25, pi * 0.75, pi * 1.25, pi * 1.75, pi):
        sx, sy = cx + cos(a) * (ORB_R + 4.9), cy + sin(a) * (ORB_R + 4.9)
        for yy in range(int(sy) - 1, int(sy) + 2):
            for xx in range(int(sx) - 1, int(sx) + 2):
                d = hypot(xx - sx, yy - sy)
                if d < 1.4:
                    px[xx, yy] = BRASS[4] if (xx < sx and yy < sy) else BRASS[2]
    # spiked crest on top
    top = int(cy - ORB_R - 7)
    for i, (h, w) in enumerate(((7, 2), (10, 3), (7, 2))):
        x0 = int(cx) + (i - 1) * 7
        for yy in range(h):
            half = int(w * (1 - yy / h)) + (1 if yy < h - 1 else 0)
            for xx in range(x0 - half, x0 + half + 1):
                y = top + 2 - yy + (0 if i == 1 else 3)
                if 0 <= y < ORB_H:
                    edge = xx in (x0 - half, x0 + half) or yy == h - 1
                    px[xx, y] = BLACK if edge else (IRON[4] if xx < x0 else IRON[2])
    return img


def disc(colors: list, glow_top: bool) -> Image.Image:
    size = ORB_R * 2
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = img.load()
    rnd = random.Random(3)
    cx = cy = (size - 1) / 2
    for y in range(size):
        for x in range(size):
            dx, dy = x - cx, y - cy
            r = hypot(dx, dy)
            if r > ORB_R - 0.5:
                continue
            # brighter in the middle, darker at the rim and the bottom
            t = 0.75 - (r / ORB_R) * 0.45 - (dy / ORB_R) * 0.2 + rnd.uniform(-0.05, 0.05)
            if glow_top:
                # a swirl of lighter streaks
                swirl = sin(atan2(dy, dx) * 3 + r * 0.45)
                t += 0.08 * swirl
            px[x, y] = ramp(colors, t)
    return img


def orb_glass() -> Image.Image:
    size = ORB_R * 2
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = img.load()
    cx = cy = (size - 1) / 2
    for y in range(size):
        for x in range(size):
            dx, dy = x - cx, y - cy
            r = hypot(dx, dy)
            if r > ORB_R - 0.5:
                continue
            a = 0
            # shading toward the bottom-right edge
            if r > ORB_R - 4 and dx + dy > 0:
                a = int(90 * (r - (ORB_R - 4)) / 4)
                px[x, y] = (0, 0, 0, a)
            # crescent highlight at the top-left
            hx, hy = dx + 6, dy + 7
            if 11 <= hypot(hx, hy) <= 13 and hx < 2 and hy < 2:
                px[x, y] = (255, 245, 225, 150)
            if hypot(dx + 8, dy + 9) < 1.6:
                px[x, y] = (255, 255, 255, 220)
    return img


def station_panel() -> Image.Image:
    """The body of the kiln / bonfire panels, stretched from its 8 px corners: an iron plate like the
    bottom bar's with a thin brass edge and a rivet in each corner."""
    n = 32
    img = Image.new("RGBA", (n, n), BLACK)
    px = img.load()
    for y in range(1, n - 1):
        for x in range(1, n - 1):
            d = min(x, y, n - 1 - x, n - 1 - y)
            tl = x + y < n - 1
            if d == 1:
                px[x, y] = BRASS[3] if tl else BRASS[1]
            elif d == 2:
                px[x, y] = BLACK
            elif d == 3:
                px[x, y] = IRON[3] if tl else IRON[0]
            else:
                px[x, y] = IRON[1]
    for x, y in ((0, 0), (n - 1, 0), (0, n - 1), (n - 1, n - 1)):
        px[x, y] = (0, 0, 0, 0)
    for x, y in ((5, 5), (n - 7, 5), (5, n - 7), (n - 7, n - 7)):
        px[x, y] = BRASS[4]
        px[x + 1, y] = px[x, y + 1] = BRASS[2]
        px[x + 1, y + 1] = BRASS[0]
    return img


def station_tab() -> Image.Image:
    """The title tab on top of the panel (6 px corners), open at the bottom so it joins the plate."""
    w, h = 24, 16
    img = Image.new("RGBA", (w, h), BLACK)
    px = img.load()
    for y in range(1, h):
        for x in range(1, w - 1):
            d = min(x, y, w - 1 - x)
            left = x < w - 1 - x
            if d == 1:
                px[x, y] = BRASS[3] if (left or y == 1) else BRASS[1]
            elif d == 2:
                px[x, y] = BLACK
            elif d == 3:
                px[x, y] = IRON[3] if (left or y == 3) else IRON[0]
            else:
                px[x, y] = IRON[1]
    px[0, 0] = px[w - 1, 0] = (0, 0, 0, 0)
    return img


def station_arrow(full: bool) -> Image.Image:
    """The arrow from what goes in to what comes out: a dark recess, and the glowing fill."""
    rows = ["....#.....", "....##....", "....###...", "########..", "#########.", "#########.", "########..",
            "....###...", "....##....", "....#....."]
    img = Image.new("RGBA", (12, 12), (0, 0, 0, 0))
    px = img.load()
    on = {(x + 1, y + 1) for y, r in enumerate(rows) for x, ch in enumerate(r) if ch == "#"}
    for y in range(12):
        for x in range(12):
            if (x, y) in on:
                if full:
                    px[x, y] = c("f6b347") if (x, y - 1) not in on else c("e8792a") if (x, y + 1) in on else c("c4461b")
                else:
                    px[x, y] = RECESS[0] if (x, y - 1) not in on else RECESS[1]
            elif not full and any((x + dx, y + dy) in on for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                px[x, y] = BLACK if (x, y + 1) in on else IRON[3]
    return img


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    bar().save(OUT / "bar.png")
    slot(False).save(OUT / "slot.png")
    slot(True).save(OUT / "slot_selected.png")
    orb_frame().save(OUT / "orb_frame.png")
    disc([c("070605"), c("0c0a09"), c("110e0c"), c("16120f"), c("1b1612")], False).save(OUT / "orb_empty.png")
    disc(LIQUIDS["health"], True).save(OUT / "orb_health.png")
    disc(LIQUIDS["stamina"], True).save(OUT / "orb_stamina.png")
    orb_glass().save(OUT / "orb_glass.png")
    station_panel().save(OUT / "station_panel.png")
    station_tab().save(OUT / "station_tab.png")
    station_arrow(False).save(OUT / "station_arrow.png")
    station_arrow(True).save(OUT / "station_arrow_full.png")
    print("hud art ->", OUT, "bar", BAR_W, "x", BAR_H)


if __name__ == "__main__":
    main()
