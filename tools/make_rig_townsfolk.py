#!/usr/bin/env python3
"""The townsfolk as pieces for the shared skeleton, like the hunters (docs/character.md "The townsfolk"): assets/art/rig/town_<who>/<view>/<piece>.png and
data/rig/town_<who>.json. Bodies are cut out of their own painted turnarounds (assets/art/characters/townsfolk/source/<who>_turnaround.png: all twenty in
the same pose, 25 px to one of the world), heads are the ones drawn before (make_townsfolk_art.drawn).
  python3 tools/make_rig_townsfolk.py [who ...]      then import, then tools/town_rig_builder.gd
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import binary_erosion

sys.path.insert(0, str(Path(__file__).parent))
import cut_townsfolk as C  # noqa: E402
import make_townsfolk_art as T  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
FINE = 6
STEP = 25.0  # px of the painting for one of the world
VIEWS = ["south", "south_east", "east", "north_east", "north"]
HEM = {"aldous": 26, "jocelin": 24, "edith": 24, "isolde": 18, "rowan": 84, "godric": 78, "bart": 88, "barnaby": 90, "wilkin": 84}  # how high over the ground his coat ends (else 94)
ROBES = {"aldous", "jocelin", "edith", "isolde"}  # no legs are seen under it
# where the near arm is, seen from the side: from .. to, as a part of his width
SIDE = {"bart": (0.18, 0.56), "lucan": (0.18, 0.60), "perrin": (0.30, 0.66), "garrick": (0.17, 0.60), "rowan": (0.28, 0.66), "jocelin": (0.15, 0.52), "aldous": (0.27, 0.60), "tam": (-0.02, 0.47), "edith": (-0.02, 0.42), "barnaby": (0.02, 0.52)}
WIDE = {who: 1.0 + 0.07 * m["wide"] for who, m in T.PEOPLE.items() if m.get("wide")}  # who -> his body so much broader than painted
CLOTH = {}  # who -> [sleeves, legs] where the ones taken from the picture are wrong


def mute(a: np.ndarray, k: float) -> np.ndarray:
    """As quiet, and as light, as their heads are (cut_townsfolk.mute)."""
    a = 255 * (a / 255) ** 0.80
    g = (a @ np.array([0.3, 0.59, 0.11]))[..., None]
    return g + (a - g) * k


def fill(px: np.ndarray, hole: np.ndarray) -> np.ndarray:
    """What an arm hides, painted in from beside it."""
    import cv2
    rgb = np.clip(px[..., :3], 0, 255).astype(np.uint8)
    out = cv2.inpaint(rgb, hole.astype(np.uint8) * 255, 9, cv2.INPAINT_TELEA)
    return np.dstack([out.astype(float), px[..., 3]])


class Man:
    def __init__(self, who: str):
        self.who = who
        a, fg = C.fgmask(who)
        self.rgb = mute(a, 0.80)
        self.on = binary_erosion(fg, iterations=4)  # (its ink line: the game puts one round him)
        self.boxes = C.boxes(fg)
        self.fg = fg
        self.pieces = {v: {} for v in VIEWS}
        self.out = ROOT / f"assets/art/rig/town_{who}"

    def piece(self, view: str, name: str, x0: float, h0: float, x1: float, h1: float, a: tuple, b: tuple, hole=None, cut=None) -> None:
        """A box of the painting: x from the middle of his feet, h over the ground (h0 above h1); a, b: where it hangs, where the next joint is."""
        X, Y = (lambda x: int(round(self.mid + x))), (lambda h: int(round(self.foot - h)))
        l, t, r, d = X(x0), Y(h0), X(x1), Y(h1)
        px = np.dstack([self.rgb[t:d, l:r], self.on[t:d, l:r] * 255.0])
        yy, xx = np.mgrid[t:d, l:r]
        x, h = xx - self.mid, self.foot - yy
        if hole is not None:
            here = hole(x, h)
            px = fill(px, here | (px[..., 3] == 0))
            px[..., 3] = np.maximum(px[..., 3], (here & self.fg[t:d, l:r]) * 255.0)
        if cut is not None:
            px[..., 3] *= cut(x, h)
        wide = WIDE.get(self.who, 1.0)
        size = (max(round((r - l) * FINE / STEP * wide), 1), max(round((d - t) * FINE / STEP), 1))
        px[..., :3] *= px[..., 3:] / 255
        n = np.dstack([np.asarray(Image.fromarray(px[..., c].astype(np.float32)).resize(size, Image.BOX)) for c in range(4)])
        n[..., :3] /= np.maximum(n[..., 3:] / 255, 0.02)
        folder = self.out / view
        folder.mkdir(parents=True, exist_ok=True)
        Image.fromarray(np.clip(n, 0, 255).astype(np.uint8)).save(folder / f"{name}.png", optimize=True)
        k = lambda p: [round((p[0] - x0) * FINE / STEP * wide, 1), round((h0 - p[1]) * FINE / STEP, 1)]
        self.pieces[view][name] = {"a": k(a), "b": k(b)}

    def cut(self) -> None:
        who = self.who
        hem = HEM.get(who, 94)
        for i, view in enumerate(VIEWS):
            x0, _y0, x1, self.foot = self.boxes[i]
            f = self.fg[self.foot - 60:self.foot, x0:x1]
            xs = np.nonzero(f.any(0))[0]
            self.mid = x0 + (xs.min() + xs.max()) / 2
            band = self.fg[self.foot - 250:self.foot - 180, x0 - 20:x1 + 20].mean(0) > 0.4
            xs = np.nonzero(band)[0]
            L, R = x0 - 20 + xs.min() - self.mid, x0 - 20 + xs.max() - self.mid
            half = (R - L) / 2
            # --- arms: [side, from, to]
            if view in ("south", "north"):
                near = 0.37 * half
                arms = [("r" if view == "south" else "l", L - 14, L + near), ("l" if view == "south" else "r", R - near, R + 14)]
                trunk = (L + near - 6, R - near + 6)
            elif view == "south_east":
                arms = [("r", L - 14, L + 0.45 * half), ("l", R - 0.30 * half, R + 14)]
                trunk = (L + 0.40 * half, R - 0.24 * half)
            elif view == "north_east":
                arms = [("l", L - 14, L + 0.34 * half), ("r", R - 0.44 * half, R + 14)]
                trunk = (L + 0.28 * half, R - 0.38 * half)
            else:
                u, v = SIDE.get(who, (-0.02, 0.53))
                arms = [("r", L + u * 2 * half, L + v * 2 * half)]
                trunk = (L - 30, R + 30)
            for side, l, r in arms:
                m = (l + r) / 2
                self.piece(view, "upper_" + side, l, 338, r, 226, (m, 316), (m, 246))
                self.piece(view, "fore_" + side, l, 256, r, 138, (m, 246), (m, 168))
            if view == "east":
                for n in ("upper", "fore"):
                    self.double(view, n)
            # --- trunk and skirt
            u, v = (arms[0][1] + 8, arms[0][2] - 6) if view == "east" else (0, 0)
            behind = (lambda x, h: (x > u) & (x < v) & (h < 330) & (h > 134)) if view == "east" else None
            self.piece(view, "torso", trunk[0], 344, trunk[1], 158, (0, 318), (0, 170), behind, lambda x, h: 1.0 - ((h > 322) & (np.abs(x) < 0)))
            low = hem - (10 if who in ROBES else 4)
            full = (min(L, trunk[0]) - 40, max(R, trunk[1]) + 40)
            in_ = (lambda x, h: (h < 146) | ((x > trunk[0]) & (x < trunk[1]))) if view != "east" else None
            self.piece(view, "tabard", full[0], 196, full[1], low, (0, 170), (0, 35), behind, in_)
            # --- legs
            legs = [("r", -1), ("l", 1)] if view in ("south", "south_east") else ([("l", -1), ("r", 1)] if view != "east" else [("r", 0)])
            for side, way in legs:
                l, r = (-120, 5) if way < 0 else ((-5, 120) if way > 0 else (-110, 110))
                rows = self.fg[self.foot - 36:self.foot - 4, int(self.mid + l):int(self.mid + r)].any(0)
                xs = np.nonzero(rows)[0]
                bl, br = l + xs.min(), l + xs.max()
                m = (bl + br) / 2
                self.piece(view, "boot_" + side, bl - 6, 50, br + 6, -2, (m, 40), (m, 0))
                if who not in ROBES:
                    ls = np.nonzero(self.fg[self.foot - hem + 10:self.foot - 48, int(self.mid + l):int(self.mid + r)].mean(0) > 0.5)[0]
                    ll, lr = (l + ls.min(), l + ls.max()) if len(ls) else (bl, br)
                    m = (ll + lr) / 2
                    self.piece(view, "shin_" + side, ll - 6, hem - 6, lr + 6, 40, (m, hem - 10), (m, 42))
                    self.piece(view, "thigh_" + side, ll - 6, hem - 6, lr + 6, 40, (m, hem - 10), (m, 44))
            if view == "east":
                for n in ("boot", "shin", "thigh"):
                    self.double(view, n)
            self.head(view, i)
            if view == "south":
                self.colors()
        self.save()

    def double(self, view: str, name: str) -> None:
        """Seen from the side the far one is the near one again."""
        if name + "_r" not in self.pieces[view]:
            return
        Image.open(self.out / view / f"{name}_r.png").save(self.out / view / f"{name}_l.png", optimize=True)
        self.pieces[view][name + "_l"] = self.pieces[view][name + "_r"]

    def colors(self) -> None:
        def middle(name: str, rows: slice) -> str:
            px = np.asarray(Image.open(self.out / "south" / f"{name}.png")).astype(float)[rows]
            px = px[px[..., 3] > 200][:, :3]
            return "%02x%02x%02x" % tuple(int(v) for v in np.median(px, 0) * 0.82)
        self.cloth = CLOTH.get(self.who, [middle("upper_r", slice(4, 16)), middle("tabard" if self.who in ROBES else "shin_r", slice(None))])

    def head(self, view: str, row: int) -> None:
        face = T.drawn(self.who, row).copy()
        m = T.PEOPLE[self.who]
        T.man(m, "idle", row, 0)  # (works out where this head sits: T.SEAT)
        dx, dy = T.seats("idle")[row, 0]
        neck = np.array(T.JOINTS["anims"]["idle"][T.ROWS[row]][0][T.NAMES["neck"]]) + [24, 40]
        hx, hy = 23.0 + dx + (0.5 if 3 <= row <= 7 else 0), 16.2 + dy
        ox, oy = T.SEAT[self.who, row]
        at = (int(np.floor(hx)) - 24 + ox, int(round(hy)) - 24 + oy)
        ys, xs = np.nonzero(face[..., 3])
        x0, y0 = xs.min(), ys.min()
        Image.fromarray(face[y0:ys.max() + 1, x0:xs.max() + 1]).save(self.out / view / "helm.png", optimize=True)
        seat = [int(np.floor(neck[0])) - at[0] - int(x0) + 1, int(round(neck[1])) - at[1] - int(y0) - 3]
        self.pieces[view]["helm"] = {"a": seat, "b": [seat[0], seat[1] - 8]}

    def save(self) -> None:
        ink = np.array([int(self.cloth[0][k:k + 2], 16) for k in (0, 2, 4)]) * 0.16 + [22, 12, 10]
        (ROOT / f"data/rig/town_{self.who}.json").write_text(json.dumps({"fine": FINE, "cloth": self.cloth, "ink": "%02x%02x%02x" % tuple(int(v) for v in ink),
            "crisp": 0.9, "broad": 1.0 + 0.11 * T.PEOPLE[self.who].get("wide", 0), "tall": T.PEOPLE[self.who].get("tall", 0), "views": self.pieces}, separators=(",", ":")))


if __name__ == "__main__":
    for who in sys.argv[1:] or T.PEOPLE:
        Man(who).cut()
        print(who, end=" ", flush=True)
    print("made")
