#!/usr/bin/env python3
"""Draws the starter item icons into assets/art/items/ (16x16 hand-built pixel art; outlines added
automatically) and cuts material icons out of the existing forest art.

Colours: the shared forest palette for wood, metal and materials, the peasant's own colours for
his clothes (so the hood/tunic/trousers/boots icons match what he wears).

Run: python3 tools/make_item_icons.py
"""
from pathlib import Path
import sys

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


# Axe, pickaxe and shovel: chunky style (heavy outline, head top-left, handle running down to the
# bottom-right, metal lit from the top-left, two-tone wood). Their in-hand sprites (<id>_held.png) are
# the same pictures mirrored, so the hand holds the handle end at the bottom-left like the other items.
HANDLE, HANDLE_D, HANDLE_END = c("876e3f"), c("614030"), c("a07368")
TOOL_PAL = {"o": OUTLINE, "L": METAL_L, "M": METAL, "D": METAL_D, "w": HANDLE, "d": HANDLE_D, "h": HANDLE_END}

AXE_MAP = [
    "..oo............",
    ".ohwoooooo......",
    "..odLLLLLMo.....",
    ".oooLMMMMDo.....",
    "oLLLLMMMMDo.....",
    "oLMMMMMMDDo.....",
    "oLMMMMowdo......",
    "oLMMMDoowdo.....",
    ".oLMMDo.owdo....",
    "..oLMDo..owdo...",
    "...oLDo...owdo..",
    "....oo.....owdo.",
    "............owdo",
    ".............oo.",
    "................",
    "................",
]


def _from_map(rows: list[str]) -> Image.Image:
    img, _ = canvas()
    px = img.load()
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch != ".":
                px[x, y] = TOOL_PAL[ch]
    return img


def _put(px, x: int, y: int, ch: str) -> None:
    if 1 <= x <= 14 and 1 <= y <= 14:
        px[x, y] = TOOL_PAL[ch]


def _shade(px, mask: set) -> None:
    """Metal lit from the top-left: light on the top/left edges, darker on the bottom/right ones."""
    for x, y in mask:
        top = (x, y - 1) not in mask or (x - 1, y) not in mask
        bot = (x, y + 1) not in mask or (x + 1, y) not in mask
        _put(px, x, y, "L" if top and not bot else ("D" if bot and not top else "M"))


def _handle(px, rows: range) -> None:
    """The handle: a 2px diagonal from the head down to the bottom-right (light left, dark right)."""
    for y in rows:
        _put(px, y + 1, y, "w")
        _put(px, y + 2, y, "d")


def axe() -> Image.Image:
    return _from_map(AXE_MAP)


def pickaxe() -> Image.Image:
    img, _ = canvas()
    px = img.load()
    _handle(px, range(5, 13))
    # The upper pick arm, thick at the eye and tapering to a point; the lower arm is its mirror image
    # across the handle line (x - y = 1).
    upper = {1: range(6, 14), 2: range(4, 12), 3: range(5, 9), 4: [6]}
    mask = set()
    for y, xs in upper.items():
        for x in xs:
            mask |= {(x, y), (y + 1, x - 1)}
    mask |= {(3, 2), (4, 3), (5, 4)}
    _shade(px, mask)
    _put(px, 2, 1, "h")
    _put(px, 3, 1, "w")  # the handle end poking out above the head
    return outlined(img)


def shovel() -> Image.Image:
    img, _ = canvas()
    px = img.load()
    # Positions along the handle (s = x + y) and across it (d = x - y; the handle is d = 1..2).
    half_width = {2: 0.5, 3: 1.5, 4: 2.5, 5: 3.5, 6: 4.0, 7: 4.0, 8: 4.0, 9: 4.0, 10: 3.5, 11: 2.5, 12: 0.5}
    blade = set()
    for y in range(1, 15):
        for x in range(1, 15):
            d, s = x - y, x + y
            if s in half_width and abs(d - 1.5) <= half_width[s]:
                blade.add((x, y))
            elif d in (1, 2) and 13 <= s <= 20:
                _put(px, x, y, "w" if d == 1 else "d")
            elif s in (21, 22) and d in (1 - (s - 20), 2 + (s - 20)):  # grip arms
                _put(px, x, y, "w" if d < 1.5 else "d")
            elif s in (23, 24) and -1 <= d <= 4:  # cross grip
                _put(px, x, y, "w" if s == 23 else "d")
    _shade(px, blade)
    for x, y in blade:  # the pressed ridge down the middle of the blade
        if x - y in (1, 2) and 5 <= x + y <= 10:
            _put(px, x, y, "D")
    return outlined(img)


def mirrored(make):
    return lambda: make().transpose(Image.FLIP_LEFT_RIGHT)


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


def sickle() -> Image.Image:
    """A sickle: wooden grip at the bottom-right, the steel blade hooking up and over to the right,
    its point turned down (the inner edge is the cutting edge)."""
    img, d = canvas()
    handle(d, 13, 14, 9, 10)
    d.line([(9, 10), (8, 9)], fill=METAL_D, width=1)  # ferrule
    blade = [(8, 9), (6, 7), (5, 5), (5, 3), (7, 1), (10, 1), (12, 2), (13, 4)]
    d.line(blade, fill=METAL, width=2)
    d.line([(4, 5), (4, 3), (6, 1)], fill=METAL_L, width=1)  # light on the back of the blade
    d.line([(7, 3), (10, 3)], fill=METAL_D, width=1)  # the inner (cutting) edge in shadow
    d.point([(13, 5), (14, 6)], fill=METAL_L)  # the point
    return outlined(img)


def earthworm() -> Image.Image:
    """A fat earthworm in an S-curl, pink-brown with a pale band (its saddle) and a lit top edge."""
    img, d = canvas()
    body = [(3, 11), (4, 12), (5, 12), (6, 11), (7, 10), (7, 9), (8, 8), (9, 7), (10, 7), (11, 8), (12, 9), (12, 10),
            (11, 11)]
    px = img.load()
    for i, (x, y) in enumerate(body):
        px[x, y] = c("af7f73")
        px[x, y + 1] = c("97695a")  # the underside, in shadow
        if 5 <= i <= 6:
            px[x, y] = c("c38b80")  # the saddle band
            px[x, y + 1] = c("af7f73")
    px[3, 11] = c("c38b80")  # the head end, lit
    px[11, 11] = c("97695a")
    for x, y in [(9, 6), (10, 6), (8, 7)]:
        px[x, y] = c("c38b80")  # light along the top of the curl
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
    """Two short logs: dark bark, pale cut ends with a ring (not pink: reads as wood on the ground)."""
    img, d = canvas()
    bark_d, bark, bark_l = c("4d311f"), c("614030"), c("824b39")
    face, ring, heart = c("c2a873"), c("9c8352"), c("876e3f")
    for x0, y0, length in ((4, 4, 9), (1, 8, 10)):
        d.rectangle([x0, y0, x0 + length - 1, y0 + 4], fill=bark)
        d.line([(x0, y0), (x0 + length - 2, y0)], fill=bark_l)
        d.line([(x0, y0 + 4), (x0 + length - 1, y0 + 4)], fill=bark_d)
        d.point((x0 + 2, y0 + 2), fill=bark_d)
        d.point((x0 + length - 5, y0 + 1), fill=bark_d)
        ex = x0 + length - 2
        d.ellipse([ex, y0, ex + 3, y0 + 4], fill=face)
        d.point((ex + 1, y0 + 1), fill=ring)
        d.point((ex + 2, y0 + 3), fill=ring)
        d.point((ex + 1, y0 + 2), fill=heart)
        d.point((ex + 2, y0 + 2), fill=heart)
    return outlined(img)


def charcoal() -> Image.Image:
    """Three black lumps of charcoal with a cold blue-grey sheen on their facets and the grain of
    the wood still showing."""
    img, d = canvas()
    black, dark, sheen, glint = c("141210"), c("291d0f"), c("554c38"), c("8b878e")
    for (x0, y0, w, h) in ((2, 7, 7, 5), (7, 5, 7, 6), (5, 10, 6, 4)):
        d.rectangle([x0, y0, x0 + w - 1, y0 + h - 1], fill=dark)
        d.line([(x0, y0), (x0 + w - 2, y0)], fill=sheen)  # the lit top facet
        d.point((x0 + 1, y0 + 1), fill=glint)
        for k in range(1, h - 1, 2):
            d.line([(x0 + 2, y0 + k + 1), (x0 + w - 2, y0 + k + 1)], fill=black)  # the grain
        d.point((x0 + w - 1, y0), fill=(0, 0, 0, 0))
    return outlined(img)


def stones() -> Image.Image:
    """Two whole grey stones, lit from the top-left, each with its own outline."""
    img, d = canvas()
    dark, mid, light, shade = c("554c38"), c("8b878e"), c("b0abb3"), c("79747a")
    d.ellipse([7, 3, 14, 10], fill=mid, outline=OUTLINE)     # small stone behind
    d.line([(9, 5), (11, 5)], fill=light)
    d.line([(9, 9), (12, 9)], fill=shade)
    d.ellipse([1, 6, 11, 14], fill=mid, outline=OUTLINE)     # big stone in front
    d.line([(3, 8), (6, 8)], fill=light)
    d.point((3, 9), fill=light)
    d.line([(3, 12), (9, 12)], fill=shade)
    d.line([(4, 13), (8, 13)], fill=dark)
    return outlined(img)


def mushrooms() -> Image.Image:
    """Two forest mushrooms: brown caps, pale stems."""
    img, d = canvas()
    cap, cap_d, cap_l = c("8a5c4c"), c("6d4838"), c("af7f73")
    stem, stem_d = c("c2a873"), c("9c8352")
    d.rectangle([4, 9, 5, 14], fill=stem)                  # tall one
    d.point((5, 14), fill=stem_d)
    d.ellipse([1, 4, 8, 10], fill=cap)
    d.line([(2, 9), (7, 9)], fill=cap_d)
    d.line([(3, 5), (5, 5)], fill=cap_l)
    d.rectangle([11, 11, 12, 14], fill=stem)               # short one
    d.point((12, 14), fill=stem_d)
    d.ellipse([9, 8, 14, 12], fill=cap)
    d.line([(10, 12), (13, 12)], fill=cap_d)
    d.point((11, 9), fill=cap_l)
    return outlined(img)


def sticks() -> Image.Image:
    """A small bundle of dry sticks."""
    img, d = canvas()
    wood, wood_d, wood_l = c("876e3f"), c("614030"), c("a08050")
    d.line([(1, 12), (13, 3)], fill=wood, width=2)
    d.line([(2, 13), (14, 4)], fill=wood_d)
    d.line([(2, 5), (14, 12)], fill=wood_l, width=1)
    d.line([(2, 6), (14, 13)], fill=wood_d)
    d.line([(8, 7), (9, 3)], fill=wood)          # a side twig
    d.point((10, 2), fill=wood_l)
    return outlined(img)


def crop_art(name: str, box: tuple[int, int, int, int] | None = None) -> Image.Image:
    img = Image.open(FOREST / f"{name}.png").convert("RGBA")
    img = img.crop(box if box else img.getbbox())
    return img.crop(img.getbbox())


# ---- Farming: wooden bucket (full / empty / in the hand), carrot seeds, carrot. Same chunky style.
WATER, WATER_L, INSIDE = c("4f6f8f"), c("7d9bb8"), c("291d0f")
STAVE, STAVE_D, STAVE_L = HANDLE, HANDLE_D, c("a08050")
PAPER, PAPER_D, PAPER_L = c("c2a873"), c("9c8352"), c("dcc896")
CARROT, CARROT_D, CARROT_L = c("d07a35"), c("a2552a"), c("e89a52")
LEAF, LEAF_D = c("7f9a3e"), c("4d6328")
FARM_PAL = {"o": OUTLINE, "L": METAL_L, "M": METAL, "D": METAL_D, "b": WATER, "B": WATER_L, "x": INSIDE,
            "w": STAVE, "d": STAVE_D, "h": STAVE_L, "p": PAPER, "P": PAPER_D, "q": PAPER_L,
            "r": CARROT, "R": CARROT_D, "y": CARROT_L, "g": LEAF, "G": LEAF_D}

BUCKET_MAP = [
    "................",
    ".....oooooo.....",
    "....o......o....",
    "...o........o...",
    "..oooooooooooo..",
    ".oMbbbbbbbbbbDo.",
    ".oMBBBBbbbbbbDo.",
    ".oooooooooooooo.",
    "..ohwwwwwwwwdo..",
    "..oLMMMMMMMMDo..",
    "..ohwwwwwwwwdo..",
    "...ohwwwwwwdo...",
    "...oLMMMMMMDo...",
    "...ohwwwwwwdo...",
    "....oooooooo....",
    "................",
]
BUCKET_HELD_MAP = [  # 10x11: hangs from its handle (grip 5,0)
    "...oooo...",
    "..o....o..",
    ".oooooooo.",
    "oMbbbbbbDo",
    "oooooooooo",
    ".ohwwwwdo.",
    ".oLMMMMDo.",
    ".ohwwwwdo.",
    "..ohwwdo..",
    "..oLMMDo..",
    "...oooo...",
]
SEEDS_MAP = [
    "................",
    "....oooooooo....",
    "...oqpqpqpqpo...",
    "...oqqqqqqqqo...",
    "...opppppppPo...",
    "...opppGgpppo...",
    "...oppGgGpPPo...",
    "...opppyrpppo...",
    "...oppprRpPPo...",
    "...opppryRppo...",
    "...oppppRrpPo...",
    "...oppppprpPo...",
    "...opppppppPo...",
    "...oPPPPPPPPo...",
    "....oooooooo....",
    "................",
]
CARROT_MAP = [
    "...........oo...",
    "..........ogGo..",
    "........oogGoo..",
    "......oogGGgGGo.",
    ".......ooGGGoo..",
    "......oyrRGGo...",
    ".....oyrrRRo....",
    "....oyrrrRo.....",
    "...oyrrRRo......",
    "...orrrRo.......",
    "..oyrrRo........",
    "..orRRo.........",
    ".orRo...........",
    ".oRo............",
    "..o.............",
    "................",
]


def _farm_map(rows: list[str], w: int = 16, h: int = 16) -> Image.Image:
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch != ".":
                px[x, y] = FARM_PAL[ch]
    return img


def wooden_bucket() -> Image.Image:
    return _farm_map(BUCKET_MAP)


def wooden_bucket_empty() -> Image.Image:
    return _farm_map([r.replace("b", "x").replace("B", "x") for r in BUCKET_MAP])


def wooden_bucket_held() -> Image.Image:
    return _farm_map(BUCKET_HELD_MAP, 10, 11)


def carrot_seeds() -> Image.Image:
    return _farm_map(SEEDS_MAP)


def carrot() -> Image.Image:
    return _farm_map(CARROT_MAP)


# Torch: upright, a pitch-soaked cloth wrap on a stick with a flame on top (icon), and a smaller
# version for the hand. The flame in the game is also animated (particles + light, HeldLight).
TORCH_PAL = {"o": OUTLINE, "Y": c("fde08a"), "O": c("f6b347"), "R": c("e8792a"), "c": c("887754"),
             "C": c("92784b"), "w": HANDLE, "d": HANDLE_D, "h": HANDLE_END}
TORCH_MAP = [
    "......oo........",
    ".....oYo........",
    ".....oYYo.......",
    "....oYYOo.......",
    "....oYOOOo......",
    "...oYOORROo.....",
    "...oOORRRo......",
    "....oRRRRo......",
    "....occCCo......",
    "....oCCcco......",
    ".....owdo.......",
    ".....owdo.......",
    ".....owdo.......",
    ".....owdo.......",
    ".....ohdo.......",
    "......oo........",
]
TORCH_HELD_MAP = [
    "..oo..",
    ".oYYo.",
    "oYOOYo",
    "oORROo",
    ".oRRo.",
    ".occo.",
    ".oCCo.",
    ".owdo.",
    ".owdo.",
    ".owdo.",
    ".owdo.",
    "..oo..",
]


def _torch_map(rows: list[str]) -> Image.Image:
    img = Image.new("RGBA", (len(rows[0]), len(rows)), (0, 0, 0, 0))
    px = img.load()
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch != ".":
                px[x, y] = TORCH_PAL[ch]
    return img


# ---- Plant fiber (bushes, ferns, grass): a bundle of pale green-tan strands tied with twine.
FIBER_PAL = {"o": OUTLINE, "g": c("8a9a4a"), "G": c("5f6e32"), "y": c("b4b46a"), "r": ROPE, "R": c("6b5634")}
FIBER_MAP = [
    "................",
    "......o...o.....",
    "...o..yo.oy..o..",
    "...yo.gy.yg.oy..",
    "....gogyogGoy...",
    "....oggyggGgo...",
    ".....gGygGgo....",
    ".....oGyggGo....",
    ".....rrRrrRr....",
    ".....RrrRrrR....",
    ".....gGygGgo....",
    "....ogGyggGgo...",
    "....gGgygGgGgo..",
    "...ogG.yg.Gg.o..",
    "...o...o...o....",
    "................",
]


def plant_fiber() -> Image.Image:
    img, _ = canvas()
    px = img.load()
    for y, row in enumerate(FIBER_MAP):
        for x, ch in enumerate(row):
            if ch != ".":
                px[x, y] = FIBER_PAL[ch]
    return img


# Marshwort: a little bundle of pond-side herb, leafy stems with pale violet flowers, tied with twine.
MARSHWORT_PAL = {"o": OUTLINE, "g": c("5a6b3a"), "G": c("6f7f45"), "d": c("3e4a2a"), "v": c("8c8fb0"),
                 "V": c("b8b6d6"), "t": c("92784b"), "T": c("6c5f42")}
MARSHWORT_MAP = [
    "....o..o........",
    "...oVo.oVo..o...",
    "...ovo.ovoooVo..",
    "....oGo.oGovo...",
    "..o..oGooGoo....",
    ".oVo..oGgGo..o..",
    ".ovo.oGggGoooVo.",
    "..oGoogGGgGovo..",
    "...ogGgdGgGgo...",
    "....oogGgdoo....",
    ".....oTttTo.....",
    "......ogdo......",
    "......ogdo......",
    ".....oodgoo.....",
    "......oooo......",
    "................",
]


def marshwort() -> Image.Image:
    img, _ = canvas()
    px = img.load()
    for y, row in enumerate(MARSHWORT_MAP):
        for x, ch in enumerate(row):
            if ch != ".":
                px[x, y] = MARSHWORT_PAL[ch]
    return img


def torch() -> Image.Image:
    return _torch_map(TORCH_MAP)


def torch_held() -> Image.Image:
    return _torch_map(TORCH_HELD_MAP)


# Knight gear (the starting knight: steel sword, round wooden shield with a brass rim, plate armour
# with dark navy cloth). Sword pictures are drawn like the other weapons: grip at the bottom-left,
# tip at the top-right, so the game turns them per facing from the grip.
STEEL_D, STEEL, STEEL_L, STEEL_W = c("5d5a60"), c("8b878e"), c("b0abb3"), c("d6d3d8")
BRASS_D, BRASS, BRASS_L = c("7a5a26"), c("a8823a"), c("d0ac5a")
NAVY_D, NAVY, NAVY_L = c("1c2233"), c("2a3550"), c("3d4c6e")
GRIP_D, GRIP = c("3a2516"), c("614030")
KNIGHT_PAL = {"o": OUTLINE, "s": STEEL_D, "m": STEEL, "l": STEEL_L, "w": STEEL_W, "b": BRASS_D, "B": BRASS,
              "y": BRASS_L, "n": NAVY_D, "N": NAVY, "v": NAVY_L, "g": GRIP_D, "G": GRIP, "W": WOOD, "D": WOOD_D,
              "L": WOOD_L}


def _knight_map(rows: list[str]) -> Image.Image:
    img = Image.new("RGBA", (len(rows[0]), len(rows)), (0, 0, 0, 0))
    px = img.load()
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch != ".":
                px[x, y] = KNIGHT_PAL[ch]
    return img


SWORD_MAP = [
    "............ooo.",
    "...........owlo.",
    "..........owlmo.",
    ".........owlmo..",
    "........owlmo...",
    ".......owlmo....",
    "......owlmo.....",
    "..o..owlmo......",
    ".oyooolmo.......",
    "..obBBmo........",
    "...oGbBo........",
    "..oGgoyo........",
    ".oGgo.o.........",
    "oyBo............",
    ".oo.............",
    "................",
]

SCABBARD_MAP = [
    "............oo..",
    "...........oBbo.",
    "..........oNNbo.",
    ".........oNvNo..",
    "........oNvNo...",
    ".......oNvNo....",
    "......onvNo.....",
    "..o..oBybo......",
    ".oyooonNo.......",
    "..obBBno........",
    "...oGbBo........",
    "..oGgoyo........",
    ".oGgo.o.........",
    "oyBo............",
    ".oo.............",
    "................",
]

SHIELD_MAP = [
    ".....oooooo.....",
    "...ooyBBBBboo...",
    "..oyBLWWWWDBbo..",
    ".oyLWWDWWDWWDbo.",
    ".oBWWDWWDWWDWbo.",
    "oyLWWDWllmWDWWbo",
    "oBWWDWlwlmsDWWbo",
    "oBWWDWlllmsDWWbo",
    "oBWWDWmmmssDWWbo",
    "oBWWDWWssDWWDWbo",
    ".oBWWDWWDWWDWbo.",
    ".obWWDWWDWWDWbo.",
    "..obBWWWDWWBbo..",
    "...oobBBBBboo...",
    ".....oooooo.....",
    "................",
]

SHIELD_HELD_MAP = [
    "...ooooo...",
    "..oyBBBbo..",
    ".oyWWDWWbo.",
    "oyWDlwmDWbo",
    "oBWDlmsDWbo",
    "oBWDmssDWbo",
    "oBWWDsDWWbo",
    ".obWDWDWbo.",
    "..obBBBbo..",
    "...ooooo...",
]

BREASTPLATE_MAP = [
    "................",
    "..ooo.oooo.ooo..",
    ".olmmonnnnommso.",
    "olmmsoNvvNosmmso",
    "olmsolwlmmlosmso",
    "olmsolwlmmmsosso",
    ".oooolllmmmsooo.",
    "....olwlmmmso...",
    "....olllmmsso...",
    "....ollmmmsso...",
    "....oyBBBBBbo...",
    "....onNNvNNno...",
    "....onNNvNNno...",
    ".....oooooooo...",
    "................",
    "................",
]

GREAVES_MAP = [
    "................",
    "...oooooooooo...",
    "...onNNNvNNNo...",
    "...onNNovNNNo...",
    "...olmsoolmso...",
    "...olmsoolmso...",
    "...owlsoowlso...",
    "...olmsoolmso...",
    "...olmsoolmso...",
    "...olmsoolmso...",
    "...olmsoolmso...",
    "..olmmsoolmmso..",
    ".olmmmsoolmmmso.",
    ".oooooo..oooooo.",
    "................",
    "................",
]


def knight_sword() -> Image.Image:
    return _knight_map(SWORD_MAP)


def knight_sword_sheathed() -> Image.Image:
    return _knight_map(SCABBARD_MAP)


def knight_shield() -> Image.Image:
    return _knight_map(SHIELD_MAP)


def knight_shield_held() -> Image.Image:
    return _knight_map(SHIELD_HELD_MAP)


def knight_breastplate() -> Image.Image:
    return _knight_map(BREASTPLATE_MAP)


def knight_greaves() -> Image.Image:
    return _knight_map(GREAVES_MAP)


# ---------------------------------------------------------------- fishing

def fish_icon(length: int, height: int, back: str, side: str, belly: str, light: str, fin: str,
              tail: str = "fork", pattern: str = "", barbels: bool = False, eel: bool = False,
              accent: str = "") -> Image.Image:
    """A fish seen from the side, head to the right, centred on the 16x16 canvas: back / side / belly
    bands, a lit stripe, fins, a forked or round tail, an eye, and a pattern (spots, bars, scales,
    plates, moss, glow) that tells the species apart."""
    img, d = canvas()
    px = img.load()
    x0 = (16 - length) // 2 + (1 if tail else 0)
    x1 = x0 + length - 1
    cy = 8
    half = height / 2.0
    rows = {}
    for x in range(x0, x1 + 1):
        t = (x - x0) / max(1, x1 - x0)
        wave = 0
        if eel:
            h = 1.0 if t < 0.85 else 0.6
            wave = int(round(1.6 * __import__("math").sin(t * 7.5)))
        else:
            h = half * max(0.0, 1.0 - ((t - 0.6) / 0.62) ** 2) ** 0.5
            h = max(h, 0.6) if t < 0.18 else h  # the narrow wrist before the tail
        top = int(round(cy + wave - h))
        bot = int(round(cy + wave + h - 0.2))
        rows[x] = (top, bot)
        for y in range(top, bot + 1):
            f = (y - top) / max(1, bot - top)
            px[x, y] = c(back) if f < 0.3 else (c(side) if f < 0.72 else c(belly))
        if bot - top >= 3 and 0.1 < t < 0.85:
            px[x, top + 1 + (bot - top) // 4] = c(light)
    # tail
    if tail == "fork":
        for dy in range(-3, 4):
            if abs(dy) >= 1:
                px[x0 - 1, cy + dy] = c(fin)
        for dy in (-3, -2, 2, 3):
            px[max(0, x0 - 2), cy + dy] = c(fin)
    elif tail == "round":
        for dy in range(-2, 3):
            px[x0 - 1, cy + dy] = c(fin)
        for dy in (-1, 0, 1):
            px[max(0, x0 - 2), cy + dy] = c(fin)
    # fins: dorsal on top, pelvic below
    if not eel:
        mid = x0 + length // 2 - 1
        top = rows[mid][0]
        for i, dx in enumerate((-1, 0, 1, 2)):
            if i < 3:
                px[mid + dx, top - 1] = c(fin)
        px[mid, top - 2] = c(fin)
        bot = rows[mid + 1][1]
        px[mid + 1, bot + 1] = c(fin)
        px[mid + 2, bot + 1] = c(fin)
    else:
        for x in range(x0 + 1, x1 - 2, 2):
            px[x, rows[x][0] - 1] = c(fin)
    # pattern
    for x in range(x0 + 1, x1 - 1):
        top, bot = rows[x]
        if pattern == "bars" and (x - x0) % 3 == 0:
            for y in range(top, top + max(1, (bot - top) * 2 // 3)):
                px[x, y] = c(accent or back)
        elif pattern == "spots" and (x * 7) % 5 == 0 and bot - top >= 2:
            px[x, top + 1 + (x % 2)] = c(accent or light)
        elif pattern == "scales" and bot - top >= 3:
            for y in range(top + 1, bot):
                if (x + y) % 2 == 0 and y < bot - 1:
                    px[x, y] = c(accent or light)
        elif pattern == "plates" and x % 2 == 0:
            px[x, top] = c(accent or light)
        elif pattern == "moss" and ((x * 13 + top * 5) % 7) < 2:
            px[x, top] = c(accent)
            if bot - top > 2:
                px[x, top + 1] = c(accent)
        elif pattern == "glow" and bot - top >= 2 and (x % 3) == 1:
            px[x, (top + bot) // 2] = c(accent)
    # eye and mouth
    ex = x1 - 2
    top, bot = rows[ex]
    ey = top + max(1, (bot - top) // 3)
    px[ex, ey] = c("141210")
    if bot - top >= 4:
        px[ex, ey - 1] = c("b0abb3")
    if barbels:  # whiskers trailing back from the mouth
        mouth_y = rows[x1][1]
        for i in range(3):
            if mouth_y + 1 + i // 2 < 16:
                px[x1 - i, mouth_y + 1 + i // 2] = c(light)
    return outlined(img)


def mud_carp() -> Image.Image:
    return fish_icon(12, 7, "463c26", "6d5f42", "988056", "a07368", "573928", "fork", "scales", accent="876e3f")


def reed_perch() -> Image.Image:
    return fish_icon(10, 6, "3e331f", "6c5f42", "988056", "8b878e", "824b39", "fork", "bars", accent="332c1c")


def silver_roach() -> Image.Image:
    return fish_icon(10, 5, "554c38", "8b878e", "b0abb3", "b0abb3", "824b39", "fork", "", accent="")


def spotted_tench() -> Image.Image:
    return fish_icon(11, 7, "332c1c", "514428", "6c5f42", "7f6e48", "3e331f", "round", "spots", accent="92784b")


def bog_pike() -> Image.Image:
    return fish_icon(14, 5, "3e331f", "635637", "887754", "8a8f6f", "514428", "fork", "spots", accent="988056")


def ashen_bream() -> Image.Image:
    return fish_icon(11, 8, "554c38", "79747a", "8b878e", "b0abb3", "554c38", "fork", "scales", accent="8b878e")


def gloomfin_eel() -> Image.Image:
    return fish_icon(14, 3, "1f1910", "3a2516", "4d311f", "635637", "141210", "", "", eel=True)


def barbed_catfish() -> Image.Image:
    return fish_icon(13, 7, "291d0f", "463c26", "6c5f42", "7f6e48", "332c1c", "round", "spots", barbels=True,
                     accent="1f1910")


def ghostscale_trout() -> Image.Image:
    return fish_icon(12, 6, "79747a", "b0abb3", "c8c4ca", "e0dde2", "8b878e", "fork", "spots", accent="af7f73")


def lantern_koi() -> Image.Image:
    return fish_icon(11, 7, "824b39", "c38b80", "e0c08a", "f0d8a0", "a07368", "fork", "glow", accent="f0d070")


def ironjaw_sturgeon() -> Image.Image:
    return fish_icon(14, 6, "2c2416", "554c38", "79747a", "8b878e", "3e331f", "fork", "plates", barbels=True,
                     accent="b0abb3")


def old_mossback() -> Image.Image:
    return fish_icon(14, 8, "1f1910", "3e331f", "554c38", "635637", "291d0f", "round", "moss", barbels=True,
                     accent="5a7040")


def fishing_rod(wood: str, wood_l: str, grip: str, binding: str) -> Image.Image:
    """A medieval fishing pole lying corner to corner: a leather-wrapped butt with a wooden line
    winder, twine (or iron) bindings along the shaft, and the line hanging from the tip to a quill
    float."""
    img, d = canvas()
    px = img.load()
    pts = [(2 + i, 14 - i) for i in range(12)]
    for i, (x, y) in enumerate(pts):
        px[x, y] = c(grip) if i < 3 else c(wood)
        if 3 <= i < 10:
            px[x, y - 1] = c(wood_l) if i % 2 else c(wood)
        if i in (5, 8, 11):
            px[x, y] = c(binding)  # bindings
    for x, y in ((4, 13), (2, 12)):  # leather wraps on the butt
        px[x, y] = c("3a2516")
    px[3, 11] = c(wood_l)  # the line winder: a peg across the grip
    px[5, 13] = c(wood_l)
    for y in range(3, 9):  # the line hanging from the tip
        px[14, y] = c("b0abb3")
    px[14, 9] = c("e8e4da")  # the quill float
    px[14, 10] = c("92784b")
    px[14, 11] = c("b8a070")
    out = outlined(img)
    op = out.load()
    for y in range(4, 9):
        op[14, y] = c("b0abb3")  # keep the line thin (no outline round it)
        op[15, y] = (0, 0, 0, 0)
    return out


def willow_rod() -> Image.Image:
    return fishing_rod("92784b", "b8a070", "614030", "573928")


def ironwood_rod() -> Image.Image:
    return fishing_rod("4d311f", "824b39", "2c2416", "8b878e")



NUT_MAP = [
    "................",
    "................",
    ".........oo.....",
    "........owo.....",
    "....ooooodoo....",
    "...oddwdwdwdo...",
    "..odwdwdwdwddo..",
    "..odddwdwdwddo..",
    "..oooooooooooo..",
    "...oLMMMMMMDo...",
    "...oLMMMMMMDo...",
    "...oLMMMMMDDo...",
    "....oMMMMDDo....",
    ".....oMMDDo.....",
    "......oDDo......",
    ".......oo.......",
]


def nuts() -> Image.Image:
    """An acorn: a scaly cap over a smooth brown nut."""
    pal = {"o": OUTLINE, "w": c("876e3f"), "d": c("614030"), "L": c("c38b80"), "M": c("a07368"), "D": c("824b39")}
    img = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    for y, row in enumerate(NUT_MAP):
        for x, ch in enumerate(row):
            if ch != ".":
                img.putpixel((x, y), pal[ch])
    return img


ICONS = {
    "nuts": nuts,
    "torch": torch, "torch_held": torch_held,
    "axe": axe, "pickaxe": pickaxe, "hoe": hoe, "shovel": shovel, "wooden_club": club, "wooden_buckler": buckler,
    "peasant_hood": hood, "linen_tunic": tunic, "patched_trousers": trousers, "logs": logs, "charcoal": charcoal, "stones": stones, "sticks": sticks, "mushrooms": mushrooms,
    "wooden_buckler_held": buckler_held,
    "sickle": sickle, "sickle_held": mirrored(sickle), "earthworm": earthworm,
    "axe_held": mirrored(axe), "pickaxe_held": mirrored(pickaxe), "shovel_held": mirrored(shovel),
    "wooden_bucket": wooden_bucket, "wooden_bucket_empty": wooden_bucket_empty, "wooden_bucket_held": wooden_bucket_held,
    "carrot_seeds": carrot_seeds, "carrot": carrot, "plant_fiber": plant_fiber, "marshwort": marshwort,
    "knight_sword": knight_sword, "knight_sword_sheathed": knight_sword_sheathed, "knight_shield": knight_shield,
    "knight_shield_held": knight_shield_held, "knight_breastplate": knight_breastplate,
    "knight_greaves": knight_greaves,
    "mud_carp": mud_carp, "reed_perch": reed_perch, "silver_roach": silver_roach, "spotted_tench": spotted_tench,
    "bog_pike": bog_pike, "ashen_bream": ashen_bream, "gloomfin_eel": gloomfin_eel, "barbed_catfish": barbed_catfish,
    "ghostscale_trout": ghostscale_trout, "lantern_koi": lantern_koi, "ironjaw_sturgeon": ironjaw_sturgeon,
    "old_mossback": old_mossback, "willow_rod": willow_rod, "ironwood_rod": ironwood_rod,
}


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    only = set(sys.argv[1:])  # names to (re)draw; all when none are given
    for name, make in ICONS.items():
        if not only or name in only:
            make().save(OUT / f"{name}.png")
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
