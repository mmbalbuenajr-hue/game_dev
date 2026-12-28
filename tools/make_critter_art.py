"""The wild animals and the farm's small ones (docs/critters.md), from two OpenArt sheets (assets/art/critters/source, SOURCE.md): cut out, made as small as they
are beside the knight, and lined up on their feet. Writes assets/art/critters/<id>/<clip>.png and frames.json (as tools/import_critters.py does for the rest); then run
tools/critter_builder.gd. python3 tools/make_critter_art.py"""
import json, os
import numpy as np
from PIL import Image
import make_farm_art as farm
from make_farm_art import small

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(HERE, "assets/art/critters")
# id: (sheet, scale, {clip: (row, [columns in order], on the ground?)}, dark, dull)
ANIMALS = {
    "rabbit": ("wild_animals", 0.096, {"idle": (1, [0, 0, 1, 1, 4, 1, 0, 2, 2, 3, 3, 2], True), "move": (0, [0, 1, 2, 3, 4, 5], False)}, 1.12, 0.95),
    "squirrel": ("wild_animals", 0.080, {"idle": (3, [0, 4, 1, 1, 0, 2, 3, 2, 3, 5], True), "move": (2, [0, 1, 2, 3, 4, 5], False)}, 1.05, 0.85),
    "crow": ("wild_animals", 0.092, {"idle": (4, [0, 0, 4, 1, 2, 3, 2, 3, 1, 4], True), "move": (4, [0, 5, 0, 5], True), "flee": (5, [0, 1, 2, 3, 5, 4], None)}, 0.95, 0.9),
    "barn_owl": ("wild_animals", 0.092, {"idle": (6, [0, 0, 1, 1, 0, 3, 3, 5, 5], True), "sleep": (6, [2], True), "move": (7, [0, 1, 2, 3, 5, 4], None)}, 0.90, 0.82),
    "sparrow": ("small_animals", 0.066, {"idle": (0, [0, 1, 0, 5], True), "peck": (0, [0, 2, 3, 2, 3, 2], True), "move": (0, [0, 4], True), "flee": (1, [0, 1, 3, 5], None)}, 1.0, 0.85),
    "field_mouse": ("small_animals", 0.058, {"idle": (2, [4, 4, 5, 5, 5], True), "move": (2, [0, 1, 2, 3], True)}, 1.0, 0.85),
    "snail": ("small_animals", 0.048, {"idle": (3, [0], True), "move": (3, [0, 1, 2, 3, 4], True), "hide": (3, [5], True)}, 1.05, 0.9),
    "grasshopper": ("small_animals", 0.060, {"idle": (4, [0], True), "move": (4, [2, 3, 3, 4], None)}, 1.1, 0.9),
    "butterfly": ("small_animals", 0.043, {"idle": (5, [0, 1, 2, 3], None), "move": (5, [0, 1, 2, 3], None)}, 1.0, 0.85),
    "white_butterfly": ("small_animals", 0.043, {"idle": (5, [4, 5], None), "move": (5, [4, 5], None)}, 0.92, 0.85),
    "bee": ("small_animals", 0.045, {"idle": (6, [2], None), "move": (6, [0, 1], None)}, 1.15, 1.0),
    "ladybird": ("small_animals", 0.043, {"idle": (6, [3], True), "move": (6, [3, 4], True), "flee": (6, [5], None)}, 1.0, 0.9),
    "earthworm": ("small_animals", 0.044, {"idle": (7, [0, 1, 2, 1], True), "move": (7, [0, 1, 2, 1], True)}, 0.95, 0.85),
}


def cells(name):
    """The sheet's 8 x 6 pictures with where they stood: rows of (picture, x, y)."""
    farm.SRC = os.path.join(ART, "source")
    if name == "small_animals":  # (it came with an alpha)
        a = np.asarray(Image.open(os.path.join(farm.SRC, name + ".png")).convert("RGBA")).astype(float) / 255.0
        a[..., 3] = (a[..., 3] > 0.9).astype(float)
    else:
        a = farm.sheet(name)
    H, W = a.shape[:2]
    out = []
    for r in range(8):
        row = []
        for c in range(6):
            y0, x0 = r * H // 8, c * W // 6
            # a leg or a wing may reach over the line: take the cell a little wider and keep only what is mostly inside it
            row.append((a[y0:y0 + H // 8, x0:x0 + W // 6], x0, y0))
        out.append(row)
    return a, out


def clear(im, k=1.34):
    """Light and dark drawn apart, so that it stands out from the ground."""
    a = np.asarray(im).astype(float)
    on = a[..., 3] > 0
    if not on.any():
        return im
    rgb = a[..., :3]
    mid = rgb[on].mean()
    rgb[on] = np.clip((rgb[on] - mid) * k + mid * 1.10, 8, 250)
    return Image.fromarray(a.astype("uint8"))


def pieces(a):
    """Every separate animal of the sheet: (picture, middle x, middle y, top, bottom)."""
    from scipy import ndimage
    on = a[..., 3] > 0.5
    near = ndimage.binary_dilation(on, iterations=5)
    lab, n = ndimage.label(near)
    out = []
    for i, box in enumerate(ndimage.find_objects(lab), 1):
        mine = (lab[box] == i) & on[box]
        if mine.sum() < 700:
            continue
        p = a[box].copy()
        p[..., 3] = mine
        ys, xs = np.nonzero(mine)
        out.append((p, box[1].start + xs.mean(), box[0].start + ys.mean(), box[0].start + ys.min(), box[0].start + ys.max(), box[1].start))
    return out


def main():
    sheets = {}
    for name in ("wild_animals", "small_animals"):
        a, _ = cells(name)
        H, W = a.shape[:2]
        grid = {}
        for p in pieces(a):
            key = (int(p[2] * 8 // H), int(p[1] * 6 // W))
            if key in grid:
                print("two in", name, key)
            grid[key] = p
        missing = [(r, c) for r in range(8) for c in range(6) if (r, c) not in grid]
        if missing:
            print(name, "missing", missing)
        sheets[name] = grid
    for id_, (name, k, clips, dark, dull) in ANIMALS.items():
        grid = sheets[name]
        cut, reach, high, deep = {}, 0, 0, 0
        for clip, (row, cols, ground) in clips.items():
            all_ = [grid[(row, c)] for c in cols]
            floor = max(p[4] for p in all_)
            mid = np.mean([p[2] for p in all_])
            frames = []
            for p in all_:
                im = clear(small(p[0], k, edge=0.72, dark=dark, dull=dull, trim=False))
                foot = {True: p[4], False: floor, None: mid}[ground]
                x = int(round((p[1] - p[5]) * k))            # the middle of its weight
                y = int(round((foot - (p[4] - p[0].shape[0] + 1)) * k)) if ground is not True else int(np.nonzero(np.asarray(im)[..., 3].any(1))[0].max()) + 1
                if ground is None:
                    y = int(round((p[2] - (p[4] - np.nonzero(p[0][..., 3].any(1))[0].max())) * k))
                frames.append((im, x, y))
                reach = max(reach, x, im.width - x)
                high, deep = max(high, y), max(deep, im.height - y)
            cut[clip] = frames
        w, h = reach * 2 + 2, high + deep + 2
        info = {"cell": [w, h], "anims": {}, "base": high + 1}
        folder = os.path.join(ART, id_)
        os.makedirs(folder, exist_ok=True)
        for clip, frames in cut.items():
            strip = Image.new("RGBA", (w * len(frames), h))
            for i, (im, x, y) in enumerate(frames):
                strip.paste(im, (i * w + w // 2 - x, high + 1 - y))
            strip.save(os.path.join(folder, clip + ".png"))
            info["anims"][clip] = len(frames)
        json.dump(info, open(os.path.join(folder, "frames.json"), "w"), indent=1)
        print(id_, info)


if __name__ == "__main__":
    main()
