#!/usr/bin/env python3
"""The table at which hunters play Crown & Conquest in the open (DuelStage): a broad oak board on trestles, the field of
hexagons let into it between two inlaid lines, iron on its corners. A picture of its own (assets/art/conquest/duel_table.png; duel_table_two.png:
for one against one, each end in its side's colour, blue on the left), so
it never moves when the furniture's sheet is packed anew. The field is FIELD; ConquestTableView puts the figures on it.
Run: python3 tools/make_duel_table.py"""
import random
from pathlib import Path

from PIL import Image

OUT = Path(__file__).resolve().parent.parent / "assets/art/conquest"
W, H = 86, 58
FIELD = (7, 6, 72, 37)  # x, y, w, h
ROWS = COLS = 8
hx = lambda s: (*(int(s[i:i + 2], 16) for i in (0, 2, 4)), 255)
INK, DARK, OAK, OAK_L, OAK_H = hx("1c110c"), hx("3a2417"), hx("6b4527"), hx("8a5c34"), hx("ab7a48")
GOLD, GOLD_D, IRON, IRON_L = hx("d9ae52"), hx("8a6428"), hx("4a4f58"), hx("8b94a0")
WOODS = [hx("d8b07a"), hx("c79c66"), hx("cfa670")]  # maple, light enough for figures and lines to stand out
LINE = hx("6a4426")
SIDES = [hx("5f86b4"), hx("b85a4a")]
HOME = 3  # rows in which each sets up


def mix(a, b, k):
    return (*(round(p + (q - p) * k) for p, q in zip(a[:3], b[:3])), 255)


def table(two: bool) -> Image.Image:
    rng = random.Random(7)
    im = Image.new("RGBA", (W, H))
    p = im.putpixel
    box = lambda x, y, w, h, c: [p((x + i, y + j), c) for j in range(h) for i in range(w)]
    # trestles
    top = 48  # height of the top as it is seen
    for x in (11, W - 18):
        box(x, top + 3, 7, 7, INK)
        box(x + 1, top + 3, 5, 6, OAK)
        box(x + 1, top + 3, 1, 6, OAK_L)
    box(18, top + 4, W - 36, 3, INK)
    box(18, top + 5, W - 36, 1, OAK)
    # the top and its front edge
    box(1, 0, W - 2, top + 5, INK), box(0, 1, W, top + 3, INK)
    box(1, 1, W - 2, top - 1, OAK)
    for y in range(1, top):
        for x in range(1, W - 1):
            if rng.random() < 0.05:
                for i in range(rng.randint(3, 8)):
                    if x + i < W - 1:
                        p((x + i, y), OAK_L if rng.random() < 0.8 else DARK)
    box(1, 1, W - 2, 1, OAK_H)
    box(1, top, W - 2, 4, OAK_L), box(1, top, W - 2, 1, OAK_H), box(1, top + 3, W - 2, 1, DARK)
    fx, fy, fw, fh = FIELD
    box(fx - 2, fy - 2, fw + 4, fh + 4, DARK)
    box(fx - 1, fy - 1, fw + 2, fh + 2, GOLD)
    box(fx - 1, fy + fh, fw + 2, 1, GOLD_D)
    # the hexagons: each point belongs to the nearest middle (rows run from left to right: the two sit left and right)
    sx, sy = fw / ROWS, fh / (COLS + 0.5)
    mids = [((r + 0.5) * sx, (c + 0.5 + 0.5 * (r % 2)) * sy, r, c) for r in range(ROWS) for c in range(-1, COLS + 1)]
    owner = {(x, y): min(range(len(mids)), key=lambda k: ((x + 0.5 - mids[k][0]) / sx * 0.95) ** 2 + ((y + 0.5 - mids[k][1]) / sy) ** 2)
             for y in range(fh) for x in range(fw)}
    for (x, y), q in owner.items():
        r, c = mids[q][2:]
        col = WOODS[(c + (r // 2) + 2 * (r % 2)) % 3]
        if two and (r < HOME or r >= ROWS - HOME):
            col = mix(col, SIDES[r >= HOME], 0.62)
        if owner.get((x, y + 1), q) != q or owner.get((x + 1, y), q) != q:
            col = mix(col, LINE, 0.75)
        p((fx + x, fy + y), col)
    for x, y in ((1, 1), (W - 5, 1), (1, top - 3), (W - 5, top - 3)):  # iron corners
        box(x, y, 4, 3, IRON), p((x + 1, y + 1), IRON_L)
    return im


def main() -> None:
    table(False).save(OUT / "duel_table.png")
    table(True).save(OUT / "duel_table_two.png")


if __name__ == "__main__":
    main()
