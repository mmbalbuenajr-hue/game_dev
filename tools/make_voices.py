#!/usr/bin/env python3
"""The townsfolk's gibberish: small spoken sounds (consonant and vowel), worked out from scratch for each of them: a buzzing throat, breath, and the four
hollows of a mouth. How each sounds is data/town/voices.json. No words, no recordings.
  python3 tools/make_voices.py [who ...]   then: godot --headless --path . --script res://tools/voice_builder.gd
Writes /tmp/voices/<who>.raw (16 bit, RATE) and .json (where each sound begins); the builder packs them into assets/audio/voices/<who>.res."""
import json
import sys
from pathlib import Path

import numpy as np
from scipy.signal import lfilter

RATE = 16000
ROOT = Path(__file__).resolve().parent.parent
OUT = Path("/tmp/voices")
VOWEL = {"a": (760, 1220, 2550, 3500), "e": (500, 1800, 2500, 3500), "i": (310, 2150, 2850, 3600), "o": (420, 840, 2450, 3400)}
# where the mouth comes from: hollows at the start, how loud the throat is meanwhile, s it takes, a hiss (loudness, Hz, s), a stop before
ONSET = {"h": ((560, 1450, 2500, 3500), .25, .035, (.09, 1500, .040), 0), "m": ((270, 1000, 2200, 3300), .55, .055, None, 0), "b": ((250, 760, 2200, 3300), .15, .030, (.35, 700, .008), .014),
         "d": ((270, 1750, 2650, 3400), .12, .032, (.40, 3200, .010), .012), "g": ((270, 1950, 2300, 3400), .10, .040, (.40, 1900, .014), .014), "l": ((340, 1150, 2650, 3400), .55, .060, None, 0),
         "s": ((300, 1650, 2550, 3400), .02, .030, (.19, 4600, .050), 0)}
WIDE = (75, 100, 150, 230)


def mouth(src: np.ndarray, forms: np.ndarray, k: float) -> np.ndarray:
    """Four hollows, one after another, that move (in steps of 4 ms)."""
    out = src
    step = RATE // 250
    for n in range(4):
        y1 = y2 = 0.0
        parts = []
        for s in range(0, len(out), step):
            f = min(forms[min(s, len(forms) - 1), n] * k, RATE * .46)
            r = np.exp(-np.pi * WIDE[n] / RATE)
            a = [1, -2 * r * np.cos(2 * np.pi * f / RATE), r * r]
            g = 1 + a[1] + a[2]
            zi = [-a[1] * y1 - a[2] * y2, -a[2] * y1]
            part, _ = lfilter([g], a, out[s:s + step], zi=zi)
            y2, y1 = (part[-2], part[-1]) if len(part) > 1 else (y1, part[-1])
            parts.append(part)
        out = np.concatenate(parts)
    return out


def throat(f0: np.ndarray, rough: float, dice) -> np.ndarray:
    """The buzz: a rounded saw, every beat a little different; a rough voice drops every other one."""
    ph = np.cumsum(f0 / RATE)
    beat = np.floor(ph).astype(int)
    x = ph - beat
    each = 1 + dice.normal(0, .05 + .16 * rough, beat.max() + 2)
    each[1::2] *= 1 - .55 * rough
    wave = np.where(x < .62, .5 - .5 * np.cos(np.pi * x / .62), np.cos(np.pi * (x - .62) / .5).clip(0))
    return np.diff(wave * each[beat], prepend=0) * RATE / f0 * .16


def sound(v: dict, onset: str, vowel: str, dice) -> np.ndarray:
    start, loud, takes, hiss, stop = ONSET[onset]
    long = .105 * v["length"] + takes
    n = int(RATE * long)
    t = np.arange(n) / RATE
    go = np.clip((t - .008) / takes, 0, 1)
    go = go * go * (3 - 2 * go)
    forms = np.array(start)[None] * (1 - go[:, None]) + np.array(VOWEL[vowel])[None] * go[:, None]
    f0 = v["f0"] * (1 + .05 * np.sin(np.pi * t / long) - .05 * t / long + v["shake"] * .045 * np.sin(2 * np.pi * 7.5 * t + dice.uniform(0, 6)))
    f0 *= 1 + np.convolve(dice.normal(0, .010 + .02 * v["rough"], n), np.ones(160) / 160, "same") * 6
    buzz = throat(f0, v["rough"], dice)
    air = dice.normal(0, 1, n) * (.05 + .20 * v["breath"])
    amp = (loud + (1 - loud) * go) * np.clip(t / .008, 0, 1) * np.clip((long - t) / (.045 + .03 * v["breath"]), 0, 1) ** 1.3
    out = mouth((buzz * (1 - .35 * v["breath"]) + air) * amp, forms, v["tract"])
    if hiss:
        m = int(RATE * hiss[2])
        w = dice.normal(0, 1, m)
        f, r = min(hiss[1] * v["tract"], 6800), .80
        w = lfilter([1 - r, 0, -(1 - r)], [1, -2 * r * np.cos(2 * np.pi * f / RATE), r * r], w) * np.hanning(m * 2 if onset in "bdg" else m)[-m:]
        lead = np.zeros(max(int(m * .55), 0) if onset == "s" else 0)
        out = np.concatenate([lead, out])
        out[:m] += w * hiss[0] * (3.0 if onset in "bdg" else 1.8) * np.abs(out).max()
    return out


def yawn(v: dict, dice) -> np.ndarray:
    long = 1.7
    t = np.arange(int(RATE * long)) / RATE
    k = t / long
    f0 = v["f0"] * np.interp(k, [0, .25, .5, 1], [1.15, 1.75, 1.45, .72])
    mid = np.array([np.interp(k, [0, .3, .7, 1], c) for c in zip((420, 1100, 2400, 3400), (830, 1250, 2500, 3400), (700, 1050, 2450, 3400), (400, 800, 2400, 3300))]).T
    amp = np.interp(k, [0, .12, .45, .8, 1], [0, .7, 1, .4, 0])
    return mouth((throat(f0, .1, dice) * .7 + dice.normal(0, 1, len(t)) * .22) * amp, mid, v["tract"])


def snore(v: dict, dice) -> np.ndarray:
    def pull(long, low, top, f):
        t = np.arange(int(RATE * long)) / RATE
        k = t / long
        flap = np.abs(np.sin(np.pi * np.cumsum(np.interp(k, [0, .7, 1], [low, top, low])) / RATE)) ** 5
        w = dice.normal(0, 1, len(t)) * flap * np.interp(k, [0, .25, .85, 1], [0, .8, 1, 0])
        return mouth(w, np.tile(f, (len(t), 1)), v["tract"])
    a = pull(.95, 28, 40, (420, 950, 2100, 3200))
    t = np.arange(int(RATE * .8)) / RATE
    b = mouth(dice.normal(0, 1, len(t)) * np.sin(np.pi * t / .8) ** 1.5 * .5, np.tile((500, 1500, 2500, 3400), (len(t), 1)), 1.0) * .5
    return np.concatenate([a, np.zeros(int(RATE * .28)), b])


def level(w: np.ndarray, to: float = .17) -> np.ndarray:
    w = w - w.mean()
    w = lfilter([.92, -.80], [1, -.35], w)  # (a little less chest)
    w = w / max(np.sqrt((w[np.abs(w) > np.abs(w).max() * .08] ** 2).mean()), 1e-9) * to
    return np.tanh(w * 1.15) / 1.15


def make(who: str, v: dict) -> None:
    dice = np.random.default_rng(sum(map(ord, who)) * 7)
    parts, at, where = [], 0, {}
    todo = [(o + a, lambda o=o, a=a: level(sound(v, o, a, dice))) for o in ONSET for a in VOWEL]
    if who == "barnaby":
        todo += [("yawn", lambda: level(yawn(v, dice), .14)), ("snore", lambda: level(snore(v, dice), .12))]
    for name, f in todo:
        w = f()
        ends = min(int(RATE * .004), len(w) // 4)
        w[:ends] *= np.linspace(0, 1, ends)
        w[-ends:] *= np.linspace(1, 0, ends)
        where[name] = [at, len(w)]
        at += len(w)
        parts.append(w)
    all_ = np.concatenate(parts)
    OUT.mkdir(exist_ok=True)
    (OUT / f"{who}.raw").write_bytes((np.clip(all_, -1, 1) * 32000).astype("<i2").tobytes())
    (OUT / f"{who}.json").write_text(json.dumps({"rate": RATE, "sounds": where}))


if __name__ == "__main__":
    all_voices = json.loads((ROOT / "data/town/voices.json").read_text())
    for who in sys.argv[1:] or [k for k in all_voices if k[0] != "_"]:
        make(who, all_voices[who])
        print(who, end=" ", flush=True)
    print("made")
