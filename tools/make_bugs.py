#!/usr/bin/env python3
"""The spiders and the Corrupted Bloom (docs/factions.md): bodies and leg pieces out of their painted sheets; the legs are hung on and moved by the game
(BugRig, BloomRig). -> assets/art/monsters/spiders/bugs.png, data/monsters/spiders/bugs.json; assets/art/monsters/nature/bloom.png, data/monsters/nature/bloom.json"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import binary_dilation, binary_erosion, binary_fill_holes, find_objects, label

sys.path.insert(0, str(Path(__file__).parent))
import make_goblins as g  # noqa: E402

VIEWS = ["south", "south_east", "east", "north_east", "north"]
# where on the picture the legs are joined to it (share of its width and height), for each side
JOIN = {"small": [(0.5, 0.74), (0.66, 0.69), (0.66, 0.70), (0.76, 0.72), (0.5, 0.60)], "brood": [(0.5, 0.72), (0.62, 0.69), (0.71, 0.68), (0.80, 0.70), (0.5, 0.60)]}
KINDS = {"woodland": (0, 13.0), "venom": (1, 11.0), "webspinner": (2, 11.5), "armored": (3, 9.4)}


def things(path, least, closed=9, bright=(0.76, 1.2), gaps=2600):
    a = np.asarray(Image.open(path).convert("RGB")).astype(float)
    a = np.stack([np.pad(a[..., c], 30, constant_values=np.median(a[:12, :, c])) for c in range(3)], 2)
    fg = np.abs(a - np.median(a[:20].reshape(-1, 3), 0)).max(2) > 17
    lab, _n = label(binary_dilation(fg, iterations=closed))
    out = []
    for i, s in enumerate(find_objects(lab)):
        on = fg[s] & (lab[s] == i + 1)
        if on.sum() > least:
            ys, xs = np.nonzero(on)
            t, b, l, r = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
            on = on[t:b, l:r]
            holes, _m = label(~on)
            small = np.bincount(holes.ravel()) < gaps
            small[0] = False
            out.append(((s[1].start + (l + r) / 2) / a.shape[1], (s[0].start + (t + b) / 2) / a.shape[0], g.bright(a[s][t:b, l:r], *bright), on | small[holes]))
    return out


def piece(sheet, rgb, on, step):
    on = binary_erosion(np.pad(on, 1), iterations=2)[1:-1, 1:-1]
    c, A = g.down(rgb, on, step)
    return sheet.add(np.dstack([c, np.clip(A * 1.15, 0, 1) * 255])), c.shape[1], c.shape[0]


def spiders():
    src = g.ROOT / "assets/art/monsters/spiders/source"
    sheet, out = g.Sheet(1024), {"_about": "Made by tools/make_bugs.py", "bodies": {}, "legs": {}}
    all_ = things(src / "spiders.png", 5000)
    for kind, (row, px) in KINDS.items():
        mine = sorted([t for t in all_ if row / 4 <= t[1] < (row + 1) / 4], key=lambda t: t[0])
        assert len(mine) == 5, (kind, len(mine))
        out["bodies"][kind] = {}
        for v, t, j in zip(VIEWS, mine, JOIN["small"]):
            at, w, h = piece(sheet, t[2], t[3], px / 4)
            out["bodies"][kind][v] = {"at": at, "a": [round(w * j[0], 1), round(h * j[1], 1)]}
    mine = sorted(things(src / "broodmother.png", 20000, 4, (0.72, 1.15), 260), key=lambda t: t[0])
    assert len(mine) == 5, len(mine)
    out["bodies"]["brood"] = {}
    for v, t, j in zip(VIEWS, mine, JOIN["brood"]):
        at, w, h = piece(sheet, t[2], t[3], 4.2 / 2)
        out["bodies"]["brood"][v] = {"at": at, "a": [round(w * j[0], 1), round(h * j[1], 1)]}
    legs = things(src / "legs.png", 2500, 6)
    rows = sorted(legs, key=lambda t: t[1])
    assert len(rows) == 15, len(rows)
    for i, (kind, long) in enumerate((("woodland", 60), ("venom", 70), ("webspinner", 70), ("armored", 84), ("brood", 190))):  # px of the thigh on the sheet
        q = sorted(rows[i * 3:i * 3 + 3], key=lambda t: t[0])
        step = q[0][3].shape[1] / long
        out["legs"][kind] = []
        for t in q:
            at, w, h = piece(sheet, t[2], t[3], step)
            out["legs"][kind].append({"at": at})
    sheet.save(g.ROOT / "assets/art/monsters/spiders/bugs.png")
    (g.ROOT / "data/monsters/spiders/bugs.json").write_text(json.dumps(out, separators=(",", ":")))
    print("bugs", sheet.y + sheet.high)


def bloom():
    sheet, out = g.Sheet(512), {"_about": "Made by tools/make_bugs.py"}
    q = things(g.ROOT / "assets/art/monsters/nature/source/bloom.png", 6000)
    top, low = sorted([t for t in q if t[1] < 0.5], key=lambda t: t[0]), sorted([t for t in q if t[1] >= 0.5], key=lambda t: t[0])
    assert len(top) == 4 and len(low) == 4, (len(top), len(low))
    for name, t in zip(("foot", "stem", "bud", "open", "open_side", "bud_side", "open_back", "pod"), top + low):
        at, w, h = piece(sheet, t[2], t[3], 15.5 / 4)
        out[name] = {"at": at}
    sheet.save(g.ROOT / "assets/art/monsters/nature/bloom.png")
    (g.ROOT / "data/monsters/nature/bloom.json").write_text(json.dumps(out, separators=(",", ":")))
    print("bloom", sheet.y + sheet.high)


spiders()
bloom()
