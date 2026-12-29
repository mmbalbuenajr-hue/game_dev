#!/usr/bin/env python3
"""The Storm Sovereign's armor as separate pieces -> assets/art/rig/sovereign/<view>/<piece>.png and data/rig/sovereign.json.

The outlines and joints are those of tools/make_sovereign_armor.py (VIEWS), on the same OpenArt turnaround. Five views (south,
south_east, east, north_east, north; the other three are mirrored in the game). 6 px of a piece are one of the world: twice as fine
as it is shown. In the json: `a` where a piece hangs on its joint and `b` where the next joint is, in px of its picture.
Each piece can be painted over by hand: keep its size (this tool overwrites them: then don't run it again). docs/character.md
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, label

sys.path.insert(0, str(Path(__file__).parent))
from make_sovereign_armor import DIR, F, K, ROOT, ROWS, SRC, VIEWS, WIDE  # noqa: E402

FINE = 6
OUT = ROOT / "assets/art/rig/sovereign"
NAMES = ["south", "south_east", "east", "north_east", "north"]


def main() -> None:
    im = np.asarray(Image.open(SRC / "oa_turnaround.png").convert("RGB")).astype(float)
    on = np.abs(im - im[:24, :24].reshape(-1, 3).mean(0)).max(-1) > 24
    holes, _n = label(~on)
    on |= (np.bincount(holes.ravel()) < 220)[holes]
    data = {"fine": FINE, "views": {}, "chin": chins()}
    for view, pieces in zip(NAMES, VIEWS):
        pieces = dict(pieces)
        for s in ("r", "l"):  # the boot turns by itself: cut off the shin at the ankle, both a little past it
            poly, (knee, ankle) = pieces["shin_" + s]
            y = ankle[1] - 8
            pieces["boot_" + s] = (poly, [(ankle[0], y), (ankle[0], y + 30)], (y - 9, 9999))
            pieces["shin_" + s] = (poly, [knee, (ankle[0], y)], (0, y + 7))
        table = {}
        for name, (poly, bone, *band) in pieces.items():
            xs, ys = [p[0] for p in poly], [p[1] for p in poly]
            x0, y0, x1, y1 = (int(v * K) for v in (min(xs) - 2, min(ys) - 2, max(xs) + 2, max(ys) + 2))
            m = Image.new("L", (x1 - x0, y1 - y0))
            ImageDraw.Draw(m).polygon([(x * K - x0, y * K - y0) for x, y in poly], fill=255)
            keep = (np.asarray(m) > 0) & on[y0:y1, x0:x1]
            if band:
                rows = np.arange(y0, y1)[:, None]
                keep &= (rows >= band[0][0] * K) & (rows < band[0][1] * K)
            yy, xx = np.nonzero(keep)
            x0, x1, y0, y1 = x0 + xx.min(), x0 + xx.max() + 1, y0 + yy.min(), y0 + yy.max() + 1
            keep = keep[yy.min():yy.max() + 1, xx.min():xx.max() + 1]
            s = WIDE["shin" if name[:4] == "boot" else name.split("_")[0]] * FINE / K
            w, h = max(round((x1 - x0) * s), 3), max(round((y1 - y0) * s), 3)
            px = np.dstack([im[y0:y1, x0:x1] * keep[..., None], keep * 255.0]).astype(np.float32)
            small = np.dstack([np.asarray(Image.fromarray(px[..., c]).resize((w, h), Image.BOX)) for c in range(4)])
            al = np.maximum(small[..., 3:] / 255, 0.02)
            rgb = small[..., :3] / al
            soft = np.dstack([gaussian_filter(small[..., c], 2.2) / np.maximum(gaussian_filter(small[..., 3] / 255, 2.2), 0.02) for c in range(3)])
            rgb = np.clip(rgb + (rgb - soft) * 0.45, 0, 255)
            pic = np.zeros((h + 4, w + 4, 4), np.uint8)
            pic[2:-2, 2:-2] = np.dstack([rgb, small[..., 3]])
            (OUT / view).mkdir(parents=True, exist_ok=True)
            Image.fromarray(pic).save(OUT / view / f"{name}.png", optimize=True)
            table[name] = {"a": spot(bone[0], x0, y0, s), "b": spot(bone[1], x0, y0, s)}
        data["views"][view] = table
    (ROOT / "data/rig").mkdir(exist_ok=True)
    (ROOT / "data/rig/sovereign.json").write_text(json.dumps(data, indent=1))
    print(sum(len(v) for v in data["views"].values()), "pieces;", data["chin"])


def spot(p, x0, y0, s) -> list:
    return [round((p[0] * K - x0) * s + 2, 1), round((p[1] * K - y0) * s + 2, 1)]


def chins(snout: bool = True) -> dict:
    """Where his chin is from the root of his neck, when he stands (px of the world), the two sides made alike."""
    skel = json.loads((ROOT / "data/player/peasant_skeleton.json").read_text())
    heads = json.loads((SRC / "heads.json").read_text())["idle"]
    n = skel["names"]
    out = {}
    for d in ROWS:
        j = skel["anims"]["idle"][d][0]
        neck = [(j[n.index("shoulder_r")][k] + j[n.index("shoulder_l")][k]) / 2 for k in (0, 1)]
        c = heads[d]["0"]
        out[d] = [c[0] - F / 2 - neck[0], c[1] - (F - 12) - neck[1] - 0.4]
    if snout:
        out["east"][0], out["west"][0] = 0.7, -0.7  # (his snout reaches far out: seated on the neck, not on the chin)
    twin = {"south": "south", "south_east": "south_west", "east": "west", "north_east": "north_west", "north": "north"}
    return {a: [round((out[a][0] - out[b][0]) / 2, 2), round((out[a][1] + out[b][1]) / 2, 2)] for a, b in twin.items()}


if __name__ == "__main__":
    main()
