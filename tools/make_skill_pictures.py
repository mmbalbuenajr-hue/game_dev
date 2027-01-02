#!/usr/bin/env python3
"""The skill pictures of the later weapon classes: assets/art/ui/hud/source/oa_skills_<class>.png (OpenArt, 4 x 2, all its magic in one blue)
-> assets/art/ui/hud/frame/skills_<class>.png: the eight skills across, steel and the twelve elements down (Hotbar.SKILL_ROWS).
The blue is turned into the element's color, everything else stays. python3 tools/make_skill_pictures.py [class ...]"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image

HUD = Path(__file__).resolve().parent.parent / "assets/art/ui/hud"
CLASSES = ["greatsword", "bow", "staff", "gauntlet", "daggers", "spear", "battleaxe"]
# dark, middle and light of each element's magic, in the order of Hotbar.SKILL_ROWS
TONES = [("23262c", "aab2bd", "ffffff"), ("5a1002", "ff6a12", "fff0b0"), ("123a5c", "6cc4ee", "f2fdff"), ("2c0f6e", "9a62ff", "fbf2ff"), ("3a2412", "b9824a", "f6dcae"),
         ("5c3c06", "f2bc42", "fffbe0"), ("1c0632", "7a35b8", "e2b8ff"), ("3c0206", "c4161e", "ffb0a0"), ("10300c", "58a836", "e6ffb0"), ("123c3c", "7ec8c0", "effffb"),
         ("3a3222", "cdbb92", "fffcee"), ("2a3404", "a8c820", "f6ffa0"), ("06205c", "1f78d8", "d4f2ff")]


GRID = {"daggers": 5}  # pictures in a row, where it isn't four (what a skill becomes at the second press comes last)


def rgb(h: str) -> np.ndarray:
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255


def spans(line: np.ndarray, n: int) -> list:
    """The n stretches between the black gaps: each cut is the darkest place near where it must be."""
    size = len(line)
    cuts = [0]
    for i in range(1, n):
        mid = size * i // n
        a = mid - size // (n * 8)
        part = np.convolve(line[a:mid + size // (n * 8)], np.ones(5) / 5, "same")
        cuts.append(a + 3 + int(np.argmin(part[3:-3])))
    return list(zip(cuts, cuts[1:] + [size]))


def make(name: str) -> None:
    a = np.asarray(Image.open(HUD / f"source/oa_skills_{name}.png").convert("RGB")).astype(float) / 255
    light = a.max(-1)
    wide = GRID.get(name, 4)
    down = spans(np.percentile(light, 80, axis=1), 2)
    rows = [spans(np.percentile(light[y0 + 40:y1 - 40], 85, axis=0), wide) for y0, y1 in down]
    sheet = Image.new("RGB", (wide * 2 * 80, 13 * 80))
    for i in range(wide * 2):
        (x0, x1), (y0, y1) = rows[i // wide][i % wide], down[i // wide]
        lit = light[y0:y1, x0:x1] > 0.03  # (without the black round it)
        ys, xs = np.nonzero(lit.mean(1) > 0.3)[0], np.nonzero(lit.mean(0) > 0.3)[0]
        x0, x1, y0, y1 = x0 + xs[0], x0 + xs[-1], y0 + ys[0], y0 + ys[-1]
        side = int(min(x1 - x0, y1 - y0) * 0.97)
        x, y = (x0 + x1 - side) // 2, (y0 + y1 - side) // 2
        p = Image.fromarray((a[y:y + side, x:x + side] * 255).astype(np.uint8)).resize((80, 80), Image.LANCZOS)
        p = np.clip((np.asarray(p).astype(float) / 255 - 0.02) * 1.2, 0, 1)
        # how much of a place is magic: how blue it is (its white cores belong to it, where they lie among blue)
        blue = np.clip((p[..., 2] - p[..., 0]) * 3.2 - 0.12, 0, 1)
        near = np.asarray(Image.fromarray((blue * 255).astype(np.uint8)).resize((20, 20), Image.BOX).resize((80, 80), Image.BICUBIC)) / 255.0
        core = np.clip((p.min(-1) - 0.62) * 4, 0, 1) * np.clip(near * 2.2 - 0.3, 0, 1)
        magic = np.maximum(blue, core)[..., None]
        bright = (p @ np.array([0.25, 0.35, 0.40]))[..., None]
        for r, tones in enumerate(TONES):
            dark, mid, top = map(rgb, tones)
            t = np.clip(bright * 1.12, 0, 1)
            c = np.where(t < 0.5, dark * (t * 2) + (mid - dark) * (t * 2) ** 1.3, mid + (top - mid) * (t * 2 - 1))
            c = c * np.clip(t * 5, 0, 1)
            sheet.paste(Image.fromarray((np.clip(p * (1 - magic) + c * magic, 0, 1) * 255).astype(np.uint8)), (i * 80, r * 80))
    sheet.quantize(256, dither=Image.Dither.FLOYDSTEINBERG).save(HUD / f"frame/skills_{name}.png", optimize=True)
    print(name, rows, down)


if __name__ == "__main__":
    for c in sys.argv[1:] or CLASSES:
        make(c)
