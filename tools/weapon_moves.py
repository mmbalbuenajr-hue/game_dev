#!/usr/bin/env python3
"""How the later weapon classes move (docs/weapons.md "Movements"): poses for the shared skeleton that also say where the weapon points, so the two are always one.
Each class has a file of its own (tools/moves_<class>.py) with CLIPS = {name: clip(...)}; tools/make_moves.py puts them all into data/player/moves.json (poses, and
"ways": where the weapon in the right and in the left hand points) and data/player/weapon_clips.json (how long each frame lasts; WeaponMoves teaches the sprite those).
  python3 tools/weapon_moves.py <clip>..      stick figures with their weapon, /tmp/wm.png

One frame is p(t, az, el, out, up, ...): t = how long (1/14 s); az, el = where the weapon points, degrees (az 0 before him, + to his right, going round without a jump;
el + up); out, up = how far before the hips and how high the (right) hand is; the body turns along by itself (chest, hips) unless told otherwise.
"""
import importlib
import json
import math
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
CLASSES = ["greatsword", "bow", "staff", "gauntlet", "daggers", "spear", "battleaxe"]
FPS = 14.0
STEPS = 4
GUARD_FEET = dict(right_foot=[0.07, -0.07, 0], left_foot=[-0.06, 0.09, 0])


def way(az, el):
    a, e = math.radians(az), math.radians(el)
    return np.array([math.sin(a) * math.cos(e), math.cos(a) * math.cos(e), math.sin(e)])


def p(t, az=0.0, el=0.0, out=0.17, up=0.10, hz=None, yaw=None, hips=None, lean=(6, 0), head=None, pel=(0, 0, -0.05), rf=None, lf=None, az_l=None, el_l=None, **more):
    """hz: the hand's own direction from him (default: half of the way the weapon points, never far); yaw: the chest (default: it goes with the weapon)."""
    if hz is None:
        hz = max(min(az * 0.45, 70), -70)
    yaw = max(min(-az * 0.42, 62), -62) if yaw is None else yaw
    hips = yaw * 0.5 if hips is None else hips
    a = math.radians(hz)
    f = dict(pelvis=list(pel), hips=hips, chest=yaw, lean=list(lean), head=list(head) if head else [-lean[0] * 0.9, -yaw * 0.25],
             right_hand=[math.sin(a) * out, math.cos(a) * out, up], right_foot=list(rf) if rf else GUARD_FEET["right_foot"], left_foot=list(lf) if lf else GUARD_FEET["left_foot"],
             az=az, el=el, az_l=az if az_l is None else az_l, el_l=el if el_l is None else el_l)
    for k, v in more.items():
        f[{"rh": "right_hand", "lh": "left_hand", "re": "right_elbow", "le": "left_elbow"}.get(k, k)] = v
    return t, f


def q(t, rh, lh, yaw=-20.0, lean=(6, 0), pel=(0, 0, -0.05), az=0.0, el=0.0, az_l=0.0, el_l=0.0, hips=None, head=None, rf=None, lf=None, **more):
    """A frame in which each hand has its own place (bow, staff, fists, two blades)."""
    return p(t, az, el, yaw=yaw, hips=hips, lean=lean, head=head, pel=pel, rf=rf, lf=lf, az_l=az_l, el_l=el_l, rh=list(rh), lh=list(lh), **more)


def but(frame, t, **more):
    """The same frame, but ... (rh, lh, re, le, rf, lf, pel for short)."""
    short = {"rh": "right_hand", "lh": "left_hand", "re": "right_elbow", "le": "left_elbow", "rf": "right_foot", "lf": "left_foot", "pel": "pelvis", "yaw": "chest"}
    return t, frame[1] | {short.get(k, k): v for k, v in more.items()}


def clip(frames, words="", loop=False, two=None, like=None, long=0.9, turns=False, spin=None, hold=None):
    """two: how far along the weapon the left hand sits from the right one (box units, - toward the pommel; None: it has a place of its own). long: hand to point.
    like: an older clip whose legs it has. spin: [from frame, to frame, +1 to his left / -1]. turns: his upper body is seen from the next side over when his shoulders turn far."""
    return dict(frames=[f for _t, f in frames], times=[t for t, _f in frames], words=words, loop=loop, two=two, like=like, long=long, turns=turns, spin=spin, hold=hold)


def legs_of(name, guard, n, bob=0.006, turn=3.0, roll=2.0):
    """n frames of a walk: the legs are those of an older clip, hands and weapon stay on guard and give with every step."""
    out = []
    for i in range(n):
        a = 2 * math.pi * i / n
        f = {k: (list(v) if isinstance(v, (list, tuple)) else v) for k, v in guard.items()}
        f["right_hand"] = list(np.array(f["right_hand"]) + [0.004 * math.sin(a), 0, bob * math.cos(2 * a)])
        if "left_hand" in f:
            f["left_hand"] = list(np.array(f["left_hand"]) + [0.004 * math.sin(a), 0, bob * math.cos(2 * a)])
        f["chest"] = f["chest"] + turn * math.sin(a)
        f["el"] = f["el"] + roll * math.cos(2 * a)
        f["el_l"] = f["el_l"] + roll * math.cos(2 * a)
        f.pop("right_foot", None), f.pop("left_foot", None), f.pop("pelvis", None), f.pop("hips", None)
        out.append((1.0, f))
    return out


def stance(pre, guard, hold, two=None, long=0.9, hit=8.0, dodge=None, draw_from=None, breathe=0.006):
    """All a hunter does on guard with it (WeaponClass.STANCE), out of two poses: the guard and the block."""
    g = lambda t, **m: (t, guard[1] | {k: v for k, v in m.items()})
    h = lambda t, **m: (t, hold[1] | {k: v for k, v in m.items()})

    def add(f, pel=(0, 0, 0), rh=(0, 0, 0), az=0.0, el=0.0, lean=0.0):
        f = dict(f)
        f["pelvis"] = list(np.array(f["pelvis"]) + pel)
        f["right_hand"] = list(np.array(f["right_hand"]) + rh)
        if "left_hand" in f:
            f["left_hand"] = list(np.array(f["left_hand"]) + rh)
        f["az"], f["el"], f["el_l"] = f["az"] + az, f["el"] + el, f["el_l"] + el
        f["lean"] = [f["lean"][0] + lean, f["lean"][1]]
        return f
    k = dict(two=two, long=long)
    G, H = guard[1], hold[1]
    half = lambda a, b, s: {q: (list(np.array(a[q]) * (1 - s) + np.array(b[q]) * s) if isinstance(a[q], (list, tuple)) else a[q] * (1 - s) + b[q] * s) for q in a if q in b}
    out = {
        "idle": clip([(1, add(G)), (1, add(G, (0, 0, 0.003), (0, 0, breathe * 0.6), 0, 0.8)), (1, add(G, (0, 0, 0.005), (0, 0, breathe), 0, 1.4)), (1, add(G, (0, 0, 0.003), (0, 0, breathe * 0.7), 0, 1.0))], loop=True, **k),
        "walk": clip(legs_of("combat_walk", G, 8), loop=True, like="combat_walk", **k),
        "back": clip(legs_of("combat_walk_back", G, 8), loop=True, like="combat_walk_back", **k),
        "left": clip(legs_of("combat_strafe_left", G, 8), loop=True, like="combat_strafe_left", **k),
        "right": clip(legs_of("combat_strafe_right", G, 8), loop=True, like="combat_strafe_right", **k),
        "raise": clip([(0.5, half(G, H, 0.25)), (0.6, half(G, H, 0.8)), (0.8, dict(H))], **k),
        "hold": clip([(1, add(H)), (1, add(H, (0, 0, 0.003), (0, 0, 0.004))), (1, add(H, (0, 0, 0.004), (0, 0, 0.005))), (1, add(H, (0, 0, 0.002), (0, 0, 0.002)))], loop=True, **k),
        "hold_walk": clip(legs_of("block_walk", H, 8), loop=True, like="block_walk", **k),
        "hit_light": clip([(0.6, add(H, (0, -0.02, -0.01), (0, -0.03, 0.005), 0, hit * 0.5, -3)), (0.8, add(H, (0, -0.01, -0.006), (0, -0.015, 0), 0, hit * 0.2)), (1.0, dict(H))], **k),
        "hit_heavy": clip([(0.6, add(H, (0, -0.045, -0.03), (0, -0.05, 0.01), hit, hit, -9)), (1.2, add(H, (0, -0.04, -0.035), (0, -0.04, 0.005), hit * 0.7, hit * 0.7, -5)),
                           (1.0, add(H, (0, -0.018, -0.015), (0, -0.015, 0), hit * 0.2, hit * 0.2)), (1.0, dict(H))], **k),
        "dodge": clip(dodge or [g(0.5, pelvis=[0, 0, -0.10], lean=[14, 0]), g(0.6, pelvis=[0, 0.02, -0.06], lean=[22, 0], right_foot=[0.06, -0.20, 0.03], left_foot=[-0.055, 0.16, 0.05]),
                                g(0.9, pelvis=[0, 0.03, -0.03], lean=[20, 0], right_foot=[0.06, -0.16, 0.07], left_foot=[-0.055, 0.17, 0.045]),
                                g(0.7, pelvis=[0, 0.01, -0.10], lean=[14, 0], right_foot=[0.07, -0.13, 0.0], left_foot=[-0.06, 0.15, 0]), g(0.9, pelvis=[0, 0, -0.075], lean=[9, 0]), g(0.6)], **k),
    }
    if draw_from:
        D = draw_from[1]
        out["draw"] = clip([(0.9, half(D, D, 0)), (0.9, dict(D)), (0.6, half(D, G, 0.35)), (0.7, half(D, G, 0.8)), (0.8, dict(G))], **k)
    return {f"{pre}_{name}": c for name, c in out.items()}


def mix(a, b, s):
    """A frame between two."""
    out = {}
    for q in set(a) | set(b):
        u, v = a.get(q, b.get(q)), b.get(q, a.get(q))
        out[q] = list(np.array(u, float) * (1 - s) + np.array(v, float) * s) if isinstance(u, (list, tuple)) else u * (1 - s) + v * s
    return out


def swing(G, wind, hits, rest, hold=1.0, sink=0.03, lean=14, step=0.05, t=(0.45, 0.6, 0.45, 0.35, 0.4, 0.5, 1.2, 1.1, 0.7), low=0.0, **more):
    """A cut round him. wind, rest: (az, el, out, up); hits: three of them. Frames: 0 guard, 1 on the way, 2 wound up (`hold` long), 3 4 5 THE BLOW, 6 carried on, 7 back, 8 guard."""
    g = G[1]
    px, py, pz = g["pelvis"]
    f = lambda a, k, l, y: p(1.0, a[0], a[1], a[2], a[3], lean=(l, -a[0] * 0.05), pel=(a[0] * 0.00012, y, pz - sink * k + low), rf=(0.085, -0.10, 0), lf=(-0.07, 0.10 + step * k, 0), **more)[1]
    w, r = f(wind, 0.8, lean * 0.35, -0.03), f(rest, 0.7, lean * 0.5, 0.035)
    hs = [f(h, 1.0, lean * v, y) for h, v, y in zip(hits, (0.8, 1.15, 1.0), (0.012, 0.035, 0.04))]
    return [(t[0], dict(g)), (t[1], mix(g, w, 0.6)), (hold, w), (t[2], hs[0]), (t[3], hs[1]), (t[4], hs[2]), (t[6], r), (t[7], mix(r, g, 0.65)), (t[8], dict(g))]


def chop(G, top=(178, 50, 0.07, 0.35), down=(0, -20, 0.2, 0.07), hold=1.2, sink=0.07, lean=34, step=0.09, hop=0.0, stay=1.6, t=(0.5, 0.8, 0.45, 0.32, 0.35, 1.3, 1.1, 0.8), **more):
    """Over his head and down before him. 0 guard, 1 lifts, 2 at the top (`hold`), 3 up on his toes, 4 falls, 5 THE BLOW, 6 stays, 7 pulls it up, 8 guard."""
    g = G[1]
    pz = g["pelvis"][2]
    a = p(1, top[0] * 0.8, 68, 0.13, 0.23, hz=34, yaw=-24, hips=-16, lean=(-1, 2), pel=(0, -0.02, pz))[1]
    b = p(1, top[0], top[1], top[2], top[3], hz=14, yaw=-14, hips=-10, lean=(-9, 1), head=(-8, 3), pel=(0, -0.04, pz + 0.01), rf=(0.085, -0.11, 0))[1]
    c = p(1, top[0], 84, 0.10, top[3] + 0.03, hz=4, yaw=-4, hips=-3, lean=(3, 0), pel=(0, 0.01, pz + 0.03 + hop), rf=(0.08, -0.10, 0.02 + hop), lf=(-0.07, 0.10 + step * 0.6, 0.02 + hop))[1]
    d = p(1, 0, 48, 0.19, 0.28, hz=2, yaw=4, hips=2, lean=(lean * 0.55, 0), pel=(0, 0.04, pz + hop * 0.5), rf=(0.085, -0.12, hop * 0.3), lf=(-0.07, 0.10 + step, 0.0))[1]
    e = p(1, *down, hz=0, yaw=8, hips=6, lean=(lean, 0), head=(-6, 0), pel=(0, 0.06, pz - sink), rf=(0.09, -0.14, 0), lf=(-0.075, 0.10 + step, 0), **more)[1]
    return [(t[0], dict(g)), (t[1], a), (hold, b), (t[2], c), (t[3], d), (t[4], e), (stay, mix(e, g, 0.06)), (t[6], mix(e, g, 0.6)), (t[7], dict(g))]


def thrust(G, back=(4, 2, 0.02, 0.13), out=(0, 0, 0.24, 0.155), hold=0.9, lunge=0.09, sink=0.045, lean=24, stay=0.9, hz=75, yaw=(-48, 20), t=(0.4, 0.7, 0.32, 0.45, 0.9, 0.7), **more):
    """Straight at him. 0 guard, 1 draws back, 2 set (`hold`), 3 goes, 4 THE BLOW, 5 held (`stay`), 6 back, 7 guard."""
    g = G[1]
    pz = g["pelvis"][2]
    b = p(1, back[0], back[1], back[2], back[3], hz=hz, yaw=yaw[0], hips=yaw[0] * 0.65, lean=(7, 3), pel=(0.012, -0.05, pz - sink * 0.7), rf=(0.085, -0.13, 0), **more)[1]
    m = p(1, back[0] * 0.3, out[1], (back[2] + out[2]) * 0.55, out[3], hz=8, yaw=yaw[0] * 0.2, hips=-2, lean=(lean * 0.75, 0), pel=(0, 0.02, pz - sink * 0.6), rf=(0.08, -0.16, 0.012), lf=(-0.06, 0.10 + lunge, 0.02), **more)[1]
    e = p(1, *out, hz=2, yaw=yaw[1], hips=yaw[1] * 0.7, lean=(lean, 0), pel=(0, 0.04 + lunge * 0.5, pz - sink), rf=(0.08, -0.17, 0), lf=(-0.06, 0.12 + lunge * 1.1, 0), **more)[1]
    return [(t[0], dict(g)), (t[1], mix(g, b, 0.7)), (hold, b), (t[2], m), (t[3], e), (stay, dict(e)), (t[4], mix(e, g, 0.55)), (t[5], dict(g))]


def dashes(G, reach=0.18, lift=0.05, lean=20, back=False, arms=None, t=(0.35, 0.6, 0.45, 0.8, 0.5, 1.0, 0.9, 0.6)):
    """A long low leap. 0 guard, 1 sinks, 2 off, 3 in the air, 4 comes down, 5 lands, 6 rises, 7 guard. arms: a frame whose hands and weapon he has on the way."""
    g = G[1]
    a = (arms or G)[1]
    pz = g["pelvis"][2]
    s = -1 if back else 1

    def f(k, z, l, r, fl, y=0.0):
        o = mix(g, a, k)
        o["pelvis"], o["lean"], o["right_foot"], o["left_foot"] = [0, y, z], [l, g["lean"][1]], r, fl
        o["head"] = [-l * 0.9, g["head"][1]]
        return o
    return [(t[0], dict(g)), (t[1], f(0.5, pz - 0.055, lean * 0.7, g["right_foot"], g["left_foot"], 0.015 * s)),
            (t[2], f(1, pz + 0.01, lean if not back else 2, [0.075, -reach, 0.03] if not back else [0.075, -0.12, 0.05], [-0.06, reach * 0.8, 0.05] if not back else [-0.06, reach * 0.8, 0.01], 0.02 * s)),
            (t[3], f(1, pz + 0.05 + lift, lean * 0.9 if not back else 5, [0.075, -reach * 0.85, 0.05 + lift], [-0.06, reach, 0.05 + lift], 0.02 * s)),
            (t[4], f(1, pz + 0.01, lean * 0.7, [0.08, -reach * 0.8, 0.03 if not back else 0], [-0.065, reach, 0 if not back else 0.045], 0.02 * s)),
            (t[5], f(0.7, pz - 0.065, lean * 0.85 if not back else 13, [0.085, -0.14, 0], [-0.07, 0.15 if not back else 0.10, 0])), (t[6], f(0.3, pz - 0.03, g["lean"][0] + 3, g["right_foot"], g["left_foot"])), (t[7], dict(g))]


# ------------------------------------------------------------------ into smooth poses

def smooth(name, c, base_frames, M):
    """-> poses, ways of the right and left weapon (every STEPS-th of a frame). M = tools/make_moves.py; base_frames = the older clip's (legs)."""
    from scipy.interpolate import CubicSpline, PchipInterpolator
    frames = [dict(f) for f in c["frames"]]
    n = len(frames)
    rest = {"right": np.array([0.088, 0, M.ANKLE]), "left": np.array([-0.088, 0, M.ANKLE])}
    gait = M.GAITS.get(c["like"])
    if gait:
        for f in frames:
            f["pelvis"], f["hips"], f["right_foot"], f["left_foot"] = [0, 0, 0], 0, [0, 0, 0], [0, 0, 0]
    elif c["like"]:
        m = len(base_frames)
        for i, f in enumerate(frames):
            b = base_frames[i * m // n]
            f["pelvis"], f["hips"] = list(b.get("pelvis", [0, 0, 0])), b.get("hips", 0) * 0.5
            for w in ("right", "left"):
                if w + "_foot" in b:
                    f[w + "_foot"] = list(b[w + "_foot"])
                elif c["like"] in ("combat_walk", "block_walk"):
                    f[w + "_foot"] = list(M.STANCE[w + "_foot"])
                else:
                    f[w + "_foot"] = [0, 0, 0]
    rows = []
    for f in frames:
        row = [*f["pelvis"], f["hips"], f["chest"], *f["lean"], *f["head"], *f["right_hand"], *f.get("left_hand", [-0.11, 0.16, 0.13])]
        for w in ("right", "left"):
            row += list(rest[w] + np.array(f[w + "_foot"], float))
        for w, sign in (("right", 1), ("left", -1)):
            row += list(f.get(w + "_elbow", [sign * 0.75, -0.55, -0.6]))
        row += [f["az"], f["el"], f["az_l"], f["el_l"], f.get("two", c["two"]) or 0.0]
        rows.append(row)
    rows = np.array(rows, float)
    loop = c["loop"]
    curve = CubicSpline(np.arange(n + 1), np.vstack([rows, rows[:1]]), bc_type="periodic") if loop else PchipInterpolator(np.arange(n), rows)
    poses, ways, off = [], [], 0.0
    for q in range(n * STEPS):
        t = q / STEPS
        v = curve(t if loop else min(t, n - 1))
        az, el, az_l, el_l, two = v[27:32]
        k = dict(pelvis=v[0:3] + [0, 0, -0.012], hips=v[3], chest=v[4], lean=v[5:7], head=v[7:9], hand_r=v[9:12], hand_l=v[12:15], foot_r=v[15:18], foot_l=v[18:21], elbow_r=v[21:24], elbow_l=v[24:27])
        if gait: # (the legs of a run or a walk, under these arms)
            of = gait(t / n)
            k |= {j: of[j] for j in ("foot_r", "foot_l", "pitch_r", "pitch_l", "hips")}
            k["pelvis"] = np.array(of["pelvis"], float) + [0, 0, -0.03]
        # the point stays out of the ground: the weapon tips up instead
        floor = -(M.PELVIS + k["pelvis"][2] + k["hand_r"][2]) + 0.01
        low = math.degrees(math.asin(max(min(floor / c["long"], 1), -1)))
        el = max(el, low)
        d = way(az, el)
        if c["two"] is not None:
            for share in (1.0, 0.85, 0.7, 0.55, 0.4, 0.28):  # where his arm is too short the hand slides along the shaft
                k["hand_l"] = k["hand_r"] + d * two * share
                test = M.pose(k)
                if np.linalg.norm(test[M.JOINTS.index("hand_l")] - test[0] - k["hand_l"]) < 0.02:
                    break
        if c["like"] in ("combat_walk", "block_walk") and c["like"] == "combat_walk":
            for s, sh, a in (("r", 0.0, 15), ("l", 0.5, 18)):
                y, up, roll = M.step(t / n + sh, 0.075, 0.6, 0.022, 0.04, 10, -26)
                k["foot_" + s] = v[a:a + 3] * [1, 0.3, 1] + [0, y, up]
                k["pitch_" + s] = roll
        elif not gait:
            for s, a in (("r", 15), ("l", 18)):
                k["pitch_" + s] = -min(max(v[a + 2] - M.ANKLE, 0) * 420, 40)
        ps = M.pose(k)
        for s, hand in (("r", k["hand_r"]), ("l", k["hand_l"])):
            got = ps[M.JOINTS.index("hand_" + s)] - ps[0]
            off = max(off, float(np.linalg.norm(got - hand)))
        poses.append(ps)
        ways.append([*d, *way(az_l, el_l)])
    return poses, ways, off


def all_clips():
    out = {}
    for c in CLASSES:
        if (ROOT / f"tools/moves_{c}.py").exists():
            out |= importlib.import_module("moves_" + c).CLIPS
    return out


def main():
    import make_moves as M
    from PIL import Image, ImageDraw
    old = json.loads(M.POSES.read_text())
    want = sys.argv[1:]
    clips = {k: v for k, v in all_clips().items() if k in want or any(w.endswith("*") and k.startswith(w[:-1]) for w in want)}
    S, D, V = 30.0 * 4, 12.0 * 4, 26.5 * 4
    views = [(0, 1), (1, 0)]
    wide = 130
    rows = len(clips) * len(views)
    im = Image.new("RGB", (14 * wide, 165 * rows), (30, 32, 40))
    dr = ImageDraw.Draw(im)
    for w, (name, c) in enumerate(clips.items()):
        ps, ws, off = smooth(name, c, old[c["like"]]["frames"] if c["like"] else None, M)
        print(name, len(c["frames"]), "frames", round(sum(c["times"]) / FPS, 2), "s; a hand misses its place by", round(off * 30, 1), "px")
        n = len(ps)
        for v, (fx, fy) in enumerate(views):
            for i in range(14):
                at = i * n // 14 if n >= 14 else min(i, n - 1)
                q, ww = ps[at], ws[at]
                ox, oy = wide // 2 + i * wide, 135 + 165 * (w * len(views) + v)
                see = lambda x: (ox + S * (x[0] * -fy + x[1] * fx), oy + D * (x[0] * fx + x[1] * fy) - V * x[2])
                see = lambda x: (ox + S * (x[1] * fx - x[0] * fy), oy + D * (x[0] * fx + x[1] * fy) - V * x[2])
                a = {n_: see(x) for n_, x in zip(M.JOINTS, q)}
                P = {n_: np.array(x) for n_, x in zip(M.JOINTS, q)}
                dr.line([(ox - 45, oy), (ox + 45, oy)], fill=(60, 64, 74))
                h = P["hand_r"]
                dr.line([see(h - np.array(ww[:3]) * 0.2), see(h + np.array(ww[:3]) * c["long"])], fill=(250, 230, 120), width=3)
                if c["two"] is None and c["hold"] == "pair":
                    dr.line([P and see(P["hand_l"]), see(P["hand_l"] + np.array(ww[3:]) * c["long"])], fill=(250, 180, 220), width=3)
                for s, col in (("l", (240, 150, 90)), ("r", (110, 200, 255))):
                    dr.line([a[x + "_" + s] for x in ("hip", "knee", "foot", "toe")], fill=col, width=4)
                    dr.line([a[x + "_" + s] for x in ("shoulder", "elbow", "hand")], fill=col, width=3)
                dr.line([a["pelvis"], a["neck"]], fill=(230, 230, 230), width=5)
                x, y = a["head"]
                dr.ellipse([x - 10, y - 10, x + 10, y + 10], outline=(230, 230, 230), width=2)
                if v == 0:
                    dr.text((ox - 60, oy - 132), f"{name if i == 0 else ''} {at / STEPS:.1f}", fill=(150, 150, 150))
    im.save("/tmp/wm.png")


if __name__ == "__main__":
    main()
