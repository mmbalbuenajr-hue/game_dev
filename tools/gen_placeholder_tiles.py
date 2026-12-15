"""Generate the temporary 16x16 environment atlas (placeholder art, replace with PixelLab tiles later).

Usage: python3 tools/gen_placeholder_tiles.py
Writes assets/art/tilesets/placeholder/placeholder_tiles.png (one row of 16x16 tiles).
Column order must match tools/build_prototype_scenes.gd (TILE_* constants).
"""
import random
from pathlib import Path

from PIL import Image, ImageDraw

T = 16
OUT = Path(__file__).resolve().parent.parent / "assets/art/tilesets/placeholder/placeholder_tiles.png"
rng = random.Random(7)

TILES = [
    "grass_a", "grass_b", "grass_tuft", "dirt", "stone_floor", "stone_floor_cracked",
    "water", "wall_top", "wall_face", "rock", "bush", "stump",
]


def noise_fill(img, palette, weights):
    px = img.load()
    for y in range(T):
        for x in range(T):
            px[x, y] = rng.choices(palette, weights)[0]


def grass(variant):
    img = Image.new("RGBA", (T, T))
    noise_fill(img, [(38, 58, 40), (44, 66, 44), (33, 51, 36), (52, 74, 48)], [5, 4, 3, 1])
    d = ImageDraw.Draw(img)
    blades = 3 if variant == 0 else 5
    for _ in range(blades):
        x, y = rng.randrange(1, 15), rng.randrange(2, 15)
        d.line([(x, y), (x, y - 1)], fill=(64, 90, 56))
    if variant == 2:
        for _ in range(3):
            x, y = rng.randrange(2, 14), rng.randrange(3, 14)
            d.line([(x - 1, y), (x, y - 2), (x + 1, y)], fill=(74, 102, 62))
        d.point((rng.randrange(3, 13), rng.randrange(3, 13)), fill=(150, 130, 90))
    return img


def dirt():
    img = Image.new("RGBA", (T, T))
    noise_fill(img, [(70, 56, 42), (62, 49, 37), (78, 63, 47), (55, 43, 33)], [5, 4, 2, 1])
    d = ImageDraw.Draw(img)
    for _ in range(3):
        d.point((rng.randrange(T), rng.randrange(T)), fill=(96, 82, 64))
    return img


def stone_floor(cracked):
    img = Image.new("RGBA", (T, T), (58, 60, 64))
    noise_fill(img, [(58, 60, 64), (63, 65, 70), (52, 54, 58)], [5, 3, 2])
    d = ImageDraw.Draw(img)
    grout = (36, 37, 40)
    d.line([(0, 7), (15, 7)], fill=grout)
    d.line([(0, 15), (15, 15)], fill=grout)
    d.line([(5, 0), (5, 7)], fill=grout)
    d.line([(11, 8), (11, 15)], fill=grout)
    d.line([(0, 0), (15, 0)], fill=(70, 72, 77))
    if cracked:
        d.line([(2, 10), (5, 12), (7, 11), (9, 14)], fill=grout)
        d.point((13, 3), fill=(46, 66, 46))
        d.point((14, 4), fill=(46, 66, 46))
    return img


def water():
    img = Image.new("RGBA", (T, T))
    noise_fill(img, [(28, 44, 58), (32, 50, 66), (24, 38, 52)], [5, 3, 2])
    d = ImageDraw.Draw(img)
    for _ in range(2):
        x, y = rng.randrange(1, 11), rng.randrange(2, 14)
        d.line([(x, y), (x + 3, y)], fill=(58, 84, 104))
    return img


def wall_top():
    img = Image.new("RGBA", (T, T))
    noise_fill(img, [(84, 84, 88), (90, 90, 95), (76, 76, 80)], [5, 3, 2])
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 15, 15], outline=(60, 60, 64))
    d.line([(1, 1), (14, 1)], fill=(104, 104, 110))
    return img


def wall_face():
    img = Image.new("RGBA", (T, T), (60, 58, 62))
    d = ImageDraw.Draw(img)
    brick = [(70, 67, 72), (66, 63, 68), (74, 71, 76)]
    mortar = (36, 34, 38)
    for row, y in enumerate((0, 5, 10)):
        off = 0 if row % 2 == 0 else 4
        for x in range(-8 + off, T, 8):
            d.rectangle([x, y, x + 7, y + 4], fill=rng.choice(brick), outline=mortar)
    d.line([(0, 15), (15, 15)], fill=(28, 27, 30))
    return img


def rock():
    img = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([2, 9, 14, 15], fill=(0, 0, 0, 70))
    d.polygon([(3, 12), (4, 6), (8, 3), (12, 5), (13, 11), (9, 13)], fill=(92, 92, 98), outline=(40, 40, 44))
    d.line([(5, 6), (8, 4)], fill=(124, 124, 130))
    d.line([(9, 9), (12, 10)], fill=(70, 70, 76))
    return img


def bush():
    img = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([2, 10, 14, 15], fill=(0, 0, 0, 70))
    d.ellipse([1, 4, 10, 13], fill=(34, 62, 38), outline=(18, 32, 22))
    d.ellipse([6, 2, 15, 12], fill=(40, 72, 44), outline=(18, 32, 22))
    d.point((5, 7), fill=(64, 100, 62))
    d.point((10, 5), fill=(64, 100, 62))
    d.point((8, 9), fill=(120, 40, 44))
    return img


def stump():
    img = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([2, 10, 14, 15], fill=(0, 0, 0, 70))
    d.rectangle([4, 6, 11, 13], fill=(78, 56, 38), outline=(36, 24, 16))
    d.ellipse([4, 3, 11, 8], fill=(120, 92, 62), outline=(36, 24, 16))
    d.point((7, 5), fill=(84, 62, 42))
    return img


def main():
    makers = [
        lambda: grass(0), lambda: grass(1), lambda: grass(2), dirt,
        lambda: stone_floor(False), lambda: stone_floor(True), water,
        wall_top, wall_face, rock, bush, stump,
    ]
    atlas = Image.new("RGBA", (T * len(makers), T), (0, 0, 0, 0))
    for i, make in enumerate(makers):
        atlas.paste(make(), (i * T, 0))
    OUT.parent.mkdir(parents=True, exist_ok=True)
    atlas.save(OUT)
    print(f"Wrote {OUT} ({len(makers)} tiles: {', '.join(TILES)})")


if __name__ == "__main__":
    main()
