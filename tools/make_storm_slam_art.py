#!/usr/bin/env python3
"""The Storm Slam's pictures (docs/combat.md "Storm Slam"), after the OpenArt picture Manny chose
(assets/art/fx/storm_slam/source/oa_moments.png) and his word: realistic, with depth, not cartoonish. So these are finer than the rest of
the game's art: FINE (3) px of a picture for one px of the world, smooth edges, soft light.
  bolts.png   6 x (240 x 780), tip at (120, 771): forked lightning grown branch by branch (two thin, two middling, two great)
  bursts.png  6 x (240 x 192), middle (120, 112): fine rays where a bolt strikes, dying
  ground.png  (552 x 348): red = cracks, green = light round them, blue = the ring round the field
  relief.png  the same ground as slabs that have heaved: red, green = which way each point leans, blue = how deep (cracks), alpha 1
  smoke.png   4 x (128 x 128), billows as solids: red, green = lean, blue = depth of the smoke, alpha = how thick
The last three are lit in the game (storm_ground.gdshader, smoke_puff.gdshader).
Run: python3 tools/make_storm_slam_art.py"""
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, gaussian_filter
from scipy.spatial import Voronoi, cKDTree

HERE = Path(__file__).resolve().parent.parent / "assets/art/fx/storm_slam"
FINE = 3
W, H = 184 * FINE, 116 * FINE
REACH, SQUASH = 80.0, 0.6
AZURE, SKY, PALE = np.array([88, 76, 236.0]), np.array([162, 152, 255.0]), np.array([247, 243, 255.0])  # the storm of the Storm Sovereign


def lit(line: np.ndarray, glow: np.ndarray) -> Image.Image:
    """Light: `line` 0..1 from blue to white, `glow` a soft blue round it."""
    line = np.clip(line, 0, 1)[..., None]
    c = np.where(line < 0.5, AZURE + (SKY - AZURE) * line * 2, SKY + (PALE - SKY) * (line - 0.5) * 2) * np.clip(line * 1.6, 0, 1)
    c = np.maximum(c, AZURE * np.clip(glow, 0, 1)[..., None])
    a = c.max(-1)
    rgb = np.where(a[..., None] > 0, c / np.maximum(a[..., None], 1) * 255, 0)
    return Image.fromarray(np.dstack([rgb, a]).clip(0, 255).astype(np.uint8))


class Canvas:
    """Lines with smooth edges: drawn twice as large, then halved; the brightest wins."""

    def __init__(self, w: int, h: int) -> None:
        self.im = Image.new("L", (w * 2, h * 2))
        self.d = ImageDraw.Draw(self.im)

    def line(self, pts, wide: float, power: float) -> None:
        self.d.line([(x * 2, y * 2) for x, y in pts], fill=int(255 * min(power, 1)), width=max(int(round(wide * 2)), 1), joint="curve")
        if wide > 2:  # (no notches where it bends)
            for x, y in pts:
                self.d.ellipse([x * 2 - wide, y * 2 - wide, x * 2 + wide, y * 2 + wide], fill=int(255 * min(power, 1)))

    def get(self) -> np.ndarray:
        return np.asarray(self.im.resize((self.im.width // 2, self.im.height // 2), Image.BOX)).astype(float) / 255


def broken(rng, a, b, wild: float, least: float = 5.0) -> list:
    """A way from a to b, broken again and again, as lightning goes."""
    pts = [a, b]
    while math.dist(pts[0], pts[1]) > least:
        new = [pts[0]]
        for p, q in zip(pts, pts[1:]):
            off = rng.gauss(0, wild) * math.dist(p, q)
            n = math.dist(p, q) or 1
            new += [((p[0] + q[0]) / 2 - (q[1] - p[1]) / n * off, (p[1] + q[1]) / 2 + (q[0] - p[0]) / n * off), q]
        pts = new
    return pts


def bolts() -> None:
    w, h = 240, 780
    sheet = Image.new("RGBA", (w * 6, h))
    for i, (wide, twigs) in enumerate([(1.5, 9), (1.4, 8), (3.0, 13), (2.7, 12), (6.0, 19), (5.4, 18)]):
        rng = random.Random(40 + i)
        fine, thick = Canvas(w, h), Canvas(w, h)
        while True:
            way = broken(rng, (120 + rng.uniform(-22, 22), -30), (120, 771), 0.07)
            if all(66 < x < 174 for x, _ in way):  # (inside its picture, twigs and all)
                break

        def twig(at, heading: float, long: float, width: float, power: float, depth: int) -> None:
            end = (at[0] + math.sin(heading) * long, at[1] + math.cos(heading) * long)
            pts = broken(rng, at, end, 0.1)
            for k in range(len(pts) - 1):
                f = 1 - k / len(pts)
                fine.line(pts[k:k + 2], max(width * f, 0.8), power * (0.35 + 0.65 * f))
            if depth < 2:
                for _ in range(rng.randint(1, 3)):
                    k = rng.randrange(len(pts) // 5, len(pts) - 1)
                    twig(pts[k], heading + rng.uniform(-0.75, 0.75), long * rng.uniform(0.25, 0.5), width * 0.6, power * 0.7, depth + 1)

        for _ in range(twigs):
            k = rng.randrange(len(way) // 14, int(len(way) * 0.86))
            twig(way[k], rng.choice((-1, 1)) * rng.uniform(0.35, 0.95), rng.uniform(26, 62 + wide * 5), 0.7 + wide * 0.22, 0.8, 0)
        for k in range(len(way) - 1):
            f = k / len(way)
            thick.line(way[k:k + 2], wide * (1.0 + 0.25 * math.sin(f * 23 + i)) * (1 if f < 0.94 else 1 - (f - 0.94) * 11), 1.0)
        a, b = fine.get(), thick.get()
        out = np.maximum(a * 0.9, b)
        glow = gaussian_filter(out, 3.5) * 0.9 + gaussian_filter(b, 11) * (1.1 if wide > 4 else 1.6) + gaussian_filter(b, 26) * 0.9
        glow *= np.clip(np.minimum(np.arange(w), np.arange(w)[::-1]) / 24.0, 0, 1)  # (no edge to be seen)
        sheet.paste(lit(np.maximum(out, 0), glow), (w * i, 0))
    sheet.save(HERE / "bolts.png")


def bursts() -> None:
    w, h, cx, cy = 240, 192, 120, 112
    rng = random.Random(12)
    rays = [(rng.uniform(0, math.tau), rng.uniform(0.25, 1.0) ** 1.4) for _ in range(74)]
    sparks = [(rng.uniform(0, math.tau), rng.uniform(0.5, 1.0), rng.uniform(20, 66)) for _ in range(16)]
    sheet = Image.new("RGBA", (w * 6, h))
    for f, (size, power, heart) in enumerate([(58, 1.0, 9), (92, 0.95, 11), (78, 0.62, 7.5), (54, 0.34, 4.5), (28, 0.14, 2.2), (0, 0, 0)]):
        c = Canvas(w, h)
        for a, long in rays if size else []:
            up = 1.3 if math.sin(a) < 0 else 0.62  # (it splashes up more than toward us)
            for k in range(8):
                p0, p1 = k / 8, (k + 1) / 8
                c.line([(cx + math.cos(a) * size * long * p, cy + math.sin(a) * size * long * up * p) for p in (p0, p1)], 1.5 * (1 - p0) + 0.5, power * (1 - p0) ** 1.3)
        for a, long, lift in sparks if f else []:
            k = f / 5
            x, y = cx + math.cos(a) * 88 * long * k, cy + math.sin(a) * 40 * long * k - lift * 4 * k * (1 - k) * 0.7
            c.line([(x, y), (x + math.cos(a) * 3, y - lift * 0.06 * (1 - 2 * k))], 1.3, 0.95 - 0.75 * k)
        out = c.get()
        yy, xx = np.mgrid[0:h, 0:w]
        if heart:
            out = np.maximum(out, np.clip(1.45 - np.hypot(xx - cx, (yy - cy) / 0.8) / heart, 0, 1) ** 1.3 * min(power + 0.3, 1))
        glow = gaussian_filter(out, 4) * 0.9 + gaussian_filter(out, 13) * 1.5
        sheet.paste(lit(out, glow), (w * f, 0))
    sheet.save(HERE / "bursts.png")


def ground() -> None:
    rng = random.Random(23)
    at = lambda p: (W / 2 + p[0] * FINE, H / 2 + p[1] * SQUASH * FINE)
    seeds = [(gx * 18 + (gy % 2) * 9 + rng.uniform(-7, 7), gy * 17 + rng.uniform(-7, 7)) for gy in range(-7, 8) for gx in range(-7, 8)]
    v = Voronoi(seeds)
    c, edges = Canvas(W, H), Canvas(W, H)

    def crack(a, b, power: float, wide: float) -> None:
        pts = [p for p in broken(rng, a, b, 0.09, 2.5) if math.hypot(*p) < REACH - 0.6]
        if len(pts) > 1:
            c.line([at(p) for p in pts], wide, power)
            edges.line([at(p) for p in pts], wide + 1.0, 1.0)

    for (i, j) in v.ridge_vertices:
        if i < 0 or j < 0:
            continue
        a, b = v.vertices[i], v.vertices[j]
        d = math.hypot((a[0] + b[0]) / 2, (a[1] + b[1]) / 2) / REACH
        if d < 1.05 and rng.random() < 0.88:
            crack(tuple(a), tuple(b), 0.36 + 0.5 * rng.random() * (1 - 0.45 * d), 1.7 - 0.5 * d)
        if d < 1 and rng.random() < 0.4:  # a hair-fine one into the slab
            w = rng.uniform(0, math.tau)
            crack(tuple(a), (a[0] + math.cos(w) * 7, a[1] + math.sin(w) * 7), 0.3, 0.9)
    for i in range(8):  # and some that run out from where the shield struck
        w, p = i * math.tau / 8 + rng.uniform(-0.3, 0.3), (0.0, 0.0)
        for s in range(5):
            w += rng.uniform(-0.5, 0.5)
            q = (p[0] + math.cos(w) * 9, p[1] + math.sin(w) * 9)
            crack(p, q, 1.0 - 0.13 * s, 2.8 - 0.35 * s)
            p = q
    lines = c.get()
    glow = gaussian_filter(lines, 3.5) * 0.9 + gaussian_filter(lines, 11) * 0.85
    r = Canvas(W, H)
    pts = []
    for i in range(0, 721):
        w = math.radians(i / 2)
        far = REACH + 0.7 * math.sin(w * 7 + 1) + 0.6 * math.sin(w * 19) + rng.uniform(-0.3, 0.3)
        pts.append(at((math.cos(w) * far, math.sin(w) * far)))
    for k in range(len(pts) - 1):
        w = math.radians(k / 2)
        r.line(pts[k:k + 2], 2.0, 0.62 + 0.26 * math.sin(w * 5 + 2) + 0.12 * math.sin(w * 13))
    ring = r.get()
    ring = np.maximum(ring, np.clip(gaussian_filter(ring, 4) * 0.8 + gaussian_filter(ring, 12) * 0.9, 0, 0.45))
    Image.fromarray((np.dstack([lines, glow, ring]).clip(0, 1) * 255).astype(np.uint8)).save(HERE / "ground.png")
    # the slabs: each leans its own way, most near the middle; their edges are broken off round
    yy, xx = np.mgrid[0:H, 0:W]
    gx, gy = (xx - W / 2) / FINE, (yy - H / 2) / FINE / SQUASH
    d = np.hypot(gx, gy) / REACH
    slab = cKDTree(seeds).query(np.dstack([gx, gy]).reshape(-1, 2))[1].reshape(H, W)
    lean = np.array([(rng.gauss(0, 1), rng.gauss(0, 1)) for _ in seeds])[slab]
    away = np.dstack([gx, gy]) / np.maximum(np.hypot(gx, gy), 1)[..., None]
    force = np.clip(1.1 - d, 0, 1) ** 1.3
    n = (lean * 0.3 + away * 0.35) * force[..., None]
    cut = edges.get() > 0.35
    far = np.clip(distance_transform_edt(~cut) / 5.0, 0, 1)
    height = gaussian_filter(np.sqrt(1 - (1 - far) ** 2), 0.8)
    height += gaussian_filter(np.random.default_rng(3).normal(0, 1, (H, W)), 1.4) * 0.22  # rough earth
    n[..., 0] -= np.gradient(height, axis=1) * 3.2 * np.clip(1.25 - d, 0, 1)
    n[..., 1] -= np.gradient(height, axis=0) * 3.2 * np.clip(1.25 - d, 0, 1)
    deep = np.clip(gaussian_filter(edges.get(), 0.7) * 1.1, 0, 1) * np.clip(1.3 - d, 0.0, 1)
    deep = np.maximum(deep, np.clip(0.36 - d * 1.9, 0, 1) * 0.9)
    mask = np.clip((1.0 - d) * 12, 0, 1)
    out = np.dstack([0.5 + n[..., 0].clip(-1, 1) / 2 * mask, 0.5 + n[..., 1].clip(-1, 1) / 2 * mask, deep * mask])
    Image.fromarray((out.clip(0, 1) * 255).astype(np.uint8)).save(HERE / "relief.png")


def smoke() -> None:
    n = 128
    sheet = Image.new("RGBA", (n * 4, n))
    yy, xx = np.mgrid[0:n, 0:n].astype(float)
    for i in range(4):
        rng = random.Random(70 + i)
        balls = [(64 + rng.gauss(0, 13), 66 + rng.gauss(0, 11), rng.uniform(14, 25)) for _ in range(17)]
        for x, y, r in list(balls):  # billows on billows
            for _ in range(5):
                w = rng.uniform(0, math.tau)
                balls.append((x + math.cos(w) * r * 0.8, y + math.sin(w) * r * 0.8, r * rng.uniform(0.28, 0.5)))
        z = np.full((n, n), -1.0)
        for x, y, r in balls:
            q = r * r - (xx - x) ** 2 - (yy - y) ** 2
            z = np.maximum(z, np.where(q > 0, np.sqrt(np.maximum(q, 0)) + (24 - math.hypot(x - 64, y - 66)) * 0.4, -1))
        rough = np.random.default_rng(i)
        noise = sum(gaussian_filter(rough.normal(0, 1, (n, n)), s, mode="wrap") * s * k for s, k in ((1.5, 1.6), (3, 2.2), (7, 3.0)))
        soft = gaussian_filter(np.maximum(z, 0) + noise * 1.3 * (z > 0), 1.3)
        nx, ny = -np.gradient(soft, axis=1), -np.gradient(soft, axis=0)
        long = np.sqrt(nx ** 2 + ny ** 2 + 1.0)
        thick = np.clip(gaussian_filter((z > 0).astype(float), 5) * 1.3 - 0.25, 0, 1)
        thick *= np.clip((58 - np.hypot(xx - 64, yy - 64)) / 14, 0, 1)
        grain = np.clip(0.5 + noise * 0.09, 0, 1)
        sheet.paste(Image.fromarray((np.dstack([0.5 + nx / long / 2, 0.5 + ny / long / 2, grain, thick]).clip(0, 1) * 255).astype(np.uint8)), (n * i, 0))
    sheet.save(HERE / "smoke.png")


if __name__ == "__main__":
    bolts()
    bursts()
    ground()
    smoke()
