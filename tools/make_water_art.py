#!/usr/bin/env python3
"""Draws the river's things (our own pixel art): assets/art/water/bridge.png (decks, beams, posts: see Bridge.draw),
leaves.png (5x5 leaves drifting by), and the bag icons home_bridge_deck.png and rowboat.png in assets/art/items/.
Run: python3 tools/make_water_art.py, then --import."""
from pathlib import Path
import random
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/art/water"


def c(h, a=255):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (a,)


GAP, DARK, MID, LIGHT, TOP, NAIL = map(c, ("1d1611", "4a3524", "674b31", "7f6040", "97764f", "2b2622"))


def deck(v):
    """Four boards laid across a way that runs east-west (each stands upright on the tile)."""
    r = random.Random(40 + v)
    im = Image.new("RGBA", (16, 16), MID)
    p = im.load()
    for b in range(4):
        base = r.choice([MID, MID, LIGHT, c("5b412b")])
        for x in range(b * 4, b * 4 + 4):
            for y in range(16):
                p[x, y] = GAP if x == b * 4 + 3 else base
        for y in range(16):
            p[b * 4, y] = tuple(min(255, k + 16) for k in base[:3]) + (255,)
        for _ in range(3):  # grain
            y0, n, x = r.randrange(16), r.randrange(3, 8), b * 4 + r.randrange(0, 3)
            for y in range(y0, min(16, y0 + n)):
                p[x, y] = tuple(k - 14 for k in base[:3]) + (255,)
        if r.random() < 0.3:
            y = r.randrange(3, 13)
            p[b * 4 + 1, y] = DARK
            p[b * 4 + 1, y + 1] = DARK
        for y in (1, 13):
            p[b * 4 + 1, y] = NAIL
    if v == 3:  # a worn board end
        p[6, 0] = p[5, 0] = GAP
    return im


def bridge():
    im = Image.new("RGBA", (64, 52), (0, 0, 0, 0))
    for v in range(4):
        d = deck(v)
        im.paste(d, (v * 16, 0))
        im.paste(d.transpose(Image.ROTATE_270), (v * 16, 16))
    p = im.load()
    for x in range(16):  # the far beam
        for y, k in enumerate((TOP, LIGHT, DARK, c("000000", 70))):
            p[x, 32 + y] = k
    for v in range(2):  # the near beam, its shade on the water, posts under it
        for x in range(16):
            for y, k in enumerate((TOP, LIGHT, MID, DARK, GAP)):
                p[v * 16 + x, 36 + y] = k
            for y in range(5, 9):
                p[v * 16 + x, 36 + y] = c("0a1214", 150 - (y - 5) * 30)
        if (v == 0):
            p[7, 37] = p[8, 38] = DARK
    for x in range(6, 11):
        for y in range(36, 49):
            k = {6: DARK, 7: LIGHT, 8: MID, 9: MID, 10: GAP}[x]
            p[16 + x, y] = k
        p[16 + x, 36] = TOP
    for x in range(5, 12):  # foam at its foot
        p[16 + x, 49] = c("9fb3b0", 150 if x % 2 else 90)
    for y in range(16):  # beams of a way that runs north-south
        for i in range(2):
            for x, k in enumerate((DARK, TOP, LIGHT, DARK) if i == 0 else (DARK, LIGHT, MID, GAP)):
                p[32 + i * 4 + x, 32 + y] = k
    return im


def leaves():
    kinds = [("6e7d3a", "8d9a4c"), ("8f6a2e", "b58a3d"), ("7d4427", "a35e33"), ("5c6b35", "76853f"), ("9a7a35", "c09c4a"), ("6b4a2b", "86603a")]
    shapes = [["..a..", ".ab..", ".ba..", "a....", "....."], [".....", ".aab.", "aba..", ".....", "....."], ["...a.", "..ab.", ".ab..", ".a...", "....."],
              [".....", "ab...", ".aba.", "...a.", "....."], ["..a..", ".aba.", "..b..", "..a..", "....."], [".....", "..aa.", ".aba.", "aa...", "....."]]
    im = Image.new("RGBA", (30, 5), (0, 0, 0, 0))
    for i, (rows, (a, b)) in enumerate(zip(shapes, kinds)):
        for y, row in enumerate(rows):
            for x, ch in enumerate(row):
                if ch != ".":
                    im.putpixel((i * 5 + x, y), c(a if ch == "a" else b))
    return im


def icon_bridge(sheet):
    im = Image.new("RGBA", (20, 20), (0, 0, 0, 0))
    im.alpha_composite(sheet.crop((0, 0, 16, 11)), (2, 4))
    im.alpha_composite(sheet.crop((16, 36, 32, 46)), (2, 9))
    for y in range(20):  # posts at both ends
        for x0 in (2, 14):
            if 6 <= y <= 17:
                for k, col in enumerate((DARK, LIGHT, MID, GAP)):
                    im.putpixel((x0 + k, y), col)
    return im


def icon_boat():
    boats = Image.open(ROOT / "assets/art/fishing/boat.png").convert("RGBA")
    im = boats.crop((0, 7 * 44, 52, 8 * 44))
    im = im.crop(im.getbbox())
    k = 20 / max(im.size)
    small = im.convert("RGBa").resize((round(im.width * k), round(im.height * k)), Image.LANCZOS).convert("RGBA")
    out = Image.new("RGBA", (20, 20), (0, 0, 0, 0))
    for y in range(small.height):
        for x in range(small.width):
            r, g, b, a = small.getpixel((x, y))
            if a > 110:
                out.putpixel((x + (20 - small.width) // 2, y + (20 - small.height) // 2), (min(255, int(r * 1.15)), min(255, int(g * 1.15)), min(255, int(b * 1.15)), 255))
    return out


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    b = bridge()
    b.save(OUT / "bridge.png")
    leaves().save(OUT / "leaves.png")
    icon_bridge(b).save(ROOT / "assets/art/items/home_bridge_deck.png")
    icon_boat().save(ROOT / "assets/art/items/rowboat.png")
