#!/usr/bin/env python3
"""The weapons of the later classes, one for every armor set (2 Jan 2027): cut out of OpenArt sheets (assets/art/rig/source/<class>/oa_<class>_1.png, _2.png) and brought
down to the world's px, the way tools/make_swords.py does it: <set>_<class>_held.png (point up right, the right hand at the item's grip; a bow stands upright as it is held)
and <set>_<class>.png (16 x 16, the bag); the hands' places go to data/rig/weapon_grips.json (a bow: also where its string is tied).
  python3 tools/make_weapons.py [class ..]"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import binary_closing, label

sys.path.insert(0, str(Path(__file__).parent))
import make_rig_sets as R  # noqa: E402
import make_swords as S  # noqa: E402

ONE = ["pyre", "furnace", "lion", "dawn", "lantern", "bear", "storm", "beetle", "raven", "grave", "thorn", "ivy", "mushroom", "knight"]
TWO = ["steppe", "jade", "ossuary", "ram", "alchemist", "plague", "toad", "deepsea", "drowned", "turtle", "tide", "pike", "rootwarden", "slimeguard", "wolfpelt"]
## class -> px from end to end (he himself: 27), how far down the right hand is (0 the point), wider by, and one single row?
KINDS = {"greatsword": (34.0, 0.80, 1.0, False), "bow": (29.0, 0.5, 1.0, False), "staff": (37.0, 0.68, 1.15, False), "gauntlet": (11.0, 0.30, 0.95, False),
         "daggers": (15.5, 0.80, 1.1, False), "spear": (41.0, 0.76, 1.35, True), "battleaxe": (31.0, 0.66, 0.95, False)}
LIGHT = {"plague": 1.5, "raven": 1.5, "grave": 1.4, "drowned": 1.4, "rootwarden": 1.4, "knight": 1.15, "storm": 1.1, "steppe": 1.15, "bear": 1.1, "tide": 1.05, "ram": 1.15, "mushroom": 1.15}
WIDE = {("greatsword", "plague"): 1.4, ("greatsword", "dawn"): 1.25, ("greatsword", "lantern"): 1.2, ("greatsword", "knight"): 1.25, ("greatsword", "raven"): 0.9, ("greatsword", "alchemist"): 1.2,
        ("daggers", "plague"): 1.5, ("daggers", "dawn"): 1.3, ("spear", "plague"): 1.7, ("spear", "drowned"): 1.5, ("spear", "deepsea"): 1.5}


def main() -> None:
    path = R.ROOT / "data/rig/weapon_grips.json"
    grips = json.loads(path.read_text()) if path.exists() else {}
    want = [a for a in sys.argv[1:] if a in KINDS] or list(KINDS)
    for kind in want:
        long, at, broad, one_row = KINDS[kind]
        grips[kind] = {}
        for sheet, names in ((1, ONE), (2, TWO)):
            im = np.asarray(Image.open(R.ART / f"source/{kind}/oa_{kind}_{sheet}.png").convert("RGB")).astype(float)
            on = R.solid(im, 16.0)
            if (kind, sheet) == ("spear", 2): # (some touch each other: cut halfway between them)
                mids = [v * im.shape[1] / 900 for v in (40, 99, 158, 220, 282, 340, 400, 462, 523, 583, 646, 705, 763, 817, 872)]
                for a, b in zip(mids, mids[1:]):
                    on[:, int((a + b) / 2) - 3:int((a + b) / 2) + 3] = False
            named, _n = label(binary_closing(on, iterations=2))
            size = np.bincount(named.ravel())
            size[0] = 0
            found = []
            for k in np.argsort(size)[::-1][:len(names)]:
                ys, xs = np.nonzero(named == k)
                found.append(((ys.min() + ys.max()) / 2, (xs.min() + xs.max()) / 2, k))
            found.sort()
            cut = len(names) if one_row else 7 if sheet == 1 else 8
            order = sorted(found[:cut], key=lambda f: f[1]) + sorted(found[cut:], key=lambda f: f[1])
            for set_, (_, _, k) in zip(names, order):
                mask = (named == k) & on
                ys, xs = np.nonzero(mask)
                y0, y1, x0, x1 = max(ys.min() - 4, 0), ys.max() + 4, max(xs.min() - 4, 0), xs.max() + 4
                px = np.dstack([im[y0:y1, x0:x1] * mask[y0:y1, x0:x1, None], mask[y0:y1, x0:x1] * 255.0])
                grips[kind][set_] = one(kind, set_, px, ys.max() - ys.min(), ys.min() - y0, long, at, broad * WIDE.get((kind, set_), 1.0), LIGHT.get(set_, 1.2))
    path.write_text(json.dumps(grips, separators=(",", ":")))
    for kind in want:
        look(kind, list(grips[kind]))


def one(kind, set_, px, tall, top, long, at, wide, light) -> list:
    held = top + round(tall * at)
    near = [(np.count_nonzero(px[y, :, 3]), y) for y in range(held - round(tall * 0.03), held + round(tall * 0.05))]
    row = np.nonzero(px[min(near)[1], :, 3])[0]
    hand = (float(np.median(row)), held)
    small, _ = S.turned(px, hand, (long if kind != "bow" else 24.0) / tall, wide)
    small = S.crisp(small, light)
    ys, xs = np.nonzero(small[..., 3] > 60)
    if kind in ("gauntlet", "daggers"): # (drawn larger for the bag than they are in the hand)
        big, _ = S.turned(px, hand, 19.0 / tall, wide)
        big = S.crisp(big, light)
        ys, xs = np.nonzero(big[..., 3] > 60)
        R.icon(big[ys.min():ys.max() + 1, xs.min():xs.max() + 1], f"{set_}_{kind}")
    else:
        R.icon(small[ys.min():ys.max() + 1, xs.min():xs.max() + 1], f"{set_}_{kind}")
    if kind != "bow":
        return S.kept(small, f"{set_}_{kind}_held")
    S.kept(small, f"{set_}_{kind}_stowed")
    # upright, as it is held, tips to the left
    s = long / tall
    up = S.UP
    w, h = 24, 36
    inv = up_inv = 1.0 / (s * up)
    a = np.array([12.0, 18.0]) * up
    got = np.dstack([np.asarray(Image.fromarray(px[..., k].astype(np.float32)).transform((w * up, h * up), Image.AFFINE,
                     (inv / 1.15, 0, hand[0] - a[0] * inv / 1.15, 0, up_inv, hand[1] - a[1] * up_inv), Image.BILINEAR)) for k in range(4)])
    m = got.reshape(h, up, w, up, 4).mean((1, 3))
    m = np.dstack([np.clip(m[..., :3] / np.maximum(m[..., 3:] / 255, 0.02), 0, 255), m[..., 3]])
    pic = R.edged(S.crisp(m, light), 100)
    x0, y0, x1, y1 = pic.getbbox()
    pic.crop((x0, y0, x1, y1)).save(R.ITEMS / f"{set_}_{kind}_held.png")
    al = np.asarray(pic.crop((x0, y0, x1, y1)))[..., 3] > 0
    tips = []
    for rows in (range(1, 5), range(al.shape[0] - 5, al.shape[0] - 1)):
        best = min(((int(np.nonzero(al[y])[0][0]), y) for y in rows if al[y].any()))
        tips += [best[0] + 1, best[1]]
    return [13 - x0, 19 - y0, *tips]


def look(kind: str, sets: list) -> None:
    out = Image.new("RGB", (15 * 130, 2 * 210), (92, 78, 58))
    for i, set_ in enumerate(sets):
        for n, at in ((f"{kind}_held", (4, 4)), (kind, (4, 142))):
            p = Image.open(R.ITEMS / f"{set_}_{n}.png").convert("RGBA")
            p = p.resize((p.width * 4, p.height * 4), 0)
            out.paste(p, (i % 15 * 130 + at[0], i // 15 * 210 + at[1]), p)
    out.save(f"/tmp/l_{kind}.png")


if __name__ == "__main__":
    main()
