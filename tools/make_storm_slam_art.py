#!/usr/bin/env python3
"""The Storm Slam's pictures (docs/combat.md "Storm Slam"), cut from the OpenArt sheets in assets/art/fx/storm_slam/source
(see SOURCE.md there) at their own pixel size (5 px of the sheet = 1 px of the game) and put into five colours. Black is
see-through; StormSlam draws them additively. bolts.png 6 x (54 x 140), tip at (27, 139); bursts.png 6 x (56 x 44), middle
(28, 24); ground.png 5 x (146 x 96), middle (73, 48): two webs of cracks, two rings, the burnt ground left behind.
Run: python3 tools/make_storm_slam_art.py"""
import random
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent.parent / "assets/art/fx/storm_slam"
PX = 5
INKS = [(38, "14307a"), (80, "2166e8"), (135, "5fb4ff"), (185, "bfe6ff"), (228, "ffffff")]  # from this brightness on
rgb = lambda s: tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


def small(im: Image.Image, w: int, h: int) -> Image.Image:
    """A piece of the sheet as `w` x `h` pixels of the game, in the five colours."""
    a = np.asarray(im.convert("RGB").resize((w, h), Image.BOX)).astype(float)
    lum = a @ np.array([0.25, 0.45, 0.3]) * 1.12
    out = np.zeros((h, w, 4), np.uint8)
    for least, ink in INKS:
        out[lum >= least] = (*rgb(ink), 255)
    return Image.fromarray(out)


def main() -> None:
    bolts = Image.open(HERE / "source/oa_bolts.png").convert("RGB")
    lit = np.asarray(bolts.convert("L")) > 40
    columns = [(57, 161), (296, 386), (502, 689), (766, 931), (996, 1231), (1282, 1515)]
    sheet = Image.new("RGBA", (54 * 6, 140))
    for i, (a, b) in enumerate(columns):
        foot = max(np.nonzero(lit[:720, a:b + 1].any(1))[0])
        tip = a + int(np.nonzero(lit[foot - 6:foot + 1, a:b + 1].any(0))[0].mean())
        sheet.paste(small(bolts.crop((tip - 27 * PX, foot + 1 - 140 * PX, tip + 27 * PX, foot + 1)), 54, 140), (54 * i, 0))
    # (a neighbour's twig at a frame's edge is no part of it)
    sheet.save(HERE / "bolts.png")
    sheet = Image.new("RGBA", (56 * 6, 44))
    for i, (a, b) in enumerate([(62, 161), (202, 462), (483, 737), (766, 995), (1034, 1241), (1313, 1493)]):
        mid = (a + b) // 2
        piece = bolts.crop((mid - 28 * PX, 868 - 24 * PX, mid + 28 * PX, 868 + 20 * PX))
        piece.paste((0, 0, 0), (28 * PX + (b - a) // 2 + 6, 0, 56 * PX, 44 * PX))  # (its neighbours' rays)
        piece.paste((0, 0, 0), (0, 0, max(28 * PX - (b - a) // 2 - 6, 0), 44 * PX))
        sheet.paste(small(piece, 56, 44), (56 * i, 0))
    sheet.save(HERE / "bursts.png")
    ground = Image.open(HERE / "source/oa_ground.png").convert("RGB")
    sheet = Image.new("RGBA", (146 * 5, 96))
    for i, box in enumerate([(31, 92, 724, 420), (803, 92, 1496, 420), (37, 598, 731, 915), (809, 598, 1502, 915)]):
        mx, my = (box[0] + box[2]) // 2, (box[1] + box[3]) // 2
        tall = 4.12  # px of the sheet for one of the game: the game's circles are 0.6 as deep as wide, the sheet's 0.5
        sheet.paste(small(ground.crop((mx - 73 * PX, int(my - 48 * tall), mx + 73 * PX, int(my + 48 * tall))), 146, 96), (146 * i, 0))
    web = np.asarray(sheet.crop((0, 0, 146, 96)))
    burnt = np.zeros((96, 146, 4), np.uint8)
    rng = random.Random(5)
    for y in range(96):
        for x in range(146):
            d = ((x - 73) / 69) ** 2 + ((y - 48) / 41) ** 2
            if web[y, x, 3] and web[y, x, 2] >= 230 and d < 1:
                burnt[y, x] = (*rgb("140d0c"), 235)
            elif d < 0.5 and rng.random() < 0.62 * (1 - d / 0.5):
                burnt[y, x] = (*rgb("1d1412"), 120)
    sheet.paste(Image.fromarray(burnt), (146 * 4, 0))
    sheet.save(HERE / "ground.png")


if __name__ == "__main__":
    main()
