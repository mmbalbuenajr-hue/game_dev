#!/usr/bin/env python3
"""Tall grass art: assets/art/environment/tall_grass/, cut from the PixelLab sheet
source/tall_grass_pixellab.png (13 cells of 32x32; ids in SOURCE.md).

- tall_grass_<n>.png  38x32 clumps (9): 1-6 plain grass, 7-9 the rare ones (oat heads, plumes, flowers);
                      base on the bottom row, 3px side padding for the wind sway (tall_grass.gdshader)
- stubble_<n>.png     38x32 cut clumps (4)
- grass_bit.png       3x1 cut blade (particles when it's cut)

Run: python3 tools/make_tall_grass_art.py
"""
from pathlib import Path

from PIL import Image

OUT = Path(__file__).resolve().parent.parent / "assets/art/environment/tall_grass"
CELL = 32
PAD = 3
CLUMPS = [0, 1, 2, 5, 6, 7, 3, 4, 8]  # sheet cells: plain ones first, then the rare ones
STUBBLES = [9, 10, 11, 12]


def rgb(h: str) -> tuple[int, int, int]:
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


# In a dense meadow near-black roots read as holes and the blades sink into the floor, so the darks go
# up one step and the lights further, within the forest palette (dark roots, bright tips: depth).
LIFT = {rgb(a): rgb(b) for a, b in {
    "141210": "1f1910", "1f1910": "2c2416", "291d0f": "332c1c", "2c2416": "3e331f", "332c1c": "463c26",
    "3e331f": "514428", "463c26": "67522b", "514428": "756138", "554c38": "756138", "635637": "876e3f",
    "6c5f42": "92784b", "7f6e48": "988056", "887754": "988056"}.items()}


def cut(sheet: Image.Image, cell: int) -> Image.Image:
    part = sheet.crop((cell * CELL, 0, (cell + 1) * CELL, CELL))
    box = part.getbbox()
    part = part.crop(box)
    px = part.load()
    for y in range(part.height):
        for x in range(part.width):
            if px[x, y][3]:
                px[x, y] = LIFT.get(px[x, y][:3], px[x, y][:3]) + (255,)
    for up, inset in enumerate((4, 2, 1)):  # round off the flat base, so a clump grows out of the ground
        y = part.height - 1 - up
        row = [x for x in range(part.width) if px[x, y][3]]
        for x in row:
            if x - row[0] < inset or row[-1] - x < inset or (up == 0 and (x * 7) % 5 < 2):
                px[x, y] = (0, 0, 0, 0)
    img = Image.new("RGBA", (CELL + PAD * 2, CELL), (0, 0, 0, 0))
    img.alpha_composite(part, ((img.width - part.width) // 2, CELL - part.height))
    return img


def main() -> None:
    sheet = Image.open(OUT / "source/tall_grass_pixellab.png").convert("RGBA")
    for n, cell in enumerate(CLUMPS):
        cut(sheet, cell).save(OUT / f"tall_grass_{n + 1}.png")
    for n, cell in enumerate(STUBBLES):
        cut(sheet, cell).save(OUT / f"stubble_{n + 1}.png")
    bit = Image.new("RGBA", (3, 1))
    for x, h in enumerate(("67522b", "876e3f", "988056")):
        bit.putpixel((x, 0), rgb(h) + (255,))
    bit.save(OUT / "grass_bit.png")


if __name__ == "__main__":
    main()
