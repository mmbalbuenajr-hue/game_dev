"""Cuts the PixelLab pond plants out of their capture sheets into assets/art/environment/pond/.

source/pond_sheet_0_15.png and source/pond_sheet_16_39.png are `pixelart_workbench join <frame urls>
--as sheet --columns 8` previews of the review object f39bf478-218a-4a73-86de-a7f6ff89b7b6 (32 px
cells, an 18 px label header, flat #1f252c background). PICKS maps a candidate index to its name;
each is keyed out and trimmed to its pixels (tools/make_forest_catalog.py adds the sway padding).
Run: python3 tools/import_pond_art.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/art/environment/pond"
BG = np.array([31, 37, 44])
HEADER, CELL, COLS = 18, 32, 8

PICKS = {
    0: "reeds_1", 1: "reeds_2", 2: "reeds_3", 3: "reeds_4",
    6: "cattails_1", 8: "cattails_2", 9: "cattails_3", 10: "cattails_4",
    12: "lily_pad_1", 13: "lily_pad_2", 14: "lily_pad_3", 15: "lily_pad_4", 16: "lily_pad_5",
    18: "lily_flower_1", 20: "lily_flower_2",
    22: "marshwort_1", 24: "marshwort_2", 26: "marshwort_3",
    32: "pond_stone_1", 34: "pond_stone_2",
    35: "sedge_1", 37: "sedge_2",
}


def sheet(index: int) -> tuple[np.ndarray, int]:
    name, first = ("pond_sheet_0_15.png", 0) if index < 16 else ("pond_sheet_16_39.png", 16)
    img = np.array(Image.open(OUT / "source" / name).convert("RGBA"))[HEADER:]
    return img, index - first


def main() -> None:
    for index, name in PICKS.items():
        img, i = sheet(index)
        r, c = divmod(i, COLS)
        cell = img[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL].copy()
        bg = np.abs(cell[..., :3].astype(int) - BG).sum(-1) == 0
        cell[bg] = 0
        ys, xs = np.nonzero(cell[..., 3])
        cell = cell[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        Image.fromarray(cell, "RGBA").save(OUT / f"{name}.png")
        print(name, cell.shape[1], "x", cell.shape[0])


if __name__ == "__main__":
    main()
