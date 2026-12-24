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


GLOOM = hexes("08060e", "161022", "281d3a", "3e2e58", "594478", "7d649c", "a98fc4")
GLOW = hexes("5a1f6a", "8a2f9a", "c04ed0", "ec86f2", "ffd0ff", "ffffff", "ffffff")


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
    elif kind.startswith("dusk_"):
        # corrupted: the light gone out of the hide, violet cracks through it, eyes that burn
        bright = a & (((s > 0.6) & (v > 0.5)) | (v > 0.74)) if kind != "dusk_goblin" else a & (v > 0.56)
        out[solid, :3] = ramp(GLOOM, v * 1.5 + 0.06)[solid]
        ys, xs = np.nonzero(a)
        if len(xs):
            x0, y0 = int(np.median(xs)), int(ys.min())
            for y, x in zip(ys, xs):
                i, j = x - x0, y - y0
                vein = abs(np.sin(i * 0.9 + np.sin(j * 0.55) * 2.2)) < 0.10 and abs(np.sin(j * 0.31 + i * 0.12)) > 0.55
                if vein and solid[y, x] and v[y, x] < 0.6:
                    out[y, x, :3] = ramp(GLOW, np.array(0.15 + v[y, x] * 0.7))
        out[bright, :3] = ramp(GLOW, v * 0.75)[bright]
    if kind in ("frost_slime", "winterfang", "frostbound_goblin"):
        icicles(out, 5)
    return np.clip(out, 0, 255).astype(np.uint8)


VARIANTS = {"frost_slime": "slime", "winterfang": "wolf", "autumn_rootling": "rootling",
            "dusk_slime": "slime", "dusk_wolf": "wolf", "dusk_rootling": "rootling", "dusk_spider": "spider", "dusk_boar": "boar",
            "dusk_goblin": "goblin", "venomweaver": "spider", "mossback": "boar", "frostbound_goblin": "goblin"}


def scale3x(a: np.ndarray) -> np.ndarray:
    """Three times the size with the steps in its slants smoothed (the Scale3x rule)."""
    h, w = a.shape[:2]
    p = np.pad(a, ((1, 1), (1, 1), (0, 0)))
    key = p.astype(np.int64) @ np.array([1 << 24, 1 << 16, 1 << 8, 1])
    A, B, C = key[:-2, :-2], key[:-2, 1:-1], key[:-2, 2:]
    D, E, F = key[1:-1, :-2], key[1:-1, 1:-1], key[1:-1, 2:]
    G, H, I = key[2:, :-2], key[2:, 1:-1], key[2:, 2:]
    pb, pd, pf, ph, pe = p[:-2, 1:-1], p[1:-1, :-2], p[1:-1, 2:], p[2:, 1:-1], a
    db, bf, dh, hf = (D == B) & (D != H) & (B != F), (B == F) & (B != D) & (F != H), (D == H) & (D != B) & (H != F), (H == F) & (D != H) & (B != F)
    cells = [[(db, pd), ((db & (E != C)) | (bf & (E != A)), pb), (bf, pf)],
             [((db & (E != G)) | (dh & (E != A)), pd), (np.zeros_like(db), pe), ((bf & (E != I)) | (hf & (E != C)), pf)],
             [(dh, pd), ((dh & (E != I)) | (hf & (E != G)), ph), (hf, pf)]]
    out = np.zeros((h * 3, w * 3, 4), a.dtype)
    for r in range(3):
        for c in range(3):
            m, q = cells[r][c]
            out[r::3, c::3] = np.where(m[..., None], q, pe)
    return out


def warden() -> None:
    """The Duskwarden: a rootling grown for a hundred autumns. Three times the size, its bark ridged and cracked
    anew at that size, antlers of dead wood, a violet fire in its chest and eyes."""
    base, kind = "rootling", "duskwarden"
    info = json.loads((ART / base / "frames.json").read_text())
    c = info["cell"]
    (ART / kind).mkdir(exist_ok=True)
    big = c * 3
    BARKS = hexes("0b0810", "191320", "2a2030", "3f3144", "57465a", "766276", "9c8a98")
    for anim, n in info["anims"].items():
        strip = np.array(Image.open(ART / base / f"{anim}.png").convert("RGBA"))
        frames = []
        for f in range(n):
            px = scale3x(strip[:, f * c:(f + 1) * c])
            rgb = px[..., :3].astype(float)
            a = px[..., 3] > 0
            v = shade(rgb)
            h, s = hue(rgb)
            leaf = a & (h > 60) & (h < 170) & (s > 0.18)
            eye = a & (s > 0.6) & (v > 0.5)
            out = px.astype(float)
            ys, xs = np.nonzero(a)
            x0, y0 = int(np.median(xs)), int(ys.min())
            t = v * 1.35 + 0.1
            for y, x in zip(ys, xs):
                i, j = x - x0, y - y0
                ridge = np.sin(i * 0.95 + np.sin(j * 0.16) * 1.8) * 0.07 + (noise(i, j // 3, 5) - 0.5) * 0.10
                t[y, x] += ridge if v[y, x] > 0.07 else 0
            solid = a & (v > 0.07)
            out[solid, :3] = ramp(BARKS, t)[solid]
            out[leaf, :3] = ramp(GLOOM, v * 1.7 + 0.2)[leaf]
            for i, j, near in cracks():  # the fire in its chest shows through the cracks
                y, x = y0 + j, x0 + i
                if 0 <= y < big and 1 <= x < big - 1 and solid[y, x]:
                    out[y, x, :3] = ramp(GLOW, np.array(0.05 + near * 0.75))
                    for dx in (-1, 1):
                        if solid[y, x + dx] and near < 0.8:
                            out[y, x + dx, :3] *= 0.6
            out[eye, :3] = ramp(GLOW, v * 0.8)[eye]
            out = np.clip(out, 0, 255).astype(np.uint8)
            if anim.startswith(("walk", "attack")):
                antlers(out, x0, y0)
            frames.append(out)
        Image.fromarray(np.concatenate(frames, 1), "RGBA").save(ART / kind / f"{anim}.png")
    info["cell"], info["base"] = big, info["base"] * 3
    (ART / kind / "frames.json").write_text(json.dumps(info, indent=1) + "\n")
    print(kind)


def cracks() -> list:
    """Branching cracks round its heart, the same in every frame: [(x, y from the crown's middle, how near)]."""
    rng = np.random.default_rng(77)
    out = []
    todo = [(0.0, 56.0, a, 26) for a in np.linspace(0, 6.283, 7, endpoint=False)]
    while todo:
        x, y, a, n = todo.pop()
        for k in range(n):
            a += rng.normal(0, 0.45)
            x, y = x + np.cos(a) * 0.9, y + np.sin(a) * 1.1
            out.append((int(round(x)), int(round(y)), max(0.0, 1.0 - np.hypot(x, y - 56) / 30.0)))
            if n > 9 and rng.random() < 0.09:
                todo.append((x, y, a + rng.choice((-0.9, 0.9)), n // 2))
    for dy in range(-3, 4):  # the heart itself
        for dx in range(-3, 4):
            if dx * dx + dy * dy < 9:
                out.append((dx, 56 + dy, 1.0))
    return out


def antlers(px: np.ndarray, x0: int, y0: int) -> None:
    for side in (-1, 1):
        for path in (((4, 8), (12, -2), (15, -14), (12, -24)), ((12, -2), (21, -7), (25, -15)), ((14, -11), (21, -19), (21, -27))):
            for (ax, ay), (bx, by) in zip(path, path[1:]):
                n = max(abs(bx - ax), abs(by - ay))
                for k in range(n + 1):
                    x, y = x0 + side * round(ax + (bx - ax) * k / n), y0 + round(ay + (by - ay) * k / n)
                    for dx, dy, col in ((0, 0, (118, 98, 118)), (side, 0, (63, 49, 68))):
                        if 0 <= y + dy < px.shape[0] and 0 <= x + dx < px.shape[1]:
                            px[y + dy, x + dx] = (*col, 255)
                    for dx, dy in ((-side, 0), (2 * side, 0), (0, -1)):
                        yy, xx = y + dy, x + dx
                        if 0 <= yy < px.shape[0] and 0 <= xx < px.shape[1] and px[yy, xx, 3] == 0:
                            px[yy, xx] = (11, 8, 16, 255)


def wisp() -> None:
    """The gloom wisp: a hood of dark with a cold light in it, trailing off to nothing. One view."""
    kind, c = "gloom_wisp", 48
    (ART / kind).mkdir(exist_ok=True)
    counts = {"walk_south": 8, "attack_south": 8, "death_south": 8}
    for anim, n in counts.items():
        strip = np.zeros((c, c * n, 4), np.uint8)
        for f in range(n):
            t = f / n
            big = 1.3
            if anim.startswith("attack"):
                big = (1.2, 1.1, 1.05, 1.15, 1.5, 1.6, 1.45, 1.3)[f]
            if anim.startswith("death"):
                big = 1.3 + t * 0.5
            for y in range(c):
                for x in range(c):
                    sway = np.sin(t * 6.283 + y * 0.28) * max(0, (y - 22)) * 0.16
                    u, w = (x - 24 - sway) / big, (y - 20) / big
                    wide = 7.5 if w < 2 else max(0.0, 7.5 - (w - 2) * 0.42)
                    inside = (u * u / 56.0 + w * w / 62.0 < 1.0) if w < 0 else (abs(u) < wide and w < 19 + 2 * np.sin(u * 1.3 + t * 6.283))
                    if not inside:
                        continue
                    if anim.startswith("death") and noise(x, y, 3) < t * 1.15:
                        continue
                    if w > 8 and noise(x, y + f, 9) < (w - 8) / 15.0:
                        continue
                    edge = max(abs(u) / max(wide, 0.1), 0) if w >= 0 else np.sqrt(u * u / 56.0 + w * w / 62.0)
                    face = np.hypot(u / 4.6, (w - 1.0) / 5.0)
                    if face < 1.0:
                        col = (12, 8, 20) if face > 0.6 else (26, 14, 40)
                        if abs(abs(u) - 2.0) < 1.05 and abs(w - 0.3 + abs(u) * 0.2) < 1.3:
                            col = (255, 220, 255) if abs(w) < 0.8 else (214, 110, 236)
                    else:
                        col = ramp(GLOOM, np.array(0.75 - edge * 0.55 + (0.12 if u < -2 and w < 0 else 0)))
                    strip[y, f * c + x] = (*np.clip(np.array(col), 0, 255).astype(int), 255 if w < 10 else 200)
        Image.fromarray(strip, "RGBA").save(ART / kind / f"{anim}.png")
    (ART / kind / "frames.json").write_text(json.dumps({"cell": c, "anims": counts, "base": 41}, indent=1) + "\n")
    print(kind)


def main() -> None:
    warden()
    wisp()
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
