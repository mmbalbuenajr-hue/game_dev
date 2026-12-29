#!/usr/bin/env python3
"""His own head, bare or under each of the old helmets and hoods, as a piece on the shared skeleton (docs/character.md):
assets/art/rig/head_<item>/<view>/helm.png and data/rig/head_<item>.json, cut from the old standing frames. A head doesn't bend, so one
picture a side is enough. `head_bare` is his head with nothing on it. Run after changing his face or an old helmet, then import.
  python3 tools/make_rig_heads.py
"""
import json

import numpy as np
from PIL import Image

from make_sovereign_armor import DIR, F, ROOT, ROWS, SRC
from make_sovereign_parts import FINE, NAMES, chins

# item -> its layer's sheet, and the body under it (helmless: his hair is off)
HEADS = {"bare": (None, "body"), "knight_helm": ("knight_helm", "helmless"), "peasant_hood": ("head", "body"),
         "bark_helm": ("gear/bark_helm", "body"), "gel_hood": ("gear/gel_hood", "body"), "wolfpelt_hood": ("gear/wolfpelt_hood", "body")}


def cell(sheet: str, d: str) -> np.ndarray:
    r = ROWS.index(d)
    return np.asarray(Image.open(DIR / f"{sheet}_idle.png").convert("RGBA"))[r * F:(r + 1) * F, :F].copy()


def main() -> None:
    heads = json.loads((SRC / "heads.json").read_text())["idle"]
    seat = chins(False)
    for item, (layer, body) in HEADS.items():
        views = {}
        for d in NAMES:
            px, rest = cell(body, d), cell("headless", d)
            px[(rest[..., 3] > 0) & (px == rest).all(-1)] = 0  # what the closed helm leaves of him isn't his head
            if layer:
                over = cell(layer, d)
                px[over[..., 3] > 0] = over[over[..., 3] > 0]
            ys, xs = np.nonzero(px[..., 3])
            x0, y0 = xs.min(), ys.min()
            big = np.kron(px[y0:ys.max() + 1, x0:xs.max() + 1], np.ones((FINE, FINE, 1), np.uint8))
            out = ROOT / f"assets/art/rig/head_{item}/{d}"
            out.mkdir(parents=True, exist_ok=True)
            Image.fromarray(np.pad(big, ((2, 2), (2, 2), (0, 0)))).save(out / "helm.png", optimize=True)
            c = heads[d]["0"]
            a = [round((c[0] - x0) * FINE + 2, 1), round((c[1] - 0.4 - y0) * FINE + 2, 1)]
            views[d] = {"helm": {"a": a, "b": [a[0], a[1] - 48]}}
        (ROOT / f"data/rig/head_{item}.json").write_text(json.dumps({"fine": FINE, "views": views, "chin": seat}, indent=1))
    print(", ".join(HEADS))


if __name__ == "__main__":
    main()
