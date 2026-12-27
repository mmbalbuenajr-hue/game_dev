#!/usr/bin/env python3
"""The town's people, each his own man (docs/town.md "What they look like").

The body, its clips and the way the clothes move are the knight's paperdoll (body_*, chest_*, feet_*). Everything that makes a man
himself is drawn here: his head (skin, hair, beard, hat) is a little solid model seen from eight sides, seated where the head is
in every frame; his clothes are the tunic and trousers in cloth of their own, with an apron, a robe, a fleece or a mantle; what he
carries on his back goes with him; and he is stout, broad, tall or short.

Writes assets/art/characters/townsfolk/<id>_<clip>.png, <id>_abed.png (bareheaded, asleep) and
data/town/looks/<id>.tres (SpriteFrames, the knight's own clips).  Run: python3 tools/make_townsfolk_art.py [id ...]
"""
import json
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from make_knight_helm import FRAME, HEAD, find_head
from townsfolk_heads import CLOTHES, HEADS as DRAWN, pixels, rgb

ROOT = Path(__file__).resolve().parent.parent
DOLL = ROOT / "assets/art/characters/peasant/paperdoll"
OUT = ROOT / "assets/art/characters/townsfolk"
LOOKS = ROOT / "data/town/looks"
CLIPS = ["idle", "walk", "sprint", "dash", "fidget_scratch", "tool_chop", "tool_dig", "attack_strike"]
ROWS = ["south", "south_east", "east", "north_east", "north", "north_west", "west", "south_west"]
INK = (24, 14, 14)


def ramp(*c: str) -> np.ndarray:
    a = np.array([[int(x[i:i + 2], 16) for i in (0, 2, 4)] for x in c], float)
    grey = (a @ np.array([0.3, 0.59, 0.11]))[:, None]
    return np.round((grey + (a - grey) * 0.84) * 0.9)  # as muted as the rest of the land


R = {
    # skins: dark to light
    "fair": ramp("5e2c26", "9c5240", "c97c5c", "e6a47c", "f4c79c"),
    "ruddy": ramp("5a221f", "a0463a", "cf6e55", "e8967a", "f7bd9a"),
    "tan": ramp("47241c", "7c4630", "a86a46", "c98e62", "e2b184"),
    "sooty": ramp("3c211c", "6e4030", "986046", "b98060", "d6a480"),
    "pale": ramp("56363a", "937068", "c49e8c", "e0c2ac", "f2dcc8"),
    # hair
    "black": ramp("120f14", "1f1b22", "302b33", "474049", "625a62"),
    "brown": ramp("1e120e", "38211a", "553324", "744a32", "946444"),
    "ginger": ramp("35110c", "6a2413", "9c3f1c", "c8622a", "e88c44"),
    "auburn": ramp("260e0c", "4a1c14", "712e1c", "97452a", "bb6640"),
    "straw_hair": ramp("3a2410", "6e4a1e", "a27632", "cfa24c", "ecca78"),
    "grey": ramp("26262c", "46464e", "6c6c74", "96969a", "bebeba"),
    "white": ramp("4a4a56", "7c7c86", "aaaaae", "d2d0ca", "f0ece0"),
    # cloth, leather, straw, iron
    "ochre": ramp("2e1c0c", "5c3c16", "8a6022", "b48634", "d2a850"),
    "sea": ramp("101c28", "1e3646", "305468", "4a7688", "7098a4"),
    "madder": ramp("280a0e", "521418", "822220", "ac3c2c", "cc6040"),
    "wine": ramp("240a18", "481428", "70203a", "96344c", "b65464"),
    "moss": ramp("10180e", "223018", "384c24", "546c34", "76904a"),
    "forest": ramp("0c1612", "182a20", "284232", "3e5e44", "5a7e58"),
    "violet": ramp("160e24", "2c1e42", "443264", "604c86", "8270a6"),
    "slate": ramp("14161c", "272b34", "3e4450", "5a626e", "7e868e"),
    "umber": ramp("180e0a", "302018", "4c3426", "6a4c38", "8c6a50"),
    "linen": ramp("463a2e", "7c6c56", "aa9a7e", "d0c2a4", "ebe0c6"),
    "leather": ramp("1e0f08", "402414", "643c20", "8a5830", "ae7a48"),
    "hide": ramp("180c0a", "341a12", "54301e", "744830", "966648"),
    "fleece": ramp("4e4436", "8a7c64", "b8aa8c", "dcd0b2", "f4ecd6"),
    "wolf": ramp("1a1614", "3a322c", "5c5248", "80746a", "a89c8c"),
    "straw": ramp("40280e", "7a5420", "b08436", "d8b054", "f0d684"),
    "iron": ramp("181a22", "343a46", "5a6472", "8a96a2", "c4ced2"),
    "gold": ramp("3a200a", "744612", "b0781e", "deac38", "f8dc78"),
    "saffron": ramp("381606", "6e300c", "a85414", "d68024", "f0ae48"),
}

# ---------------------------------------------------------------- little solid models

S, C = np.sin, np.cos
TILT = np.radians(24)  # how far from above he is seen
# toward it, in the picture's (right, away, up): from the upper left in front
LIGHT = np.array([-0.48, -0.55, 0.72]) / np.linalg.norm([-0.48, -0.55, 0.72])


class Solid:
    """Ellipsoids: x ahead of him, y to his left, z up. `keep(x, y, z)` leaves parts of the skin of one away (a hood's opening)."""

    def __init__(self):
        self.parts = []

    def ball(self, at, size, what, keep=None, shade=0.0, rough=0.0):
        size = (size,) * 3 if np.isscalar(size) else size
        self.parts.append((np.array(at, float), np.array(size, float), what, keep, shade, rough))
        return self

    def draw(self, row: int, w=48, h=48, at=(24.0, 24.0)):
        """(rgba, depth): seen with him facing ROWS[row]; `at`: where its origin is."""
        turn = row * np.pi / 4  # 0: toward us; east: to the right
        ahead = np.array([S(turn), -C(turn), 0.0])  # his ahead in (right, away, up)
        left = np.array([C(turn), S(turn), 0.0])
        up = np.array([0, 0, 1.0])
        M = np.stack([ahead, left, up])  # rows: his axes in the picture's
        look = np.array([0, C(TILT), -S(TILT)])  # into the picture
        high = np.array([0, S(TILT), C(TILT)])  # up on the picture
        yy, xx = np.mgrid[0:h, 0:w]
        px = xx + 0.5 - at[0]
        py = at[1] - (yy + 0.5)
        o = px[..., None] * np.array([1.0, 0, 0]) + py[..., None] * high - look * 60
        o = o @ M.T
        d = M @ look
        best = np.full((h, w), np.inf)
        rgb = np.zeros((h, w, 3))
        mat = np.full((h, w), -1)
        for n, (c, r, what, keep, shade, rough) in enumerate(self.parts):
            oc = (o - c) / r
            dd = d / r
            a = dd @ dd
            b = oc @ dd
            q = b * b - a * ((oc ** 2).sum(-1) - 1)
            hit = q > 0
            t = (-b - np.sqrt(np.where(hit, q, 0))) / a
            p = o + t[..., None] * d
            if keep is not None:
                hit &= keep(p[..., 0], p[..., 1], p[..., 2])
            hit &= t < best
            nrm = (p - c) / r ** 2
            nrm /= np.linalg.norm(nrm, axis=-1, keepdims=True)
            lit = (nrm @ M) @ LIGHT
            v = 2.15 + 2.2 * lit + shade
            if rough:
                v = v + rough * (((np.floor(p[..., 0] * 0.9) * 7 + np.floor(p[..., 1] * 0.9) * 13 + np.floor(p[..., 2] * 0.75) * 5) % 3) - 1)
            k = np.clip(np.round(v), 0, 4).astype(int)
            rgb[hit] = R[what][k[hit]]
            best[hit] = t[hit]
            mat[hit] = n
        out = np.zeros((h, w, 4), np.uint8)
        on = mat >= 0
        out[on, :3] = rgb[on].astype(np.uint8)
        out[on, 3] = 255
        return out, np.where(on, best - 60, np.inf)

    @staticmethod
    def place(p, row, at=(24.0, 24.0)):
        """Where a point of his is on the picture, and how deep."""
        turn = row * np.pi / 4
        v = p[0] * np.array([S(turn), -C(turn), 0]) + p[1] * np.array([C(turn), S(turn), 0]) + np.array([0, 0, p[2]])
        return at[0] + v[0], at[1] - (v[1] * S(TILT) + v[2] * C(TILT)), v[1] * C(TILT) - v[2] * S(TILT)


def outline(a: np.ndarray, ink=INK) -> np.ndarray:
    on = a[..., 3] > 0
    near = np.zeros_like(on)
    near[1:] |= on[:-1]
    near[:-1] |= on[1:]
    near[:, 1:] |= on[:, :-1]
    near[:, :-1] |= on[:, 1:]
    edge = near & ~on
    a = a.copy()
    a[edge] = (*ink, 255)
    return a


def soft_outline(a: np.ndarray) -> np.ndarray:
    """The outline as the knight has it: a dark shade of what it goes round; round his face and hair the dark brown of the body's."""
    b = outline(a)
    on = a[..., 3] > 0
    for y, x in zip(*np.nonzero((b[..., 3] > 0) & ~on)):
        near = [a[v, u, :3].astype(float) for v, u in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)) if 0 <= v < a.shape[0] and 0 <= u < a.shape[1] and on[v, u]]
        c = np.mean(near, 0)
        straw = c[0] - c[2] > 48 and c[1] - c[2] > 26  # (a hat, golden hair)
        b[y, x, :3] = np.array([64, 41, 14]) if straw else np.array([34, 16, 14])
    return b


# ---------------------------------------------------------------- heads

def head(m: dict, row: int, hat=True, asleep=False) -> np.ndarray:
    """48x48, the middle of the skull at (24, 24)."""
    s = Solid()
    skin = m["skin"]
    s.ball((0, 0, 0), (5.6, 5.5, 5.7), skin)
    s.ball((0.9, 0, -2.6), (4.7, 4.6, 3.7), skin)  # the jaw
    for y in (-1, 1):
        s.ball((-0.4, 5.6 * y, -1.0), (1.1, 1.0, 1.5), skin, shade=-0.4)
    s.ball((5.9, 0, -1.3), (1.1, 1.0, 1.2), skin, shade=0.6)
    hair, beard = m.get("hair"), m.get("beard")
    hc, bc = m.get("hair_color", "brown"), m.get("beard_color", m.get("hair_color", "brown"))
    if not hat and hair is None:
        hair = m.get("under")
    if hair == "crop":
        s.ball((-0.3, 0, 0.5), (6.2, 6.1, 6.2), hc, lambda x, y, z: (z > 2.4) | ((x < 0.6) & (z > -2.6)), rough=0.25)
    elif hair == "mop":  # tousled
        s.ball((-0.3, 0, 0.6), (6.5, 6.4, 6.3), hc, lambda x, y, z: (z > 2.6 + 0.8 * np.sin(y * 1.7)) | ((x < 1.4) & (z > -3.0)), rough=0.5)
        for a in ((2.5, 2.2, 6.2), (-1, -2.8, 6.4), (4.6, -1.6, 4.6), (-3.8, 2, 5.4)):
            s.ball(a, 1.6, hc, shade=0.4)
    elif hair == "long":
        s.ball((-0.4, 0, 0.5), (6.3, 6.3, 6.3), hc, lambda x, y, z: (z > 2.4 + 0.35 * np.abs(y)) | ((x < 1.6) & (z > -4)), rough=0.3)
        for y in (-1, 1):
            s.ball((-0.2, 5.0 * y, -4.0), (2.2, 1.7, 4.6), hc, rough=0.3)
        s.ball((-3.6, 0, -4.2), (2.9, 5.2, 4.8), hc, rough=0.35)
    elif hair == "fringe":  # bald on top, long at the sides
        s.ball((-0.5, 0, -0.4), (6.2, 6.3, 5.9), hc, lambda x, y, z: (x < 1.4) & (z < 2.4) & (z > -4.5), rough=0.3)
        for y in (-1, 1):
            s.ball((-1.4, 5.1 * y, -3.8), (2.4, 1.6, 3.8), hc, rough=0.3)
        s.ball((-4.0, 0, -3.8), (2.4, 4.8, 4.2), hc, rough=0.35)
    elif hair == "stubble":
        s.ball((-0.2, 0, 0.2), (5.8, 5.75, 5.8), hc, lambda x, y, z: (z > 2.2) & (x < 3.2) | ((x < -0.5) & (z > -2.0)), shade=1.0)
    if beard == "short":
        s.ball((1.1, 0, -2.9), (5.4, 5.2, 4.1), bc, lambda x, y, z: (x > 0.2) & (z < -2.6), rough=0.25)
        s.ball((5.4, 0, -3.0), (1.0, 2.5, 0.8), bc, shade=0.3)
    elif beard == "full":
        s.ball((1.2, 0, -3.2), (5.6, 5.5, 4.4), bc, lambda x, y, z: (x > -0.4) & (z < -2.2), rough=0.3)
        s.ball((3.4, 0, -6.4), (3.2, 4.2, 3.4), bc, rough=0.35)
        s.ball((5.7, 0, -2.9), (1.1, 2.9, 0.9), bc, shade=0.5)
    elif beard == "long":
        s.ball((1.2, 0, -3.2), (5.5, 5.3, 4.2), bc, lambda x, y, z: (x > 0.0) & (z < -2.3), rough=0.3)
        s.ball((3.8, 0, -7.0), (2.7, 3.5, 4.2), bc, rough=0.35)
        s.ball((4.0, 0, -10.6), (1.9, 2.1, 3.2), bc, rough=0.35)
        s.ball((5.7, 0, -2.9), (1.0, 2.8, 0.8), bc, shade=0.5)
    elif beard == "moustache":
        for y in (-1, 1):
            s.ball((5.0, 1.8 * y, -3.1), (1.3, 1.9, 0.95), bc, shade=0.3)
            s.ball((4.0, 3.6 * y, -4.0), (1.0, 0.9, 1.2), bc)
    elif beard == "point":
        for y in (-1, 1):
            s.ball((5.3, 1.3 * y, -2.9), (0.9, 1.5, 0.7), bc)
        s.ball((4.7, 0, -5.6), (1.5, 1.6, 2.2), bc)
    elif beard == "shadow":
        s.ball((1.0, 0, -2.8), (4.95, 4.85, 3.9), skin, lambda x, y, z: (x > 0.2) & (z < -2.9), shade=-1.1)
    if hat:
        k, c = m.get("hat"), m.get("hat_color")
        if k == "straw":
            s.ball((0, 0, 3.0), (9.6, 9.6, 1.25), c, rough=0.45)
            s.ball((-0.2, 0, 4.6), (5.6, 5.6, 3.9), c, rough=0.4)
            s.ball((-0.2, 0, 3.9), (6.0, 6.0, 1.3), m["band"])
        elif k == "knit":
            s.ball((-0.4, 0, 1.6), (6.3, 6.3, 6.1), c, lambda x, y, z: z > 2.2 - 0.12 * x, rough=0.3)
            s.ball((-0.3, 0, 2.7), (6.7, 6.7, 1.5), c, shade=0.9)
            s.ball((-2.6, 1.0, 7.4), 1.7, m["band"], shade=0.5)
        elif k == "coif":  # a linen cap tied under the chin
            s.ball((-0.5, 0, 0.5), (6.4, 6.3, 6.4), c, lambda x, y, z: (z > 2.5) | ((x < 0.9) & (z > -3.6)))
            s.ball((0.4, 0, -2.6), (5.0, 5.15, 4.4), c, lambda x, y, z: (np.abs(x - 0.5) < 0.7) & (z < -1.5), shade=-0.6)
        elif k == "toque":  # the coif with a full crown: a cook's
            s.ball((-0.3, 0, 2.6), (6.3, 6.3, 2.0), c, shade=-0.3)
            s.ball((-0.6, 0, 5.6), (6.6, 6.8, 3.6), c, shade=0.3)
        elif k == "kettle":
            s.ball((0, 0, 2.9), (8.3, 8.3, 1.2), c, shade=-0.2)
            s.ball((0, 0, 3.4), (6.0, 6.0, 5.2), c)
            s.ball((0, 0, 3.9), (6.25, 6.25, 0.8), c, shade=-1.3)
        elif k == "hood":
            s.ball((-0.6, 0, 0.4), (6.9, 6.7, 7.1), c, lambda x, y, z: ~((x > 1.6) & (np.abs(y) < 4.9) & (z < 3.6)))
            s.ball((-4.4, 0, 4.4), (2.6, 2.8, 2.6), c, shade=-0.2)
            s.ball((-0.6, 0, -6.6), (6.6, 7.6, 3.0), c, shade=-0.1)
        elif k == "chaperon":  # a merchant's: a padded roll, the cloth hanging down one side, a brooch
            s.ball((0, 0, 3.0), (7.4, 7.3, 2.3), c, shade=0.1, rough=0.25)
            s.ball((-0.4, 0, 5.0), (5.4, 5.4, 3.0), c, shade=-0.5)
            s.ball((-0.8, 6.0, -1.6), (2.1, 1.6, 5.6), m["band"], rough=0.2)
            s.ball((7.1, -2.0, 3.0), 1.15, "gold", shade=1.0)
        elif k == "feather":  # a felt cap, turned up, with a feather
            s.ball((-0.2, 0, 3.0), (7.0, 6.9, 1.8), c, shade=0.6)
            s.ball((-0.6, 0, 4.6), (5.8, 5.8, 3.4), c)
            for i in range(5):
                s.ball((-1.5 - 1.7 * i, 6.2, 5.0 + 1.1 * i), (1.6, 0.8, 1.2), m["band"], shade=0.5)
        elif k == "hoodie_down":  # a hood thrown back on the shoulders
            s.ball((-3.6, 0, -6.0), (4.2, 6.6, 2.7), c)
            s.ball((-0.2, 0, -7.0), (6.2, 7.2, 2.2), c)
        elif k == "felt":  # a herdsman's broad soft hat
            s.ball((0, 0, 2.9), (9.0, 8.8, 1.5), c, shade=-0.1)
            s.ball((-0.3, 0, 4.8), (5.4, 5.4, 3.7), c, rough=0.2)
            s.ball((-0.3, 0, 3.9), (5.8, 5.8, 0.9), m["band"])
    a, depth = s.draw(row)
    # the eyes, looking where he goes: [x, y, out] on the picture, `out` toward the ear
    brow = R[bc if (beard or hair) else hc]
    eyes = {"south": [(21, 24, -1), (26, 24, 1)], "south_east": [(24, 24, -1), (28, 24, 1)], "east": [(27, 24, -1)]}
    kind = ROWS[row].replace("west", "east")
    lid = tuple(R[skin][1].astype(int))
    for x, y, out in eyes.get(kind, []):
        if "west" in ROWS[row]:
            x, out = 47 - x, -out
        far = kind == "south_east" and (out > 0) == ("east" in ROWS[row])
        if asleep:
            a[y + 1, x] = a[y + 1, x + out] = (*R[skin][0].astype(int), 255)
            continue
        a[y, x] = a[y + 1, x] = (*INK, 255)
        if not far:
            a[y, x + out] = (*((214, 202, 184) if kind != "east" else lid), 255)
        if not m.get("smooth"):
            a[y - 1, x] = (*brow[1].astype(int), 255)
            if not far:
                a[y - 1, x + out] = (*brow[1].astype(int), 255)
    return a


def drawn(who: str, row: int) -> np.ndarray:
    """A head drawn by hand (townsfolk_heads.py), 48x48, the middle of the skull at (24, 24)."""
    h, name = DRAWN[who], ROWS[row]
    x0, y0, rows = h["views"][name.replace("west", "east")]
    grid = [list(l) for l in rows.strip("\n").split("\n")]
    wide = max(map(len, grid))
    grid = [l + ["."] * (wide - len(l)) for l in grid]
    if "west" in name:
        grid = [l[::-1] for l in grid]
        x0 = 48 - x0 - wide
        for x, y, letters in h.get("west", {}).get(name, []):
            grid[y][x:x + len(letters)] = letters
    a = np.zeros((48, 48, 4), np.uint8)
    for x, y, c in pixels("\n".join("".join(l) for l in grid), h["ink"]):
        a[y0 + y, x0 + x] = (*c, 255)
    return a


# ---------------------------------------------------------------- the rest of him

JOINTS = json.loads((ROOT / "data/player/peasant_skeleton.json").read_text())
NAMES = {n: i for i, n in enumerate(JOINTS["names"])}
_rot = np.array(Image.open(DOLL / "source/knight/hair_rotations.png").convert("RGBA"))
HEADS = np.stack(np.split(_rot, 8, axis=1))
SHEETS: dict = {}
SEATS: dict = {}


def sheet(name: str) -> np.ndarray:
    if name not in SHEETS:
        SHEETS[name] = np.array(Image.open(DOLL / f"{name}.png").convert("RGBA"))
    return SHEETS[name]


def seats(clip: str) -> dict:
    """Where the head is in every frame: (row, col) -> (dx, dy)."""
    if clip in SEATS:
        return SEATS[clip]
    out = {}
    body = sheet("body_" + clip)
    for row in range(8):
        mask = np.zeros((FRAME, FRAME), bool)
        mask[HEAD] = HEADS[row][HEAD][..., 3] > 0
        grey = np.ptp(HEADS[row][..., :3].astype(int), axis=-1) < 28
        mask &= ~(grey & (HEADS[row][..., :3].max(-1) > 90))
        last = None
        for col in range(body.shape[1] // FRAME):
            cell = body[row * FRAME:(row + 1) * FRAME, col * FRAME:(col + 1) * FRAME]
            if cell[..., 3].any():
                dx, dy, _ = find_head(cell, HEADS[row], mask, last)
                last = (dx, dy)
                out[row, col] = last
    SEATS[clip] = out
    return out


def luma(a):
    return a[..., :3] @ np.array([0.3, 0.59, 0.11])


def seg(p, a, b):
    """Distance of every pixel to a bone."""
    a, b = np.array(a), np.array(b)
    ab = b - a
    t = np.clip(((p - a) @ ab) / max(ab @ ab, 1e-6), 0, 1)
    return np.linalg.norm(p - (a + t[..., None] * ab), axis=-1)


def paint(a, on, what, lo, hi, shade=0.0, tex=None):
    """The pixels `on` in another cloth: as dark and light as they were."""
    k = np.clip((luma(a) - lo) / (hi - lo), 0, 1) * 3.0 + 1.0 + shade
    if tex is not None:
        k = k + tex
    k = np.clip(np.round(k), 0, 4).astype(int)
    a[on, :3] = R[what][k[on]].astype(np.uint8)


YY, XX = np.mgrid[0:FRAME, 0:FRAME]
PIX = np.stack([XX + 0.5, YY + 0.5], -1)


def along(p, a, b):
    """How far along a bone every pixel is, 0..1, and how far from it."""
    ab = b - a
    t = ((p - a) @ ab) / max(ab @ ab, 1e-6)
    return t, np.linalg.norm(p - (a + np.clip(t, 0, 1)[..., None] * ab), axis=-1)


def dress(fig, legs, top, m: dict, row: int, j) -> None:
    """The clothes drawn by hand, on his trunk; sleeves, forearms, trousers and boots along his bones."""
    c = CLOTHES[m["drawn"]]
    was = luma(fig)
    on = fig[..., 3] > 0
    inside = on.copy()
    inside[1:-1, 1:-1] &= on[:-2, 1:-1] & on[2:, 1:-1] & on[1:-1, :-2] & on[1:-1, 2:]
    soft = on & (was > 24)
    J = lambda n: j(n) + np.array([0, -3.0])  # (the joints lie a little lower than the picture)
    neck, view = J("neck"), ROWS[row]
    # --- legs
    lon = (legs[..., 3] > 0) & (luma(legs) > 24)
    trousers, boots = [rgb(x) for x in c["legs"]], [rgb(x) for x in c["boots"]]
    ground = max(J("foot_r")[1], J("foot_l")[1])
    for y, x in zip(*np.nonzero(lon)):
        side = "r" if np.linalg.norm(PIX[y, x] - J("foot_r")) < np.linalg.norm(PIX[y, x] - J("foot_l")) else "l"
        t, _ = along(PIX[y, x], J("hip_" + side), J("foot_" + side))
        k = 1 + int(np.clip((was[y, x] - 45) / 30, 0, 2))
        if "wrap" in c and 0.4 < t < 0.84: # cloth wound round his shins
            fig[y, x, :3] = rgb(c["wrap"][1 if (y * 2 + x) % 3 else 0]) if k > 0 else trousers[0]
        else:
            fig[y, x, :3] = trousers[k] if t < 0.62 else boots[k]
    if "wrap" not in c and view in ("south", "south_east", "south_west"):  # the patch on his right knee
        at = J("hip_r") * 0.55 + J("foot_r") * 0.45
        x, y = int(at[0]), int(at[1])
        if lon[y, x]:
            fig[y, x, :3] = rgb(c["patch"])
    # --- trunk
    x0, y0 = int(np.floor(neck[0])) - 5, int(np.floor(neck[1])) - 2
    cover = (top[..., 3] > 0) | (legs[..., 3] > 0) | soft
    done = np.zeros((FRAME, FRAME), bool)
    for x, y, col in pixels(c["views"][view], c["ink"]):
        x, y = x0 + x, y0 + y
        if 0 <= x < FRAME and 0 <= y < FRAME and cover[y, x] and (soft[y, x] or inside[y, x]):
            fig[y, x, :3] = col
            done[y, x] = True
    # --- arms: those beside him, or the one on our side
    near = {"south_east": "r", "east": "r", "north_east": "r", "north_west": "l", "west": "l", "south_west": "l"}.get(view)
    sleeve, cuff, skin = ([rgb(c["ink"][k]) for k in c[n]] for n in ("sleeve", "cuff", "arm"))
    for side in "rl":
        a, b, h = J("shoulder_" + side), J("elbow_" + side), J("hand_" + side)
        t1, d1 = along(PIX, a, b)
        t2, d2 = along(PIX, b, h)
        reach = np.minimum(d1, d2)
        mine = soft & (reach < 1.75) & (t2 < 1.6)
        if side != near:
            mine &= np.abs(PIX[..., 0] - neck[0]) > 4.0 if near is None else ~done
        for y, x in zip(*np.nonzero(mine)):
            k = int(np.clip((was[y, x] - 38) / 14, 0, 2)) if was[y, x] < 90 else 2
            if d1[y, x] <= d2[y, x] and t1[y, x] < 0.55:
                fig[y, x, :3] = sleeve[k + 1 if side == near or view == "south" else k]
            elif d1[y, x] <= d2[y, x] and t1[y, x] < 1.0:
                fig[y, x, :3] = cuff[min(k, 1)]
            else:
                fig[y, x, :3] = skin[min(k + 1, 3)]


def man(m: dict, clip: str, row: int, col: int, hat=True, asleep=False) -> np.ndarray:
    cell = np.s_[row * FRAME:(row + 1) * FRAME, col * FRAME:(col + 1) * FRAME]
    body = sheet("body_" + clip)[cell].copy()
    if not body[..., 3].any():
        return body
    dx, dy = seats(clip)[row, col]
    J = [np.array(p) + [24, 40] for p in JOINTS["anims"][clip][ROWS[row]][col]]
    j = lambda n: J[NAMES[n]]
    # --- without his head
    was = np.zeros((FRAME, FRAME), bool)
    src = HEADS[row][HEAD][..., 3] > 0
    ys, xs = np.nonzero(src)
    ys, xs = ys + HEAD.start + dy, xs + dx
    ok = (ys >= 0) & (ys < FRAME) & (xs >= 0) & (xs < FRAME)
    was[ys[ok], xs[ok]] = True
    grow = was.copy()
    grow[1:] |= was[:-1]; grow[:-1] |= was[1:]; grow[:, 1:] |= was[:, :-1]; grow[:, :-1] |= was[:, 1:]
    chin = HEAD.stop - 1 + dy
    hairish = (body[..., 3] > 0) & (body[..., 0].astype(int) - body[..., 2] > 45) & (body[..., 1] > body[..., 2] + 18) & (YY < chin + 3)
    grow |= hairish
    armor = np.minimum(seg(PIX, j("elbow_r"), j("hand_r")), seg(PIX, j("elbow_l"), j("hand_l")))
    raised = grow & (armor < 2.4) & (body[..., 3] > 0) & ~hairish & (np.minimum(j("hand_r")[1], j("hand_l")[1]) < chin - 1)  # an arm before his face
    arm = body.copy()
    arm[~raised] = 0
    body[grow & (YY <= chin + 1)] = 0
    # --- skin
    on = body[..., 3] > 0
    r, g, b = (body[..., i].astype(int) for i in range(3))
    flesh = on & (r > 150) & (r - b > 24)
    paint(body, flesh, m["skin"], 150, 212)
    flesh = (arm[..., 3] > 0) & (arm[..., 0] > 150)
    paint(arm, flesh, m["skin"], 150, 212)
    white = on & ~((r > 150) & (r - b > 24)) & (r > 100)
    paint(body, white, m["shirt"], 140, 245)
    # --- trousers and shoes
    legs = sheet("feet_" + clip)[cell].copy()
    lon = (legs[..., 3] > 0) & (luma(legs) > 24)
    hip = (j("hip_r")[1] + j("hip_l")[1]) / 2
    foot = max(j("foot_r")[1], j("foot_l")[1])
    hip = min(hip, foot - 5.5)
    shoe = lon & (np.minimum(np.linalg.norm(PIX - j("foot_r"), axis=-1), np.linalg.norm(PIX - j("foot_l"), axis=-1)) < 3.1)
    paint(legs, lon & ~shoe, m["legs"], 45, 105)
    paint(legs, shoe, m.get("shoes", "leather"), 45, 110)
    # --- the tunic: body, sleeves, belt
    top = sheet("chest_" + clip)[cell].copy()
    ton = (top[..., 3] > 0) & (luma(top) > 24)
    tr, tg, tb = (top[..., i].astype(int) for i in range(3))
    belt = ton & (tr - tb > 24)
    mid = (j("hip_r") + j("hip_l")) / 2
    arms = np.minimum(np.minimum(seg(PIX, j("shoulder_r"), j("elbow_r")), seg(PIX, j("elbow_r"), j("hand_r"))),
                      np.minimum(seg(PIX, j("shoulder_l"), j("elbow_l")), seg(PIX, j("elbow_l"), j("hand_l"))))
    wide = max(abs(j("shoulder_r")[0] - j("shoulder_l")[0]) / 2, 2.0)
    trunk = np.abs(PIX[..., 0] - (j("neck")[0] + (mid[0] - j("neck")[0]) * np.clip((PIX[..., 1] - j("neck")[1]) / max(mid[1] - j("neck")[1], 1), 0, 1.2)))
    sleeve = ton & (arms < 2.6) & (trunk > wide - 0.9)
    fur = 0.9 * ((XX * 5 + YY * 3 + (YY // 2) * 4) % 4 == 0) - 0.9 * ((XX * 3 + YY * 5) % 5 == 0)
    paint(top, ton & ~belt, m["top"], 36, 78)
    if "sleeves" in m:
        paint(top, sleeve, m["sleeves"], 36, 78, 0.4 if m["sleeves"] == m["skin"] else 0)
    if "vest" in m:
        vest = ton & ~sleeve & (YY < mid[1] + 1)
        paint(top, vest, m["vest"], 36, 78, 0.2, fur if m["vest"] in ("fleece", "wolf") else None)
    paint(top, belt, m.get("belt", "leather"), 90, 160)
    if "trim" in m:  # a hem and a line down the front
        hem = ton & (PIX[..., 1] > mid[1] + 0.6) & ~sleeve
        paint(top, hem, m["trim"], 36, 78, 0.5)
    fig = body
    for lay in (legs, top):
        q = lay[..., 3] > 0
        fig[q] = lay[q]
    if "drawn" in m and not asleep:
        dress(fig, legs, top, m, row, j)
    turn = row * np.pi / 4
    front = C(turn)  # 1: facing us, -1: his back
    side = S(turn)
    # --- a robe, or an apron: cloth over the legs
    if "robe" in m or "apron" in m:
        what = m.get("robe", m.get("apron"))
        end = foot - (1.4 if "robe" in m else 3.4)
        for y in range(int(hip), int(np.ceil(end)) + 1):
            line = np.nonzero(fig[y, :, 3] > 0)[0]
            line = line[np.abs(line + 0.5 - mid[0]) < 7.5]
            if len(line) < 2:
                continue
            a0, a1 = line.min(), line.max()
            if "robe" not in m:
                if front < -0.1:
                    continue
                if side > 0.5:
                    a0 = int(a0 + (a1 - a0) * 0.45)
                elif side < -0.5:
                    a1 = int(a1 - (a1 - a0) * 0.45)
                else:
                    a0, a1 = a0 + 1, a1 - 1
            hand = np.minimum(np.linalg.norm(PIX[y] - j("hand_r"), axis=-1), np.linalg.norm(PIX[y] - j("hand_l"), axis=-1)) < 2.2
            for x in range(a0, a1 + 1):
                if hand[x]:
                    continue
                edge = x in (a0, a1) or y == int(np.ceil(end))
                fold = 2.4 - 1.5 * abs((x + 0.5 - (a0 + a1 + 1) / 2 + 1.2) / max((a1 - a0) / 2, 1)) + (0.6 if (x - a0) % 3 == 1 else 0)
                fig[y, x] = (*(INK if edge and "robe" in m else R[what][int(np.clip(round(fold - (1 if edge else 0)), 0, 4))].astype(int)), 255)
        if "apron" in m and front > -0.1:  # its bib
            u = (PIX[..., 0] - (j("neck")[0] + mid[0]) / 2) / wide
            bib = (top[..., 3] > 0) & (luma(top) > 16) & ~sleeve & (np.abs(u - 0.55 * side) < (0.62 if abs(side) < 0.5 else 0.75)) & (YY > j("neck")[1] + 1.5)
            paint(fig, bib, m["apron"], 30, 180, 0.6)
        elif "apron" in m:  # the bow behind
            for x in (-1, 0, 1):
                fig[int(mid[1]) - 1 + abs(x), int(mid[0] + x)] = (*R[m["apron"]][3].astype(int), 255)
    # --- stout, broad
    grown = m.get("wide", 0)
    x0 = int(round(j("neck")[0]))
    if grown:
        rows_ = YY[:, 0] >= int(j("neck")[1]) - (4 if "drawn" in m else 1)
        if "drawn" in m and row not in (0, 4):  # (a belly, not one broad boot)
            rows_ &= YY[:, 0] < int(j("neck")[1]) - 5 + 10
        new = fig.copy()
        new[rows_] = 0
        new[rows_, :x0 - grown] = fig[rows_, grown:x0]
        new[rows_, x0 + grown:] = fig[rows_, x0:FRAME - grown]
        for k in range(-grown, grown):
            new[rows_, x0 + k] = fig[rows_, x0 - (1 if k < 0 else 0)]
        fig = new
    # --- what is on his back
    back = None
    if "back" in m:
        s = Solid()
        if m["back"] == "quiver":
            for i in range(6):
                s.ball((-4.6, 1.8 - i * 0.7, -3.4 + i * 1.5), (1.7, 1.7, 1.7), "leather", shade=0.4 if i % 3 == 0 else 0)
            for k, y in enumerate((-2.6, -1.4, -3.4)):
                s.ball((-4.8 - 0.5 * k, y, 7.0 + 0.6 * k), (0.8, 0.8, 1.7), "linen", shade=1.0 - k * 0.8)
        elif m["back"] == "creel":
            s.ball((-5.0, 0, -1.6), (2.8, 3.6, 3.3), "straw", rough=0.8)
            s.ball((-5.0, 0, 1.3), (2.9, 3.7, 0.9), "leather")
        elif m["back"] == "satchel":
            s.ball((-1.0, 5.6, -5.0), (2.6, 1.6, 2.5), "leather", shade=0.4)
            s.ball((-1.0, 6.4, -4.4), (0.8, 1.0, 0.8), "gold")
        elif m["back"] == "purse":
            s.ball((1.8, -4.4, -4.6), (1.3, 1.3, 1.6), "gold", shade=-0.3)
        elif m["back"] == "bundle":
            for i in range(-3, 4):
                s.ball((-4.6, i * 1.3, -1.6), (1.6, 1.4, 1.9), "ochre", rough=0.4)
            s.ball((-6.0, 0, -1.6), (0.6, 1.0, 2.1), "leather")
        neck = j("neck")
        back = s.draw(row, at=(neck[0], neck[1] + 1.0))
        back = (outline(back[0]), back[1])
    # --- put together; a head on it
    hx, hy = 23.0 + dx + (0.5 if 3 <= row <= 7 else 0), 16.2 + dy
    face = soft_outline(drawn(m["drawn"], row)) if "drawn" in m and hat else outline(head(m, row, hat, asleep))
    out = np.zeros_like(fig)

    def lay(a, ox=0, oy=0):
        q = a[..., 3] > 0
        y_, x_ = np.nonzero(q)
        yy, xx = y_ + oy, x_ + ox
        k = (yy >= 0) & (yy < FRAME) & (xx >= 0) & (xx < FRAME)
        out[yy[k], xx[k]] = a[y_[k], x_[k]]

    behind = back is not None and {"quiver": front > 0.1, "creel": front > 0.1, "bundle": front > 0.1, "satchel": side < -0.5, "purse": front < -0.1 or side < -0.5}[m["back"]]
    if back is not None and behind:
        lay(back[0])
    lay(fig)
    if back is not None and not behind:
        lay(back[0])
    lay(face, int(np.floor(hx)) - 24, int(round(hy)) - 24)
    lay(arm)
    # --- tall, short: a row more or less at the thighs (and in his middle)
    for _ in range(max(m.get("tall", 0), 0)):
        cut = int(hip) + 1
        out[:cut] = np.concatenate([out[1:cut], out[cut:cut + 1]])
    for n in range(max(-m.get("tall", 0), 0)):
        cut = int(hip) + 1 if n == 0 else int(hip) - 3
        out[1:cut + 1] = out[:cut].copy()
        out[0] = 0
    return out


# ---------------------------------------------------------------- faces for the talk screen

TOUCHED = {"osric": [(15, 19, "d8ccb0"), (28, 19, "d8ccb0"), (15, 20, "b77b57"), (28, 20, "b77b57"), (29, 20, "9f6a46"), (17, 18, "efe6d0"), (26, 18, "efe6d0"), (16, 20, "4a2e1c"), (17, 20, "4a2e1c"), (26, 20, "4a2e1c"), (27, 20, "4a2e1c"),
    (18, 20, "905a3c"), (25, 20, "905a3c"), (18, 18, "2c1c14"), (25, 18, "2c1c14"), (21, 22, "d29b76")]}  # by hand: the light in his eyes
PORTRAITS = {"osric": (191, 37, 8.84)}  # his turnaround sheet: where the head begins (x, y), how many of its pixels are one of ours


def portrait(who: str) -> None:
    """Head and shoulders out of his turnaround sheet, 44 x 44, in few colours."""
    x0, y0, step = PORTRAITS[who]
    im = np.array(Image.open(OUT / f"source/{who}_turnaround.png").convert("RGB")).astype(float)
    ground = im[8, 8]
    out = np.zeros((44, 44, 4), np.uint8)
    for y in range(44):
        for x in range(44):
            a, b = int(y0 + y * step), int(x0 + x * step)
            c = im[a + 3:a + 6, b + 3:b + 6].reshape(-1, 3)  # (its middle: an edge taken along would blur him)
            back = (np.abs(c - ground).max(-1) < 16) & (np.ptp(c, axis=-1) < 9)
            if back.mean() < 0.5:
                out[y, x] = (*np.median(c[~back], 0), 255)
    few = Image.fromarray(out[..., :3]).quantize(40, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    few = np.array(few).astype(float)
    grey = (few @ np.array([0.3, 0.59, 0.11]))[..., None]
    out[..., :3] = np.round(np.clip(grey + (few - grey) * 0.74, 0, 255))  # as quiet as the figures
    for x, y, c in TOUCHED.get(who, []):
        out[y, x, :3] = rgb(c)
    Image.fromarray(out).save(OUT / f"{who}_portrait.png")


# ---------------------------------------------------------------- who they are

PEOPLE = {
    # the farmer: a plaited straw hat over a linen coif, a brown beard, an olive tunic (drawn by hand: townsfolk_heads.py)
    "osric": dict(drawn="osric", skin="tan", hair="crop", hair_color="brown", beard="short", hat="straw", hat_color="straw", band="moss", top="moss", sleeves="moss", legs="umber", shirt="linen", wide=1),
    # the fisherman: young and lean, a red knitted cap, a creel on his back
    "perrin": dict(skin="fair", hair="crop", hair_color="black", beard="shadow", hat="knit", hat_color="madder", band="linen", top="sea", legs="slate", shirt="linen", back="creel", tall=1),
    # the smith: bald, black-bearded, bare arms, a leather apron; nobody is broader
    "godric": dict(skin="sooty", hair_color="black", beard="full", top="slate", sleeves="sooty", apron="leather", legs="umber", shirt="slate", wide=1, tall=1),
    # the miner: short, grey-bearded, an iron hat
    "hob": dict(skin="tan", hair="crop", hair_color="grey", beard="full", beard_color="grey", hat="kettle", hat_color="iron", top="umber", vest="hide", sleeves="slate", legs="slate", shirt="slate", tall=-1, wide=1),
    # the hunter: a green hood, a quiver
    "rowan": dict(skin="tan", under="long", hair_color="auburn", beard="short", hat="hood", hat_color="forest", top="moss", vest="hide", legs="hide", shirt="linen", back="quiver", tall=1),
    # the alchemist: old, a long white beard, a violet robe
    "aldous": dict(skin="pale", hair="fringe", hair_color="white", beard="long", top="violet", robe="violet", trim="gold", belt="gold", legs="violet", shirt="violet", back="satchel"),
    # the cook: stout, red-cheeked, ginger moustache, linen cap and apron
    "bart": dict(skin="ruddy", hair="crop", hair_color="ginger", beard="moustache", hat="toque", hat_color="linen", top="madder", sleeves="linen", apron="linen", legs="umber", shirt="linen", wide=2, tall=-1),
    # the merchant: a wine-red gown with gold, a chaperon, a pointed beard, a full purse
    "jocelin": dict(skin="fair", under="crop", hair_color="black", beard="point", hat="chaperon", hat_color="wine", band="wine", top="wine", robe="wine", trim="gold", belt="gold", legs="wine", shirt="linen", back="purse"),
    # the lamplighter: a boy, straw-haired, his hood thrown back
    "tam": dict(skin="fair", hair="mop", hair_color="straw_hair", hat="hoodie_down", hat_color="saffron", top="umber", sleeves="linen", legs="slate", shirt="linen", tall=-2, smooth=True),
    # the lumberjack: a great ginger beard, a wolfskin over a green shirt
    "wat": dict(skin="ruddy", hair="long", hair_color="ginger", beard="full", top="moss", vest="wolf", legs="umber", shirt="moss", wide=1, tall=1),
    # the herdsman: a soft felt hat, grey at the temples, a fleece
    "hodge": dict(skin="tan", hair="long", hair_color="grey", beard="shadow", hat="felt", hat_color="umber", band="moss", top="sea", vest="fleece", legs="ochre", shirt="linen"),
    # the carver of figurines: thin, chestnut hair, a knit cap in saffron, a leather apron over sea-blue, his tools in a satchel
    "ansel": dict(skin="fair", hair="long", hair_color="auburn", beard="shadow", hat="knit", hat_color="saffron", band="umber", top="sea", sleeves="linen", apron="leather", legs="umber", shirt="linen", back="satchel"),
}


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    LOOKS.mkdir(parents=True, exist_ok=True)
    frames = (ROOT / "data/player/paperdoll/chest_frames.tres").read_text()
    frames = re.sub(r' uid="uid://\w+"', "", frames)
    for who in sys.argv[1:] or PEOPLE:
        m = PEOPLE[who]
        for clip in CLIPS:
            s = sheet("body_" + clip)
            out = np.zeros_like(s)
            for row in range(8):
                for col in range(s.shape[1] // FRAME):
                    out[row * FRAME:(row + 1) * FRAME, col * FRAME:(col + 1) * FRAME] = man(m, clip, row, col)
            Image.fromarray(out).save(OUT / f"{who}_{clip}.png")
        if who in PORTRAITS:
            portrait(who)
        plain = {k: v for k, v in m.items() if k not in ("back", "apron", "robe", "vest", "trim")} | {"top": "linen", "sleeves": "linen", "belt": "linen"}
        Image.fromarray(man(plain, "idle", 0, 0, hat=False, asleep=True)).save(OUT / f"{who}_abed.png")
        LOOKS.joinpath(f"{who}.tres").write_text(frames.replace("peasant/paperdoll/chest_", f"townsfolk/{who}_"))


if __name__ == "__main__":
    main()
