#!/usr/bin/env python3
"""Synthesizes the weather sounds into assets/audio/weather/ (deterministic, fixed seeds).

  rain_light.ogg   seamless 12 s loop: soft hiss of drizzle with sparse drops pattering
  rain_heavy.ogg   seamless 12 s loop: dense downpour, low roar, many drops
  wind.ogg         seamless 12 s loop: a blizzard howling in long gusts
  thunder_N.ogg    thunder claps: a sharp crack and a long rolling rumble (1, 2), or a distant
                   rumble without a crack (3, 4)

Each sound is written as WAV, then encoded to Ogg Vorbis with ffmpeg (the game loops them).
Run: python3 tools/make_weather_sfx.py
"""
from pathlib import Path
import subprocess

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

RATE = 44100
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio" / "weather"


def band(x: np.ndarray, lo: float, hi: float, order: int = 4) -> np.ndarray:
    return sosfilt(butter(order, [lo, hi], btype="bandpass", fs=RATE, output="sos"), x)


def lowpass(x: np.ndarray, f: float, order: int = 2) -> np.ndarray:
    return sosfilt(butter(order, f, btype="lowpass", fs=RATE, output="sos"), x)


def highpass(x: np.ndarray, f: float, order: int = 2) -> np.ndarray:
    return sosfilt(butter(order, f, btype="highpass", fs=RATE, output="sos"), x)


def drops(rng: np.random.Generator, n: int, per_second: float, lo: float, hi: float) -> np.ndarray:
    """Pattering: many tiny filtered ticks at random times and loudness."""
    out = np.zeros(n)
    count = int(per_second * n / RATE)
    for _ in range(count):
        at = rng.integers(0, n - 2000)
        length = rng.integers(200, 900)
        env = np.exp(-np.linspace(0, 7, length))
        tick = rng.standard_normal(length) * env * rng.uniform(0.2, 1.0)
        out[at:at + length] += tick
    return band(out, lo, hi)


def loop(x: np.ndarray, fade: float = 1.5) -> np.ndarray:
    """Makes x loop seamlessly: its last `fade` seconds are crossfaded into its start."""
    f = int(fade * RATE)
    body = x[:-f].copy()
    ramp = np.linspace(0.0, 1.0, f)
    body[:f] = body[:f] * ramp + x[-f:] * (1.0 - ramp)
    return body


def norm(x: np.ndarray, peak: float) -> np.ndarray:
    return x / (np.max(np.abs(x)) + 1e-9) * peak


def rain_light(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    n = int(13.5 * RATE)
    hiss = band(rng.standard_normal(n), 1500, 9000) * 0.35
    hiss *= 1.0 + 0.15 * np.sin(np.linspace(0, 2 * np.pi * 3, n))  # gentle gusts
    pat = drops(rng, n, 70, 1800, 7000) * 1.6
    return norm(loop(hiss + pat), 0.42)


def rain_heavy(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    n = int(13.5 * RATE)
    roar = band(rng.standard_normal(n), 250, 11000) * 0.8
    low = lowpass(rng.standard_normal(n), 220) * 1.2
    gust = 1.0 + 0.25 * np.sin(np.linspace(0, 2 * np.pi * 2, n)) + 0.1 * np.sin(np.linspace(0, 2 * np.pi * 7, n))
    pat = drops(rng, n, 380, 1200, 8000) * 1.3
    return norm(loop((roar + low) * gust + pat), 0.62)


def wind(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    n = int(13.5 * RATE)
    t = np.linspace(0, 2 * np.pi, n)
    gust = 0.55 + 0.3 * np.sin(t * 2) + 0.15 * np.sin(t * 5 + 1.0)
    body = band(rng.standard_normal(n), 90, 700, 2)
    out = body * gust
    for lo, hi, k, amp in ((420, 500, 3, 1.5), (640, 720, 4, 1.1), (300, 350, 2, 1.4)):  # the whistle round the corners
        out += band(rng.standard_normal(n), lo, hi, 2) * amp * np.clip(np.sin(t * k + lo), 0, 1) ** 2
    out += band(rng.standard_normal(n), 2500, 7000) * 0.12 * gust
    return norm(loop(out), 0.5)


def thunder(seed: int, crack: bool) -> np.ndarray:
    rng = np.random.default_rng(seed)
    seconds = 6.5 if crack else 5.5
    n = int(seconds * RATE)
    t = np.arange(n) / RATE
    rumble = lowpass(np.cumsum(rng.standard_normal(n)) * 0.02, 140, 3)
    rumble = highpass(rumble, 25)
    # A few rolling swells that fade out.
    env = np.zeros(n)
    for _ in range(4 if crack else 3):
        c = rng.uniform(0.3, seconds * 0.6)
        w = rng.uniform(0.4, 1.4)
        env += rng.uniform(0.4, 1.0) * np.exp(-((t - c) / w) ** 2)
    env += np.exp(-t / 2.2) * (0.9 if crack else 0.4)
    env *= np.minimum(1.0, t / 0.08) * np.exp(-t / (seconds * 0.45))
    x = norm(rumble * env, 0.8 if crack else 0.5)
    if crack:
        m = int(0.35 * RATE)
        burst = highpass(rng.standard_normal(m), 900) * np.exp(-np.linspace(0, 9, m))
        burst += band(rng.standard_normal(m), 150, 1200) * np.exp(-np.linspace(0, 5, m)) * 0.8
        x[:m] += norm(burst, 0.75)
    fade = int(0.3 * RATE)
    x[-fade:] *= np.linspace(1, 0, fade)
    return np.clip(x, -0.98, 0.98)


def write_ogg(name: str, data: np.ndarray) -> None:
    wav = OUT / f"{name}.wav"
    wavfile.write(wav, RATE, (data * 32767).astype(np.int16))
    ogg = OUT / f"{name}.ogg"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(wav), "-c:a", "libvorbis", "-q:a", "4", str(ogg)], check=True)
    wav.unlink()
    print(ogg.relative_to(OUT.parent.parent.parent), f"{data.size / RATE:.1f}s")


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    write_ogg("rain_light", rain_light(5001))
    write_ogg("rain_heavy", rain_heavy(5002))
    write_ogg("wind", wind(5003))
    for i, crack in enumerate([True, True, False, False]):
        write_ogg(f"thunder_{i + 1}", thunder(5100 + i, crack))


if __name__ == "__main__":
    main()
