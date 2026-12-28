#!/usr/bin/env python3
"""Builds the peasant's per-frame skeleton: data/player/peasant_skeleton.json.

PixelLab's estimate_skeleton gave 18 joints on each of the 8 rotations of the paperdoll body (40px,
assets/art/characters/peasant/paperdoll/skeleton_estimates.json; the rotations themselves are in
paperdoll/rotations_40.png). This script:
  1. aligns each rotation onto frame 0 of every animation (the game frames are 48px, re-gridded),
  2. follows every joint through the animation's frames by patch matching (each joint looks for
     the spot whose pixels best match where it was a frame ago, and where it sits on the
     rotation, within a few pixels, preferring small moves),
  3. writes joints relative to the sprite's origin (the feet), per animation/direction/frame.
The tool-use clips (tool_chop, tool_dig) move too fast to track this way. They were generated from 3D
poses (paperdoll/tool_poses.json), so their joints are those poses projected into each direction
with a camera fitted to the rest skeleton, the hands snapped onto the nearest skin pixel of the drawn
frame. Each of their frames also gets the held tool's screen angle and whether it is behind the body
("held" in the JSON).
It also writes /tmp/skeleton_check.png, every frame with its skeleton drawn, to check by eye.

Run: python3 tools/make_skeleton.py [anim ...]
With animation names, only those are tracked again and every other animation keeps the joints already in
the JSON (patch tracking is touchy: redrawing the body, e.g. giving him hair, nudges joints that were
checked by eye). The knight's combat_idle / combat_walk were added that way.
"""
import sys
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / "assets/art/characters/peasant/paperdoll"
OUT = ROOT / "data/player/peasant_skeleton.json"
DIRS = ["south", "south_east", "east", "north_east", "north", "north_west", "west", "south_west"]
ANIMS = ["idle", "walk", "fidget_scratch", "sprint", "dash"]
## The body is tracked dressed (body + worn layers): clothes give the joints texture to follow. The
## combat clips were only drawn for the knight, so they are tracked in his armour.
TRACK_LAYERS = ["feet", "chest", "head"]
TRACK_LAYERS_KNIGHT = ["knight_legs", "knight_chest"]
FRAME = 48
ORIGIN = (24, 36)  # feet, as the Player sprite is placed (FEET_OFFSET)
LABELS = ["NOSE", "NECK", "RIGHT SHOULDER", "RIGHT ELBOW", "RIGHT ARM", "LEFT SHOULDER", "LEFT ELBOW",
          "LEFT ARM", "RIGHT HIP", "RIGHT KNEE", "RIGHT LEG", "LEFT HIP", "LEFT KNEE", "LEFT LEG",
          "RIGHT EYE", "LEFT EYE", "RIGHT EAR", "LEFT EAR"]
NAMES = ["nose", "neck", "shoulder_r", "elbow_r", "hand_r", "shoulder_l", "elbow_l", "hand_l", "hip_r",
         "knee_r", "foot_r", "hip_l", "knee_l", "foot_l", "eye_r", "eye_l", "ear_r", "ear_l"]
BONES = [(0, 1), (1, 2), (2, 3), (3, 4), (1, 5), (5, 6), (6, 7), (1, 8), (8, 9), (9, 10), (1, 11), (11, 12),
         (12, 13), (8, 11), (14, 15), (16, 14), (15, 17)]
R = 3  # patch radius
SEARCH = 3  # max pixels a joint moves between frames


def patch(img: np.ndarray, x: float, y: float) -> np.ndarray:
    xi, yi = int(round(x)), int(round(y))
    pad = np.pad(img, ((R + SEARCH + 2,) * 2, (R + SEARCH + 2,) * 2, (0, 0)))
    o = R + SEARCH + 2
    return pad[yi + o - R: yi + o + R + 1, xi + o - R: xi + o + R + 1].astype(float)


def without_hair(frame: np.ndarray) -> np.ndarray:
    """The frame with the knight's golden hair cleared: the rotations the joints were estimated on are
    the bald base, so lining them up ignores the hair."""
    out = frame.copy()
    r, b = frame[..., 0].astype(int), frame[..., 2].astype(int)
    out[(r - b > 70) & (r > 90), 3] = 0
    return out


def align(rot: np.ndarray, frame: np.ndarray) -> tuple[int, int]:
    frame = without_hair(frame)
    best = None
    for dy in range(-2, 11):
        for dx in range(-2, 11):
            canvas = np.zeros((FRAME, FRAME, 4), int)
            canvas[max(dy, 0):min(dy + 40, FRAME), max(dx, 0):min(dx + 40, FRAME)] = \
                rot[max(-dy, 0):min(40, FRAME - dy), max(-dx, 0):min(40, FRAME - dx)]
            a, b = canvas[..., 3] > 0, frame[..., 3] > 0
            score = (a & b).sum() - (a ^ b).sum()
            if best is None or score > best[0]:
                best = (score, dx, dy)
    return best[1], best[2]


def track(frames: list[np.ndarray], start: np.ndarray, ref: np.ndarray) -> list[np.ndarray]:
    """start: (18,2) joints on frame 0; ref: frame 0 (the joints' look)."""
    out = [start.copy()]
    ref_patches = [patch(ref, *p) for p in start]
    for k in range(1, len(frames)):
        prev_img, img, prev = frames[k - 1], frames[k], out[-1]
        cur = np.zeros_like(prev)
        for j, (px, py) in enumerate(prev):
            p_prev = patch(prev_img, px, py)
            best = None
            for dy in range(-SEARCH, SEARCH + 1):
                for dx in range(-SEARCH, SEARCH + 1):
                    c = patch(img, px + dx, py + dy)
                    cost = np.square(c - p_prev).mean() + 0.5 * np.square(c - ref_patches[j]).mean() \
                        + 60.0 * (dx * dx + dy * dy)
                    if best is None or cost < best[0]:
                        best = (cost, dx, dy)
            cur[j] = (px + best[1], py + best[2])
        out.append(cur)
    return out


def main() -> None:
    est = json.loads((ART / "skeleton_estimates.json").read_text())
    rots = np.array(Image.open(ART / "rotations_40.png").convert("RGBA")).astype(int)
    data = {
        "_about": "Joints of the peasant per animation/direction/frame, in pixels relative to the sprite origin "
                  "(the feet; +x right, +y down). Made by tools/make_skeleton.py from PixelLab estimate_skeleton. "
                  "z: per direction, 0 = nearest the camera, negative = behind the body.",
        "names": NAMES, "bones": BONES, "z": {}, "anims": {},
    }
    only = [a for a in sys.argv[1:] if a in ANIMS + TOOL_ANIMS + PLAIN_ANIMS + GUARD_ANIMS]
    if only:
        data = json.loads(OUT.read_text())
    check_rows = []
    for anim in ANIMS:
        if only and anim not in only:
            continue
        dressed = Image.open(ART / f"body_{anim}.png").convert("RGBA")
        layers = TRACK_LAYERS if (ART / f"chest_{anim}.png").exists() else TRACK_LAYERS_KNIGHT
        for layer in layers:
            dressed.alpha_composite(Image.open(ART / f"{layer}_{anim}.png").convert("RGBA"))
        sheet = np.array(dressed).astype(int)
        cols = sheet.shape[1] // FRAME
        data["anims"][anim] = {}
        for r, d in enumerate(DIRS):
            frames = [sheet[r * FRAME:(r + 1) * FRAME, c * FRAME:(c + 1) * FRAME] for c in range(cols)]
            frames = [f for f in frames if f[..., 3].any()]
            joints = {k["label"]: k for k in est[d]}
            rot = rots[:, r * 40:(r + 1) * 40]
            dx, dy = align(rot, frames[0])
            start = np.array([[joints[l]["x"] * 40 + dx, joints[l]["y"] * 40 + dy] for l in LABELS])
            seq = track(frames, start, frames[0])
            data["anims"][anim][d] = [[[round(float(x - ORIGIN[0]), 1), round(float(y - ORIGIN[1]), 1)]
                                       for x, y in f] for f in seq]
            data["z"][d] = [joints[l]["z_index"] for l in LABELS]
            check_rows.append((anim, d, frames, seq))
    projected = [a for a in TOOL_ANIMS + PLAIN_ANIMS + GUARD_ANIMS if not only or a in only]
    if projected:
        check_rows += add_tool_anims(data, projected)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(data, separators=(",", ":")))
    print(f"wrote {OUT.relative_to(ROOT)}")

    # Check sheet: frames at 4x with the skeleton drawn.
    s = 4
    width = max(len(r[2]) for r in check_rows) * FRAME * s
    img = Image.new("RGBA", (width, len(check_rows) * FRAME * s), (40, 46, 52, 255))
    draw = ImageDraw.Draw(img)
    for row, (_, _, frames, seq) in enumerate(check_rows):
        for c, (f, js) in enumerate(zip(frames, seq)):
            tile = Image.fromarray(f.astype(np.uint8)).resize((FRAME * s, FRAME * s), Image.NEAREST)
            ox, oy = c * FRAME * s, row * FRAME * s
            img.alpha_composite(tile, (ox, oy))
            pts = [(ox + (x + 0.5) * s, oy + (y + 0.5) * s) for x, y in js]
            for a, b in BONES:
                draw.line([pts[a], pts[b]], fill=(80, 220, 255, 255), width=1)
            for i, p in enumerate(pts):
                col = (255, 80, 80, 255) if i in (4, 7) else (255, 230, 90, 255)
                draw.ellipse([p[0] - 2, p[1] - 2, p[0] + 2, p[1] + 2], fill=col)
    img.save("/tmp/skeleton_check.png")


# ---------------------------------------------------------------- tool-use clips (projected poses)

TOOL_ANIMS = ["tool_chop", "tool_dig", "attack_strike", "sword_heavy_1", "sword_heavy_2", "crushing_slash", "shield_rampart", "weapon_draw"]
## Combat clips where the shield moves (per-frame hands) but the sword only rests raised (no "held").
PLAIN_ANIMS = ["shield_bash", "shield_swipe", "shield_slam", "block_raise", "hit_react", "block_hit_light",
               "block_hit_heavy", "combat_dodge"]
## The knight's guard clips (combat stance): projected like the tool clips from the hand positions they
## were made with (tool_poses.json), but nothing swings, so no "held" angles (the sword rests raised).
## Their first frame is the guard, not the rotation's rest pose, so patch tracking can't start them.
## Clips that start and end on block_hold's pose: their hands are block_hold's grip moved by the pose's
## offset from it (no snapping to the drawn skin), so the shield doesn't jump when a blocked hit lands.
RECOIL_ANIMS = ["block_hit_light", "block_hit_heavy"]
## Clips worked out frame by frame (60 a second): the hands go where the pose says (no snapping to the drawn skin, that
## would make them twitch), eased off and onto the guard's grip over the first and last frames.
SMOOTH_ANIMS = {"shield_rampart": 9}
GUARD_ANIMS = ["combat_idle", "combat_walk", "block_hold", "combat_walk_back", "combat_strafe_left",
               "combat_strafe_right", "block_walk"]
FACING_VEC = {"south": (0, 1), "south_east": (1, 1), "east": (1, 0), "north_east": (1, -1), "north": (0, -1),
              "north_west": (-1, -1), "west": (-1, 0), "south_west": (-1, 1)}
## Screen pixels per box unit of depth (toward the camera = down the screen). The rest skeleton can't
## pin it down (it is nearly flat), so it was set by eye on the chop/dig frames.
DEPTH_PX = 12.0
SNAP = 4  # pixels a projected hand may move to land on the drawn hand
TOOL_LEN = 0.45  # a held tool's length in box units (the 16px icons' handle-to-head, ~13px)
MIN_LOOK = 0.6  # shortest a tool is drawn (fraction of its full length)
REST_JOINTS = ["neck", "nose", "shoulder_r", "hand_r", "foot_r", "shoulder_l", "hand_l", "foot_l"]


def _basis(d: str) -> tuple[np.ndarray, np.ndarray]:
    f = np.array(FACING_VEC[d], float)
    f /= np.linalg.norm(f)
    return np.array([-f[1], f[0]]), f  # the character's right, forward (screen x/y on the ground)


def _fit_camera(data: dict, rest: dict) -> tuple[float, float, dict]:
    """Pixels per unit across (S) and up (V), and each direction's origin, from the idle skeleton."""
    rows, rhs = [], []
    ph = rest["pelvis_height"]
    for di, d in enumerate(DIRS):
        right, fwd = _basis(d)
        j = data["anims"]["idle"][d][0]
        for n in REST_JOINTS:
            r, f, u = rest[n]
            g = r * right + f * fwd
            x, y = j[NAMES.index(n)]
            a = np.zeros(2 + 2 * len(DIRS)); a[0] = g[0]; a[2 + 2 * di] = 1
            b = np.zeros(2 + 2 * len(DIRS)); b[1] = -(u + ph); b[3 + 2 * di] = 1
            rows += [a, b]
            rhs += [x, y - DEPTH_PX * g[1]]
    sol = np.linalg.lstsq(np.array(rows), np.array(rhs), rcond=None)[0]
    return sol[0], sol[1], {d: sol[2 + 2 * i: 4 + 2 * i] for i, d in enumerate(DIRS)}


def _is_skin(px: np.ndarray) -> np.ndarray:
    r, g, b, a = px[..., 0], px[..., 1], px[..., 2], px[..., 3]
    return (a > 0) & (r > 150) & (g > 110) & (r - b > 25) & (r - b < 90)


def add_tool_anims(data: dict, which: list) -> list:
    poses = json.loads((ART / "tool_poses.json").read_text())
    rest = poses["rest"]
    S, V, origin = _fit_camera(data, rest)
    ph = rest["pelvis_height"]
    data.setdefault("held", {})
    rows = []

    def proj(p, d):
        right, fwd = _basis(d)
        g = p[0] * right + p[1] * fwd
        return np.array([S * g[0], DEPTH_PX * g[1] - V * (p[2] + ph)]) + origin[d]

    def depth(p, d):  # toward the camera, in box units
        right, fwd = _basis(d)
        return (p[0] * right + p[1] * fwd)[1]

    for anim in which:
        dressed = Image.open(ART / f"body_{anim}.png").convert("RGBA")
        layers = TRACK_LAYERS if (ART / f"chest_{anim}.png").exists() else TRACK_LAYERS_KNIGHT
        for layer in layers:
            dressed.alpha_composite(Image.open(ART / f"{layer}_{anim}.png").convert("RGBA"))
        sheet = np.array(dressed).astype(int)
        data["anims"][anim] = {}
        if anim in TOOL_ANIMS:
            data["held"][anim] = {}
        for r, d in enumerate(DIRS):
            rest2d = np.array(data["anims"]["idle"][d][0])
            seq, held, frames = [], [], []
            for k, fr in enumerate(poses[anim]["frames"]):
                img = sheet[r * FRAME:(r + 1) * FRAME, k * FRAME:(k + 1) * FRAME]
                frames.append(img)
                skin = np.argwhere(_is_skin(img))  # (y, x) in the 48px frame
                pel = np.array(fr["pelvis"], float)
                shift = proj(pel, d) - proj(np.zeros(3), d)
                j = rest2d + shift
                for side in ("r", "l"):
                    word = "right" if side == "r" else "left"
                    hand = proj(pel + np.array(fr[word + "_hand"]), d)
                    lift = float(fr.get(word + "_lift", 0.0))  # px the held item is raised past the hand
                    hold = data["anims"].get("block_hold", {}).get(d)
                    guard = data["anims"].get("combat_idle", {}).get(d)
                    if anim in SMOOTH_ANIMS and guard:
                        n = len(poses[anim]["frames"])
                        start = poses[anim]["frames"][0]
                        off = np.array(guard[0][NAMES.index(f"hand_{side}")], float) - proj(np.array(start["pelvis"], float) + np.array(start[word + "_hand"]), d)
                        near = max(0.0, 1 - min(k, n - 1 - k) / SMOOTH_ANIMS[anim])
                        hand = hand + off * near * near * (3 - 2 * near) + np.array([0.0, -lift])
                    elif anim in RECOIL_ANIMS and hold:
                        base = poses["block_hold"]["frames"][0]
                        moved = hand - proj(np.array(base["pelvis"], float) + np.array(base[word + "_hand"]), d)
                        hand = np.array(hold[0][NAMES.index(f"hand_{side}")], float) + moved
                    elif lift:  # held high overhead (the arm can only reach the top of the head)
                        hand = hand + np.array([0.0, -lift])
                    elif skin.size:
                        px = skin[:, ::-1] - np.array(ORIGIN)
                        dist = np.linalg.norm(px - hand, axis=1)
                        if dist.min() <= SNAP:
                            hand = px[dist.argmin()].astype(float)
                    j[NAMES.index(f"hand_{side}")] = hand
                    j[NAMES.index(f"elbow_{side}")] = (j[NAMES.index(f"shoulder_{side}")] + hand) / 2
                    foot = fr.get(word + "_foot")
                    if foot:  # a move from rest: its screen offset, added to the rest foot
                        j[NAMES.index(f"foot_{side}")] = rest2d[NAMES.index(f"foot_{side}")] + \
                            proj(np.array(foot, float), d) - proj(np.zeros(3), d)
                seq.append(j)
                if "tool" not in fr:
                    continue
                # The tool: [screen angle in degrees (0 = pointing right, clockwise), 1 when it is further
                # from the camera than the chest (drawn behind the body), how long it looks (1 = full
                # length; shorter when it points toward or away from the camera)]. Its head is kept above
                # the ground: a tool that would go through it tips forward instead.
                t = np.array(fr["tool"], float)
                t /= np.linalg.norm(t)
                hand3 = pel + np.array(fr["right_hand"])
                floor = -ph - hand3[2]  # the ground, from the hand (negative)
                if TOOL_LEN * t[2] < floor:
                    flat = np.hypot(t[0], t[1]) or 1.0
                    t[2] = floor / TOOL_LEN
                    t[:2] *= np.sqrt(max(1.0 - t[2] ** 2, 0.0)) / flat
                v = proj(hand3 + TOOL_LEN * t, d) - proj(hand3, d)
                behind = depth(hand3 + 0.5 * TOOL_LEN * t, d) < depth(pel + np.array([0, 0, 0.15]), d) - 0.03
                look = float(np.clip(np.linalg.norm(v) / (TOOL_LEN * (S + V) / 2), MIN_LOOK, 1.0))
                held.append([round(float(np.degrees(np.arctan2(v[1], v[0]))), 1), int(behind), round(look, 2)])
            if anim in GUARD_ANIMS:
                # On guard the sword and shield are held still: one grip per direction (the median of the
                # snapped hands), so the frame-to-frame snapping doesn't make them twitch.
                for side in ("r", "l"):
                    h, e, sh = NAMES.index(f"hand_{side}"), NAMES.index(f"elbow_{side}"), NAMES.index(f"shoulder_{side}")
                    grip = np.round(np.median(np.array([f[h] for f in seq]), axis=0))
                    for f in seq:
                        f[h] = grip
                        f[e] = (f[sh] + grip) / 2
            data["anims"][anim][d] = [[[round(float(x), 1), round(float(y), 1)] for x, y in f] for f in seq]
            if anim in TOOL_ANIMS:
                data["held"][anim][d] = held
            rows.append((anim, d, frames, [f + np.array(ORIGIN) for f in seq]))
    return rows


if __name__ == "__main__":
    main()
