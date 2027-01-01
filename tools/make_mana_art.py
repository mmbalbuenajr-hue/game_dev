#!/usr/bin/env python3
"""The blue of mana, out of the green the pictures were painted in: the flask in icons.png (here), and what is in the right orb (mana.png: make_action_bar_art.py
turns its green with `blue`). Nothing is painted anew: only the hue turns. Run: python3 tools/make_mana_art.py"""
import colorsys
from pathlib import Path

from PIL import Image

HUD = Path(__file__).resolve().parent.parent / "assets/art/ui/hud/frame"


def blue(im: Image.Image, box: tuple = None) -> Image.Image:
    im = im.convert("RGBA")
    px = im.load()
    x0, y0, x1, y1 = box or (0, 0, *im.size)
    for y in range(y0, y1):
        for x in range(x0, x1):
            r, g, b, a = px[x, y]
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if a and s > 0.25 and 0.17 < h < 0.48:  # the green in it; iron, cork and glass stay
                h = 0.60 + (h - 0.25) * 0.35
                px[x, y] = (*(round(c * 255) for c in colorsys.hsv_to_rgb(h, min(s * 0.92, 1.0), min(v * 1.25, 1.0))), a)
    return im


if __name__ == "__main__":
    sheet = Image.open(HUD / "icons.png")
    blue(sheet, (0, 96, 96, 192)).save(HUD / "icons.png")
