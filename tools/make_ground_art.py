#!/usr/bin/env python3
"""The forest floor's pictures for game/seasons/ground.gdshader (docs/seasons.md "The ground").

- assets/art/tilesets/forest/ground_noise.png, 256x256, seamless: R soft blobs (flowers, drifts), G how a path's edge wanders,
  B tufts (the ragged last inches of the grass), A slow changes of tone.
- assets/art/seasons/<season>/ground.png, 512x128: turf | bare earth | moss | old leaves, 128 px each before they repeat, in the colours of that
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


def quilt(sample: np.ndarray, n: int, block: int = 26, lap: int = 8) -> np.ndarray:
    """A seamless n x n floor sewn together from patches of a picture, each seam along the line where the two differ least."""
    h, w = sample.shape[:2]
    step = block - lap
    count = round(n / step)
    at = np.round(np.arange(count) * n / count).astype(int)
    out, done = np.zeros((n, n, 3)), np.zeros((n, n), bool)
    grey = sample.mean(-1)
    for y in at:
        for x in at:
            ys, xs = (y + np.arange(block)) % n, (x + np.arange(block)) % n
            there, was = done[np.ix_(ys, xs)], out[np.ix_(ys, xs)]
            tries = [(rng.integers(0, h - block), rng.integers(0, w - block)) for _ in range(160)]
            cost = [((sample[a:a + block, b:b + block] - was) ** 2)[there].sum() + 1e-3 * grey[a, b] for a, b in tries]
            a, b = tries[int(np.argmin(cost))]
            new = sample[a:a + block, b:b + block]
            use = np.ones((block, block), bool)
            if there.any():
                d = ((new - was) ** 2).sum(-1)
                for side in range(4):  # left, top, right, bottom: where something lies already
                    dd, tt = np.rot90(d, side), np.rot90(there, side)
                    if not tt[:, :lap].all():
                        continue
                    e = dd[:, :lap].copy()
                    for i in range(1, block):
                        p = np.pad(e[i - 1], 1, constant_values=1e18)
                        e[i] += np.minimum(np.minimum(p[:-2], p[1:-1]), p[2:])
                    cut = np.zeros(block, int)
                    cut[-1] = int(e[-1].argmin())
                    for i in range(block - 2, -1, -1):
                        lo = max(cut[i + 1] - 1, 0)
                        cut[i] = lo + int(e[i, lo:cut[i + 1] + 2].argmin())
                    keep = np.arange(block)[None] < cut[:, None]
                    use &= ~np.rot90(keep, -side)
            use |= ~there
            block_ = was.copy()
            block_[use] = new[use]
            out[np.ix_(ys, xs)] = block_
            done[np.ix_(ys, xs)] = True
    return out


def floors(n: int) -> list[np.ndarray]:
    """Turf, bare earth, moss, old leaves: made with OpenArt (forest/source/grounds.png), here at the size they are beside the knight."""
    im = Image.open(ART / "environment/forest/source/grounds.png").convert("RGB")
    out = []
    for i, k in enumerate((128, 140, 110, 62)):
        x, y = i % 2 * 680, i // 2 * 680
        part = im.crop((x + 6, y + 6, x + 674, y + 674)).resize((k, k), Image.BOX)
        out.append(quilt(np.asarray(part).astype(float), n))
    return out


def level(a: np.ndarray, steps: int, calm: float) -> np.ndarray:
    """How light each pixel is, 0..1 in `steps`, `calm` drawing it to the middle; no part lighter than another."""
    g = a @ np.array([0.3, 0.59, 0.11])
    f = np.fft.fft2(g)
    m = np.hypot(*np.meshgrid(np.fft.fftfreq(len(g)) * len(g), np.fft.fftfreq(len(g)) * len(g)))
    g = np.fft.ifft2(np.where((m > 0) & (m < 4), 0, f)).real
    lo, hi = np.percentile(g, [1, 99])
    t = np.clip((g - lo) / (hi - lo), 0, 1)
    return np.round((0.5 + (t - 0.5) * calm) * (steps - 1)) / (steps - 1)


def along(t: np.ndarray, ramp: np.ndarray) -> np.ndarray:
    x = t * (len(ramp) - 1)
    i = np.minimum(x.astype(int), len(ramp) - 2)
    return ramp[i] + (ramp[i + 1] - ramp[i]) * (x - i)[..., None]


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


# Grass and trodden earth, dark to light (Manny: not gloomy; measured beside Stoneshard: olive-tan earth of middle brightness, warm yellowed greens).
DAYLIGHT = {
    "spring": ("3a4526 4e5c30 65733c 7f8a48 a0a65e", "4c3e2c 604f39 736147 806e53 97866a"),
    "summer": ("3f4524 565c2e 6f7139 8a8744 aaa15c", "514130 66543b 7a674a 887557 9f8d6d"),
    "autumn": ("463a20 625028 7f6834 9c8140 b99c57", "48392b 5b4836 6d5841 7b664d 937d61"),
}


def main() -> None:
    n = np.stack([lattice(256, 64), waves(256, 3, 26, 1.15), tufts(256), 0.2 + 0.8 * waves(256, 1, 5, 0.8)], -1)  # (the importer paints over colours where A is nearly 0)
    Image.fromarray(np.round(n * 255).astype(np.uint8), "RGBA").save(ART / "tilesets/forest/ground_noise.png")
    turf, earth, moss, litter = floors(128)
    for season in ("spring", "summer", "autumn", "winter", "long_dusk"):
        t = np.array(Image.open(ART / f"seasons/{season}/forest_grass_dirt_16.png").convert("RGB"))
        green, bare = tones(t[48:64, 0:16], 1.25), soil(t[16:32, 32:48])
        if season in DAYLIGHT:  # (winter and The Long Dusk keep their own)
            green, bare = (np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in cs.split()], float) for cs in DAYLIGHT[season])
        calm = 0.45 if season == "winter" else 0.9
        a = along(level(turf, 12, calm), green)
        b = along(level(earth, 12, calm), bare)
        soft = green * np.array({"spring": (0.94, 1.04, 0.84), "summer": (0.98, 0.99, 0.82), "autumn": (0.82, 0.98, 0.72), "winter": (1, 1, 1), "long_dusk": (0.86, 0.96, 1.12)}[season])
        c = along(level(moss, 12, calm), soft)
        if season in DAYLIGHT:
            c = (c * 0.8 + c.mean(-1, keepdims=True) * 0.2) * 0.84
        d = litter * {"spring": 0.80, "summer": 0.74, "autumn": 1.12, "winter": 0.8, "long_dusk": 0.62}[season]
        if season == "long_dusk":
            d = d.mean(-1, keepdims=True) * np.array([0.95, 0.82, 1.15])
        if season == "winter":  # only a hint of them under the snow
            d = a * 0.86 + d * 0.14
        elif season != "autumn":  # last year's, going to earth
            d = d * 0.34 + b * 0.66 * 0.96
        out = Image.fromarray(np.round(np.concatenate([a, b, c, d], 1)).clip(0, 255).astype(np.uint8))
        out = out.quantize(72, Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
        out.save(ART / f"seasons/{season}/ground.png")


if __name__ == "__main__":
    main()
