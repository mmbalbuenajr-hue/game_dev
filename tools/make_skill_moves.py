#!/usr/bin/env python3
"""The movements of Sword & Shield's skills 5 to 10 (docs/combat.md), written as poses for the shared skeleton: puts them into
assets/art/characters/peasant/paperdoll/tool_poses.json and how long every frame lasts into data/player/skill_clips.json.
Then: tools/make_skeleton.py <clips>, tools/make_moves.py, tools/skills_builder.gd.
Units as in make_moves.py: [right, forward, up] of his box; hands from the pelvis; hips / chest + turn his right side forward; `tool` = where the sword points.
  python3 tools/make_skill_moves.py
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
POSES = ROOT / "assets/art/characters/peasant/paperdoll/tool_poses.json"
OUT = ROOT / "data/player/skill_clips.json"
FPS = 14.0

GUARD = dict(pelvis=[0, 0, -0.04], hips=-15, chest=-10, lean=[6, 0], head=[-8, 0], right_foot=[0.07, -0.07, 0], left_foot=[-0.06, 0.09, 0],
             right_hand=[0.185, 0.09, 0.105], left_hand=[-0.11, 0.16, 0.165], tool=[0.35, 0.3, 0.9], right_elbow=[0.5, -0.4, -0.7], left_elbow=[-0.6, -0.3, -0.8])


def g(t, **more):
    """One frame: how long (in 1/14 s), and what differs from the guard."""
    return t, GUARD | more


def stride(t, right, left, up_r, up_l, bob, **more):
    base = dict(pelvis=[0, 0.02, -0.06 + bob], hips=-20, chest=-34, lean=[27, 0], head=[-20, 8], left_hand=[-0.015, 0.265, 0.20], right_hand=[0.205, -0.10, 0.075],
                tool=[0.22, -0.95, 0.05], right_elbow=[0.7, -0.8, -0.2], left_elbow=[-0.7, 0.1, -0.6], right_foot=[0.05, right, up_r], left_foot=[-0.05, left, up_l])
    return t, GUARD | base | more


CLIPS = {
    # down behind the shield, a foot set hard, five strides that get longer, the ram, a slide that throws dirt, and up again
    "shield_charge": ("he sinks behind the shield, the sword drawn back low, sets the rear foot, bursts forward behind the shield in long strides, rams, slides to a stop with the feet braced and comes back on guard", [
        g(0.35),
        g(0.7, pelvis=[0, -0.02, -0.062], hips=-20, chest=-24, lean=[14, 0], head=[-12, 4], left_hand=[-0.05, 0.19, 0.20], right_hand=[0.21, 0.0, 0.075], tool=[0.5, -0.7, 0.5]),
        g(0.8, pelvis=[0.01, -0.045, -0.088], hips=-24, chest=-38, lean=[23, 2], head=[-18, 8], left_hand=[-0.02, 0.18, 0.205], right_hand=[0.21, -0.07, 0.06], tool=[0.3, -0.93, 0.15], right_foot=[0.06, -0.14, 0], left_foot=[-0.055, 0.07, 0.012]),
        g(1.0, pelvis=[0.012, -0.055, -0.098], hips=-26, chest=-42, lean=[27, 3], head=[-22, 9], left_hand=[-0.015, 0.175, 0.20], right_hand=[0.21, -0.09, 0.055], tool=[0.25, -0.95, 0.1], right_foot=[0.06, -0.15, 0], left_foot=[-0.055, 0.075, 0]),
        stride(0.55, -0.17, 0.12, 0.02, 0.05, -0.02),
        stride(0.6, 0.12, -0.15, 0.06, 0.03, 0.012),
        stride(0.65, 0.17, -0.18, 0.01, 0.06, -0.012),
        stride(0.6, -0.10, 0.13, 0.04, 0.06, 0.014),
        stride(0.6, -0.19, 0.17, 0.05, 0.01, -0.012),
        g(0.6, pelvis=[0, 0.05, -0.075], hips=-24, chest=-46, lean=[24, 0], head=[-14, 10], left_hand=[-0.005, 0.315, 0.215], right_hand=[0.20, -0.09, 0.08], tool=[0.35, -0.9, 0.2], right_foot=[0.06, -0.17, 0], left_foot=[-0.05, 0.15, 0], left_elbow=[-0.7, 0.2, -0.5]),
        g(1.0, pelvis=[0, -0.005, -0.092], hips=-20, chest=-38, lean=[8, 0], head=[-6, 8], left_hand=[-0.02, 0.26, 0.20], right_hand=[0.21, -0.03, 0.10], tool=[0.6, -0.65, 0.45], right_foot=[0.075, -0.10, 0], left_foot=[-0.06, 0.17, 0]),
        g(1.1, pelvis=[0, -0.015, -0.085], hips=-18, chest=-28, lean=[3, 0], head=[-4, 5], left_hand=[-0.05, 0.22, 0.19], right_hand=[0.205, 0.02, 0.11], tool=[0.6, -0.2, 0.78], right_foot=[0.075, -0.09, 0], left_foot=[-0.06, 0.15, 0]),
        g(1.0, pelvis=[0, 0, -0.06], hips=-16, chest=-18, lean=[5, 0], left_hand=[-0.085, 0.185, 0.175], right_hand=[0.195, 0.06, 0.105], tool=[0.48, 0.1, 0.87], left_foot=[-0.06, 0.12, 0.006]),
        g(0.8),
    ]),
    # the arm drawn back beside the waist, all of him behind the point, a held line, and quickly back
    "pin_thrust": ("shield close, the sword drawn back beside the waist, low; the rear foot shoves and the whole body goes into one straight, quick thrust, held a moment at full stretch, then back on guard", [
        g(0.3),
        g(0.7, pelvis=[0, -0.02, -0.055], hips=-24, chest=-28, lean=[7, 0], left_hand=[-0.07, 0.15, 0.185], right_hand=[0.195, -0.03, 0.09], tool=[0.12, 0.97, 0.2]),
        g(0.9, pelvis=[0.012, -0.045, -0.082], hips=-34, chest=-46, lean=[9, 3], head=[-8, 14], left_hand=[-0.055, 0.135, 0.19], right_hand=[0.20, -0.12, 0.075], tool=[0.0, 0.998, 0.05], right_elbow=[0.6, -0.9, -0.1], right_foot=[0.075, -0.11, 0]),
        g(0.9, pelvis=[0.014, -0.055, -0.092], hips=-37, chest=-50, lean=[10, 3], head=[-8, 16], left_hand=[-0.05, 0.13, 0.19], right_hand=[0.20, -0.135, 0.075], tool=[0.0, 0.998, 0.04], right_elbow=[0.6, -0.9, -0.1], right_foot=[0.075, -0.12, 0], left_foot=[-0.06, 0.10, 0.02]),
        g(0.32, pelvis=[0, 0.05, -0.085], hips=6, chest=22, lean=[20, 0], head=[-14, -6], left_hand=[-0.17, 0.04, 0.15], right_hand=[0.07, 0.27, 0.17], tool=[0.0, 1.0, 0.0], right_foot=[0.07, -0.16, 0.02], left_foot=[-0.055, 0.2, 0.012]),
        g(0.55, pelvis=[0, 0.085, -0.098], hips=16, chest=44, lean=[24, 0], head=[-18, -12], left_hand=[-0.195, -0.02, 0.13], right_hand=[0.045, 0.345, 0.175], tool=[0.0, 1.0, -0.01], right_foot=[0.07, -0.20, 0.0], left_foot=[-0.05, 0.24, 0], left_elbow=[-0.8, -0.6, -0.3]),
        g(1.5, pelvis=[0, 0.09, -0.098], hips=17, chest=46, lean=[24, 0], head=[-18, -12], left_hand=[-0.195, -0.03, 0.13], right_hand=[0.045, 0.35, 0.175], tool=[0.0, 1.0, -0.01], right_foot=[0.07, -0.20, 0.0], left_foot=[-0.05, 0.24, 0], left_elbow=[-0.8, -0.6, -0.3]),
        g(0.9, pelvis=[0, 0.05, -0.082], hips=0, chest=16, lean=[16, 0], head=[-12, -4], left_hand=[-0.16, 0.07, 0.15], right_hand=[0.13, 0.21, 0.14], tool=[0.12, 0.95, 0.28], left_foot=[-0.055, 0.2, 0.01]),
        g(1.0, pelvis=[0, 0.01, -0.055], hips=-10, chest=0, lean=[9, 0], left_hand=[-0.125, 0.13, 0.16], right_hand=[0.175, 0.12, 0.115], tool=[0.28, 0.6, 0.75], left_foot=[-0.06, 0.13, 0.02]),
        g(0.8),
    ]),
    # back, wide, down, a foot stamped, and the shield goes up like a door
    "iron_bulwark": ("a step back into a wide stand, the shield pulled to the breast, low; the front foot is lifted and stamped down, the shield thrust up before him; he stands like a wall, then eases into the guard", [
        g(0.35),
        g(0.8, pelvis=[0, -0.03, -0.05], hips=-10, chest=-6, lean=[2, 0], left_hand=[-0.06, 0.13, 0.17], right_hand=[0.21, 0.03, 0.10], tool=[0.6, 0.1, 0.8], right_foot=[0.085, -0.12, 0.012]),
        g(0.9, pelvis=[0, -0.04, -0.09], hips=-6, chest=4, lean=[16, 0], head=[2, 0], left_hand=[-0.035, 0.115, 0.14], right_hand=[0.215, -0.02, 0.085], tool=[0.75, -0.3, 0.55], right_foot=[0.10, -0.13, 0], left_foot=[-0.085, 0.07, 0.075]),
        g(0.6, pelvis=[0, -0.04, -0.082], hips=-6, chest=4, lean=[14, 0], head=[2, 0], left_hand=[-0.035, 0.11, 0.15], right_hand=[0.215, -0.02, 0.085], tool=[0.75, -0.3, 0.55], right_foot=[0.10, -0.13, 0], left_foot=[-0.09, 0.09, 0.105]),
        g(0.4, pelvis=[0, 0.0, -0.105], hips=-14, chest=-20, lean=[10, 0], head=[-6, 4], left_hand=[-0.02, 0.22, 0.23], right_hand=[0.225, -0.03, 0.075], tool=[0.85, -0.15, -0.35], right_foot=[0.10, -0.13, 0], left_foot=[-0.09, 0.12, 0]),
        g(1.0, pelvis=[0, 0.0, -0.112], hips=-16, chest=-24, lean=[8, 0], head=[-6, 5], left_hand=[-0.01, 0.235, 0.255], right_hand=[0.23, -0.03, 0.07], tool=[0.85, -0.1, -0.45], right_foot=[0.10, -0.13, 0], left_foot=[-0.09, 0.12, 0]),
        g(2.2, pelvis=[0, 0.0, -0.108], hips=-16, chest=-23, lean=[7, 0], head=[-6, 5], left_hand=[-0.01, 0.23, 0.25], right_hand=[0.23, -0.03, 0.07], tool=[0.85, -0.1, -0.42], right_foot=[0.10, -0.13, 0], left_foot=[-0.09, 0.12, 0]),
        g(1.2, pelvis=[0, 0, -0.07], hips=-15, chest=-16, lean=[6, 0], left_hand=[-0.07, 0.19, 0.20], right_hand=[0.205, 0.04, 0.09], tool=[0.65, 0.15, 0.5], right_foot=[0.085, -0.10, 0], left_foot=[-0.075, 0.105, 0]),
        g(0.9),
    ]),
    # weight back, the sword goes up behind the head, he gathers, leaps, and everything comes down in one line; long down there
    "execution": ("shield to the body, weight on the rear foot, the sword raised high behind the head, a crouch, a short leap, and shoulders, back and arms bring the blade straight down; he lands on a deep knee and stays there, lifts the sword slowly and gathers himself", [
        g(0.4),
        g(0.9, pelvis=[0, -0.03, -0.045], hips=-24, chest=-24, lean=[0, 2], head=[-6, 6], left_hand=[-0.07, 0.14, 0.18], right_hand=[0.20, 0.0, 0.22], tool=[0.35, -0.2, 0.92], right_elbow=[0.8, -0.5, -0.2]),
        g(1.0, pelvis=[0.01, -0.05, -0.05], hips=-28, chest=-30, lean=[-7, 3], head=[-6, 8], left_hand=[-0.06, 0.15, 0.19], right_hand=[0.13, -0.05, 0.385], tool=[0.05, -0.62, 0.78], right_elbow=[0.9, -0.1, 0.3], right_foot=[0.075, -0.10, 0]),
        g(1.3, pelvis=[0.01, -0.055, -0.095], hips=-28, chest=-32, lean=[4, 3], head=[-14, 8], left_hand=[-0.05, 0.16, 0.19], right_hand=[0.12, -0.075, 0.375], tool=[0.0, -0.78, 0.62], right_elbow=[0.9, -0.1, 0.3], right_foot=[0.075, -0.11, 0]),
        g(0.6, pelvis=[0, 0.02, 0.012], hips=-12, chest=-12, lean=[2, 0], head=[-8, 4], left_hand=[-0.12, 0.17, 0.20], right_hand=[0.09, -0.02, 0.43], tool=[0.0, -0.45, 0.89], right_elbow=[0.9, 0.1, 0.4], right_foot=[0.06, -0.10, 0.05], left_foot=[-0.06, 0.13, 0.075]),
        g(0.45, pelvis=[0, 0.05, 0.03], hips=0, chest=8, lean=[14, 0], head=[-6, 0], left_hand=[-0.16, 0.10, 0.18], right_hand=[0.06, 0.10, 0.42], tool=[0.0, 0.25, 0.97], right_elbow=[0.8, 0.4, 0.3], right_foot=[0.06, -0.11, 0.065], left_foot=[-0.06, 0.17, 0.06]),
        g(0.3, pelvis=[0, 0.08, -0.05], hips=10, chest=22, lean=[34, 0], head=[-4, -4], left_hand=[-0.19, 0.0, 0.15], right_hand=[0.03, 0.27, 0.23], tool=[0.0, 0.98, 0.2], right_elbow=[0.6, 0.0, -0.4], right_foot=[0.07, -0.15, 0.02], left_foot=[-0.055, 0.2, 0.0]),
        g(0.5, pelvis=[0, 0.085, -0.125], hips=14, chest=28, lean=[46, 0], head=[0, -6], left_hand=[-0.20, -0.05, 0.13], right_hand=[0.015, 0.29, 0.06], tool=[0.0, 0.88, -0.47], right_foot=[0.07, -0.17, 0.0], left_foot=[-0.055, 0.2, 0]),
        g(2.6, pelvis=[0, 0.085, -0.135], hips=14, chest=28, lean=[48, 0], head=[2, -6], left_hand=[-0.20, -0.06, 0.13], right_hand=[0.015, 0.285, 0.05], tool=[0.0, 0.86, -0.5], right_foot=[0.07, -0.17, 0.0], left_foot=[-0.055, 0.2, 0]),
        g(1.5, pelvis=[0, 0.07, -0.115], hips=8, chest=16, lean=[34, 0], head=[-4, -4], left_hand=[-0.17, 0.03, 0.14], right_hand=[0.06, 0.25, 0.08], tool=[0.08, 0.97, -0.1], right_foot=[0.07, -0.14, 0.0], left_foot=[-0.055, 0.19, 0]),
        g(1.4, pelvis=[0, 0.03, -0.075], hips=-4, chest=2, lean=[18, 0], left_hand=[-0.14, 0.11, 0.155], right_hand=[0.13, 0.17, 0.10], tool=[0.2, 0.75, 0.6], right_foot=[0.07, -0.09, 0.01], left_foot=[-0.06, 0.14, 0]),
        g(0.9),
    ]),
    # the shield comes across, he sits down behind it with the sword ready behind him, and waits; nobody comes: he lets go
    "vengeful_guard": ("quickly the shield before the body, the knees bent, the sword drawn back ready to answer; he holds it, then lowers the shield and stands easy", [
        g(0.3),
        g(0.5, pelvis=[0, -0.015, -0.07], hips=-26, chest=-34, lean=[8, 0], head=[-8, 10], left_hand=[-0.01, 0.21, 0.21], right_hand=[0.215, -0.06, 0.13], tool=[0.75, -0.6, 0.3]),
        g(1.0, pelvis=[0, -0.03, -0.088], hips=-30, chest=-44, lean=[9, 0], head=[-8, 14], left_hand=[0.005, 0.215, 0.215], right_hand=[0.21, -0.10, 0.135], tool=[0.65, -0.74, 0.2], right_foot=[0.08, -0.10, 0]),
        g(3.6, pelvis=[0, -0.032, -0.092], hips=-31, chest=-46, lean=[9, 0], head=[-8, 14], left_hand=[0.005, 0.21, 0.213], right_hand=[0.21, -0.105, 0.135], tool=[0.63, -0.76, 0.2], right_foot=[0.08, -0.10, 0]),
        g(3.6, pelvis=[0, -0.03, -0.086], hips=-30, chest=-44, lean=[8, 0], head=[-8, 14], left_hand=[0.005, 0.215, 0.218], right_hand=[0.21, -0.10, 0.138], tool=[0.65, -0.74, 0.22], right_foot=[0.08, -0.10, 0]),
        g(1.2, pelvis=[0, -0.012, -0.062], hips=-22, chest=-26, lean=[6, 0], head=[-6, 6], left_hand=[-0.06, 0.18, 0.17], right_hand=[0.20, 0.0, 0.115], tool=[0.6, -0.2, 0.75], right_foot=[0.075, -0.085, 0]),
        g(1.2, pelvis=[0, 0, -0.035], hips=-15, chest=-12, lean=[4, 0], head=[-4, 0], left_hand=[-0.12, 0.14, 0.135], right_hand=[0.185, 0.07, 0.09], tool=[0.42, 0.2, 0.85]),
        g(0.8),
    ]),
    # the blow runs into the shield, he gives a little, throws it aside, and the coiled body lets the sword go
    "vengeful_counter": ("the blow jolts the shield, he gives with the knees, sweeps the arm aside with the shield and out of the turned body steps into one wide cut from right to left; the follow-through carries him, then back on guard", [
        g(0.5, pelvis=[0, -0.055, -0.10], hips=-30, chest=-40, lean=[-3, 0], head=[-4, 14], left_hand=[0.0, 0.165, 0.205], right_hand=[0.21, -0.10, 0.135], tool=[0.65, -0.74, 0.2], right_foot=[0.08, -0.12, 0]),
        g(0.6, pelvis=[0, -0.05, -0.105], hips=-32, chest=-50, lean=[4, 2], head=[-6, 16], left_hand=[-0.02, 0.20, 0.215], right_hand=[0.205, -0.125, 0.14], tool=[0.55, -0.82, 0.15], right_foot=[0.08, -0.12, 0]),
        g(0.6, pelvis=[0, -0.02, -0.095], hips=-24, chest=-40, lean=[10, 4], head=[-8, 10], left_hand=[-0.185, 0.17, 0.215], right_hand=[0.22, -0.08, 0.145], tool=[0.85, -0.5, 0.1], right_foot=[0.08, -0.10, 0.02], left_elbow=[-0.9, 0.0, -0.3]),
        g(0.35, pelvis=[0, 0.03, -0.09], hips=4, chest=-6, lean=[16, 3], head=[-10, 0], left_hand=[-0.21, 0.07, 0.18], right_hand=[0.19, 0.17, 0.155], tool=[0.93, 0.35, 0.05], right_foot=[0.05, 0.05, 0.03]),
        g(0.35, pelvis=[0, 0.06, -0.09], hips=20, chest=26, lean=[18, 0], head=[-10, -8], left_hand=[-0.205, -0.01, 0.15], right_hand=[0.06, 0.31, 0.15], tool=[0.15, 0.98, 0.03], right_foot=[0.03, 0.15, 0]),
        g(0.4, pelvis=[-0.01, 0.06, -0.09], hips=32, chest=50, lean=[16, -4], head=[-8, -14], left_hand=[-0.19, -0.05, 0.14], right_hand=[-0.09, 0.265, 0.15], tool=[-0.85, 0.5, 0.05], right_foot=[0.02, 0.16, 0]),
        g(1.3, pelvis=[-0.012, 0.055, -0.086], hips=36, chest=60, lean=[13, -6], head=[-6, -16], left_hand=[-0.19, -0.05, 0.14], right_hand=[-0.155, 0.19, 0.16], tool=[-0.96, -0.2, 0.15], right_foot=[0.02, 0.16, 0], right_elbow=[0.4, 0.4, -0.7]),
        g(1.1, pelvis=[0, 0.03, -0.07], hips=14, chest=26, lean=[10, -2], left_hand=[-0.16, 0.05, 0.15], right_hand=[-0.02, 0.21, 0.15], tool=[-0.4, 0.55, 0.7], right_foot=[0.04, 0.05, 0.02]),
        g(1.0, pelvis=[0, 0.01, -0.052], hips=-6, chest=2, lean=[7, 0], left_hand=[-0.13, 0.12, 0.16], right_hand=[0.13, 0.15, 0.12], tool=[0.2, 0.45, 0.85], right_foot=[0.06, -0.04, 0.012]),
        g(0.8),
    ]),
    # the blow ran into the shield: he gives, pushes it off, and stands coiled with the sword drawn back, ready for whatever he chooses
    "vengeful_ready": ("the blow jolts the shield, he gives with the knees, shoves it off with the shield and comes up coiled, the sword drawn back at the shoulder, and eases into the guard without a swing", [
        g(0.5, pelvis=[0, -0.06, -0.10], hips=-30, chest=-40, lean=[-5, 0], head=[-4, 14], left_hand=[0.0, 0.155, 0.205], right_hand=[0.21, -0.10, 0.135], tool=[0.65, -0.74, 0.2], right_foot=[0.08, -0.13, 0]),
        g(0.7, pelvis=[0, -0.045, -0.10], hips=-30, chest=-46, lean=[3, 2], head=[-6, 15], left_hand=[-0.02, 0.19, 0.215], right_hand=[0.21, -0.12, 0.16], tool=[0.55, -0.8, 0.25], right_foot=[0.08, -0.13, 0]),
        g(0.7, pelvis=[0, 0.0, -0.075], hips=-24, chest=-38, lean=[10, 2], head=[-8, 11], left_hand=[-0.05, 0.255, 0.215], right_hand=[0.215, -0.12, 0.22], tool=[0.45, -0.75, 0.5], right_foot=[0.08, -0.11, 0]),
        g(1.5, pelvis=[0, -0.005, -0.066], hips=-26, chest=-42, lean=[6, 2], head=[-8, 13], left_hand=[-0.06, 0.20, 0.20], right_hand=[0.21, -0.125, 0.26], tool=[0.35, -0.6, 0.72], right_foot=[0.08, -0.10, 0], right_elbow=[0.9, -0.5, 0.1]),
        g(1.1, pelvis=[0, 0, -0.05], hips=-20, chest=-24, lean=[6, 0], head=[-8, 6], left_hand=[-0.09, 0.18, 0.18], right_hand=[0.20, 0.0, 0.17], tool=[0.42, -0.1, 0.9], right_foot=[0.075, -0.085, 0]),
        g(0.8),
    ]),
    # down behind the shield, the front foot shoves, a low flat leap backward, the rear foot first, and straight into the guard
    "phantom_step": ("he sinks behind the raised shield, shoves off with the leading foot and leaps low backward, eyes and shield to the front; the rear foot lands first, the knees take it, and he is back on guard", [
        g(0.3),
        g(0.6, pelvis=[0, 0.01, -0.085], hips=-18, chest=-24, lean=[12, 0], head=[-12, 5], left_hand=[-0.04, 0.20, 0.215], right_hand=[0.205, 0.01, 0.09], tool=[0.6, -0.2, 0.75]),
        g(0.65, pelvis=[0, 0.03, -0.108], hips=-20, chest=-30, lean=[15, 0], head=[-14, 7], left_hand=[-0.025, 0.20, 0.235], right_hand=[0.21, -0.03, 0.08], tool=[0.7, -0.45, 0.5], left_foot=[-0.06, 0.12, 0]),
        g(0.5, pelvis=[0, -0.04, -0.03], hips=-16, chest=-24, lean=[3, 0], head=[-6, 5], left_hand=[-0.03, 0.235, 0.225], right_hand=[0.215, 0.0, 0.10], tool=[0.75, 0.1, 0.6], right_foot=[0.07, -0.13, 0.045], left_foot=[-0.055, 0.15, 0.008]),
        g(0.6, pelvis=[0, -0.05, 0.035], hips=-15, chest=-22, lean=[8, 0], head=[-8, 4], left_hand=[-0.03, 0.24, 0.215], right_hand=[0.22, 0.05, 0.13], tool=[0.75, 0.35, 0.5], right_foot=[0.07, -0.10, 0.085], left_foot=[-0.055, 0.12, 0.07]),
        g(0.6, pelvis=[0, -0.045, 0.02], hips=-15, chest=-22, lean=[11, 0], head=[-10, 4], left_hand=[-0.035, 0.235, 0.205], right_hand=[0.22, 0.05, 0.13], tool=[0.75, 0.3, 0.55], right_foot=[0.075, -0.14, 0.035], left_foot=[-0.06, 0.10, 0.075]),
        g(0.5, pelvis=[0, -0.045, -0.075], hips=-18, chest=-22, lean=[14, 0], head=[-12, 5], left_hand=[-0.05, 0.205, 0.185], right_hand=[0.21, 0.03, 0.10], tool=[0.65, 0.1, 0.72], right_foot=[0.08, -0.15, 0], left_foot=[-0.06, 0.09, 0.03]),
        g(0.9, pelvis=[0, -0.02, -0.10], hips=-18, chest=-20, lean=[13, 0], head=[-12, 4], left_hand=[-0.06, 0.195, 0.18], right_hand=[0.205, 0.04, 0.095], tool=[0.55, 0.1, 0.8], right_foot=[0.08, -0.13, 0], left_foot=[-0.06, 0.10, 0]),
        g(0.8, pelvis=[0, 0, -0.065], hips=-16, chest=-14, lean=[8, 0], left_hand=[-0.09, 0.175, 0.17], right_hand=[0.195, 0.07, 0.10], tool=[0.42, 0.2, 0.87], right_foot=[0.075, -0.09, 0]),
        g(0.7),
    ]),
    # a step up, sword struck on shield, and the blade goes up over everybody
    "rally_blade": ("a step forward into a tall stand, the shield to the breast, the sword drawn back and struck hard against its rim; it springs off and goes up over his head at arm's length; he holds it there, then lowers it", [
        g(0.35),
        g(0.8, pelvis=[0, 0.01, -0.02], hips=-18, chest=-22, lean=[2, 0], head=[-6, 4], left_hand=[-0.04, 0.16, 0.20], right_hand=[0.22, -0.02, 0.21], tool=[0.7, -0.45, 0.55], left_foot=[-0.06, 0.12, 0.02], right_elbow=[0.9, -0.5, -0.1]),
        g(0.8, pelvis=[0, 0.01, -0.03], hips=-22, chest=-34, lean=[0, 2], head=[-6, 8], left_hand=[-0.03, 0.165, 0.205], right_hand=[0.225, -0.06, 0.24], tool=[0.75, -0.6, 0.35], left_foot=[-0.06, 0.12, 0], right_elbow=[0.9, -0.5, 0.1]),
        g(0.35, pelvis=[0, 0.02, -0.035], hips=-6, chest=2, lean=[8, 0], head=[-4, 0], left_hand=[-0.035, 0.185, 0.20], right_hand=[0.13, 0.17, 0.20], tool=[-0.55, 0.45, 0.7], left_foot=[-0.06, 0.12, 0]),
        g(0.7, pelvis=[0, 0.02, -0.04], hips=-4, chest=6, lean=[9, 0], head=[-2, 0], left_hand=[-0.03, 0.17, 0.195], right_hand=[0.11, 0.18, 0.195], tool=[-0.62, 0.42, 0.66], left_foot=[-0.06, 0.12, 0]),
        g(0.7, pelvis=[0, 0.015, -0.01], hips=-10, chest=-8, lean=[-2, 0], head=[-14, 0], left_hand=[-0.10, 0.15, 0.17], right_hand=[0.15, 0.08, 0.36], tool=[0.1, 0.1, 0.99], left_foot=[-0.06, 0.12, 0], right_elbow=[0.9, 0.0, 0.0]),
        g(0.6, pelvis=[0, 0.012, 0.004], hips=-12, chest=-12, lean=[-6, 0], head=[-20, 0], left_hand=[-0.15, 0.11, 0.13], right_hand=[0.125, 0.03, 0.435], tool=[0.02, 0.02, 1.0], left_foot=[-0.06, 0.12, 0], right_elbow=[0.9, 0.0, 0.3]),
        g(2.4, pelvis=[0, 0.012, 0.006], hips=-12, chest=-12, lean=[-7, 0], head=[-21, 0], left_hand=[-0.155, 0.105, 0.125], right_hand=[0.12, 0.025, 0.44], tool=[0.0, 0.0, 1.0], left_foot=[-0.06, 0.12, 0], right_elbow=[0.9, 0.0, 0.3]),
        g(1.2, pelvis=[0, 0.005, -0.02], hips=-14, chest=-12, lean=[1, 0], head=[-12, 0], left_hand=[-0.135, 0.14, 0.15], right_hand=[0.18, 0.06, 0.26], tool=[0.25, 0.15, 0.95], left_foot=[-0.06, 0.105, 0.008], right_elbow=[0.8, -0.3, -0.2]),
        g(0.8),
    ]),
}


def main() -> None:
    poses = json.loads(POSES.read_text())
    timing = {}
    for clip, (words, frames) in CLIPS.items():
        poses[clip] = {"group": "none: written for the shared skeleton (tools/make_skill_moves.py), no pictures", "action_description": words, "frames": [f for _t, f in frames]}
        timing[clip] = [t for t, _f in frames]
        print(clip, len(frames), "frames", round(sum(timing[clip]) / FPS, 2), "s")
    POSES.write_text(json.dumps(poses, indent=1))
    OUT.write_text(json.dumps({"_about": "Made by tools/make_skill_moves.py: how long each frame of a skill's clip lasts, in 1/fps s", "fps": FPS, "clips": timing}, indent=1))


if __name__ == "__main__":
    main()
