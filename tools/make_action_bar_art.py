#!/usr/bin/env python3
"""The action bar's pictures (Hotbar, docs/combat.md "The action bar"), cut from five OpenArt sheets (assets/art/ui/hud/source/oa_*.png) into
assets/art/ui/hud/frame/: FINE (4) px of a picture for one of the screen's 640 x 360, drawn smoothly.
frame.png    the iron plate between the two rings, the beast's skull and the stone knight on them; the holes are clear. The plate is made longer in
             its middle (a mirrored piece of itself, nothing is stretched). Places in it, in units: see the numbers this prints (Hotbar has them).
slot / slot_selected / slot_skill / slot_sealed / socket .png, blood / brew .png (what is in the orbs), glass.png (only its shine),
skills.png   80 x 80 each: across the skills (HHL, HHH, HLH, HLL), down steel and the twelve elements.
skills_3.png one column: Phantom Step, down steel and the twelve elements: `python3 tools/make_action_bar_art.py third`.
skills_2.png the same for the skills 5 to 10 (charge, pin, bulwark, execution, guard, rally); only these: `python3 tools/make_action_bar_art.py second`.
  python3 tools/make_action_bar_art.py      then import"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import binary_erosion, gaussian_filter, label

HUD = Path(__file__).resolve().parent.parent / "assets/art/ui/hud"
OUT = HUD / "frame"
UNIT = 8.0  # px of the bar's sheet for one unit
FINE = 4
LONGER = 745
CUT = 1200


def keyed(name: str) -> np.ndarray:
    """RGBA 0..1, the magenta taken away and out of the edges."""
    a = np.asarray(Image.open(HUD / f"source/{name}.png").convert("RGB")).astype(float) / 255
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    pink = np.clip(np.minimum(r, b) - g, 0, 1)
    al = 1 - np.clip((pink - 0.08) / 0.62, 0, 1)
    al = np.where(al < 0.12, 0, al)
    rgb = np.clip((a - (1 - al[..., None]) * np.array([1, 0, 1])) / np.maximum(al[..., None], 0.1), 0, 1)
    over = np.clip(np.minimum(rgb[..., 0], rgb[..., 2]) - rgb[..., 1] - 0.02, 0, 1)
    rgb[..., 0] -= over
    rgb[..., 2] -= over
    return np.dstack([rgb, al])


def sized(a: np.ndarray, w: int, h: int) -> np.ndarray:
    p = a.copy()
    p[..., :3] *= p[..., 3:]
    p = np.dstack([np.asarray(Image.fromarray(p[..., k].astype(np.float32)).resize((w, h), Image.LANCZOS)) for k in range(4)])
    al = np.clip(p[..., 3:], 0, 1)
    return np.dstack([np.clip(p[..., :3] / np.maximum(al, 0.004), 0, 1), al])


def save(a: np.ndarray, name: str) -> None:
    Image.fromarray((a.clip(0, 1) * 255).round().astype(np.uint8)).save(OUT / f"{name}.png", optimize=True)


def main() -> None:
    OUT.mkdir(exist_ok=True)
    a = keyed("oa_bar")
    half = LONGER // 2
    piece = a[:, CUT - half:CUT]
    a = np.concatenate([a[:, :CUT], piece[:, ::-1], piece, a[:, CUT:]], 1)
    ys, xs = np.nonzero(a[..., 3] > 0.5)
    x0, y0, x1, y1 = xs.min() - 4, ys.min() - 4, xs.max() + 5, ys.max() + 5
    w = int(np.ceil((x1 - x0) / UNIT)) * FINE
    h = int(np.ceil((y1 - y0) / UNIT)) * FINE
    big = np.zeros((int(h * UNIT / FINE), int(w * UNIT / FINE), 4))
    part = a[y0:y0 + big.shape[0], x0:x0 + big.shape[1]]
    big[:part.shape[0], :part.shape[1]] = part
    save(sized(big, w, h), "frame")
    clear = big[..., 3] < 0.5
    named, n = label(clear)
    holes = [(i, (named == i).sum()) for i in range(1, n + 1) if 40000 < (named == i).sum() < 120000]
    print("frame", w / FINE, h / FINE, "units")
    for i, size in holes:
        yy, xx = np.nonzero(named == i)
        print("  hole", (xx.min() + xx.max()) / 2 / UNIT, "radius", (xx.max() - xx.min()) / 2 / UNIT, "bottom", yy.max() / UNIT)
    mid = big[:, big.shape[1] // 2, 3] > 0.5
    print("  plate", np.nonzero(mid)[0].min() / UNIT, np.nonzero(mid)[0].max() / UNIT)
    # the slots
    a = keyed("oa_slots")
    named, n = label(a[..., 3] > 0.5)
    boxes = []
    for i in range(1, n + 1):
        yy, xx = np.nonzero(named == i)
        if len(yy) > 5000:
            boxes.append((yy.min() > 480, xx.min(), yy.min(), xx.max() + 1, yy.max() + 1))
    boxes.sort()
    assert len(boxes) == 6, boxes
    for (_, bx0, by0, bx1, by1), (name, units) in zip(boxes, [("slot", 24), ("slot_selected", 24), ("slot_skill", 26), ("socket", 30), ("slot_sealed", 26), ("glass", 40)]):
        cut = a[by0:by1, bx0:bx1].copy()
        if name == "glass":  # only its light
            m = 14
            cut = cut[m:-m, m:-m]
            light = cut[..., :3].max(-1)
            yy, xx = np.mgrid[-1:1:cut.shape[0] * 1j, -1:1:cut.shape[1] * 1j]
            cut = np.dstack([np.ones_like(cut[..., :3]), np.clip((light - 0.13) * 1.25, 0, 0.9) * np.clip((1 - np.hypot(xx, yy)) * 14, 0, 1)])
        save(sized(cut, units * FINE, units * FINE), name)
    # what is in the orbs
    a = np.asarray(Image.open(HUD / "source/oa_orbs.png").convert("RGB")).astype(float) / 255
    named, n = label(gaussian_filter(a.max(-1), 3) > 0.05)
    big_ = sorted([i for i in range(1, n + 1) if (named == i).sum() > 90000], key=lambda i: np.nonzero(named == i)[1].min())
    for i, name in zip(big_, ["blood", "brew"]):
        yy, xx = np.nonzero(named == i)
        c = a[yy.min():yy.max() + 1, xx.min():xx.max() + 1]
        c = np.clip(c * 1.25 + 0.02, 0, 1)
        save(sized(np.dstack([c, np.ones(c.shape[:2])]), 192, 192), name)
    from make_mana_art import blue  # it was painted green, for stamina; the right orb holds mana now
    blue(Image.open(OUT / "brew.png")).save(OUT / "mana.png")
    (OUT / "brew.png").unlink()
    # the skills
    sheet = np.zeros((13 * 80, 4 * 80, 4))
    for half_, xs_ in enumerate([(122, 382, 645, 903), (124, 382, 642, 897)]):
        a = np.asarray(Image.open(HUD / f"source/oa_skills_{half_ + 1}.png").convert("RGB")).astype(float) / 255
        for r, cy in enumerate((122, 375, 631, 891)):
            for c, cx in enumerate(xs_):
                p = a[cy - 114:cy + 114, cx - 114:cx + 114]
                p = np.clip((p - 0.02) * 1.22, 0, 1)
                y = (half_ * 4 + r) * 80
                sheet[y:y + 80, c * 80:c * 80 + 80] = sized(np.dstack([p, np.ones(p.shape[:2])]), 80, 80)
    # nature, wind, bone, poison, water: the Crescent Slash from oa_skills_3, the first three from oa_skills_6 (across the elements, down the skills)
    a = np.asarray(Image.open(HUD / "source/oa_skills_3.png").convert("RGB")).astype(float) / 255
    b = np.asarray(Image.open(HUD / "source/oa_skills_6.png").convert("RGB")).astype(float) / 255
    across = [(4, 450), (466, 912), (929, 1374), (1391, 1836), (1853, 2299)]
    down = [(3, 424), (440, 853), (870, 1268)]
    for i in range(5):
        cx, cy = 256 + 512 * (i % 3), 256 + 512 * (i // 3)
        light = 0.72 if i == 0 else 0.9  # (leaves are dark)
        y = (8 + i) * 80
        for j, (y0, y1) in enumerate(down):
            p = np.clip((b[y0:y1, across[i][0]:across[i][1]] - 0.02) * 1.18, 0, 1) ** light
            sheet[y:y + 80, j * 80:j * 80 + 80] = sized(np.dstack([p, np.ones(p.shape[:2])]), 80, 80)
        p = np.clip((a[cy - 236:cy + 236, cx - 236:cx + 236] - 0.02) * 1.3, 0, 1) ** (0.72 if i == 0 else 1.0)
        sheet[y:y + 80, 240:320] = sized(np.dstack([p, np.ones(p.shape[:2])]), 80, 80)
    save(sheet, "skills")


def second() -> None:
    """The skills 5 to 10, from two sheets (oa_skills_4: steel to shadow, 5: blood to water); 256 colors, it is a large picture."""
    rows = [(4, [(0, 216), (221, 434), (440, 655), (662, 886), (894, 1124), (1134, 1371), (1382, 1622)]), (5, [(0, 221), (227, 449), (456, 676), (683, 903), (910, 1130), (1137, 1357)])]
    cols = {4: [(0, 221), (228, 446), (454, 668), (675, 887), (895, 1115), (1122, 1341)], 5: [(0, 221), (227, 448), (455, 676), (682, 904), (910, 1130), (1137, 1357)]}
    sheet = Image.new("RGB", (6 * 80, 13 * 80))
    r = 0
    for n, spans in rows:
        a = Image.open(HUD / f"source/oa_skills_{n}.png").convert("RGB")
        for y0, y1 in spans:
            for c, (x0, x1) in enumerate(cols[n]):
                side = min(x1 - x0, y1 - y0) - 10
                x, y = (x0 + x1 - side) // 2, (y0 + y1 - side) // 2
                p = a.crop((x, y, x + side, y + side)).resize((80, 80), Image.LANCZOS)
                p = p.point(lambda v: min(255, int(max(v - 5, 0) * 1.18)))
                if r == 9:  # the wind came out blue as lightning: pale teal, like its first four (wood and iron keep their color)
                    q = np.asarray(p).astype(float) / 255
                    blue = np.clip((q[..., 2] - q[..., 0]) * 5, 0, 1)[..., None]
                    light = q.max(-1, keepdims=True)
                    teal = light * (np.array([0.50, 0.78, 0.76]) * (1 - light) + np.array([0.90, 1.0, 0.98]) * light)
                    p = Image.fromarray((np.clip(q * (1 - blue) + teal * blue, 0, 1) * 255).astype(np.uint8))
                sheet.paste(p, (c * 80, r * 80))
            r += 1
    sheet.quantize(256, dither=Image.Dither.FLOYDSTEINBERG).save(HUD / "frame/skills_2.png", optimize=True)


def third() -> None:
    """Phantom Step (oa_skills_7: 4 x 4, steel and the twelve elements, the rest left)."""
    a = Image.open(HUD / "source/oa_skills_7.png").convert("RGB")
    sheet = Image.new("RGB", (80, 13 * 80))
    for i in range(13):
        x, y = 6 + 341 * (i % 4), 6 + 342 * (i // 4)
        p = a.crop((x, y + 14, x + 306, y + 320)).resize((80, 80), Image.LANCZOS)
        sheet.paste(p.point(lambda v: min(255, int(max(v - 5, 0) * 1.32))), (0, i * 80))
    sheet.quantize(256, dither=Image.Dither.FLOYDSTEINBERG).save(HUD / "frame/skills_3.png", optimize=True)


if __name__ == "__main__":
    third() if "third" in sys.argv else second() if "second" in sys.argv else main()
