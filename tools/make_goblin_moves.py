#!/usr/bin/env python3
"""How the goblins move: every clip as 3D poses on the bones make_goblins.py measured -> data/monsters/goblins/moves.json, RATE poses a second.
A clip is written once, in parts of arm and leg, and worked out for everyone who has it, so a brute's step is a brute's.
What can be said of a moment (Pose.KEYS): pelvis (from where it is at rest, in legs: right, forward, up), hips / chest (yaw, + turns his right side forward),
lean (forward, to his right), nod, hand_r / hand_l (from the middle between his shoulders, in arms), foot_r / foot_l (from where they stand, in legs), pitch_r / l,
w (where the business end of what he holds points), two (1: the left hand is on the shaft too), pull (how far the bow is drawn).
  python3 tools/make_goblin_moves.py [look kind clip ..]     (look: stick figures, /tmp/goblin_moves.png)
"""
import json
import math
import sys
from pathlib import Path

import numpy as np
from scipy.interpolate import PchipInterpolator

sys.path.insert(0, str(Path(__file__).parent))
from make_moves import bend, step, tip, track, turn  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data/monsters/goblins"
RATE = 30
JOINTS = ["pelvis", "neck", "head", "shoulder_r", "elbow_r", "hand_r", "shoulder_l", "elbow_l", "hand_l", "hip_r", "knee_r", "foot_r", "hip_l", "knee_l", "foot_l", "w"]
KEYS = {"pelvis": 3, "hips": 1, "chest": 1, "lean": 2, "nod": 1, "hand_r": 3, "hand_l": 3, "foot_r": 3, "foot_l": 3, "pitch_r": 1, "pitch_l": 1, "w": 3, "two": 1, "pull": 1}
GRIP = {"brute": 0.62, "chief": 0.62, "shaman": 0.5, "spear": 0.7}  # how far up the shaft the left hand is, in arms

# how each stands ready
READY = {
    "grunt": dict(pelvis=(0, 0, -0.16), hips=-8, chest=-10, lean=(17, 0), nod=-14, hand_r=(0.86, 0.36, -0.52), hand_l=(-0.88, 0.32, -0.56), foot_r=(0.08, -0.22, 0), foot_l=(-0.08, 0.24, 0), w=(0.1, 0.72, 0.68)),
    "spear": dict(pelvis=(0, 0, -0.12), hips=-12, chest=-14, lean=(9, 0), nod=-6, hand_r=(0.72, 0.18, -0.55), hand_l=(-0.42, 0.66, -0.36), foot_r=(0.08, -0.26, 0), foot_l=(-0.05, 0.26, 0), w=(-0.05, 0.96, 0.24)),
    "archer": dict(pelvis=(0, 0, -0.08), hips=-10, chest=-14, lean=(6, 0), nod=-3, hand_r=(0.72, 0.18, -0.66), hand_l=(-0.66, 0.46, -0.52), foot_r=(0.06, -0.16, 0), foot_l=(-0.06, 0.18, 0), w=(-0.1, 0.5, 0.86)),
    "shaman": dict(pelvis=(0, 0, -0.06), hips=0, chest=4, lean=(10, 0), nod=-5, hand_r=(0.86, 0.44, -0.22), hand_l=(-0.7, 0.3, -0.62), foot_r=(0, -0.05, 0), foot_l=(0, 0.05, 0), w=(0.02, 0.06, 1)),
    "brute": dict(pelvis=(0, 0, -0.10), hips=-6, chest=-8, lean=(12, 0), nod=0, hand_r=(0.98, 0.34, -0.66), hand_l=(-1.02, 0.24, -0.72), foot_r=(0.04, -0.16, 0), foot_l=(-0.04, 0.18, 0), w=(0.16, 0.86, 0.46)),
    "chief": dict(pelvis=(0, 0, -0.06), hips=-10, chest=-12, lean=(5, 0), nod=0, hand_r=(0.66, 0.36, -0.72), hand_l=(-0.5, 0.5, -0.5), foot_r=(0.10, -0.20, 0), foot_l=(-0.10, 0.22, 0), w=(-0.72, 0.34, 0.58), two=1),
}
KINDS = list(READY)
_rest = {}
FROM = {}  # stance -> (family, body, whose way of going it has): the other peoples' (make_moves_of.py)


def like(kind):
    return FROM[kind][2] if kind in FROM else kind


def rest(kind):
    if kind not in _rest:
        fam, body, _l = FROM.get(kind, ("goblins", kind, kind))
        d = json.loads((ROOT / f"data/monsters/{fam}/{body}.json").read_text())["rest"]
        _rest[kind] = {n: np.array(v) for n, v in d.items()}
    return _rest[kind]


def ready(kind, **more):
    out = {n: np.zeros(c) for n, c in KEYS.items()}
    for n, v in (READY[kind] | more).items():
        out[n] = np.atleast_1d(np.array(v, float))
    return out


def solve(kind, k) -> list:
    r = rest(kind)
    leg = r["hip_r"][2] - r["ankle_r"][2]
    up1, fore = np.linalg.norm(r["elbow_r"] - r["shoulder_r"]), np.linalg.norm(r["hand_r"] - r["elbow_r"])
    thigh, shin = np.linalg.norm(r["knee_r"] - r["hip_r"]) * 1.02, np.linalg.norm(r["ankle_r"] - r["knee_r"]) * 1.02
    arm = up1 + fore
    pel = r["pelvis"] + k["pelvis"] * leg
    neck = pel + tip([0, 0, r["neck"][2] - r["pelvis"][2]], *k["lean"])
    n = math.radians(k["nod"][0] + k["lean"][0] * 0.35)
    long = r["neck"][2] * 0.16
    head = neck + turn([0, math.sin(n) * long, (math.cos(n) - 1) * long], k["chest"][0] * 0.4)
    mid = neck + np.array([0, 0, r["shoulder_r"][2] - r["neck"][2]])
    j = {"pelvis": pel, "neck": neck, "head": head}
    w = k["w"] / max(np.linalg.norm(k["w"]), 1e-6)
    for s, sign in (("r", 1), ("l", -1)):
        sh = mid + tip(turn([r["shoulder_" + s][0], 0, 0], k["chest"][0]), 0, k["lean"][1])
        to = mid + k["hand_" + s] * arm
        if s == "l" and k["two"][0] > 0:
            on = j["hand_r"] + w * GRIP.get(like(kind), 0.5) * arm
            to = to * (1 - k["two"][0]) + on * k["two"][0]
        el, hand = bend(sh, to, up1, fore, turn([sign * 0.6, -0.9, -0.45], k["chest"][0]))
        hip = pel + turn(r["hip_" + s] - r["pelvis"], k["hips"][0])
        foot = r["ankle_" + s] + k["foot_" + s] * leg
        knee, foot = bend(hip, foot, thigh, shin, turn([sign * 0.25, 1, 0.1], k["hips"][0] * 0.6))
        j |= {"shoulder_" + s: sh, "elbow_" + s: el, "hand_" + s: hand, "hip_" + s: hip, "knee_" + s: knee, "foot_" + s: foot}
    j["w"] = w * 10
    return [j[n] for n in JOINTS] + [np.array([k["pitch_r"][0], k["pitch_l"][0], k["pull"][0]]) / 10]


def play(kind, keys, base=None):
    """[(second, {what changes})] -> what he is at any second: what a key leaves out stays as he stands ready."""
    b = base or ready(kind)
    t = [q[0] for q in keys]
    rows = {n: np.array([np.atleast_1d(np.array(q[1].get(n, b[n]), float)) for q in keys]) for n in KEYS}
    curve = {n: PchipInterpolator(t, rows[n]) for n in KEYS}
    return lambda s: {n: curve[n](min(max(s, t[0]), t[-1])) for n in KEYS}


# ------------------------------------------------------------------ what they all do

def idle(kind):
    slow = {"brute": 0.7, "chief": 0.8}.get(like(kind), 1.0)

    def at(u):
        k = ready(kind)
        b, late, sway = 0.5 - 0.5 * math.cos(2 * math.pi * u), 0.5 - 0.5 * math.cos(2 * math.pi * (u - 0.1)), math.sin(2 * math.pi * u)
        big = {"grunt": 1.4, "brute": 1.5}.get(like(kind), 1.0)
        k["pelvis"] = k["pelvis"] + [0.03 * sway * big, 0, 0.02 * b]
        k["lean"] = k["lean"] + [-3 * b * big, 1.5 * sway]
        k["chest"] = k["chest"] + 3 * sway
        k["nod"] = k["nod"] + 3 * late
        for s in ("hand_r", "hand_l"):
            k[s] = k[s] + [0, 0.02 * sway, 0.04 * late * big]
        return k
    return at, 2.6 / slow, 0


def gait(kind, stride, stance, lift, lean, swing, bob, long):
    """stride in legs either way; -> pose at a part of the round, how long the round is, how far it carries him (px)."""
    leg = rest(kind)["hip_r"][2] - rest(kind)["ankle_r"][2]

    def at(u):
        k = ready(kind)
        legs = {"r": u, "l": u + 0.5}
        for s, sign in (("r", 1), ("l", -1)):
            y, up, roll = step(legs[s], stride, stance, lift, lift * 1.5, 14, -36)
            k["foot_" + s] = np.array([READY[kind]["foot_" + s][0] * 0.6, y, max(up * (1.0 if up < 0.3 else 1.0), 0)])
            k["pitch_" + s] = np.array([roll])
        a = math.cos(2 * math.pi * u)
        k["hips"] = np.array([10 * a])
        k["chest"] = np.array([-swing * 40 * a + READY[kind]["chest"] * 0.5])
        k["pelvis"] = k["pelvis"] + [0.05 * math.sin(2 * math.pi * u), 0, -bob * math.cos(4 * math.pi * (u - 0.07)) - bob]
        k["lean"] = np.array([READY[kind]["lean"][0] + lean, 2.5 * math.sin(2 * math.pi * u)])
        # (the leg in front, the arm behind; what is held in both hands or ready swings less)
        free_r = {"grunt": 1, "archer": 0.8, "brute": 0.5}.get(like(kind), 0.16)
        free_l = {"grunt": 1, "archer": 0.4, "brute": 1, "shaman": 0.8}.get(like(kind), 0.12)
        k["hand_r"] = k["hand_r"] + np.array([0, -swing * a, swing * 0.25 * abs(a)]) * free_r
        k["hand_l"] = k["hand_l"] + np.array([0, swing * a, swing * 0.25 * abs(a)]) * free_l
        return k
    return at, long, 2 * stride * leg / stance


def walk(kind):
    v = {"grunt": (0.42, 0.6, 0.16, 2, 0.34, 0.045, 0.62), "spear": (0.38, 0.62, 0.14, 1, 0.2, 0.035, 0.66), "archer": (0.42, 0.6, 0.15, 1, 0.3, 0.035, 0.64), "shaman": (0.26, 0.62, 0.10, 3, 0.2, 0.05, 0.7),
         "brute": (0.36, 0.64, 0.16, 3, 0.3, 0.05, 1.05), "chief": (0.38, 0.62, 0.15, 2, 0.2, 0.035, 0.95)}[like(kind)]
    return gait(kind, *v)


def run(kind):
    v = {"grunt": (0.62, 0.44, 0.36, 12, 0.6, 0.09, 0.44), "spear": (0.58, 0.46, 0.32, 9, 0.3, 0.07, 0.48), "archer": (0.60, 0.46, 0.32, 9, 0.5, 0.07, 0.48), "shaman": (0.40, 0.5, 0.2, 9, 0.3, 0.08, 0.5),
         "brute": (0.56, 0.48, 0.30, 16, 0.6, 0.09, 0.62), "chief": (0.54, 0.48, 0.30, 11, 0.3, 0.07, 0.64)}[like(kind)]
    return gait(kind, *v)


def hurt(kind):
    r = READY[kind]
    back = dict(pelvis=(0, -0.16, r["pelvis"][2] - 0.06), lean=(r["lean"][0] - 24, 5), nod=-16, chest=r["chest"] + 16, hand_r=np.array(r["hand_r"]) + [0.1, -0.2, 0.25], hand_l=np.array(r["hand_l"]) + [-0.1, -0.25, 0.3], foot_r=(0.1, -0.4, 0), two=0)
    return play(kind, [(0, {}), (0.08, back), (0.17, back), (0.36, {})]), 0.36, {}


def death(kind):
    """The knees give, he goes over backwards and lies."""
    r = READY[kind]
    slow = {"brute": 1.5, "chief": 1.6}.get(like(kind), 1.0)
    big = like(kind) in ("brute", "chief")
    # (lying: the hips a hand over the ground)
    low = -(rest(kind)["pelvis"][2] - (5.5 if big else 3.0)) / (rest(kind)["hip_r"][2] - rest(kind)["ankle_r"][2])
    lie = dict(pelvis=(0, -0.7, low), lean=(-88, 4), nod=6, chest=6, hand_r=(1.0, -0.12, -0.05), hand_l=(-1.0, -0.3, -0.02), foot_r=(0.25, 0.55, 0.02), foot_l=(-0.2, 0.42, 0.02), pitch_r=70, pitch_l=70, w=(0.8, -0.5, -0.06), two=0)
    keys = [(0, {}), (0.10, dict(pelvis=(0, -0.10, r["pelvis"][2] - 0.1), lean=(-16, 6), nod=-24, hand_r=(1.0, 0.3, 0.1), hand_l=(-1.0, 0.2, 0.2), two=0)),
            (0.34, dict(pelvis=(0, -0.3, low * 0.55), lean=(-38, 8), nod=-10, hand_r=(1.0, 0.1, 0.1), hand_l=(-0.98, 0.1, 0.2), foot_r=(0.15, 0.1, 0), foot_l=(-0.12, 0.3, 0), w=(0.7, 0.3, 0.4), two=0)),
            (0.60, lie), (0.68, lie | {"lean": (-80, 4), "hand_r": (1.0, -0.1, 0.12), "hand_l": (-1.0, -0.2, 0.12)}), (0.80, lie), (0.9, lie)]
    return play(kind, [(t * slow, k) for t, k in keys]), 0.9 * slow, {}


def sit(kind):
    """By the fire: on the ground, knees up, warming a hand."""
    leg = rest(kind)["hip_r"][2] - rest(kind)["ankle_r"][2]
    low = -(rest(kind)["pelvis"][2] - (7.0 if like(kind) in ("brute", "chief") else 4.0)) / leg

    def at(u):
        k = ready(kind, pelvis=(0, -0.25, low), hips=0, chest=0, lean=(12, 0), nod=0, hand_r=(0.62, 0.62, -0.5), hand_l=(-0.42, 0.86, -0.34), foot_r=(0.1, 0.55, 0), foot_l=(-0.1, 0.6, 0), w=(0.75, 0.45, -0.15), two=0)
        b = math.sin(2 * math.pi * u)
        k["lean"] = k["lean"] + [3 * b, 2 * math.sin(2 * math.pi * u + 1)]
        k["hand_l"] = k["hand_l"] + [0, 0.05 * math.sin(4 * math.pi * u), 0.04 * b]
        k["nod"] = k["nod"] + 6 * max(math.sin(2 * math.pi * u + 2), 0)
        return k
    return at, 3.4, 0


def cheer(kind):
    """What he has in his hand goes up and shakes: come, all of you."""
    r = READY[kind]
    hi = dict(pelvis=(0, 0, 0), lean=(-7, 0), nod=-20, chest=6, hand_r=(0.42, 0.18, 0.92), w=(0.1, 0.15, 1), hand_l=(-0.9, 0.1, -0.1), foot_l=(-0.1, 0.2, 0), two=0)
    lo = hi | dict(hand_r=(0.5, 0.3, 0.72), nod=-12, pelvis=(0, 0, -0.08))
    return play(kind, [(0, {}), (0.22, hi), (0.34, lo), (0.46, hi), (0.58, lo), (0.70, hi), (0.95, {})]), 0.95, {}


# ------------------------------------------------------------------ attacks. {"hit": seconds, "air": [off the ground, down again]}

def chop(kind):
    back = dict(pelvis=(0, -0.14, -0.10), chest=34, hips=14, lean=(-6, 3), nod=-6, hand_r=(0.62, -0.34, 0.66), w=(0.1, -0.55, 0.83), hand_l=(-0.6, 0.66, -0.12), foot_l=(-0.08, 0.30, 0.05))
    down = dict(pelvis=(0, 0.26, -0.30), chest=-34, hips=-16, lean=(30, -3), nod=-16, hand_r=(0.10, 0.96, -0.30), w=(-0.1, 0.93, -0.36), hand_l=(-0.9, -0.2, -0.3), foot_l=(-0.08, 0.62, 0))
    past = down | dict(hand_r=(-0.22, 0.62, -0.74), w=(-0.42, 0.45, -0.79), lean=(34, -4))
    return play(kind, [(0, {}), (0.30, back), (0.44, back | {"hand_r": (0.60, -0.42, 0.70), "chest": 38}), (0.52, down), (0.62, past), (0.78, past), (1.10, {})]), 1.10, {"hit": [0.52]}


def leap(kind):
    crouch = dict(pelvis=(0, -0.1, -0.52), lean=(34, 0), nod=-30, hand_r=(0.7, -0.4, 0.10), hand_l=(-0.7, -0.4, 0.0), w=(0.2, -0.7, 0.66), foot_r=(0.12, -0.2, 0), foot_l=(-0.12, 0.2, 0))
    fly = dict(pelvis=(0, 0.1, 0.02), lean=(4, 0), nod=-14, chest=20, hand_r=(0.40, -0.10, 0.98), hand_l=(-0.8, 0.5, 0.2), w=(0.0, -0.5, 0.87), foot_r=(0.1, -0.36, 0.45), foot_l=(-0.1, 0.42, 0.5), pitch_r=-30, pitch_l=10)
    land = dict(pelvis=(0, 0.2, -0.48), lean=(42, 0), nod=-22, chest=-20, hand_r=(0.10, 0.92, -0.46), hand_l=(-0.9, -0.1, 0.0), w=(-0.05, 0.86, -0.5), foot_r=(0.1, -0.3, 0), foot_l=(-0.1, 0.5, 0))
    if like(kind) == "chief":
        for k in (crouch, fly, land):
            k["two"] = 1
        crouch |= dict(hand_r=(0.7, -0.1, -0.2), w=(-0.1, -0.7, 0.7))
        fly |= dict(hand_r=(0.3, 0.05, 0.8), w=(0.0, -0.55, 0.84))
        land |= dict(hand_r=(0.12, 0.80, -0.5), w=(0, 0.9, -0.42))
        return play(kind, [(0, {}), (0.42, crouch), (0.62, crouch), (0.72, fly), (0.98, fly), (1.10, land), (1.62, land), (2.1, {})]), 2.1, {"hit": [1.10], "air": [0.64, 1.08]}
    return play(kind, [(0, {}), (0.32, crouch), (0.46, crouch), (0.55, fly), (0.72, fly), (0.82, land), (1.10, land), (1.45, {})]), 1.45, {"hit": [0.80], "air": [0.48, 0.80]}


def thrust(kind):
    back = dict(pelvis=(0, -0.24, -0.16), chest=38, hips=16, lean=(4, 0), hand_r=(0.62, -0.62, -0.34), w=(-0.1, 0.99, 0.10), hand_l=(-0.40, 0.70, -0.28), foot_l=(-0.05, 0.2, 0))
    out = dict(pelvis=(0, 0.36, -0.30), chest=-44, hips=-20, lean=(22, 0), nod=-14, hand_r=(0.10, 1.05, -0.26), w=(0.0, 1.0, 0.02), hand_l=(-0.86, 0.1, -0.35), foot_l=(-0.05, 0.86, 0), foot_r=(0.08, -0.4, 0), pitch_r=-24)
    return play(kind, [(0, {}), (0.34, back), (0.50, back | {"hand_r": (0.62, -0.70, -0.32)}), (0.57, out), (0.76, out), (1.15, {})]), 1.15, {"hit": [0.57]}


def thrusts(kind):
    back = dict(pelvis=(0, -0.2, -0.2), chest=34, hips=14, lean=(6, 0), hand_r=(0.62, -0.58, -0.30), w=(-0.1, 0.99, 0.08), hand_l=(-0.42, 0.66, -0.28))
    out = dict(pelvis=(0, 0.26, -0.28), chest=-40, hips=-18, lean=(20, 0), nod=-14, hand_r=(0.10, 1.02, -0.2), w=(0.0, 1.0, 0.06), hand_l=(-0.86, 0.1, -0.35), foot_l=(-0.05, 0.62, 0), foot_r=(0.08, -0.3, 0))
    again = back | dict(pelvis=(0, 0.12, -0.24), foot_l=(-0.05, 0.62, 0), hand_r=(0.62, -0.35, -0.1))
    far = out | dict(pelvis=(0, 0.5, -0.34), foot_l=(-0.05, 1.0, 0), hand_r=(0.08, 1.05, -0.36), w=(0, 1, -0.1))
    return play(kind, [(0, {}), (0.30, back), (0.44, back), (0.51, out), (0.60, out), (0.80, again), (0.90, far), (1.10, far), (1.5, {})]), 1.5, {"hit": [0.51, 0.90]}


def shoot(kind):
    side = dict(chest=-62, hips=-34, lean=(2, 0), nod=2, pelvis=(0, 0, -0.06), foot_l=(-0.1, 0.34, 0), foot_r=(0.12, -0.3, 0))
    up = side | dict(hand_l=(-0.12, 0.98, -0.04), hand_r=(0.02, 0.80, -0.04), w=(0, 0.05, 1))
    drawn = side | dict(hand_l=(-0.12, 1.02, 0.0), hand_r=(0.20, 0.04, 0.05), w=(0, 0.02, 1), pull=1)
    off = side | dict(hand_l=(-0.12, 1.02, 0.0), hand_r=(0.42, -0.18, 0.08), w=(0, 0.06, 1), pull=0)
    return play(kind, [(0, {}), (0.26, up), (0.62, drawn), (0.86, drawn), (0.885, off), (1.02, off), (1.35, {})]), 1.35, {"hit": [0.87]}


def hop(kind):
    low = dict(pelvis=(0, 0.05, -0.34), lean=(20, 0), foot_l=(-0.06, 0.2, 0))
    fly = dict(pelvis=(0, 0, 0.0), lean=(16, 0), nod=-12, foot_r=(0.06, 0.1, 0.3), foot_l=(-0.06, 0.46, 0.34), hand_r=(0.9, 0.3, 0.0), hand_l=(-0.9, 0.4, 0.0))
    return play(kind, [(0, {}), (0.09, low), (0.18, fly), (0.34, fly), (0.44, low), (0.58, {})]), 0.58, {"hit": [0.10], "air": [0.10, 0.42]}


def bolt(kind):
    back = dict(pelvis=(0, -0.12, -0.08), chest=30, lean=(0, 0), nod=-4, hand_r=(0.72, -0.12, 0.30), w=(0.1, -0.35, 0.94), hand_l=(-0.4, 0.86, -0.05))
    out = dict(pelvis=(0, 0.2, -0.16), chest=-26, lean=(22, 0), nod=-8, hand_r=(0.18, 0.92, 0.0), w=(0.0, 0.84, 0.54), hand_l=(-0.86, 0.1, -0.2), foot_l=(0, 0.4, 0))
    return play(kind, [(0, {}), (0.34, back), (0.66, back | {"hand_r": (0.70, -0.16, 0.38)}), (0.76, out), (0.96, out), (1.35, {})]), 1.35, {"hit": [0.76]}


def plant(kind):
    """The staff goes up and its butt comes down on the ground."""
    hi = dict(pelvis=(0, 0, 0.02), lean=(-6, 0), nod=-20, hand_r=(0.44, 0.45, 0.62), hand_l=(-0.7, 0.4, 0.62), w=(0, 0.05, 1))
    lo = dict(pelvis=(0, 0.05, -0.34), lean=(24, 0), nod=0, hand_r=(0.40, 0.72, -0.34), hand_l=(-0.86, 0.2, -0.10), w=(0, 0.02, 1))
    return play(kind, [(0, {}), (0.42, hi), (0.80, hi | {"hand_r": (0.44, 0.45, 0.70)}), (0.90, lo), (1.15, lo), (1.5, {})]), 1.5, {"hit": [0.90]}


def pray(kind):
    """Both arms up, swaying, for as long as it takes."""
    a = dict(pelvis=(0.05, 0, 0.0), lean=(-8, 5), nod=-22, hand_r=(0.66, 0.36, 0.66), hand_l=(-0.72, 0.36, 0.66), w=(0.15, 0.05, 1))
    b = a | dict(pelvis=(-0.05, 0, -0.05), lean=(-6, -5), hand_l=(-0.66, 0.4, 0.74), w=(-0.1, 0.05, 1))
    return play(kind, [(0, {}), (0.36, a), (0.72, b), (1.08, a), (1.44, b), (1.70, a | {"hand_r": (0.6, 0.6, 0.3), "lean": (8, 0)}), (2.1, {})]), 2.1, {"hit": [1.55]}


def slam(kind):
    up = dict(pelvis=(0, -0.10, 0.02), chest=6, hips=0, lean=(-14, 0), nod=-10, hand_r=(0.24, 0.10, 0.92), w=(0, -0.62, 0.78), two=1, foot_l=(-0.08, 0.26, 0))
    down = dict(pelvis=(0, 0.22, -0.34), chest=-4, lean=(44, 0), nod=-20, hand_r=(0.14, 0.88, -0.56), w=(0, 0.92, -0.40), two=1, foot_l=(-0.08, 0.5, 0))
    return play(kind, [(0, {}), (0.55, up), (0.90, up | {"lean": (-18, 0), "hand_r": (0.24, 0.02, 0.96)}), (1.04, down), (1.60, down), (2.15, {})]), 2.15, {"hit": [1.04]}


def sweep(kind):
    back = dict(pelvis=(0.1, -0.10, -0.12), chest=62, hips=26, lean=(6, 8), nod=-4, hand_r=(1.0, -0.40, -0.10), w=(0.72, -0.68, 0.14), two=0, hand_l=(-0.35, 0.9, -0.25), foot_l=(-0.08, 0.36, 0))
    mid = dict(pelvis=(0, 0.14, -0.24), chest=-6, hips=0, lean=(18, 0), hand_r=(0.42, 0.98, -0.40), w=(0.36, 0.93, -0.06), two=0, hand_l=(-0.9, 0.1, -0.2), foot_l=(-0.08, 0.5, 0))
    past = dict(pelvis=(-0.1, 0.10, -0.20), chest=-62, hips=-24, lean=(14, -8), hand_r=(-0.62, 0.72, -0.24), w=(-0.96, 0.10, 0.10), two=0, hand_l=(-1.0, -0.4, -0.2), foot_l=(-0.08, 0.5, 0))
    return play(kind, [(0, {}), (0.48, back), (0.74, back | {"chest": 68}), (0.86, mid), (0.97, past), (1.16, past), (1.7, {})]), 1.7, {"hit": [0.86]}


def bellow(kind):
    """Before he charges: he stamps, bends low and roars."""
    r = READY[kind]
    low = dict(pelvis=(0, -0.16, -0.30), lean=(36, 0), nod=-34, hand_r=(1.0, -0.2, -0.4), hand_l=(-1.0, -0.2, -0.4), foot_r=(0.04, -0.4, 0), foot_l=(-0.04, 0.3, 0))
    return play(kind, [(0, {}), (0.24, low), (0.38, low | {"foot_r": (0.04, -0.2, 0.3)}), (0.50, low | {"foot_r": (0.04, -0.45, 0)}), (0.64, low | {"foot_r": (0.04, -0.2, 0.3)}), (0.78, low | {"foot_r": (0.04, -0.5, 0)}), (0.95, low)]), 0.95, {"hit": [0.92]}


def dazed(kind):
    def at(u):
        k = ready(kind, pelvis=(0, 0, -0.3), lean=(24, 0), nod=20, hand_r=(0.8, 0.5, -0.8), hand_l=(-0.5, 0.75, 0.3), w=(0.2, 0.6, -0.76), two=0)
        k["lean"] = k["lean"] + [5 * math.sin(4 * math.pi * u), 9 * math.sin(2 * math.pi * u)]
        k["pelvis"] = k["pelvis"] + [0.08 * math.sin(2 * math.pi * u + 0.6), 0, 0]
        return k
    return at, 1.5, 0


def cleave(kind):
    back = dict(pelvis=(0.08, -0.12, -0.10), chest=58, hips=24, lean=(2, 6), hand_r=(0.92, -0.30, 0.02), w=(0.60, -0.74, 0.30), two=1, foot_l=(-0.1, 0.40, 0))
    mid = dict(pelvis=(0, 0.16, -0.24), chest=-4, lean=(18, 0), nod=-8, hand_r=(0.36, 0.84, -0.42), w=(0.30, 0.95, -0.02), two=1, foot_l=(-0.1, 0.62, 0))
    past = dict(pelvis=(-0.08, 0.14, -0.20), chest=-58, hips=-22, lean=(12, -6), hand_r=(-0.40, 0.60, -0.36), w=(-0.97, 0.15, 0.16), two=0.6, hand_l=(-0.9, 0.2, -0.2), foot_l=(-0.1, 0.62, 0))
    return play(kind, [(0, {}), (0.36, back), (0.52, back | {"chest": 64}), (0.62, mid), (0.72, past), (0.88, past), (1.25, {})]), 1.25, {"hit": [0.62]}


def backhand(kind):
    """The way back of the axe, out of where the first swing ended."""
    start = dict(pelvis=(-0.08, 0.10, -0.20), chest=-62, hips=-22, lean=(8, -6), hand_r=(-0.42, 0.55, -0.22), w=(-0.95, -0.15, 0.26), two=0.7, hand_l=(-0.9, 0.2, -0.2), foot_l=(-0.1, 0.5, 0))
    mid = dict(pelvis=(0, 0.26, -0.24), chest=0, lean=(18, 0), nod=-8, hand_r=(0.30, 0.92, -0.38), w=(-0.10, 0.99, 0.0), two=0.5, hand_l=(-0.6, 0.6, -0.3), foot_r=(0.1, 0.36, 0), foot_l=(-0.1, 0.4, 0))
    past = dict(pelvis=(0.1, 0.2, -0.18), chest=56, hips=20, lean=(10, 8), hand_r=(0.98, 0.10, -0.10), w=(0.90, -0.30, 0.30), two=0, hand_l=(-0.7, 0.7, -0.2), foot_r=(0.1, 0.36, 0), foot_l=(-0.1, 0.4, 0))
    return play(kind, [(0, start), (0.30, start), (0.40, mid), (0.50, past), (0.68, past), (1.05, {})]), 1.05, {"hit": [0.40]}


def spin(kind):
    def at(u):
        k = ready(kind, pelvis=(0, 0, -0.26), chest=-10, hips=-6, lean=(12, 0), hand_r=(0.52, 0.72, -0.40), w=(0.30, 0.95, 0.05), two=1, foot_r=(0.2, -0.3, 0), foot_l=(-0.2, 0.35, 0))
        for s, sh in (("r", 0.0), ("l", 0.5)):
            k["foot_" + s] = k["foot_" + s] + [0, 0, 0.2 * max(math.sin(2 * math.pi * (u + sh)), 0)]
        return k
    return at, 0.4, 0


def roar(kind):
    draw = dict(pelvis=(0, -0.05, -0.30), lean=(28, 0), nod=16, chest=0, hand_r=(0.7, 0.4, -0.7), hand_l=(-0.7, 0.4, -0.7), w=(0.2, 0.7, 0.5), two=0)
    out = dict(pelvis=(0, 0, 0.02), lean=(-18, 0), nod=-36, chest=0, hand_r=(0.96, 0.0, 0.50), hand_l=(-1.0, 0.0, 0.42), w=(0.5, 0.1, 0.86), two=0, foot_r=(0.14, -0.2, 0), foot_l=(-0.14, 0.2, 0))
    shake = out | dict(lean=(-15, 3), nod=-30, hand_r=(0.96, 0.05, 0.42))
    return play(kind, [(0, {}), (0.40, draw), (0.62, out), (0.78, shake), (0.94, out), (1.10, shake), (1.30, out), (1.75, {})]), 1.75, {"hit": [0.66]}


COMMON = {"idle": idle, "walk": walk, "run": run, "hurt": hurt, "death": death, "sit": sit}
CLIPS = {"grunt": {"chop": chop, "leap": leap, "cheer": cheer}, "spear": {"thrust": thrust, "thrusts": thrusts, "cheer": cheer}, "archer": {"shoot": shoot, "hop": hop, "cheer": cheer},
         "shaman": {"bolt": bolt, "plant": plant, "pray": pray}, "brute": {"slam": slam, "sweep": sweep, "bellow": bellow, "dazed": dazed, "roar": roar},
         "chief": {"cleave": cleave, "backhand": backhand, "slam": slam, "leap": leap, "spin": spin, "roar": roar, "dazed": dazed}}
LOOPS = {"idle", "walk", "run", "sit", "dazed", "spin"}


def write(family: str, kinds: dict) -> None:
    """kinds: stance -> its clips. The poses lie one behind the other in moves.poses (32 bit numbers, px), moves.json says where whose begin."""
    out, flat = {}, []
    for kind, clips in kinds.items():
        out[kind] = {}
        for clip, f in (COMMON | clips).items():
            at, long, more = f(kind)
            loop = clip in LOOPS
            n = max(round(long * RATE), 4)
            poses = [solve(kind, at(i / n if loop else i / RATE)) for i in range(n if loop else n + 1)]
            entry = {"long": round(long, 3), "loop": loop, "from": len(flat) // 3, "poses": len(poses)}
            flat += [round(float(v), 1) for p in poses for q in p for v in q]
            if loop and more:
                entry["carries"] = round(float(more), 2)
            elif more:
                entry |= more
            out[kind][clip] = entry
    where = ROOT / f"data/monsters/{family}"
    np.array(flat, "<f4").tofile(where / "moves.poses")
    data = {"_about": "Made by tools/make_goblin_moves.py (make_moves_of.py): stance -> clip -> where its poses are in moves.poses: x y z of each joint in px (right, forward, up); "
            "after the joints: how far each foot is tipped, how far the bow is drawn (/ 10)", "rate": RATE, "joints": JOINTS, "clips": out}
    (where / "moves.json").write_text(json.dumps(data, separators=(",", ":")))
    print(family, (where / "moves.poses").stat().st_size // 1024, "KB")


if __name__ == "__main__":  # (three goblins have their stances there)
    import make_moves_of
    make_moves_of.m.write("goblins", make_moves_of.GOBLINS)
