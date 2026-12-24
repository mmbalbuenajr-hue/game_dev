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
    "boar": {"cell": 68, "rows": [(a, d) for a in ("walk", "attack") for d in ("south", "east", "north")] + [("death", "east")]},
    "spider": {"cell": 56, "rows": [(a, d) for a in ("walk", "attack") for d in ("south", "east", "north")] + [("death", "south")]},
    "goblin": {"cell": 56, "rows": [(a, d) for a in ("walk", "attack") for d in ("south", "east", "north")] + [("death", "south")]},
}


def top(cell: np.ndarray) -> int:
    return int(np.nonzero(cell[..., 3].any(1))[0].min())


def mend(monster: str, anim: str, frames: list) -> list:
    """Two attacks seen from behind turned to face us half-way: put them right with their own frames."""
    if anim != "attack_north":
        return frames
    if monster == "boar":  # the lunge: the back view, moved up and down again
        for i, up in ((3, 2), (4, 6), (5, 3)):
            frames[i] = np.roll(frames[2 if i == 3 else 0], -up, axis=0)
    if monster == "goblin":  # the back of the hood over the face
        first = frames[0]
        t = top(first)
        head = first[t:t + 17].copy()  # hood and ears
        for i in range(1, 7):
            f = frames[i]
            body = f[:, 14:38, 3] > 0  # (the raised club stands right of the head)
            brown = body & (f[:, 14:38, 0] > f[:, 14:38, 2] + 20)
            row = int(np.nonzero(brown.sum(1) >= 5)[0].min()) - 1
            for y in range(17):
                for x in range(10, 44):
                    if head[y, x, 3] and row + y < f.shape[0]:
                        f[row + y, x] = head[y, x]
    return frames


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
        frames = mend(monster, f"{anim}_{d}", frames)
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
    import make_monster_variants  # the seasonal kinds are painted from these
    make_monster_variants.main()
