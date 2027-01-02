#!/usr/bin/env python3
"""A greatsword for every armor set (2 Jan 2027): cut out of two OpenArt sheets (assets/art/rig/source/greatswords/) and brought down to the world's px,
the way tools/make_swords.py does it: <set>_greatsword_held.png (point up right, the upper hand at the item's grip) and <set>_greatsword.png (16 x 16, the bag);
the hands' places go to data/rig/greatswords.json. python3 tools/make_greatswords.py"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import binary_closing, label

sys.path.insert(0, str(Path(__file__).parent))
import make_rig_sets as R  # noqa: E402
import make_swords as S  # noqa: E402

LONG = 34.0  # px from pommel to point (his sword: 23, he himself: 27)
ROWS = {1: [["pyre", "furnace", "lion", "dawn", "lantern", "bear", "storm"], ["beetle", "raven", "grave", "thorn", "ivy", "mushroom", "knight"]],
        2: [["steppe", "jade", "ossuary", "ram", "alchemist", "plague", "toad", "deepsea"], ["drowned", "turtle", "tide", "pike", "rootwarden", "slimeguard", "wolfpelt"]]}
## set -> wider by, lighter by (thin ones would be lost at this size, dark ones too)
LOOK = {"plague": (1.4, 1.5), "dawn": (1.25, 1.2), "lantern": (1.2, 1.3), "knight": (1.25, 1.15), "raven": (0.9, 1.5), "grave": (1.0, 1.4), "furnace": (0.95, 1.25), "storm": (1.1, 1.1),
        "steppe": (1.15, 1.15), "alchemist": (1.2, 1.3), "drowned": (1.05, 1.4), "deepsea": (1.0, 1.25), "rootwarden": (1.05, 1.4), "pike": (1.1, 1.25), "wolfpelt": (1.05, 1.2), "tide": (1.0, 1.05),
        "bear": (1.0, 1.1), "jade": (1.0, 1.25), "ram": (0.95, 1.15), "mushroom": (0.95, 1.15)}
HAND = 0.80  # how far down the upper hand is, from the point; the lower one sits 4 px behind it


def main() -> None:
    grips = {}
    for sheet, rows in ROWS.items():
        im = np.asarray(Image.open(R.ART / f"source/greatswords/oa_greatswords_{sheet}.png").convert("RGB")).astype(float)
        on = R.solid(im, 16.0)
        named, n = label(binary_closing(on, iterations=2))
        size = np.bincount(named.ravel())
        size[0] = 0
        names = [s for row in rows for s in row]
        found = []
        for k in np.argsort(size)[::-1][:len(names)]:
            ys, xs = np.nonzero(named == k)
            found.append((ys.mean(), xs.mean(), k))
        found.sort()
        cut = len(rows[0])
        order = sorted(found[:cut], key=lambda f: f[1]) + sorted(found[cut:], key=lambda f: f[1])
        for set_, (_, _, k) in zip(names, order):
            mask = (named == k) & on
            ys, xs = np.nonzero(mask)
            pad = 4
            y0, y1, x0, x1 = max(ys.min() - pad, 0), ys.max() + pad, max(xs.min() - pad, 0), xs.max() + pad
            px = np.dstack([im[y0:y1, x0:x1] * mask[y0:y1, x0:x1, None], mask[y0:y1, x0:x1] * 255.0])
            tall = ys.max() - ys.min()
            held = ys.min() - y0 + round(tall * HAND)
            # the middle of the grip: the narrowest place round there
            near = [(np.count_nonzero(px[y, :, 3]), y) for y in range(held - round(tall * 0.03), held + round(tall * 0.06))]
            row = np.nonzero(px[min(near)[1], :, 3])[0]
            wide, light = LOOK.get(set_, (1.0, 1.2))
            small, _ = S.turned(px, (float(np.median(row)), held), LONG / tall, wide)
            small = S.crisp(small, light)
            grips[set_] = S.kept(small, f"{set_}_greatsword_held")
            ys2, xs2 = np.nonzero(small[..., 3] > 60)
            R.icon(small[ys2.min():ys2.max() + 1, xs2.min():xs2.max() + 1], f"{set_}_greatsword")
    (R.ROOT / "data/rig/greatswords.json").write_text(json.dumps(grips, indent=1))
    look(list(grips))


def look(sets: list) -> None:
    out = Image.new("RGB", (10 * 150, 3 * 220), (92, 78, 58))
    for i, set_ in enumerate(sets):
        for n, at in (("greatsword_held", (4, 4)), ("greatsword", (4, 150))):
            p = Image.open(R.ITEMS / f"{set_}_{n}.png").convert("RGBA")
            p = p.resize((p.width * 4, p.height * 4), 0)
            out.paste(p, (i % 10 * 150 + at[0], i // 10 * 220 + at[1]), p)
    out.save("/tmp/l.png")


if __name__ == "__main__":
    main()
