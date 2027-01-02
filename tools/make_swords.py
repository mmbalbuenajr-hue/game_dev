#!/usr/bin/env python3
"""Every sword its own shape (30 Dec 2026, Manny: "I want each sword to be distinct with each other"): cut out of two OpenArt sheets
(assets/art/rig/source/swords/oa_swords_1.png, _2.png) and brought down to the world's px: <set>_sword_held.png (point up right, the hand at the item's
grip), <set>_sword_sheathed_held.png (the same hilt in a scabbard), <set>_sword.png (16 x 16, the bag). Then tools/swords_builder.gd puts them on the items.
python3 tools/make_swords.py. Run it after make_rig_armors.py, which makes plainer ones of the same names."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import binary_closing, label

sys.path.insert(0, str(Path(__file__).parent))
import make_rig_sets as R  # noqa: E402

SEEN = 2304 / 1817  # (the places below were read off a smaller picture)
LONG = 23.0  # px from pommel to point
UP = 16
## set -> sheet, middle x, top and bottom of its cell, where the blade begins, the hand, wider by, lighter by, scabbard's color
SWORDS = {
    "pyre": (1, 133, 0, 495, 322, 400, 1.2, 1.15, "4a2a20"), "furnace": (1, 378, 0, 495, 318, 400, 1.0, 1.3, "39302c"), "lion": (1, 628, 0, 495, 300, 402, 1.0, 1.25, "6e2f28"),
    "dawn": (1, 878, 0, 495, 275, 402, 1.3, 1.3, "c8b48a"), "lantern": (1, 1119, 0, 495, 282, 410, 1.3, 1.35, "5a4028"), "bear": (1, 1376, 0, 495, 315, 400, 1.1, 1.1, "7d8894"),
    "storm": (1, 1635, 0, 495, 322, 402, 1.2, 1.15, "2b2f55"),
    "beetle": (1, 131, 495, 1000, 800, 893, 1.1, 1.3, "5b4326"), "raven": (1, 374, 495, 1000, 805, 890, 1.0, 1.5, "2e2838"), "grave": (1, 625, 495, 1000, 812, 892, 1.15, 1.45, "34343a"),
    "thorn": (1, 873, 495, 1000, 810, 900, 1.1, 1.25, "3e1c1e"), "ivy": (1, 1125, 495, 1000, 805, 895, 1.1, 1.3, "4b4a2a"), "mushroom": (1, 1381, 495, 1000, 780, 892, 1.0, 1.15, "6b4a33"),
    "knight": (1, 1640, 495, 1000, 808, 885, 1.2, 1.2, "2c3a66"),
    "steppe": (2, 150, 0, 512, 345, 398, 1.2, 1.2, "2f6470"), "jade": (2, 440, 0, 512, 318, 418, 1.05, 1.3, "2c4b3c"), "ossuary": (2, 748, 0, 512, 318, 424, 1.35, 1.1, "4a4036"),
    "ram": (2, 1061, 0, 512, 318, 420, 1.0, 1.15, "4c3a30"), "alchemist": (2, 1363, 0, 512, 350, 420, 1.15, 1.35, "4a4626"), "plague": (2, 1676, 0, 512, 305, 420, 1.35, 1.5, "26262a"),
    "toad": (2, 138, 512, 1022, 798, 895, 1.0, 1.35, "4d5226"), "deepsea": (2, 440, 512, 1022, 818, 893, 1.1, 1.3, "1f3f5c"), "drowned": (2, 742, 512, 1022, 840, 895, 1.0, 1.4, "4e4030"),
    "turtle": (2, 1061, 512, 1022, 798, 895, 1.0, 1.35, "2f4b42"), "tide": (2, 1369, 512, 1022, 808, 895, 1.05, 1.05, "31507f"), "pike": (2, 1673, 512, 1022, 838, 912, 1.35, 1.35, "2c3c4e"),
    # (sheet 3, 2 Jan 2027: the three old sets made of what monsters leave)
    "rootwarden": (3, 126, 60, 910, 575, 705, 1.05, 1.25, "4e3a22"), "slimeguard": (3, 388, 60, 910, 575, 715, 1.05, 1.15, "35502a"), "wolfpelt": (3, 652, 60, 910, 575, 715, 1.05, 1.1, "55504a"),
}


def turned(px: np.ndarray, hand: tuple, scale: float, wide: float) -> tuple:
    """`px` (point up, premultiplied) laid with its point up right: the small picture, and where the hand is in it."""
    side = 40
    at = np.array([14.5, 25.5])
    ang = np.radians(45)
    inv = np.linalg.inv(np.array([[np.cos(ang), -np.sin(ang)], [np.sin(ang), np.cos(ang)]]) @ np.diag([scale * wide, scale]) * UP)
    off = np.array(hand, float) - inv @ (at * UP)
    got = np.dstack([np.asarray(Image.fromarray(px[..., k].astype(np.float32)).transform((side * UP, side * UP), Image.AFFINE,
                     (inv[0, 0], inv[0, 1], off[0], inv[1, 0], inv[1, 1], off[1]), Image.BILINEAR)) for k in range(4)])
    small = got.reshape(side, UP, side, UP, 4).mean((1, 3))
    return np.dstack([np.clip(small[..., :3] / np.maximum(small[..., 3:] / 255, 0.02), 0, 255), small[..., 3]]), at


def crisp(small: np.ndarray, light: float) -> np.ndarray:
    rgb = small[..., :3]
    a = small[..., 3:] / 255
    near = sum(np.roll(np.roll(rgb * a, dy, 0), dx, 1) for dy in (-1, 0, 1) for dx in (-1, 0, 1)) / np.maximum(sum(np.roll(np.roll(a, dy, 0), dx, 1) for dy in (-1, 0, 1) for dx in (-1, 0, 1)), 0.05)
    rgb = rgb + (rgb - near) * 0.7
    grey = rgb.mean(-1, keepdims=True)
    return np.dstack([np.clip((grey + (rgb - grey) * 1.22) * light, 0, 255), small[..., 3]]).astype(np.uint8)


def kept(px: np.ndarray, name: str) -> list:
    """Saved with its outline, cut close above and to the right (its point is that corner); gives the hand's place in it."""
    got = R.edged(px, 100)  # (one px more on every side)
    x0, y0, x1, y1 = got.getbbox()
    got.crop((x0, y0, x1, y1)).save(R.ITEMS / f"{name}.png")
    return [15 - x0, 26 - y0]


def main() -> None:
    sheets = {i: np.asarray(Image.open(R.ART / f"source/swords/oa_swords_{i}.png").convert("RGB")).astype(float) for i in (1, 2, 3)}
    solid = {i: R.solid(im, 16.0) for i, im in sheets.items()}
    grips = {}
    for set_, (sheet, mid, top, bottom, blade, hand, wide, light, sheath) in SWORDS.items():
        im, on = sheets[sheet], solid[sheet]
        x0, x1, y0, y1 = (round(v * SEEN) for v in (mid - 122, mid + 122, top, bottom))
        x0, x1 = max(x0, 0), min(x1, im.shape[1])
        part = on[y0:y1, x0:x1]
        named, n = label(binary_closing(part, iterations=4) if sheet == 3 else part)  # (dark gaps in the hilts)
        size = np.bincount(named.ravel())
        size[0] = 0
        mask = (named == int(size.argmax())) & part  # (its neighbours' tips, drops of blood and such are left out)
        px = np.dstack([im[y0:y1, x0:x1] * mask[..., None], mask * 255.0])
        ys, xs = np.nonzero(mask)
        tall = ys.max() - ys.min()
        cut, held = round(blade * SEEN) - y0, round(hand * SEEN) - y0
        row = np.nonzero(mask[held])[0]
        at = (float(np.median(row)), held)
        scale = LONG / tall
        small, _ = turned(px, at, scale, wide)
        grips[set_] = {"held": kept(crisp(small, light), f"{set_}_sword_held")}
        ys2, xs2 = np.nonzero(small[..., 3] > 60)
        R.icon(crisp(small, light)[ys2.min():ys2.max() + 1, xs2.min():xs2.max() + 1], f"{set_}_sword")
        # in its scabbard: the hilt as it is, a plain straight sheath with a metal mouth and tip
        away = px.copy()
        away[:cut] = 0
        half = 2.1 / (scale * wide)
        c = np.array([int(sheath[k:k + 2], 16) for k in (0, 2, 4)], float)
        yy, xx = np.mgrid[ys.min():cut + 6, 0:px.shape[1]]
        across = (xx - at[0]) / half
        in_ = np.abs(across) < np.clip((yy - ys.min()) / (tall * 0.07), 0.35, 1)
        tone = 1.0 - 0.42 * across
        metal = ((yy > cut - tall * 0.05) | (yy < ys.min() + tall * 0.12))
        color = 0.72 * np.where(metal[..., None], np.array([150, 132, 104.0]), c) * tone[..., None]
        part = away[ys.min():cut + 6]
        take = in_ & (part[..., 3] == 0)
        part[take] = np.dstack([np.clip(color, 0, 255), np.full(color.shape[:2], 255.0)])[take]
        small, _ = turned(away, at, scale * 0.95, wide)
        grips[set_]["sheathed"] = kept(crisp(small, light), f"{set_}_sword_sheathed_held")
        # one hand's place for both (the item has one grip)
        a, b = grips[set_]["held"], grips[set_]["sheathed"]
        grip = [max(a[0], b[0]), max(a[1], b[1])]
        for n, g in (("sword_held", a), ("sword_sheathed_held", b)):
            path = R.ITEMS / f"{set_}_{n}.png"
            old = Image.open(path).convert("RGBA")
            new = Image.new("RGBA", (old.width + grip[0] - g[0], old.height + grip[1] - g[1]))
            new.paste(old, (grip[0] - g[0], grip[1] - g[1]))
            new.save(path)
        grips[set_] = grip
    shields()
    (R.ROOT / "data/rig/swords.json").write_text(json.dumps(grips, indent=1))
    look()


def shields() -> None:
    """Theirs, seen from the front; the side is the front pressed flat, the back dark wood with a strap."""
    im = np.asarray(Image.open(R.ART / "source/swords/oa_swords_3.png").convert("RGB")).astype(float)
    on = R.solid(im, 16.0)
    for set_, x0, x1 in (("rootwarden", 470, 672), ("slimeguard", 676, 878), ("wolfpelt", 880, 1086)):
        x0, x1, y0, y1 = (round(v * 2304 / 1100) for v in (x0, x1, 300, 535))
        ys, xs = np.nonzero(on[y0:y1, x0:x1])
        box = (x0 + xs.min(), y0 + ys.min(), x0 + xs.max(), y0 + ys.max())
        R.edged(R.down(im, on, box, 11, 11, 1.0, 1.25)).save(R.ITEMS / f"{set_}_shield_held.png")
        R.edged(R.down(im, on, box, 5, 11, 1.0, 1.1)).save(R.ITEMS / f"{set_}_shield_side.png")
        back = im.mean(-1, keepdims=True) * 0.25 + np.array([62, 47, 33.0])
        mid = (box[1] + box[3]) // 2
        back[mid - 26:mid + 26] = [96, 74, 50]
        R.edged(R.down(back, on, box, 11, 11, 1.0, 1.0)).save(R.ITEMS / f"{set_}_shield_back.png")
        R.icon(np.dstack([im, on * 255.0])[box[1]:box[3], box[0]:box[2]].astype(np.uint8), f"{set_}_shield")


def look() -> None:
    out = Image.new("RGB", (15 * 120, 2 * 330), (92, 78, 58))
    for i, set_ in enumerate(SWORDS):
        for k, n in enumerate(("sword_held", "sword_sheathed_held", "sword")):
            p = Image.open(R.ITEMS / f"{set_}_{n}.png").convert("RGBA")
            p = p.resize((p.width * 4, p.height * 4), 0)
            out.paste(p, (i % 15 * 120 + 6, i // 15 * 330 + 6 + k * 108), p)
    out.save("/tmp/l.png")


if __name__ == "__main__":
    main()
