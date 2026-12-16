"""Tilled-soil tiles for farm plots: assets/art/farming/soil.png (Stardew-style beds).

The soil is a dark, crumbly patch sunk into the ground: no furrow lines and no outline. Open sides
(no tilled neighbour) end in a ragged, rounded edge: a soft shadow just inside the north side (the
patch is lower than the ground), a lighter lip along the south side, and a few loose crumbs past the
edge so it blends into the dirt or grass around it. Sides that touch another tilled tile run on
without an edge, so neighbouring plots merge into one bed.

Atlas of 16px tiles, 16 columns x 8 rows: 4 variants side by side, each 4 columns wide.
Tile for neighbour mask m (N=1, E=2, S=4, W=8: sides that join another tilled tile) and variant v:
column v * 4 + m % 4, row m // 4 (+4 when watered: darker, wetter soil). Colours from the forest
palette (assets/art/environment/forest/SOURCE.md).
Run: python3 tools/make_farm_tiles.py
"""
from pathlib import Path
import math
import random

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/art/farming/soil.png"
T = 16
VARIANTS = 4
CORNER_R = 3.5  # rounding of a corner where two open sides meet


def c(h: str, a: int = 255) -> tuple[int, int, int, int]:
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


DRY = {"base": "3a2516", "dark": "2c2416", "clod": "291d0f", "light": "573928", "lip": "614030",
       "pebble": "635637", "shadow": "1f1910"}
WET = {"base": "291d0f", "dark": "1f1910", "clod": "141210", "light": "3a2516", "lip": "4d311f",
       "pebble": "463c26", "shadow": "141210"}


def ragged(rnd: random.Random) -> list[int]:
    """How far (0-1 px) an open edge reaches in, per pixel along it: a slow random walk."""
    out, v = [], rnd.choice((0, 1))
    for _ in range(T):
        out.append(v)
        r = rnd.random()
        if r < 0.18:
            v = max(0, v - 1)
        elif r > 0.82:
            v = min(1, v + 1)
    return out


def tile(mask: int, pal_hex: dict, variant: int) -> Image.Image:
    pal = {k: c(v) for k, v in pal_hex.items()}
    n, e, s, w = bool(mask & 1), bool(mask & 2), bool(mask & 4), bool(mask & 8)
    rnd = random.Random(variant * 977 + mask * 31 + 7)
    inset = {"n": ragged(rnd), "e": ragged(rnd), "s": ragged(rnd), "w": ragged(rnd)}

    def depth(x: int, y: int) -> float:
        """Pixels from the nearest open edge (negative: outside the patch). Large inside a bed."""
        d = 99.0
        if not n:
            d = min(d, y - inset["n"][x])
        if not s:
            d = min(d, (T - 1 - y) - inset["s"][x])
        if not w:
            d = min(d, x - inset["w"][y])
        if not e:
            d = min(d, (T - 1 - x) - inset["e"][y])
        # Rounded corners where two open sides meet.
        for open_a, open_b, cx, cy in ((n, w, 0, 0), (n, e, T - 1, 0), (s, w, 0, T - 1), (s, e, T - 1, T - 1)):
            if open_a or open_b:
                continue
            ox = cx + (CORNER_R if cx == 0 else -CORNER_R)
            oy = cy + (CORNER_R if cy == 0 else -CORNER_R)
            if (x - ox) * (cx - ox) > 0 and (y - oy) * (cy - oy) > 0:
                d = min(d, CORNER_R + 0.5 - math.hypot(x - ox, y - oy))
        return d

    img = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    px = img.load()
    # Clods: little 2-3 px lumps away from the tile edge (so tiles of a bed join without seams).
    clods = set()
    for _ in range(rnd.randint(4, 6)):
        x0, y0 = rnd.randint(2, T - 4), rnd.randint(2, T - 4)
        clods.add((x0, y0))
        clods.add((x0 + 1, y0))
        if rnd.random() < 0.5:
            clods.add((x0, y0 + 1))
    for y in range(T):
        for x in range(T):
            d = depth(x, y)
            if d < 0:
                # Loose crumbs just past the edge, half see-through so the patch blends in.
                if d >= -1 and rnd.random() < 0.18:
                    px[x, y] = c(pal_hex["base"], 150)
                continue
            col = pal["base"]
            r = rnd.random()
            if r < 0.07:
                col = pal["dark"]
            elif r < 0.12:
                col = pal["light"]
            elif r < 0.13:
                col = pal["pebble"]
            if (x, y) in clods:
                col = pal["clod"]
            elif (x - 1, y + 1) in clods and rnd.random() < 0.7:
                col = pal["light"]  # lit top-left of a lump below-right
            # Edge shading (no outline): shadow under the north side, a lit lip on the south side,
            # a little darker along the east and west sides, broken up so it never reads as a line.
            north = y - inset["n"][x] if not n else 99
            south = (T - 1 - y) - inset["s"][x] if not s else 99
            side = min(x - inset["w"][y] if not w else 99, (T - 1 - x) - inset["e"][y] if not e else 99)
            if north == 0:
                col = pal["shadow"] if rnd.random() < 0.5 else pal["dark"]
            elif north == 1 or (north == 2 and rnd.random() < 0.4):
                col = pal["dark"]
            elif south == 0:
                col = pal["lip"] if rnd.random() < 0.75 else pal["light"]
            elif south == 1 and rnd.random() < 0.3:
                col = pal["light"]
            elif side == 0:
                col = pal["dark"] if rnd.random() < 0.8 else col

            alpha = 255
            if d < 0.5 and north != 0 and rnd.random() < 0.35:
                alpha = 190  # soften the rim a little more
            px[x, y] = (col[0], col[1], col[2], alpha)
    return img


def main() -> None:
    OUT.parent.mkdir(parents=True, exist_ok=True)
    atlas = Image.new("RGBA", (4 * VARIANTS * T, 8 * T), (0, 0, 0, 0))
    for v in range(VARIANTS):
        for mask in range(16):
            x = (v * 4 + mask % 4) * T
            atlas.alpha_composite(tile(mask, DRY, v), (x, (mask // 4) * T))
            atlas.alpha_composite(tile(mask, WET, v), (x, (mask // 4 + 4) * T))
    atlas.save(OUT)
    print(OUT, atlas.size)


if __name__ == "__main__":
    main()
