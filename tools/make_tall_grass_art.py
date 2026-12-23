#!/usr/bin/env python3
"""Tall grass art: assets/art/environment/tall_grass/ (drawn here, in the forest's 32-colour palette).

- tall_grass_<n>.png  24x24 clumps (5): back blades dark and tallest, front blades lighter and
                      shorter, a few seed heads; base at the bottom row, 3px side padding for the
                      wind sway (game/world/tall_grass.gdshader)
- stubble_<n>.png     24x24 cut clumps (3): short stalks with pale cut tops, a few cut blades lying
- grass_bit.png       2x1 cut blade (particles when it's cut)

Run: python3 tools/make_tall_grass_art.py
"""
from pathlib import Path
import random

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/art/environment/tall_grass"
W = H = 24
BASE = H - 1


def c(h: str) -> tuple[int, int, int, int]:
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


OUTLINE = c("1f1910")
# shades from the palette, darkest first (the existing grass tufts use these)
BACK = [c("2c2416"), c("332c1c"), c("3e331f"), c("463c26")]
MID = [c("3e331f"), c("514428"), c("635637"), c("67522b")]
FRONT = [c("514428"), c("67522b"), c("756138"), c("876e3f")]
SEED = [c("876e3f"), c("92784b"), c("988056")]
CUT = c("a07368")


def blade(px, rng: random.Random, x0: int, height: int, lean: float, shades: list, width2: float) -> None:
    """One blade from the base up: 2px wide low down, 1px near the tip, bending more toward the
    top, shaded dark at the root to light at the tip."""
    for t in range(height):
        f = t / max(height - 1, 1)
        x = x0 + lean * f ** 1.6
        y = BASE - t
        shade = shades[min(len(shades) - 1, int(f * len(shades)))]
        xi = int(round(x))
        if 0 <= xi < W and y >= 0:
            px[xi, y] = shade
        if f < width2:
            side = xi + (1 if lean >= 0 else -1)
            if 0 <= side < W:
                px[side, y] = shades[max(0, min(len(shades) - 1, int(f * len(shades)) - 1))]


def outline(img: Image.Image) -> Image.Image:
    """Dark pixels on the left / right of the clump's lower half, so it reads on the grass floor."""
    src = img.load()
    out = img.copy()
    dst = out.load()
    for y in range(H // 2, H):
        for x in range(W):
            if src[x, y][3] == 0 and any(0 <= x + dx < W and src[x + dx, y][3] > 0 for dx in (-1, 1)):
                dst[x, y] = OUTLINE
    return out


def clump(seed: int) -> Image.Image:
    rng = random.Random(seed)
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = img.load()
    for layer, shades, count, hmin, hmax in ((0, BACK, 6, 14, 20), (1, MID, 6, 11, 16), (2, FRONT, 5, 7, 12)):
        for _ in range(count):
            x0 = rng.randint(6, 17)
            lean = (x0 - 11.5) * 0.75 + rng.uniform(-1.5, 1.5)  # fanning out from the middle
            height = rng.randint(hmin, hmax)
            blade(px, rng, x0, height, lean, shades, 0.35 if layer < 2 else 0.25)
            if layer == 0 and rng.random() < 0.45:  # an oat-like seed head
                tx = int(round(x0 + lean))
                ty = BASE - height + 1
                for k, col in enumerate(SEED):
                    if 0 <= tx < W and 0 <= ty + k < H and rng.random() < 0.85:
                        px[tx, ty + k] = col
    return outline(img)


def stubble(seed: int) -> Image.Image:
    rng = random.Random(seed)
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = img.load()
    for _ in range(11):
        x0 = rng.randint(6, 17)
        height = rng.randint(2, 4)
        lean = rng.uniform(-1.0, 1.0)
        blade(px, rng, x0, height, lean, MID[:3], 0.0)
        px[int(round(x0 + lean)), BASE - height + 1] = CUT  # the pale cut end
    for _ in range(3):  # cut blades lying on the ground
        x0 = rng.randint(4, 15)
        y = BASE - rng.randint(0, 1)
        for k in range(rng.randint(3, 5)):
            if x0 + k < W:
                px[x0 + k, y] = FRONT[1 + (k % 2)]
    return outline(img)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    clumps = [clump(100 + n) for n in range(5)]
    stubs = [stubble(200 + n) for n in range(3)]
    for n, im in enumerate(clumps):
        im.save(OUT / f"tall_grass_{n + 1}.png")
    for n, im in enumerate(stubs):
        im.save(OUT / f"stubble_{n + 1}.png")
    bit = Image.new("RGBA", (2, 1), FRONT[2])
    bit.putpixel((1, 0), FRONT[3])
    bit.save(OUT / "grass_bit.png")
    # preview: a little meadow on the forest floor colour, 4x
    sheet = Image.new("RGBA", (W * 8, H * 3), c("463c26"))
    for i, im in enumerate(clumps + stubs):
        sheet.alpha_composite(im, (i * W, 0))
    r = random.Random(7)
    for row in range(5):
        for col in range(11):
            im = clumps[r.randrange(5)] if r.random() < 0.85 else stubs[r.randrange(3)]
            sheet.alpha_composite(im, (col * 16 - 4 + r.randint(-3, 3), H + row * 8 - 6 + r.randint(-2, 0)))
    sheet.resize((sheet.width * 4, sheet.height * 4), Image.NEAREST).save("/tmp/tall_grass_preview.png")


if __name__ == "__main__":
    main()
