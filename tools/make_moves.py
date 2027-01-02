#!/usr/bin/env python3
"""The smooth skeleton: every move of his as a 3D pose, STEPS poses to one frame of the old clip -> data/player/moves.json.

Armor made of pieces (game/character/character_rig.gd, docs/character.md) hangs on it; his own body and gear drawn frame by frame
don't use it (they have data/player/peasant_skeleton.json, measured from the pictures).
Standing, walking, running and scratching his head are written here (GAITS below); every other clip comes from the 3D poses its
pictures were once made from (paperdoll/tool_poses.json), run smooth between its frames. Knees and elbows are worked out
(two bones, a side to bend to), so a hand or foot is all that has to be placed.
Units: the character's box, [right, forward, up] from the ground under him; about 27 px of the world to one.
  python3 tools/make_moves.py [look]     (`look`: stick figures in /tmp/moves.png)
"""
import json
import math
import sys
from pathlib import Path

import numpy as np
from scipy.interpolate import CubicSpline, PchipInterpolator

ROOT = Path(__file__).resolve().parent.parent
POSES = ROOT / "assets/art/characters/peasant/paperdoll/tool_poses.json"
OUT = ROOT / "data/player/moves.json"
STEPS = 4
JOINTS = ["pelvis", "neck", "head", "shoulder_r", "elbow_r", "hand_r", "shoulder_l", "elbow_l", "hand_l",
          "hip_r", "knee_r", "foot_r", "toe_r", "hip_l", "knee_l", "foot_l", "toe_l"]
# his measures
PELVIS, HIP, NECK, SHOULDER = 0.238, 0.082, 0.225, 0.148
THIGH, SHIN, ANKLE = 0.098, 0.094, 0.034
UPPER, FORE = 0.108, 0.108
TOE = np.array([0.062, -0.022])  # from the ankle: forward, up
LOOPS = {"idle", "walk", "sprint", "combat_idle", "combat_walk", "combat_walk_back", "combat_strafe_left", "combat_strafe_right",
         "block_hold", "block_walk"}
STANCE = {"right_foot": [0.07, -0.07, 0], "left_foot": [-0.06, 0.09, 0]}


def turn(v, deg):
    a = math.radians(deg)
    return np.array([v[0] * math.cos(a) - v[1] * math.sin(a), v[0] * math.sin(a) + v[1] * math.cos(a), v[2]])


def tip(v, fwd, side):
    """Leans v (from the pelvis) forward and to his right, degrees."""
    a, b = math.radians(fwd), math.radians(side)
    y, z = v[1] * math.cos(a) + v[2] * math.sin(a), v[2] * math.cos(a) - v[1] * math.sin(a)
    return np.array([v[0] * math.cos(b) + z * math.sin(b), y, z * math.cos(b) - v[0] * math.sin(b)])


def bend(a, b, one, two, pole):
    """The joint between a and b (bones `one`, `two` long), bent toward `pole`. -> joint, end (b, or as far as it reaches)"""
    d = b - a
    n = np.linalg.norm(d)
    u = d / max(n, 1e-6)
    far = min(n, (one + two) * 0.995)
    b = a + u * far
    along = (one * one - two * two + far * far) / (2 * max(far, 1e-6))
    out = math.sqrt(max(one * one - along * along, 0.0))
    p = np.array(pole, float)
    p -= u * p.dot(u)
    p /= max(np.linalg.norm(p), 1e-6)
    return a + u * along + p * out, b


def pose(k: dict) -> list:
    """k: pelvis (move from rest), hips / chest (yaw), lean (forward, side), head (nod, yaw), hand_r/l (from the pelvis), foot_r/l
    (ankle, from the ground's middle), pitch_r/l (toe up +), elbow_r/l (side to bend to) -> the joints"""
    pel = np.array([0, 0, PELVIS]) + k["pelvis"]
    up = tip([0, -0.005, NECK], *k["lean"])
    neck = pel + up
    nod = tip([0, 0.012, 0.125], k["lean"][0] * 0.35 + k["head"][0], k["lean"][1] * 0.35)
    j = {"pelvis": pel, "neck": neck, "head": neck + turn(nod, k["chest"] * 0.3 + k["head"][1])}
    for s, sign in (("r", 1), ("l", -1)):
        sh = neck + tip(turn([sign * SHOULDER, 0, 0], k["chest"]), 0, k["lean"][1]) + [0, 0, k.get("shrug", 0.0)]
        el, hand = bend(sh, pel + np.array(k["hand_" + s]), UPPER, FORE, k.get("elbow_" + s) if k.get("elbow_" + s) is not None else turn([sign * 0.45, -1, -0.25], k["chest"]))
        hip = pel + turn([sign * HIP, 0, -0.012], k["hips"])
        yaw = k.get("toes_" + s, sign * -9.0) + k["hips"] * 0.6
        foot = np.array(k["foot_" + s], float)
        knee, foot = bend(hip, foot, THIGH, SHIN, turn([sign * 0.12, 1, 0.1], yaw))
        p = math.radians(k.get("pitch_" + s, 0.0))
        toe = foot + turn([0, TOE[0] * math.cos(p) - TOE[1] * math.sin(p), TOE[0] * math.sin(p) + TOE[1] * math.cos(p)], yaw)
        j |= {"shoulder_" + s: sh, "elbow_" + s: el, "hand_" + s: hand, "hip_" + s: hip, "knee_" + s: knee, "foot_" + s: foot, "toe_" + s: toe}
    return [j[n] for n in JOINTS]


# ------------------------------------------------------------------ standing, walking, running

def wave(t, turns=1.0, shift=0.0):
    return math.sin(2 * math.pi * (t * turns + shift))


def track(t, keys):
    """A smooth closed curve through (time, value..) keys, time 0..1."""
    x = [k[0] for k in keys] + [keys[0][0] + 1]
    y = np.array([k[1:] for k in keys] + [keys[0][1:]], float)
    return PchipInterpolatorLoop(x, y)(t % 1.0)


class PchipInterpolatorLoop:
    def __init__(self, x, y):
        x = np.array(x, float)
        self.f = PchipInterpolator(np.concatenate([x[:-1] - 1, x, x[1:] + 1]), np.concatenate([y[:-1], y, y[1:]]))

    def __call__(self, t):
        return self.f(t)


def idle(t):
    """Weight on both feet, a slow breath: the chest fills, the shoulders rise a little, the arms hang and follow late."""
    b, late = 0.5 - 0.5 * math.cos(2 * math.pi * t), 0.5 - 0.5 * math.cos(2 * math.pi * (t - 0.08))
    sway = wave(t, 1, 0.1)
    return dict(pelvis=[0.004 * sway, 0, -0.012 + 0.003 * b], hips=2 * sway * 0.5, chest=1.5 * sway, lean=(2.0 - 2.0 * b, 0.6 * sway), head=(1.5 * late - 1, -1.5 * sway),
                shrug=0.007 * b, hand_r=[0.188 + 0.004 * late, 0.018, 0.030 + 0.008 * late], hand_l=[-0.188 - 0.004 * late, 0.018, 0.030 + 0.008 * late],
                foot_r=[0.088, -0.012, ANKLE], foot_l=[-0.088, 0.012, ANKLE], toes_r=-16, toes_l=16)


def step(t, stride, stance, lift, kick, strike, off):
    """One foot over a stride: on the ground from `stance` 0 (heel down, in front) to `stance` (toe off, behind), then through the air.
    -> forward, up, pitch"""
    t %= 1.0
    if t < stance:
        s = t / stance
        roll = track_open(s, [(0, strike), (0.22, 0), (0.62, 0), (1, off)])
        y = stride * (1 - 2 * s)
        # heel or toe stays on the ground while the foot rolls over it
        return y, max(-math.sin(math.radians(roll)) * TOE[0], 0.0), roll
    s = (t - stance) / (1 - stance)
    y = -stride + 2 * stride * (0.5 - 0.5 * math.cos(math.pi * s ** 0.92))
    up = track_open(s, [(0, math.sin(math.radians(-off)) * TOE[0]), (0.32, kick), (0.62, lift), (1, 0)])
    return y, up, track_open(s, [(0, off), (0.3, off * 1.1), (0.75, strike * 0.5), (1, strike)])


def track_open(s, keys):
    return float(PchipInterpolator([k[0] for k in keys], [k[1] for k in keys])(s))


def walk(t):
    """Heel down, over the leg, off the toe. The hips swing with the leg, the chest and arms against it; highest over the standing leg."""
    k = dict(head=(-1, 0), lean=(4, 0))
    legs = {"r": t, "l": t + 0.5}
    for s, sign in (("r", 1), ("l", -1)):
        y, up, roll = step(legs[s], 0.118, 0.6, 0.030, 0.062, 16, -38)
        k["foot_" + s] = [sign * 0.076, y + 0.004, ANKLE + up]
        k["pitch_" + s] = roll
        # the arm goes with the other leg
        a = math.cos(2 * math.pi * (legs[s] - 0.04))  # 1: this leg in front
        k["hand_" + s] = [sign * (0.182 - 0.016 * max(-a, 0)), 0.022 - 0.120 * a, 0.030 + 0.022 * abs(a) + 0.030 * max(-a, 0)]
        k["elbow_" + s] = np.array([sign * 0.3, -1, -0.2])
    turn_ = math.cos(2 * math.pi * t)
    k["hips"], k["chest"] = 9 * turn_, -9 * turn_
    # down as the heel takes the weight, up over the standing leg
    k["pelvis"] = [0.011 * math.sin(2 * math.pi * (t + 0.02)), 0.0, -0.020 - 0.012 * math.cos(4 * math.pi * (t - 0.06))]
    k["lean"] = (4, 1.2 * math.sin(2 * math.pi * t))
    return k


def run(t):
    """Leaning in, both feet off the ground twice a stride: the heel comes up behind, the knee drives through high."""
    k = dict(head=(-7, 0))
    legs = {"r": t, "l": t + 0.5}
    for s, sign in (("r", 1), ("l", -1)):
        u = legs[s] % 1.0
        y, up, roll = track(u, [(0.0, 0.115, 0.004, 8), (0.09, 0.055, 0.0, 0), (0.20, -0.035, 0.0, -8), (0.33, -0.150, 0.022, -52), (0.45, -0.178, 0.098, -78),
                                (0.58, -0.075, 0.132, -62), (0.72, 0.085, 0.118, -22), (0.86, 0.172, 0.062, 10)])
        k["foot_" + s] = [sign * 0.064, y, ANKLE + up]
        k["pitch_" + s] = float(roll)
        a = math.cos(2 * math.pi * (u - 0.86))
        k["hand_" + s] = [sign * (0.186 - 0.066 * max(-a, 0)), 0.070 - 0.140 * a, 0.112 - 0.050 * a - 0.02 * a * a]
        k["elbow_" + s] = np.array([sign * 0.35, -1, -0.55])
    turn_ = math.cos(2 * math.pi * (t - 0.86))
    k["hips"], k["chest"] = 11 * turn_, -14 * turn_
    k["pelvis"] = [0.006 * math.sin(2 * math.pi * t), 0.012, -0.018 - 0.022 * math.cos(4 * math.pi * (t - 0.13))]
    k["lean"] = (17, 1.5 * math.sin(2 * math.pi * t))
    return k


def scratch(t):
    """The right hand goes up to the back of the head, rubs it, and comes down again."""
    k = idle(0.0)
    up = track_open(t, [(0, 0), (0.28, 1), (0.74, 1), (1, 0)])
    rub = up * math.sin(2 * math.pi * t * 5) * 0.014
    k["hand_r"] = np.array(k["hand_r"]) * (1 - up) + np.array([0.125 + rub, -0.02, 0.352 + rub * 0.6]) * up + np.array([0.05, 0.02, 0]) * 4 * up * (1 - up)
    k["elbow_r"] = np.array([1, -0.6 + 0.4 * up, -0.3 * (1 - up)])
    k["head"] = (6 * up, 6 * up)
    k["lean"] = (2 - 1 * up, -2 * up)
    return k


GAITS = {"idle": idle, "walk": walk, "sprint": run, "fidget_scratch": scratch}


# ------------------------------------------------------------------ the clips that have poses

def from_poses(clip: str, frames: list, poses: dict) -> list:
    rest = {"right": np.array([0.088, 0, ANKLE]), "left": np.array([-0.088, 0, ANKLE])}
    loop = clip in LOOPS
    n = len(frames)
    keys = []
    # (what a frame leaves out goes evenly from the frame before to the one after)
    full = [dict(f) for f in frames]
    for name in set().union(*[set(f) for f in frames]) - {"tool", "frame", "left_lift"}:
        has = [i for i, f in enumerate(frames) if name in f]
        some = np.array([np.atleast_1d(frames[i][name]) for i in has], float)
        for i, f in enumerate(full):
            if name not in f:
                v = [float(np.interp(i, has, some[:, c])) for c in range(some.shape[1])]
                f[name] = v if len(v) > 1 else v[0]
    for i, f in enumerate(full):
        if clip == "crushing_slash":
            f = STANCE | {"hips": -12, "chest": -18, "lean": [6, 0], "head": [-6, 0]} | f
            f["chest"] = float(np.interp(i, [0, 5, 7, 9, 14], [-10, 32, -28, -30, -10]))
        row = [*f.get("pelvis", [0, 0, 0]), f.get("hips", 0), f.get("chest", f.get("hips", 0)), *f.get("lean", [3, 0]), *f.get("head", [0, 0]), *f["right_hand"], *f["left_hand"]]
        for w in ("right", "left"):
            foot = rest[w] + np.array(f.get(w + "_foot", [0, 0, 0]), float)
            if clip in ("combat_walk", "block_walk") and w + "_foot" not in f:
                foot = foot + STANCE[w + "_foot"]
            row += list(foot)
        for w, sign in (("right", 1), ("left", -1)):
            row += list(f.get(w + "_elbow", [sign * 0.6, -0.7, -0.45]))
        if "left_lift" in f:
            row[14] += f["left_lift"] / 30.0
        keys.append(row)
    keys = np.array(keys, float)
    if loop:
        curve = CubicSpline(np.arange(n + 1), np.vstack([keys, keys[:1]]), bc_type="periodic")
    else:
        curve = PchipInterpolator(np.arange(n), keys)
    out = []
    for q in range(n * STEPS):
        t = q / STEPS
        v = curve(t if loop else min(t, n - 1))
        k = dict(pelvis=v[0:3] + [0, 0, -0.012], hips=v[3], chest=v[4], lean=v[5:7], head=v[7:9], hand_r=v[9:12], hand_l=v[12:15], foot_r=v[15:18], foot_l=v[18:21], elbow_r=v[21:24], elbow_l=v[24:27])
        if clip == "combat_walk":  # (its feet were never written down: short, low steps out of the stance)
            for s, sh in (("r", 0.0), ("l", 0.5)):
                y, up, roll = step(t / n + sh, 0.075, 0.6, 0.022, 0.04, 10, -26)
                k["foot_" + s] = v[15:18] * [1, 0.3, 1] + [0, y, up] if s == "r" else v[18:21] * [1, 0.3, 1] + [0, y, up]
                k["pitch_" + s] = roll
        else:
            for s, a in (("r", 15), ("l", 18)):  # a foot off the ground hangs a little
                k["pitch_" + s] = -min(max(v[a + 2] - ANKLE, 0) * 420, 40)
        out.append(pose(k))
    return out


def main() -> None:
    poses = json.loads(POSES.read_text())
    clips = {}
    old = json.loads((ROOT / "data/player/peasant_skeleton.json").read_text())["anims"]
    for clip in old:
        n = len(old[clip]["south"])
        if clip in GAITS:
            clips[clip] = [pose(GAITS[clip](q / (n * STEPS))) for q in range(n * STEPS)]
        else:
            clips[clip] = from_poses(clip, poses[clip]["frames"], poses)
        assert len(clips[clip]) == n * STEPS, clip
    import weapon_moves as W  # the later weapon classes: poses that also say where the weapon points
    ways, lasts, loops = {}, {}, set(LOOPS)
    for clip, c in W.all_clips().items():
        clips[clip], way, _off = W.smooth(clip, c, poses[c["like"]]["frames"] if c["like"] and c["like"] not in GAITS else None, sys.modules[__name__])
        ways[clip] = [int(round(float(v) * 1000)) for w in way for v in w]
        lasts[clip] = {"times": c["times"], "loop": c["loop"]} | ({"turns": True} if c["turns"] else {}) | ({"spin": c["spin"]} if c["spin"] else {})
        if c["loop"]:
            loops.add(clip)
    (ROOT / "data/player/weapon_clips.json").write_text(json.dumps({"_about": "Made by tools/make_moves.py out of tools/moves_*.py: how long each frame of a weapon's clip lasts, in 1/fps s.",
        "fps": W.FPS, "clips": lasts}, separators=(",", ":")))
    data = {"_about": "Made by tools/make_moves.py. clip -> joints (x, y, z of each, in 1/10000 of his box: right, forward, up), one pose after another.",
            "steps": STEPS, "joints": JOINTS, "loops": sorted(loops),
            "clips": {c: [int(round(float(v) * 10000)) for p in ps for j in p for v in j] for c, ps in clips.items()}, "ways": ways}
    OUT.write_text(json.dumps(data, separators=(",", ":")))
    print(OUT.relative_to(ROOT), OUT.stat().st_size // 1024, "KB")
    if "look" in sys.argv:
        look(clips)


def look(clips) -> None:
    from PIL import Image, ImageDraw
    want = [a for a in sys.argv[2:] if a in clips] or ["idle", "walk", "sprint"]
    S, D, V = 30.0 * 6, 12.0 * 6, 27.0 * 6
    views = [(0, 1), (0.707, 0.707), (1, 0), (0, -1)]
    im = Image.new("RGB", (16 * 118, 150 * len(want) * len(views)), (30, 32, 40))
    dr = ImageDraw.Draw(im)
    for w, clip in enumerate(want):
        ps = clips[clip]
        for v, (fx, fy) in enumerate(views):
            for c in range(16):
                p = ps[c * len(ps) // 16]
                ox, oy = 59 + c * 118, 125 + 150 * (w * len(views) + v)
                at = {}
                for n, (x, y, z) in zip(JOINTS, p):
                    gx, gy = x * -fy + y * fx, x * fx + y * fy
                    at[n] = (ox + S * gx, oy + D * gy - V * z)
                dr.line([(ox - 50, oy), (ox + 50, oy)], fill=(60, 64, 74))
                for s, col in (("l", (240, 150, 90)), ("r", (110, 200, 255))):
                    dr.line([at[n + "_" + s] for n in ("hip", "knee", "foot", "toe")], fill=col, width=4)
                    dr.line([at[n + "_" + s] for n in ("shoulder", "elbow", "hand")], fill=col, width=3)
                dr.line([at["pelvis"], at["neck"]], fill=(230, 230, 230), width=5)
                x, y = at["head"]
                dr.ellipse([x - 13, y - 13, x + 13, y + 13], outline=(230, 230, 230), width=2)
    im.save("/tmp/moves.png")


if __name__ == "__main__":
    main()
