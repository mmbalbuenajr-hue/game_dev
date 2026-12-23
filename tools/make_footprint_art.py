"""Footprint art for the footprint trail (game/weather/footprints.gd).

  assets/art/fx/footprints/boot.png   a boot print seen from above: 8 headings down (east first,
                                      clockwise), left foot / right foot across, 11x11 cells, the print
                                      centred. White: the game tints it (dust when dry, dark mud when
                                      wet). Full alpha where the sole and heel press in, half on
                                      their rims, so a faint print loses its rims first.

Run: python3 tools/make_footprint_art.py
"""
import math
from pathlib import Path

from PIL import Image

OUT = Path(__file__).resolve().parent.parent / "assets" / "art" / "fx" / "footprints"
CELL = 11
FORESHORTEN = 0.8  # the low top-down view squashes north-south distances


def press(u: float, v: float, foot: int) -> float:
    """How deep the boot presses at (u along the step, v across it): sole and heel, 0 outside."""
    v = v * (1 if foot == 0 else -1) - 0.25  # the inner edge of each boot is a little straighter
    sole = ((u - 1.4) / 2.9) ** 2 + (v / 1.75) ** 2
    heel = ((u + 2.7) / 1.3) ** 2 + (v / 1.4) ** 2
    d = min(sole, heel)
    if d <= 0.55:
        return 1.0
    if d <= 1.0:
        return 0.5
    return 0.0


def print_cell(direction: int, foot: int) -> Image.Image:
    img = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    px = img.load()
    a = direction * math.pi / 4.0
    ca, sa = math.cos(a), math.sin(a)
    c = CELL / 2.0
    for y in range(CELL):
        for x in range(CELL):
            sx, sy = x + 0.5 - c, (y + 0.5 - c) / FORESHORTEN
            u, v = sx * ca + sy * sa, -sx * sa + sy * ca
            p = press(u, v, foot)
            if p > 0.0:
                px[x, y] = (255, 255, 255, int(255 * p))
    return img


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    sheet = Image.new("RGBA", (CELL * 2, CELL * 8), (0, 0, 0, 0))
    for d in range(8):
        for f in range(2):
            sheet.paste(print_cell(d, f), (f * CELL, d * CELL))
    sheet.save(OUT / "boot.png")
    print("boot", sheet.size)


if __name__ == "__main__":
    main()
