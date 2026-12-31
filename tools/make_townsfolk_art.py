#!/usr/bin/env python3
"""The town's people, each his own man (docs/town.md "What they look like").

The body, its clips and the way the clothes move are the knight's paperdoll (body_*, chest_*, feet_*). Everything that makes a man
himself is drawn here: his head (skin, hair, beard, hat) is a little solid model seen from eight sides, seated where the head is
in every frame; his clothes are the tunic and trousers in cloth of their own, with an apron, a robe, a fleece or a mantle; what he
carries on his back goes with him; and he is stout, broad, tall or short.

Writes assets/art/characters/townsfolk/<id>_portrait.png and <id>_abed.png (bareheaded, asleep). Since 30 Dec 2026 they are put together out of
pieces in the world (tools/make_rig_townsfolk.py, which takes their heads from here), no longer drawn clip by clip.  Run: python3 tools/make_townsfolk_art.py [id ...]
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
    "sandy": ramp("3a2a18", "6b5232", "94784c", "b79a68", "d2b988"),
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
    # single things of one man
    "scorched": np.array([[24, 16, 14], [46, 32, 26], [60, 42, 33], [74, 52, 40], [92, 64, 47]], float),
    "barts": np.array([[96, 82, 64], [150, 134, 108], [186, 170, 142], [207, 192, 163], [220, 206, 180]], float),
    "ansels": np.array([[60, 42, 26], [98, 72, 46], [128, 98, 64], [148, 116, 78], [164, 132, 92]], float),
    "aldous": np.array([[30, 24, 32], [50, 41, 50], [66, 54, 66], [80, 66, 78], [94, 80, 92]], float),
    "jocelins": np.array([[38, 14, 18], [70, 28, 32], [92, 40, 42], [108, 50, 50], [122, 62, 58]], float),
    "wicker": np.array([[50, 36, 26], [84, 62, 44], [114, 88, 62], [138, 110, 80], [156, 128, 96]], float),
    "quiver": np.array([[36, 22, 16], [64, 42, 30], [92, 62, 44], [112, 78, 56], [130, 94, 70]], float),
    "lutewood": np.array([[70, 42, 24], [112, 72, 42], [146, 98, 58], [170, 120, 74], [188, 140, 92]], float),
    "ediths": np.array([[36, 42, 32], [66, 76, 58], [88, 99, 76], [104, 116, 90], [120, 132, 104]], float),
    "isoldes": np.array([[14, 20, 26], [24, 34, 42], [34, 46, 56], [44, 60, 72], [58, 76, 88]], float),
    "edmunds": np.array([[34, 24, 18], [54, 40, 32], [70, 52, 43], [84, 64, 53], [98, 76, 62]], float),
    "rowans": np.array([[22, 28, 22], [38, 46, 36], [50, 60, 46], [62, 72, 56], [74, 84, 66]], float),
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


CUT: dict = {}


def cut(who: str) -> np.ndarray:
    """His own drawing (source/<who>_drawn.png, tools/cut_townsfolk.py): eight heads, eight fronts of his clothes."""
    if who not in CUT:
        CUT[who] = np.array(Image.open(OUT / f"source/{who}_drawn.png").convert("RGBA"))
    return CUT[who]


def drawn(who: str, row: int) -> np.ndarray:
    """A head drawn by hand (townsfolk_heads.py), 48x48, the middle of the skull at (24, 24)."""
    name = ROWS[row]
    if who not in DRAWN:
        a = np.zeros((48, 48, 4), np.uint8)
        low = {"hob": 2, "ansel": 2, "jocelin": 1, "rowan": 1, "bart": 1, "hodge": 1, "aldous": 1, "garrick": 1, "edith": 1, "oswin": 1}.get(who, 0)  # (their chins are higher)
        a[10 + low:34 + low, 10:38] = cut(who)[:24, row * 28:row * 28 + 28]
        if who == "hodge" and name == "west":  # (a loose bit before his chin)
            on = a[..., 3] > 0
            first = np.nonzero(on[:22 + low].any(0))[0][0]
            a[22 + low:, :first + 1] = 0
        return a
    h = DRAWN[who]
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


SEAT: dict = {}
NUDGE: dict = {("lucan", 0): -1, ("lucan", 1): -1, ("rowan", 3): 1}  # (who, row) -> px to the right, where a feather or a tail of hair leads `seat` astray


def seat(who: str, row: int, face: np.ndarray, fig: np.ndarray, at: tuple, dx: int, neck: float) -> tuple:
    """How far a head drawn by hand is moved so that the skull is where the knight's is, over the neck, and the chin comes down to
    the collar. Worked out once, from the first picture standing still; the same for all others."""
    if (who, row) not in SEAT:
        on = face[..., 3] > 0
        top = np.nonzero(on.any(1))[0][0]
        his = HEADS[row][HEAD][..., 3] > 0
        ktop = np.nonzero(his.any(1))[0][0]
        middle = lambda q: np.median(np.nonzero(q)[1])
        ox = int(round(middle(his[ktop + 2:ktop + 11]) + dx - (middle(on[top + 2:top + 11]) + at[0]))) + NUDGE.get((who, row), 0)
        x = int(round(neck))
        gaps = []
        for c in range(x - 2, x + 2):
            h = np.nonzero(on[:, np.clip(c - at[0] - ox, 0, 47)])[0]
            b = np.nonzero(fig[at[1] + 24:, c, 3])[0]
            if len(h) and len(b):
                gaps.append(at[1] + 24 + b[0] - (h[-1] + at[1]))
        oy = int(np.clip(min(gaps), 0, 2)) if gaps else 0
        SEAT[who, row] = (ox, oy)
    return SEAT[who, row]


def throat(out: np.ndarray, face: np.ndarray, at: tuple, neck: float, skin: str) -> None:
    """His neck, wherever there would be nothing between the head and the shoulders."""
    x = int(round(neck))
    for c in range(x - 3, x + 3):
        if not 0 <= c < FRAME or not 0 <= c - at[0] < 48:
            continue
        h = np.nonzero(face[:, c - at[0], 3])[0]
        if not len(h):
            continue
        b = np.nonzero(out[max(at[1] + 24, 0):, c, 3])[0]
        if not len(b):
            continue
        for y in range(h[-1] + at[1], at[1] + 24 + b[0]):
            if 0 <= y < FRAME and out[y, c, 3] == 0:
                out[y, c] = (*(INK if c in (x - 3, x + 2) else R[skin][1].astype(int)), 255)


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
    y0 = int(np.floor(neck[1])) - 2
    cover = (top[..., 3] > 0) | (legs[..., 3] > 0) | soft
    done = np.zeros((FRAME, FRAME), bool)
    mantle = []  # what lies on his shoulders goes over the arms, and wider than they are
    turned = view not in c["views"]
    front = [((5 - x if turned else x - 5), y, col) for x, y, col in pixels(c["views"][view.replace("west", "east")] if turned else c["views"][view], c["ink"])]
    for u, y, col in front:
        x, y = int(np.floor(neck[0])) + u, y0 + y
        if 0 <= x < FRAME and 0 <= y < FRAME:
            if y - y0 < c.get("mantle", 0):
                mantle.append((x, y, col))
            if cover[y, x] and (soft[y, x] or inside[y, x]):
                fig[y, x, :3] = col
                done[y, x] = True
    # --- arms: those beside him, or the one on our side
    near = {"south_east": "r", "east": "r", "north_east": "r", "north_west": "l", "west": "l", "south_west": "l"}.get(view)
    if "arms" in c:  # [(how far down his arm: 1 the elbow, 2 the wrist), its colours, dark to light]
        parts = [(end, [rgb(x) for x in cols]) for end, cols in c["arms"]]
    else:
        parts = [(end, [rgb(c["ink"][k]) for k in c[n]]) for end, n in ((0.55, "sleeve"), (1.0, "cuff"), (9.0, "arm"))]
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
            far = t1[y, x] if d1[y, x] <= d2[y, x] and t1[y, x] < 1.0 else 1.0 + max(t2[y, x], 0.0)
            cols = next(q for end, q in parts if far < end)
            lit = 1 if side == near or view == "south" else 0
            fig[y, x, :3] = cols[min(k + (lit if cols is parts[0][1] else 1 if len(cols) == 4 else 0), len(cols) - 1)]
    for x, y, col in mantle:
        fig[y, x] = (*col, 255)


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
    if "robe" in m or "apron" in m or "cloak" in m and front < 0.9:
        what = m.get("robe", m.get("apron", m.get("cloak")))
        end = foot - (1.4 if "robe" in m else 3.4)
        for y in range(int(hip), int(np.ceil(end)) + 1):
            line = np.nonzero(fig[y, :, 3] > 0)[0]
            line = line[np.abs(line + 0.5 - mid[0]) < 7.5]
            if len(line) < 2:
                continue
            a0, a1 = line.min(), line.max()
            if "cloak" in m:  # all his back; from the side the half behind him
                if front > -0.1:
                    a0, a1 = (a0, int(a0 + (a1 - a0) * (0.45 if front < 0.1 else 0.3))) if side > 0 else (int(a1 - (a1 - a0) * (0.45 if front < 0.1 else 0.3)), a1)
            elif "robe" not in m:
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
                if "hem" in m and y == int(np.ceil(end)) and not x in (a0, a1):
                    fig[y, x] = (*R[m["hem"]][2 + (x % 2)].astype(int), 255)
                    continue
                fig[y, x] = (*(INK if edge and "robe" in m else R[what][int(np.clip(round(fold - (1 if edge else 0)), 0, 4))].astype(int)), 255)
        if "drawn" in m:
            pass  # (the rest of it is in the drawing)
        elif "apron" in m and front > -0.1:  # its bib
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
        if "drawn" in m and row not in (0, 4):  # a dark line grown broad with him is one line again
            dark = (luma(fig) < 32) & (fig[..., 3] > 0)
            for y in np.nonzero(rows_)[0]:
                for x in range(1, FRAME - 1):
                    if dark[y, x] and dark[y, x - 1] and fig[y, x + 1, 3] and fig[y, max(x - 6, 0):x - 1, 3].any():
                        beside = [u for u in range(x + 1, min(x + 6, FRAME)) if fig[y, u, 3] and not dark[y, u]]
                        if beside:
                            fig[y, x] = fig[y, beside[0]]
    # --- what is on his back
    back = None
    if "back" in m:
        s = Solid()
        if m["back"] == "quiver":
            for i in range(6):
                s.ball((-4.6, 1.8 - i * 0.7, -3.4 + i * 1.5), (1.7, 1.7, 1.7), "quiver", shade=0.4 if i % 3 == 0 else 0)
            for k, y in enumerate((-2.6, -1.4, -3.4)):
                s.ball((-4.8 - 0.5 * k, y, 7.0 + 0.6 * k), (0.8, 0.8, 1.7), "linen", shade=1.0 - k * 0.8)
        elif m["back"] == "creel":
            s.ball((-4.6, 0, -0.2), (2.6, 3.4, 3.2), "wicker", rough=0.8)
            s.ball((-4.6, 0, 2.7), (2.7, 3.5, 0.9), "wicker", shade=0.8)
        elif m["back"] == "shield":
            s.ball((-4.4, 0, 0.6), (0.9, 4.4, 4.4), "iron", shade=-0.8)
            s.ball((-4.9, 0, 0.6), (0.9, 3.7, 3.7), "quiver")
            s.ball((-5.9, 0, 0.6), (0.8, 1.2, 1.2), "iron")
        elif m["back"] == "lute":
            s.ball((-4.6, 0.8, -1.4), (1.7, 2.7, 3.0), "lutewood", shade=0.5)
            s.ball((-5.9, 0.6, -1.0), (0.6, 0.9, 0.9), "hide", shade=-1.0)
            for i in range(6):
                s.ball((-4.6, 0.2 - i * 0.6, 1.6 + i * 1.0), (0.9, 0.8, 0.9), "hide", shade=0.6)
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

    behind = back is not None and {"shield": front > 0.1, "lute": front > 0.1, "quiver": front > 0.1, "creel": front > 0.1, "bundle": front > 0.1, "satchel": side < -0.5, "purse": front < -0.1 or side < -0.5}[m["back"]]
    if back is not None and behind:
        lay(back[0])
    lay(fig)
    if back is not None and not behind:
        lay(back[0])
    at = (int(np.floor(hx)) - 24, int(round(hy)) - 24)
    if "drawn" in m and hat:
        if (m["drawn"], row) not in SEAT and (clip, col) != ("idle", 0):
            man(m, "idle", row, 0)
        ox, oy = seat(m["drawn"], row, face, fig, at, dx, j("neck")[0])
        at = (at[0] + ox, at[1] + oy)
        throat(out, face, at, j("neck")[0], m["skin"])
    lay(face, *at)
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
# the others: iris, skin and its shade; then rows of letters (K lid, W white, P pupil, I iris, L the light in it)
EYES = {
    "perrin": ("6c8296", "c49c86", "9c725e", [(16, 16, "KKKK"), (17, 16, "WIPW"), (18, 16, "tuut"), (16, 26, "KKKK"), (17, 26, "WIPW"), (18, 26, "tuut")]),
    "godric": ("5c3a26", "b9835f", "8a5c42", [(15, 15, "KKKKu"), (16, 15, "uWIPu"), (17, 15, "utttu"), (15, 25, "KKKKu"), (16, 25, "PIWuu"), (17, 25, "tttuu")]),
    "hob": ("7c5030", "cc9474", "9c6448", [(18, 14, "tKKKKt"), (19, 14, "KWPLWt"), (20, 14, "KWIPWt"), (21, 14, "tuIIut"), (18, 24, "tKKKKt"), (19, 24, "tWPLWK"), (20, 24, "tWIPWK"), (21, 24, "tuIIut")]),
    "rowan": ("5c7a50", "b07a56", "8a5a3e", [(18, 14, "KKKKKK"), (19, 14, "uWIPLW"), (20, 14, "utWIIt"), (18, 25, "KKKKKK"), (19, 25, "WPLIWu"), (20, 25, "tIIWtu")]),
    "aldous": ("7a5636", "d0a080", "9c7056", [(18, 15, "utttuu"), (19, 15, "tKKKKt"), (20, 15, "WWPLWt"), (21, 15, "WWIPWt"), (22, 15, "tttttu"), (18, 24, "uutttu"), (19, 24, "tKKKKt"), (20, 24, "tWPLWW"), (21, 24, "tWIPWW"), (22, 24, "uttttt")]),
    "jocelin": ("7a4a2a", "dcab88", "a87456", [(17, 14, "KKKKKu"), (18, 14, "KWPLPW"), (19, 14, "uWIPIW"), (20, 14, "utIIIt"), (17, 25, "uKKKKK"), (18, 25, "WPLPWK"), (19, 25, "WIPIWu"), (20, 25, "tIIItu")]),
    "ansel": ("6c82a0", "e4b098", "b07e66", [(19, 14, "tKKKKt"), (20, 14, "KWPLPW"), (21, 14, "uWIPIW"), (22, 14, "utIIIt"), (19, 25, "tKKKKt"), (20, 25, "WPLPWK"), (21, 25, "WIPIWu"), (22, 25, "tIIItu")]),
    "tam": ("a07c3c", "c0906a", "80583e", [(17, 16, "KKKK"), (18, 16, "WIPW"), (19, 16, "tIIt"), (20, 16, "tttt"), (17, 25, "KKKKu"), (18, 25, "WIPWu"), (19, 25, "tIItu"), (20, 25, "ttttu")]),
    "wat": ("6e93a6", "cf8f70", "a0603f", [(14, 15, "KKKK"), (15, 15, "WIPW"), (16, 15, "tIIt"), (17, 15, "uuuu"), (14, 25, "KKKK"), (15, 25, "WIPW"), (16, 25, "tIIt"), (17, 25, "uuuu")]),
    "hodge": ("80602e", "d09a78", "9c6a4c", [(20, 14, "KKKKK"), (21, 14, "WPLPW"), (22, 14, "WIPIW"), (23, 14, "tIIIt"), (24, 14, "uuuuu"), (20, 25, "KKKKK"), (21, 25, "WPLPW"), (22, 25, "WIPIW"), (23, 25, "tIIIt"), (24, 25, "uuuuu")]),
}
EYES |= {
    "edmund": ("6a4628", "c49272", "94664a", [(16, 15, "KKKK"), (17, 15, "WPLW"), (18, 15, "tIIt"), (16, 25, "KKKK"), (17, 25, "WPLW"), (18, 25, "tIIt")]),
    "garrick": ("6a86a6", "b9876b", "8a6048", [(16, 13, "KKKK"), (17, 13, "WIPW"), (18, 13, "tIIt"), (16, 23, "KKKK"), (17, 23, "WIPW"), (18, 23, "tIIt")]),
    "edith": ("7c7a3c", "dcab88", "a87456", [(18, 15, "KKKKK"), (19, 15, "WPLPW"), (20, 15, "WIPIW"), (21, 15, "tIIIt"), (18, 26, "KKKKK"), (19, 26, "WPLPW"), (20, 26, "WIPIW"), (21, 26, "tIIIt")]),
    "oswin": ("a86c2c", "b27c56", "7e5238", [(17, 15, "KKKKK"), (18, 15, "WPLPW"), (19, 15, "tIIIt"), (17, 25, "KKKKK"), (18, 25, "WPLPW"), (19, 25, "tIIIt")]),
    "isolde": ("7a98ae", "e2bda4", "b08a78", [(18, 13, "KKKKK"), (19, 13, "WPLPW"), (20, 13, "WIPIW"), (21, 13, "tIIIt"), (18, 25, "KKKKK"), (19, 25, "WPLPW"), (20, 25, "WIPIW"), (21, 25, "tIIIt")]),
    "lucan": ("6c9450", "d0a084", "9c6c52", [(18, 16, "KKKK"), (19, 16, "WPLW"), (20, 16, "WIIW"), (21, 16, "tttt"), (18, 26, "KKKK"), (19, 26, "WPLW"), (20, 26, "WIIW"), (21, 26, "tttt")]),
    "barnaby": ("7e6a34", "cf9c7c", "a06a50", [(15, 14, "uttttu"), (16, 14, "tuuuut"), (17, 14, "KKKKKK"), (18, 14, "uWPIWt"), (19, 14, "uttttu"), (15, 24, "uttttu"), (16, 24, "tuuuut"), (17, 24, "KKKKKK"), (18, 24, "tWIPWu"), (19, 24, "uttttu")]),
    "wilkin": ("5a86a8", "c08a68", "94604a", [(12, 15, "uttttu"), (13, 15, "KKKKK"), (14, 15, "uWPIWt"), (15, 15, "tttttu"), (12, 24, "uttttu"), (13, 24, "KKKKK"), (14, 24, "tWIPWu"), (15, 24, "uttttt")]),
}
PORTRAITS = {"osric": (191, 37, 8.84), "perrin": (200, 22, 8.3), "godric": (184, 28, 8.3), "hob": (178, 16, 8.5), "rowan": (180, 24, 8.3), "aldous": (172, 14, 8.6),
    "bart": (190, 40, 8.5), "jocelin": (176, 24, 8.3), "ansel": (186, 24, 8.3), "tam": (188, 16, 8.4), "wat": (194, 28, 8.4), "hodge": (178, 8, 8.5),
    "edmund": (190, 30, 8.4), "garrick": (196, 22, 8.4), "edith": (184, 24, 8.3), "oswin": (186, 28, 8.3), "isolde": (188, 14, 8.3), "lucan": (176, 14, 8.7), "barnaby": (182, 22, 8.4), "wilkin": (176, 22, 8.5)}  # his turnaround sheet: where the head begins (x, y), how many of its pixels are one of ours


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
    if who in EYES:  # bits of the ground between his hairs
        for _ in range(2):
            on = np.pad(out[..., 3] > 0, 1)
            open_ = ~(on[:-2, 1:-1] & on[2:, 1:-1] & on[1:-1, :-2] & on[1:-1, 2:])
            c = out[..., :3].astype(float)
            out[open_ & (np.abs(c - ground).max(-1) < 46) & (np.ptp(c, axis=-1) < 30)] = 0
    few = Image.fromarray(out[..., :3]).quantize(40 if who == "osric" else 72, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    few = np.array(few).astype(float)
    grey = (few @ np.array([0.3, 0.59, 0.11]))[..., None]
    out[..., :3] = np.round(np.clip(grey + (few - grey) * 0.74, 0, 255))  # as quiet as the figures
    for x, y, c in TOUCHED.get(who, []):
        out[y, x, :3] = rgb(c)
    if who in EYES:
        iris, skin, shade, rows = EYES[who]
        ink = {"K": "24150f", "W": "d6c8b4", "P": "1c1110", "I": iris, "L": "f2e9d8", "u": skin, "t": shade}
        for y, x, letters in rows:
            for n, l in enumerate(letters):
                out[y, x + n] = (*rgb(ink[l]), 255)
    Image.fromarray(out).save(OUT / f"{who}_portrait.png")


# ---------------------------------------------------------------- who they are

PEOPLE = {
    # the farmer: a plaited straw hat over a linen coif, a brown beard, an olive tunic (drawn by hand: townsfolk_heads.py)
    "osric": dict(drawn="osric", skin="tan", hair="crop", hair_color="brown", beard="short", hat="straw", hat_color="straw", band="moss", top="moss", sleeves="moss", legs="umber", shirt="linen", wide=1),
    # the fisherman: old and lean, stubbled, a slate-blue hood with a ragged cape, a rope for a belt, a creel on his back
    "perrin": dict(drawn="perrin", skin="tan", hair="crop", hair_color="grey", beard="shadow", top="slate", legs="umber", shirt="linen", back="creel", tall=1),
    # the smith: black hair tied behind, a plaited beard, bare arms, a scorched leather apron; nobody is broader
    "godric": dict(drawn="godric", skin="sooty", hair="crop", hair_color="black", beard="full", top="hide", legs="umber", shirt="slate", apron="scorched", wide=1, tall=1),
    # the miner: short and sturdy, a red mop under a leather cap with a candle on it, a gap in his grin
    "hob": dict(drawn="hob", skin="tan", hair="mop", hair_color="auburn", beard="moustache", top="umber", legs="slate", shirt="linen", tall=-1, wide=1),
    # the hunter: a woman, brown, her red-brown curls tied behind with a crow's feather, fur on her shoulders, a green cloak, a quiver
    "rowan": dict(drawn="rowan", skin="sooty", hair="long", hair_color="auburn", top="forest", legs="hide", shirt="linen", cloak="rowans", back="quiver"),
    # the alchemist: long grey hair, a pointed beard, a scholar's cap awry, a singed violet robe, bottles at his belt
    "aldous": dict(drawn="aldous", skin="pale", hair="long", hair_color="grey", beard="long", top="violet", robe="aldous", legs="violet", shirt="violet"),
    # the cook: round, bald on top, a great moustache, a stained apron over madder
    "bart": dict(drawn="bart", skin="ruddy", hair="fringe", hair_color="brown", beard="moustache", top="madder", apron="barts", legs="umber", shirt="linen", wide=2, tall=-1),
    # the merchant: a woman, dark plaits coiled over her ears, a gold fillet and a veil, a wine-red gown with gold
    "jocelin": dict(drawn="jocelin", skin="fair", hair="long", hair_color="brown", top="wine", robe="jocelins", hem="gold", legs="wine", shirt="linen"),
    # the lamplighter: tall, lean, going grey, a charcoal coat with a yellow lining, candles and a lantern at his belt
    "tam": dict(drawn="tam", skin="tan", hair="crop", hair_color="grey", beard="short", top="slate", legs="umber", shirt="linen", tall=2),
    # the lumberjack: a great ginger beard, bear's fur over a russet tunic
    "wat": dict(drawn="wat", skin="ruddy", hair="long", hair_color="ginger", beard="full", top="madder", legs="umber", shirt="linen", wide=2, tall=1),
    # the herdsman: brown curls, a green cap with a goose's feather, a fleece over a green tunic
    "hodge": dict(drawn="hodge", skin="tan", hair="mop", hair_color="brown", beard="shadow", top="moss", legs="ochre", shirt="linen"),
    # the carver of figurines: young and slender, a mop of straw-fair hair, a leather apron with his knives in it
    "ansel": dict(drawn="ansel", skin="fair", hair="mop", hair_color="straw_hair", top="linen", apron="ansels", legs="moss", shirt="linen"),
    # the carpenter: grey at the temples, a red chalk behind his ear, sleeves rolled up, a long leather apron, a mallet at his belt
    "edmund": dict(drawn="edmund", skin="tan", hair="crop", hair_color="brown", beard="short", top="linen", apron="edmunds", legs="moss", shirt="linen", wide=1),
    # the guard: cropped hair, a scar, mail under a faded blue tabard, an iron plate on one shoulder, a round shield on his back
    "garrick": dict(drawn="garrick", skin="tan", hair="stubble", hair_color="black", beard="shadow", top="slate", legs="slate", shirt="slate", back="shield", wide=1, tall=1),
    # the weaver: a woman, a chestnut braid over her shoulder, a linen kerchief, a rose waistcoat over a sage-green gown
    "edith": dict(drawn="edith", skin="fair", hair="long", hair_color="auburn", top="moss", robe="ediths", legs="moss", shirt="linen"),
    # the stablemaster: windblown brown hair, a red neckcloth, mustard sleeves, a riding jerkin, tall boots, a rope at his belt
    "oswin": dict(drawn="oswin", skin="tan", hair="mop", hair_color="brown", top="hide", legs="umber", shirt="ochre", tall=1),
    # the jeweller: a woman, black hair with a white streak in a golden net, teal under a dark gown stitched with gold
    "isolde": dict(drawn="isolde", skin="pale", hair="long", hair_color="black", top="slate", robe="isoldes", hem="gold", legs="slate", shirt="slate", tall=1),
    # the bard: auburn hair to the shoulders, a red cap with a pheasant's feather, a green cloak on one shoulder, a lute
    "lucan": dict(drawn="lucan", skin="fair", hair="long", hair_color="auburn", beard="point", top="madder", legs="ochre", shirt="madder", back="lute"),
    # the watchman who sleeps: sandy hair with straw in it, heavy lids, a round belly in a quilted jacket laced wrong, the keys of all four gates
    "barnaby": dict(drawn="barnaby", skin="fair", hair="mop", hair_color="sandy", top="linen", legs="moss", shirt="linen", wide=2),
    # the drunkard: bald on top, long grey strings of hair with a leaf in them, a red nose, a stained plum tunic, a cup and a flask at his belt, one shoe
    "wilkin": dict(drawn="wilkin", skin="ruddy", hair="fringe", hair_color="grey", beard="full", top="violet", legs="umber", shirt="violet"),
}


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for who in sys.argv[1:] or PEOPLE:
        m = PEOPLE[who]
        if who in PORTRAITS:
            portrait(who)
        plain = {k: v for k, v in m.items() if k not in ("back", "apron", "robe", "vest", "trim", "cloak", "hem")} | {"top": "linen", "sleeves": "linen", "belt": "linen"}
        Image.fromarray(man(plain, "idle", 0, 0, hat=False, asleep=True)).save(OUT / f"{who}_abed.png")


if __name__ == "__main__":
    main()
