#!/usr/bin/env python3
"""Draws the starter item icons into assets/art/items/ (16x16 hand-built pixel art; outlines added
automatically) and cuts material icons out of the existing forest art.

Colours: the shared forest palette for wood, metal and materials, the peasant's own colours for
his clothes (so the hood/tunic/trousers/boots icons match what he wears).

Run: python3 tools/make_item_icons.py
"""
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/art/items"
FOREST = ROOT / "assets/art/environment/forest"
OUTLINE = (20, 18, 16, 255)


def c(h: str) -> tuple[int, int, int, int]:
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


WOOD_D, WOOD, WOOD_L = c("573928"), c("824b39"), c("a07368")
METAL_D, METAL, METAL_L = c("79747a"), c("8b878e"), c("b0abb3")
LINEN_D, LINEN, LINEN_L = c("887754"), c("988056"), c("b0abb3")
HOOD_D, HOOD, HOOD_L = c("3f3e3d"), c("424241"), c("65645c")
TUNIC_D, TUNIC, TUNIC_L = c("42322b"), c("47362f"), c("644d46")
ROPE = c("92784b")
TROUSER_D, TROUSER = c("2c2416"), c("3a2516")
LEATHER_D, LEATHER, LEATHER_L = c("4d311f"), c("614030"), c("824b39")


def outlined(img: Image.Image) -> Image.Image:
    """Adds a 1px dark outline around every opaque shape."""
    src = img.load()
    out = img.copy()
    dst = out.load()
    w, h = img.size
    for y in range(h):
        for x in range(w):
            if src[x, y][3] == 0 and any(
                    0 <= x + dx < w and 0 <= y + dy < h and src[x + dx, y + dy][3] > 0 and src[x + dx, y + dy] != OUTLINE
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                dst[x, y] = OUTLINE
    return out


def canvas() -> tuple[Image.Image, ImageDraw.ImageDraw]:
    img = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def handle(d: ImageDraw.ImageDraw, x0: int, y0: int, x1: int, y1: int) -> None:
    d.line([(x0, y0), (x1, y1)], fill=WOOD, width=1)
    d.line([(x0 + 1, y0), (x1 + 1, y1)], fill=WOOD_D, width=1)


def axe() -> Image.Image:
    img, d = canvas()
    handle(d, 2, 14, 10, 6)
    d.polygon([(9, 3), (12, 1), (14, 3), (14, 7), (12, 9), (10, 7)], fill=METAL)
    d.line([(13, 2), (14, 3), (14, 6)], fill=METAL_L)
    d.line([(10, 7), (12, 9)], fill=METAL_D)
    d.point([(10, 5), (11, 4)], fill=WOOD_D)
    return outlined(img)


def pickaxe() -> Image.Image:
    img, d = canvas()
    handle(d, 2, 14, 10, 6)
    d.line([(4, 4), (6, 3), (9, 3), (11, 4), (13, 6), (14, 8), (14, 10)], fill=METAL, width=2)
    d.line([(5, 3), (9, 2), (12, 4)], fill=METAL_L)
    d.point([(13, 11), (3, 5)], fill=METAL_D)
    return outlined(img)


def hoe() -> Image.Image:
    img, d = canvas()
    handle(d, 1, 14, 10, 5)
    # metal collar at the top of the handle, then a flat blade hanging straight down (a "7")
    d.rectangle([10, 2, 13, 4], fill=METAL_D)
    d.polygon([(12, 4), (14, 4), (15, 11), (12, 11)], fill=METAL)
    d.line([(14, 5), (15, 10)], fill=METAL_L)
    d.line([(12, 11), (15, 11)], fill=METAL_L)
    d.line([(10, 2), (13, 2)], fill=METAL)
    return outlined(img)


def shovel() -> Image.Image:
    img, d = canvas()
    # T grip at the bottom-left end (where the hand holds it), the shaft, then a spade blade at the
    # far end, pointing up-right along the shaft.
    d.line([(1, 12), (3, 14)], fill=WOOD_D)
    handle(d, 2, 13, 8, 7)
    d.polygon([(8, 4), (11, 1), (14, 1), (14, 4), (11, 7)], fill=METAL)
    d.line([(11, 1), (14, 1), (14, 4)], fill=METAL_L)
    d.line([(8, 4), (11, 7)], fill=METAL_D)
    d.point([(9, 5), (10, 6)], fill=METAL_D)
    return outlined(img)


def club() -> Image.Image:
    img, d = canvas()
    d.line([(2, 14), (6, 10)], fill=WOOD, width=2)
    d.polygon([(5, 9), (10, 3), (13, 2), (14, 4), (13, 7), (7, 12)], fill=WOOD)
    d.line([(10, 4), (12, 3)], fill=WOOD_L)
    d.line([(7, 11), (13, 6)], fill=WOOD_D)
    d.point([(9, 7), (11, 5)], fill=WOOD_D)
    return outlined(img)


def buckler() -> Image.Image:
    img, d = canvas()
    d.ellipse([1, 1, 14, 14], fill=WOOD)
    for x in (4, 8, 12):
        d.line([(x, 2), (x, 13)], fill=WOOD_D)
    d.ellipse([1, 1, 14, 14], outline=METAL_D)
    d.arc([1, 1, 14, 14], 190, 280, fill=METAL_L)
    d.rectangle([6, 6, 9, 9], fill=METAL)
    d.point([(6, 6), (7, 6)], fill=METAL_L)
    return outlined(img)


def buckler_held() -> Image.Image:
    """Smaller buckler for the hand (the 16px icon is too big next to the 27px character)."""
    img = Image.new("RGBA", (10, 10), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([1, 1, 8, 8], fill=WOOD)
    d.line([(4, 2), (4, 7)], fill=WOOD_D)
    d.ellipse([1, 1, 8, 8], outline=METAL_D)
    d.arc([1, 1, 8, 8], 190, 280, fill=METAL_L)
    d.rectangle([4, 4, 5, 5], fill=METAL)
    return outlined(img)


def hand_wraps() -> Image.Image:
    img, d = canvas()
    for ox in (1, 8):
        d.rounded_rectangle([ox, 3, ox + 5, 13], 2, fill=LINEN)
        for y in (5, 8, 11):
            d.line([(ox, y), (ox + 5, y - 1)], fill=LINEN_D)
        d.point([(ox + 1, 4), (ox + 2, 4)], fill=LINEN_L)
    return outlined(img)


def hood() -> Image.Image:
    img, d = canvas()
    d.pieslice([2, 1, 13, 14], 180, 360, fill=HOOD)
    d.rectangle([2, 7, 13, 12], fill=HOOD)
    d.polygon([(2, 12), (13, 12), (14, 14), (1, 14)], fill=HOOD_D)
    d.ellipse([5, 5, 10, 13], fill=c("1f1910"))
    d.arc([2, 1, 13, 14], 200, 300, fill=HOOD_L)
    return outlined(img)


def tunic() -> Image.Image:
    img, d = canvas()
    # body with long sleeves angled down, a V neck and a rope belt
    d.polygon([(5, 1), (10, 1), (13, 3), (15, 9), (13, 10), (12, 7), (12, 14), (3, 14), (3, 7), (2, 10), (0, 9),
               (2, 3)], fill=TUNIC)
    d.polygon([(6, 1), (9, 1), (7, 4)], fill=c("1f1910"))
    d.line([(3, 9), (12, 9)], fill=ROPE)
    d.point([(8, 10), (8, 11)], fill=ROPE)
    d.line([(4, 2), (1, 8)], fill=TUNIC_L)
    d.line([(4, 10), (4, 13)], fill=TUNIC_L)
    d.line([(11, 4), (11, 13)], fill=TUNIC_D)
    return outlined(img)


def trousers() -> Image.Image:
    img, d = canvas()
    d.rectangle([3, 1, 12, 6], fill=TROUSER)
    d.polygon([(3, 6), (7, 6), (6, 14), (3, 14)], fill=TROUSER)
    d.polygon([(8, 6), (12, 6), (12, 14), (9, 14)], fill=TROUSER)
    d.line([(3, 2), (12, 2)], fill=ROPE)
    d.line([(4, 4), (4, 13)], fill=c("4d311f"))
    d.rectangle([10, 9, 11, 11], fill=TUNIC_L)  # patch
    d.line([(7, 3), (7, 6)], fill=TROUSER_D)
    return outlined(img)


def boots() -> Image.Image:
    img, d = canvas()
    for ox in (1, 8):
        d.rectangle([ox + 1, 2, ox + 4, 10], fill=LEATHER)
        d.polygon([(ox + 1, 10), (ox + 6, 10), (ox + 6, 13), (ox + 1, 13)], fill=LEATHER)
        d.line([(ox + 1, 13), (ox + 6, 13)], fill=LEATHER_D)
        d.line([(ox + 2, 3), (ox + 2, 9)], fill=LEATHER_L)
        d.line([(ox + 1, 4), (ox + 4, 4)], fill=LEATHER_D)
    return outlined(img)


def logs() -> Image.Image:
    img, d = canvas()
    for y0, x0 in ((8, 1), (3, 4)):
        d.rectangle([x0 + 2, y0, x0 + 11, y0 + 4], fill=WOOD)
        d.line([(x0 + 2, y0 + 4), (x0 + 11, y0 + 4)], fill=WOOD_D)
        d.line([(x0 + 3, y0 + 1), (x0 + 9, y0 + 1)], fill=WOOD_L)
        d.ellipse([x0 + 9, y0, x0 + 13, y0 + 4], fill=c("af7f73"))
        d.point((x0 + 11, y0 + 2), fill=WOOD)
    return outlined(img)


def crop_art(name: str, box: tuple[int, int, int, int] | None = None) -> Image.Image:
    img = Image.open(FOREST / f"{name}.png").convert("RGBA")
    img = img.crop(box if box else img.getbbox())
    return img.crop(img.getbbox())


ICONS = {
    "axe": axe, "pickaxe": pickaxe, "hoe": hoe, "shovel": shovel, "wooden_club": club, "wooden_buckler": buckler, "hand_wraps": hand_wraps,
    "peasant_hood": hood, "linen_tunic": tunic, "patched_trousers": trousers, "worn_boots": boots, "logs": logs,
    "wooden_buckler_held": buckler_held,
}


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for name, make in ICONS.items():
        make().save(OUT / f"{name}.png")
    crop_art("branch").save(OUT / "sticks.png")
    crop_art("stones", (0, 0, 19, 14)).save(OUT / "stones.png")
    crop_art("mushrooms").save(OUT / "mushrooms.png")
    # preview sheet
    files = sorted(OUT.glob("*.png"))
    sheet = Image.new("RGBA", (len(files) * 28, 28), (40, 44, 48, 255))
    for i, f in enumerate(files):
        im = Image.open(f)
        sheet.alpha_composite(im, (i * 28 + (28 - im.width) // 2, (28 - im.height) // 2))
    sheet.resize((sheet.width * 5, sheet.height * 5), Image.NEAREST).save("/tmp/item_icons.png")
    print("\n".join(f"{f.name} {Image.open(f).size}" for f in files))


if __name__ == "__main__":
    main()
