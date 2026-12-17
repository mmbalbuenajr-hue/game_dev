"""Ambient critter art: cuts the PixelLab captures and draws the tiny ones.

PixelLab (squirrel, crow, rabbit, frog): source/<sheet>.png is a `pixelart_workbench join ... --as rows`
preview (an 18 px label header, then one animation per row on the flat #1f252c background, cells
of the animation's canvas). CAPTURES names each sheet's rows. Drawn here (too small to generate
well): the earthworm, the butterfly (pale, tinted per critter in the game), the firefly and the
dragonfly.

Output: assets/art/critters/<id>/<anim>.png (frames side by side) and frames.json (cell [w, h],
frame counts, and `base`: the lowest opaque row of the first idle frame, the critter's feet).
Animations: "idle", "move", and "flee" where the critter has one (the crow's flight).
Run: python3 tools/import_critters.py
"""
import json
from math import sin, pi
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/art/critters"
BG = np.array([31, 37, 44])
HEADER = 18

# sheet -> (cell, [(critter, animation) per row])
CAPTURES = {
    "squirrel_crow_sheet.png": (40, [("squirrel", "move"), ("squirrel", "idle"),
                                     ("crow", "idle"), ("crow", "move"), ("crow", "flee")]),
    "rabbit_sheet.png": (36, [("rabbit", "move"), ("rabbit", "idle")]),
    "frog_sheet.png": (32, [("frog", "move"), ("frog", "idle")]),
}


def save(critter: str, anims: dict, cell: tuple) -> None:
    folder = OUT / critter
    folder.mkdir(parents=True, exist_ok=True)
    info = {"cell": list(cell), "anims": {}}
    for name, frames in anims.items():
        Image.fromarray(np.concatenate(frames, axis=1), "RGBA").save(folder / f"{name}.png")
        info["anims"][name] = len(frames)
    first = anims["idle"][0][..., 3]
    info["base"] = int(np.nonzero(first.any(1))[0].max()) + 1
    (folder / "frames.json").write_text(json.dumps(info, indent=1) + "\n")
    print(critter, info)


def cut_captures() -> None:
    found: dict = {}
    for sheet, (c, rows) in CAPTURES.items():
        src = OUT / "source" / sheet
        if not src.exists():
            print("missing", src)
            continue
        img = np.array(Image.open(src).convert("RGBA")).astype(np.uint8)[HEADER:]
        rgb = img[..., :3].astype(int)
        img[..., 3] = np.where(np.abs(rgb - BG).sum(-1) > 0, 255, 0)
        img[img[..., 3] == 0] = 0
        for r, (critter, anim) in enumerate(rows):
            frames = []
            for col in range(img.shape[1] // c):
                cell = img[r * c:(r + 1) * c, col * c:(col + 1) * c]
                if cell[..., 3].any():
                    frames.append(cell)
            found.setdefault(critter, ({}, (c, c)))[0][anim] = frames
    for critter, (anims, cell) in found.items():
        save(critter, anims, cell)


def rgba(h: str, a: int = 255) -> tuple:
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def worm() -> None:
    """A pink-brown earthworm inching along: 6 frames, 12x6."""
    w, h = 12, 6
    dark, mid, light = rgba("6d4838"), rgba("a07368"), rgba("c38b80")
    frames = []
    for f in range(6):
        img = np.zeros((h, w, 4), np.uint8)
        t = f / 6
        length = 8 - round(2 * (0.5 - 0.5 * np.cos(2 * pi * t)))  # bunches up and stretches
        hump = 1.5 * (0.5 - 0.5 * np.cos(2 * pi * t))
        x0 = 2 + (8 - length) // 2
        for i in range(length):
            u = i / max(length - 1, 1)
            y = h - 2 - round(hump * sin(pi * u))
            img[y, x0 + i] = light if i == length - 1 else mid  # head end lighter
            img[y + 1, x0 + i] = dark
        frames.append(img)
    save("earthworm", {"idle": frames, "move": frames}, (w, h))


def butterfly() -> None:
    """A small butterfly flapping, pale (tinted per critter in the game): 4 frames, 9x7."""
    w, h = 9, 7
    body, edge, wing, shine = rgba("2c2416"), rgba("8b878e"), rgba("d8d4dc"), rgba("ffffff")
    spans = [4, 3, 1, 3]  # wing reach each side: open, half, edge-on, half
    frames = []
    for span in spans:
        img = np.zeros((h, w, 4), np.uint8)
        cx = 4
        for y in range(1, 6):
            img[y, cx] = body
        for side in (-1, 1):
            for dx in range(1, span + 1):
                top = 1 if dx < span else 2
                for y in range(top, 4 if span > 1 else 5):
                    img[y, cx + side * dx] = wing
                img[4, cx + side * dx] = edge if span > 1 else wing  # lower wing edge
                if span > 2 and dx == span - 1:
                    img[2, cx + side * dx] = shine
            if span > 1:
                img[5, cx + side] = edge
        frames.append(img)
    save("butterfly", {"idle": frames, "move": frames}, (w, h))


def firefly() -> None:
    """A glowing mote: bright core and a soft halo (blinks in the game), 7x7."""
    w = h = 7
    img = np.zeros((h, w, 4), np.uint8)
    for y in range(h):
        for x in range(w):
            d = ((x - 3) ** 2 + (y - 3) ** 2) ** 0.5
            if d < 0.5:
                img[y, x] = rgba("fbffd8")
            elif d < 1.5:
                img[y, x] = rgba("e3f58a", 220)
            elif d < 2.5:
                img[y, x] = rgba("b5d65a", 110)
            elif d < 3.3:
                img[y, x] = rgba("8fae44", 40)
    save("firefly", {"idle": [img], "move": [img]}, (w, h))


def dragonfly() -> None:
    """A dragonfly seen from the side: long slate-teal body, two pairs of glassy wings flickering
    (3 frames), 13x7."""
    w, h = 13, 7
    body, body_l, eye = rgba("2a3b39"), rgba("4e6662"), rgba("667c76")
    wing_a, wing_b = rgba("b0abb3", 150), rgba("d8d2c4", 110)
    frames = []
    for f in range(3):
        img = np.zeros((h, w, 4), np.uint8)
        for x in range(1, 11):  # body, tail toward the left
            img[4, x] = body if x < 8 else body_l
        img[3, 9] = body_l
        img[4, 11] = eye
        img[3, 11] = eye
        lift = [0, 2, 1][f]  # wings: down, up, middle
        for dx in range(0, 4):
            for wx in (7 - dx, 9 - dx):
                y = 3 - lift + (1 if dx > 2 else 0)
                if 0 <= y < h:
                    img[y, wx] = wing_a if dx < 2 else wing_b
        frames.append(img)
    save("dragonfly", {"idle": frames, "move": frames}, (w, h))


if __name__ == "__main__":
    cut_captures()
    worm()
    butterfly()
    firefly()
    dragonfly()
