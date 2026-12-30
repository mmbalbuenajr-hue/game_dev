#!/usr/bin/env python3
"""The small pictures of the spells' particles (game/combat/bits.gd): drawn here pixel by pixel, white to grey, colored in the game by the element.
python3 tools/make_bits_art.py -> assets/art/fx/bits/bits.png (192 x 128). Rows: discs (y 0), puffs 16x16 (y 8), flakes, twinkles, bubbles 8x8 (y 24),
leaves 8x8 (y 32), bones and stones 8x8 (y 40), skulls 16x16 (y 48), blood splats 24x16, five frames (y 64 to 127), sprouts 12x16, six frames (x 120)."""
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parent.parent / "assets/art/fx/bits/bits.png"
sheet = np.zeros((128, 192, 4), np.uint8)
rng = np.random.default_rng(7)


def put(x: int, y: int, grey: np.ndarray, alpha: np.ndarray) -> None:
    h, w = grey.shape
    sheet[y:y + h, x:x + w, :3] = np.clip(grey, 0, 255)[..., None]
    sheet[y:y + h, x:x + w, 3] = np.clip(alpha, 0, 255)


def drawn(x: int, y: int, rows: str) -> None:
    """# white, + light grey, - grey, : dark, . nothing"""
    tone = {"#": 255, "+": 205, "-": 150, ":": 85}
    for j, line in enumerate(rows.split()):
        for i, c in enumerate(line):
            if c in tone:
                sheet[y + j, x + i] = [tone[c]] * 3 + [255]


# discs 1..8 px wide, cell 8 (the first: all white, for lines and dots)
for i in range(8):
    n = i + 1
    yy, xx = np.mgrid[0:8, 0:8] - (n - 1) / 2
    put(8 * i, 0, np.full((8, 8), 255.0), ((xx * xx + yy * yy) <= (n / 2) ** 2 + 0.15) * 255.0)
sheet[0:8, 184:192] = 255
# puffs: lumps of soft discs in four steps of alpha
for i in range(12):
    yy, xx = np.mgrid[0:16, 0:16] - 7.5
    a = np.zeros((16, 16))
    for _ in range(5):
        cx, cy, r = rng.uniform(-2.6, 2.6), rng.uniform(-2.2, 2.2), rng.uniform(3.0, 5.0)
        a = np.maximum(a, np.clip(1 - np.hypot(xx - cx, yy - cy) / r, 0, 1))
    a = np.round(np.clip(a * 1.35, 0, 1) * 4) / 4
    put(16 * i, 8, 200 + 55 * np.clip((1.5 - yy) / 6, 0, 1), a * 255)
# flakes, twinkles, bubbles
for i, rows in enumerate(["..#.. .#.#. #.#.# .#.#. ..#..", "...#... .#.#.#. ..###.. ##+#+## ..###.. .#.#.#. ...#...", "...#... #.+#+.# .#.#.#. ..#.#.. .#.#.#. #.+#+.# ...#...",
                          ".#. ### .#.", "..#.. ..+.. #+#+# ..+.. ..#..", "...#... ...+... ...+... #++#++# ...+... ...+... ...#...",
                          ".#. #.+ .+.", ".##. #..+ #..+ .++.", "..##.. .#..+. #.#..+ #....+ .+..+. ..++..", ".#..#. ...... #....# ...... .#..#.", "#..#..# ....... ....... #.....# ....... ....... #..#..#"]):
    drawn(8 * i, 24, rows)
# leaves: turning over in four frames, two kinds; then a petal
for i, rows in enumerate(["......#. ...###+. ..###+-. .###+-.. .#+--... :-......", "........ ..####.. .##++--. :-----.. ........", "........ ........ .####-:. ........", "........ :+--.... .-###+.. ..-###+. ....-##.",
                          "...#.... ..##+... ..##+-.. ..#+--.. ...--... ...:....", "..#..... ..##.... ...#+... ...+-... ....:...", "........ ........ ..##+-.. ...::...", "....#... ...##... ..#+.... ..-+.... ..:.....",
                          ".##. ###+ .+-.", ".... #### ..--"]):
    drawn(8 * i, 32, rows)
# bones in four turns, a rib, a tooth, a bead of the spine; stones
for i, rows in enumerate([".##..... .##+.... ..##+... ...##+.. ....##+. ....+##. .....#+.", "........ #......# ##++++## #+----+# ........", ".....#+. ....+##. ....##+. ...##+.. ..##+... .##+.... .##.....", "..#.#... ..###... ...+-... ...+-... ...+-... ..###... ..#.-...",
                          ".####... ##..#+.. #.....+. ......+. .....+-. ....--..", ".##. .#+. .#+. .+-. ..-.", ".#+. ##+- .+-. #..-", "..###.. .####+- ##+++-- .+----: ..-::..", ".##+. ##+-- .--:.", ".#+ +-:", "..##+.. .##++-. ##++--: .+----: ...::..", ".##+ #+-: .-:."]):
    drawn(8 * i, 40, rows)
# skulls: mouth shut, a little open, wide open; and one half gone
top = "...######... ..########+. .#########+- .#########+- .#::##::#+-- .#:::#:::+-- .#::##::#+-- .##+#:#+#+-. ..##+++++--. "
for i, rows in enumerate([top + "...#:#:+-... ...+:+:--...", top + "...#:#:+-... ............ ...+:+:--...", top + "...#:#:+-... ............ ............ ...+:+:-:... ....----....", "............ ..#.#.#..+.. .#.#...#..+. ..#..#...+.- .#::.#::.+.. ..:::.:::..- .#::.#::.+.. ...#.:.#.+.. ..#..+..+... ...#.:.+...."]):
    drawn(16 * i + 2, 49, rows)
# blood: a drop bursts, arms run out, small drops beyond, then it settles
for kind in range(4):
    arms = [(rng.uniform(0, 2 * np.pi), rng.uniform(4.5, 10.0), rng.uniform(0.7, 1.5)) for _ in range(7)]
    yy, xx = np.mgrid[0:16, 0:24].astype(float)
    xx, yy = xx - 11.5, (yy - 8.0) / 0.62
    for f, k in enumerate((0.25, 0.6, 0.95, 1.0, 1.0)):
        v = np.exp(-(xx ** 2 + yy ** 2) / (2 * (1.2 + 2.5 * min(k * 1.3, 1)) ** 2)) * 1.25
        for ang, far, thick in arms:
            for q in np.linspace(0.2, 1, 7):
                c = far * k * q
                t = thick * (0.75 if q < 0.99 else 1.25) * (1 if f < 3 else 0.9)
                v += 0.62 * np.exp(-((xx - np.cos(ang) * c) ** 2 + (yy - np.sin(ang) * c) ** 2) / (2 * t * t))
        on = v > 0.58
        lit = np.where(v > 1.5, 160, np.where(v > 0.95, 215, 150)).astype(float)
        lit[(v > 0.85) & (yy < -1.0) & (np.roll(v, 1, 0) < 0.85) & (f < 4)] = 255  # wet along its upper edge
        put(24 * f, 64 + 16 * kind, lit, on * 255.0)
# sprouts: six frames up out of the ground (base at x 6, y 15): a fern, a flower, a curling shoot, grass
def sprout(kind: int, f: int) -> None:
    k = (f + 1) / 6
    g, a = np.zeros((16, 12)), np.zeros((16, 12))
    def dot(x, y, tone):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < 12 and 0 <= y < 16:
            g[y, x], a[y, x] = tone, 255
    if kind == 0:
        for side in (-1, 0, 1):
            n = int((11 if side == 0 else 8) * k)
            for i in range(n):
                x, y = 6 + side * (i * 0.55 + i * i * 0.02), 15 - i * (1 if side == 0 else 0.8)
                if i > 2 and i % 2 == 0:
                    dot(x - 1, y - 0.6, 215), dot(x + 1, y - 0.6, 180)
                dot(x, y, 150)
    elif kind == 1:
        n = int(10 * k)
        for i in range(n):
            dot(6 + np.sin(i * 0.35) * 1.2, 15 - i, 120)
        if n > 4:
            dot(4.5, 12, 160), dot(3.6, 11, 190), dot(7.6, 11, 160), dot(8.5, 10, 190)
        if f > 3:
            x, y = 6 + np.sin((n - 1) * 0.35) * 1.2, 15 - n
            for dx, dy in ((0, -1), (-1, 0), (1, 0), (0, 1)):
                dot(x + dx, y + dy, 255)
            dot(x, y, 200)
    elif kind == 2:
        for i in range(int(22 * k)):
            if i < 11:
                x, y = 5 + np.sin(i * 0.3) * 1.5, 15 - i
            else:
                q = (i - 11) * 0.55
                x, y = 7.2 + np.cos(np.pi - q) * (2.6 - q * 0.28), 5 - np.sin(q) * (2.6 - q * 0.28)
            dot(x, y, 170 if i % 3 else 225)
            if i in (4, 8):
                dot(x - 1.4, y - 1, 215), dot(x - 2.2, y - 1.6, 240)
    else:
        for b, (lean, tall) in enumerate(((-0.5, 7), (-0.2, 10), (0.15, 12), (0.4, 9), (0.65, 6))):
            for i in range(int(tall * k)):
                dot(6 + (b - 2) * 0.9 + lean * i * i * 0.07, 15 - i, 120 + 12 * i)
    put(120 + 12 * f, 64 + 16 * kind, g, a)


for kind in range(4):
    for f in range(6):
        sprout(kind, f)
Image.fromarray(sheet).save(OUT)
print("made", OUT)
