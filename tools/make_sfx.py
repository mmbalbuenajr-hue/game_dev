#!/usr/bin/env python3
"""Synthesizes the foliage sound effects into assets/audio/sfx/ (mono 16-bit WAV, 44.1 kHz).

Every sound is built from shaped noise, so it is deterministic (fixed seeds) and easy to retune:
  grass_rustle_N   quick swish of blades brushing past (ground cover, tufts)
  leaves_rustle_N  fuller, lower rustle of leafy plants (bushes, ferns, shrubs)
  twig_snap_N      brittle crack + small cracks + dry twig crackle (twig shrubs, dead bushes, brambles)
  tree_bump_N      dull trunk thud + leaves shaking overhead (bumping a tree)
  trunk_knock_N    hollow knock of a dead, leafless trunk

Run:  python3 tools/make_sfx.py
"""
from pathlib import Path

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

RATE = 44100
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio" / "sfx"


def band(x: np.ndarray, lo: float, hi: float, order: int = 4) -> np.ndarray:
    sos = butter(order, [lo, hi], btype="bandpass", fs=RATE, output="sos")
    return sosfilt(sos, x)


def highpass(x: np.ndarray, f: float) -> np.ndarray:
    return sosfilt(butter(2, f, btype="highpass", fs=RATE, output="sos"), x)


def lowpass(x: np.ndarray, f: float) -> np.ndarray:
    return sosfilt(butter(2, f, btype="lowpass", fs=RATE, output="sos"), x)


def t_axis(seconds: float) -> np.ndarray:
    return np.arange(int(seconds * RATE)) / RATE


def grains(rng: np.random.Generator, seconds: float, count: int, length: tuple[float, float],
           where: callable, amp: tuple[float, float]) -> np.ndarray:
    """Sum of tiny decaying noise bursts: each one a blade or leaf brushing past."""
    out = np.zeros(int(seconds * RATE))
    for _ in range(count):
        start = int(where(rng) * RATE)
        n = int(rng.uniform(*length) * RATE)
        if start + n >= out.size:
            continue
        env = np.exp(-np.linspace(0, rng.uniform(4, 8), n))
        env[: min(40, n)] *= np.linspace(0, 1, min(40, n))
        out[start:start + n] += rng.normal(0, 1, n) * env * rng.uniform(*amp)
    return out


def swish(rng: np.random.Generator, seconds: float, attack: float, lo: float, hi: float) -> np.ndarray:
    t = t_axis(seconds)
    env = np.minimum(t / attack, 1.0) * np.exp(-np.maximum(t - attack, 0) / (seconds * 0.28))
    return band(rng.normal(0, 1, t.size), lo, hi) * env


def finish(x: np.ndarray, peak: float = 0.7) -> np.ndarray:
    x = x - np.mean(x)
    fade = int(0.003 * RATE)
    x[:fade] *= np.linspace(0, 1, fade)
    x[-fade * 4:] *= np.linspace(1, 0, fade * 4)
    return x / (np.max(np.abs(x)) + 1e-9) * peak


def grass_rustle(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    dur = rng.uniform(0.28, 0.38)
    g = grains(rng, dur, 70, (0.006, 0.022), lambda r: abs(r.normal(0.07, 0.06)), (0.3, 1.0))
    x = band(g, 2500, 9500) + 0.55 * swish(rng, dur, 0.035, 1800, 7000)
    return finish(x, 0.6)


def leaves_rustle(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    dur = rng.uniform(0.45, 0.6)
    g = grains(rng, dur, 140, (0.008, 0.035), lambda r: abs(r.normal(0.12, 0.1)), (0.2, 1.0))
    crinkle = grains(rng, dur, 25, (0.002, 0.005), lambda r: r.uniform(0.0, dur * 0.7), (0.5, 1.2))
    x = band(g, 900, 6000) + 0.35 * highpass(crinkle, 3000) + 0.6 * swish(rng, dur, 0.05, 700, 4500)
    return finish(x, 0.65)


def woody_crack(rng: np.random.Generator, n: int, strength: float) -> np.ndarray:
    """A sharp click with the short ring of dry wood."""
    t = np.arange(n) / RATE
    click = rng.normal(0, 1, n) * np.exp(-t / 0.0015)
    body = np.zeros(n)
    for f in (rng.uniform(650, 1100), rng.uniform(1600, 2400), rng.uniform(2800, 3800)):
        body += np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28)) * np.exp(-t / rng.uniform(0.004, 0.011))
    body *= 1.0 + 0.6 * rng.normal(0, 1, n)  # roughen: dry wood, not a bell
    return (highpass(click, 1200) * 1.2 + body * 0.3) * strength


def twig_snap(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    dur = rng.uniform(0.26, 0.34)
    x = np.zeros(int(dur * RATE))
    cracks = [(0.012, 1.0)] + [(rng.uniform(0.03, 0.14), rng.uniform(0.25, 0.55)) for _ in range(rng.integers(1, 4))]
    for at, strength in cracks:
        s = int(at * RATE)
        n = min(int(0.08 * RATE), x.size - s)
        x[s:s + n] += woody_crack(rng, n, strength)
    crackle = grains(rng, dur, 30, (0.001, 0.004), lambda r: r.uniform(0.02, dur * 0.8), (0.1, 0.45))
    x += highpass(crackle, 2500) + 0.25 * swish(rng, dur, 0.02, 2000, 8000)
    return finish(x, 0.7)


def tree_bump(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    dur = 0.75
    t = t_axis(dur)
    f0 = rng.uniform(85, 115)
    freq = f0 * (1 + 0.6 * np.exp(-t / 0.02))
    thud = np.sin(2 * np.pi * np.cumsum(freq) / RATE) * np.exp(-t / 0.07)
    knock = lowpass(rng.normal(0, 1, t.size) * np.exp(-t / 0.01), 900)
    leaves = np.zeros_like(t)
    lv = leaves_rustle(seed + 100)
    s = int(0.04 * RATE)
    leaves[s:s + lv.size] = lv[: t.size - s]
    x = thud * 0.9 + knock * 0.5 + leaves * 0.55
    return finish(x, 0.7)


def trunk_knock(seed: int) -> np.ndarray:
    """A dead, leafless trunk: hollow knock and a little dry creak, no leaves."""
    rng = np.random.default_rng(seed)
    dur = 0.35
    t = t_axis(dur)
    f0 = rng.uniform(140, 190)
    thud = np.sin(2 * np.pi * np.cumsum(f0 * (1 + 0.4 * np.exp(-t / 0.015))) / RATE) * np.exp(-t / 0.05)
    hollow = band(rng.normal(0, 1, t.size), 300, 1400) * np.exp(-t / 0.03)
    crackle = highpass(grains(rng, dur, 10, (0.001, 0.003), lambda r: r.uniform(0.02, 0.2), (0.1, 0.3)), 2500)
    return finish(thud + 0.6 * hollow + crackle, 0.7)


SETS = {
    "grass_rustle": (grass_rustle, 5),
    "leaves_rustle": (leaves_rustle, 4),
    "twig_snap": (twig_snap, 4),
    "tree_bump": (tree_bump, 3),
    "trunk_knock": (trunk_knock, 3),
}


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (make, count) in SETS.items():
        for i in range(count):
            data = make(1000 * (list(SETS).index(name) + 1) + i)
            path = OUT / f"{name}_{i + 1}.wav"
            wavfile.write(path, RATE, (data * 32767).astype(np.int16))
            print(f"{path.relative_to(OUT.parent.parent.parent)}  {data.size / RATE:.2f}s")


if __name__ == "__main__":
    main()
