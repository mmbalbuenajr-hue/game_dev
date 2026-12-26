#!/usr/bin/env python3
"""Synthesizes the river's sounds (fixed seeds): assets/audio/water/river.ogg, a seamless 10 s loop of running water (a low
rush, a brighter babble that comes and goes, bubbles), rapids.ogg (water breaking on stones),
assets/audio/sfx/swim_stroke_N.wav, an arm drawn through water, and the river birds' voices (duck_quack, heron_call, kingfisher_call).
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


def rapids() -> np.ndarray:
    """Water breaking on stones: brighter than the river, all babble and slaps; a seamless 8 s loop."""
    rng = np.random.default_rng(72)
    n, over = 8 * RATE, RATE
    t = np.arange(n + over) / RATE
    x = 0.20 * band(rng.normal(0, 1, t.size), 350, 1100)
    for low, high, gain, beat in ((900, 2300, 0.34, 0.9), (2200, 5200, 0.22, 1.7), (500, 1300, 0.3, 0.6)):
        sway = np.interp(t, np.arange(0, t[-1] + beat, beat), rng.uniform(0.25, 1.0, len(np.arange(0, t[-1] + beat, beat))))
        x += gain * band(rng.normal(0, 1, t.size), low, high) * sway
    for _ in range(900):
        at, d = rng.integers(0, t.size - 3000), int(rng.uniform(0.008, 0.035) * RATE)
        tc = np.arange(d) / RATE
        f = rng.uniform(520, 2100) * (1 + rng.uniform(0.1, 0.7) * tc / tc[-1])
        x[at:at + d] += np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.sin(np.pi * tc / tc[-1]) ** 2 * rng.uniform(0.03, 0.16)
    ramp = np.linspace(0, 1, over)
    x[:over] = x[:over] * np.sqrt(ramp) + x[n:] * np.sqrt(1 - ramp)
    x = x[:n]
    return x / np.abs(x).max() * 0.55


def voice(rng, t: np.ndarray, f: np.ndarray, harmonics: list, rough: float) -> np.ndarray:
    phase = 2 * np.pi * np.cumsum(f * (1 + rough * band(rng.normal(0, 1, t.size), 30, 160))) / RATE
    return sum(g * np.sin((i + 1) * phase) for i, g in enumerate(harmonics))


def duck_quack(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    out = np.zeros(int(RATE * 1.1))
    at, loud = 0.0, 1.0
    for _ in range(rng.integers(2, 5)):
        d = rng.uniform(0.13, 0.19)
        t = np.arange(int(d * RATE)) / RATE
        f = rng.uniform(235, 275) * (1.12 - 0.28 * t / d)
        x = voice(rng, t, f, [0.2, 0.5, 0.9, 1.0, 0.85, 0.6, 0.5, 0.35, 0.25, 0.15], 0.05)
        x = band(x, 500, 3200) * np.minimum(t / 0.012, 1) * np.minimum((d - t) / 0.05, 1)
        i = int(at * RATE)
        out[i:i + x.size] += x[:out.size - i] * loud
        at += d + rng.uniform(0.05, 0.1)
        loud *= 0.8
    return finish(out, 0.3)


def heron_call(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    d = rng.uniform(0.42, 0.55)
    t = np.arange(int(d * RATE)) / RATE
    x = voice(rng, t, rng.uniform(290, 330) * (1.1 - 0.35 * t / d), [0.4, 0.8, 1.0, 0.9, 0.7, 0.6, 0.4, 0.3], 0.22)
    x = band(x + 0.5 * band(rng.normal(0, 1, t.size), 700, 2600), 380, 3800) * np.minimum(t / 0.02, 1) * np.minimum((d - t) / 0.12, 1)
    return finish(x, 0.3)


def kingfisher_call(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    out = np.zeros(int(RATE * 0.8))
    at = 0.0
    for _ in range(rng.integers(2, 4)):
        d = rng.uniform(0.09, 0.13)
        t = np.arange(int(d * RATE)) / RATE
        x = np.sin(2 * np.pi * np.cumsum(rng.uniform(4700, 5200) * (1.06 - 0.12 * t / d)) / RATE) * np.sin(np.pi * t / d) ** 0.7
        i = int(at * RATE)
        out[i:i + x.size] += x
        at += d + rng.uniform(0.07, 0.12)
    return finish(out, 0.16)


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
    wavfile.write("/tmp/rapids.wav", RATE, (rapids() * 32767).astype(np.int16))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", "/tmp/rapids.wav", "-c:a", "libvorbis", "-q:a", "3", str(ROOT / "water/rapids.ogg")], check=True)
    for name, make in (("duck_quack", duck_quack), ("heron_call", heron_call), ("kingfisher_call", kingfisher_call)):
        for i in range(3):
            wavfile.write(ROOT / f"sfx/{name}_{i + 1}.wav", RATE, (make(8200 + i) * 32767).astype(np.int16))
    for i in range(4):
        wavfile.write(ROOT / f"sfx/swim_stroke_{i + 1}.wav", RATE, (swim_stroke(8100 + i) * 32767).astype(np.int16))
