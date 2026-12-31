#!/usr/bin/env python3
"""The voices of the other peoples of the forest (docs/factions.md), made like make_sfx.py's: <people>_snarl, _roar, _die and the noises of their great ones
-> assets/audio/sfx/*.wav and one AudioStreamRandomizer .tres a set.   python3 tools/make_monster_sfx.py [set ...]"""
import sys
from pathlib import Path

import numpy as np
from scipy.io import wavfile

sys.path.insert(0, str(Path(__file__).parent))
from make_sfx import OUT, RATE, _growl, band, finish, grains, highpass, lowpass, place, t_axis  # noqa: E402

TAU = 2 * np.pi


def knock(rng, f, long=0.05):
    t = t_axis(long * 3)
    return (np.sin(TAU * f * t) + 0.5 * np.sin(TAU * f * 2.76 * t)) * np.exp(-t / long * 1.6) + 0.25 * band(rng.normal(0, 1, t.size), 1500, 6000) * np.exp(-t * 160)


def bone_snarl(seed):
    rng = np.random.default_rng(seed)
    x = np.zeros(int(0.6 * RATE))
    at = 0.0
    for _i in range(rng.integers(4, 7)):  # his teeth
        place(x, rng.uniform(0.5, 1) * knock(rng, rng.uniform(900, 1500), 0.03), at)
        at += rng.uniform(0.045, 0.085)
    n = rng.normal(0, 1, int(0.4 * RATE)); t = t_axis(0.4)
    place(x, 0.35 * band(n, 500, 1500) * np.sin(np.pi * t / 0.4) ** 2, 0.02)
    return finish(x, 0.36)


def bone_die(seed):
    rng = np.random.default_rng(seed)
    x = np.zeros(int(1.0 * RATE))
    for _i in range(16):
        place(x, rng.uniform(0.3, 1) * knock(rng, rng.uniform(420, 1500), rng.uniform(0.03, 0.06)), rng.random() ** 1.5 * 0.65)
    return finish(x, 0.45)


def bone_roar(seed):
    rng = np.random.default_rng(seed)
    x = np.zeros(int(1.3 * RATE))
    t = t_axis(1.1)
    air = band(rng.normal(0, 1, t.size), 220, 900) * np.sin(np.pi * t / 1.1) ** 1.2 * (0.7 + 0.3 * np.sin(TAU * 17 * t))
    place(x, air, 0.05); place(x, 0.5 * _growl(rng, 1.0, 70, 82, 0.8, 200, 700, 11), 0.08)
    place(x, 0.7 * bone_snarl(seed + 9), 0.0)
    return finish(x, 0.5)


def corpse_snarl(seed):
    rng = np.random.default_rng(seed)
    x = np.zeros(int(1.0 * RATE)); f = rng.uniform(72, 92)
    place(x, _growl(rng, rng.uniform(0.6, 0.85), f, f * 0.8, 0.5, 240, 700, 9), 0.02)
    place(x, 0.25 * grains(rng, 0.8, 20, (0.01, 0.03), lambda r: r.random() * 0.7, (0.2, 0.6)), 0.05)
    return finish(x, 0.42)


def corpse_roar(seed):
    rng = np.random.default_rng(seed)
    x = np.zeros(int(1.4 * RATE)); t = t_axis(1.0)
    place(x, _growl(rng, 1.2, 80, 60, 0.7, 220, 800, 8), 0.0)
    wet = lowpass(rng.normal(0, 1, t.size), 900) * (np.sin(TAU * 13 * t) > 0.2) * np.exp(-t * 2)
    place(x, 0.8 * wet, 0.25)
    return finish(x, 0.5)


def corpse_die(seed):
    rng = np.random.default_rng(seed)
    x = np.zeros(int(1.0 * RATE)); t = t_axis(0.6)
    place(x, 0.7 * _growl(rng, 0.5, 90, 45, 0.6, 220, 700, 9), 0.0)
    place(x, 1.2 * lowpass(rng.normal(0, 1, t.size), 500) * np.exp(-t * 11), 0.38)
    place(x, np.sin(TAU * 60 * t) * np.exp(-t * 14), 0.38)
    return finish(x, 0.5)


def _breath(rng, dur, f0, f1, rough=0.25):
    """A voice with no throat behind it: air through a crack, and a far tone in it."""
    t = t_axis(dur); u = t / dur
    f = f0 + (f1 - f0) * u + f0 * 0.03 * np.sin(TAU * 5.3 * t)
    tone = np.sin(TAU * np.cumsum(f) / RATE) + 0.4 * np.sin(TAU * np.cumsum(f * 1.503) / RATE)
    air = band(rng.normal(0, 1, t.size), f0 * 1.2, f0 * 5)
    return (tone * 0.5 + air * rough * 2) * np.sin(np.pi * u) ** 0.8


def wraith_snarl(seed):
    rng = np.random.default_rng(seed)
    return finish(_breath(rng, 0.9, rng.uniform(300, 360), 260, 0.4), 0.3)


def wraith_roar(seed):
    rng = np.random.default_rng(seed)
    x = np.zeros(int(1.9 * RATE))
    place(x, _breath(rng, 1.7, 420, 760, 0.3), 0.0); place(x, 0.7 * _breath(rng, 1.6, 630, 1010, 0.2), 0.08); place(x, 0.5 * _breath(rng, 1.5, 210, 250, 0.4), 0.0)
    return finish(x, 0.46)


def wraith_die(seed):
    rng = np.random.default_rng(seed)
    x = np.zeros(int(1.5 * RATE))
    place(x, _breath(rng, 1.3, 520, 170, 0.35), 0.0); place(x, 0.5 * _breath(rng, 1.3, 780, 240, 0.3), 0.05)
    return finish(x, 0.38)


def necro_snarl(seed):
    rng = np.random.default_rng(seed)
    x = np.zeros(int(0.9 * RATE)); at = 0.0
    for _i in range(3):  # words nobody knows, under his breath
        d = rng.uniform(0.14, 0.24); place(x, 0.8 * _growl(rng, d, rng.uniform(95, 125), 90, 0.9, rng.uniform(380, 640), 1500, 60), at); at += d + 0.04
    return finish(x, 0.36)


def necro_roar(seed):
    rng = np.random.default_rng(seed)
    x = np.zeros(int(1.5 * RATE))
    place(x, _growl(rng, 1.2, 100, 150, 0.7, 420, 1300, 40), 0.0); place(x, 0.5 * _breath(rng, 1.3, 230, 300, 0.4), 0.05)
    return finish(x, 0.46)


def necro_die(seed):
    rng = np.random.default_rng(seed)
    x = np.zeros(int(1.0 * RATE))
    place(x, _growl(rng, 0.6, 190, 90, 0.7, 500, 1600, 30), 0.0); place(x, 0.4 * _breath(rng, 0.9, 300, 150, 0.5), 0.05)
    return finish(x, 0.42)


# ------------------------------------------------------------------ the Forgotten Knight

def giant_snarl(seed):
    rng = np.random.default_rng(seed)
    x = np.zeros(int(1.6 * RATE)); t = t_axis(1.4)
    place(x, _growl(rng, 1.3, 44, 38, 0.6, 110, 420, 7), 0.0)
    for _i in range(5):  # old plates on each other
        place(x, 0.22 * plate(rng, rng.uniform(300, 700)), rng.random() * 0.9)
    return finish(x, 0.5)


def plate(rng, f):
    t = t_axis(0.5)
    return sum(np.sin(TAU * f * r * t + rng.uniform(0, 6)) * np.exp(-t * (7 + 5 * i)) for i, r in enumerate((1, 1.47, 2.09, 2.56, 3.9))) / 3


def giant_roar(seed):
    rng = np.random.default_rng(seed)
    x = np.zeros(int(3.0 * RATE)); t = t_axis(2.6)
    place(x, _growl(rng, 2.5, 46, 58, 0.8, 130, 520, 9), 0.0); place(x, 0.7 * _growl(rng, 2.4, 92, 112, 0.7, 260, 1000, 13), 0.05)
    place(x, 0.7 * lowpass(rng.normal(0, 1, t.size), 180) * np.sin(np.pi * t / 2.6), 0.0); place(x, 0.4 * _breath(rng, 2.4, 160, 210, 0.4), 0.1)
    return finish(x, 0.8)


def giant_die(seed):
    rng = np.random.default_rng(seed)
    x = np.zeros(int(3.4 * RATE)); t = t_axis(1.2)
    place(x, _growl(rng, 2.0, 60, 32, 0.6, 130, 480, 6), 0.0)
    place(x, 1.3 * np.sin(TAU * np.cumsum(50 * np.exp(-t * 4) + 26) / RATE) * np.exp(-t * 4), 1.9)
    for _i in range(12):
        place(x, 0.4 * plate(rng, rng.uniform(180, 700)), 1.85 + rng.random() ** 1.6 * 0.9)
    return finish(x, 0.8)


def giant_step(seed):
    rng = np.random.default_rng(seed)
    x = np.zeros(int(0.8 * RATE)); t = t_axis(0.6)
    place(x, 1.2 * np.sin(TAU * np.cumsum(46 * np.exp(-t * 7) + 28) / RATE) * np.exp(-t * 8), 0.0)
    place(x, 0.5 * lowpass(rng.normal(0, 1, t.size), 300) * np.exp(-t * 12), 0.0); place(x, 0.12 * plate(rng, rng.uniform(350, 600)), 0.03)
    return finish(x, 0.6)


def giant_swing(seed):
    rng = np.random.default_rng(seed)
    t = t_axis(0.9); u = t / 0.9
    n = rng.normal(0, 1, t.size)
    return finish(band(n, 60, 420) * np.exp(-((u - 0.45) / 0.17) ** 2) + 0.3 * band(n, 500, 1500) * np.exp(-((u - 0.5) / 0.1) ** 2), 0.6)


def bell_toll(seed):
    """A church bell with a crack in it."""
    rng = np.random.default_rng(seed)
    t = t_axis(4.2); f = 98.0
    x = np.zeros(t.size)
    for r, a, d in ((0.5, 0.7, 0.5), (1.0, 1.0, 0.8), (1.19, 0.8, 1.1), (1.5, 0.5, 1.4), (2.0, 0.8, 1.7), (2.52, 0.35, 2.4), (3.02, 0.3, 3.0), (4.1, 0.2, 4.5)):
        x += a * np.sin(TAU * f * r * (1 + rng.normal(0, 0.002)) * t + rng.uniform(0, 6)) * np.exp(-t * d) * (1 + 0.12 * np.sin(TAU * (1.1 + r * 0.6) * t))
    x += 0.35 * np.sign(np.sin(TAU * f * 1.0 * t)) * np.exp(-t * 6)  # the crack buzzes
    x[: int(0.08 * RATE)] += 0.8 * lowpass(rng.normal(0, 1, int(0.08 * RATE)), 2500) * np.exp(-t_axis(0.08) * 50)
    return finish(x * np.clip((4.2 - t) / 0.6, 0, 1), 0.75)


# ------------------------------------------------------------------ voices made of a throat: [low hz, how it goes down, rough, formants, s]

def _throat(f, fall, low, high, wob, rough=0.7, wet=0.0, air=0.0):
    """-> snarl, roar, die of whoever has such a throat."""
    def snarl(seed):
        rng = np.random.default_rng(seed)
        q = f * rng.uniform(0.9, 1.12); d = rng.uniform(0.38, 0.62) * (1.0 if f > 60 else 1.6)
        x = np.zeros(int((d + 0.3) * RATE)); t = t_axis(d)
        place(x, _growl(rng, d, q, q * fall, rough, low, high, wob), 0.02)
        if wet:
            place(x, wet * lowpass(rng.normal(0, 1, t.size), 900) * (np.sin(TAU * 15 * t) > 0.3) * np.exp(-t * 4), 0.06)
        if air:
            place(x, air * band(rng.normal(0, 1, t.size), low * 2, high * 3) * np.sin(np.pi * t / d), 0.0)
        return finish(x, 0.42)

    def roar(seed):
        rng = np.random.default_rng(seed)
        d = 1.2 if f > 60 else 2.2
        x = np.zeros(int((d + 0.4) * RATE)); t = t_axis(d)
        place(x, _growl(rng, d, f * 0.95, f * 1.25, 0.8, low, high, wob * 0.8), 0.0)
        place(x, 0.5 * _growl(rng, d * 0.95, f * 1.95, f * 2.4, 0.7, low * 1.8, high * 1.5, wob), 0.04)
        if wet:
            place(x, wet * lowpass(rng.normal(0, 1, t.size), 1100) * (np.sin(TAU * 11 * t) > 0.1) * np.exp(-t * 1.6), 0.1)
        if air:
            place(x, air * band(rng.normal(0, 1, t.size), low * 2, high * 3) * np.sin(np.pi * t / d), 0.0)
        return finish(x, 0.6 if f > 60 else 0.78)

    def die(seed):
        rng = np.random.default_rng(seed)
        d = 0.55 if f > 60 else 1.7
        x = np.zeros(int((d + 0.9) * RATE)); t = t_axis(0.6)
        place(x, _growl(rng, d, f * 1.35, f * 0.55, 0.7, low, high, wob), 0.0)
        thud = np.sin(TAU * np.cumsum(58 * np.exp(-t * 5) + 28) / RATE) * np.exp(-t * (13 if f > 60 else 6))
        place(x, thud * (0.7 if f > 60 else 1.3), d * 0.85)
        if wet:
            place(x, wet * lowpass(rng.normal(0, 1, t.size), 700) * np.exp(-t * 9), d * 0.85)
        return finish(x, 0.46 if f > 60 else 0.75)
    return {"snarl": (snarl, 4), "roar": (roar, 2), "die": (die, 3)}


THROATS = {"orc": _throat(92, 0.8, 320, 1100, 21), "ogre": _throat(62, 0.75, 200, 750, 12), "troll": _throat(66, 0.7, 240, 900, 9, 0.85, 0.3), "overlord": _throat(46, 0.85, 150, 640, 10),
           "mire": _throat(135, 1.25, 420, 1500, 34, 0.8, 0.5), "toad": _throat(84, 1.1, 260, 800, 27, 0.6, 0.35), "drowned": _throat(42, 0.8, 130, 480, 6, 0.6, 0.6, 0.3),
           "bear": _throat(78, 0.78, 240, 820, 15, 0.8), "stalker": _throat(64, 0.9, 300, 1300, 30, 0.9, 0.0, 0.5), "shell": _throat(40, 0.8, 120, 420, 5, 0.7, 0.2, 0.3), "boar": _throat(105, 0.85, 480, 1700, 24, 0.9)}


def creak(rng, dur, f0, f1):
    """Wood that bends: small cracks, nearer and nearer."""
    x = np.zeros(int((dur + 0.1) * RATE)); at = 0.0
    while at < dur:
        u = at / dur
        place(x, rng.uniform(0.4, 1) * knock(rng, f0 + (f1 - f0) * u + rng.normal(0, 20), 0.02), at)
        at += rng.uniform(0.6, 1.4) / (18 + 26 * np.sin(np.pi * u))
    return x


def _wood(f, long):
    def snarl(seed):
        rng = np.random.default_rng(seed)
        return finish(creak(rng, long * rng.uniform(0.7, 1.0), f, f * 1.5), 0.36)

    def roar(seed):
        rng = np.random.default_rng(seed)
        x = np.zeros(int((long * 2.4 + 0.3) * RATE))
        place(x, creak(rng, long * 2, f * 0.8, f * 1.7), 0.0); place(x, 0.9 * _growl(rng, long * 2, f * 0.21, f * 0.27, 0.6, f * 0.7, f * 3, 7), 0.05); place(x, 0.4 * _breath(rng, long * 2, f * 0.7, f * 0.9, 0.5), 0.0)
        return finish(x, 0.6)

    def die(seed):
        rng = np.random.default_rng(seed)
        x = np.zeros(int((long + 1.0) * RATE)); t = t_axis(0.5)
        place(x, creak(rng, long * 0.6, f, f * 2.0), 0.0)
        for _i in range(9):
            place(x, rng.uniform(0.4, 1) * knock(rng, rng.uniform(f * 0.8, f * 2.4), 0.05), long * 0.5 + rng.random() ** 2 * 0.4)
        place(x, lowpass(rng.normal(0, 1, t.size), 1200) * np.exp(-t * 12), long * 0.55)
        return finish(x, 0.5)
    return {"snarl": (snarl, 3), "roar": (roar, 2), "die": (die, 3)}


def _bug(f, long):
    """No throat at all: a hiss, and dry legs on each other."""
    def snarl(seed, d=None, loud=0.34):
        rng = np.random.default_rng(seed)
        d = d or long * rng.uniform(0.7, 1.1)
        t = t_axis(d); x = np.zeros(int((d + 0.2) * RATE))
        place(x, band(rng.normal(0, 1, t.size), f, f * 3) * (0.6 + 0.4 * np.sign(np.sin(TAU * 43 * t))) * np.sin(np.pi * t / d) ** 0.7, 0.0)
        for _i in range(int(d * 26)):
            place(x, 0.5 * knock(rng, rng.uniform(f * 0.7, f * 1.4), 0.008), rng.random() * d)
        return finish(x, loud)

    def roar(seed):
        rng = np.random.default_rng(seed)
        x = np.zeros(int((long * 2.6 + 0.2) * RATE)); t = t_axis(long * 2.4); u = t / t[-1]
        q = f * 0.42 * (1 + 0.5 * np.sin(np.pi * u))
        place(x, snarl(seed + 3, long * 2.4, 1.0), 0.0)
        place(x, 0.5 * np.sign(np.sin(TAU * np.cumsum(q + 60 * np.sin(TAU * 31 * t)) / RATE)) * np.sin(np.pi * u) ** 1.5, 0.0)
        return finish(lowpass(x, 6500), 0.5)

    def die(seed):
        rng = np.random.default_rng(seed)
        x = np.zeros(int((long + 0.8) * RATE)); t = t_axis(0.35)
        place(x, snarl(seed + 5, long * 0.6, 0.8), 0.0)
        place(x, 1.2 * lowpass(rng.normal(0, 1, t.size), 900) * np.exp(-t * 16), long * 0.45)
        for i in range(8):
            place(x, 0.5 * knock(rng, rng.uniform(700, 1500), 0.015), long * 0.5 + i * 0.05)
        return finish(x, 0.42)
    return {"snarl": (snarl, 4), "roar": (roar, 2), "die": (die, 3)}


def wolf_snarl(seed):
    return finish(_growl(np.random.default_rng(seed), 0.6, 118, 104, 0.95, 380, 1500, 36), 0.36)


def wolf_die(seed):
    rng = np.random.default_rng(seed); t = t_axis(0.5); u = t / 0.5
    f = 760 * (1 - 0.55 * u) * (1 + 0.02 * np.sin(TAU * 28 * t))
    x = np.zeros(int(0.9 * RATE))
    place(x, (np.sin(TAU * np.cumsum(f) / RATE) + 0.5 * np.sin(TAU * np.cumsum(f * 2) / RATE)) * np.sin(np.pi * u) ** 0.6 * np.exp(-u * 1.5), 0.0)
    place(x, 0.5 * _growl(rng, 0.4, 150, 80, 0.8, 400, 1300, 30), 0.05)
    return finish(x, 0.36)


def wolf_roar(seed):
    """A howl: up, long, and down at the end; another one far behind it."""
    rng = np.random.default_rng(seed)
    x = np.zeros(int(3.0 * RATE))
    for at, loud, k in ((0.0, 1.0, 1.0), (0.7, 0.35, 1.19)):
        d = 2.1; t = t_axis(d); u = t / d
        f = k * (300 + 230 * np.clip(u / 0.22, 0, 1) ** 0.6 - 150 * np.clip((u - 0.72) / 0.28, 0, 1) ** 1.5) * (1 + 0.008 * np.sin(TAU * 5.4 * t))
        p = TAU * np.cumsum(f) / RATE
        place(x, loud * (np.sin(p) + 0.35 * np.sin(2 * p) + 0.12 * np.sin(3 * p) + 0.05 * rng.normal(0, 1, t.size)) * np.clip(u / 0.08, 0, 1) * np.clip((1 - u) / 0.15, 0, 1), at)
    return finish(x, 0.5)


def wave(seed):
    rng = np.random.default_rng(seed); d = 1.8; t = t_axis(d); u = t / d
    n = rng.normal(0, 1, t.size)
    return finish(lowpass(n, 420) * np.sin(np.pi * u ** 0.7) * 1.2 + band(n, 600, 3500) * np.clip((u - 0.25) / 0.3, 0, 1) * (1 - u) ** 1.2 * 0.7, 0.62)


def spider_steps(seed):
    rng = np.random.default_rng(seed); x = np.zeros(int(0.6 * RATE)); t = t_axis(0.3)
    for i in range(4):
        place(x, 0.8 * np.sin(TAU * np.cumsum(80 * np.exp(-t * 14) + 40) / RATE) * np.exp(-t * 22), i * 0.07 + rng.random() * 0.02)
        place(x, 0.35 * knock(rng, rng.uniform(500, 900), 0.012), i * 0.07)
    return finish(x, 0.42)


def war_drum(seed):
    rng = np.random.default_rng(seed); x = np.zeros(int(1.3 * RATE)); t = t_axis(0.7)
    for at, a in ((0, 1), (0.42, 0.6), (0.62, 0.8)):
        place(x, a * np.sin(TAU * np.cumsum(70 * np.exp(-t * 9) + 52) / RATE) * np.exp(-t * 7) + 0.2 * a * lowpass(rng.normal(0, 1, t.size), 800) * np.exp(-t * 40), at)
    return finish(x, 0.55)


SETS = {
    "bone_snarl": (bone_snarl, 4), "bone_die": (bone_die, 4), "bone_roar": (bone_roar, 2), "corpse_snarl": (corpse_snarl, 4), "corpse_roar": (corpse_roar, 2), "corpse_die": (corpse_die, 3),
    "wraith_snarl": (wraith_snarl, 3), "wraith_roar": (wraith_roar, 2), "wraith_die": (wraith_die, 2), "necro_snarl": (necro_snarl, 4), "necro_roar": (necro_roar, 2), "necro_die": (necro_die, 2),
    "giant_snarl": (giant_snarl, 3), "giant_roar": (giant_roar, 2), "giant_die": (giant_die, 1), "giant_step": (giant_step, 4), "giant_swing": (giant_swing, 3), "bell_toll": (bell_toll, 1),
}

for _n, _set in (THROATS | {"root": _wood(520, 0.4), "treant": _wood(210, 0.8), "spider": _bug(2600, 0.4), "brood": _bug(900, 0.9)}).items():
    SETS |= {f"{_n}_{k}": v for k, v in _set.items()}
SETS.pop("bear_roar")  # (the mounts have it)
SETS |= {"wolf_snarl": (wolf_snarl, 3), "wolf_die": (wolf_die, 3), "wolf_roar": (wolf_roar, 2), "wave": (wave, 2), "spider_steps": (spider_steps, 3), "war_drum": (war_drum, 2)}


def main() -> None:
    only = set(sys.argv[1:])
    like = (OUT / "goblin_mend.tres").read_text()
    for n, (name, (make, count)) in enumerate(SETS.items()):
        if only and name not in only:
            continue
        for i in range(count):
            wavfile.write(OUT / f"{name}_{i + 1}.wav", RATE, (np.clip(make(70000 + 100 * n + i), -1, 1) * 32767).astype(np.int16))
        rows = "".join(f'[ext_resource type="AudioStream" path="res://assets/audio/sfx/{name}_{i + 1}.wav" id="{i + 1}"]\n' for i in range(count))
        body = "".join(f'stream_{i}/stream = ExtResource("{i + 1}")\nstream_{i}/weight = 1.0\n' for i in range(count))
        head = '[gd_resource type="AudioStreamRandomizer" format=3]\n\n'
        (OUT / f"{name}.tres").write_text(head + rows + f"\n[resource]\nrandom_pitch = 1.08\nstreams_count = {count}\n" + body)
        print(name, count)


if __name__ == "__main__":
    main()
