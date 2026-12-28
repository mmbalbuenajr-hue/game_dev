#!/usr/bin/env python3
"""The knight's Rising Rampart (docs/combat.md): 54 frames at 60 a second in 8 directions, made with a small rig out
of parts he already has.

The key poses follow an OpenArt sheet (paperdoll/source/knight/oa_rising_rampart.png, made from the Crushing Slash
sheet as its reference; a guide only: drawn four times finer than he is). KEYS holds those poses in the box the other
clips were posed in (right, forward, up; make_skeleton projects them); every frame between is worked out anew: the
pelvis sinks and drives up, his legs are the nearest drawn ones with rows taken out of (or put into) the shins and
thighs, the leading foot lifts, the torso leans under his chin, the head follows, and the shield arm is painted from
the shoulder to the shield. All layers alike, so worn gear comes off as always.

Run: python3 tools/make_rising_rampart.py; then python3 tools/make_skeleton.py shield_rampart, an import and
tools/rising_rampart_builder.gd.
"""
import json

import numpy as np
from PIL import Image

import make_crushing_slash as C
import make_skeleton as K

CLIP = "shield_rampart"
F = 48
CUT, SLAM, BASH, SWIPE = "sword_heavy_1", "shield_slam", "shield_bash", "shield_swipe"
COUNT = 54
GUARD = {"pel": [0, 0, -.04], "lean": .024, "side": 0.0, "nod": 0, "rh": [.185, .09, .105], "lh": [-.11, .16, .165], "lift": 0,
         "tool": [.35, .3, .9], "foot": 0.0, "arm": 0}

## frame: what changes there (the rest carries on from the key before), and how he gets there: "in" speeds up,
## "out" slows down, "io" both, "lin" even.
KEYS = [
    (0, {}, "lin"),
    # anticipation: the shield drops beside the waist, he sinks onto the rear leg, shoulders turning
    (7, {"pel": [0, -.03, -.09], "lean": .05, "side": -.012, "lh": [-.2, .07, .03], "rh": [.19, .05, .08], "tool": [.36, .15, .92]}, "io"),
    (14, {"pel": [0, -.062, -.185], "lean": .115, "side": -.03, "nod": 1, "lh": [-.235, -.03, -.02], "rh": [.2, .02, .07], "tool": [.4, -.1, .91]}, "out"),
    # held, still sinking a hair
    (19, {"pel": [0, -.07, -.2], "lean": .125, "side": -.036, "lh": [-.24, -.045, -.03], "tool": [.42, -.16, .9]}, "io"),
    # the rear foot drives: the shield comes up past the knee
    (22, {"pel": [0, -.01, -.12], "lean": .1, "side": -.01, "nod": 0, "lh": [-.2, .17, .05], "rh": [.22, -.02, .06], "tool": [.55, -.2, .75], "arm": 1}, "in"),
    (24, {"pel": [0, .035, -.045], "lean": .06, "side": .0, "lh": [-.16, .27, .2], "lift": 1, "rh": [.25, -.06, .05], "tool": [.72, -.25, .35], "foot": .8}, "lin"),
    (26, {"pel": [0, .065, .03], "lean": .02, "side": .012, "nod": -1, "lh": [-.13, .27, .37], "lift": 4, "rh": [.27, -.09, .05], "tool": [.8, -.3, -.15], "foot": 2.2}, "lin"),
    # IMPACT: stretched from the rear toes to the shield
    (28, {"pel": [0, .078, .062], "lean": -.012, "side": .02, "lh": [-.125, .29, .43], "lift": 9.5, "rh": [.28, -.1, .045], "tool": [.8, -.3, -.35], "foot": 3.0}, "out"),
    (33, {"pel": [0, .08, .05], "lean": -.016, "side": .02, "lh": [-.128, .27, .425], "lift": 10, "foot": 2.4}, "io"),
    # the foot comes down, the shield after it
    (37, {"pel": [0, .06, -.035], "lean": .03, "side": .01, "nod": 0, "lh": [-.13, .22, .36], "lift": 4, "rh": [.27, -.05, .05], "tool": [.8, -.1, -.1], "foot": 0.0}, "in"),
    (41, {"pel": [0, .045, -.075], "lean": .05, "side": .0, "lh": [-.125, .22, .26], "lift": 1, "rh": [.24, .02, .07], "tool": [.68, .15, .5]}, "out"),
    (47, {"pel": [0, .015, -.05], "lean": .034, "lh": [-.115, .18, .19], "lift": 0, "rh": [.2, .075, .095], "tool": [.45, .28, .82], "arm": 0}, "io"),
    (53, dict(GUARD), "out"),
]
EASE = {"lin": lambda t: t, "in": lambda t: t * t, "out": lambda t: 1 - (1 - t) ** 2, "io": lambda t: t * t * (3 - 2 * t)}
## whose torso he wears from which frame on: turned and hunched for the coil, the left arm up for the strike
TORSO = [(0, (CUT, 0)), (4, (BASH, 1)), (8, (BASH, 2)), (12, (BASH, 3)), (22, (SLAM, 4)), (24, (SLAM, 1)), (26, (SLAM, 2)), (28, (SLAM, 3)),
         (35, (SLAM, 2)), (38, (SLAM, 1)), (41, (BASH, 9)), (45, (BASH, 10)), (49, (CUT, 12)), (52, (CUT, 13))]
LEGS = [(CUT, 0), (SLAM, 9), (SLAM, 8), (SLAM, 7)]


def pose(f):
    """Every value at frame f."""
    now = dict(GUARD)
    for (f0, _, _), (f1, change, ease) in zip(KEYS, KEYS[1:]):
        target = dict(now)
        target.update(change)
        if f >= f1:
            now = target
            continue
        t = EASE[ease]((f - f0) / (f1 - f0))
        out = {}
        for k in GUARD:
            a, b = np.array(now[k], float), np.array(target[k], float)
            out[k] = a + (b - a) * t
        out["arm"] = max(now["arm"], target["arm"])
        return out
    return {k: np.array(v, float) for k, v in now.items()}


def bent(img, n, top, bottom):
    """The legs with n rows taken out (he sinks) or put in (he stretches) between top and bottom, the feet left alone."""
    if n == 0 or bottom - top < 3:
        return img
    rows = list(range(F))
    if n > 0:
        n = min(n, bottom - top - 2)
        for q in np.linspace(top + 1, bottom - 1, n + 2)[1:-1].round().astype(int)[::-1]:
            rows.remove(q) if q in rows else rows.remove(rows[rows.index(top) + 1])
        rows = [-1] * (F - len(rows)) + rows
    else:
        for q in np.linspace(top + 2, bottom - 1, -n + 2)[1:-1].round().astype(int)[::-1]:
            rows.insert(rows.index(q), q)
        rows = rows[-F:]
    out = np.zeros_like(img)
    for y, r in enumerate(rows):
        if r >= 0:
            out[y] = img[r]
    return out


def step(img, foot, other, up, forward):
    """The leading foot off the ground: the lower leg moved up by `up` px."""
    if up <= 0:
        return img
    out = img.copy()
    ys, xs = np.nonzero(img[..., 3])
    mine = (np.hypot(xs - foot[0], (ys - foot[1]) * .7) < np.hypot(xs - other[0], (ys - other[1]) * .7)) & (ys >= foot[1] - 4) & (np.abs(xs - foot[0]) < 6)
    ys, xs = ys[mine], xs[mine]
    bits = img[ys, xs].copy()
    out[ys, xs] = 0
    fx = int(round(np.sign(forward[0]) * (up > 1)))
    for (y, x, c) in sorted(zip(ys, xs, map(tuple, bits)), key=lambda q: q[0]):
        if 0 <= y - up < F and 0 <= x + fx < F:
            out[y - up, x + fx] = c
    # the thigh over it stays joined
    return out


def shield_arm(cam, d, p, steel):
    """The shield arm, shoulder to hand (as C.arm draws the other one)."""
    pic = np.zeros((F, F, 4), np.uint8)
    sh3 = np.array([-.12 + p["side"], p["lean"] * .8, .2]) + p["pel"]
    ha3 = p["lh"] + p["pel"]
    sh, ha = cam.at(sh3, d), cam.at(ha3, d) - np.array([0, float(p["lift"])])
    el = (sh + ha) / 2 + (cam.at(np.array([-.05, .02, -.05]), d) - cam.at(np.zeros(3), d))
    ha = sh + (ha - sh) * max(0.0, 1 - 2.5 / max(np.hypot(*(ha - sh)), 1)) # the fist is behind the shield
    line, dark, mid, light = (C.OUTLINE, C.DARK, C.MID, C.LIGHT) if steel else (C.SKIN_LINE, C.SKIN_DARK, C.SKIN, C.SKIN)
    path = []
    for a, b in ((sh, el), (el, ha)):
        n = int(max(abs(b - a).max() * 2, 1))
        path += [a + (b - a) * i / n for i in range(n + 1)]
    body = {}
    for i, q in enumerate(path):
        x, y = int(round(q[0])), int(round(q[1]))
        for dx in (-1, 0):
            for dy in (-1, 0):
                body.setdefault((x + dx, y + dy), i / len(path))
    for (x, y) in body:
        for ox, oy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if 0 <= x + ox < F and 0 <= y + oy < F and (x + ox, y + oy) not in body:
                pic[y + oy, x + ox] = (*line, 255)
    for (x, y), t in body.items():
        if 0 <= x < F and 0 <= y < F:
            up = (x, y - 1) not in body
            pic[y, x] = (*(light if up and (t < .35 or .5 < t < .85) else dark if (x, y + 1) not in body and t > .85 else mid), 255)
    return pic, cam.near(ha3 * [1, 1, 0], d) > cam.near(p["pel"] * [1, 1, 0], d) - .04


def build():
    cam = C.Camera()
    rest = cam.poses["rest"]
    out = {n: np.zeros((8 * F, COUNT * F, 4), np.uint8) for n in C.LAYERS}
    g = pose(0)
    for row, d in enumerate(K.DIRS):
        fwd = cam.at(np.array([0, 1, 0]), d) - cam.at(np.zeros(3), d)
        neck0 = cam.at(g["pel"] + [0, g["lean"], .233], d)
        hip0 = cam.at(g["pel"], d)
        home = C.chin((CUT, 0), row)
        for f in range(COUNT):
            p = pose(f)
            hip = cam.at(p["pel"], d)
            tall = .233 - abs(float(p["lean"]) - .024) * .22
            neck = cam.at(p["pel"] + [float(p["side"]), float(p["lean"]), tall], d) + [0, float(p["nod"])]
            trunk = np.round(neck - neck0).astype(int)
            # the head comes a frame and a half after the body, never more than a pixel off it (follow-through)
            late = pose(max(f - 1.5, 0))
            after = cam.at(late["pel"] + [float(late["side"]), float(late["lean"]), .233 - abs(float(late["lean"]) - .024) * .22], d) + [0, float(late["nod"])]
            head = np.clip(np.round(after - neck0).astype(int), trunk - 1, trunk + 1)
            sunk = hip[1] - hip0[1]
            # legs: the nearest drawn ones, the rest by rows
            drawn = LEGS[:1] + LEGS[2:3] if d == "north" else LEGS # (two of the slam's are misdrawn from behind)
            low = min(drawn, key=lambda s: abs(sunk - (cam.at(cam.pelvis(s), d)[1] - hip0[1])) + (0 if s[0] == CUT else .6))
            left = int(round(sunk - (cam.at(cam.pelvis(low), d)[1] - hip0[1])))
            legs = C.cell("knight_legs", low, row)
            on = np.nonzero(legs[..., 3].any(1))[0]
            top, bottom = on.min(), on.max() - 2
            pf = cam.poses[low[0]]["frames"][low[1]]
            feet = {s: cam.at(np.array(rest["foot_" + s]) + np.array(pf[w + "_foot"], float), d) for s, w in (("l", "left"), ("r", "right"))}
            up = int(round(float(p["foot"])))
            shift = np.round((hip - hip0)[0] * .5).astype(int)
            legs_of = lambda img: C.moved(step(bent(img, left, top, bottom), feet["l"], feet["r"], up, fwd), shift, 0)
            # torso: under his chin, and out of his legs
            who = [s for at, s in TORSO if at <= f][-1]
            c = C.chin(who, row)
            tx = trunk[0] + round(((home[1] - c[1]) + (home[2] - c[2])) / 2)
            ty = trunk[1] + home[0] - c[0]
            chest_src = C.cell("knight_chest", who, row)
            rows_on = np.nonzero(chest_src[..., 3].any(1))[0]
            belt = top + max(left, 0) + min(left, 0) + (4 if left > 1 else 5)
            ty = min(ty, belt - rows_on.max() + 1)
            box = np.s_[row * F:(row + 1) * F, f * F:(f + 1) * F]
            chest = C.moved(chest_src, tx, ty)
            if p["arm"]:
                a, front = shield_arm(cam, d, p, True)
                chest = C.over(chest, a) if front else C.over(a, chest)
            out["knight_chest"][box] = chest
            out["knight_legs"][box] = legs_of(legs)
            out["knight_helm"][box] = C.moved(C.cell("knight_helm", (CUT, 0), row), *head)
            for name in ("body", "helmless"):
                lower = C.cell(name, low, row)
                lower[:top] = 0
                lower = legs_of(lower)
                upper = C.cell(name, who, row)
                upper[C.head_part(name, who, row)[..., 3] > 0] = 0
                upper[:max(c[0] - 6, 0)] = 0
                upper = C.moved(upper, tx, ty)
                upper[int(round(hip[1])) - 1:] = 0
                # the drawn torso's own hands, where his are not now, go
                stray = (chest[..., 3] == 0) & (upper[..., 3] > 0)
                for hand in (cam.at(p["rh"] + p["pel"], d), cam.at(p["lh"] + p["pel"], d) - [0, float(p["lift"])]):
                    yy, xx = np.mgrid[:F, :F]
                    stray &= np.hypot(xx - hand[0], yy - hand[1]) > 4
                stray[:int(round(neck[1])) + 2] = False
                upper[stray] = 0
                greaves = out["knight_legs"][box]
                near = np.zeros((F, F), bool) # the greaves and the line round them; nothing else of the drawn pose
                for ox in (-1, 0, 1):
                    for oy in (-1, 0, 1):
                        near |= np.roll(greaves[..., 3] > 0, (oy, ox), (0, 1))
                bare_skin = (lower[..., 0] > 120) & (greaves[..., 3] == 0)
                lower[~near | bare_skin] = 0
                pic = C.over(lower, upper)
                if p["arm"]:
                    bare, _ = shield_arm(cam, d, p, False)
                    pic = C.over(pic, bare) if front else C.over(bare, pic)
                out[name][box] = C.over(pic, C.moved(C.head_part(name, (CUT, 0), row), *head))
    return out


def poses():
    path = K.ART / "tool_poses.json"
    text = path.read_text()
    rows = []
    for f in range(COUNT):
        p = pose(f)
        r = lambda v: [round(float(x), 4) for x in v]
        rows.append("      " + json.dumps({"pelvis": r(p["pel"]), "right_hand": r(p["rh"]), "left_hand": r(p["lh"]), "left_lift": round(float(p["lift"]), 2), "tool": r(p["tool"])}))
    block = '  "%s": {\n    "group": "none: made by tools/make_rising_rampart.py",\n    "action_description": "from a deep crouch, the shield driven up and forward with the whole body",\n    "note": "Rising Rampart (HHH), 60 frames a second. Hits on 27-29.",\n    "frames": [\n%s\n    ]\n  }' % (CLIP, ",\n".join(rows))
    if '  "%s": {' % CLIP in text:
        i = text.index('  "%s": {' % CLIP)
        j = text.index("\n    ]\n  }", i) + len("\n    ]\n  }")
        text = text[:i] + block + text[j:]
    else:
        text = text[:text.rstrip().rindex("}")].rstrip() + ",\n" + block + "\n}\n"
    json.loads(text)
    path.write_text(text)


if __name__ == "__main__":
    poses()
    sheets = build()
    for name, pic in sheets.items():
        Image.fromarray(pic).save(K.ART / f"{name}_{CLIP}.png")
    whole = sheets["body"].copy()
    for n in ("knight_legs", "knight_chest", "knight_helm"):
        C.over(whole, sheets[n])
    for row, d in enumerate(K.DIRS):
        print(d, len({whole[row * F:(row + 1) * F, f * F:(f + 1) * F].tobytes() for f in range(COUNT)}), "different pictures of him, sword and shield aside")
