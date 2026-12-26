#!/usr/bin/env python3
"""Synthesizes the river's sounds (fixed seeds): assets/audio/water/river.ogg, a seamless 10 s loop of running water (a low
rush, a brighter babble that comes and goes, bubbles), and assets/audio/sfx/swim_stroke_N.wav, an arm drawn through water.
Run: python3 tools/make_water_sfx.py"""
from pathlib import Path
import subprocess
import numpy as np
from scipy.io import wavfile
from make_sfx import RATE, band, finish, grains, t_axis

ROOT = Path(__file__).resolve().parent.parent / "assets/audio"


def river() -> np.ndarray:
    rng = np.random.default_rng(71)
    n, over = 10 * RATE, RATE
    t = np.arange(n + over) / RATE
    slow = 0.75 + 0.25 * np.sin(2 * np.pi * t / 5.0 + 1.0)
    x = 0.55 * band(rng.normal(0, 1, t.size), 160, 620)
    x += 0.34 * band(rng.normal(0, 1, t.size), 700, 2400) * slow
    x += 0.10 * band(rng.normal(0, 1, t.size), 2600, 7000) * (1.5 - slow)
    for _ in range(520):  # bubbles
        at, d = rng.integers(0, t.size - 4000), int(rng.uniform(0.012, 0.05) * RATE)
        tc = np.arange(d) / RATE
        f = rng.uniform(380, 1250) * (1 + rng.uniform(0.2, 0.9) * tc / tc[-1])
        x[at:at + d] += np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.sin(np.pi * tc / tc[-1]) ** 2 * rng.uniform(0.02, 0.13)
    ramp = np.linspace(0, 1, over)
    x[:over] = x[:over] * np.sqrt(ramp) + x[n:] * np.sqrt(1 - ramp)
    x = x[:n]
    return x / np.abs(x).max() * 0.6


def swim_stroke(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    t = t_axis(0.6)
    env = np.minimum(t / 0.09, 1.0) * np.exp(-np.maximum(t - 0.09, 0) / 0.14)
    x = band(rng.normal(0, 1, t.size), rng.uniform(260, 340), rng.uniform(1300, 1700)) * env
    s = band(grains(rng, 0.35, 26, (0.001, 0.004), lambda r: r.uniform(0.1, 0.5), (0.02, 0.3)), 1800, 7000)
    x[:s.size] += 0.5 * s
    return finish(x, 0.34)


if __name__ == "__main__":
    (ROOT / "water").mkdir(exist_ok=True)
    wavfile.write("/tmp/river.wav", RATE, (river() * 32767).astype(np.int16))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", "/tmp/river.wav", "-c:a", "libvorbis", "-q:a", "3", str(ROOT / "water/river.ogg")], check=True)
    for i in range(4):
        wavfile.write(ROOT / f"sfx/swim_stroke_{i + 1}.wav", RATE, (swim_stroke(8100 + i) * 32767).astype(np.int16))
