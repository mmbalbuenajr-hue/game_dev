#!/usr/bin/env python3
"""The plain steel weapon of each later class as a painted icon for the round buttons: cut out of the class's first OpenArt sheet (the knight's, last in its second row; the spear's
last in its one row), laid point up right. -> assets/art/ui/hud/frame/weapons.png, 96 px each, in the order of make_weapons.KINDS. python3 tools/make_wheel_weapons.py"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import binary_closing, label

sys.path.insert(0, str(Path(__file__).parent))
import make_rig_sets as R  # noqa: E402
import make_weapons as W  # noqa: E402

THICK = {"greatsword": 1.5, "spear": 2.2, "staff": 1.7, "bow": 1.2, "battleaxe": 1.35, "daggers": 1.15, "gauntlet": 1.0}
sheet = Image.new("RGBA", (96 * len(W.KINDS), 96))
for i, (kind, (_, _, _, one_row)) in enumerate(W.KINDS.items()):
    im = np.asarray(Image.open(R.ART / f"source/{kind}/oa_{kind}_1.png").convert("RGB")).astype(float)
    on = R.solid(im, 16.0)
    named, _n = label(binary_closing(on, iterations=2))
    size = np.bincount(named.ravel())
    size[0] = 0
    found = []
    for k in np.argsort(size)[::-1][:14]:
        ys, xs = np.nonzero(named == k)
        found.append(((ys.min() + ys.max()) / 2, (xs.min() + xs.max()) / 2, k))
    found.sort()
    k = max(found if one_row else found[7:], key=lambda f: f[1])[2]
    mask = (named == k) & on
    ys, xs = np.nonzero(mask)
    px = np.dstack([np.clip(im * 1.25, 0, 255), mask * 255.0])[ys.min():ys.max() + 1, xs.min():xs.max() + 1].astype(np.uint8)
    p = Image.fromarray(px)
    s = 400 / p.height
    p = p.resize((max(int(p.width * s * THICK[kind]), 2), 400), Image.LANCZOS)
    p = p.rotate(-45, Image.BICUBIC, expand=True)
    p = p.crop(p.getbbox())
    s = 92 / max(p.size)
    p = p.resize((int(p.width * s), int(p.height * s)), Image.LANCZOS)
    sheet.alpha_composite(p, (i * 96 + (96 - p.width) // 2, (96 - p.height) // 2))
sheet.save(R.ROOT / "assets/art/ui/hud/frame/weapons.png")
