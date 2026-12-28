#!/usr/bin/env python3
"""The bard's lute (assets/audio/music/lute_merry.ogg, lute_slow.ogg): two short tunes of our own, plucked strings worked out by the
Karplus-Strong method. Loops. Run it again after changing a tune (needs ffmpeg)."""
import subprocess
from pathlib import Path
import numpy as np
from scipy.io import wavfile

RATE = 44100
OUT = Path(__file__).resolve().parent.parent / "assets/audio/music"
N = {n: i for i, n in enumerate(("C", "c", "D", "d", "E", "F", "f", "G", "g", "A", "a", "B"))}


def hz(note):
    return 440.0 * 2 ** ((N[note[0]] - 9) / 12 + int(note[1]) - 4)


def pluck(f, seconds, rng, bright):
    n = int(seconds * RATE)
    size = max(int(RATE / f), 2)
    buf = rng.uniform(-1, 1, size)
    for _ in range(3 - bright):
        buf = (buf + np.roll(buf, 1)) / 2
    out = np.empty(n)
    # block by block: each pass of the string is the one before, a little softer
    done = 0
    while done < n:
        m = min(size, n - done)
        out[done:done + m] = buf[:m]
        done += m
        buf = 0.4985 * (buf + np.roll(buf, 1))
    t = np.arange(n) / RATE
    return out * np.minimum(1, (seconds - t) / 0.05)


def tune(name, beat, melody, bass, seed):
    rng = np.random.default_rng(seed)
    beats = sum(d for _, d in melody)
    total = int(beats * beat * RATE)
    mix = np.zeros(total)
    for line, loud, bright in ((melody, 0.8, 2), (bass, 0.55, 1)):
        at = 0.0
        for notes, d in line:
            for k, note in enumerate(notes.split("+")):
                if note != "-":
                    s = pluck(hz(note), min(max(d * beat * 1.8, 0.5), 2.6), rng, bright)
                    i = int((at * beat + k * 0.018 + rng.uniform(0, 0.006)) * RATE)
                    idx = (np.arange(s.size) + i) % total  # what still sounds at the end sounds on at the start
                    np.add.at(mix, idx, s * loud * rng.uniform(0.85, 1.0))
            at += d
        assert abs(at - beats) < 1e-6, (name, at, beats)
    body = np.convolve(mix, np.hanning(9) / np.hanning(9).sum(), "same") * 0.6 + mix * 0.4
    body = body / np.abs(body).max() * 0.62
    wav = Path("/tmp/%s.wav" % name)
    wavfile.write(wav, RATE, (body * 32767).astype(np.int16))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(wav), "-c:a", "libvorbis", "-q:a", "3", str(OUT / (name + ".ogg"))], check=True)
    print(name, round(beats * beat, 1), "s")


def read(text):
    return [(w.split(":")[0], float(w.split(":")[1])) for w in text.split()]


# a round dance in D Dorian, six to the bar
MERRY = read("D4:1 F4:.5 A4:1 G4:.5  F4:1 E4:.5 D4:1 C4:.5  D4:1 E4:.5 F4:1 G4:.5  A4:2 A4:1 "
             "C5:1 B4:.5 A4:1 G4:.5  A4:1 F4:.5 D4:1 F4:.5  E4:1 F4:.5 E4:1 C4:.5  D4:2.5 -:.5 "
             "A4:1 A4:.5 D5:1 C5:.5  B4:1 G4:.5 A4:1 F4:.5  G4:1 G4:.5 C5:1 B4:.5  A4:2 F4:1 "
             "D5:1 C5:.5 A4:1 G4:.5  F4:.5 G4:.5 A4:.5 G4:1 E4:.5  F4:1 E4:.5 C4:1 E4:.5  D4:2.5 -:.5")
MERRY_B = read("D3+A3:1.5 A3:1.5  D3:1.5 C3+G3:1.5  D3+A3:1.5 C3:1.5  D3+A3:1.5 A3:1.5 "
               "F3+C4:1.5 C3:1.5  D3+A3:1.5 D3:1.5  C3+G3:1.5 C3:1.5  D3+A3:3 "
               "D3+A3:1.5 D3:1.5  G3:1.5 D3+A3:1.5  C3+G3:1.5 C3:1.5  D3+A3:1.5 F3:1.5 "
               "D3+A3:1.5 F3:1.5  F3+C4:1.5 C3+G3:1.5  F3:1.5 C3+G3:1.5  D3+A3:3")
# an old slow song in A minor
SLOW = read("A3:1 C4:1 E4:1 D4:2 C4:1  B3:1 C4:1 D4:1 E4:3  G4:1 E4:1 D4:1 C4:2 D4:1  B3:3 -:3 "
            "A4:1 G4:1 E4:1 G4:2 E4:1  D4:1 C4:1 D4:1 E4:3  C4:1 B3:1 A3:1 B3:2 g3:1  A3:4 -:2")
SLOW_B = read("A2+E3:3 D3+A3:3  G2+D3:3 C3+G3:3  C3+G3:3 F2+C3:3  E2+B2:3 E3:3 "
              "A2+E3:3 C3+G3:3  D3+A3:3 C3+G3:3  F2+C3:3 E2+B2:3  A2+E3:4 A2:2")
tune("lute_merry", 0.27, MERRY, MERRY_B, 3)
tune("lute_slow", 0.46, SLOW, SLOW_B, 5)
