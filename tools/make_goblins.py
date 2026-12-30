#!/usr/bin/env python3
"""The goblins as pieces on a skeleton (docs/goblins.md): assets/art/monsters/goblins/<kind>.png (all pieces of all looks, FINE px to one of the world)
and data/monsters/goblins/<kind>.json (where each lies, and where it hangs on its bone).
Every kind is one painted sheet (source/<kind>.png): three individuals, one to a row, each from five sides, all standing in the same pose. So the joints are
measured once (KINDS), turned into bones in 3D, and seen from each side they say where to cut. Heads are brought down to the world's own px here, eyes and
tusks kept (head()); body and limbs stay finer and are brought down in the game (goblin_stage.gdshader).
The moves on these bones: tools/make_goblin_moves.py.
  python3 tools/make_goblins.py [kind ...]      then import
"""
import json
import math
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image
from scipy.ndimage import binary_dilation, binary_erosion, binary_opening, find_objects, label

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets/art/monsters/goblins/source"
ART = ROOT / "assets/art/monsters/goblins"
DATA = ROOT / "data/monsters/goblins"
FINE = 4  # px of a piece to one of the world
DEEP, HIGH = 0.4, 0.88  # how much of depth and height is seen from up here
VIEWS = {"south": (0, 1), "south_east": (0.7071, 0.7071), "east": (1, 0), "north_east": (0.7071, -0.7071), "north": (0, -1)}

# px of the painting: `px` for one of the world; joints from the middle of the feet: out to the side, up. `r`: half as thick as arm, forearm, thigh, shin;
# `chest`, `belly`: half as wide as the trunk at the top and at the hips; `hem`: how high over the ground the skirt ends at its sides, and in the middle
# (and how wide the middle is); `robe`: no legs are seen
KINDS = {
    "grunt": dict(px=14.8, neck=218, shoulder=(52, 206), elbow=(70, 158), hand=(80, 106), hip=(25, 113), knee=(38, 68), ankle=(48, 22), r=(20, 24, 24, 24), chest=46, belly=52, hem=(84, 52, 24)),
    "spear": dict(px=13.0, neck=199, shoulder=(52, 186), elbow=(68, 144), hand=(77, 100), hip=(24, 99), knee=(35, 61), ankle=(45, 26), r=(23, 25, 24, 26), chest=44, belly=50, hem=(97, 92, 60)),
    "archer": dict(px=13.7, neck=202, shoulder=(54, 184), elbow=(72, 143), hand=(82, 100), hip=(24, 90), knee=(35, 58), ankle=(45, 26), r=(22, 25, 24, 26), chest=46, belly=52, hem=(78, 74, 60)),
    "shaman": dict(px=12.8, neck=202, shoulder=(58, 174), elbow=(78, 132), hand=(90, 90), hip=(25, 92), knee=(28, 50), ankle=(34, 14), r=(24, 28, 24, 24), chest=52, belly=60, hem=(10, 10, 60), robe=True),
    "brute": dict(px=10.2, neck=290, shoulder=(96, 270), elbow=(124, 200), hand=(130, 125), hip=(50, 125), knee=(60, 78), ankle=(68, 26), r=(42, 40, 44, 42), chest=84, belly=96, hem=(78, 62, 40)),
    "chief": dict(px=8.6, neck=251, shoulder=(76, 232), elbow=(98, 176), hand=(107, 126), hip=(34, 116), knee=(48, 74), ankle=(55, 26), r=(30, 30, 30, 34), chest=58, belly=56, hem=(98, 64, 34)),
}


def figures(kind: str):
    """-> rgb, what isn't background, [[box of row, side]]"""
    im = Image.open(SRC / f"{kind}.png").convert("RGB")
    a = np.asarray(im).astype(float)
    H, W = a.shape[:2]
    yy, xx = np.mgrid[0:H, 0:W]
    X = np.stack([np.ones(H * W), xx.ravel() / W, yy.ravel() / H, (xx.ravel() / W) ** 2, (yy.ravel() / H) ** 2, (xx * yy).ravel() / W / H], 1)
    m = (np.abs(a - np.median(a[:20].reshape(-1, 3), 0)).max(2) < 14).ravel()
    idx = np.nonzero(m)[0][::50]
    bg = np.stack([(X @ np.linalg.lstsq(X[idx], a[..., c].ravel()[idx], rcond=None)[0]).reshape(H, W) for c in range(3)], 2)
    near = binary_opening(np.abs(a - bg).max(2) < 9, iterations=2)
    lab, n = label(near)
    keep = np.bincount(lab.ravel()) > 150
    keep[0] = False
    fg = binary_opening(~keep[lab], iterations=1)
    holes, n = label(~fg)  # steel as grey as the paper isn't a hole
    small = np.bincount(holes.ravel()) < 420
    small[0] = False
    if kind == "chief":
        fg |= small[holes]
    lab, n = label(binary_dilation(fg, iterations=7))
    boxes = []
    for i, s in enumerate(find_objects(lab)):
        ys, xs = np.nonzero(fg[s] & (lab[s] == i + 1))
        if len(ys) > 6000:
            boxes.append((s[0].start + ys.min(), s[0].start + ys.max() + 1, s[1].start + xs.min(), s[1].start + xs.max() + 1, i + 1))
    rows = [sorted([b for b in boxes if r * H / 3 <= (b[0] + b[1]) / 2 < (r + 1) * H / 3], key=lambda b: b[2]) for r in range(3)]
    assert all(len(r) == 5 for r in rows), [len(r) for r in rows]
    return a, fg, lab, rows


def bones(k: dict) -> dict:
    """The joints as he stands, in px of the painting: right, forward, up."""
    j = {"neck": (0, 0, k["neck"] / HIGH), "pelvis": (0, 0, (k["hip"][1] + 8) / HIGH)}
    for s, sign in (("r", 1), ("l", -1)):
        for n in ("shoulder", "elbow", "hand", "hip", "knee", "ankle"):
            j[f"{n}_{s}"] = (sign * k[n][0], 0, k[n][1] / HIGH)
    return {n: np.array(v, float) for n, v in j.items()}


def seen(p, look) -> np.ndarray:
    return np.array([p[1] * look[0] - p[0] * look[1], DEEP * (p[0] * look[0] + p[1] * look[1]) - HIGH * p[2]])


def from_line(x, y, a, b):
    """How far from the line a-b, and how far along it."""
    d = b - a
    t = np.clip(((x - a[0]) * d[0] + (y - a[1]) * d[1]) / max(d.dot(d), 1e-6), 0, 1)
    return np.hypot(x - a[0] - d[0] * t, y - a[1] - d[1] * t), t


def is_head(kind: str, row: int, view: str, x, h):
    """What of him is his head: x from the middle of his feet, h over the ground."""
    side = {"south": 0, "south_east": 1, "east": 2, "north_east": 1, "north": 0}[view]
    fwd = [0, 10, 14][side]
    c = np.abs(x - fwd)
    if kind == "grunt":
        return h > 224 if side < 2 else h > 218
    if kind == "spear":
        return (h > 211) | ((h > 201) & (c < 40))
    if kind == "archer":
        back = (x < -44) if view in ("east", "south_east") else (x > 52) if view in ("south", "north") else (x < -52)
        if row == 2:
            return (h > 214) & ~back
        return ((h > 222) | ((h > 208) & (c < 46))) & ~(back & (h < 300))
    if kind == "shaman":
        if row == 1:
            return (h > 226) | ((h > 176) & (np.abs(x - [0, 20, 40][side]) < 34) & (view not in ("north", "north_east")))
        return (h > 240) | ((h > 168) & (np.abs(x - [0, 26, 48][side]) < 32) & (view not in ("north", "north_east")))
    if kind == "brute":
        far = [0, 22, 44][side]
        low = 238 if row == 2 and view in ("south", "south_east", "east") else 292
        inner = {0: -14, 1: -26, 2: -14}[row]  # (from the side his shoulder is before it)
        return ((np.abs(x - far) < 40) if side < 2 else (x > far + inner) & (x < far + 60)) & (h > low + (18 if view.startswith("north") else 0))
    if kind == "chief":
        far = [0, 8, 14][side]
        if row == 1:
            return ((h > 300) & (np.abs(x - far) < 80)) | ((h > 256) & (np.abs(x - far) < 42))
        fur = {"south": 258, "south_east": 262, "east": 274, "north_east": 286, "north": 288}[view] if row == 0 else 256
        return ((h > 292) & (np.abs(x - far) < 80)) | ((h > fur) & (np.abs(x - far) < (46 if row == 2 else 37)))


def fill(rgb, hole, keep):
    """Paints the hole in from what is round it."""
    m = (hole | ~keep).astype(np.uint8) * 255
    return cv2.inpaint(np.clip(rgb, 0, 255).astype(np.uint8), m, 5, cv2.INPAINT_TELEA).astype(float)


def bright(a, k=0.80, rich=1.06):
    a = 255 * (a / 255) ** k
    g = (a @ np.array([0.3, 0.59, 0.11]))[..., None]
    return g + (a - g) * rich


def down(rgb, on, step):
    """Brought down so many times, only by what is covered."""
    h, w = on.shape
    size = (max(round(w / step), 1), max(round(h / step), 1))
    al = on.astype(np.float32)
    A = cv2.resize(al, size, interpolation=cv2.INTER_AREA)
    c = np.dstack([cv2.resize((rgb[..., i] * al).astype(np.float32), size, interpolation=cv2.INTER_AREA) for i in range(3)])
    return c / np.maximum(A, 0.02)[..., None], A


def head(rgb, on, step, mid, base, whole, kind, row=0, view=""):
    """A head in the world's own px with its outline: crisper than it averages out to; eyes and teeth, too small to come through, are put where they are."""
    h, w = on.shape
    # the grid of the world's px is laid so that the neck is on a line of it
    padl, padt = int(math.ceil(mid / step) * step - mid) + int(step), int(math.ceil(base / step) * step - base) + int(step)
    W, H = int((w + padl) / step + 2) * step, int((h + padt) / step + 2) * step
    W, H = int(round(W)), int(round(H))
    big = np.zeros((H, W, 3)); m = np.zeros((H, W), bool)
    big[padt:padt + h, padl:padl + w] = rgb
    m[padt:padt + h, padl:padl + w] = on
    him = np.zeros((H, W), np.float32)
    him[padt:padt + h, padl:padl + w] = whole
    c, A = down(big, m, step)
    blur = cv2.GaussianBlur(c.astype(np.float32), (0, 0), 1.0)
    c = c + (c - blur) * 0.8
    lit = A > 0.45
    R, G, B = big[..., 0], big[..., 1], big[..., 2]
    eye = m & ((R > 160) & (G > 128) & (B < 120) & (R - B > 88) & (G > R * 0.72) if kind == "grunt" else (R > 205) & (G > 150) & (B < 100) & (R - B > 120) if kind == "archer" else (R > 168) & (G > 138) & (B < 112) & (R - B > 92))
    tusk = m & (R > 185) & (G > 172) & (B > 140) & (np.abs(R - G) < 34)
    ys, xs = np.nonzero(eye)
    got = []
    lab, n = label(binary_dilation(eye, iterations=2))
    for i in range(1, n + 1):
        yy, xx = np.nonzero(eye & (lab == i))
        if len(yy) < 7:
            continue
        cy, cx = int(yy.mean() / H * c.shape[0]), int(xx.mean() / W * c.shape[1])
        got.append((float((R - B)[yy, xx].mean()) + min(len(yy), 40), cy, cx))
    got.sort(reverse=True)
    if kind != "shaman" and view == "south" and got:  # both eyes or none
        _n, cy, cx = got[0]
        other = int(round(2 * (mid + padl) / step - 1 - cx))
        got = [got[0], got[1] if len(got) > 1 and got[1][1] == cy else (0, cy, other)]
    for _n, cy, cx in got[:2]:
        if lit[cy, cx]:
            c[cy, cx] = (250, 214, 74)
            if cy > 0:  # the brow over it
                c[cy - 1, cx] = c[cy - 1, cx] * 0.45
    if kind == "shaman":  # the holes of the skull, something green alight in them
        bone = m & (big.min(2) > 120)
        hull = cv2.morphologyEx(bone.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((27, 27), np.uint8)) > 0
        lab, n = label(binary_opening(hull & m & (big.max(2) < 88), iterations=2))
        holes = sorted([(-(lab == i).sum(), *np.argwhere(lab == i).mean(0)) for i in range(1, n + 1)])
        low, high = (12, 48) if row == 0 else (24, 64)  # over his neck
        far = {"south": 0, "south_east": 24, "east": 38}.get(view, 999)
        holes = [q for q in holes if q[0] < -45 and low < base + padt - q[1] < high and abs(q[2] - padl - mid - far) < 30][:2 if view != "east" else 1]
        for _n, y, x in holes:
            cy, cx = int(y / H * c.shape[0]), int(x / W * c.shape[1])
            c[max(cy - 1, 0), cx] = (30, 26, 26)
            c[cy, cx] = (132, 226, 96)
    E = cv2.resize(tusk.astype(np.float32), (c.shape[1], c.shape[0]), interpolation=cv2.INTER_AREA)
    if kind != "shaman":
        c[(E > 0.3) & lit] = (232, 222, 196)
    out = np.zeros((c.shape[0] + 2, c.shape[1] + 2, 4))
    out[1:-1, 1:-1, :3] = np.clip(c, 0, 255)
    out[1:-1, 1:-1, 3] = lit * 255
    o = out[..., 3] > 0
    ink = binary_dilation(o) & ~o
    out[ink] = (22, 18, 20, 255)
    # where the rest of him is next to it there is only a shadow, no line
    body = np.zeros(o.shape)
    body[1:-1, 1:-1] = cv2.resize(him, (c.shape[1], c.shape[0]), interpolation=cv2.INTER_AREA)
    near = np.zeros((*o.shape, 3)); many = np.zeros(o.shape)
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q = np.roll(o, (dy, dx), (0, 1))
        near += np.roll(out[..., :3], (dy, dx), (0, 1)) * q[..., None]
        many += q
    soft = ink & (body > 0.45)
    out[soft, :3] = (near / np.maximum(many, 1)[..., None])[soft] * 0.42
    return out, ((mid + padl) / step + 1, (base + padt) / step + 1)


class Sheet:
    """All pictures of a kind on one, in rows."""

    def __init__(self, wide=1024):
        self.wide, self.x, self.y, self.high, self.put = wide, 1, 1, 0, []

    def add(self, px: np.ndarray) -> list:
        h, w = px.shape[:2]
        if self.x + w + 1 > self.wide:
            self.x, self.y, self.high = 1, self.y + self.high + 2, 0
        at = [self.x, self.y, w, h]
        self.put.append((px, at))
        self.x += w + 2
        self.high = max(self.high, h)
        return at

    def save(self, path: Path) -> None:
        out = np.zeros((self.y + self.high + 1, self.wide, 4), np.uint8)
        for px, (x, y, w, h) in self.put:
            out[y:y + h, x:x + w] = np.clip(px, 0, 255).astype(np.uint8)
        Image.fromarray(out).save(path, optimize=True)


def trim(px):
    ys, xs = np.nonzero(px[..., 3] > 8)
    if len(ys) == 0:
        return None
    return px[ys.min():ys.max() + 1, xs.min():xs.max() + 1], (xs.min(), ys.min())


_hoods = {}


def hood(view: str):
    if not _hoods:
        k = KINDS["archer"]
        a, fg, lab, rows = figures("archer")
        a = bright(a, 0.68, 1.4)
        for i, v in enumerate(VIEWS):
            y0, y1, x0, x1, who = rows[0][i]
            box = (slice(y0 - 12, y1 + 12), slice(x0 - 12, x1 + 12))
            on = fg[box] & (lab[box] == who)
            rgb = a[box].copy()
            R, G, B = rgb[..., 0], rgb[..., 1], rgb[..., 2]
            brown = (R > G * 1.12) & (R - B < 120) & (R < 190)
            g = rgb.mean(2)
            rgb[brown] = (np.stack([g * 0.74, g * 0.92, g * 0.62], 2))[brown]
            foot = 12 + (y1 - y0) - 6
            xs = np.nonzero(on[foot - 34:foot].any(0))[0]
            mid = xs.min() + (xs.max() - xs.min()) * {"east": 0.42, "south_east": 0.47, "north_east": 0.47}.get(v, 0.5)
            yy, xx = np.mgrid[0:on.shape[0], 0:on.shape[1]]
            m = binary_erosion(on & is_head("archer", 0, v, xx - mid, foot - yy), iterations=2) & on
            _hoods[v] = head(rgb, m, k["px"], mid, foot - k["neck"], on, "archer")
    return _hoods[view]


def cut(kind: str) -> None:
    k = KINDS[kind]
    a, fg, lab, rows = figures(kind)
    a = bright(a, 0.74 if kind in ("brute", "chief") else 0.68, 1.4 if kind in ("brute", "chief") else 1.65)
    rest = bones(k)
    sheet = Sheet()
    looks = []
    borrowed = {}
    for row in range(3):
        views = {}
        cloth = {}
        for i, view in enumerate(VIEWS):
            y0, y1, x0, x1, who = rows[row][i]
            pad = 12
            box = (slice(y0 - pad, y1 + pad), slice(x0 - pad, x1 + pad))
            on = fg[box] & (lab[box] == who)
            rgb = a[box]
            foot = pad + (y1 - y0) - (6 if kind != "shaman" else 2)
            low = on[foot - 34:foot].any(0)
            xs = np.nonzero(low)[0]
            mid = xs.min() + (xs.max() - xs.min()) * {"east": 0.42, "south_east": 0.47, "north_east": 0.47}.get(view, 0.5)
            yy, xx = np.mgrid[0:on.shape[0], 0:on.shape[1]]
            X, Y = xx - mid, yy - foot
            up = -Y
            look = VIEWS[view]
            at = {n: seen(p, look) for n, p in rest.items()}
            body = binary_erosion(on, iterations=3)  # (its ink line goes: the game puts one round him)
            hd = is_head(kind, row, view, X, up)
            left = on & ~hd
            # --- whose is it: arm, leg or trunk
            r = k["r"]
            near = {"south": "rl", "south_east": "rl", "east": "r", "north_east": "rl", "north": "rl"}[view]
            wide = k["chest"] + (k["belly"] - k["chest"]) * np.clip((k["neck"] - up) / (k["neck"] - k["hip"][1]), 0, 1)
            wide = wide * {"east": 0.78, "south_east": 0.94, "north_east": 0.94}.get(view, 1.0)
            trunk = np.abs(X - seen((0, 0, 0), look)[0]) / wide
            arm = np.zeros(on.shape, bool)
            part = {}
            for s in near:
                d1, t1 = from_line(X, Y, at["shoulder_" + s], at["elbow_" + s])
                d2, t2 = from_line(X, Y, at["elbow_" + s], at["hand_" + s])
                q = np.minimum(d1 / r[0], d2 / r[1])
                mine = left & (q < 1.25) & ((q < trunk * 1.0) | (view == "east")) & (up > k["hand"][1] - 34)
                if view != "east":  # away from the middle he is all arm
                    out_ = (X * np.sign(at["elbow_" + s][0]) > np.abs(at["shoulder_" + s][0]) * 1.0) & left & (up > k["hand"][1] - 36) & (up < k["shoulder"][1] + 34)
                    mine |= out_ & (q < 2.2)
                fore = mine & ((d2 / r[1] < d1 / r[0]) | (up < k["elbow"][1] - 4))
                part["upper_" + s], part["fore_" + s] = mine & ~fore, fore
                arm |= mine
            hem = np.where(np.abs(X) < k["hem"][2], k["hem"][1], k["hem"][0])
            belt = k["hip"][1] + 22
            skirt = left & ~arm & (up <= belt) & (up > hem)
            torso = left & ~arm & (up > belt - 14)
            legs = left & ~arm & (up <= hem)
            pieces = {}

            def put(name, mask, src, p, q, grow=0):
                """The piece `name`: what of the painting it is, where it hangs, where its bone goes to."""
                m = mask & body
                if grow:
                    m = m | (binary_dilation(m, iterations=grow) & body)
                if m.sum() < 60:
                    return
                ys, xs = np.nonzero(m)
                t, b, l, r_ = ys.min() - 2, ys.max() + 3, xs.min() - 2, xs.max() + 3
                t, l = max(t, 0), max(l, 0)
                c, A = down(src[t:b, l:r_], m[t:b, l:r_], k["px"] / FINE)
                px = np.dstack([c, np.clip(A * 1.15, 0, 1) * 255])
                step = k["px"] / FINE
                f = lambda v: [round((v[0] + mid - l) / step, 1), round((v[1] + foot - t) / step, 1)]
                pieces[name] = {"at": sheet.add(px), "a": f(p), "b": f(q)}

            # --- the head, whole px
            if hd.any():
                m = hd & on
                m = binary_erosion(m, iterations=2) & on
                ys, xs = np.nonzero(m)
                t, b, l, r_ = max(ys.min() - 30, 0), ys.max() + 31, max(xs.min() - 30, 0), xs.max() + 31
                if kind == "shaman" and row == 2:  # an old one under a hood: the archers' face
                    pic, neck = hood(view)
                else:
                    pic, neck = head(rgb[t:b, l:r_], m[t:b, l:r_], k["px"], mid + at["neck"][0] - l, foot + at["neck"][1] - t, on[t:b, l:r_], kind, row, view)
                got = trim(pic)
                pieces["head"] = {"at": sheet.add(np.kron(got[0], np.ones((FINE, FINE, 1)))), "a": [round(neck[0] - got[1][0]) * FINE, round(neck[1] - got[1][1]) * FINE]}
            # --- arms (what is under them is painted in)
            for s in near:
                put("upper_" + s, part["upper_" + s], rgb, at["shoulder_" + s], at["elbow_" + s], 5)
                put("fore_" + s, part["fore_" + s], rgb, at["elbow_" + s], at["hand_" + s], 5)
            under = fill(rgb, arm | hd, on)
            keep = body.copy()
            if view == "east":
                body |= binary_erosion(on, iterations=2) & arm & (trunk < 0.95)
                torso = torso | (arm & (up > belt - 14) & (trunk < 0.95))
                skirt = skirt | (arm & (up <= belt) & (up > hem) & (trunk < 0.95))
            neckline = torso | (hd & (up < k["neck"] + 8) & (up > k["neck"] - 30) & (trunk < 0.6))
            put("torso", neckline, under, at["neck"], at["pelvis"], 0)
            hang = np.array([at["pelvis"][0], at["pelvis"][1] + 60.0])
            if k.get("robe"):
                skirt = left & ~arm & (up <= belt) | (arm & (up <= belt) & (trunk < 0.95))
                hang = np.array([at["pelvis"][0], -8.0])
            put("skirt", skirt, under, at["pelvis"], hang, 0)
            body = keep
            # --- legs: what the skirt hides is painted in from below it
            if not k.get("robe"):
                for s in "rl":
                    d1, _t = from_line(X, Y, at["hip_" + s], at["knee_" + s])
                    d2, _t = from_line(X, Y, at["knee_" + s], at["ankle_" + s])
                    if view == "east":
                        if s == "l":
                            continue
                        side = np.ones(on.shape, bool)
                    else:
                        side = (X * at["ankle_" + s][0] > 0)
                    vis = legs & side & body
                    whole = side & (np.minimum(d1 / r[2], d2 / r[3]) < 0.86) & (up > 14) & (up < k["hip"][1] + 6)
                    src = fill(rgb, whole & ~vis, vis | whole)
                    body = keep | whole
                    ank = k["ankle"][1]
                    knee = k["knee"][1]
                    allv = (vis | whole) & (up <= k["hip"][1] + 6)
                    put("thigh_" + s, allv & (up > knee - 8), src, at["hip_" + s], at["knee_" + s])
                    put("shin_" + s, allv & (up <= knee + 8) & (up > ank - 4), src, at["knee_" + s], at["ankle_" + s])
                    put("boot_" + s, legs & side & (up <= ank + 6), rgb, at["ankle_" + s], at["ankle_" + s] + np.array([0, 20.0]))
                    body = keep
            views[view] = pieces
            if view == "south":
                for name, m in (("arm", part["upper_r"] & body), ("leg", legs & body if legs.any() else skirt & body)):
                    cloth[name] = "%02x%02x%02x" % tuple(int(v) for v in np.median(rgb[m], 0) * 0.86)
                skin = rgb[(hd if kind in ("chief", "spear") else part["fore_r"]) & body]
                q = np.median(skin[(skin.max(1) - skin.min(1)) > 24], 0) / 255 if ((skin.max(1) - skin.min(1)) > 24).sum() > 40 else np.array([0.5, 0.6, 0.4])
                hue = __import__("colorsys").rgb_to_hsv(*q)[0]
        looks.append({"views": views, "cloth": [cloth["arm"], cloth["leg"]], "skin": round(float(hue), 3)})
    ART.mkdir(parents=True, exist_ok=True)
    DATA.mkdir(parents=True, exist_ok=True)
    sheet.save(ART / f"{kind}.png")
    size = lambda v: [round(float(c) / k["px"], 3) for c in v]
    data = {"_about": "Made by tools/make_goblins.py", "fine": FINE, "rest": {n: size(p) for n, p in rest.items()},
            "thick": [round(v / k["px"], 2) for v in k["r"]], "robe": bool(k.get("robe")), "looks": looks}
    (DATA / f"{kind}.json").write_text(json.dumps(data, separators=(",", ":")))
    print(kind, sheet.y + sheet.high, (ART / f"{kind}.png").stat().st_size // 1024, "KB")


# What they carry: a column of source/weapons.png each, three of every sort: how long in the world, and where the hand is (0 the butt, 1 the tip)
ARMS = {"grunt": ([12.5, 14, 14], 0.14), "spear": ([35, 36, 36], 0.40), "archer": ([22, 24, 24], 0.5), "shaman": ([30, 29, 31], 0.52), "brute": ([33, 32, 34], 0.12), "chief": ([38, 40, 39], 0.16)}


def arms() -> None:
    im = Image.open(SRC / "weapons.png").convert("RGB")
    a = np.asarray(im).astype(float)
    bg = cv2.GaussianBlur(np.where((np.abs(a - np.median(a.reshape(-1, 3), 0)).max(2) < 12)[..., None], a, np.median(a.reshape(-1, 3), 0)).astype(np.float32), (0, 0), 40)
    fg = np.abs(a - bg).max(2) > 11
    fg = binary_opening(fg, iterations=1)
    gaps, _n = label(~fg)
    tiny = np.bincount(gaps.ravel()) < 160
    tiny[0] = False
    fg |= tiny[gaps]
    lab, _n = label(binary_dilation(fg, iterations=6))
    found = []
    for i, s in enumerate(find_objects(lab)):
        ys, xs = np.nonzero(fg[s] & (lab[s] == i + 1))
        if len(ys) > 700:
            found.append((s[0].start + ys.min(), s[0].start + ys.max() + 1, s[1].start + xs.min(), s[1].start + xs.max() + 1, i + 1))
    H, W = fg.shape
    sheet, out = Sheet(512), {}
    a = bright(a)
    for col, kind in enumerate(ARMS):
        mine = sorted([b for b in found if col * W / 6 <= (b[2] + b[3]) / 2 < (col + 1) * W / 6], key=lambda b: b[0])
        assert len(mine) == 3, (kind, len(mine))
        out[kind] = []
        for i, (t, b, l, r, who) in enumerate(mine):
            on = binary_erosion(fg[t:b, l:r] & (lab[t:b, l:r] == who), iterations=1)
            step = (b - t) / (ARMS[kind][0][i] * FINE)
            c, A = down(a[t:b, l:r], on, step)
            px = np.dstack([c, np.clip(A * 1.3, 0, 1) * 255])
            h = px.shape[0]
            grip = int((1 - ARMS[kind][1]) * (b - t))
            xs = np.nonzero(on[max(grip - 6, 0):grip + 6].any(0))[0]  # (a bow is held on its wood, not on the string)
            x = (xs.max() - 7 if kind == "archer" else (xs.min() + xs.max()) / 2) / step
            out[kind].append({"at": sheet.add(px), "a": [round(x, 1), round(h * (1 - ARMS[kind][1]), 1)], "long": h})
    # shields: the round one of the first picture, in three colors
    s = np.asarray(Image.open(SRC / "sample.png").convert("RGB")).astype(float)
    cx, cy, rad = 616, 416, 52
    yy, xx = np.mgrid[-rad:rad, -rad:rad]
    disc = np.hypot(xx, yy) < rad - 3
    p = bright(s[cy - rad:cy + rad, cx - rad:cx + rad])
    g = p.mean(2)
    out["shield"] = []
    for tone in ((1, 1, 1), (0.62, 0.72, 0.82), (0.86, 0.80, 0.46)):
        q = p if tone == (1, 1, 1) else np.stack([g * v * 1.25 for v in tone], 2)
        c, A = down(q, disc, rad * 2 / (11.5 * FINE))
        px = np.dstack([c, np.clip(A * 1.2, 0, 1) * 255])
        out["shield"].append({"at": sheet.add(px), "a": [px.shape[1] / 2, px.shape[0] / 2]})
    sheet.save(ART / "arms.png")
    (DATA / "arms.json").write_text(json.dumps({"_about": "Made by tools/make_goblins.py", "arms": out}, separators=(",", ":")))


if __name__ == "__main__":
    for who in sys.argv[1:] or [*KINDS, "arms"]:
        arms() if who == "arms" else cut(who)
