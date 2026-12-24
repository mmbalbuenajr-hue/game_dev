"""Paints the seasonal monsters from the base ones' strips (run by tools/import_monsters.py).

frost_slime, winterfang, autumn_rootling, venomweaver, mossback, frostbound_goblin: the same drawing and
frames in the season's colours, with what grows on them (rime, icicles, moss, leaves, venom marks) placed
from each frame's own back, so it moves with the body. Output like the importer's: strips + frames.json.
"""
import colorsys
import json
import shutil
from pathlib import Path

import numpy as np
from PIL import Image

ART = Path(__file__).resolve().parent.parent / "assets/art/monsters"


def hexes(*cs: str) -> np.ndarray:
    return np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in cs], float)


ICE = hexes("0d1830", "1d3560", "3566a0", "5fa0d0", "9bd4ee", "d8f4ff", "ffffff")
FUR = hexes("10151f", "26303f", "46566a", "7489a0", "a9bccd", "dbe7ef", "ffffff")
EMBER = hexes("1c0d08", "3e1a0e", "74301a", "ac4a1c", "d9782a", "f0ac45", "fbdc88")
BARK = hexes("140e0a", "2c1d14", "4a3020", "6c472c", "8f6540", "b58a5a", "d8b684")
VENOM = hexes("0c0a12", "1c1530", "34245a", "553a8c", "7c5cb8", "a88ada", "d8c6f4")
ACID = hexes("132008", "2c4a0c", "52801a", "86b82a", "bce04a", "e8f88a", "ffffd0")
MOSS = hexes("10180c", "1f2f14", "35501f", "52762c", "76a03e", "a0c45c", "cfe28e")
HIDE = hexes("120f0a", "272016", "423724", "615237", "82704e", "a6946c", "ccbd96")
SKIN = hexes("0a1420", "18304a", "2c5676", "4880a0", "74aac4", "a8d2e0", "dcf2f8")


def shade(rgb: np.ndarray) -> np.ndarray:
    return (rgb @ np.array([0.3, 0.55, 0.15])) / 255.0


def ramp(colors: np.ndarray, t: np.ndarray) -> np.ndarray:
    t = np.clip(t, 0, 1) * (len(colors) - 1)
    return colors[np.rint(t).astype(int)]


def hue(rgb: np.ndarray) -> tuple:
    h = np.zeros(rgb.shape[:2]); s = np.zeros(rgb.shape[:2])
    for y, x in zip(*np.nonzero(rgb.sum(-1) > 0)):
        h[y, x], s[y, x], _ = colorsys.rgb_to_hsv(*(rgb[y, x] / 255.0))
    return h * 360, s


def noise(x: int, y: int, k: int = 0) -> float:
    n = (x * 374761393 + y * 668265263 + k * 982451653) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 1023) / 1023.0


def crust(px: np.ndarray, colors: np.ndarray, deep: int, density: float, ragged: int = 2, dots=None) -> None:
    """A layer on the upper edge of the body (snow, moss): `deep` px down from each column's top."""
    a = px[..., 3] > 0
    if not a.any():
        return
    ys, xs = np.nonzero(a)
    x0, y0 = int(np.median(xs)), int(ys.min())
    low = y0 + (ys.max() - y0) * 0.62
    for x in range(px.shape[1]):
        col = np.nonzero(a[:, x])[0]
        if len(col) < 5 or col[0] > low:
            continue
        run = 1
        while run < len(col) and col[run] == col[run - 1] + 1:
            run += 1
        if run < 5:
            continue
        depth = deep - int(noise(x - x0, 0) * (ragged + 1))
        for i in range(1, min(depth + 1, run - 2)):
            y = col[0] + i
            if noise(x - x0, i, 3) > density:
                continue
            t = 0.95 - 0.5 * (i / max(1, deep)) + (noise(x - x0, i, 7) - 0.5) * 0.15
            px[y, x, :3] = ramp(colors, np.array(t))
            if dots is not None and noise(x - x0, i, 11) > 0.93:
                px[y, x, :3] = dots[int(noise(x - x0, i, 13) * len(dots)) % len(dots)]


def icicles(px: np.ndarray, every: int = 4) -> None:
    a = px[..., 3] > 0
    if not a.any():
        return
    x0 = int(np.median(np.nonzero(a)[1])); ymax = np.nonzero(a)[0].max()
    for x in range(px.shape[1]):
        if (x - x0) % every or not a[:, x].any():
            continue
        col = np.nonzero(a[:, x])[0]
        y = col[-1]
        if y > ymax - 6:
            continue
        for i in range(1, 2 + int(noise(x - x0, 5) * 3)):
            if y + i < px.shape[0]:
                px[y + i, x] = [*ICE[5 if i == 1 else 4], 255]


def recolor(px: np.ndarray, kind: str) -> np.ndarray:
    out = px.copy().astype(float)
    rgb = px[..., :3].astype(float)
    a = px[..., 3] > 0
    v = shade(rgb)
    h, s = hue(rgb)
    solid = a & (v > 0.07)  # outlines keep their dark
    if kind == "frost_slime":
        out[solid, :3] = ramp(ICE, v * 1.25 + 0.12)[solid]
        crust(out, FUR, 3, 0.9)
    elif kind == "winterfang":
        eyes = a & (s > 0.6) & (v > 0.35)
        out[solid, :3] = ramp(FUR, v * 1.45 + 0.1)[solid]
        out[eyes, :3] = ICE[4]
        crust(out, ICE, 4, 0.7)
    elif kind == "autumn_rootling":
        leaf = solid & (h > 55) & (h < 170) & (s > 0.18)
        out[solid, :3] = ramp(BARK, v * 1.5 + 0.1)[solid]
        out[leaf, :3] = ramp(EMBER, v * 1.6 + 0.25)[leaf]
        crust(out, EMBER, 5, 0.75, 3, hexes("fbdc88", "b0301c", "f0ac45"))
    elif kind == "venomweaver":
        out[solid, :3] = ramp(VENOM, v * 1.55 + 0.1)[solid]
        glow = solid & (((s > 0.7) & (v > 0.3)) | (v > 0.48))
        out[glow, :3] = ramp(ACID, v * 1.1 + 0.15)[glow]
    elif kind == "mossback":
        tusk = a & (v > 0.6)
        out[solid & ~tusk, :3] = ramp(HIDE, v * 1.35 + 0.08)[solid & ~tusk]
        crust(out, MOSS, 9, 0.92, 4, hexes("f4e6f0", "e88cb0", "f6e07a", "ffffff"))
    elif kind == "frostbound_goblin":
        skin = solid & (h > 55) & (h < 170) & (s > 0.2)
        cloth = solid & ~skin
        out[skin, :3] = ramp(SKIN, v * 1.5 + 0.12)[skin]
        out[cloth, :3] = ramp(FUR, v * 1.3 + 0.12)[cloth]
        crust(out, ICE, 4, 0.9)
    if kind in ("frost_slime", "winterfang", "frostbound_goblin"):
        icicles(out, 5)
    return np.clip(out, 0, 255).astype(np.uint8)


VARIANTS = {"frost_slime": "slime", "winterfang": "wolf", "autumn_rootling": "rootling",
            "venomweaver": "spider", "mossback": "boar", "frostbound_goblin": "goblin"}


def main() -> None:
    for kind, base in VARIANTS.items():
        info = json.loads((ART / base / "frames.json").read_text())
        (ART / kind).mkdir(exist_ok=True)
        shutil.copy(ART / base / "frames.json", ART / kind / "frames.json")
        c = info["cell"]
        for anim, n in info["anims"].items():
            strip = np.array(Image.open(ART / base / f"{anim}.png").convert("RGBA"))
            for i in range(n):
                strip[:, i * c:(i + 1) * c] = recolor(strip[:, i * c:(i + 1) * c], kind)
            Image.fromarray(strip, "RGBA").save(ART / kind / f"{anim}.png")
        print(kind)


if __name__ == "__main__":
    main()
