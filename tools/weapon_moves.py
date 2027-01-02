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


# ------------------------------------------------------------------ into smooth poses

def smooth(name, c, base_frames, M):
    """-> poses, ways of the right and left weapon (every STEPS-th of a frame). M = tools/make_moves.py; base_frames = the older clip's (legs)."""
    from scipy.interpolate import CubicSpline, PchipInterpolator
    frames = [dict(f) for f in c["frames"]]
    n = len(frames)
    rest = {"right": np.array([0.088, 0, M.ANKLE]), "left": np.array([-0.088, 0, M.ANKLE])}
    if c["like"]:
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
        # the point stays out of the ground: the weapon tips up instead
        floor = -(M.PELVIS + k["pelvis"][2] + k["hand_r"][2]) + 0.01
        low = math.degrees(math.asin(max(min(floor / c["long"], 1), -1)))
        el = max(el, low)
        d = way(az, el)
        if c["two"] is not None:
            k["hand_l"] = k["hand_r"] + d * two
        if c["like"] in ("combat_walk", "block_walk") and c["like"] == "combat_walk":
            for s, sh, a in (("r", 0.0, 15), ("l", 0.5, 18)):
                y, up, roll = M.step(t / n + sh, 0.075, 0.6, 0.022, 0.04, 10, -26)
                k["foot_" + s] = v[a:a + 3] * [1, 0.3, 1] + [0, y, up]
                k["pitch_" + s] = roll
        else:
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
