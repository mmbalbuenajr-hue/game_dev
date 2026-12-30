#!/usr/bin/env python3
"""The Crushing Slash's elements (docs/combat.md "Elements of the Crushing Slash"): cut from one OpenArt sheet each
(assets/art/fx/element_slash/source/oa_<element>.png). FINE (3) px of a picture for one of the world, smooth, as the Storm Slam's.
<element>.png, 480 x 340: the slash (0, 0, 210, 200; its edge at x 200, middle y 100), the mark on the ground (212, 0, 264, 64; along x), and
five things that come out of the ground, small to tall (84 x 140 each from y 200; foot at (42, 130)).
  python3 tools/make_element_slash_art.py [look]      then import"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import binary_dilation, distance_transform_edt, gaussian_filter, label

HERE = Path(__file__).resolve().parent.parent / "assets/art/fx/element_slash"
KINDS = ["fire", "frost", "lightning", "earth", "holy", "dark", "blood", "nature", "wind", "bone", "poison", "water"]
GLOWS = ["fire", "lightning", "holy", "wind"]
PINK = ["nature", "bone", "poison"]  # painted on magenta
SLASH, MARK, THING = 0.285, 0.232, 0.183


def cut_out(name: str) -> np.ndarray:
    """RGBA, 0..1, the color not mixed with what was behind it."""
    im = Image.open(HERE / f"source/oa_{name}.png").convert("RGBA")
    if im.width < 2016:
        im = im.resize((2016, 1344), Image.LANCZOS)
    a = np.asarray(im).astype(float) / 255
    rgb, al = a[..., :3], a[..., 3]
    if name in GLOWS:  # light on black
        rgb = rgb * al[..., None]
        al = np.clip((rgb.max(-1) - 0.035) / 0.965, 0, 1)
        rgb = np.where(al[..., None] > 0, rgb / np.maximum(rgb.max(-1), 1e-3)[..., None], 0)
    elif name in PINK:
        pink = np.clip(np.minimum(rgb[..., 0], rgb[..., 2]) - rgb[..., 1], 0, 1)
        al = np.clip(1 - np.clip((pink - 0.08) / 0.62, 0, 1), 0, 1)
        al = np.where(al < 0.12, 0, al)
        rgb = np.clip((rgb - (1 - al[..., None]) * np.array([1, 0, 1])) / np.maximum(al[..., None], 0.1), 0, 1)
        over = np.clip(np.minimum(rgb[..., 0], rgb[..., 2]) - rgb[..., 1] - 0.02, 0, 1)
        rgb = rgb - over[..., None] * np.array([1, 0, 1])
        thin = np.clip((0.97 - al) / 0.4, 0, 1)[..., None]  # what is half seen through has the magenta in it: dust instead
        rgb = rgb * (1 - thin) + rgb.mean(-1, keepdims=True) * np.array({"nature": [0.95, 1.0, 0.7], "bone": [1.15, 1.03, 0.82], "poison": [0.9, 1.15, 0.3]}[name]) * thin
        if name == "nature":  # (it lies on grass: lighter leaves)
            rgb = np.clip(rgb * np.array([1.55, 1.7, 1.35]), 0, 1)
    elif name == "water":  # on black, but it is matter: the dark of the deep stays
        rgb = np.dstack([gaussian_filter(rgb[..., k], 5.5) for k in range(3)]) * 1.15  # (soft foam: fine lines of it look like lightning when small)
        v = rgb.max(-1)
        body = gaussian_filter((v > 0.10).astype(float), 5) > 0.55  # inside the water nothing is see-through
        al = np.clip((v - 0.03) * 3.2, 0, 1)
        rgb = np.clip(rgb / np.maximum(al[..., None], 0.05) * 1.2, 0, 1)
        deep = np.array([0.09, 0.27, 0.38])
        fill = (np.clip(gaussian_filter(body.astype(float), 2.5), 0, 1) * 0.94)[..., None]
        whole = np.maximum(al[..., None], fill)
        rgb = np.where(whole > 0, (rgb * al[..., None] + deep * np.clip(whole - al[..., None], 0, 1)) / np.maximum(whole, 1e-3), 0)
        al = whole[..., 0]
        into = np.clip((distance_transform_edt(al > 0.5) - 5) / 18, 0, 1)[..., None] * 0.68  # foam on the crest and the rim, clear water within
        soft = gaussian_filter(rgb.max(-1), 15)[..., None]
        rgb = np.clip(rgb * (1 - into) + (deep * 0.9 + np.array([0.24, 0.52, 0.60]) * np.clip(soft - 0.25, 0, 1)) * into, 0, 1)
        mass = gaussian_filter((al > 0.5).astype(float), 3)
        crest = np.clip(mass - np.roll(mass, 17, 0), 0, 1) * mass  # its upper edges
        edge = np.clip(mass - np.roll(mass, -15, 1), 0, 1) * mass  # and the side it runs to
        foam = np.clip(np.maximum(crest, edge * 0.8) * (0.55 + 0.9 * gaussian_filter(v, 3)), 0, 0.92)[..., None]
        rgb = rgb * (1 - foam) + np.array([0.93, 0.98, 1.0]) * foam
    elif name in ("dark", "blood"):  # on a plain color
        back = np.median(rgb[:40].reshape(-1, 3), 0)
        al = np.clip(((back - rgb) / back).max(-1) * (1.12 if name == "dark" else 1.35) - 0.05, 0, 1)
        rgb = np.clip((rgb - (1 - al[..., None]) * back) / np.maximum(al[..., None], 0.06), 0, 1)
        if name == "blood":  # (no green is left in it)
            rgb[..., 1] = np.minimum(rgb[..., 1], np.maximum(rgb[..., 0] * 0.55, rgb[..., 2]))
    else:
        al = np.clip((al - 0.3) / 0.65, 0, 1)  # (without the haze round it)
    return np.dstack([rgb, al])


def box(al: np.ndarray, x0: float, y0: float, x1: float, y1: float, least: float = 0.25) -> tuple:
    h, w = al.shape
    part = al[int(y0 * h):int(y1 * h), int(x0 * w):int(x1 * w)] > least
    ys, xs = np.nonzero(part.sum(1) > 2)[0], np.nonzero(part.sum(0) > 2)[0]
    return int(x0 * w) + xs[0], int(y0 * h) + ys[0], int(x0 * w) + xs[-1] + 1, int(y0 * h) + ys[-1] + 1


def small(a: np.ndarray, b: tuple, scale: float, pad: int = 44) -> tuple:
    """That part, smaller; and how much was added on each side."""
    h, w = a.shape[:2]
    x0, y0, x1, y1 = max(b[0] - pad, 0), max(b[1] - pad, 0), min(b[2] + pad, w), min(b[3] + pad, h)
    p = a[y0:y1, x0:x1].copy()
    p[..., :3] *= p[..., 3:]
    size = max(round((x1 - x0) * scale), 1), max(round((y1 - y0) * scale), 1)
    out = np.dstack([np.asarray(Image.fromarray(p[..., k].astype(np.float32)).resize(size, Image.LANCZOS)) for k in range(4)])
    al = np.clip(out[..., 3:], 0, 1)
    return np.dstack([np.clip(out[..., :3] / np.maximum(al, 0.004), 0, 1), al]), (b[0] - x0) * scale, (b[1] - y0) * scale


def put(sheet: Image.Image, p: np.ndarray, x: float, y: float, cell: tuple) -> None:
    c = Image.new("RGBA", (cell[2], cell[3]))
    c.paste(Image.fromarray((p * 255).round().astype(np.uint8)), (round(x), round(y)))
    sheet.paste(c, cell[:2])


def main() -> None:
    for name in KINDS:
        a = cut_out(name)
        al = a[..., 3]
        sheet = Image.new("RGBA", (480, 340))
        b = box(al, 0, 0, 0.42, 0.55, 0.35)
        p, left, top = small(a, b, SLASH)
        put(sheet, p, 200 - (b[2] - b[0]) * SLASH - left, 100 - (b[3] - b[1]) * SLASH / 2 - top, (0, 0, 210, 200))
        b = box(al, 0.42, 0, 1, 0.33 if name == "nature" else 0.385)
        p, left, top = small(a, b, MARK)
        put(sheet, p, 132 - (b[2] - b[0]) * MARK / 2 - left, 32 - (b[3] - b[1]) * MARK / 2 - top, (212, 0, 264, 64))
        h, w = al.shape
        low = al.copy()
        low[:int((0.345 if name == "nature" else 0.4) * h)] = 0
        low[:int(0.57 * h), :int(0.42 * w)] = 0
        named, n = label(binary_dilation((low > 0.3).sum(0) > (12 if name == "poison" else 3), iterations=2 if name == "poison" else 9))
        runs = sorted(sorted([(int((named == j).sum()), int(np.nonzero(named == j)[0][0]), int(np.nonzero(named == j)[0][-1])) for j in range(1, n + 1)])[-5:], key=lambda r: r[1])
        assert len(runs) == 5, (name, runs)
        for i, (_, x0, x1) in enumerate(runs):
            only = low[:, x0:x1]
            ys = np.nonzero((only > 0.3).sum(1) > 2)[0]
            foot = only[ys[-1] - 40:ys[-1]].sum(0)
            mid = x0 + (foot * np.arange(x1 - x0)).sum() / foot.sum()
            c = a.copy()
            c[..., 3] = low
            c[:, :max(x0 - 24, 0), 3] = 0
            c[:, x1 + 24:, 3] = 0
            p, left, top = small(c, (x0, ys[0], x1, ys[-1]), THING)
            put(sheet, p, 42 - (mid - x0) * THING - left, 130 - (ys[-1] - ys[0]) * THING - top, (84 * i, 200, 84, 140))
        if name == "holy":  # its light ends nowhere sharply
            q = np.asarray(sheet).astype(float)
            for i in range(5):
                part = q[200:340, 84 * i:84 * i + 84, 3]
                rows = np.nonzero(part.max(1) > 8)[0]
                part *= np.clip((np.arange(140) - rows[0]) / max((130 - rows[0]) * 0.55, 1), 0, 1)[:, None] ** 1.2
                part *= np.clip(np.minimum(np.arange(84), np.arange(84)[::-1]) / 22, 0, 1) ** 0.8
            part = q[0:64, 212:476, 3]
            part *= np.clip(np.minimum(np.arange(64), np.arange(64)[::-1]) / 24, 0, 1)[:, None]
            sheet = Image.fromarray(q.clip(0, 255).astype(np.uint8))
        sheet.save(HERE / f"{name}.png", optimize=True)
    if "look" in sys.argv:
        s = Image.new("RGBA", (480 * 4, 345 * 3), (112, 96, 74, 255))
        for i, name in enumerate(KINDS):
            s.alpha_composite(Image.open(HERE / f"{name}.png"), (i % 4 * 480, i // 4 * 345))
        s.save("/tmp/s.png")


if __name__ == "__main__":
    main()
