#!/usr/bin/env python3
"""The forest floor's pictures for game/seasons/ground.gdshader (docs/seasons.md "The ground").

- assets/art/tilesets/forest/ground_noise.png, 256x256, seamless: R soft blobs (flowers, drifts), G how a path's edge wanders,
  B tufts (the ragged last inches of the grass), A slow changes of tone.
- assets/art/seasons/<season>/ground.png, 256x128: grass | bare earth, 128 px each before they repeat, in the colours of that
  season's own tileset.

Run: python3 tools/make_ground_art.py , then --import.
"""
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / "assets/art"
rng = np.random.default_rng(1420)


def waves(n: int, low: float, high: float, fall: float) -> np.ndarray:
    """Seamless noise n x n with features from n/high to n/low px, spread evenly over 0..1."""
    f = np.hypot(*np.meshgrid(np.fft.fftfreq(n) * n, np.fft.fftfreq(n) * n))
    size = np.where((f >= low) & (f <= high), np.maximum(f, 1.0) ** -fall, 0)
    a = np.fft.ifft2(size * np.exp(2j * np.pi * rng.random((n, n)))).real
    return a.ravel().argsort().argsort().reshape(n, n) / (n * n - 1)


def lattice(n: int, cells: int) -> np.ndarray:
    """Value noise: what the shader's flowers and drifts were made with."""
    g = rng.random((cells, cells))
    t = np.arange(n) * cells / n
    i, f = t.astype(int), t % 1
    f = f * f * (3 - 2 * f)
    j = (i + 1) % cells
    a = g[i][:, i] * (1 - f) + g[i][:, j] * f
    b = g[j][:, i] * (1 - f) + g[j][:, j] * f
    return a * (1 - f[:, None]) + b * f[:, None]


def tufts(n: int) -> np.ndarray:
    """Little bunches of blades, standing up: high where a blade is."""
    a = np.zeros((n, n))
    for _ in range(1500):
        x, y = rng.integers(0, n, 2)
        for _ in range(rng.integers(3, 7)):
            bx, tall, lean = x + rng.integers(-3, 4), rng.integers(2, 6), rng.choice([-1, 0, 0, 1])
            v = rng.uniform(0.5, 1.0)
            for k in range(tall):
                px, py = (bx + (lean if k > tall // 2 else 0)) % n, (y - k) % n
                a[py, px] = max(a[py, px], v * (1 - 0.1 * k))
    return np.clip(a * 0.75 + 0.25 * waves(n, 10, 60, 0.6), 0, 1)


def grass(n: int) -> np.ndarray:
    """Which of the ramp's five tones: a soft mat, darker hollows, blades catching the light."""
    base = 1.75 + 1.3 * (waves(n, 3, 22, 0.8) - 0.5) + 0.5 * (rng.random((n, n)) - 0.5)
    lie = waves(n, 2, 7, 1.0)
    for _ in range(1000):
        x, y = rng.integers(0, n, 2)
        up = rng.random() < 0.35 + 0.4 * lie[y, x]
        lean = rng.choice([-1, 0, 1])
        tall = rng.integers(2, 4)
        for k in range(tall):
            base[(y - k) % n, (x + (lean if k == tall - 1 else 0)) % n] = (3.0 + (k == tall - 1) * 0.9) if up else 0.6
        if up:
            base[(y + 1) % n, x] = 0.8
    return np.clip(np.round(base), 0, 4).astype(int)


def earth(n: int) -> np.ndarray:
    base = 1.75 + 1.5 * (waves(n, 2, 14, 1.0) - 0.5) + 0.35 * (rng.random((n, n)) - 0.5)
    for _ in range(260):  # crumbs and little pebbles, each with its shadow
        x, y = rng.integers(0, n, 2)
        w = rng.choice([1, 1, 2, 2, 3])
        for k in range(w):
            base[y, (x + k) % n] = 3.0 + (k == 0 and w > 1)
            base[(y + 1) % n, (x + k) % n] = 0.4
    for _ in range(90):  # scratches
        x, y = rng.integers(0, n, 2)
        for k in range(rng.integers(3, 7)):
            base[(y + k // 3) % n, (x + k) % n] = 0.7
    return np.clip(np.round(base), 0, 4).astype(int)


def tones(tile: np.ndarray, spread: float) -> np.ndarray:
    """Five tones, dark to light, out of a tile's own colours."""
    p = tile.reshape(-1, 3).astype(float)
    p = p[np.argsort(p @ [0.3, 0.59, 0.11])]
    at = [0.03, 0.22, 0.55, 0.88, 0.985]
    r = np.array([p[int(max(q - 0.03, 0) * len(p)):int(min(q + 0.03, 1) * len(p)) + 1].mean(0) for q in at])
    return r[2] + (r - r[2]) * spread


def soil(tile: np.ndarray) -> np.ndarray:
    base = np.median(tile.reshape(-1, 3).astype(float), 0)
    return base * np.array([0.74, 0.90, 1.0, 1.13, 1.5])[:, None]


def main() -> None:
    n = np.stack([lattice(256, 64), waves(256, 3, 26, 1.15), tufts(256), 0.2 + 0.8 * waves(256, 1, 5, 0.8)], -1)  # (the importer paints over colours where A is nearly 0)
    Image.fromarray(np.round(n * 255).astype(np.uint8), "RGBA").save(ART / "tilesets/forest/ground_noise.png")
    g, e = grass(128), earth(128)
    for season in ("spring", "summer", "autumn", "winter", "long_dusk"):
        t = np.array(Image.open(ART / f"seasons/{season}/forest_grass_dirt_16.png").convert("RGB"))
        out = np.concatenate([tones(t[48:64, 0:16], 1.05)[g], soil(t[16:32, 32:48])[e]], 1)
        Image.fromarray(np.round(out).clip(0, 255).astype(np.uint8)).save(ART / f"seasons/{season}/ground.png")


if __name__ == "__main__":
    main()
