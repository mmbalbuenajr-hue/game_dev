#!/usr/bin/env python3
"""The Shield Slam's elements (docs/combat.md "Elements of the Shield Slam"): cut from one OpenArt sheet each
(assets/art/fx/element_slam/source/oa_<element>.png). FINE (3) px of a picture for one of the world, smooth. (Storm has its own: make_storm_slam_art.py.)
<element>.png, 780 x 480: the ground (0, 0, 480, 480; middle (240, 240), its rim 234 px out) and the burst (480, 0, 300, 300; its foot at (150, 280)).
What stands in the ring is from the slash's sheets (make_element_slash_art.py).
  python3 tools/make_element_slam_art.py [look]      then import"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import binary_fill_holes, gaussian_filter, label

HERE = Path(__file__).resolve().parent.parent / "assets/art/fx/element_slam"
KINDS = ["fire", "frost", "earth", "holy", "dark", "blood"]


def glow(rgb: np.ndarray, al: np.ndarray) -> np.ndarray:
    rgb = rgb * al[..., None]
    m = rgb.max(-1)
    return np.dstack([rgb / np.maximum(m, 1e-3)[..., None], np.clip((m - 0.05) / 0.95, 0, 1)])


def cut_out(name: str) -> np.ndarray:
    im = Image.open(HERE / f"source/oa_{name}.png")
    a = np.asarray(im.convert("RGBA")).astype(float) / 255
    rgb, al = a[..., :3], a[..., 3]
    half = a.shape[1] // 2
    if name == "holy":
        return glow(rgb, al)
    if name == "fire":  # the ground is charred earth, the burst is light
        out = np.dstack([rgb, np.clip((al - 0.3) / 0.65, 0, 1)])
        out[:, half:] = glow(rgb, al)[:, half:]
        return out
    if al.min() < 0.5:
        return np.dstack([rgb, np.clip((al - 0.3) / 0.65, 0, 1)])
    back = np.median(rgb[:40].reshape(-1, 3), 0)
    if back.max() < 0.1:  # solid things on black
        on = binary_fill_holes(rgb.max(-1) > 0.13)
        named, n = label(on)
        size = np.bincount(named.ravel())
        on = on & (size[named] > 60)
        return np.dstack([rgb, np.clip(gaussian_filter(on.astype(float), 1.6) * 1.8 - 0.7, 0, 1)])
    if name == "dark":
        al = np.clip(((back - rgb) / back).max(-1) * 1.12 - 0.06, 0, 1)
    else:
        al = np.clip(np.abs(back - rgb).max(-1) / 0.42 - 0.12, 0, 1)
    rgb = np.clip((rgb - (1 - al[..., None]) * back) / np.maximum(al[..., None], 0.06), 0, 1)
    if name == "blood":
        rgb[..., 1] = np.minimum(rgb[..., 1], np.maximum(rgb[..., 0] * 0.6, rgb[..., 2]))
    return np.dstack([rgb, al])


def small(p: np.ndarray, sx: float, sy: float) -> Image.Image:
    p = p.copy()
    p[..., :3] *= p[..., 3:]
    size = max(round(p.shape[1] * sx), 1), max(round(p.shape[0] * sy), 1)
    out = np.dstack([np.asarray(Image.fromarray(p[..., k].astype(np.float32)).resize(size, Image.LANCZOS)) for k in range(4)])
    al = np.clip(out[..., 3:], 0, 1)
    return Image.fromarray((np.dstack([np.clip(out[..., :3] / np.maximum(al, 0.004), 0, 1), al]) * 255).round().astype(np.uint8))


def bounds(al: np.ndarray, least: float) -> tuple:
    ys, xs = np.nonzero((al > least).sum(1) > 8)[0], np.nonzero((al > least).sum(0) > 8)[0]
    return xs[0], ys[0], xs[-1] + 1, ys[-1] + 1


def main() -> None:
    for name in KINDS:
        a = cut_out(name)
        h, w = a.shape[:2]
        gap = int(w * 0.36) + int(np.argmin(gaussian_filter(a[:, int(w * 0.36):int(w * 0.6), 3].sum(0), 12)))
        sheet = Image.new("RGBA", (780, 480))
        left, right = a[:, :gap], a[:, gap:]
        x0, y0, x1, y1 = bounds(left[..., 3], 0.55)
        sx, sy = 460 / (x1 - x0), 460 / (y1 - y0)  # (round, whatever the painting made of it)
        p = small(left, sx, sy)
        c = Image.new("RGBA", (480, 480))
        c.paste(p, (round(240 - (x0 + x1) / 2 * sx), round(240 - (y0 + y1) / 2 * sy)))
        sheet.paste(c, (0, 0))
        x0, y0, x1, y1 = bounds(right[..., 3], 0.3)
        s = min(262 / (x1 - x0), 272 / (y1 - y0))
        p = small(right, s, s)
        c = Image.new("RGBA", (300, 300))
        c.paste(p, (round(150 - (x0 + x1) / 2 * s), round(284 - y1 * s)))
        if name == "holy":
            q = np.asarray(c).astype(float)
            q[..., 3] *= np.clip((np.arange(300) - 8) / 190, 0, 1)[:, None] ** 1.1
            c = Image.fromarray(q.astype(np.uint8))
        sheet.paste(c, (480, 0))
        sheet.save(HERE / f"{name}.png", optimize=True)
    if "look" in sys.argv:
        s = Image.new("RGBA", (780 * 2, 480 * 3), (112, 96, 74, 255))
        for i, name in enumerate(KINDS):
            s.alpha_composite(Image.open(HERE / f"{name}.png"), (i % 2 * 780, i // 2 * 480))
        s.save("/tmp/s.png")


if __name__ == "__main__":
    main()
