#!/usr/bin/env python3
"""The old graveyard in the forest (docs/wilds.md "The old graveyard"): ruined walls, headstones, tombs, the mourner and the crypt.
All drawn here, no PixelLab. Writes assets/art/environment/graveyard/<name>.png and data/world/graveyard_props.json (where each
stands on its ground); then tools/make_season_art.py, --import, tools/graveyard_builder.gd (the scenes)."""
import json
import random
from pathlib import Path

import numpy as np
from PIL import Image

import make_townsfolk_art as T

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/art/environment/graveyard"
ST = np.array([[24, 23, 27], [44, 43, 47], [66, 65, 67], [90, 88, 87], [116, 113, 108], [146, 142, 134]])
MOSS = np.array([[38, 40, 20], [60, 64, 28], [86, 88, 38], [116, 114, 54]])
EARTH = np.array([[30, 19, 13], [48, 31, 21], [68, 45, 30], [90, 62, 42]])
INK = (15, 13, 16)
T.R["stone"] = ST[[1, 2, 3, 4, 5]].astype(float)
T.R["mossy"] = np.array([ST[1], MOSS[0], MOSS[1], MOSS[2], ST[4]], float)


class Pic:
    def __init__(self, w, h):
        self.a = np.zeros((h, w, 4), int)
        self.w, self.h = w, h

    def put(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.a[y, x] = (*c, 255)

    def on(self, x, y):
        return 0 <= x < self.w and 0 <= y < self.h and self.a[y, x, 3] > 0

    def moss(self, rng, share, reach=4):
        """It grows on what faces up, and runs down from there."""
        for x in range(self.w):
            for y in range(self.h):
                if self.on(x, y) and not self.on(x, y - 1) and rng.random() < share:
                    for k in range(rng.randint(1, reach)):
                        for i in range(rng.randint(1, 3)):
                            if self.on(x + i, y + k) and rng.random() < 0.85:
                                self.put(x + i, y + k, MOSS[max(0, 3 - k - rng.randint(0, 1))])
        for _ in range(int(self.w * self.h * share * 0.02)):
            x, y = rng.randrange(self.w), rng.randrange(self.h)
            for i in range(rng.randint(2, 5)):
                p = (x + rng.randint(-2, 2), y + rng.randint(-1, 1))
                if self.on(*p):
                    self.put(*p, MOSS[rng.randint(0, 2)])

    def tufts(self, rng, y, share=0.5):
        """Grass grown up against its foot."""
        for x in range(1, self.w - 1):
            if rng.random() < share and any(self.on(x, y - k) for k in range(4)):
                tall = rng.randint(2, 5)
                for k in range(tall):
                    self.put(x, y - k, MOSS[min(3, 1 + k * 3 // tall)])

    def image(self):
        a = T.outline(self.a.astype(np.uint8), INK)
        return Image.fromarray(a)


def masonry(p: Pic, x0, x1, foot, tops, rng, course=6, light=0.0):
    """Rough stones in courses from `foot` up; where the wall has crumbled below a stone's top (`tops[x]`: px it still stands) it is gone."""
    n = 0
    y = foot
    while foot - y < max(tops):
        h = course + rng.randint(-1, 1)
        x = x0 - rng.randint(0, 5)
        while x < x1:
            w = rng.randint(6, 11)
            a, b = max(x, x0), min(x + w, x1)
            if b - a >= 2 and all(tops[i - x0] >= foot - y + h * 0.55 for i in range(a, b)):
                tone = rng.choice((2.3, 2.8, 3.2, 3.2, 3.7)) + light
                for j in range(h):
                    for i in range(a, b):
                        edge = (i == x + w - 1) or j == h - 1
                        corner = (i in (x, x + w - 1)) and j in (0, h - 1)
                        s = tone + (0.9 if j == 0 else 0) + (0.4 if i == x else 0) - (1.5 if edge else 0) - (1.2 if corner else 0)
                        if rng.random() < 0.10:
                            s += rng.choice((-0.9, 0.7))
                        p.put(i, y - h + 1 + j, ST[int(np.clip(round(s), 0, 5))])
            x += w
        y -= h
        n += 1


def cap(p: Pic, x0, x1, deep=4):
    """The top of the wall, seen a little from above: light, broken by cracks."""
    for x in range(x0, x1):
        ys = np.nonzero(p.a[:, x, 3])[0]
        if len(ys):
            for k in range(1, deep):
                p.put(x, ys[0] - k, ST[4 if (x * 7 + k * 3) % 11 else 2])
            p.put(x, ys[0] - deep, ST[5 if x % 7 else 3])


def rough(rng, w, low, high, step=5):
    pts = [rng.uniform(low, high) for _ in range(w // step + 2)]
    return [pts[i // step] for i in range(w)]


def wall(w, low, high, seed, fall=None):
    rng = random.Random(seed)
    tops = rough(rng, w, low, high)
    if fall:  # falls away to one side
        tops = [t * (1 - i / w * 0.85 if fall > 0 else 0.15 + i / w * 0.85) for i, t in enumerate(tops)]
    p = Pic(w + 4, int(high) + 14)
    foot = p.h - 4
    masonry(p, 2, w + 2, foot, tops, rng)
    cap(p, 2, w + 2)
    for _ in range(3 if fall or low < 14 else 1):  # stones that came down
        x = rng.randint(3, w - 6)
        for j in range(4):
            for i in range(6):
                if not (i in (0, 5) and j in (0, 3)):
                    p.put(x + i, foot - 1 + j, ST[4 if j == 0 else 3 if j < 3 else 1])
    p.moss(rng, 0.4)
    p.tufts(rng, p.h - 3, 0.35)
    return p.image()


def pillar(high, seed, ball=True):
    rng = random.Random(seed)
    p = Pic(24, high + 22)
    foot = p.h - 4
    masonry(p, 4, 20, foot, [high] * 16, rng, 7)
    y = foot - high
    for j in range(5):
        for x in range(2, 22):
            p.put(x, y - 1 + j - 3, ST[5 if j == 0 else 4 if j < 3 else 2])
    if ball:
        for j in range(9):
            for i in range(9):
                d = ((i - 4) ** 2 + (j - 4) ** 2)
                if d < 19:
                    p.put(8 + i, y - 13 + j, ST[int(np.clip(4.4 - (i + j) * 0.3 + (i < 3) * 0.4, 1, 5))])
    p.moss(rng, 0.35)
    p.tufts(rng, p.h - 3, 0.5)
    return p.image()


def headstone(kind, seed, lean=0):
    rng = random.Random(seed)
    w, h = {"round": (13, 19), "point": (12, 22), "square": (14, 16), "cross": (15, 25), "broken": (13, 12), "wheel": (15, 26)}[kind]
    m = np.zeros((h, w), bool)
    c = (w - 1) / 2
    for y in range(h):
        for x in range(w):
            d = abs(x - c)
            if kind == "round":
                m[y, x] = y > c or (d ** 2 + (y - c) ** 2) < (c + 0.4) ** 2
            elif kind == "point":
                m[y, x] = y >= d * 1.3
            elif kind == "square":
                m[y, x] = not (y == 0 and d > c - 1)
            elif kind == "broken":
                m[y, x] = y > 2 + 2.2 * np.sin(x * 0.9 + 1) + x * 0.35
            elif kind == "cross":
                m[y, x] = d < 2.6 or 6 <= y < 11
            else:
                r = np.hypot(x - c, y - 8)
                m[y, x] = d < 2.4 or 5.8 <= y < 10.6 or 4.2 < r < 7.2
    p = Pic(w + 12, h + 9)
    foot = p.h - 5
    for y in range(h):
        sx = 5 + round(lean * (h - y) / h)
        for x in range(w):
            if m[y, x]:
                for k in (2, 1):  # its thickness
                    if not (x + k < w and m[y, x + k]):
                        p.put(sx + x + k, foot - h + 1 + y, ST[1])
        for x in range(w):
            if m[y, x]:
                up = y == 0 or not m[y - 1, x]
                left = x == 0 or not m[y, x - 1]
                s = 3.3 - 0.9 * y / h + (1.6 if up else 0) + (0.8 if left else 0) + rng.choice((0, 0, 0, 0, -0.8, 0.5))
                p.put(sx + x, foot - h + 1 + y, ST[int(np.clip(round(s), 1, 5))])
    if kind in ("round", "square", "point"):  # what was cut into it, nearly gone
        for r in range(3):
            yy = foot - h + 8 + r * 3
            sx = 5 + round(lean * (foot - yy) / h)
            for x in range(3, w - 3):
                if rng.random() < 0.72:
                    p.put(sx + x, yy, ST[1])
    if rng.random() < 0.6 and kind not in ("cross", "wheel"):  # a crack
        x, y = 5 + rng.randint(4, w - 4), foot - h + 4
        for _ in range(8):
            if p.on(x, y):
                p.put(x, y, ST[0])
            y += 1
            x += rng.choice((-1, 0, 0, 1))
    p.moss(rng, 0.45, 5)
    for x in range(2, p.w - 2):  # sunk in the earth
        for k in range(rng.randint(1, 3)):
            p.put(x, foot + 2 - k, EARTH[2 - min(k, 2) + (rng.random() < 0.3)])
    p.tufts(rng, p.h - 2, 0.5)
    return p.image()


def ledger(seed):
    """A slab lying on a grave, sunk to one side."""
    rng = random.Random(seed)
    p = Pic(22, 32)
    for y in range(24):
        for x in range(15):
            xx = 3 + x + y // 12
            edge = x in (0, 14) or y in (0, 23)
            s = 3.6 + (1.0 if x == 0 or y == 0 else 0) - (0.9 if x == 14 else 0) + rng.choice((0, 0, 0, -0.6, 0.4)) - (1.5 if not edge and (x in (2, 12) or y in (2, 21)) else 0)
            p.put(xx, 3 + y, ST[int(np.clip(round(s), 1, 5))])
    for k in range(9):  # a sword cut in it
        p.put(11, 8 + k, ST[1])
    for k in range(-2, 3):
        p.put(11 + k, 10, ST[1])
    for x in range(15):
        for k in range(3):
            p.put(5 + x, 27 + k, ST[1 if k else 2])
    p.moss(rng, 0.5, 6)
    p.tufts(rng, 31, 0.5)
    return p.image()


def tomb(seed, opened=False):
    """A chest tomb: arches along its side, a heavy lid (pushed askew)."""
    rng = random.Random(seed)
    p = Pic(46, 38)
    foot = 34
    for y in range(15):
        for x in range(36):
            s = 2.8 - y * 0.05 + (0.5 if x < 2 else 0) - (0.8 if x > 33 else 0) + rng.choice((0, 0, 0, -0.5, 0.4))
            a = (x - 1) % 9
            if 2 <= a <= 7 and 3 <= y <= 13 and not (y == 3 and a in (2, 7)):
                s = 1.0 if y < 12 else 1.8
                if a == 2 or y == 3:
                    s = 0
            p.put(5 + x, foot - 14 + y, ST[int(np.clip(round(s), 0, 5))])
    if opened:
        for y in range(9):
            for x in range(34):
                p.put(6 + x, 11 + y, (9, 8, 11) if 1 < y and 0 < x < 33 else ST[4])
    for y in range(11):
        for x in range(40):
            xx = 3 + x + (y // 3 + 4 if opened else 0)
            yy = 10 + y + (round(x * 0.18) - 5 if opened else 0)
            rim = x in (0, 39) or y == 0
            s = 4.0 + (1 if rim else 0) - (1.4 if not rim and (x in (3, 36) or y in (3, 8)) else 0) + rng.choice((0, 0, 0, -0.6, 0.4))
            if not (opened and x > 34):
                p.put(xx, yy, ST[int(np.clip(round(s), 1, 5))])
                if y == 10:
                    p.put(xx, yy + 1, ST[2]); p.put(xx, yy + 2, ST[1])
    p.moss(rng, 0.4, 5)
    p.tufts(rng, 36, 0.45)
    return p.image()


def pit(seed):
    """An open grave, the earth thrown up beside it. Nobody remembers digging it."""
    rng = random.Random(seed)
    p = Pic(44, 38)
    for y in range(26):
        for x in range(17):
            if (x in (0, 16) and y in (0, 25)):
                continue
            s = 0 if y > 6 else (1 if y > 3 else 2)
            col = (8, 6, 8) if y > 9 and 1 < x < 15 else EARTH[max(0, s - (x > 13))]
            p.put(6 + x + (rng.random() < 0.25), 6 + y, col)
    for _ in range(70):
        x, y = rng.gauss(32, 4.2), rng.gauss(22, 5.5)
        for j in range(3):
            for i in range(4):
                p.put(int(x) + i, int(y) + j, EARTH[3 - j if rng.random() < 0.8 else 1])
    p.tufts(rng, 34, 0.25)
    return p.image()


def mourner():
    """Hooded, bent over folded hands, on a plinth; the rain has had her face."""
    s = T.Solid()
    for k in range(9):
        t = k / 8
        s.ball((-0.6 + 0.4 * np.sin(t * 3), 0, -9 + 15 * t), (4.6 - 1.4 * t, 5.4 - 1.5 * t, 2.8), "stone", rough=0.25, shade=-0.35 + 0.2 * (k % 2))
    for y in (-1, 1):
        s.ball((2.4, 3.6 * y, 3.0), (2.0, 1.9, 3.8), "stone", shade=-0.1)
        s.ball((4.0, 1.4 * y, 0.6), (1.9, 1.4, 1.4), "stone", shade=0.5)
    s.ball((0.6, 0, 10.6), (3.7, 3.6, 4.1), "stone", lambda x, y, z: ~((x > 2.0) & (np.abs(y) < 2.3) & (z < 1.8)))
    s.ball((0.8, 0, 10.0), (2.6, 2.6, 3.0), "stone", shade=-1.7)
    a, _ = s.draw(0, 48, 56, (24.0, 28.0))
    p = Pic(48, 60)
    p.a[2:58] = 0
    rng = random.Random(4)
    masonry(p, 14, 34, 54, [13] * 20, rng, 6)
    for j in range(5):
        for x in range(12, 36):
            p.put(x, 38 + j, ST[5 if j == 0 else 4 if j < 4 else 2])
    fig = T.outline(a, INK)
    q = fig[..., 3] > 0
    p.a[:56][q] = fig[q]
    p.moss(rng, 0.3, 4)
    p.tufts(rng, 57, 0.5)
    im = p.image()
    return im


def crypt():
    """A low gable of dressed stone let into a mound of rock, steps going down behind an iron gate."""
    W, H = 148, 112
    rng = random.Random(8)
    p = Pic(W, H)
    rocks = [Image.open(ROOT / f"assets/art/environment/forest/{n}.png").convert("RGBA") for n in ("boulder_large", "boulder_large")]
    rocks = [r.crop(r.getbbox()) for r in rocks]
    pile = Image.new("RGBA", (W, H))
    # heaped from the back to the front: [middle, foot, which, turned round]
    for x, y, n, turned in ((74, 52, 0, 0), (52, 60, 1, 1), (98, 62, 0, 1), (36, 78, 0, 0), (112, 80, 1, 0), (74, 74, 1, 0), (24, 96, 1, 1), (124, 98, 0, 1), (38, 102, 0, 1), (112, 104, 1, 1)):
        r = rocks[n].transpose(Image.FLIP_LEFT_RIGHT) if turned else rocks[n]
        pile.alpha_composite(r, (max(0, min(W - r.width, x - r.width // 2)), max(0, y - r.height)))
    p.a[:] = np.array(pile)
    p.a[p.a[..., 3] < 128] = 0
    foot, x0, x1 = 104, 46, 102
    mid = (x0 + x1) / 2
    tops = [44 + 20 * (1 - abs(x + 0.5 - mid) / 28) for x in range(x0, x1)]
    front = Pic(W, H)
    masonry(front, x0, x1, foot, [72] * (x1 - x0), rng, 7, 0.3)
    for x in range(x0, x1):
        for y in range(foot - int(tops[x - x0]), foot + 1):
            p.a[y, x] = front.a[y, x]
    for x in range(x0 - 3, x1 + 3):  # the gable's coping
        t = 45 + 21 * (1 - abs(x + 0.5 - mid) / 31)
        for k in range(6):
            p.put(x, int(foot - t - 3 + k), ST[5 if k == 0 else 4 if k < 4 else 1])
    for side in (x0 - 3, x1 - 5):  # buttresses
        masonry(p, side, side + 8, foot + 1, [34] * 8, rng, 8, 0.6)
        for k in range(3):
            for x in range(side - 1, side + 9):
                p.put(x, foot - 34 - k, ST[5 - k])
    # the door: a pointed arch
    def arch(x, y, w, h):
        d = abs(x + 0.5 - mid)
        up = foot - y
        if up < h - w * 1.1:
            return d < w
        return d < w and np.hypot(d + w * 0.35, (up - (h - w * 1.1)) * 0.92) < w * 1.35
    for y in range(foot - 60, foot + 1):
        for x in range(x0, x1):
            if arch(x, y, 15, 42):
                wedge = int((np.arctan2(foot - 28 - y, x + 0.5 - mid) + 7) * 4) if y < foot - 26 else (foot - y) // 6
                p.put(x, y, ST[4 if wedge % 2 else 3])
                if not arch(x, y, 14, 41):
                    p.put(x, y, ST[1])
            if arch(x, y, 11, 37):
                up = foot - y
                col = (7, 6, 9)
                if up < 15:  # steps going down
                    k = up % 5
                    col = tuple((ST[2 if k == 4 else 1] * (1 - up / 20)).astype(int))
                p.put(x, y, col)
    for x in range(int(mid) - 10, int(mid) + 11):  # the gate
        for y in range(foot - 40, foot - 1):
            if arch(x, y, 11, 37) and ((x - int(mid)) % 4 == 0 or foot - y in (8, 26)):
                p.put(x, y, (74, 62, 58) if (x * 3 + y) % 7 else (112, 70, 48))
    for k in range(-5, 6):  # a chain across it, and a lock
        p.put(int(mid) + k, foot - 18 + abs(k) // 3, (128, 124, 122) if k % 2 else (58, 56, 60))
    for j in range(5):
        for i in range(5):
            p.put(int(mid) - 2 + i, foot - 17 + j, (92, 76, 52) if (i, j) != (2, 2) else (20, 16, 16))
    # a skull over the door, a cross on top
    for j, row in enumerate((".www.", "wwwww", "wkwkw", "wwwww", ".wkw.", ".w.w.")):
        for i, ch in enumerate(row):
            if ch != ".":
                p.put(int(mid) - 2 + i, foot - 55 + j, ST[5] if ch == "w" else ST[0])
    for k in range(13):
        for i in range(3):
            p.put(int(mid) - 1 + i, foot - 80 + k, ST[5 if i == 0 else 4 if i == 1 else 2])
    for i in range(-4, 5):
        for k in range(3):
            p.put(int(mid) + i, foot - 77 + k, ST[5 if k == 0 else 4 if k == 1 else 2])
    p.moss(rng, 0.35, 7)
    p.tufts(rng, foot + 3, 0.35)
    return p.image()


# name -> [picture, what it blocks: half width and depth in px (0: walked over), what F says of it]
def things():
    out = {
        "ruin_wall_1": (wall(32, 21, 25, 1), 16, 9), "ruin_wall_2": (wall(32, 15, 24, 2), 16, 9), "ruin_wall_3": (wall(32, 8, 17, 3), 16, 9),
        "ruin_end": (wall(32, 20, 24, 4, 1), 15, 9),
        "ruin_side_1": (wall(12, 20, 24, 5), 6, 14), "ruin_side_2": (wall(12, 15, 20, 6), 6, 14), "ruin_side_3": (wall(12, 7, 11, 7), 6, 14),
        "ruin_pillar": (pillar(34, 8), 8, 9), "ruin_pillar_broken": (pillar(20, 9, False), 8, 9),
        "ruin_tomb": (tomb(10), 19, 13), "ruin_tomb_open": (tomb(11, True), 19, 13),
        "ruin_ledger_1": (ledger(12), 0, 0), "ruin_ledger_2": (ledger(13), 0, 0), "ruin_pit": (pit(14), 0, 0),
        "ruin_mourner": (mourner(), 11, 9), "ruin_crypt": (crypt(), 62, 58),
    }
    for i, (kind, lean) in enumerate((("round", 0), ("round", -3), ("point", 0), ("point", 3), ("square", 0), ("square", 2), ("cross", 0), ("cross", -3), ("wheel", 0), ("broken", 0))):
        out["ruin_grave_%d" % (i + 1)] = (headstone(kind, 40 + i, lean), 6, 5)
    return out


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    data = {}
    for n, (im, half, deep) in things().items():
        box = im.getbbox()
        im = im.crop(box)
        im.save(OUT / f"{n}.png")
        data[n] = {"size": [im.width, im.height], "half": half, "deep": deep}
    json.dump(data, open(ROOT / "data/world/graveyard_props.json", "w"), indent=1)
    sheet = Image.new("RGBA", (480, 250), (52, 84, 56, 255))
    x = y = 4
    row = 0
    for n in sorted(data, key=lambda k: -data[k]["size"][1]):
        im = Image.open(OUT / f"{n}.png")
        if x + im.width > 476:
            x, y, row = 4, y + row + 4, 0
        sheet.alpha_composite(im, (x, y))
        x += im.width + 5
        row = max(row, im.height)
    sheet.resize((1440, 750), 0).save("/tmp/a.png")


if __name__ == "__main__":
    main()
