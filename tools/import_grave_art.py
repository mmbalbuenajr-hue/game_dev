"""Cuts the PixelLab gravestones and treasure pieces out of their capture sheet (see
assets/art/environment/treasure/SOURCE.md): 32 px cells under an 18 px label header, flat #1f252c
background, keyed out and trimmed. Run: python3 tools/import_grave_art.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

ENV = Path(__file__).resolve().parent.parent / "assets/art/environment"
NAMES = ["graves/grave_0", "graves/grave_1", "graves/grave_2", "graves/grave_3", "treasure/chest",
         "treasure/chest_open", "treasure/x_mark", "treasure/x_dug", "treasure/hole"]

sheet = np.array(Image.open(ENV / "treasure/source/graves_treasure_sheet.png").convert("RGBA"))[-32:]
for i, name in enumerate(NAMES):
    cell = sheet[:, i * 32:(i + 1) * 32].copy()
    cell[np.abs(cell[..., :3].astype(int) - [31, 37, 44]).sum(-1) == 0] = 0
    ys, xs = np.nonzero(cell[..., 3])
    cell = cell[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    Image.fromarray(cell, "RGBA").save(ENV / f"{name}.png")
    print(name, cell.shape[1], "x", cell.shape[0])
