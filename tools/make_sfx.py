#!/usr/bin/env python3
"""Synthesizes the foliage sound effects into assets/audio/sfx/ (mono 16-bit WAV, 44.1 kHz).

Every sound is built from shaped noise, so it is deterministic (fixed seeds) and easy to retune:
  grass_rustle_N   quick swish of blades brushing past (ground cover, tufts)
  leaves_rustle_N  fuller, lower rustle of leafy plants (bushes, ferns, shrubs)
  twig_snap_N      brittle crack + small cracks + dry twig crackle (twig shrubs, dead bushes, brambles)
  tree_bump_N      dull trunk thud + leaves shaking overhead (bumping a tree)
  trunk_knock_N    hollow knock of a dead, leafless trunk
  spell_*_N        Crown & Conquest's abilities: fire, frost, dark, holy, thunder, drum, horn, roots
  shield_slam_N    the Shield Slam: shield into the ground (thud, clang, earth crack, rumble, debris)
Harvesting (game/world/harvestable.gd):
  axe_chop_N       axe biting into wood: a sharp knock with a woody ring and a splinter crack
  tree_fall_N      a felled tree giving way: creaking fibres, then a tearing crack
  tree_crash_N     the trunk hitting the ground: low thump, branches snapping, leaves
  wood_break_N     a stump or log coming apart
  pick_hit_N       pickaxe on stone: bright clink and a gritty crunch
  rock_break_N     a rock bursting into rubble
  tool_clink_N     a tool glancing off something it can't cut
  pluck_N          picking up a mushroom or a stick
Player (game/player/player.gd):
  dash_whoosh_N    a dash: a quick rising-then-falling rush of air and cloth
  shield_block_N, shield_break_N, shield_ready_N    a blow on the raised shield, it breaking, whole again

Fishing (game/fishing/): fishing_cast, bobber_plop, fish_nibble, fish_bite, reel_click, line_strain,
  line_warning, fish_splash, line_snap, fish_catch, fish_approach, reel_good, reel_perfect, reel_miss

Run:  python3 tools/make_sfx.py [set names...]   (all sets when none are given)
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


def ring(rng: np.random.Generator, t: np.ndarray, freqs: tuple, decay: tuple) -> np.ndarray:
    """A few decaying partials (random phase and decay inside the given range)."""
    out = np.zeros_like(t)
    for f in freqs:
        out += np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28)) * np.exp(-t / rng.uniform(*decay))
    return out


def place(x: np.ndarray, y: np.ndarray, at: float, gain: float = 1.0) -> None:
    """Adds y into x starting at `at` seconds (cut to fit)."""
    s = int(at * RATE)
    n = min(y.size, x.size - s)
    if n > 0:
        x[s:s + n] += y[:n] * gain


def axe_chop(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    t = t_axis(0.32)
    knock = band(rng.normal(0, 1, t.size), 180, 900) * np.exp(-t / 0.03)
    body = ring(rng, t, (rng.uniform(180, 240), rng.uniform(380, 470), rng.uniform(700, 820)), (0.02, 0.05))
    bite = highpass(rng.normal(0, 1, t.size) * np.exp(-t / 0.004), 2500)
    x = knock * 1.0 + body * 0.5 + bite * 0.8
    place(x, woody_crack(rng, int(0.06 * RATE), 0.5), rng.uniform(0.01, 0.03))
    place(x, highpass(grains(rng, 0.2, 12, (0.001, 0.004), lambda r: r.uniform(0.0, 0.15), (0.1, 0.3)), 2000), 0.02)
    return finish(x, 0.8)


def tree_fall(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    dur = 1.0
    t = t_axis(dur)
    # Creak: a slow stick-slip of fibres (a pulse train whose rate wanders), filtered woody.
    rate = 55 + 30 * np.sin(2 * np.pi * rng.uniform(0.6, 1.0) * t) + 20 * t
    phase = np.cumsum(rate / RATE)
    pulses = (np.diff(np.floor(phase), prepend=0) > 0).astype(float) * (0.6 + 0.4 * rng.random(t.size))
    creak = band(np.convolve(pulses, np.exp(-np.arange(400) / 60.0), mode="same"), 250, 1600)
    swell = np.minimum(t / 0.25, 1.0) * np.clip(1.15 - t, 0, 1)
    x = creak * swell * 1.2
    for k in range(5):
        place(x, woody_crack(rng, int(0.07 * RATE), rng.uniform(0.3, 0.7)), 0.45 + k * rng.uniform(0.05, 0.1))
    place(x, leaves_rustle(seed + 7) * 0.6, 0.35)
    return finish(x, 0.65)


def tree_crash(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    dur = 1.3
    t = t_axis(dur)
    f0 = rng.uniform(48, 62)
    boom = np.sin(2 * np.pi * np.cumsum(f0 * (1 + 0.8 * np.exp(-t / 0.03))) / RATE) * np.exp(-t / 0.18)
    thump = lowpass(rng.normal(0, 1, t.size) * np.exp(-t / 0.06), 500)
    x = boom * 1.1 + thump * 0.8
    for _ in range(9):
        place(x, woody_crack(rng, int(0.07 * RATE), rng.uniform(0.25, 0.8)), abs(rng.normal(0.08, 0.12)))
    rustle = np.concatenate([leaves_rustle(seed + 3), leaves_rustle(seed + 4)])
    place(x, rustle * 0.9, 0.02)
    place(x, band(grains(rng, 0.8, 60, (0.004, 0.02), lambda r: abs(r.normal(0.15, 0.15)), (0.2, 0.8)), 200, 2500) * 0.5, 0.0)
    return finish(x, 0.8)


def wood_break(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    t = t_axis(0.5)
    thud = np.sin(2 * np.pi * np.cumsum(rng.uniform(90, 120) * (1 + 0.5 * np.exp(-t / 0.02))) / RATE) * np.exp(-t / 0.08)
    x = thud * 0.9 + band(rng.normal(0, 1, t.size), 200, 1200) * np.exp(-t / 0.04) * 0.6
    for _ in range(4):
        place(x, woody_crack(rng, int(0.07 * RATE), rng.uniform(0.4, 0.9)), abs(rng.normal(0.02, 0.06)))
    return finish(x, 0.75)


def pick_hit(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    t = t_axis(0.35)
    clink = ring(rng, t, (rng.uniform(1900, 2300), rng.uniform(3300, 3900), rng.uniform(5200, 6100)), (0.01, 0.04))
    crunch = band(grains(rng, 0.35, 40, (0.001, 0.006), lambda r: abs(r.normal(0.02, 0.04)), (0.2, 1.0)), 900, 6000)
    knock = lowpass(rng.normal(0, 1, t.size) * np.exp(-t / 0.012), 700)
    return finish(clink * 0.45 + crunch * 0.9 + knock * 0.6, 0.75)


def rock_break(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    dur = 0.8
    t = t_axis(dur)
    x = lowpass(rng.normal(0, 1, t.size) * np.exp(-t / 0.05), 400) * 0.9
    x += band(grains(rng, dur, 120, (0.002, 0.012), lambda r: abs(r.normal(0.08, 0.15)), (0.2, 1.0)), 500, 5000)
    for _ in range(10):  # pebbles clacking as they land
        n = int(0.02 * RATE)
        tt = np.arange(n) / RATE
        clack = np.sin(2 * np.pi * rng.uniform(1500, 3500) * tt) * np.exp(-tt / 0.004)
        place(x, clack * rng.uniform(0.15, 0.4), rng.uniform(0.08, 0.6))
    place(x, pick_hit(seed + 50) * 0.6, 0.0)
    return finish(x, 0.8)


def tool_clink(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    t = t_axis(0.25)
    tink = ring(rng, t, (rng.uniform(1300, 1600), rng.uniform(2600, 3100)), (0.015, 0.035))
    thud = lowpass(rng.normal(0, 1, t.size) * np.exp(-t / 0.008), 1000)
    return finish(tink * 0.6 + thud * 0.7, 0.55)


def pluck(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    t = t_axis(0.18)
    pop = np.sin(2 * np.pi * np.cumsum(rng.uniform(160, 220) * (1 + 1.5 * np.exp(-t / 0.01))) / RATE) * np.exp(-t / 0.03)
    tear = band(rng.normal(0, 1, t.size), 1200, 6000) * np.exp(-t / 0.025)
    return finish(pop * 0.8 + tear * 0.4, 0.5)


def dash_whoosh(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    dur = 0.32
    t = t_axis(dur)
    env = np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 1.6 * np.exp(-t / 0.25)
    noise = rng.normal(0, 1, t.size)
    # A band that sweeps up then down, like air past the ear.
    lo, hi = band(noise, 500, 1400), band(noise, 1400, 3200)
    mix = np.clip(np.sin(np.pi * t / dur) * 1.2, 0, 1)
    x = (lo * (1 - mix) + hi * mix) * env
    cloth = band(grains(rng, dur, 14, (0.004, 0.012), lambda r: r.uniform(0.02, 0.2), (0.1, 0.35)), 300, 2000)
    return finish(x + cloth * 0.4, 0.45)


def skill_slash(seed: int) -> np.ndarray:
    """Wide Slash: a fast, sharp swish sweeping across, with a faint ring of the edge."""
    rng = np.random.default_rng(seed)
    dur = 0.34
    t = t_axis(dur)
    env = np.clip(t / 0.03, 0, 1) * np.exp(-t / 0.09)
    noise = rng.normal(0, 1, t.size)
    lo, hi = band(noise, 900, 2400), band(noise, 2400, 7000)
    sweep = np.clip(t / 0.12, 0, 1)
    x = (lo * (1 - sweep) + hi * sweep) * env
    edge = ring(rng, t, (rng.uniform(3000, 3400), rng.uniform(4700, 5200)), (0.04, 0.09)) * np.clip((t - 0.03) / 0.02, 0, 1)
    return finish(x + edge * 0.18, 0.55)


def skill_thrust(seed: int) -> np.ndarray:
    """Piercing Thrust: a short rush of air that snaps to a bright point (the tip landing)."""
    rng = np.random.default_rng(seed)
    dur = 0.4
    t = t_axis(dur)
    rush = band(rng.normal(0, 1, t.size), 700, 3000) * np.clip(t / 0.07, 0, 1) ** 2 * np.exp(-np.clip(t - 0.07, 0, None) / 0.03)
    snap = t - 0.075
    tip = ring(rng, np.clip(snap, 0, None), (rng.uniform(2500, 2800), rng.uniform(4100, 4500), rng.uniform(6200, 6800)), (0.03, 0.12))
    tip *= (snap > 0)
    click = band(rng.normal(0, 1, t.size) * np.exp(-np.clip(snap, 0, None) / 0.004) * (snap > 0), 1500, 8000)
    return finish(rush * 0.8 + tip * 0.35 + click * 0.5, 0.6)


def potion_drink(seed: int) -> np.ndarray:
    """A cork pop, then a few gulps (low, bubbly thumps) and a little glassy clink."""
    rng = np.random.default_rng(seed)
    dur = 0.75
    t = t_axis(dur)
    x = np.zeros_like(t)
    n = int(0.03 * RATE)
    tt = np.arange(n) / RATE
    pop = np.sin(2 * np.pi * (rng.uniform(500, 650) + 900 * np.exp(-tt / 0.006)) * tt) * np.exp(-tt / 0.008)
    place(x, pop * 0.8, 0.0)
    for k in range(3):  # gulps: a falling low tone with a bubbly burst
        m = int(0.09 * RATE)
        tg = np.arange(m) / RATE
        f = rng.uniform(140, 190) * (1.0 + 0.6 * np.exp(-tg / 0.02))
        gulp = np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.sin(np.pi * np.clip(tg / 0.09, 0, 1)) ** 2
        bubble = lowpass(rng.normal(0, 1, m), 900) * np.exp(-tg / 0.02) * 0.6
        place(x, (gulp + bubble) * rng.uniform(0.6, 0.8), 0.12 + k * rng.uniform(0.16, 0.19))
    clink = ring(rng, t, (rng.uniform(2600, 2900), rng.uniform(4300, 4700)), (0.02, 0.06)) * 0.12
    return finish(x + clink, 0.6)


def crow_caw(seed: int) -> np.ndarray:
    """A crow's harsh 'kraa': a buzzy, falling tone with rough formants, once or twice."""
    rng = np.random.default_rng(seed)
    dur = 0.75
    t = t_axis(dur)
    x = np.zeros_like(t)
    calls = rng.integers(1, 3)
    for k in range(calls):
        n = int(rng.uniform(0.22, 0.3) * RATE)
        tc = np.arange(n) / RATE
        f0 = rng.uniform(430, 520) * (1.0 - 0.25 * tc / tc[-1])
        phase = 2 * np.pi * np.cumsum(f0) / RATE
        buzz = np.sign(np.sin(phase)) * 0.6 + np.sin(phase * 2) * 0.4  # harsh, reedy
        buzz += rng.normal(0, 0.35, n)  # rasp
        voice = band(buzz, 700, 2600) + band(buzz, 1800, 3400) * 0.6
        env = np.clip(tc / 0.02, 0, 1) * np.clip((tc[-1] - tc) / 0.06, 0, 1)
        place(x, voice * env, 0.02 + k * rng.uniform(0.32, 0.4))
    return finish(x, 0.5)


def squirrel_chitter(seed: int) -> np.ndarray:
    """A squirrel's scolding chitter: a fast run of high clicks and squeaks."""
    rng = np.random.default_rng(seed)
    dur = 0.6
    t = t_axis(dur)
    x = np.zeros_like(t)
    at = 0.0
    while at < dur - 0.05:
        n = int(rng.uniform(0.012, 0.025) * RATE)
        tc = np.arange(n) / RATE
        f = rng.uniform(2600, 4200) * (1.0 + 0.3 * tc / tc[-1])
        chirp = np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.sin(np.pi * tc / tc[-1])
        place(x, chirp * rng.uniform(0.4, 0.9), at)
        at += rng.uniform(0.035, 0.055)
    return finish(band(x, 1500, 7000), 0.4)


def wings_flap(seed: int) -> np.ndarray:
    """A bird taking off: a few quick soft whumps of wings."""
    rng = np.random.default_rng(seed)
    dur = 0.6
    t = t_axis(dur)
    x = np.zeros_like(t)
    for k in range(rng.integers(3, 5)):
        n = int(0.07 * RATE)
        tc = np.arange(n) / RATE
        flap = band(rng.normal(0, 1, n), 250, 1800) * np.sin(np.pi * tc / tc[-1]) ** 2
        place(x, flap * (1.0 - 0.15 * k), k * rng.uniform(0.1, 0.13))
    return finish(x, 0.45)


def frog_croak(seed: int) -> np.ndarray:
    """A pond frog's low 'rrbbit': a ratchety burst of throaty pulses, sometimes twice."""
    rng = np.random.default_rng(seed)
    dur = 0.6
    t = t_axis(dur)
    x = np.zeros_like(t)
    for k in range(rng.integers(1, 3)):
        n = int(rng.uniform(0.16, 0.22) * RATE)
        tc = np.arange(n) / RATE
        f0 = rng.uniform(170, 230)
        tone = np.sin(2 * np.pi * f0 * tc) + 0.6 * np.sin(2 * np.pi * f0 * 2.02 * tc) + 0.3 * np.sin(2 * np.pi * f0 * 3.1 * tc)
        pulses = (np.sin(2 * np.pi * rng.uniform(26, 34) * tc) > 0.1).astype(float)  # the rattle
        env = np.clip(tc / 0.015, 0, 1) * np.clip((tc[-1] - tc) / 0.04, 0, 1)
        place(x, band(tone * pulses * env, 120, 1400), 0.02 + k * rng.uniform(0.26, 0.32))
    return finish(x, 0.5)


def water_plop(seed: int) -> np.ndarray:
    """Something small dropping into still water: a bubbly 'plop' with a few drips after."""
    rng = np.random.default_rng(seed)
    dur = 0.5
    t = t_axis(dur)
    f = rng.uniform(500, 650) * (1.0 + 1.4 * np.exp(-t / 0.02))  # pitch rises as the bubble forms
    plop = np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-t / 0.05)
    splash = band(rng.normal(0, 1, t.size), 1500, 7000) * np.exp(-t / 0.03) * 0.5
    x = plop + splash
    for _ in range(3):
        n = int(0.04 * RATE)
        tc = np.arange(n) / RATE
        drip = np.sin(2 * np.pi * rng.uniform(900, 1600) * (1 + 0.8 * tc / tc[-1]) * tc) * np.exp(-tc / 0.01)
        place(x, drip * rng.uniform(0.15, 0.3), rng.uniform(0.12, 0.35))
    return finish(x, 0.55)


def puddle_step(seed: int) -> np.ndarray:
    """A foot coming down in a shallow rain puddle: a soft wet slap, a spatter of fine drops thrown up,
    and a couple of quiet drips falling back."""
    rng = np.random.default_rng(seed)
    dur = 0.38
    t = t_axis(dur)
    slap = band(rng.normal(0, 1, t.size), rng.uniform(250, 350), rng.uniform(1800, 2400)) * np.exp(-t / 0.022)
    body = np.sin(2 * np.pi * np.cumsum(rng.uniform(170, 230) * (1 + 0.6 * np.exp(-t / 0.015))) / RATE) * np.exp(-t / 0.03)
    spatter = band(grains(rng, 0.16, 22, (0.0008, 0.003), lambda r: r.uniform(0.1, 0.6), (0.005, 0.12)), 2500, 9000)
    spatter = np.pad(spatter, (0, t.size - spatter.size))
    x = 0.9 * slap + 0.35 * body + 0.6 * spatter
    for _ in range(2):
        n = int(0.03 * RATE)
        tc = np.arange(n) / RATE
        drip = np.sin(2 * np.pi * rng.uniform(1100, 1900) * (1 + 0.7 * tc / tc[-1]) * tc) * np.exp(-tc / 0.008)
        place(x, drip * rng.uniform(0.08, 0.16), rng.uniform(0.1, 0.28))
    return finish(x, 0.45)


def gate_creak(seed: int) -> np.ndarray:
    """A wooden gate on its pin: the wood sticks and slips, slower and lower as it comes to rest."""
    rng = np.random.default_rng(seed)
    t = t_axis(0.62 + 0.12 * (seed % 3))
    rate = 34.0 + 46.0 * np.exp(-t / 0.22) + 6.0 * np.sin(t * 21.0)
    slips = (np.diff(np.floor(np.cumsum(rate) / RATE), prepend=0.0) > 0).astype(float) * rng.uniform(0.5, 1.0, t.size)
    body = np.zeros(t.size)
    for f, k in ((410, 1.0), (690, 0.7), (1130, 0.45), (1820, 0.2)):
        f = f * rng.uniform(0.92, 1.1)
        n = np.arange(int(RATE * 0.03)) / RATE
        body += k * np.convolve(slips, np.sin(2 * np.pi * f * n) * np.exp(-n / 0.007), mode="full")[: t.size]
    env = np.minimum(t / 0.04, 1.0) * np.clip(1.0 - t / t[-1], 0, 1) ** 0.8
    return finish((body + 0.05 * band(rng.normal(0, 1, t.size), 300, 1500)) * env, 0.26)


def cricket(seed: int) -> np.ndarray:
    """A field cricket: three or four trills, each a handful of quick pulses, high and thin."""
    rng = np.random.default_rng(seed)
    t = t_axis(1.1)
    f = rng.uniform(4100, 4700)
    x = np.zeros(t.size)
    at = 0.03
    for _ in range(rng.integers(3, 5)):
        for k in range(rng.integers(3, 5)):
            u = t - at - k * 0.021
            x += np.where((u > 0) & (u < 0.017), np.sin(np.pi * np.clip(u / 0.017, 0, 1)) ** 2, 0.0)
        at += rng.uniform(0.22, 0.27)
    return finish(x * (np.sin(2 * np.pi * f * t) + 0.25 * np.sin(2 * np.pi * f * 2.01 * t)), 0.10)


def bee_buzz(seed: int) -> np.ndarray:
    """A bee on its way past: a low nasal hum that wavers."""
    rng = np.random.default_rng(seed)
    t = t_axis(1.5)
    f = 205 + 14 * np.sin(2 * np.pi * 1.7 * t + seed) + 6 * np.sin(2 * np.pi * 5.3 * t)
    ph = 2 * np.pi * np.cumsum(f) / RATE
    x = np.sin(ph) + 0.7 * np.sin(2 * ph) + 0.45 * np.sin(3 * ph) + 0.25 * np.sin(5 * ph)
    return finish((x + 0.15 * band(rng.normal(0, 1, t.size), 400, 2500)) * np.sin(np.pi * t / t[-1]) ** 1.3, 0.13)


def sparrow_chirp(seed: int) -> np.ndarray:
    """House sparrows: two to four short, rough chirps."""
    rng = np.random.default_rng(seed)
    t = t_axis(0.75)
    x = np.zeros(t.size)
    at = 0.02
    for _ in range(rng.integers(2, 5)):
        u = np.clip((t - at) / 0.075, 0, 1)
        f = rng.uniform(3000, 3500) + 1300 * np.sin(np.pi * u) - 700 * u
        ph = 2 * np.pi * np.cumsum(f) / RATE
        x += (np.sin(ph) + 0.4 * np.sin(2 * ph)) * np.sin(np.pi * u) ** 0.8 * (0.75 + 0.25 * np.sin(2 * np.pi * 95 * t)) * (u < 1)
        at += rng.uniform(0.13, 0.2)
    return finish(x, 0.17)


def mouse_squeak(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    t = t_axis(0.2)
    u = t / t[-1]
    ph = 2 * np.pi * np.cumsum(rng.uniform(5200, 5900) + 900 * np.sin(np.pi * u)) / RATE
    return finish(np.sin(ph) * np.sin(np.pi * u) ** 2, 0.08)


def owl_screech(seed: int) -> np.ndarray:
    """A barn owl does not hoot: a long hoarse hiss, rising a little."""
    rng = np.random.default_rng(seed)
    t = t_axis(1.25)
    u = t / t[-1]
    air = band(rng.normal(0, 1, t.size), 1700, 5200)
    ph = 2 * np.pi * np.cumsum(1900 + 500 * u + 90 * rng.normal(0, 1, t.size)) / RATE
    env = np.minimum(u / 0.25, 1.0) * np.clip((1 - u) / 0.2, 0, 1) * (0.8 + 0.2 * np.sin(2 * np.pi * 37 * t))
    return finish((air + 0.35 * np.sin(ph)) * env, 0.16)


def ice_skid(seed: int) -> np.ndarray:
    """Boots sliding over ice: a thin, glassy scrape that dies away, with a few hard ticks in it."""
    rng = np.random.default_rng(seed)
    dur = rng.uniform(0.42, 0.55)
    t = t_axis(dur)
    env = np.minimum(t / 0.03, 1.0) * np.exp(-t / 0.17)
    scrape = band(rng.normal(0, 1, t.size), rng.uniform(2300, 2900), rng.uniform(5200, 6400)) * env
    low = band(rng.normal(0, 1, t.size), 400, 900) * env * 0.5
    ticks = band(grains(rng, 0.3, 14, (0.0006, 0.002), lambda r: r.uniform(0.2, 0.7), (0.01, 0.25)), 3000, 9000)
    ticks = np.pad(ticks, (0, max(t.size - ticks.size, 0)))[:t.size]
    return finish(0.8 * scrape + low + 0.35 * ticks, 0.3)


def shield_slam(seed: int) -> np.ndarray:
    """Shield Slam: the shield driven into the ground. A heavy body-weight thud, a dull metal clang off
    the shield boss, a cracking of earth, a long low rumble of the shockwave and pattering debris."""
    rng = np.random.default_rng(seed)
    dur = 1.1
    t = t_axis(dur)
    f0 = rng.uniform(52, 64)
    thud = np.sin(2 * np.pi * np.cumsum(f0 * (1 + 1.4 * np.exp(-t / 0.02))) / RATE) * np.exp(-t / 0.14)
    punch = band(rng.normal(0, 1, t.size), 80, 500) * np.exp(-t / 0.03)
    clang = ring(rng, t, (rng.uniform(310, 360), rng.uniform(690, 760), rng.uniform(1180, 1300), rng.uniform(2050, 2250)),
                 (0.05, 0.16)) * np.exp(-t / 0.2)
    crack = highpass(grains(rng, 0.18, 18, (0.001, 0.004), lambda r: r.uniform(0.2, 0.8), (0.0, 0.12)), 1200)
    crack = np.pad(crack, (0, t.size - crack.size))
    rumble = lowpass(rng.normal(0, 1, t.size), 120) * np.exp(-t / 0.38) * (1 - np.exp(-t / 0.03))
    patter = band(grains(rng, dur, 26, (0.002, 0.006), lambda r: r.uniform(0.05, 0.3), (0.15, 0.8)), 600, 4000)
    return finish(1.3 * thud + 0.8 * punch + 0.3 * clang + 0.5 * crack + 1.1 * rumble + 0.5 * patter, 0.9)


def crushing_slash(seed: int) -> np.ndarray:
    """Crushing Slash: a big blade's low rush of air, then steel biting deep: a hard crack, a heavy body under it
    and the blade ringing dully on."""
    rng = np.random.default_rng(seed)
    dur = 0.85
    t = t_axis(dur)
    hit = 0.035
    rush = band(rng.normal(0, 1, t.size), 260, 1900) * np.clip(t / hit, 0, 1) ** 2 * np.exp(-np.clip(t - hit, 0, None) / 0.07)
    s = np.clip(t - hit, 0, None)
    on = t >= hit
    f0 = rng.uniform(78, 92)
    body = np.sin(2 * np.pi * np.cumsum(f0 * (1 + 1.3 * np.exp(-s / 0.016))) / RATE) * np.exp(-s / 0.09) * on
    crack = band(rng.normal(0, 1, t.size), 900, 6500) * np.exp(-s / 0.013) * on
    steel = ring(rng, s, (rng.uniform(410, 470), rng.uniform(960, 1060), rng.uniform(1720, 1900), rng.uniform(2850, 3150), rng.uniform(4300, 4700)),
                 (0.06, 0.24)) * on
    scrape = band(rng.normal(0, 1, t.size), 2200, 5200) * np.exp(-s / 0.08) * on
    return finish(0.8 * rush + 1.25 * body + 0.9 * crack + 0.42 * steel + 0.28 * scrape, 0.85)


def shield_sweep(seed: int) -> np.ndarray:
    """Shield Sweep: a broad heavy board dragged fast through the air: a low push of wind that swells, passes and trails off."""
    rng = np.random.default_rng(seed)
    dur = 0.62
    t = t_axis(dur)
    peak = rng.uniform(0.15, 0.18)
    swell = np.exp(-((t - peak) / np.where(t < peak, 0.075, 0.15)) ** 2)
    low = band(rng.normal(0, 1, t.size), 70, 420) * swell
    air = band(rng.normal(0, 1, t.size), 420, 1500) * np.exp(-((t - peak) / 0.07) ** 2)
    hiss = band(rng.normal(0, 1, t.size), 1800, 4200) * np.exp(-((t - peak - 0.02) / 0.05) ** 2)
    return finish(1.5 * low + 0.7 * air + 0.16 * hiss, 0.8)


def crescent_slash(seed: int) -> np.ndarray:
    """Crescent Slash: a long blade drawn fast through a wide arc: a rush that climbs, sings past and falls away."""
    rng = np.random.default_rng(seed)
    t = t_axis(0.66)
    peak = rng.uniform(0.15, 0.17)
    swell = np.exp(-((t - peak) / np.where(t < peak, 0.07, 0.13)) ** 2)
    noise = rng.normal(0, 1, t.size)
    k = np.clip(t / 0.3, 0, 1)
    rush = (band(noise, 300, 1100) * (1 - k) + band(noise, 900, 3200) * k) * swell
    air = band(rng.normal(0, 1, t.size), 3000, 8200) * np.exp(-((t - peak) / 0.055) ** 2)
    low = band(rng.normal(0, 1, t.size), 80, 300) * swell
    s = np.clip(t - 0.05, 0, None)
    sing = ring(rng, s, (rng.uniform(2300, 2600), rng.uniform(3500, 3900), rng.uniform(5200, 5700)), (0.12, 0.3)) * np.clip(s / 0.08, 0, 1)
    return finish(1.1 * rush + 0.4 * air + 0.7 * low + 0.10 * sing, 0.82)


def blade_cut(seed: int) -> np.ndarray:
    """A keen blade going through one of them: a dry snick with a dull body under it."""
    rng = np.random.default_rng(seed)
    t = t_axis(0.26)
    snick = band(rng.normal(0, 1, t.size), 1500, 6800) * np.exp(-t / 0.018)
    tear = band(rng.normal(0, 1, t.size), 500, 2200) * np.exp(-((t - 0.035) / 0.03) ** 2)
    f0 = rng.uniform(95, 120)
    body = np.sin(2 * np.pi * np.cumsum(f0 * (1 + 0.9 * np.exp(-t / 0.014))) / RATE) * np.exp(-t / 0.045)
    return finish(0.8 * snick + 0.7 * tear + 0.9 * body, 0.75)


def shield_block(seed: int) -> np.ndarray:
    """A blow on the raised shield: a hard knock on the boards and a short dull ring off the iron boss."""
    rng = np.random.default_rng(seed)
    t = t_axis(0.42)
    f0 = rng.uniform(120, 150)
    knock = np.sin(2 * np.pi * np.cumsum(f0 * (1 + 0.9 * np.exp(-t / 0.012))) / RATE) * np.exp(-t / 0.05)
    slap = band(rng.normal(0, 1, t.size), 500, 3500) * np.exp(-t / 0.012)
    clang = ring(rng, t, (rng.uniform(520, 600), rng.uniform(1130, 1260), rng.uniform(1900, 2150)), (0.04, 0.11))
    return finish(1.2 * knock + 0.9 * slap + 0.28 * clang, 0.8)


def shield_break(seed: int) -> np.ndarray:
    """The shield gives way: a heavy crack, boards splitting, a bent clang and pieces pattering down."""
    rng = np.random.default_rng(seed)
    dur = 0.95
    t = t_axis(dur)
    thud = np.sin(2 * np.pi * np.cumsum(75 * (1 + 1.5 * np.exp(-t / 0.02))) / RATE) * np.exp(-t / 0.1)
    crack = band(rng.normal(0, 1, t.size), 300, 5000) * np.exp(-t / 0.02)
    split = band(grains(rng, dur, 34, (0.003, 0.012), lambda r: r.uniform(0.01, 0.22), (0.3, 1.0)), 500, 5000)
    bend = np.sin(2 * np.pi * np.cumsum(rng.uniform(430, 500) * (1 - 0.35 * t / dur)) / RATE) * np.exp(-t / 0.18)
    patter = band(grains(rng, dur, 22, (0.002, 0.007), lambda r: r.uniform(0.25, 0.8), (0.1, 0.4)), 700, 5000)
    return finish(1.2 * thud + 1.0 * crack + 1.0 * split + 0.25 * bend + 0.6 * patter, 0.9)


def shield_ready(seed: int) -> np.ndarray:
    """The shield is whole again: a soft double tap on the rim with a clear little ring."""
    rng = np.random.default_rng(seed)
    t = t_axis(0.4)
    tap = ring(rng, t, (880, 1320, 2640), (0.05, 0.12)) * np.exp(-t / 0.12)
    out = 0.5 * tap
    place(out, tap, 0.09)
    return finish(out, 0.4)


# ---------------------------------------------------------------- fishing (game/fishing/)

def fishing_cast(seed: int) -> np.ndarray:
    """A cast: the rod's swish through the air and the reel's spool whirring out after it."""
    rng = np.random.default_rng(seed)
    dur = 0.6
    t = t_axis(dur)
    sw = swish(rng, 0.22, 0.05, 900, 4200)
    x = np.zeros(t.size)
    place(x, sw, 0.0, 0.8)
    whirr_t = t_axis(0.42)
    rate = 55 * np.exp(-whirr_t / 0.35) + 12  # clicks slowing as the line runs out
    phase = np.cumsum(rate) / RATE
    clicks = (np.diff(np.floor(phase), prepend=0) > 0).astype(float)
    tick = np.exp(-np.arange(int(0.003 * RATE)) / (0.0006 * RATE))
    whirr = band(np.convolve(clicks, tick)[:whirr_t.size] * rng.normal(1, 0.2, whirr_t.size), 2000, 7000)
    place(x, whirr * np.exp(-whirr_t / 0.3), 0.12, 0.25)
    return finish(x, 0.5)


def bobber_plop(seed: int) -> np.ndarray:
    """The float landing on still water: a light 'plip' and a soft spatter."""
    rng = np.random.default_rng(seed)
    dur = 0.35
    t = t_axis(dur)
    f = rng.uniform(750, 950) * (1.0 + 1.0 * np.exp(-t / 0.012))
    plip = np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-t / 0.03)
    spatter = band(rng.normal(0, 1, t.size), 2000, 8000) * np.exp(-t / 0.02) * 0.35
    return finish(plip + spatter, 0.4)


def fish_nibble(seed: int) -> np.ndarray:
    """A fish mouthing the bait: a tiny bubbly tick at the float."""
    rng = np.random.default_rng(seed)
    dur = 0.18
    t = t_axis(dur)
    f = rng.uniform(1100, 1500) * (1.0 + 0.6 * t / dur)
    blip = np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-t / 0.018)
    return finish(blip + band(rng.normal(0, 1, t.size), 3000, 9000) * np.exp(-t / 0.008) * 0.2, 0.28)


def fish_bite(seed: int) -> np.ndarray:
    """The float yanked under: a deep 'bloop', a slap of water and a bubble trail."""
    rng = np.random.default_rng(seed)
    dur = 0.55
    t = t_axis(dur)
    f = rng.uniform(180, 240) * (1.0 + 1.8 * np.exp(-t / 0.03))
    bloop = np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-t / 0.09)
    slap = band(rng.normal(0, 1, t.size), 600, 5000) * np.exp(-t / 0.04) * 0.7
    x = bloop + slap
    for _ in range(4):
        n = int(0.035 * RATE)
        tc = np.arange(n) / RATE
        bub = np.sin(2 * np.pi * rng.uniform(700, 1300) * (1 + 1.2 * tc / tc[-1]) * tc) * np.exp(-tc / 0.01)
        place(x, bub * rng.uniform(0.15, 0.3), rng.uniform(0.12, 0.4))
    return finish(x, 0.65)


def reel_click(seed: int) -> np.ndarray:
    """One turn of the reel: a few quick ratchet clicks (played over and over while reeling)."""
    rng = np.random.default_rng(seed)
    dur = 0.16
    x = np.zeros(int(dur * RATE))
    for i in range(4):
        n = int(0.006 * RATE)
        tc = np.arange(n) / RATE
        click = band(rng.normal(0, 1, n), 2500, 9000) * np.exp(-tc / 0.0012)
        click += np.sin(2 * np.pi * rng.uniform(3200, 3800) * tc) * np.exp(-tc / 0.002) * 0.5
        place(x, click * rng.uniform(0.6, 1.0), i * 0.038 + rng.uniform(0, 0.004))
    return finish(x, 0.3)


def spell_fire(seed: int) -> np.ndarray:
    """Crown & Conquest: a patch of ground goes up in flames: a breath of air, then crackle."""
    rng = np.random.default_rng(seed)
    dur = 0.9
    t = t_axis(dur)
    breath = band(rng.normal(0, 1, t.size), 140, 900) * np.minimum(1.0, t / 0.08) * np.exp(-t / 0.28)
    low = lowpass(rng.normal(0, 1, t.size), 160) * np.exp(-t / 0.35)
    crackle = highpass(grains(rng, dur, 40, (0.001, 0.004), lambda r: r.uniform(0.1, 0.7), (0.08, 0.8)), 1500)
    crackle = np.pad(crackle, (0, max(t.size - crackle.size, 0)))[:t.size]
    return finish(breath * 0.8 + low * 1.4 + crackle * 0.6, 0.4)


def spell_frost(seed: int) -> np.ndarray:
    """Ice grows over the ground: small glassy cracks that climb."""
    rng = np.random.default_rng(seed)
    dur = 0.8
    t = t_axis(dur)
    out = np.zeros(t.size)
    for i in range(9):
        a = int((0.03 + i * 0.055 + rng.uniform(0, 0.02)) * RATE)
        f = rng.uniform(1500, 2100) * (1.0 + i * 0.09)
        n = t.size - a
        out[a:] += np.sin(2 * np.pi * f * t[:n]) * np.exp(-t[:n] / 0.05) * rng.uniform(0.3, 0.8)
    crunch = band(rng.normal(0, 1, t.size), 900, 4200) * np.exp(-t / 0.12) * 0.5
    return finish(out * 0.6 + crunch, 0.34)


def spell_dark(seed: int) -> np.ndarray:
    """A curse, a fear: a low moan that sinks."""
    rng = np.random.default_rng(seed)
    dur = 1.1
    t = t_axis(dur)
    f = rng.uniform(150, 175) * (1 - 0.35 * t / dur) * (1 + 0.015 * np.sin(2 * np.pi * 5.5 * t))
    ph = 2 * np.pi * np.cumsum(f) / RATE
    moan = np.sin(ph) + 0.5 * np.sin(ph * 1.5) + 0.3 * np.sin(ph * 2.01)
    air = band(rng.normal(0, 1, t.size), 250, 1100) * 0.35
    env = np.minimum(1.0, t / 0.18) * np.minimum(1.0, (dur - t) / 0.45)
    return finish((moan * 0.5 + air) * env, 0.36)


def spell_holy(seed: int) -> np.ndarray:
    """A small church bell and its glow."""
    rng = np.random.default_rng(seed)
    t = t_axis(1.2)
    f = rng.choice([587.0, 659.0])
    bell = sum(a * np.sin(2 * np.pi * f * m * t) * np.exp(-t / d) for m, a, d in ((1, 0.7, 0.5), (2.0, 0.4, 0.32), (2.76, 0.3, 0.2), (5.4, 0.12, 0.08), (0.5, 0.35, 0.6)))
    return finish(bell * np.minimum(1.0, t / 0.004), 0.3)


def spell_thunder(seed: int) -> np.ndarray:
    """Lightning strikes near: a sharp tear and a short roll."""
    rng = np.random.default_rng(seed)
    t = t_axis(0.9)
    tear = highpass(rng.normal(0, 1, t.size), 1200) * np.exp(-t / 0.05) * (rng.random(t.size) > 0.35)
    roll = lowpass(rng.normal(0, 1, t.size), 220) * np.exp(-t / 0.3) * (1 - np.exp(-t / 0.02))
    return finish(tear * 0.8 + roll * 2.4, 0.42)


def spell_wail(seed: int) -> np.ndarray:
    """Somebody cries for the dead: a high voice that climbs, breaks and sinks."""
    rng = np.random.default_rng(seed)
    dur = 1.3
    t = t_axis(dur)
    f = rng.uniform(430, 480) * (1 + 0.32 * np.sin(np.pi * t / dur) - 0.25 * (t / dur) ** 2) * (1 + 0.02 * np.sin(2 * np.pi * 6.2 * t))
    ph = 2 * np.pi * np.cumsum(f) / RATE
    voice = np.sin(ph) + 0.45 * np.sin(ph * 2) + 0.2 * np.sin(ph * 3.01) + 0.35 * np.sin(ph * 1.19)
    air = band(rng.normal(0, 1, t.size), 700, 2600) * 0.3
    return finish((voice * 0.4 + air) * np.minimum(1.0, t / 0.2) * np.minimum(1.0, (dur - t) / 0.5), 0.3)


def spell_rumble(seed: int) -> np.ndarray:
    """The ground shakes and stones roll."""
    rng = np.random.default_rng(seed)
    dur = 1.1
    t = t_axis(dur)
    low = lowpass(rng.normal(0, 1, t.size), 110) * (1 + 0.6 * np.sin(2 * np.pi * 11 * t)) * np.minimum(1.0, t / 0.1) * np.minimum(1.0, (dur - t) / 0.4)
    rocks = band(grains(rng, dur, 22, (0.004, 0.014), lambda r: r.uniform(0.2, 0.8), (0.05, 0.9)), 250, 1600)
    rocks = np.pad(rocks, (0, max(t.size - rocks.size, 0)))[:t.size]
    return finish(low * 3.0 + rocks * 0.7, 0.42)


def spell_stone(seed: int) -> np.ndarray:
    """An old sign lights up: a stone moves, then a deep hum."""
    rng = np.random.default_rng(seed)
    t = t_axis(1.1)
    grind = band(rng.normal(0, 1, t.size), 200, 900) * np.exp(-t / 0.12) * 0.8
    f = rng.choice([110.0, 123.5])
    hum = sum(a * np.sin(2 * np.pi * f * m * t) for m, a in ((1, 0.6), (1.5, 0.4), (2.0, 0.3), (3.0, 0.15))) * np.minimum(1.0, t / 0.15) * np.exp(-t / 0.45)
    return finish(grind + hum, 0.34)


def spell_wind(seed: int) -> np.ndarray:
    """A gust called back: air that swells, whistles a little and is gone."""
    rng = np.random.default_rng(seed)
    dur = 0.95
    t = t_axis(dur)
    env = np.exp(-((t - 0.34) / np.where(t < 0.34, 0.17, 0.24)) ** 2)
    air = band(rng.normal(0, 1, t.size), 250, 1500) * env + 0.5 * band(rng.normal(0, 1, t.size), 1500, 5200) * env ** 2
    f = rng.uniform(620, 700) * (1 + 0.35 * env)
    whistle = band(rng.normal(0, 1, t.size), 500, 1100) * np.sin(2 * np.pi * np.cumsum(f) / RATE) * env ** 2
    return finish(air + 0.6 * whistle, 0.42)


def spell_water(seed: int) -> np.ndarray:
    """A wave breaks: a deep push, then foam running out over the ground."""
    rng = np.random.default_rng(seed)
    dur = 1.1
    t = t_axis(dur)
    push = band(rng.normal(0, 1, t.size), 70, 420) * np.exp(-((t - 0.13) / 0.11) ** 2)
    foam = band(rng.normal(0, 1, t.size), 900, 6500) * np.minimum(1.0, t / 0.12) * np.exp(-np.clip(t - 0.12, 0, None) / 0.26)
    drops = grains(rng, dur, 40, (0.003, 0.012), lambda r: r.uniform(0.2, 0.8), (0.3, 1.0))
    drops = np.pad(drops, (0, max(t.size - drops.size, 0)))[:t.size]
    return finish(push * 1.6 + foam * 0.7 + band(drops, 700, 3200) * 0.5, 0.42)


def spell_blood(seed: int) -> np.ndarray:
    """Wet: a heavy splash, drops after it."""
    out = spell_water(seed + 70)
    n = len(out)
    t = np.arange(n) / RATE
    low = np.sin(2 * np.pi * np.cumsum(95 * np.exp(-t * 9) + 42) / RATE) * np.exp(-t * 13)
    soft = np.convolve(out, np.ones(9) / 9, "same")
    return finish(soft * 0.9 + low * 0.35, 0.42)


def spell_poison(seed: int) -> np.ndarray:
    """Thick venom boils up: a hiss, and fat bubbles that burst."""
    rng = np.random.default_rng(seed)
    dur = 0.95
    t = t_axis(dur)
    out = 0.35 * band(rng.normal(0, 1, t.size), 2200, 7000) * np.minimum(1.0, t / 0.05) * np.exp(-t / 0.3)
    for _ in range(9):
        at, f = rng.uniform(0.0, 0.62), rng.uniform(170, 420)
        s = np.clip(t - at, 0, None)
        out = out + (t > at) * np.sin(2 * np.pi * f * (s + 2.2 * s * s)) * np.exp(-s / rng.uniform(0.02, 0.05)) * rng.uniform(0.3, 0.8)
    return finish(out, 0.4)


def spell_bone(seed: int) -> np.ndarray:
    """Bones shoot up out of dry ground: dull cracks and a rattle."""
    rng = np.random.default_rng(seed)
    dur = 0.8
    t = t_axis(dur)
    out = band(rng.normal(0, 1, t.size), 90, 520) * np.exp(-((t - 0.07) / 0.08) ** 2)
    for i in range(8):
        at = 0.03 + 0.05 * i + rng.uniform(-0.015, 0.02)
        s = np.clip(t - at, 0, None)
        f = rng.uniform(520, 1250)
        out = out + (t > at) * (np.sin(2 * np.pi * f * s) + 0.6 * np.sin(2 * np.pi * f * 2.71 * s)) * np.exp(-s / rng.uniform(0.012, 0.03)) * rng.uniform(0.4, 0.9)
    return finish(out, 0.44)


def spell_drum(seed: int) -> np.ndarray:
    """Two beats on a war drum."""
    rng = np.random.default_rng(seed)
    t = t_axis(0.75)
    out = np.zeros(t.size)
    for at, a in ((0.0, 1.0), (0.24, 0.8)):
        k = int(at * RATE)
        n = t.size - k
        f = rng.uniform(82, 92) * (1 + 0.7 * np.exp(-t[:n] / 0.025))
        out[k:] += a * (np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-t[:n] / 0.14) + band(rng.normal(0, 1, n), 200, 1200) * np.exp(-t[:n] / 0.02) * 0.5)
    return finish(out, 0.42)


def spell_horn(seed: int) -> np.ndarray:
    """A short call on a war horn."""
    rng = np.random.default_rng(seed)
    dur = 0.9
    t = t_axis(dur)
    f = 233.0 * (1 + 0.5 * (t > 0.22)) * (1 + 0.006 * np.sin(2 * np.pi * 5 * t)) * rng.uniform(0.99, 1.01)
    ph = 2 * np.pi * np.cumsum(f) / RATE
    tone = sum(np.sin(ph * m) / m ** 1.15 for m in range(1, 8))
    env = np.minimum(1.0, t / 0.05) * np.minimum(1.0, (dur - t) / 0.3)
    return finish(lowpass(tone, 1500) * env, 0.3)


def spell_roots(seed: int) -> np.ndarray:
    """Roots break out of the ground: earth tears, wood creaks."""
    rng = np.random.default_rng(seed)
    dur = 0.8
    t = t_axis(dur)
    earth = band(rng.normal(0, 1, t.size), 90, 600) * np.exp(-((t - 0.12) / 0.14) ** 2)
    creak = band(rng.normal(0, 1, t.size) * (np.sin(2 * np.pi * (18 + 14 * t) * t) > 0.5), 260, 1300) * np.exp(-((t - 0.32) / 0.2) ** 2)
    bits = grains(rng, dur, 18, (0.002, 0.007), lambda r: r.uniform(0.1, 0.4), (0.2, 0.7))
    bits = np.pad(bits, (0, max(t.size - bits.size, 0)))[:t.size]
    return finish(earth * 1.3 + creak + band(bits, 500, 3000) * 0.7, 0.4)


def line_strain(seed: int) -> np.ndarray:
    """The line under load and the rod creaking: a thin, wavering whine with a woody creak."""
    rng = np.random.default_rng(seed)
    dur = 0.7
    t = t_axis(dur)
    f = rng.uniform(1800, 2300) * (1 + 0.02 * np.sin(2 * np.pi * rng.uniform(5, 9) * t))
    whine = np.sin(2 * np.pi * np.cumsum(f) / RATE) * 0.25
    creak = band(rng.normal(0, 1, t.size) * (np.sin(2 * np.pi * 23 * t) > 0.6), 300, 1500) * 0.6
    env = np.minimum(1.0, t / 0.08) * np.minimum(1.0, (dur - t) / 0.15)
    return finish((whine + creak) * env, 0.32)


def line_warning(seed: int) -> np.ndarray:
    """Critical tension: a sharp rising creak and a high twang, close to breaking."""
    rng = np.random.default_rng(seed)
    dur = 0.45
    t = t_axis(dur)
    f = 2600 * (1 + 0.5 * t / dur)
    twang = np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-t / 0.2) * 0.5
    creak = band(rng.normal(0, 1, t.size) * (np.sin(2 * np.pi * 41 * t) > 0.3), 500, 2500) * np.exp(-t / 0.25)
    return finish(twang + creak, 0.45)


def fish_splash(seed: int) -> np.ndarray:
    """A fish thrashing at the surface: a burst of splashing water."""
    rng = np.random.default_rng(seed)
    dur = 0.6
    t = t_axis(dur)
    body = band(rng.normal(0, 1, t.size), 400, 6000) * np.exp(-t / 0.12)
    drops = band(grains(rng, dur, 30, (0.002, 0.008), lambda r: r.uniform(0.05, 0.5), (0.05, 0.25)), 1500, 9000)
    return finish(body + 0.8 * drops, 0.55)


def line_snap(seed: int) -> np.ndarray:
    """The line snapping: a hard crack and the rod whipping back with a twang."""
    rng = np.random.default_rng(seed)
    dur = 0.5
    t = t_axis(dur)
    crack = band(rng.normal(0, 1, t.size), 1500, 10000) * np.exp(-t / 0.01)
    twang = np.sin(2 * np.pi * np.cumsum(900 * (1 - 0.5 * t / dur)) / RATE) * np.exp(-t / 0.12) * 0.5
    whip = swish(rng, 0.2, 0.02, 600, 3000)
    x = crack + twang
    place(x, whip, 0.02, 0.6)
    return finish(x, 0.6)


def fish_catch(seed: int) -> np.ndarray:
    """Landing a fish: a wet flop on the bank and a small rising chime."""
    rng = np.random.default_rng(seed)
    dur = 0.9
    t = t_axis(dur)
    flop = band(rng.normal(0, 1, t.size), 200, 3000) * np.exp(-t / 0.05)
    x = flop * 0.7
    for i, note in enumerate((523.25, 659.25, 783.99)):
        n = int(0.5 * RATE)
        tc = np.arange(n) / RATE
        tone = (np.sin(2 * np.pi * note * tc) + 0.3 * np.sin(4 * np.pi * note * tc)) * np.exp(-tc / 0.18)
        place(x, tone * 0.35, 0.12 + i * 0.09)
    return finish(x, 0.5)


def fish_approach(seed: int) -> np.ndarray:
    """Something stirring under the float: a few soft bubbles rising."""
    rng = np.random.default_rng(seed)
    dur = 0.7
    x = np.zeros(int(dur * RATE))
    for _ in range(5):
        n = int(0.05 * RATE)
        tc = np.arange(n) / RATE
        bub = np.sin(2 * np.pi * rng.uniform(400, 800) * (1 + 1.5 * tc / tc[-1]) * tc) * np.exp(-tc / 0.015)
        place(x, bub * rng.uniform(0.2, 0.45), rng.uniform(0.0, 0.6))
    return finish(lowpass(x, 3000), 0.22)


def reel_good(seed: int) -> np.ndarray:
    """A good reel: a quick run of ratchet clicks and the line hissing in."""
    rng = np.random.default_rng(seed)
    x = np.zeros(int(0.3 * RATE))
    for i in range(6):
        n = int(0.005 * RATE)
        tc = np.arange(n) / RATE
        click = band(rng.normal(0, 1, n), 2500, 9000) * np.exp(-tc / 0.001)
        place(x, click * rng.uniform(0.5, 0.9), i * 0.028)
    t = t_axis(0.3)
    hiss = band(rng.normal(0, 1, t.size), 3000, 8000) * np.exp(-t / 0.08) * 0.25
    return finish(x + hiss, 0.4)


def reel_perfect(seed: int) -> np.ndarray:
    """A perfect reel: crisp ratchet clicks under a soft, bright bell (pleasant, not loud)."""
    rng = np.random.default_rng(seed)
    x = reel_good(seed) * 0.6
    x = np.pad(x, (0, int(0.25 * RATE)))
    tc = np.arange(int(0.5 * RATE)) / RATE
    note = rng.choice([880.0, 987.77])
    bell = (np.sin(2 * np.pi * note * tc) + 0.4 * np.sin(2 * np.pi * note * 2.01 * tc)) * np.exp(-tc / 0.16)
    place(x, bell * 0.35, 0.02)
    return finish(x, 0.45)


def reel_miss(seed: int) -> np.ndarray:
    """A missed reel: the reel slipping (a grinding rattle), a dull thump and the fish thrashing."""
    rng = np.random.default_rng(seed)
    dur = 0.45
    t = t_axis(dur)
    grind = band(rng.normal(0, 1, t.size) * (np.sin(2 * np.pi * 60 * t) > 0.2), 600, 3500) * np.exp(-t / 0.12) * 0.6
    thump = np.sin(2 * np.pi * np.cumsum(140 * (1 - 0.4 * t / dur)) / RATE) * np.exp(-t / 0.05)
    splash = band(rng.normal(0, 1, t.size), 800, 6000) * np.exp(-((t - 0.12) / 0.06) ** 2) * 0.4
    return finish(grind + thump * 0.7 + splash, 0.5)


def pant(seed: int) -> np.ndarray:
    """One tired breath: a short breathy push out, a softer pull in after it."""
    rng = np.random.default_rng(seed)
    t = t_axis(0.5)
    n = rng.normal(0, 1, t.size)
    out = band(n, 500, 1900) * np.exp(-((t - 0.09) / 0.055) ** 2)
    back = band(n, 1100, 3200) * np.exp(-((t - 0.33) / 0.06) ** 2) * 0.35
    return finish(out + back, 0.4)


def hoof_step(seed: int) -> np.ndarray:
    """A hoof on beaten earth: a dull, round clop with a little grit."""
    rng = np.random.default_rng(seed)
    dur = 0.16
    t = t_axis(dur)
    f = rng.uniform(150, 190)
    body = np.sin(2 * np.pi * (f * t - 180 * t * t)) * np.exp(-t / 0.022)
    knock = band(rng.normal(0, 1, t.size), 500, 1300) * np.exp(-t / 0.01) * 0.5
    grit = band(grains(rng, dur, 8, (0.002, 0.006), lambda r: r.uniform(0.01, 0.08), (0.05, 0.2)), 900, 4000)
    return finish(body + knock + grit * 0.35, 0.5)


def _voice(rng: np.random.Generator, pitch: np.ndarray, env: np.ndarray, breath: float) -> np.ndarray:
    """A horse's throat: a buzzy tone through three formants, with breath in it."""
    phase = 2 * np.pi * np.cumsum(pitch) / RATE
    buzz = sum(np.sin(phase * k + k) / k ** 0.9 for k in range(1, 12))
    noise = rng.normal(0, 1, pitch.size)
    x = band(buzz, 600, 1300) + band(buzz, 1500, 2600) * 0.7 + lowpass(buzz, 600) * 0.35 + band(noise, 900, 3800) * breath
    return x * env


def town_bell(seed: int) -> np.ndarray:
    """The guard's bell: one good stroke that hangs in the air."""
    rng = np.random.default_rng(seed)
    t = t_axis(2.4)
    f = rng.uniform(430, 440)
    bell = sum(a * np.sin(2 * np.pi * f * m * t + rng.uniform(0, 6)) * np.exp(-t / d) for m, a, d in ((0.5, 0.5, 1.1), (1, 0.7, 0.8), (1.19, 0.35, 0.6), (1.5, 0.25, 0.5), (2.0, 0.4, 0.42), (2.74, 0.22, 0.24), (4.1, 0.12, 0.1)))
    clap = band(rng.normal(0, 1, t.size), 900, 5000) * np.exp(-t / 0.012) * 0.6
    return finish((bell + clap) * np.minimum(1.0, t / 0.002) * np.minimum(1.0, (2.4 - t) / 0.4), 0.42)


def lute_string(seed: int) -> np.ndarray:
    """One plucked gut string."""
    rng = np.random.default_rng(seed)
    t = t_axis(0.9)
    f = 293.7
    tone = sum(np.sin(2 * np.pi * f * m * (1 + 0.0006 * m) * t) * np.exp(-t * (3.2 + 1.7 * m)) / m ** 1.1 for m in range(1, 9))
    nail = band(rng.normal(0, 1, t.size), 1200, 6000) * np.exp(-t / 0.006) * 0.35
    return finish((tone + nail) * np.minimum(1.0, t / 0.002), 0.34)


def horse_neigh(seed: int) -> np.ndarray:
    """A whinny: it leaps up high, then shakes its way down into a nicker."""
    rng = np.random.default_rng(seed)
    dur = rng.uniform(1.15, 1.35)
    t = t_axis(dur)
    u = t / dur
    base = np.interp(u, [0, 0.12, 0.3, 0.7, 1], [520, 900, 840, 520, 300]) * rng.uniform(0.94, 1.06)
    shake = 1 + np.interp(u, [0, 0.2, 0.5, 1], [0.01, 0.05, 0.11, 0.08]) * np.sin(2 * np.pi * np.cumsum(np.interp(u, [0, 1], [13, 9])) / RATE)
    env = np.interp(u, [0, 0.05, 0.3, 0.75, 1], [0, 1, 0.9, 0.5, 0]) * (0.75 + 0.25 * np.sin(2 * np.pi * 11 * t))
    return finish(_voice(rng, base * shake, env, 0.5), 0.42)


def horse_snort(seed: int) -> np.ndarray:
    """Air blown through loose lips."""
    rng = np.random.default_rng(seed)
    dur = 0.55
    t = t_axis(dur)
    env = np.interp(t / dur, [0, 0.08, 0.5, 1], [0, 1, 0.55, 0])
    flap = 0.45 + 0.55 * np.abs(np.sin(np.pi * np.cumsum(np.interp(t / dur, [0, 1], [26, 15])) / RATE)) ** 1.5
    return finish(band(rng.normal(0, 1, t.size), 180, 2200) * env * flap, 0.32)


def whistle(seed: int) -> np.ndarray:
    """Two fingers in the mouth: up, and up again."""
    rng = np.random.default_rng(seed)
    dur = 0.75
    t = t_axis(dur)
    f = np.interp(t, [0, 0.12, 0.24, 0.3, 0.42, 0.6, 0.75], [1500, 2100, 2000, 1500, 2300, 2650, 2500])
    env = np.interp(t, [0, 0.03, 0.2, 0.25, 0.3, 0.34, 0.6, 0.75], [0, 1, 0.9, 0, 0, 1, 0.8, 0])
    tone = np.sin(2 * np.pi * np.cumsum(f) / RATE + 0.3 * np.sin(2 * np.pi * 6 * t))
    air = band(rng.normal(0, 1, t.size), 1600, 3400) * 0.18
    return finish((tone + air) * env, 0.3)


def griffin_cry(seed: int) -> np.ndarray:
    """An eagle's scream from a chest as big as a lion's: a high tearing note falling off, a growl under it."""
    rng = np.random.default_rng(seed)
    dur = rng.uniform(0.95, 1.15)
    t = t_axis(dur)
    u = t / dur
    f = np.interp(u, [0, 0.08, 0.35, 1], [1500, 2350, 2150, 1250]) * rng.uniform(0.92, 1.05)
    f = f * (1 + 0.03 * np.sin(2 * np.pi * 31 * t)) * (1 + lowpass(rng.normal(0, 1, t.size), 60) * 0.12)
    phase = 2 * np.pi * np.cumsum(f) / RATE
    scream = np.sin(phase) + 0.55 * np.sin(phase * 2 + 1) + 0.3 * np.sin(phase * 0.5) + band(rng.normal(0, 1, t.size), 1500, 5200) * 0.7
    growl = band(np.sign(np.sin(2 * np.pi * np.cumsum(np.interp(u, [0, 1], [96, 70])) / RATE)) + rng.normal(0, 0.6, t.size), 90, 700) * 0.55
    env = np.interp(u, [0, 0.04, 0.4, 1], [0, 1, 0.75, 0])
    return finish((scream + growl) * env, 0.34)


def wing_beat(seed: int) -> np.ndarray:
    """One stroke of great wings: a deep push of air with a feathery edge."""
    rng = np.random.default_rng(seed)
    dur = 0.42
    t = t_axis(dur)
    env = np.interp(t / dur, [0, 0.22, 0.5, 1], [0, 1, 0.4, 0]) ** 1.3
    n = rng.normal(0, 1, t.size)
    low = band(n, 60, 260) * 1.6 + band(n, 260, 900) * 0.6
    edge = band(grains(rng, dur, 26, (0.004, 0.014), lambda r: r.uniform(0.04, 0.3), (0.1, 0.35)), 900, 4200)
    return finish(low * env + edge * env * 0.35, 0.4)


def high_wind(seed: int) -> np.ndarray:
    """Four seconds of wind high up, that close on themselves."""
    rng = np.random.default_rng(seed)
    n = int(RATE * 4.8)
    x = rng.normal(0, 1, n)
    t = np.arange(n) / RATE
    slow = lowpass(rng.normal(0, 1, n), 1.2)
    slow = slow / (np.abs(slow).max() + 1e-9)
    y = band(x, 140, 620) * (0.8 + 0.4 * slow) + band(x, 620, 1700) * (0.28 + 0.24 * slow)
    k = int(RATE * 0.8)
    fade = np.linspace(0, 1, k)
    y[:k] = y[:k] * np.sqrt(fade) + y[-k:] * np.sqrt(1 - fade)
    y = y[:-k]
    return y / np.abs(y).max() * 0.4


def hen_cluck(seed: int) -> np.ndarray:
    """Buk buk buk... bukAWK, sometimes."""
    rng = np.random.default_rng(seed)
    dur = 0.95
    x = np.zeros_like(t_axis(dur))
    at = 0.02
    calls = rng.integers(2, 5)
    for k in range(calls):
        last = k == calls - 1 and seed % 2 == 0
        n = int((0.24 if last else 0.07) * RATE)
        u = np.linspace(0, 1, n)
        f = np.interp(u, [0, 0.3, 1], [560, 980, 700] if last else [520, 610, 380]) * rng.uniform(0.95, 1.05)
        ph = 2 * np.pi * np.cumsum(f) / RATE
        v = np.sin(ph) + 0.6 * np.sin(2 * ph) + 0.4 * np.sin(3 * ph) + rng.normal(0, 0.15, n)
        place(x, band(v, 350, 3600) * np.interp(u, [0, 0.1, 0.6, 1], [0, 1, 0.7, 0]), at)
        at += n / RATE + rng.uniform(0.06, 0.11)
    return finish(x, 0.3)


def _lowing(rng, dur, pitch, shape, shake, rate, low, high):
    """A long animal call: a buzzing throat through a big mouth."""
    t = t_axis(dur)
    u = t / dur
    f = pitch * np.interp(u, *shape) * (1 + shake * np.sin(2 * np.pi * rate * t))
    ph = 2 * np.pi * np.cumsum(f) / RATE
    v = sum(np.sin(ph * k + k) / k ** 0.8 for k in range(1, 9)) + rng.normal(0, 0.25, t.size)
    mouth = np.interp(u, [0, 0.25, 0.7, 1], [0.25, 1, 0.9, 0.3])
    return (band(v, low, high * 0.45) * (1.2 - 0.5 * mouth) + band(v, high * 0.4, high) * mouth) * np.interp(u, [0, 0.08, 0.7, 1], [0, 1, 0.85, 0])


def cow_moo(seed: int) -> np.ndarray:
    """Mmmmoooo."""
    rng = np.random.default_rng(seed)
    return finish(_lowing(rng, rng.uniform(1.2, 1.5), rng.uniform(118, 138), ([0, 0.25, 0.7, 1], [0.85, 1.12, 1.05, 0.8]), 0.012, 5, 90, 1100), 0.36)


def sheep_baa(seed: int) -> np.ndarray:
    """Baa-a-a-a."""
    rng = np.random.default_rng(seed)
    dur = rng.uniform(0.65, 0.85)
    t = t_axis(dur)
    return finish(_lowing(rng, dur, rng.uniform(290, 340), ([0, 0.2, 1], [0.95, 1.05, 0.88]), 0.05, 13, 260, 2600) * (0.7 + 0.3 * np.sin(2 * np.pi * 13 * t)), 0.3)


def goat_bleat(seed: int) -> np.ndarray:
    """Meh-eh-eh: higher and more cross."""
    rng = np.random.default_rng(seed)
    dur = rng.uniform(0.5, 0.7)
    t = t_axis(dur)
    return finish(_lowing(rng, dur, rng.uniform(430, 510), ([0, 0.15, 1], [0.9, 1.08, 0.82]), 0.07, 17, 380, 3300) * (0.55 + 0.45 * np.sin(2 * np.pi * 17 * t)), 0.28)


def pig_grunt(seed: int) -> np.ndarray:
    """Two or three snuffling grunts."""
    rng = np.random.default_rng(seed)
    dur = 0.8
    x = np.zeros_like(t_axis(dur))
    at = 0.02
    for k in range(rng.integers(2, 4)):
        n = int(rng.uniform(0.11, 0.18) * RATE)
        u = np.linspace(0, 1, n)
        saw = np.mod(np.cumsum(np.interp(u, [0, 0.4, 1], [70, 105, 62]) * rng.uniform(0.95, 1.1)) / RATE, 1) * 2 - 1
        v = band(saw + rng.normal(0, 0.5, n), 140, 1500)
        place(x, v * np.interp(u, [0, 0.12, 0.6, 1], [0, 1, 0.6, 0]), at)
        at += n / RATE + rng.uniform(0.05, 0.12)
    return finish(x, 0.32)


def stag_bell(seed: int) -> np.ndarray:
    """A red deer's bell: a deep hollow call that sinks."""
    rng = np.random.default_rng(seed)
    dur = rng.uniform(1.0, 1.25)
    return finish(_lowing(rng, dur, rng.uniform(150, 172), ([0, 0.18, 0.6, 1], [0.8, 1.12, 1.0, 0.7]), 0.02, 9, 130, 1500), 0.34)


def wolf_howl(seed: int) -> np.ndarray:
    """One short howl: up, held, and down again."""
    rng = np.random.default_rng(seed)
    dur = rng.uniform(1.3, 1.55)
    t = t_axis(dur)
    u = t / dur
    f = np.interp(u, [0, 0.18, 0.62, 1], [300, 520, 500, 350]) * rng.uniform(0.95, 1.05) * (1 + 0.008 * np.sin(2 * np.pi * 5.5 * t))
    ph = 2 * np.pi * np.cumsum(f) / RATE
    x = np.sin(ph) + 0.42 * np.sin(2 * ph + 0.4) + 0.14 * np.sin(3 * ph)
    x = x + band(rng.normal(0, 1, t.size), 400, 1600) * 0.10
    return finish(x * np.interp(u, [0, 0.12, 0.6, 1], [0, 0.9, 1, 0]), 0.26)


def wolf_growl(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    x = np.zeros(int(0.9 * RATE))
    f = rng.uniform(62, 74)
    place(x, _growl(rng, 0.75, f, f * 1.1, 0.5, 120, 700, 26), 0.02)
    return finish(x, 0.3)


def bear_roar(seed: int) -> np.ndarray:
    """From deep in the chest, wide open, and rolling away."""
    rng = np.random.default_rng(seed)
    x = np.zeros(int(1.7 * RATE))
    f = rng.uniform(66, 78)
    place(x, _growl(rng, 1.4, f, f * 1.45, 0.75, 160, 900, 19), 0.02)
    place(x, 0.8 * _growl(rng, 1.3, f * 0.5, f * 0.72, 0.5, 60, 340, 12), 0.05)
    t = t_axis(1.3)
    place(x, 0.35 * band(rng.normal(0, 1, t.size), 500, 2200) * np.interp(t / 1.3, [0, 0.15, 0.6, 1], [0, 1, 0.6, 0]), 0.06)
    return finish(x, 0.62)


def lizard_hiss(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    dur = rng.uniform(0.5, 0.7)
    t = t_axis(dur)
    return finish(band(rng.normal(0, 1, t.size), 2200, 6500) * np.interp(t / dur, [0, 0.15, 0.5, 1], [0, 1, 0.7, 0]) * (0.8 + 0.2 * np.sin(2 * np.pi * 23 * t)), 0.16)


def hedgehog_snuffle(seed: int) -> np.ndarray:
    """Quick little breaths through a wet nose."""
    rng = np.random.default_rng(seed)
    x = np.zeros(int(0.8 * RATE))
    at = 0.02
    for k in range(rng.integers(4, 6)):
        n = int(rng.uniform(0.06, 0.1) * RATE)
        u = np.linspace(0, 1, n)
        place(x, band(rng.normal(0, 1, n), 700, 3200) * np.sin(np.pi * u) ** 1.5, at)
        at += n / RATE + rng.uniform(0.03, 0.06)
    return finish(x, 0.2)


def paw_step(seed: int) -> np.ndarray:
    """A soft foot on earth."""
    rng = np.random.default_rng(seed)
    t = t_axis(0.13)
    thud = np.sin(2 * np.pi * rng.uniform(70, 95) * t) * np.exp(-t / 0.022)
    return finish(thud + lowpass(rng.normal(0, 1, t.size), 1100) * np.exp(-t / 0.02) * 0.8, 0.16)


def _crackle(rng, dur: float, n: int, fade: float) -> np.ndarray:
    """Dry electric snaps, thick at first."""
    t = t_axis(dur)
    x = np.zeros(t.size)
    for _ in range(n):
        at = int(min(rng.exponential(fade), dur * 0.95) * RATE)
        m = int(rng.uniform(0.002, 0.012) * RATE)
        m = min(m, t.size - at)
        x[at:at + m] += rng.normal(0, 1, m) * np.exp(-np.linspace(0, 6, m)) * rng.uniform(0.3, 1.0)
    return highpass(x, 1500)


def storm_charge(seed: int) -> np.ndarray:
    """The raised shield gathers the storm: a hum that climbs, thick with snapping sparks."""
    rng = np.random.default_rng(seed)
    dur = 0.55
    t = t_axis(dur)
    k = t / dur
    f = 70 + 260 * k ** 2
    hum = np.sign(np.sin(2 * np.pi * np.cumsum(f) / RATE)) * 0.5 + np.sin(2 * np.pi * np.cumsum(f * 2.01) / RATE)
    hum = band(hum * (0.7 + 0.3 * np.sin(2 * np.pi * 48 * t)), 90, 2600) * k ** 1.5
    air = band(rng.normal(0, 1, t.size), 900, 5000) * k ** 3 * 0.5
    snaps = _crackle(rng, dur, 40, 0.3)[::-1]
    return finish((0.8 * hum + air + 0.8 * snaps) * np.clip((dur - t) / 0.02, 0, 1), 0.55)


def storm_strike(seed: int) -> np.ndarray:
    """Lightning hits right beside you: a splitting crack, the blow in the chest, thunder that rolls away."""
    rng = np.random.default_rng(seed)
    dur = 2.4
    t = t_axis(dur)
    crack = band(rng.normal(0, 1, t.size), 700, 9000) * (np.exp(-t / 0.018) + 0.55 * np.exp(-np.abs(t - 0.05) / 0.012) + 0.4 * np.exp(-np.abs(t - 0.1) / 0.03))
    f0 = rng.uniform(40, 48)
    boom = np.sin(2 * np.pi * np.cumsum(f0 * (1 + 2.2 * np.exp(-t / 0.03))) / RATE) * np.exp(-t / 0.3)
    roll = lowpass(rng.normal(0, 1, t.size), 170) * (np.exp(-t / 0.7) * (1 + 0.6 * np.sin(2 * np.pi * (2.3 * t + rng.random()))))
    return finish(1.2 * crack + 1.4 * boom + 1.6 * roll + 0.5 * _crackle(rng, dur, 60, 0.35), 0.95)


def storm_bolt(seed: int) -> np.ndarray:
    """One of the field's strikes: a sharp crack with a short thump under it and sparks after."""
    rng = np.random.default_rng(seed)
    dur = 1.0
    t = t_axis(dur)
    crack = band(rng.normal(0, 1, t.size), 900, 9000) * (np.exp(-t / 0.014) + 0.5 * np.exp(-np.abs(t - rng.uniform(0.03, 0.06)) / 0.01))
    f0 = rng.uniform(58, 74)
    boom = np.sin(2 * np.pi * np.cumsum(f0 * (1 + 2.0 * np.exp(-t / 0.02))) / RATE) * np.exp(-t / 0.13)
    roll = lowpass(rng.normal(0, 1, t.size), 260) * np.exp(-t / 0.26)
    return finish(1.1 * crack + 1.1 * boom + 0.9 * roll + 0.5 * _crackle(rng, dur, 45, 0.2), 0.85)


def storm_field(seed: int) -> np.ndarray:
    """The electric field on the ground: a low buzz that breathes, crackling all the time."""
    rng = np.random.default_rng(seed)
    dur = 2.6
    t = t_axis(dur)
    buzz = band(np.sign(np.sin(2 * np.pi * 50 * t)) + 0.6 * np.sign(np.sin(2 * np.pi * 100.7 * t)), 90, 1900) * (0.7 + 0.3 * np.sin(2 * np.pi * 5.3 * t))
    snaps = _crackle(rng, dur, 170, 5.0)
    env = np.clip(t / 0.08, 0, 1) * np.clip((dur - t) / 0.6, 0, 1)
    return finish((0.35 * buzz + snaps) * env, 0.4)


# ------------------------------------------------------------------ the goblins, and Sword & Shield's skills 5 to 10

def _growl(rng, dur, f0, f1, rasp, lo, hi, flutter=26.0):
    """A throat: a buzzing tone from f0 to f1 Hz, torn by a flutter, through two formants."""
    t = t_axis(dur)
    u = t / dur
    f = f0 + (f1 - f0) * u + f0 * 0.05 * np.sin(2 * np.pi * 7 * t + rng.uniform(0, 6))
    ph = 2 * np.pi * np.cumsum(f) / RATE
    buzz = np.tanh(2.4 * np.sin(ph)) + 0.5 * np.sign(np.sin(ph * 0.5)) + rng.normal(0, rasp, t.size)
    tear = 0.62 + 0.38 * np.sign(np.sin(2 * np.pi * flutter * t * (1 + 0.2 * u)))
    voice = band(buzz * lowpass(tear, 300), lo, lo * 2.2) + 0.7 * band(buzz, hi, hi * 1.6)
    return voice * np.clip(t / 0.018, 0, 1) * np.clip((dur - t) / (dur * 0.35), 0, 1) ** 1.2


def goblin_snarl(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    x = np.zeros(int(0.62 * RATE))
    f = rng.uniform(150, 200)
    place(x, _growl(rng, rng.uniform(0.18, 0.26), f, f * 1.35, 0.5, 500, 1700), 0.01)
    if rng.random() < 0.6:
        place(x, 0.8 * _growl(rng, 0.2, f * 1.3, f * 0.9, 0.5, 520, 1900), 0.27)
    return finish(x, 0.42)


def goblin_die(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    x = np.zeros(int(0.75 * RATE))
    f = rng.uniform(230, 290)
    place(x, _growl(rng, 0.5, f * 1.3, f * 0.5, 0.55, 600, 2000, 19), 0.0)
    t = t_axis(0.16)
    place(x, 0.9 * np.sin(2 * np.pi * 74 * t) * np.exp(-t * 26), 0.5)
    place(x, 0.3 * lowpass(rng.normal(0, 1, t.size), 900) * np.exp(-t * 30), 0.5)
    return finish(x, 0.45)


def goblin_roar(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    x = np.zeros(int(1.3 * RATE))
    f = rng.uniform(92, 110)
    place(x, _growl(rng, 1.1, f, f * 1.25, 0.7, 260, 1100, 22), 0.02)
    place(x, 0.7 * _growl(rng, 0.9, f * 0.5, f * 0.62, 0.4, 120, 480, 14), 0.08)
    return finish(x, 0.6)


def bow_shot(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    x = np.zeros(int(0.35 * RATE))
    t = t_axis(0.2)
    f = rng.uniform(190, 230)
    place(x, (np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 2.7 * t)) * np.exp(-t * 34), 0.0)
    place(x, 0.7 * band(rng.normal(0, 1, t.size), 1500, 5200) * np.sin(np.pi * np.clip(t / 0.18, 0, 1)) * np.exp(-t * 9), 0.015)
    return finish(x, 0.42)


def arrow_hit(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    x = np.zeros(int(0.28 * RATE))
    t = t_axis(0.22)
    f = rng.uniform(310, 380)
    place(x, np.sin(2 * np.pi * f * t) * np.exp(-t * 55) + 0.8 * lowpass(rng.normal(0, 1, t.size), 1800) * np.exp(-t * 90), 0.0)
    place(x, 0.25 * np.sin(2 * np.pi * 46 * t) * np.sin(2 * np.pi * f * 1.9 * t) * np.exp(-t * 16), 0.01)  # it quivers
    return finish(x, 0.38)


def club_slam(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    x = np.zeros(int(0.95 * RATE))
    t = t_axis(0.8)
    place(x, 1.3 * np.sin(2 * np.pi * np.cumsum(58 * np.exp(-t * 5) + 34) / RATE) * np.exp(-t * 6.5), 0.0)
    place(x, 0.8 * lowpass(rng.normal(0, 1, t.size), 420) * np.exp(-t * 9), 0.0)
    place(x, grains(rng, 0.7, 60, (0.004, 0.02), lambda r: 0.03 + r.random() ** 1.6 * 0.55, (0.05, 0.3)), 0.03)
    return finish(x, 0.7)


def goblin_fire(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    x = np.zeros(int(0.6 * RATE))
    t = t_axis(0.55)
    n = rng.normal(0, 1, t.size)
    place(x, band(n, 260, 1500) * np.clip(t / 0.03, 0, 1) * np.exp(-t * 7) * (0.7 + 0.3 * np.sin(2 * np.pi * 21 * t)), 0.0)
    f = 520 + 260 * np.exp(-t * 9)
    place(x, 0.28 * np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-t * 8), 0.0)
    return finish(x, 0.42)


def goblin_mend(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    x = np.zeros(int(1.1 * RATE))
    t = t_axis(1.0)
    for k, r in enumerate((1.0, 1.5, 1.19)):
        f = 196 * r * (1 + 0.012 * np.sin(2 * np.pi * 5 * t + k))
        place(x, 0.4 * np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.sin(np.pi * t / t[-1]) ** 1.3, 0.02 * k)
    place(x, 0.12 * band(rng.normal(0, 1, t.size), 1800, 4200) * np.sin(np.pi * t / t[-1]) ** 2, 0.0)
    return finish(x, 0.36)


def _ring(rng, dur, partials, decay, bright=1.0):
    """Struck steel: partials that don't belong together, the high ones gone first."""
    t = t_axis(dur)
    x = np.zeros_like(t)
    for i, f in enumerate(partials):
        f *= rng.uniform(0.985, 1.015)
        x += bright ** i / (1 + 0.5 * i) * np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) * np.exp(-t * decay * (1 + 0.45 * i))
    return x


def charge_rush(seed: int) -> np.ndarray:
    """A run-up: air torn by the shield, feet drumming."""
    rng = np.random.default_rng(seed)
    x = np.zeros(int(0.9 * RATE))
    t = t_axis(0.85)
    u = t / t[-1]
    place(x, band(rng.normal(0, 1, t.size), 160, 1100) * np.sin(np.pi * u ** 0.6) ** 1.5 * 0.9, 0.0)
    for k in range(5):
        s = t_axis(0.09)
        place(x, 0.7 * np.sin(2 * np.pi * 68 * s) * np.exp(-s * 42) + 0.3 * lowpass(rng.normal(0, 1, s.size), 700) * np.exp(-s * 60), 0.08 + k * 0.105)
    return finish(x, 0.5)


def charge_hit(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    x = np.zeros(int(0.9 * RATE))
    t = t_axis(0.5)
    place(x, 1.2 * np.sin(2 * np.pi * np.cumsum(92 * np.exp(-t * 9) + 38) / RATE) * np.exp(-t * 10), 0.0)
    place(x, 0.5 * _ring(rng, 0.7, (212, 331, 517, 806, 1270), 9), 0.0)
    place(x, 0.6 * lowpass(rng.normal(0, 1, t.size), 1500) * np.exp(-t * 30), 0.0)
    return finish(x, 0.68)


def pin_thrust(seed: int) -> np.ndarray:
    """A blade let go like an arrow: a hiss that rises and stops short, a thin high ring."""
    rng = np.random.default_rng(seed)
    x = np.zeros(int(0.6 * RATE))
    t = t_axis(0.15)
    place(x, highpass(rng.normal(0, 1, t.size), 2400) * (t / t[-1]) ** 2.2, 0.0)
    place(x, 0.5 * _ring(rng, 0.42, (1870, 2790, 4130, 6050), 13, 0.8), 0.14)
    s = t_axis(0.06)
    place(x, 0.8 * band(rng.normal(0, 1, s.size), 900, 3800) * np.exp(-s * 70), 0.14)
    return finish(x, 0.5)


def bulwark(seed: int) -> np.ndarray:
    """A shield set down like a door: a deep strike that goes on ringing."""
    rng = np.random.default_rng(seed)
    x = np.zeros(int(1.7 * RATE))
    t = t_axis(0.4)
    place(x, np.sin(2 * np.pi * 62 * t) * np.exp(-t * 13), 0.0)
    place(x, 0.8 * _ring(rng, 1.6, (147, 221, 312, 467, 661, 940), 2.6, 0.9), 0.0)
    place(x, 0.4 * band(rng.normal(0, 1, t.size), 400, 2400) * np.exp(-t * 34), 0.0)
    return finish(x, 0.6)


def bulwark_hit(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    x = np.zeros(int(0.5 * RATE))
    place(x, _ring(rng, 0.45, (392, 588, 905, 1370, 2100), 13, 0.9), 0.0)
    return finish(x, 0.42)


def execution(seed: int) -> np.ndarray:
    """All his weight in one blow: the fall, the edge, the ground."""
    rng = np.random.default_rng(seed)
    x = np.zeros(int(1.5 * RATE))
    t = t_axis(0.2)
    place(x, 0.7 * band(rng.normal(0, 1, t.size), 500, 3600) * (t / t[-1]) ** 1.8, 0.0)
    s = t_axis(1.1)
    place(x, 1.5 * np.sin(2 * np.pi * np.cumsum(70 * np.exp(-s * 6) + 29) / RATE) * np.exp(-s * 4.6), 0.19)
    place(x, 0.8 * lowpass(rng.normal(0, 1, s.size), 520) * np.exp(-s * 8), 0.19)
    place(x, 0.42 * _ring(rng, 0.9, (268, 402, 655, 1010, 1640, 2570), 7, 0.92), 0.19)
    place(x, grains(rng, 0.9, 80, (0.004, 0.03), lambda r: 0.04 + r.random() ** 1.8 * 0.7, (0.05, 0.28)), 0.21)
    return finish(x, 0.8)


def guard_ready(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    x = np.zeros(int(0.5 * RATE))
    t = t_axis(0.09)
    place(x, 0.4 * band(rng.normal(0, 1, t.size), 1200, 5000) * np.sin(np.pi * t / t[-1]), 0.0)
    place(x, 0.6 * _ring(rng, 0.42, (733, 1100, 1650, 2480), 9, 0.85), 0.06)
    return finish(x, 0.34)


def guard_clash(seed: int) -> np.ndarray:
    """The blow is thrown back: two plates of steel, hard and bright."""
    rng = np.random.default_rng(seed)
    x = np.zeros(int(1.0 * RATE))
    t = t_axis(0.12)
    place(x, highpass(rng.normal(0, 1, t.size), 1800) * np.exp(-t * 60), 0.0)
    place(x, _ring(rng, 0.9, (523, 787, 1190, 1760, 2690, 3910), 5.5, 0.95), 0.0)
    place(x, 0.7 * np.sin(2 * np.pi * 88 * t) * np.exp(-t * 26), 0.0)
    return finish(x, 0.68)


def counter_slash(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    x = np.zeros(int(0.8 * RATE))
    t = t_axis(0.3)
    u = t / t[-1]
    sweep_ = rng.normal(0, 1, t.size)
    place(x, (band(sweep_, 700, 2200) * (1 - u) + band(sweep_, 2200, 6400) * u) * np.sin(np.pi * u) ** 1.6, 0.0)
    place(x, 0.45 * _ring(rng, 0.55, (640, 1015, 1530, 2380), 10), 0.13)
    s = t_axis(0.3)
    place(x, 0.7 * np.sin(2 * np.pi * np.cumsum(110 * np.exp(-s * 12) + 46) / RATE) * np.exp(-s * 14), 0.13)
    return finish(x, 0.62)


def rally(seed: int) -> np.ndarray:
    """Sword on shield, and the ring goes out over the field; under it a low horn of a tone."""
    rng = np.random.default_rng(seed)
    x = np.zeros(int(2.0 * RATE))
    t = t_axis(0.05)
    place(x, highpass(rng.normal(0, 1, t.size), 1500) * np.exp(-t * 80), 0.0)
    place(x, _ring(rng, 1.9, (196, 294, 441, 588, 882, 1323, 1985), 2.1, 0.94), 0.0)
    s = t_axis(1.5)
    swell = np.sin(np.pi * np.clip(s / 1.5, 0, 1)) ** 1.2
    place(x, 0.5 * lowpass(np.tanh(2 * np.sin(2 * np.pi * 98 * s)) + 0.6 * np.sin(2 * np.pi * 147 * s), 700) * swell, 0.16)
    return finish(x, 0.62)


SETS = {
    "grass_rustle": (grass_rustle, 5),
    "leaves_rustle": (leaves_rustle, 4),
    "twig_snap": (twig_snap, 4),
    "tree_bump": (tree_bump, 3),
    "trunk_knock": (trunk_knock, 3),
    "axe_chop": (axe_chop, 4),
    "tree_fall": (tree_fall, 2),
    "tree_crash": (tree_crash, 2),
    "wood_break": (wood_break, 3),
    "pick_hit": (pick_hit, 4),
    "rock_break": (rock_break, 3),
    "tool_clink": (tool_clink, 3),
    "pluck": (pluck, 3),
    "dash_whoosh": (dash_whoosh, 3),
    "skill_slash": (skill_slash, 3),
    "skill_thrust": (skill_thrust, 3),
    "potion_drink": (potion_drink, 3),
    "crow_caw": (crow_caw, 3),
    "squirrel_chitter": (squirrel_chitter, 2),
    "wings_flap": (wings_flap, 2),
    "frog_croak": (frog_croak, 3),
    "water_plop": (water_plop, 2),
    "shield_slam": (shield_slam, 3),
    "puddle_step": (puddle_step, 4),
    "fishing_cast": (fishing_cast, 2),
    "bobber_plop": (bobber_plop, 3),
    "fish_nibble": (fish_nibble, 3),
    "fish_bite": (fish_bite, 2),
    "reel_click": (reel_click, 3),
    "line_strain": (line_strain, 2),
    "line_warning": (line_warning, 2),
    "fish_splash": (fish_splash, 3),
    "line_snap": (line_snap, 2),
    "fish_catch": (fish_catch, 2),
    "fish_approach": (fish_approach, 2),
    "reel_good": (reel_good, 3),
    "reel_perfect": (reel_perfect, 2),
    "reel_miss": (reel_miss, 3),
    "shield_block": (shield_block, 3),
    "shield_break": (shield_break, 2),
    "shield_ready": (shield_ready, 1),
    "pant": (pant, 3),
    "hoof_step": (hoof_step, 5),
    "horse_neigh": (horse_neigh, 2),
    "horse_snort": (horse_snort, 2),
    "whistle": (whistle, 1),
    "griffin_cry": (griffin_cry, 3),
    "wing_beat": (wing_beat, 3),
    "high_wind": (high_wind, 1),
    "hen_cluck": (hen_cluck, 4),
    "cow_moo": (cow_moo, 3),
    "sheep_baa": (sheep_baa, 3),
    "goat_bleat": (goat_bleat, 3),
    "pig_grunt": (pig_grunt, 3),
    "ice_skid": (ice_skid, 3),
    "spell_fire": (spell_fire, 3),
    "spell_frost": (spell_frost, 3),
    "spell_dark": (spell_dark, 2),
    "spell_holy": (spell_holy, 2),
    "spell_thunder": (spell_thunder, 3),
    "spell_drum": (spell_drum, 2),
    "spell_horn": (spell_horn, 2),
    "spell_roots": (spell_roots, 3),
    "spell_wail": (spell_wail, 2),
    "spell_rumble": (spell_rumble, 2),
    "spell_stone": (spell_stone, 2),
    "gate_creak": (gate_creak, 3),
    "cricket": (cricket, 4),
    "bee_buzz": (bee_buzz, 3),
    "sparrow_chirp": (sparrow_chirp, 4),
    "mouse_squeak": (mouse_squeak, 2),
    "owl_screech": (owl_screech, 2),
    "town_bell": (town_bell, 1),
    "lute_string": (lute_string, 2),
    "crushing_slash": (crushing_slash, 3),
    "storm_charge": (storm_charge, 2),
    "storm_strike": (storm_strike, 2),
    "storm_bolt": (storm_bolt, 4),
    "storm_field": (storm_field, 1),
    "shield_sweep": (shield_sweep, 3),
    "crescent_slash": (crescent_slash, 3),
    "blade_cut": (blade_cut, 3),
    "spell_wind": (spell_wind, 2),
    "spell_water": (spell_water, 2),
    "spell_poison": (spell_poison, 2),
    "spell_blood": (spell_blood, 2),
    "spell_bone": (spell_bone, 2),
    "goblin_snarl": (goblin_snarl, 5),
    "goblin_die": (goblin_die, 4),
    "goblin_roar": (goblin_roar, 3),
    "bow_shot": (bow_shot, 3),
    "arrow_hit": (arrow_hit, 3),
    "club_slam": (club_slam, 3),
    "goblin_fire": (goblin_fire, 3),
    "goblin_mend": (goblin_mend, 2),
    "charge_rush": (charge_rush, 2),
    "charge_hit": (charge_hit, 3),
    "pin_thrust": (pin_thrust, 3),
    "bulwark": (bulwark, 2),
    "bulwark_hit": (bulwark_hit, 3),
    "execution": (execution, 2),
    "guard_ready": (guard_ready, 2),
    "guard_clash": (guard_clash, 3),
    "counter_slash": (counter_slash, 3),
    "rally": (rally, 2),
    "stag_bell": (stag_bell, 2),
    "wolf_howl": (wolf_howl, 2),
    "wolf_growl": (wolf_growl, 2),
    "bear_roar": (bear_roar, 2),
    "lizard_hiss": (lizard_hiss, 2),
    "hedgehog_snuffle": (hedgehog_snuffle, 3),
    "paw_step": (paw_step, 5),
}


def main() -> None:
    import sys
    only = set(sys.argv[1:])
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (make, count) in SETS.items():
        if only and name not in only:
            continue
        for i in range(count):
            data = make(1000 * (list(SETS).index(name) + 1) + i)
            path = OUT / f"{name}_{i + 1}.wav"
            wavfile.write(path, RATE, (data * 32767).astype(np.int16))
            print(f"{path.relative_to(OUT.parent.parent.parent)}  {data.size / RATE:.2f}s")


if __name__ == "__main__":
    main()
