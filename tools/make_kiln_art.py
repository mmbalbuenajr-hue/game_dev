"""Charcoal kiln frames and burnt-out bonfire art (forest palette plus the camp's fire colours).

  assets/art/crafting/charcoal_kiln.png   the charcoal kiln, 4 frames of 37x64 in a row (0 cold: the
                                          embers turned to ash; 1-3 burning: they flicker, with a red
                                          glow round the mouth). Base point (19, 61). Made from the
                                          PixelLab picture source/charcoal_kiln_pixellab.png (object
                                          e2d4b390-a6b0-46fb-9051-4e5fcb0c222e, see
                                          assets/art/crafting/SOURCE.md).
  assets/art/crafting/smoke_puff.png      a puff of the kiln's chimney smoke (9x9, white).
  assets/art/environment/camp/bonfire_out.png
                                          the bonfire gone out (from bonfire_burning.png's first
                                          frame): flames gone, the logs charred to ash. 32x32, base
                                          point (16, 27), like the burning strip.
  assets/art/environment/camp/bonfire_low.png
                                          the bonfire with little fuel: 3 rows (weakest first) of 8
                                          frames, smaller flames on the same stones and logs.

The burnt-out bonfire is drawn here. Run: python3 tools/make_kiln_art.py
"""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
KILN_OUT = ROOT / "assets" / "art" / "crafting" / "charcoal_kiln.png"
CAMP = ROOT / "assets" / "art" / "environment" / "camp"

FIRE = ["8c2a14", "c4461b", "e8792a", "f6b347", "fde08a"]


def c(h: str, a: int = 255) -> tuple[int, int, int, int]:
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def hsh(x: int, y: int, s: int = 0) -> float:
    n = (x * 374761393 + y * 668265263 + s * 2147483647) & 0xFFFFFFFF
    n = (n ^ (n >> 13)) * 1274126177 & 0xFFFFFFFF
    return (n & 0xFFFF) / 65535.0


# ---------------------------------------------------------------- the kiln (from PixelLab)

KILN_SOURCE = ROOT / "assets" / "art" / "crafting" / "source" / "charcoal_kiln_pixellab.png"
CROP = (14, 0, 51, 64)  # x0, y0, x1, y1 in the 64x64 PixelLab picture
FIRE_RAMP = [c(h)[:3] for h in FIRE]


def _fire_pixels(src: Image.Image) -> list[tuple[int, int, int]]:
    """(x, y, ramp index) of every fire-coloured pixel (the embers in the mouth)."""
    px = src.load()
    out = []
    for y in range(src.height):
        for x in range(src.width):
            p = px[x, y]
            if p[3] and p[:3] in FIRE_RAMP:
                out.append((x, y, FIRE_RAMP.index(p[:3])))
    return out


def kiln_frame(src: Image.Image, burn: int) -> Image.Image:
    """burn 0: cold (the embers turned to ash); 1-3: burning (the embers flicker and glow red round
    the mouth on two of the frames)."""
    img = src.copy()
    px = img.load()
    fire = _fire_pixels(src)
    cold = [c("1f1910"), c("2c2416"), c("3e331f"), c("554c38"), c("554c38")]
    spots = {(x, y) for x, y, _ in fire}
    for x, y, i in fire:
        if burn == 0:
            px[x, y] = cold[i]
        else:
            k = max(0, min(4, i + int(hsh(x, y, burn) * 3.0) - 1))
            px[x, y] = c(FIRE[k])
    if burn in (1, 3):  # a red glow on the dark stones just round the embers
        for x, y in spots:
            for dx, dy in ((1, 0), (-1, 0), (0, -1), (0, 1)):
                q = (x + dx, y + dy)
                if q in spots or not (0 <= q[0] < img.width and 0 <= q[1] < img.height):
                    continue
                p = px[q]
                if p[3] and sum(p[:3]) < 120 and hsh(q[0], q[1], burn + 7) < 0.6:
                    px[q] = c(FIRE[0])
    return img.crop(CROP)


def kiln_sheet() -> Image.Image:
    src = Image.open(KILN_SOURCE).convert("RGBA")
    w, h = CROP[2] - CROP[0], CROP[3] - CROP[1]
    sheet = Image.new("RGBA", (w * 4, h), (0, 0, 0, 0))
    for f in range(4):
        sheet.paste(kiln_frame(src, f), (f * w, 0))
    return sheet


# ---------------------------------------------------------------- the bonfire, gone out

def bonfire_out() -> Image.Image:
    src = Image.open(CAMP / "bonfire_burning.png").convert("RGBA").crop((0, 0, 32, 32))
    px = src.load()
    fire = {c(h)[:3] for h in FIRE}
    ash = [c("2c2416"), c("3e331f"), c("554c38"), c("79747a")]
    for y in range(32):
        for x in range(32):
            r, g, b, a = px[x, y]
            if a == 0 or (r, g, b) not in fire:
                continue
            if y < 15:
                px[x, y] = (0, 0, 0, 0)  # the flames are gone
            else:
                lum = (r + g + b) / 765.0
                px[x, y] = ash[min(3, int(lum * 4.2 + hsh(x, y) * 0.8))]
    # clean up leftover flame fringe (dark edge pixels floating above the logs)
    for y in range(15):
        for x in range(32):
            if px[x, y][3] and not any(px[x + dx, y + dy][3] for dx in (-1, 0, 1) for dy in (1, 2)
                                       if 0 <= x + dx < 32 and y + dy < 32 and (dx or dy)):
                px[x, y] = (0, 0, 0, 0)
    for y in range(32):  # and any lone pixel (a spark)
        for x in range(32):
            if px[x, y][3] and not any(px[x + dx, y + dy][3] for dx in (-1, 0, 1) for dy in (-1, 0, 1)
                                       if (dx or dy) and 0 <= x + dx < 32 and 0 <= y + dy < 32):
                px[x, y] = (0, 0, 0, 0)
    return src


# ---------------------------------------------------------------- the bonfire burning low

FLAME_ROOT = (16, 20)  # the flames shrink toward this point (the heart of the logs)
LOW = [(0.45, 0.32), (0.68, 0.55), (0.86, 0.78)]  # (width, height) of the flames per weaker stage


def bonfire_low() -> Image.Image:
    """The bonfire with little fuel: 3 rows (weakest first) of the 8 burning frames, the same stones
    and logs with smaller flames."""
    strip = Image.open(CAMP / "bonfire_burning.png").convert("RGBA")
    frames = [strip.crop((i * 32, 0, i * 32 + 32, 32)) for i in range(8)]
    fire = {c(h)[:3] for h in FIRE}
    is_fire = [[[f.getpixel((x, y))[3] > 0 and f.getpixel((x, y))[:3] in fire for x in range(32)]
                for y in range(32)] for f in frames]
    out = bonfire_out()
    base = Image.new("RGBA", (32, 32), (0, 0, 0, 0))  # what is behind the flames
    for y in range(32):
        for x in range(32):
            seen = [f.getpixel((x, y)) for k, f in enumerate(frames) if not is_fire[k][y][x]]
            solid = [p for p in seen if p[3]]
            if y < 13:
                p = out.getpixel((x, y))
            else:
                p = max(set(solid), key=solid.count) if solid else out.getpixel((x, y))
            if p[3] and y < 19 and p[0] > 90 and p[0] > 2 * p[1]:
                p = c("3e331f")  # a leftover flame edge: soot
            base.putpixel((x, y), p)
    sheet = Image.new("RGBA", (256, 96), (0, 0, 0, 0))
    rx, ry = FLAME_ROOT
    for row, (sx, sy) in enumerate(LOW):
        for k, f in enumerate(frames):
            img = base.copy()
            for y in range(32):
                for x in range(32):
                    if y > ry + 1:  # embers between the stones stay as they are
                        if is_fire[k][y][x]:
                            img.putpixel((x, y), f.getpixel((x, y)))
                        continue
                    u = round(rx + (x - rx) / sx)
                    v = round(ry + (y - ry) / sy)
                    if 0 <= u < 32 and 0 <= v < 32 and is_fire[k][v][u]:
                        img.putpixel((x, y), f.getpixel((u, v)))
            sheet.paste(img, (k * 32, row * 32))
    return sheet


def smoke_puff() -> Image.Image:
    """One round puff of smoke, 9x9, lit from the top-left; white: the particles tint it."""
    img = Image.new("RGBA", (9, 9), (0, 0, 0, 0))
    for y in range(9):
        for x in range(9):
            dx, dy = x - 4, y - 4
            if dx * dx + dy * dy <= 17:
                lit = dx + dy
                v = 255 if lit < -1 else 220 if lit < 3 else 180
                img.putpixel((x, y), (v, v, v, 255))
    return img


def main() -> None:
    KILN_OUT.parent.mkdir(parents=True, exist_ok=True)
    kiln_sheet().save(KILN_OUT)
    smoke_puff().save(KILN_OUT.parent / "smoke_puff.png")
    bonfire_out().save(CAMP / "bonfire_out.png")
    bonfire_low().save(CAMP / "bonfire_low.png")
    print("kiln", KILN_OUT.name, "bonfire_out")


if __name__ == "__main__":
    main()
