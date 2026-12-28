#!/usr/bin/env python3
"""The knight's Crushing Slash (docs/combat.md), 15 frames in 8 directions, put together from frames he already has.

The poses follow an OpenArt key-pose sheet (paperdoll/source/knight/oa_crushing_slash.png, one picture, facing the
camera); its figure is drawn four times finer than ours, so nothing of it is used as a sprite. Every frame takes
its legs, its torso and its head from the clips named in FRAMES (heavy cut, heavy sweep, shield bash), lined up by
the 3D poses those were made from, and gets the sword arm painted where none of them holds it. The same is done to
each layer (body, helmless, greaves, breastplate, helm), so worn gear comes off as always. The sword and shield are
the game's own; their hands and angles come from the clip's poses, written to tool_poses.json from here.

Run: python3 tools/make_crushing_slash.py [--preview out.png]; then python3 tools/make_skeleton.py crushing_slash
and tools/crushing_slash_builder.gd (the SpriteFrames, the skeleton, the attack).
"""
import json
import random
import sys

import numpy as np
from PIL import Image

import make_skeleton as K

CLIP = "crushing_slash"
F = 48
LAYERS = ["body", "helmless", "knight_legs", "knight_chest", "knight_helm"]
CUT, SWEEP, BASH = "sword_heavy_1", "sword_heavy_2", "shield_bash"

## legs from, torso from, head from: (clip, frame); the pose: pelvis, hands, sword; arm painted?
FRAMES = [
    # 0 guard, as the shield swipe ends
    ((CUT, 0), (CUT, 0), (CUT, 0), [0, 0, -.04], [.185, .09, .105], [-.11, .16, .165], [.35, .3, .9], False),
    # 1 the shield comes in to the chest, the weight goes back
    ((CUT, 1), (BASH, 2), (CUT, 1), [0, -.015, -.045], [.17, .07, .13], [-.06, .1, .17], [.3, .1, .95], False),
    # 2-3 the sword arm crosses, hips and shoulders turn after it
    ((CUT, 2), (SWEEP, 10), (CUT, 2), [0, -.02, -.045], [.05, .14, .2], [-.09, .1, .17], [.3, .1, .95], False),
    ((CUT, 3), (SWEEP, 9), (CUT, 3), [0, -.026, -.04], [-.07, .13, .27], [-.12, .12, .16], [-.5, -.2, .85], True),
    # 4-5 coiled, the sword over the far shoulder; held
    ((CUT, 4), (SWEEP, 8), (CUT, 3), [0, -.03, -.035], [-.13, .08, .32], [-.13, .12, .15], [-.55, -.6, .55], True),
    ((CUT, 4), (SWEEP, 8), (CUT, 4), [0, -.036, -.045], [-.14, .06, .33], [-.13, .12, .15], [-.5, -.72, .45], True),
    # 6 the front foot steps, the blade starts down
    ((CUT, 5), (SWEEP, 6), (CUT, 6), [0, .02, -.05], [-.02, .21, .3], [-.15, .08, .15], [-.72, .35, .6], True),
    # 7 IMPACT: a deep lunge, everything behind the blade
    ((CUT, 7), (SWEEP, 5), (CUT, 7), [0, .05, -.078], [.2, .24, .1], [-.2, .02, .09], [.6, .68, -.34], True),
    # 8-9 carried on past his hip, low, held
    ((CUT, 8), (SWEEP, 3), (CUT, 8), [0, .054, -.082], [.29, .09, .03], [-.22, -.01, .08], [.74, .5, -.44], True),
    ((CUT, 8), (SWEEP, 3), (CUT, 8), [0, .054, -.086], [.3, .05, .02], [-.22, -.02, .08], [.78, .4, -.46], True),
    # 10-14 he gathers himself back to the guard
    ((CUT, 9), (SWEEP, 2), (CUT, 9), [0, .04, -.07], [.28, .06, .06], [-.19, .03, .11], [.78, .3, -.15], False),
    ((CUT, 10), (SWEEP, 1), (CUT, 10), [0, .028, -.058], [.24, .07, .09], [-.15, .1, .155], [.62, .4, .45], False),
    ((CUT, 11), (CUT, 11), (CUT, 11), [0, .015, -.05], [.2, .1, .1], [-.13, .135, .155], [.4, .4, .8], False),
    ((CUT, 12), (CUT, 12), (CUT, 12), [0, .005, -.043], [.18, .098, .102], [-.115, .155, .163], [.36, .32, .88], False),
    ((CUT, 13), (CUT, 13), (CUT, 13), [0, 0, -.04], [.185, .09, .105], [-.11, .16, .165], [.35, .3, .9], False),
]
OUTLINE, DARK, MID, LIGHT = (32, 41, 74), (72, 84, 112), (134, 146, 164), (206, 210, 216)
SKIN, SKIN_DARK, SKIN_LINE = (226, 178, 152), (186, 128, 108), (88, 50, 48)


class Camera:
    """The clips' own projection (make_skeleton)."""
    def __init__(self):
        self.poses = json.loads((K.ART / "tool_poses.json").read_text())
        data = json.loads(K.OUT.read_text())
        self.S, self.V, self.origin = K._fit_camera(data, self.poses["rest"])
        self.ph = self.poses["rest"]["pelvis_height"]

    def at(self, p, d):
        """A point of the box, in the frame's pixels."""
        right, fwd = K._basis(d)
        g = p[0] * right + p[1] * fwd
        return np.array([self.S * g[0], K.DEPTH_PX * g[1] - self.V * (p[2] + self.ph)]) + self.origin[d] + np.array(K.ORIGIN)

    def near(self, p, d):
        right, fwd = K._basis(d)
        return (p[0] * right + p[1] * fwd)[1]

    def pelvis(self, src):
        return np.array(self.poses[src[0]]["frames"][src[1]]["pelvis"], float)


sheets = {}


def cell(layer, src, row):
    key = (layer, src[0])
    if key not in sheets:
        sheets[key] = np.array(Image.open(K.ART / f"{layer}_{src[0]}.png").convert("RGBA"))
    return sheets[key][row * F:(row + 1) * F, src[1] * F:(src[1] + 1) * F].copy()


def moved(img, dx, dy):
    out = np.zeros_like(img)
    dx, dy = int(dx), int(dy)
    out[max(dy, 0):F + min(dy, 0), max(dx, 0):F + min(dx, 0)] = img[max(-dy, 0):F - max(dy, 0), max(-dx, 0):F - max(dx, 0)]
    return out


def over(a, b):
    m = b[..., 3] > 0
    a[m] = b[m]
    return a


def chin(src, row):
    """The row his face ends at, and the helm's box."""
    ys, xs = np.nonzero(cell("knight_helm", src, row)[..., 3])
    return ys.max() + 5, xs.min(), xs.max(), ys.min()


def head_part(layer, src, row):
    """His head alone out of a body picture: what no armour covers above the chin."""
    img = cell(layer, src, row)
    y, x0, x1, _ = chin(src, row)
    worn = (cell("knight_chest", src, row)[..., 3] > 0) | (cell("knight_legs", src, row)[..., 3] > 0)
    keep = np.zeros((F, F), bool)
    keep[:y + 1, max(x0 + 2, 0):x1 - 1] = True
    keep[:y - 4, :] = True
    img[~keep | worn] = 0
    return img


def arm(cam, d, pelvis, hand, torso, steel):
    """The sword arm from the shoulder to the hand: a picture, and whether it lies in front of his chest."""
    pic = np.zeros((F, F, 4), np.uint8)
    pel = np.array(pelvis, float)
    sh = cam.at(np.array([.125, .0, .2]) + pel, d) + torso
    ha = cam.at(np.array(hand) + pel, d)
    reach = np.array(hand) - np.array([.125, 0, .2])
    el = cam.at(np.array([.125, 0, .2]) + reach * .5 + np.array([.045, .02, -.055]) + pel, d) + torso * .5
    line, dark, mid, light = (OUTLINE, DARK, MID, LIGHT) if steel else (SKIN_LINE, SKIN_DARK, SKIN, SKIN)
    path = []
    for a, b in ((sh, el), (el, ha)):
        n = int(max(abs(b - a).max() * 2, 1))
        path += [a + (b - a) * i / n for i in range(n + 1)]
    body = {}
    for i, p in enumerate(path):
        x, y = int(round(p[0])), int(round(p[1]))
        for dx in (0, 1):
            for dy in (0, 1):
                body.setdefault((x + dx - 1, y + dy - 1), i / len(path))
    hx, hy = int(round(ha[0])), int(round(ha[1]))
    for (x, y) in body:
        for ox, oy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if 0 <= x + ox < F and 0 <= y + oy < F and (x + ox, y + oy) not in body:
                pic[y + oy, x + ox] = (*line, 255)
    for (x, y), t in body.items():
        if 0 <= x < F and 0 <= y < F:
            up = (x, y - 1) not in body
            c = light if up and (t < .35 or .5 < t < .85) else dark if (x, y + 1) not in body and t > .85 else mid
            pic[y, x] = (*c, 255)
    front = cam.near(np.array(hand) * [1, 1, 0] + pel, d) > -0.02
    return pic, front, (hx, hy)


def fist(hx, hy):
    pic = np.zeros((F, F, 4), np.uint8)
    for x, y, c in ((-1, -1, SKIN), (0, -1, SKIN), (-1, 0, SKIN), (0, 0, SKIN_DARK)):
        if 0 <= hy + y < F and 0 <= hx + x < F:
            pic[hy + y, hx + x] = (*c, 255)
    return pic


def build():
    cam = Camera()
    out = {n: np.zeros((8 * F, len(FRAMES) * F, 4), np.uint8) for n in LAYERS}
    for row, d in enumerate(K.DIRS):
        for col, (low, up, head, pel, rh, _lh, _tool, paint) in enumerate(FRAMES):
            here = cam.at(np.array(pel, float), d)
            by = {k: np.round(here - cam.at(cam.pelvis(s), d)).astype(int) for k, s in (("low", low), ("up", up), ("head", head))}
            if low == head: # legs and head of one drawing keep its own lean
                by["head"] = by["low"]
            if up != low: # his neck stays under his chin
                by["up"][1] = by["head"][1] + chin(head, row)[0] - chin(up, row)[0]
                bottom = [np.nonzero(cell("knight_chest", q, row)[..., 3].any(1))[0].max() for q in (low, up)]
                by["up"][1] = min(by["up"][1], by["low"][1] + bottom[0] - bottom[1] + 1) # and out of his legs
                by["up"][0] = round((by["up"][0] + by["head"][0] + chin(head, row)[1] - chin(up, row)[1]) / 2)
            box = np.s_[row * F:(row + 1) * F, col * F:(col + 1) * F]
            torso = by["up"].astype(float)
            a, front, at = arm(cam, d, pel, rh, np.zeros(2), True)
            hip = int(round(here[1])) - 1
            # breastplate
            chest = moved(cell("knight_chest", up, row), *by["up"])
            if paint:
                chest = over(chest, a) if front else over(a, chest)
                chest[max(at[1] - 1, 0):at[1] + 1, max(at[0] - 1, 0):at[0] + 1] = 0 if front else chest[max(at[1] - 1, 0):at[1] + 1, max(at[0] - 1, 0):at[0] + 1]
            out["knight_chest"][box] = chest
            out["knight_legs"][box] = moved(cell("knight_legs", low, row), *by["low"])
            out["knight_helm"][box] = moved(cell("knight_helm", head, row), *by["head"])
            for name in ("body", "helmless"):
                y_up = chin(up, row)[0]
                lower = moved(cell(name, low, row), *by["low"])
                lower[:hip] = 0
                upper = cell(name, up, row)
                upper[head_part(name, up, row)[..., 3] > 0] = 0
                upper[:max(y_up - 6, 0)] = 0
                upper = moved(upper, *by["up"])
                upper[hip:] = 0
                pic = over(lower, upper)
                if paint:
                    bare, _, _ = arm(cam, d, pel, rh, np.zeros(2), False)
                    pic = over(pic, bare) if front else over(bare, pic)
                    pic = over(pic, fist(*at)) if front else over(fist(*at), pic)
                out[name][box] = over(pic, moved(head_part(name, head, row), *by["head"]))
    return out


def poses():
    """The clip's poses, for make_skeleton (the hands, the sword's angle)."""
    path = K.ART / "tool_poses.json"
    text = path.read_text()
    data = json.loads(text)
    entry = {"group": "none: put together by tools/make_crushing_slash.py",
             "action_description": "backhand crushing cut: from over the left shoulder down across to the right hip",
             "note": "Crushing Slash (HHL). Hit index 7.",
             "frames": [{"pelvis": p, "right_hand": r, "left_hand": l, "tool": t} for _a, _b, _c, p, r, l, t, _d in FRAMES]}
    rows = ",\n".join("      " + json.dumps(f) for f in entry["frames"])
    block = '  "%s": {\n    "group": %s,\n    "action_description": %s,\n    "note": %s,\n    "frames": [\n%s\n    ]\n  }' % (
        CLIP, json.dumps(entry["group"]), json.dumps(entry["action_description"]), json.dumps(entry["note"]), rows)
    if CLIP in data:
        i = text.index('  "%s": {' % CLIP)
        j = text.index("\n    ]\n  }", i) + len("\n    ]\n  }")
        text = text[:i] + block + text[j:]
    else:
        end = text.rstrip().rindex("}")
        text = text[:end].rstrip() + ",\n" + block + "\n}\n"
    json.loads(text)
    path.write_text(text)


if __name__ == "__main__":
    poses()
    for name, pic in build().items():
        Image.fromarray(pic).save(K.ART / f"{name}_{CLIP}.png")
    print("crushing_slash: %d frames x 8" % len(FRAMES))
