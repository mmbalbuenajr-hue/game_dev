#!/usr/bin/env python3
"""Turns a generated soundtrack (any file ffmpeg reads, e.g. an OpenArt .mp4) into a seamless,
loudness-matched OGG loop for Godot.

  python3 tools/make_music_loop.py IN OUT.ogg [--start 2.0] [--xfade 1.5] [--lufs -18]

How: skips the first --start seconds (model fade-ins), picks the loop end in the last 40% of the
track whose harmony (chroma) best matches the loop start, then crossfades the end of the loop into
the audio just before the start, so playing the file on repeat has no click or jump. Finally
normalizes loudness (EBU R128) and encodes OGG Vorbis.
"""
import argparse
import subprocess
import tempfile
from pathlib import Path

import numpy as np
from scipy.io import wavfile
from scipy.signal import stft

RATE = 44100


def decode(path: str) -> np.ndarray:
    with tempfile.TemporaryDirectory() as d:
        wav = Path(d) / "in.wav"
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", path, "-vn", "-ac", "2", "-ar", str(RATE), str(wav)],
                       check=True)
        _, x = wavfile.read(wav)
    return x.astype(np.float64) / 32768.0


def chroma(mono: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    f, t, z = stft(mono, RATE, nperseg=8192, noverlap=8192 - 2048)
    mag = np.abs(z)
    keep = (f > 60) & (f < 4000)
    pitch_class = np.round(12 * np.log2(f[keep] / 440.0)).astype(int) % 12
    c = np.zeros((12, mag.shape[1]))
    for pc in range(12):
        c[pc] = mag[keep][pitch_class == pc].sum(axis=0)
    c /= np.linalg.norm(c, axis=0, keepdims=True) + 1e-9
    return t, c


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("src")
    ap.add_argument("dst")
    ap.add_argument("--start", type=float, default=2.0)
    ap.add_argument("--xfade", type=float, default=1.5)
    ap.add_argument("--lufs", type=float, default=-18.0)
    a = ap.parse_args()

    x = decode(a.src)
    mono = x.mean(axis=1)
    t, c = chroma(mono)
    dur = len(mono) / RATE
    s_frames = (t >= a.start) & (t < a.start + 2.0) # the two seconds after the loop start
    ref = c[:, s_frames]
    best, best_end = -1.0, dur - 0.5
    for i, te in enumerate(t):
        if te < dur * 0.6 or te > dur - 0.3 - 2.0:
            continue
        win = c[:, i:i + ref.shape[1]]
        if win.shape[1] < ref.shape[1]:
            continue
        score = float(np.mean(np.sum(win * ref, axis=0)))
        if score > best:
            best, best_end = score, te
    start, end = int(a.start * RATE), int(best_end * RATE)
    xf = int(a.xfade * RATE)
    body = x[start:end].copy()
    fade = np.linspace(0.0, 1.0, xf)[:, None]
    fade = np.sin(fade * np.pi / 2) ** 2 # equal-power-ish
    body[-xf:] = body[-xf:] * (1 - fade) + x[start - xf:start] * fade
    print(f"loop {a.start:.2f}s -> {best_end:.2f}s ({(end - start) / RATE:.1f}s), harmony match {best:.2f}")

    with tempfile.TemporaryDirectory() as d:
        wav = Path(d) / "loop.wav"
        wavfile.write(wav, RATE, (np.clip(body, -1, 1) * 32767).astype(np.int16))
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(wav),
                        "-af", f"loudnorm=I={a.lufs}:TP=-1.5:LRA=11",
                        "-ar", str(RATE), "-c:a", "libvorbis", "-q:a", "5", a.dst], check=True)


if __name__ == "__main__":
    main()
