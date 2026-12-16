"""Cut PixelLab monster captures into per-animation strips the build turns into SpriteFrames.

Each monster's source/<id>_sheet.png is a `pixelart_workbench join ... --as rows` preview
(an 18 px label header, then one animation-direction per row on the flat #1f252c background).
ROWS names those rows; empty cells at a row's end are dropped. Output:
assets/art/monsters/<id>/<anim>_<dir>.png, frames side by side, plus frames.json (cell size,
frame counts, and `base`: the lowest opaque row of the first walk frame, the monster's feet).
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
BG = np.array([31, 37, 44])
HEADER = 18

MONSTERS = {
    "slime": {"cell": 48, "rows": [("walk", "south"), ("attack", "south"), ("death", "south")]},
    "wolf": {"cell": 64, "rows": [(a, d) for a in ("walk", "attack", "death") for d in ("south", "east", "north")]},
    "rootling": {"cell": 48, "rows": [(a, d) for a in ("walk", "attack", "death") for d in ("south", "east", "north")]},
}


def cut(monster: str, spec: dict) -> None:
    folder = ROOT / "assets/art/monsters" / monster
    src = folder / "source" / f"{monster}_sheet.png"
    if not src.exists():
        print("missing", src)
        return
    img = np.array(Image.open(src).convert("RGBA")).astype(np.uint8)[HEADER:]
    rgb = img[..., :3].astype(int)
    img[..., 3] = np.where(np.abs(rgb - BG).sum(-1) > 0, 255, 0)
    c = spec["cell"]
    info = {"cell": c, "anims": {}}
    for r, (anim, d) in enumerate(spec["rows"]):
        frames = []
        for col in range(img.shape[1] // c):
            cell = img[r * c:(r + 1) * c, col * c:(col + 1) * c]
            if cell[..., 3].any():
                frames.append(cell)
        strip = np.concatenate(frames, axis=1)
        Image.fromarray(strip, "RGBA").save(folder / f"{anim}_{d}.png")
        info["anims"][f"{anim}_{d}"] = len(frames)
    first = np.array(Image.open(folder / f"walk_{spec['rows'][0][1]}.png"))[:, :c, 3]
    info["base"] = int(np.nonzero(first.any(1))[0].max()) + 1
    (folder / "frames.json").write_text(json.dumps(info, indent=1) + "\n")
    print(monster, info)


if __name__ == "__main__":
    for m, s in MONSTERS.items():
        cut(m, s)
