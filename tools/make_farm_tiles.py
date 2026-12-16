"""Tilled-soil tiles for farm plots: assets/art/farming/soil.png.

A 4x8 atlas of 16px tiles. Columns/rows 0-3 are dry soil, rows 4-7 the same watered (darker).
Tile index = neighbour mask N=1, E=2, S=4, W=8 (which sides join another tilled tile): column
mask % 4, row mask // 4 (+4 when watered). Sides with no neighbour get a dark rim and rounded
corners, so neighbouring plots merge into one bed. Colours from the forest palette.
Run: python3 tools/make_farm_tiles.py
"""
from pathlib import Path
import random

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/art/farming/soil.png"
T = 16


def c(h: str) -> tuple[int, int, int, int]:
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


DRY = {"base": c("4d311f"), "furrow": c("3a2516"), "ridge": c("614030"), "rim": c("2c2416"), "speck": c("573928")}
WET = {"base": c("3a2516"), "furrow": c("1f1910"), "ridge": c("4d311f"), "rim": c("141210"), "speck": c("291d0f")}


def tile(mask: int, pal: dict) -> Image.Image:
    img = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    px = img.load()
    n, e, s, w = bool(mask & 1), bool(mask & 2), bool(mask & 4), bool(mask & 8)
    rnd = random.Random(1234)  # same speckles on every tile, so beds tile seamlessly
    for y in range(T):
        for x in range(T):
            # Furrows: rows running across the bed, every 4px (dark groove, lit ridge above it).
            col = pal["base"]
            if y % 4 == 3:
                col = pal["furrow"]
            elif y % 4 == 2:
                col = pal["ridge"]
            if rnd.random() < 0.08 and y % 4 != 3:
                col = pal["speck"]
            px[x, y] = col
    # Open sides: a rim of darker soil; corners between two open sides are rounded off.
    for i in range(T):
        if not n:
            px[i, 0] = pal["rim"]
        if not s:
            px[i, T - 1] = pal["rim"]
        if not w:
            px[0, i] = pal["rim"]
        if not e:
            px[T - 1, i] = pal["rim"]
    for (open_a, open_b, cx, cy) in ((n, w, 0, 0), (n, e, T - 1, 0), (s, w, 0, T - 1), (s, e, T - 1, T - 1)):
        if not open_a and not open_b:
            px[cx, cy] = (0, 0, 0, 0)
            dx, dy = (1 if cx == 0 else -1), (1 if cy == 0 else -1)
            px[cx + dx, cy] = pal["rim"]
            px[cx, cy + dy] = pal["rim"]
    return img


def main() -> None:
    OUT.parent.mkdir(parents=True, exist_ok=True)
    atlas = Image.new("RGBA", (4 * T, 8 * T), (0, 0, 0, 0))
    for mask in range(16):
        atlas.alpha_composite(tile(mask, DRY), ((mask % 4) * T, (mask // 4) * T))
        atlas.alpha_composite(tile(mask, WET), ((mask % 4) * T, (mask // 4 + 4) * T))
    atlas.save(OUT)
    print(OUT, atlas.size)


if __name__ == "__main__":
    main()
