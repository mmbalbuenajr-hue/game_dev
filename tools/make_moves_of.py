#!/usr/bin/env python3
"""How the other peoples of the forest move, on the goblins' skeleton (docs/factions.md): what each stance is, whose way of going it has, and the clips
the goblins don't know -> data/monsters/<family>/moves.json + moves.poses. Read make_goblin_moves.py first: what can be said of a moment is there.
  python3 tools/make_moves_of.py [family ..]
"""
import math
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
import make_goblin_moves as m  # noqa: E402
from make_goblin_moves import play, ready, rest  # noqa: E402

READY, FROM, LOOPS = m.READY, m.FROM, m.LOOPS


def stance(name: str, family: str, body: str, like: str, **more) -> None:
    FROM[name] = (family, body, like)
    READY[name] = READY[like] | more


# ================================================================== three more goblins
stance("scout", "goblins", "special", "grunt", lean=(9, 0), pelvis=(0, 0, -0.10))
stance("shieldbearer", "goblins", "special", "spear", pelvis=(0, 0, -0.18), lean=(12, 0), hand_r=(0.80, 0.10, -0.50), hand_l=(-0.16, 0.82, -0.28), w=(0.2, 0.55, 0.80))
stance("assassin", "goblins", "special", "grunt", pelvis=(0, 0, -0.24), lean=(26, 0), nod=-20, hand_r=(0.72, 0.42, -0.50), hand_l=(-0.72, 0.42, -0.50), w=(0.30, 0.80, 0.10))

stance("captain", "goblins", "chief", "chief", pelvis=(0, 0, -0.10), lean=(8, 0), chest=-6, hand_r=(0.86, 0.14, -0.52), hand_l=(-0.20, 0.82, -0.36), w=(0.2, 0.5, 0.84), two=0)


def horn(kind):
    """The horn goes to his mouth: every goblin for a mile knows now."""
    up = dict(pelvis=(0, 0, 0.0), lean=(-10, 0), nod=-24, hand_l=(-0.10, 0.44, 0.24), hand_r=(0.8, 0.0, -0.6), foot_l=(-0.08, 0.2, 0))
    return play(kind, [(0, {}), (0.40, up), (0.62, up), (0.80, up | {"lean": (-14, 0)}), (1.5, up | {"lean": (-12, 0)}), (1.9, {})]), 1.9, {"hit": [0.75]}


def shove(kind):
    """All of him behind the shield."""
    back = dict(pelvis=(0, -0.20, -0.26), chest=-18, lean=(16, 0), hand_l=(-0.20, 0.56, -0.26))
    out = dict(pelvis=(0, 0.42, -0.24), chest=24, lean=(28, 0), nod=-14, hand_l=(-0.06, 1.02, -0.18), hand_r=(0.85, -0.3, -0.5), foot_l=(-0.05, 0.8, 0), foot_r=(0.08, -0.35, 0))
    return play(kind, [(0, {}), (0.32, back), (0.46, back), (0.56, out), (0.78, out), (1.2, {})]), 1.2, {"hit": [0.56]}


def flurry(kind):
    """Left, right, left: small quick cuts."""
    r = dict(pelvis=(0, 0.14, -0.26), chest=-34, lean=(26, 0), nod=-18, hand_r=(0.02, 0.98, -0.24), w=(-0.5, 0.86, 0), hand_l=(-0.8, -0.2, -0.2), foot_l=(0, 0.5, 0))
    l = r | dict(pelvis=(0, 0.26, -0.26), chest=36, hand_r=(0.8, -0.3, 0.0), hand_l=(-0.02, 0.98, -0.24), w=(0.6, -0.3, 0.6), foot_r=(0, 0.4, 0))
    back = dict(pelvis=(0, -0.1, -0.34), chest=40, lean=(20, 0), hand_r=(0.8, -0.4, 0.2), hand_l=(-0.6, 0.5, -0.2), w=(0.4, -0.6, 0.6))
    return play(kind, [(0, {}), (0.26, back), (0.36, back), (0.44, r), (0.62, l), (0.80, r | {"pelvis": (0, 0.38, -0.28)}), (0.98, r | {"pelvis": (0, 0.38, -0.28)}), (1.35, {})]), 1.35, {"hit": [0.44, 0.62, 0.80]}


# ================================================================== the dead
stance("skeleton", "dead", "skeleton", "spear", pelvis=(0, 0, -0.08), lean=(5, 3), nod=4, chest=-12, hand_r=(0.78, 0.30, -0.42), hand_l=(-0.62, 0.46, -0.40), w=(0.08, 0.70, 0.70))
stance("bone_archer", "dead", "skeleton", "archer", lean=(3, 0), nod=4)
stance("corpse", "dead", "corpse", "brute", pelvis=(0, 0, -0.10), lean=(16, 5), nod=10, hand_r=(0.62, 0.66, -0.52), hand_l=(-0.70, 0.52, -0.62), w=(0, 1, 0))
stance("dknight", "dead", "dknight", "chief", lean=(3, 0), nod=2)
stance("necro", "dead", "necro", "shaman", lean=(6, 0), hand_l=(-0.62, 0.42, -0.40))
stance("wraith", "dead", "wraith", "shaman", pelvis=(0, 0, 0.14), lean=(12, 0), nod=0, hand_r=(0.70, 0.48, -0.30), hand_l=(-0.62, 0.62, -0.30), w=(-0.55, 0.25, 0.80), two=0.0)
# the giant: his sword's point drags on the ground beside him
stance("forgotten", "dead", "forgotten", "chief", pelvis=(0, 0, -0.03), hips=-6, chest=-8, lean=(4, 0), nod=3, hand_r=(0.80, 0.16, -0.78), hand_l=(-0.82, 0.14, -0.80), foot_r=(0.06, -0.12, 0), foot_l=(-0.04, 0.14, 0), w=(0.36, 0.62, -0.66), two=0)


def rise(kind):
    """Out of the earth: a hand, he sits up, he stands."""
    d, long, _m = m.death(kind)
    end = long

    def at(s):
        if s < 0.18:
            return d(end)
        return d(max(end * (1 - (s - 0.18) / 0.95) ** 0.8 if s < 1.13 else 0.0, 0.0))
    return at, 1.35, {}


def slashes(kind):
    back = dict(pelvis=(0, -0.10, -0.12), chest=36, hips=14, lean=(-2, 3), hand_r=(0.80, -0.30, 0.42), w=(0.45, -0.55, 0.70), hand_l=(-0.55, 0.62, -0.25), foot_l=(-0.06, 0.24, 0))
    one = dict(pelvis=(0, 0.22, -0.24), chest=-36, hips=-16, lean=(18, -3), nod=-8, hand_r=(-0.10, 0.94, -0.28), w=(-0.80, 0.58, -0.10), hand_l=(-0.88, -0.1, -0.35), foot_l=(-0.06, 0.55, 0))
    wait = one | dict(hand_r=(-0.34, 0.66, -0.16), w=(-0.92, -0.05, 0.35), chest=-44)
    two = one | dict(pelvis=(0, 0.36, -0.26), chest=30, hand_r=(0.62, 0.86, -0.22), w=(0.84, 0.50, 0.05), foot_r=(0.08, 0.3, 0))
    return play(kind, [(0, {}), (0.34, back), (0.48, back), (0.57, one), (0.68, wait), (0.92, wait), (1.01, two), (1.18, two), (1.55, {})]), 1.55, {"hit": [0.56, 1.00]}


def grab(kind):
    """Both arms up, and the whole weight of him comes down."""
    up = dict(pelvis=(0, -0.16, -0.04), lean=(-14, 4), nod=-18, hand_r=(0.42, 0.30, 0.74), hand_l=(-0.46, 0.34, 0.70), foot_l=(-0.05, 0.3, 0))
    down = dict(pelvis=(0, 0.36, -0.34), lean=(46, 0), nod=-20, hand_r=(0.26, 0.90, -0.42), hand_l=(-0.28, 0.92, -0.40), foot_l=(-0.05, 0.75, 0), foot_r=(0.05, -0.35, 0), pitch_r=-25)
    return play(kind, [(0, {}), (0.45, up), (0.74, up | {"lean": (-18, -3)}), (0.86, down), (1.25, down), (1.75, {})]), 1.75, {"hit": [0.86]}


def spew(kind):
    """He swells, and it comes out of him."""
    back = dict(pelvis=(0, -0.18, -0.12), lean=(-24, 0), nod=-30, hand_r=(0.62, 0.42, -0.42), hand_l=(-0.62, 0.42, -0.42))
    shake = back | dict(lean=(-20, 4), hand_r=(0.52, 0.50, -0.36))
    out = dict(pelvis=(0, 0.16, -0.22), lean=(38, 0), nod=-32, hand_r=(0.86, 0.1, -0.5), hand_l=(-0.86, 0.1, -0.5), foot_l=(-0.05, 0.42, 0))
    return play(kind, [(0, {}), (0.40, back), (0.56, shake), (0.72, back), (0.86, shake), (0.98, out), (1.45, out), (1.9, {})]), 1.9, {"hit": [1.0]}


def pierce(kind):
    """The long sword at the hip, then all of it forward."""
    back = dict(pelvis=(0, -0.22, -0.16), chest=44, hips=18, lean=(4, 0), nod=0, hand_r=(0.62, -0.50, -0.30), w=(-0.10, 0.99, 0.08), hand_l=(-0.20, 0.72, -0.20), two=0, foot_l=(-0.05, 0.2, 0))
    out = dict(pelvis=(0, 0.42, -0.30), chest=-40, hips=-18, lean=(22, 0), nod=-14, hand_r=(0.10, 1.02, -0.24), w=(0.0, 1.0, 0.02), hand_l=(-0.86, 0.0, -0.3), two=0, foot_l=(-0.05, 0.92, 0), foot_r=(0.08, -0.4, 0), pitch_r=-24)
    return play(kind, [(0, {}), (0.40, back), (0.62, back | {"hand_r": (0.62, -0.58, -0.28)}), (0.70, out), (0.98, out), (1.45, {})]), 1.45, {"hit": [0.70]}


def salute(kind):
    """The sword before his face, as he learned it when he lived: the others stand straighter."""
    up = dict(pelvis=(0, 0, 0.02), lean=(-3, 0), nod=2, chest=0, hips=0, hand_r=(0.12, 0.46, -0.10), w=(0, 0.02, 1), hand_l=(-0.7, 0.05, -0.75), two=0, foot_r=(0.0, 0, 0), foot_l=(0, 0, 0))
    high = up | dict(hand_r=(0.42, 0.22, 0.80), w=(0.08, 0.1, 1), nod=-14)
    return play(kind, [(0, {}), (0.45, up), (0.95, up), (1.20, high), (1.60, high), (2.05, {})]), 2.05, {"hit": [1.2]}


def reap(kind):
    back = dict(pelvis=(0.1, -0.14, 0.16), chest=66, hips=26, lean=(0, 8), hand_r=(0.98, -0.34, 0.06), w=(0.72, -0.60, 0.34), two=0, hand_l=(-0.2, 0.8, -0.1))
    mid = dict(pelvis=(0, 0.16, 0.04), chest=-6, hips=0, lean=(22, 0), hand_r=(0.40, 0.94, -0.28), w=(0.34, 0.94, -0.04), two=0, hand_l=(-0.8, 0.3, 0))
    past = dict(pelvis=(-0.1, 0.12, 0.10), chest=-66, hips=-24, lean=(14, -8), hand_r=(-0.60, 0.66, -0.10), w=(-0.96, 0.04, 0.24), two=0, hand_l=(-0.9, -0.3, 0.1))
    return play(kind, [(0, {}), (0.45, back), (0.72, back | {"chest": 72}), (0.84, mid), (0.95, past), (1.15, past), (1.65, {})]), 1.65, {"hit": [0.84]}


def wail(kind):
    low = dict(pelvis=(0, 0, -0.06), lean=(34, 0), nod=20, hand_r=(0.40, 0.66, -0.50), hand_l=(-0.40, 0.66, -0.50))
    out = dict(pelvis=(0, 0, 0.34), lean=(-22, 0), nod=-34, hand_r=(1.0, 0.0, 0.32), hand_l=(-1.0, 0.0, 0.32), w=(0.5, 0.1, 0.86))
    return play(kind, [(0, {}), (0.55, low), (0.85, low | {"nod": 26}), (1.0, out), (1.14, out | {"lean": (-17, 3)}), (1.28, out), (1.42, out | {"lean": (-17, -3)}), (1.9, {})]), 1.9, {"hit": [1.0]}


def glide(kind):
    """He is where he looks: arms before him, rags behind."""
    a = dict(pelvis=(0, 0, 0.04), lean=(46, 0), nod=-34, hand_r=(0.40, 0.98, -0.06), hand_l=(-0.42, 0.98, -0.06), w=(0.2, 0.9, 0.3))
    return play(kind, [(0, {}), (0.36, dict(pelvis=(0, -0.2, 0.16), lean=(-10, 0), nod=6, hand_r=(0.6, -0.1, 0.3), hand_l=(-0.6, -0.1, 0.3))), (0.52, a), (0.92, a), (1.35, {})]), 1.35, {"hit": [0.90], "air": [0.50, 0.90]}


def hover(kind):
    at, long, carries = m.idle(kind)

    def f(u):
        k = at(u)
        k["pelvis"] = k["pelvis"] + [0, 0, 0.08 * math.sin(2 * math.pi * u)]
        k["lean"] = k["lean"] + [3 * math.sin(2 * math.pi * u + 1), 0]
        k["hand_l"] = k["hand_l"] + [0, 0, 0.07 * math.sin(2 * math.pi * u + 2)]
        return k
    return f, 2.4, 0


def float_(lean, carries, long):
    def g(kind):
        at = hover(kind)[0]

        def f(u):
            k = at(u)
            k["lean"] = k["lean"] + [lean, 0]
            k["nod"] = k["nod"] - lean * 0.6
            k["foot_r"] = np.array([0, -lean / 40, 0.05])
            k["foot_l"] = np.array([0, -lean / 40, 0.05])
            return k
        return f, long, carries
    return g


# ------------------------------------------------------------------ the Forgotten Knight. Slow: everything of his takes the time of something as high as an oak

VIGIL = dict(pelvis=(0, 0, 0), hips=0, chest=0, lean=(7, 0), nod=20, hand_r=(0.10, 0.60, -0.86), hand_l=(-0.12, 0.62, -0.78), w=(0, 0.04, -1), two=0, foot_r=(-0.02, 0, 0), foot_l=(0.02, 0, 0))
KNEEL = dict(pelvis=(0, -0.10, -0.52), hips=-6, chest=0, lean=(18, 0), nod=26, hand_r=(0.10, 0.62, -0.42), hand_l=(-0.12, 0.64, -0.34), w=(0, 0.06, -1), two=0, foot_l=(-0.02, 0.42, 0), foot_r=(0.04, -0.62, 0.02), pitch_r=-50)


def vigil(kind):
    """How he stands when he is found: both hands on his sword, his head down, as he has for three hundred years."""
    return lambda u: ready(kind, **VIGIL), 1.0, 0


def wake(kind):
    r = READY[kind]
    up = VIGIL | dict(nod=-6, lean=(0, 0))
    pull = dict(VIGIL, nod=-10, lean=(-8, 0), hand_r=(0.50, 0.40, 0.10), hand_l=(-0.86, 0.1, -0.5), w=(0.15, 0.25, -0.95))
    high = dict(pelvis=(0, 0, 0.02), lean=(-10, 0), nod=-26, chest=10, hand_r=(0.62, 0.10, 0.80), w=(0.16, 0.05, 1), hand_l=(-0.94, 0.0, -0.1), foot_l=(-0.06, 0.16, 0), foot_r=(0.06, -0.1, 0), two=0)
    return play(kind, [(0, VIGIL), (0.5, VIGIL), (1.3, up), (1.9, up), (2.5, pull), (3.2, high), (4.3, high | {"nod": -22, "lean": (-7, 2)}), (5.2, {})]), 5.2, {"hit": [3.25]}


def stride(kind):
    at, _l, _c = m.gait(kind, 0.36, 0.64, 0.15, 3, 0.16, 0.05, 1.0)
    leg = rest(kind)["hip_r"][2] - rest(kind)["ankle_r"][2]
    return at, 1.9, 2 * 0.36 * leg / 0.64


def rush(kind):
    at, _l, _c = m.gait(kind, 0.55, 0.50, 0.26, 12, 0.3, 0.07, 1.0)
    leg = rest(kind)["hip_r"][2] - rest(kind)["ankle_r"][2]
    return at, 1.15, 2 * 0.55 * leg / 0.50


def mow(kind):
    """A swing as wide as a road."""
    back = dict(pelvis=(0.06, -0.14, -0.10), chest=62, hips=24, lean=(4, 6), nod=-6, hand_r=(0.94, -0.36, -0.06), w=(0.62, -0.76, 0.16), two=0, hand_l=(-0.3, 0.86, -0.3), foot_l=(-0.08, 0.36, 0))
    mid = dict(pelvis=(0, 0.16, -0.24), chest=-6, lean=(26, 0), nod=-14, hand_r=(0.40, 0.90, -0.56), w=(0.36, 0.90, -0.34), two=0, hand_l=(-0.9, 0.1, -0.3), foot_l=(-0.08, 0.56, 0))
    past = dict(pelvis=(-0.08, 0.14, -0.18), chest=-62, hips=-22, lean=(16, -6), hand_r=(-0.52, 0.66, -0.38), w=(-0.95, 0.15, -0.10), two=0, hand_l=(-0.95, -0.35, -0.4), foot_l=(-0.08, 0.56, 0))
    return play(kind, [(0, {}), (0.70, back), (1.08, back | {"chest": 68}), (1.24, mid), (1.40, past), (1.85, past), (2.7, {})]), 2.7, {"hit": [1.24]}


def unmow(kind):
    start = dict(pelvis=(-0.08, 0.12, -0.18), chest=-66, hips=-22, lean=(8, -6), hand_r=(-0.50, 0.58, -0.10), w=(-0.96, -0.20, 0.16), two=0, hand_l=(-0.95, -0.3, -0.4), foot_l=(-0.08, 0.5, 0))
    mid = dict(pelvis=(0, 0.26, -0.24), chest=0, lean=(26, 0), nod=-12, hand_r=(0.28, 0.94, -0.56), w=(-0.10, 0.94, -0.33), two=0, hand_l=(-0.8, 0.3, -0.3), foot_r=(0.1, 0.4, 0), foot_l=(-0.1, 0.4, 0))
    past = dict(pelvis=(0.1, 0.2, -0.16), chest=56, hips=20, lean=(10, 8), hand_r=(1.0, 0.10, -0.26), w=(0.95, -0.25, 0.10), two=0, hand_l=(-0.6, 0.7, -0.3), foot_r=(0.1, 0.4, 0), foot_l=(-0.1, 0.4, 0))
    return play(kind, [(0, start), (0.62, start | {"chest": -70}), (0.78, mid), (0.94, past), (1.35, past), (2.1, {})]), 2.1, {"hit": [0.78]}


def fell(kind):
    """Over his head with both hands; it goes so deep into the ground that he has to pull it out again: that is the time to be brave."""
    up = dict(pelvis=(0, -0.08, 0.03), chest=4, hips=0, lean=(-14, 0), nod=-16, hand_r=(0.20, 0.10, 0.92), w=(0, -0.50, 0.86), two=1, foot_l=(-0.08, 0.26, 0))
    down = dict(pelvis=(0, 0.24, -0.34), chest=-4, lean=(48, 0), nod=-20, hand_r=(0.12, 0.86, -0.60), w=(0, 0.86, -0.50), two=1, foot_l=(-0.08, 0.56, 0))
    tug = down | dict(lean=(40, 0), hand_r=(0.12, 0.80, -0.50), pelvis=(0, 0.16, -0.28))
    free = dict(pelvis=(0, -0.1, -0.10), lean=(0, 0), nod=4, hand_r=(0.30, 0.52, -0.20), w=(0.1, 0.85, 0.2), two=0.6, foot_l=(-0.08, 0.36, 0))
    return play(kind, [(0, {}), (0.85, up), (1.35, up | {"lean": (-18, 0)}), (1.52, down), (2.4, down), (2.65, tug), (2.85, down), (3.1, tug), (3.3, down), (3.65, free), (4.3, {})]), 4.3, {"hit": [1.52]}


def stomp(kind):
    up = dict(pelvis=(-0.10, 0, 0.0), lean=(-6, -5), nod=6, foot_r=(0.04, 0.42, 0.46), pitch_r=10, hand_r=(0.92, 0.1, -0.5), hand_l=(-0.95, 0.2, -0.3), w=(0.55, 0.5, -0.2), two=0)
    down = dict(pelvis=(0.04, 0.12, -0.20), lean=(20, 3), nod=6, foot_r=(0.06, 0.40, 0), hand_r=(0.92, 0.2, -0.75), hand_l=(-0.95, 0.1, -0.7), w=(0.45, 0.6, -0.5), two=0)
    return play(kind, [(0, {}), (0.62, up), (0.92, up | {"foot_r": (0.04, 0.44, 0.52)}), (1.04, down), (1.5, down), (2.1, {})]), 2.1, {"hit": [1.04]}


def drive(kind):
    """One step as long as a cart, and the point before him."""
    back = dict(pelvis=(0, -0.24, -0.16), chest=46, hips=18, lean=(4, 0), nod=0, hand_r=(0.66, -0.54, -0.30), w=(-0.08, 0.98, -0.12), hand_l=(-0.30, 0.80, -0.20), two=0, foot_l=(-0.05, 0.2, 0))
    out = dict(pelvis=(0, 0.50, -0.34), chest=-40, hips=-18, lean=(30, 0), nod=-20, hand_r=(0.08, 0.98, -0.52), w=(0.0, 0.95, -0.30), hand_l=(-0.86, -0.1, -0.4), two=0, foot_l=(-0.05, 1.0, 0), foot_r=(0.08, -0.46, 0), pitch_r=-26)
    return play(kind, [(0, {}), (0.75, back), (1.15, back | {"hand_r": (0.66, -0.62, -0.28)}), (1.28, out), (1.9, out), (2.7, {})]), 2.7, {"hit": [1.28]}


def summon(kind):
    """His empty hand lifts them out of the ground."""
    low = dict(pelvis=(0, 0.05, -0.18), lean=(24, 0), nod=8, hand_l=(-0.42, 0.76, -0.80), hand_r=(0.86, 0.05, -0.72), two=0)
    high = dict(pelvis=(0, 0, 0.02), lean=(-8, 0), nod=-20, hand_l=(-0.50, 0.62, 0.72), hand_r=(0.88, 0.0, -0.70), two=0)
    return play(kind, [(0, {}), (0.55, low), (0.85, low), (1.75, high), (2.35, high), (3.0, {})]), 3.0, {"hit": [1.5]}


def toll(kind):
    """The sword stands before him; three times he lifts it and lets it fall, and each time the bell answers."""
    up = VIGIL | dict(hand_r=(0.10, 0.60, -0.52), hand_l=(-0.12, 0.62, -0.44), nod=-12, lean=(-2, 0), pelvis=(0, 0, 0.03))
    hit = VIGIL | dict(nod=16, lean=(12, 0), pelvis=(0, 0, -0.06))
    keys = [(0, {}), (0.8, VIGIL)]
    for t in (1.2, 2.7, 4.2):
        keys += [(t, up), (t + 0.42, up), (t + 0.54, hit), (t + 0.9, VIGIL)]
    return play(kind, keys + [(5.6, VIGIL), (6.4, {})]), 6.4, {"hit": [1.74, 3.24, 4.74]}


def judge(kind):
    """Up, and with the whole of him down on the point."""
    crouch = dict(pelvis=(0, -0.05, -0.50), lean=(30, 0), nod=-24, hand_r=(0.5, 0.2, -0.5), w=(0.1, 0.4, -0.9), two=0, hand_l=(-0.7, -0.3, -0.3), foot_r=(0.1, -0.2, 0), foot_l=(-0.1, 0.2, 0))
    fly = dict(pelvis=(0, 0, 0.05), lean=(4, 0), nod=10, hand_r=(0.14, 0.42, 0.62), hand_l=(-0.10, 0.44, 0.72), w=(0, 0.10, -1), two=0, foot_r=(0.08, -0.3, 0.40), foot_l=(-0.08, 0.2, 0.46), pitch_r=-30)
    land = KNEEL | dict(nod=10)
    return play(kind, [(0, {}), (0.8, crouch), (1.2, crouch), (1.35, fly), (2.0, fly), (2.16, land), (3.4, land), (4.2, {})]), 4.2, {"hit": [2.16], "air": [1.24, 2.14]}


def spent(kind):
    """His poise is broken: on one knee, leaning on the sword."""
    def at(u):
        k = ready(kind, **KNEEL)
        k["lean"] = k["lean"] + [4 * math.sin(2 * math.pi * u), 2 * math.sin(2 * math.pi * u + 1)]
        k["nod"] = k["nod"] + 6 * math.sin(2 * math.pi * u + 0.5)
        return k
    return at, 2.2, 0


def fall(kind):
    """He goes down on his knee before you, and doesn't get up."""
    reel = dict(pelvis=(0, -0.1, -0.05), lean=(-14, 6), nod=-26, hand_r=(0.8, 0.2, -0.4), hand_l=(-0.4, 0.5, -0.2), two=0)
    return play(kind, [(0, {}), (0.4, reel), (1.0, reel), (2.0, KNEEL), (3.2, KNEEL | {"nod": 34, "lean": (24, 0)}), (4.6, KNEEL | {"nod": 40, "lean": (27, 0)})]), 4.6, {}


# ================================================================== orcs, ogres, trolls
stance("orc", "orcs", "orc", "chief", lean=(9, 0), nod=-4, chest=-10, hand_r=(0.88, 0.40, -0.50), hand_l=(-0.86, 0.36, -0.56), w=(0.12, 0.68, 0.72), two=0)
stance("berserker", "orcs", "orcspecial", "chief", pelvis=(0, 0, -0.12), lean=(16, 0), nod=-14, hand_r=(0.74, 0.36, -0.66), w=(-0.60, 0.50, 0.55))
stance("shieldguard", "orcs", "orcspecial", "chief", pelvis=(0, 0, -0.14), lean=(9, 0), hand_r=(0.88, 0.10, -0.54), hand_l=(-0.20, 0.84, -0.40), w=(0.2, 0.5, 0.84), two=0)
stance("orc_shaman", "orcs", "orcspecial", "shaman", lean=(12, 0), foot_r=(0.06, -0.12, 0), foot_l=(-0.06, 0.12, 0))
stance("ogre", "orcs", "ogre", "brute", lean=(8, 0), nod=6)
stance("troll", "orcs", "troll", "brute", pelvis=(0, 0, -0.14), lean=(20, 0), nod=-6, hand_r=(0.80, 0.42, -0.74), hand_l=(-0.84, 0.36, -0.78))
stance("overlord", "orcs", "overlord", "chief", pelvis=(0, 0, -0.05), hips=-8, chest=-10, lean=(8, 0), nod=-2, hand_r=(0.84, 0.26, -0.68), hand_l=(-0.90, 0.22, -0.70), foot_r=(0.08, -0.16, 0), foot_l=(-0.06, 0.18, 0), w=(0.42, 0.40, 0.72), two=0)


def claws(kind):
    """Right, left: long arms."""
    a = dict(pelvis=(0, -0.10, -0.12), chest=48, hips=18, lean=(8, 5), nod=-6, hand_r=(0.96, -0.30, 0.30), hand_l=(-0.4, 0.75, -0.4), foot_l=(-0.06, 0.3, 0))
    b = dict(pelvis=(0, 0.20, -0.26), chest=-46, hips=-18, lean=(28, -4), nod=-16, hand_r=(-0.30, 0.90, -0.50), hand_l=(-1.0, -0.25, 0.25), foot_l=(-0.06, 0.55, 0))
    c = dict(pelvis=(0, 0.40, -0.28), chest=46, hips=16, lean=(30, 4), nod=-16, hand_l=(0.30, 0.92, -0.48), hand_r=(0.98, -0.2, -0.2), foot_l=(-0.06, 0.55, 0), foot_r=(0.06, 0.35, 0))
    return play(kind, [(0, {}), (0.42, a), (0.62, a), (0.74, b), (1.02, b), (1.14, c), (1.40, c), (1.9, {})]), 1.9, {"hit": [0.74, 1.13]}


def hurl(kind):
    """Something heavy, from behind his head."""
    pick = dict(pelvis=(0, 0.12, -0.42), lean=(50, 0), nod=-10, hand_l=(-0.2, 0.75, -0.95), hand_r=(0.9, -0.1, -0.5))
    back = dict(pelvis=(0, -0.18, -0.06), chest=-44, lean=(-12, -4), nod=-6, hand_l=(-0.60, -0.35, 0.75), hand_r=(0.75, 0.6, -0.3), foot_r=(0.05, 0.3, 0))
    out = dict(pelvis=(0, 0.26, -0.22), chest=44, lean=(30, 3), nod=-14, hand_l=(-0.05, 1.0, 0.0), hand_r=(0.9, -0.4, -0.3), foot_r=(0.05, 0.3, 0))
    return play(kind, [(0, {}), (0.45, pick), (0.60, pick), (1.05, back), (1.25, back), (1.38, out), (1.65, out), (2.1, {})]), 2.1, {"hit": [1.36]}


def whirl(kind):
    """The giant's axe goes round and round."""
    def at(u):
        k = ready(kind, pelvis=(0, 0, -0.20), chest=-10, hips=-6, lean=(16, 0), nod=-6, hand_r=(0.62, 0.70, -0.50), w=(0.40, 0.90, -0.12), two=0.7, foot_r=(0.2, -0.3, 0), foot_l=(-0.2, 0.35, 0))
        for s, sh in (("r", 0.0), ("l", 0.5)):
            k["foot_" + s] = k["foot_" + s] + [0, 0, 0.14 * max(math.sin(2 * math.pi * (u + sh)), 0)]
        return k
    return at, 0.8, 0


def warcry(kind):
    draw = dict(pelvis=(0, -0.05, -0.24), lean=(30, 0), nod=20, chest=0, hand_r=(0.7, 0.4, -0.7), hand_l=(-0.7, 0.4, -0.7), two=0)
    out = dict(pelvis=(0, 0, 0.02), lean=(-16, 0), nod=-34, chest=0, hand_r=(0.84, 0.0, 0.62), hand_l=(-1.0, 0.0, 0.30), w=(0.3, 0.1, 0.95), two=0, foot_r=(0.14, -0.16, 0), foot_l=(-0.14, 0.16, 0))
    shake = out | dict(lean=(-13, 3), nod=-29)
    return play(kind, [(0, {}), (0.8, draw), (1.2, out), (1.45, shake), (1.7, out), (1.95, shake), (2.4, out), (3.2, {})]), 3.2, {"hit": [1.25]}


def pounce(kind):
    """A giant in the air, his weapon over his head."""
    crouch = dict(pelvis=(0, -0.05, -0.46), lean=(32, 0), nod=-24, hand_r=(0.7, -0.2, -0.3), w=(0.1, -0.7, 0.7), hand_l=(-0.7, -0.3, -0.3), foot_r=(0.1, -0.2, 0), foot_l=(-0.1, 0.2, 0))
    fly = dict(pelvis=(0, 0.05, 0.04), lean=(2, 0), nod=-10, hand_r=(0.26, 0.05, 0.92), w=(0.0, -0.60, 0.80), two=1, foot_r=(0.08, -0.34, 0.42), foot_l=(-0.08, 0.36, 0.46), pitch_r=-30)
    land = dict(pelvis=(0, 0.2, -0.46), lean=(46, 0), nod=-22, hand_r=(0.12, 0.80, -0.62), w=(0, 0.86, -0.50), two=1, foot_r=(0.1, -0.35, 0), foot_l=(-0.1, 0.5, 0))
    return play(kind, [(0, {}), (0.7, crouch), (1.05, crouch), (1.2, fly), (1.8, fly), (1.95, land), (3.0, land), (3.8, {})]), 3.8, {"hit": [1.95], "air": [1.10, 1.93]}


def arms_crossed(kind):
    """He has all the time in the world: you come to him."""
    def at(u):
        b = 0.5 - 0.5 * math.cos(2 * math.pi * u)
        return ready(kind, pelvis=(0, 0, 0), hips=0, chest=0, lean=(-3 - 2 * b, 0), nod=-6, hand_r=(0.80, 0.10, -0.60), hand_l=(-0.30, 0.55, -0.30 + 0.03 * b), w=(0.06, 0.12, 0.99), two=0)
    return at, 3.2, 0


# ================================================================== the sick forest
stance("rootling", "nature", "rootling", "grunt", pelvis=(0, 0, -0.14), lean=(18, 4), nod=-10)
stance("thornling", "nature", "rootling", "archer", pelvis=(0, 0, -0.16), lean=(12, 0), nod=-6, hand_l=(-0.7, 0.4, -0.5))
stance("bramble", "nature", "bramble", "brute", lean=(20, 0), nod=-6)
stance("treant", "nature", "treant", "brute", lean=(6, 0), nod=2, hand_r=(0.92, 0.24, -0.78), hand_l=(-0.94, 0.20, -0.80))
stance("ancient", "nature", "ancient", "chief", pelvis=(0, 0, -0.03), hips=-4, chest=-6, lean=(5, 0), nod=0, hand_r=(0.88, 0.18, -0.82), hand_l=(-0.90, 0.16, -0.84), foot_r=(0.06, -0.10, 0), foot_l=(-0.06, 0.12, 0), two=0)


def fling(kind):
    """Both arms thrown out: the thorns go by themselves."""
    back = dict(pelvis=(0, -0.08, -0.22), chest=0, lean=(-8, 0), nod=-10, hand_r=(0.9, -0.4, 0.3), hand_l=(-0.9, -0.4, 0.3))
    out = dict(pelvis=(0, 0.16, -0.18), lean=(26, 0), nod=-20, hand_r=(0.42, 0.90, -0.10), hand_l=(-0.42, 0.90, -0.10), foot_l=(0, 0.35, 0))
    return play(kind, [(0, {}), (0.34, back), (0.66, back | {"lean": (-12, 0)}), (0.76, out), (1.0, out), (1.4, {})]), 1.4, {"hit": [0.75]}


def bristle(kind):
    """He draws himself together, and every thorn stands up."""
    small = dict(pelvis=(0, 0, -0.42), lean=(46, 0), nod=10, hand_r=(0.30, 0.55, -0.30), hand_l=(-0.30, 0.55, -0.30))
    big = dict(pelvis=(0, 0, 0.02), lean=(-14, 0), nod=-26, hand_r=(1.0, -0.1, 0.35), hand_l=(-1.0, -0.1, 0.35))
    return play(kind, [(0, {}), (0.50, small), (0.92, small | {"pelvis": (0.02, 0, -0.44)}), (1.04, big), (1.4, big), (1.95, {})]), 1.95, {"hit": [1.02]}


def swat(kind):
    """A branch as long as a cart, across everything."""
    back = dict(pelvis=(0.06, -0.10, -0.08), chest=58, hips=20, lean=(6, 6), nod=-6, hand_r=(1.0, -0.36, 0.10), hand_l=(-0.4, 0.78, -0.5), foot_l=(-0.08, 0.3, 0))
    mid = dict(pelvis=(0, 0.16, -0.24), chest=-4, lean=(34, 0), nod=-14, hand_r=(0.40, 0.92, -0.78), hand_l=(-0.95, 0.1, -0.4), foot_l=(-0.08, 0.5, 0))
    past = dict(pelvis=(-0.08, 0.14, -0.18), chest=-60, hips=-20, lean=(22, -6), hand_r=(-0.52, 0.72, -0.60), hand_l=(-1.0, -0.35, -0.3), foot_l=(-0.08, 0.5, 0))
    return play(kind, [(0, {}), (0.80, back), (1.20, back | {"chest": 64}), (1.38, mid), (1.54, past), (2.0, past), (2.9, {})]), 2.9, {"hit": [1.38]}


def hammer(kind):
    """Both fists: the ground remembers."""
    up = dict(pelvis=(0, -0.08, 0.03), chest=0, hips=0, lean=(-16, 0), nod=-20, hand_r=(0.34, 0.12, 0.92), hand_l=(-0.34, 0.12, 0.92), foot_l=(-0.08, 0.2, 0))
    down = dict(pelvis=(0, 0.24, -0.36), chest=0, lean=(54, 0), nod=-24, hand_r=(0.26, 0.82, -0.86), hand_l=(-0.26, 0.82, -0.86), foot_l=(-0.08, 0.5, 0))
    return play(kind, [(0, {}), (0.95, up), (1.45, up | {"lean": (-20, 0)}), (1.62, down), (3.0, down), (3.9, {})]), 3.9, {"hit": [1.62]}


def shed(kind):
    """He shakes his crown."""
    keys = [(0, {}), (0.6, dict(lean=(20, 0), nod=16, pelvis=(0, 0, -0.14), hand_r=(0.8, 0.5, -0.5), hand_l=(-0.8, 0.5, -0.5)))]
    for i in range(6):
        keys.append((0.9 + 0.24 * i, dict(lean=(4, 13 * (1 if i % 2 else -1)), nod=-14, chest=16 * (1 if i % 2 else -1), pelvis=(0.05 * (1 if i % 2 else -1), 0, 0), hand_r=(1.0, 0.1, 0.0), hand_l=(-1.0, 0.1, 0.0))))
    return play(kind, keys + [(2.6, dict(lean=(0, 0))), (3.2, {})]), 3.2, {"hit": [0.95, 1.4, 1.85, 2.3]}


def rooted(kind):
    """A tree among trees."""
    return lambda u: ready(kind, pelvis=(0, 0, 0), hips=0, chest=0, lean=(2, 0), nod=14, hand_r=(0.62, 0.06, -0.98), hand_l=(-0.62, 0.06, -0.98), foot_r=(-0.05, 0, 0), foot_l=(0.05, 0, 0), two=0), 1.0, 0


def unroot(kind):
    r = rooted(kind)[0](0)
    still = {n: tuple(v) for n, v in r.items()}
    high = dict(pelvis=(0, 0, 0.02), lean=(-14, 0), nod=-28, hand_r=(1.0, 0.0, 0.40), hand_l=(-1.0, 0.0, 0.40), foot_r=(0.12, 0, 0), foot_l=(-0.12, 0, 0))
    return play(kind, [(0, still), (0.5, still), (1.5, still | {"nod": -10}), (2.1, still | {"nod": -10, "foot_r": (0.10, 0.2, 0.2), "lean": (4, -5)}), (2.6, still | {"nod": -10, "foot_r": (0.10, 0.2, 0)}), (3.3, high), (4.4, high | {"lean": (-11, 3)}), (5.2, {})]), 5.2, {"hit": [3.3]}


def topple(kind):
    """The old tree comes down: slowly, then all at once."""
    reel = dict(pelvis=(0, -0.1, -0.03), lean=(-12, 7), nod=-26, hand_r=(1.0, 0.2, 0.2), hand_l=(-0.9, 0.3, 0.3))
    low = -(rest(kind)["pelvis"][2] - 16) / (rest(kind)["hip_r"][2] - rest(kind)["ankle_r"][2])
    lie = dict(pelvis=(0, -0.75, low), lean=(-86, 3), nod=6, hand_r=(1.0, -0.1, -0.05), hand_l=(-1.0, -0.2, 0.0), foot_r=(0.2, 0.5, 0.02), foot_l=(-0.2, 0.4, 0.02), pitch_r=70, pitch_l=70)
    mid = dict(pelvis=(0, -0.3, low * 0.4), lean=(-40, 6), nod=-14, hand_r=(1.0, 0.1, 0.3), hand_l=(-1.0, 0.1, 0.4), foot_r=(0.15, 0.1, 0), foot_l=(-0.12, 0.3, 0))
    return play(kind, [(0, {}), (0.6, reel), (1.5, reel | {"lean": (-16, -5)}), (2.2, mid), (2.6, lie), (2.75, lie | {"lean": (-80, 3)}), (2.95, lie), (4.4, lie)]), 4.4, {}


# ================================================================== the Mireborn
stance("mireman", "mire", "mireman", "spear", pelvis=(0, 0, -0.18), lean=(14, 0), nod=-10, hand_l=(-0.6, 0.5, -0.5))
stance("mire_shaman", "mire", "mireman", "shaman", pelvis=(0, 0, -0.12), lean=(16, 0), nod=-12)
stance("mirebrute", "mire", "mirebrute", "brute", lean=(8, 0))
stance("drowned", "mire", "drowned", "chief", pelvis=(0, 0, -0.04), hips=-6, chest=-8, lean=(6, 0), nod=2, hand_r=(0.80, 0.24, -0.60), hand_l=(-0.78, 0.30, -0.62), foot_r=(0.06, -0.12, 0), foot_l=(-0.06, 0.14, 0), w=(0.46, 0.30, 0.78), two=0)


def tide(kind):
    """Both arms from below: the water comes with them."""
    low = dict(pelvis=(0, -0.10, -0.26), lean=(36, 0), nod=6, hand_r=(0.62, 0.10, -0.95), hand_l=(-0.62, 0.10, -0.95), two=0, w=(0.4, -0.5, 0.6))
    out = dict(pelvis=(0, 0.16, -0.02), lean=(-10, 0), nod=-22, hand_r=(0.60, 0.80, 0.55), hand_l=(-0.60, 0.80, 0.55), two=0, w=(0.2, 0.3, 0.93), foot_l=(-0.06, 0.4, 0))
    return play(kind, [(0, {}), (0.9, low), (1.35, low), (1.65, out), (2.4, out), (3.1, {})]), 3.1, {"hit": [1.6]}


def surface(kind):
    """Up out of the water, crown first."""
    deep = dict(pelvis=(0, 0, -0.90), lean=(20, 0), nod=30, hand_r=(0.5, 0.3, -0.7), hand_l=(-0.5, 0.3, -0.7), foot_r=(0.1, -0.3, 0), foot_l=(-0.1, 0.3, 0))
    high = dict(pelvis=(0, 0, 0.02), lean=(-12, 0), nod=-28, hand_r=(0.8, 0.0, 0.6), w=(0.2, 0.1, 0.96), hand_l=(-0.96, 0.0, 0.2), two=0)
    return play(kind, [(0, deep), (0.8, deep | {"nod": 0}), (2.4, dict(lean=(12, 0), nod=0)), (3.1, high), (4.2, high | {"lean": (-9, 2)}), (5.0, {})]), 5.0, {"hit": [3.1]}


LOOPS |= {"vigil", "whirl"}
DEAD = {
    "skeleton": {"chop": m.chop, "slashes": slashes, "thrust": m.thrust, "rise": rise, "cheer": m.cheer},
    "bone_archer": {"shoot": m.shoot, "hop": m.hop, "rise": rise},
    "corpse": {"grab": grab, "spew": spew, "rise": rise, "dazed": m.dazed},
    "dknight": {"cleave": m.cleave, "backhand": m.backhand, "slam": m.slam, "pierce": pierce, "salute": salute, "rise": rise, "dazed": m.dazed},
    "necro": {"bolt": m.bolt, "plant": m.plant, "pray": m.pray},
    "wraith": {"idle": hover, "walk": float_(8, 30.0, 1.6), "run": float_(22, 60.0, 1.2), "reap": reap, "wail": wail, "glide": glide},
    "forgotten": {"walk": stride, "run": rush, "vigil": vigil, "wake": wake, "mow": mow, "unmow": unmow, "fell": fell, "stomp": stomp, "drive": drive, "summon": summon, "toll": toll, "judge": judge, "dazed": spent, "death": fall},
}
GOBLINS = m.CLIPS | {
    "scout": {"chop": m.chop, "horn": horn, "hop": m.hop, "cheer": m.cheer},
    "shieldbearer": {"chop": m.chop, "shove": shove, "cheer": m.cheer},
    "assassin": {"flurry": flurry, "leap": m.leap, "hop": m.hop},
}
GOBLINS["captain"] = {"chop": m.chop, "slashes": slashes, "shove": shove, "horn": horn, "roar": m.roar, "dazed": m.dazed}
GIANT = {"walk": stride, "run": rush, "mow": mow, "unmow": unmow, "fell": fell, "stomp": stomp, "drive": drive, "summon": summon, "judge": judge, "dazed": spent, "death": fall}
ORCS = {
    "orc": {"chop": m.chop, "slashes": slashes, "roar": m.roar, "dazed": m.dazed},
    "berserker": {"cleave": m.cleave, "backhand": m.backhand, "leap": m.leap, "spin": m.spin, "roar": m.roar, "dazed": m.dazed},
    "shieldguard": {"chop": m.chop, "shove": shove, "dazed": m.dazed},
    "orc_shaman": {"bolt": m.bolt, "plant": m.plant, "pray": m.pray},
    "ogre": {"slam": m.slam, "sweep": m.sweep, "bellow": m.bellow, "hurl": hurl, "roar": m.roar, "dazed": m.dazed},
    "troll": {"claws": claws, "grab": grab, "bellow": m.bellow, "hurl": hurl, "roar": m.roar, "dazed": m.dazed},
    "overlord": GIANT | {"vigil": arms_crossed, "wake": warcry, "warcry": warcry, "pounce": pounce, "whirl": whirl},
}
NATURE = {
    "rootling": {"claws": claws, "leap": m.leap, "rise": rise},
    "thornling": {"fling": fling, "hop": m.hop, "rise": rise},
    "bramble": {"claws": claws, "bristle": bristle, "bellow": m.bellow, "dazed": m.dazed, "roar": m.roar},
    "treant": {"swat": swat, "hammer": hammer, "plant": summon, "roar": m.roar, "dazed": m.dazed},
    "ancient": GIANT | {"vigil": rooted, "wake": unroot, "swat": swat, "hammer": hammer, "shed": shed, "death": topple},
}
MIRE = {
    "mireman": {"thrust": m.thrust, "thrusts": m.thrusts, "leap": m.leap, "cheer": m.cheer, "horn": horn},
    "mire_shaman": {"bolt": m.bolt, "plant": m.plant, "pray": m.pray},
    "mirebrute": {"slam": m.slam, "sweep": m.sweep, "spew": spew, "leap": m.leap, "roar": m.roar, "dazed": m.dazed},
    "drowned": GIANT | {"vigil": arms_crossed, "wake": surface, "tide": tide, "hurl": hurl},
}
FAMILIES = {"goblins": GOBLINS, "dead": DEAD, "orcs": ORCS, "nature": NATURE, "mire": MIRE}

if __name__ == "__main__":
    for fam in sys.argv[1:] or FAMILIES:
        m.write(fam, FAMILIES[fam])
