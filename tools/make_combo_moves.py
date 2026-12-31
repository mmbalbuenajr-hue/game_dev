#!/usr/bin/env python3
"""The plain blows of Sword & Shield's four-blow combos (docs/combat.md "Four-blow combos"), written as poses for the shared skeleton, the way of
tools/make_skill_moves.py (units and words there): puts them into paperdoll/tool_poses.json and the frames' lengths into data/player/combo_clips.json.
Then: tools/make_skeleton.py <clips>, tools/make_moves.py, tools/combo_builder.gd.   A whirl's turning is CharacterRig.SPIN.
  python3 tools/make_combo_moves.py
"""
import json
from make_skill_moves import POSES, ROOT, FPS, g

OUT = ROOT / "data/player/combo_clips.json"
STEP = dict(right_foot=[0.07, -0.09, 0], left_foot=[-0.06, 0.17, 0])

CLIPS = {
    # out of the first cut: the sword waits low on his left and goes back up to the right
    "back_cut": ("the sword low by the left hip, hips and chest unwind and the arm throws it back across to the upper right, a short step with it", [
        g(0.4, pelvis=[0, 0.02, -0.06], hips=8, chest=20, lean=[12, -4], right_hand=[0.0, 0.17, 0.10], tool=[-0.8, 0.45, -0.1]),
        g(0.6, pelvis=[-0.01, 0.015, -0.075], hips=20, chest=42, lean=[11, -7], head=[-4, 6], right_hand=[-0.13, 0.15, 0.085], left_hand=[-0.13, 0.09, 0.15], tool=[-0.9, -0.35, -0.15], right_elbow=[0.5, 0.2, -0.6]),
        g(0.7, pelvis=[-0.012, 0.012, -0.08], hips=24, chest=50, lean=[10, -8], head=[-2, 7], right_hand=[-0.155, 0.12, 0.08], left_hand=[-0.14, 0.08, 0.145], tool=[-0.8, -0.6, -0.1], right_elbow=[0.5, 0.2, -0.6]),
        g(0.35, pelvis=[0.0, 0.03, -0.075], hips=8, chest=18, lean=[13, -2], head=[-4, 3], right_hand=[-0.06, 0.28, 0.13], left_hand=[-0.15, 0.06, 0.15], tool=[-0.65, 0.75, 0.1], **STEP),
        g(0.4, pelvis=[0.012, 0.038, -0.068], hips=-14, chest=-16, lean=[10, 3], head=[-8, -2], right_hand=[0.13, 0.30, 0.20], left_hand=[-0.16, 0.03, 0.15], tool=[0.35, 0.92, 0.2], **STEP),
        g(0.45, pelvis=[0.018, 0.034, -0.06], hips=-28, chest=-42, lean=[5, 6], head=[-10, -4], right_hand=[0.29, 0.13, 0.30], left_hand=[-0.16, 0.04, 0.15], tool=[0.9, 0.3, 0.35], **STEP),
        g(0.9, pelvis=[0.018, 0.03, -0.056], hips=-31, chest=-48, lean=[2, 7], head=[-10, -5], right_hand=[0.30, 0.03, 0.335], left_hand=[-0.155, 0.06, 0.155], tool=[0.85, -0.3, 0.45], **STEP),
        g(0.9, pelvis=[0.01, 0.015, -0.05], hips=-23, chest=-28, lean=[4, 3], right_hand=[0.25, 0.05, 0.22], left_hand=[-0.13, 0.12, 0.16], tool=[0.6, 0.05, 0.8], left_foot=[-0.06, 0.13, 0.008]),
        g(0.7),
    ]),
    # both shoulders behind it, straight down before him
    "high_cut": ("the sword swings up over the head, he rises on his toes, and it falls straight down before him with the knees giving", [
        g(0.4, right_hand=[0.19, 0.04, 0.22], tool=[0.4, -0.1, 0.9]),
        g(0.7, pelvis=[0, -0.015, -0.02], hips=-20, chest=-22, lean=[-4, 2], head=[-8, 4], right_hand=[0.13, -0.03, 0.385], left_hand=[-0.09, 0.16, 0.18], tool=[0.1, -0.6, 0.79], right_elbow=[0.9, -0.1, 0.3]),
        g(0.8, pelvis=[0, -0.018, -0.012], hips=-20, chest=-24, lean=[-7, 2], head=[-10, 4], right_hand=[0.11, -0.05, 0.405], left_hand=[-0.08, 0.16, 0.18], tool=[0.05, -0.74, 0.67], right_elbow=[0.9, -0.1, 0.3]),
        g(0.35, pelvis=[0, 0.025, -0.035], hips=-4, chest=0, lean=[10, 0], head=[-8, 0], right_hand=[0.08, 0.16, 0.39], left_hand=[-0.15, 0.11, 0.17], tool=[0.0, 0.5, 0.86], right_elbow=[0.8, 0.3, 0.2], **STEP),
        g(0.4, pelvis=[0, 0.05, -0.085], hips=8, chest=18, lean=[26, 0], head=[-6, -4], right_hand=[0.045, 0.29, 0.15], left_hand=[-0.18, 0.03, 0.15], tool=[0.0, 0.98, -0.18], right_foot=[0.07, -0.11, 0], left_foot=[-0.06, 0.19, 0]),
        g(1.0, pelvis=[0, 0.052, -0.096], hips=10, chest=20, lean=[31, 0], head=[-4, -4], right_hand=[0.035, 0.27, 0.07], left_hand=[-0.185, 0.01, 0.145], tool=[0.0, 0.88, -0.47], right_foot=[0.07, -0.11, 0], left_foot=[-0.06, 0.19, 0]),
        g(1.0, pelvis=[0, 0.03, -0.07], hips=-2, chest=4, lean=[18, 0], right_hand=[0.11, 0.2, 0.09], left_hand=[-0.15, 0.10, 0.155], tool=[0.1, 0.85, 0.5], left_foot=[-0.06, 0.15, 0]),
        g(0.7),
    ]),
    # down on the knees, the blade a hand above the grass
    "low_cut": ("he drops low with the sword drawn back wide on his right and mows it flat over the ground from right to left", [
        g(0.4, pelvis=[0, -0.005, -0.06], right_hand=[0.23, 0.01, 0.11], tool=[0.6, -0.3, 0.5]),
        g(0.7, pelvis=[0.012, -0.015, -0.105], hips=-28, chest=-40, lean=[16, 5], head=[-14, 8], right_hand=[0.27, -0.08, 0.075], left_hand=[-0.08, 0.16, 0.19], tool=[0.7, -0.7, -0.12], right_foot=[0.085, -0.10, 0]),
        g(0.8, pelvis=[0.014, -0.018, -0.112], hips=-31, chest=-46, lean=[17, 6], head=[-14, 10], right_hand=[0.27, -0.11, 0.07], left_hand=[-0.07, 0.16, 0.19], tool=[0.6, -0.79, -0.12], right_foot=[0.085, -0.10, 0]),
        g(0.35, pelvis=[0.004, 0.02, -0.115], hips=-8, chest=-10, lean=[23, 3], head=[-14, 4], right_hand=[0.21, 0.20, 0.03], left_hand=[-0.14, 0.09, 0.17], tool=[0.75, 0.64, -0.15], right_foot=[0.08, -0.10, 0], left_foot=[-0.07, 0.17, 0]),
        g(0.4, pelvis=[-0.004, 0.035, -0.118], hips=14, chest=22, lean=[25, 0], head=[-12, -2], right_hand=[0.04, 0.29, 0.02], left_hand=[-0.18, 0.03, 0.16], tool=[-0.25, 0.95, -0.15], right_foot=[0.08, -0.10, 0], left_foot=[-0.07, 0.17, 0]),
        g(0.45, pelvis=[-0.01, 0.034, -0.112], hips=28, chest=44, lean=[20, -4], head=[-10, -8], right_hand=[-0.12, 0.2, 0.05], left_hand=[-0.19, 0.0, 0.155], tool=[-0.95, 0.25, -0.1], right_foot=[0.08, -0.10, 0], left_foot=[-0.07, 0.17, 0], right_elbow=[0.4, 0.3, -0.7]),
        g(0.8, pelvis=[-0.012, 0.03, -0.105], hips=31, chest=50, lean=[16, -5], head=[-8, -10], right_hand=[-0.15, 0.15, 0.07], left_hand=[-0.19, 0.0, 0.155], tool=[-0.95, -0.25, 0.0], right_foot=[0.08, -0.10, 0], left_foot=[-0.07, 0.17, 0], right_elbow=[0.4, 0.3, -0.7]),
        g(0.9, pelvis=[0, 0.015, -0.07], hips=6, chest=14, lean=[10, -2], right_hand=[0.03, 0.16, 0.12], left_hand=[-0.15, 0.09, 0.155], tool=[-0.2, 0.5, 0.75], left_foot=[-0.06, 0.13, 0.006]),
        g(0.7),
    ]),
    # out of the bash: past the shield's edge
    "quick_thrust": ("behind the shield the hand draws back to the waist, then the point goes straight out past the shield's edge and back", [
        g(0.35, right_hand=[0.195, 0.0, 0.10], tool=[0.1, 0.95, 0.25]),
        g(0.6, pelvis=[0.006, -0.02, -0.06], hips=-28, chest=-36, lean=[7, 2], head=[-8, 8], right_hand=[0.195, -0.08, 0.10], left_hand=[-0.06, 0.15, 0.19], tool=[0.0, 1.0, 0.08], right_elbow=[0.6, -0.9, -0.1]),
        g(0.6, pelvis=[0.008, -0.025, -0.066], hips=-31, chest=-40, lean=[7, 2], head=[-8, 9], right_hand=[0.195, -0.10, 0.10], left_hand=[-0.055, 0.145, 0.19], tool=[0.0, 1.0, 0.06], right_elbow=[0.6, -0.9, -0.1]),
        g(0.3, pelvis=[0, 0.03, -0.07], hips=2, chest=14, lean=[17, 0], head=[-12, -4], right_hand=[0.08, 0.25, 0.17], left_hand=[-0.15, 0.08, 0.16], tool=[0.0, 1.0, 0.02], **STEP),
        g(0.9, pelvis=[0, 0.05, -0.075], hips=12, chest=34, lean=[20, 0], head=[-14, -9], right_hand=[0.05, 0.335, 0.18], left_hand=[-0.18, 0.02, 0.145], tool=[0.0, 1.0, 0.0], right_foot=[0.07, -0.12, 0], left_foot=[-0.06, 0.19, 0]),
        g(0.7, pelvis=[0, 0.03, -0.062], hips=0, chest=10, lean=[13, 0], right_hand=[0.13, 0.19, 0.14], left_hand=[-0.14, 0.10, 0.155], tool=[0.15, 0.9, 0.4], left_foot=[-0.06, 0.15, 0]),
        g(0.6),
    ]),
    # from the knees up, the rim under the chin
    "shield_lift": ("he sinks with the shield low at the left hip, then knees, back and arm drive its rim steeply up before him", [
        g(0.4, pelvis=[0, 0, -0.065], left_hand=[-0.14, 0.09, 0.13], chest=4),
        g(0.7, pelvis=[-0.006, -0.012, -0.105], hips=2, chest=22, lean=[16, -4], head=[-10, 2], left_hand=[-0.17, 0.02, 0.065], right_hand=[0.19, 0.05, 0.11], left_elbow=[-0.9, -0.4, 0.0]),
        g(0.7, pelvis=[-0.008, -0.014, -0.112], hips=4, chest=26, lean=[17, -5], head=[-10, 2], left_hand=[-0.17, 0.0, 0.055], right_hand=[0.19, 0.06, 0.11], left_elbow=[-0.9, -0.4, 0.0]),
        g(0.35, pelvis=[0, 0.025, -0.065], hips=-10, chest=-2, lean=[10, 0], head=[-8, 2], left_hand=[-0.10, 0.25, 0.16], right_hand=[0.21, 0.0, 0.10], left_elbow=[-0.8, 0.2, -0.4], **STEP),
        g(0.4, pelvis=[0, 0.04, -0.015], hips=-20, chest=-24, lean=[1, 2], head=[-14, 4], left_hand=[-0.045, 0.265, 0.315], right_hand=[0.215, -0.05, 0.10], left_elbow=[-0.8, 0.3, 0.1], **STEP),
        g(0.9, pelvis=[0, 0.04, -0.005], hips=-23, chest=-30, lean=[-4, 3], head=[-16, 5], left_hand=[-0.035, 0.21, 0.375], right_hand=[0.215, -0.05, 0.10], left_elbow=[-0.8, 0.3, 0.2], **STEP),
        g(0.8, pelvis=[0, 0.02, -0.03], hips=-18, chest=-18, lean=[3, 1], left_hand=[-0.085, 0.19, 0.25], right_hand=[0.2, 0.03, 0.105], left_foot=[-0.06, 0.13, 0.008]),
        g(0.7),
    ]),
    # the fourth blows ------------------------------------------------------------------------------------------------------------
    # once round on the left foot, the sword at arm's length (his facing turns with it: CharacterRig.SPIN)
    "whirl_cut": ("he winds up across his body, pushes off and turns once right round on the front foot, the sword flat at arm's length, lands wide and lets it run out", [
        g(0.5, hips=-22, chest=-34, lean=[8, 4], right_hand=[0.27, -0.03, 0.17], tool=[0.7, -0.6, 0.2]),
        g(1.0, pelvis=[0.012, -0.02, -0.09], hips=-32, chest=-52, lean=[8, 6], head=[-6, 14], right_hand=[0.27, -0.13, 0.17], left_hand=[-0.06, 0.16, 0.17], tool=[0.55, -0.83, 0.05], right_foot=[0.085, -0.09, 0]),
        g(0.45, pelvis=[0.0, 0.01, -0.07], hips=-8, chest=-10, lean=[7, 2], right_hand=[0.29, 0.10, 0.17], left_hand=[-0.15, 0.06, 0.165], tool=[0.95, 0.3, 0.02], right_foot=[0.06, -0.02, 0.03]),
        g(0.45, pelvis=[0.0, 0.01, -0.055], hips=-4, chest=0, lean=[5, 3], right_hand=[0.30, 0.11, 0.18], left_hand=[-0.17, 0.02, 0.165], tool=[0.95, 0.3, 0.02], right_foot=[0.09, 0.02, 0.05], left_foot=[-0.02, 0.0, 0]),
        g(0.45, pelvis=[0.0, 0.01, -0.05], hips=0, chest=4, lean=[4, 4], right_hand=[0.30, 0.11, 0.185], left_hand=[-0.18, 0.0, 0.165], tool=[0.95, 0.3, 0.02], right_foot=[0.11, 0.0, 0.05], left_foot=[-0.01, 0.0, 0]),
        g(0.45, pelvis=[0.0, 0.01, -0.055], hips=2, chest=6, lean=[5, 3], right_hand=[0.30, 0.12, 0.18], left_hand=[-0.18, 0.0, 0.165], tool=[0.93, 0.36, 0.02], right_foot=[0.10, -0.03, 0.03], left_foot=[-0.02, 0.02, 0]),
        g(0.5, pelvis=[0.0, 0.03, -0.085], hips=12, chest=22, lean=[14, 0], right_hand=[0.10, 0.30, 0.15], left_hand=[-0.19, 0.0, 0.155], tool=[0.0, 0.99, 0.0], right_foot=[0.09, -0.09, 0], left_foot=[-0.07, 0.15, 0]),
        g(1.2, pelvis=[-0.008, 0.032, -0.09], hips=24, chest=44, lean=[13, -3], head=[-6, -10], right_hand=[-0.12, 0.21, 0.14], left_hand=[-0.19, -0.01, 0.15], tool=[-0.95, 0.2, 0.05], right_foot=[0.09, -0.09, 0], left_foot=[-0.07, 0.15, 0], right_elbow=[0.4, 0.3, -0.7]),
        g(1.0, pelvis=[0, 0.015, -0.062], hips=4, chest=12, lean=[9, -1], right_hand=[0.04, 0.17, 0.14], left_hand=[-0.15, 0.09, 0.158], tool=[-0.2, 0.5, 0.8], left_foot=[-0.06, 0.12, 0.004]),
        g(0.8),
    ]),
    # a leap and the whole of him behind the edge
    "great_cut": ("he gathers with the sword over the shoulder, leaps short and brings it down with his whole weight, deep into the knees", [
        g(0.4, right_hand=[0.19, 0.0, 0.25], tool=[0.35, -0.3, 0.88]),
        g(1.0, pelvis=[0.006, -0.03, -0.09], hips=-28, chest=-36, lean=[2, 4], head=[-12, 8], right_hand=[0.15, -0.10, 0.36], left_hand=[-0.05, 0.16, 0.19], tool=[0.15, -0.82, 0.55], right_elbow=[0.9, -0.2, 0.3], right_foot=[0.075, -0.10, 0]),
        g(0.55, pelvis=[0, 0.02, 0.02], hips=-12, chest=-12, lean=[2, 0], head=[-10, 3], right_hand=[0.10, -0.02, 0.43], left_hand=[-0.13, 0.15, 0.2], tool=[0.0, -0.4, 0.92], right_elbow=[0.9, 0.1, 0.4], right_foot=[0.06, -0.09, 0.06], left_foot=[-0.06, 0.13, 0.08]),
        g(0.35, pelvis=[0, 0.05, 0.015], hips=2, chest=10, lean=[18, 0], head=[-8, 0], right_hand=[0.06, 0.17, 0.39], left_hand=[-0.17, 0.08, 0.18], tool=[0.0, 0.5, 0.86], right_elbow=[0.8, 0.4, 0.2], right_foot=[0.065, -0.12, 0.05], left_foot=[-0.06, 0.18, 0.04]),
        g(0.4, pelvis=[0, 0.075, -0.105], hips=12, chest=26, lean=[40, 0], head=[-4, -5], right_hand=[0.02, 0.29, 0.10], left_hand=[-0.195, -0.03, 0.14], tool=[0.0, 0.93, -0.36], right_foot=[0.07, -0.15, 0], left_foot=[-0.055, 0.2, 0]),
        g(1.8, pelvis=[0, 0.076, -0.122], hips=13, chest=27, lean=[44, 0], head=[0, -6], right_hand=[0.015, 0.28, 0.055], left_hand=[-0.2, -0.05, 0.135], tool=[0.0, 0.86, -0.5], right_foot=[0.07, -0.15, 0], left_foot=[-0.055, 0.2, 0]),
        g(1.1, pelvis=[0, 0.045, -0.085], hips=2, chest=10, lean=[24, 0], right_hand=[0.10, 0.21, 0.09], left_hand=[-0.155, 0.08, 0.15], tool=[0.1, 0.88, 0.35], right_foot=[0.07, -0.11, 0.004], left_foot=[-0.06, 0.16, 0]),
        g(0.8),
    ]),
    # a long step, the point goes as far as he can reach
    "lunge_cut": ("he coils behind the shield, then a long low step carries the point far out before him", [
        g(0.4, right_hand=[0.195, 0.0, 0.10], tool=[0.1, 0.95, 0.25]),
        g(1.0, pelvis=[0.012, -0.045, -0.092], hips=-34, chest=-48, lean=[9, 3], head=[-8, 14], right_hand=[0.20, -0.13, 0.085], left_hand=[-0.05, 0.13, 0.19], tool=[0.0, 1.0, 0.05], right_elbow=[0.6, -0.9, -0.1], right_foot=[0.075, -0.11, 0]),
        g(0.32, pelvis=[0, 0.05, -0.085], hips=6, chest=22, lean=[22, 0], head=[-14, -6], right_hand=[0.07, 0.28, 0.17], left_hand=[-0.17, 0.04, 0.15], tool=[0.0, 1.0, 0.0], right_foot=[0.07, -0.16, 0.02], left_foot=[-0.055, 0.2, 0.015]),
        g(0.4, pelvis=[0, 0.095, -0.108], hips=18, chest=48, lean=[27, 0], head=[-20, -14], right_hand=[0.04, 0.35, 0.17], left_hand=[-0.2, -0.04, 0.13], tool=[0.0, 1.0, -0.02], right_foot=[0.07, -0.21, 0], left_foot=[-0.05, 0.26, 0], left_elbow=[-0.8, -0.6, -0.3]),
        g(1.3, pelvis=[0, 0.1, -0.11], hips=18, chest=49, lean=[27, 0], head=[-20, -14], right_hand=[0.04, 0.355, 0.17], left_hand=[-0.2, -0.05, 0.13], tool=[0.0, 1.0, -0.02], right_foot=[0.07, -0.21, 0], left_foot=[-0.05, 0.26, 0], left_elbow=[-0.8, -0.6, -0.3]),
        g(1.0, pelvis=[0, 0.045, -0.075], hips=-2, chest=10, lean=[14, 0], right_hand=[0.14, 0.19, 0.13], left_hand=[-0.15, 0.09, 0.155], tool=[0.15, 0.9, 0.4], right_foot=[0.07, -0.12, 0.004], left_foot=[-0.06, 0.17, 0]),
        g(0.8),
    ]),
    # down one way, back the other
    "cross_cut": ("a quick cut down from the right, the wrist turns over, and a second one back up across it: an X in the air", [
        g(0.4, right_hand=[0.2, 0.0, 0.24], tool=[0.4, -0.2, 0.88]),
        g(0.75, pelvis=[0, -0.02, -0.04], hips=-22, chest=-26, lean=[-2, 2], head=[-8, 4], right_hand=[0.18, -0.09, 0.36], left_hand=[-0.10, 0.16, 0.175], tool=[0.35, -0.75, 0.55], right_elbow=[1, -0.6, 0.3]),
        g(0.35, pelvis=[0, 0.03, -0.07], hips=8, chest=14, lean=[15, 0], head=[-4, 2], right_hand=[0.10, 0.27, 0.17], left_hand=[-0.17, 0.06, 0.15], tool=[-0.2, 0.93, -0.1], **STEP),
        g(0.6, pelvis=[-0.008, 0.035, -0.085], hips=22, chest=40, lean=[15, -6], head=[-2, 4], right_hand=[-0.12, 0.16, 0.075], left_hand=[-0.17, 0.03, 0.145], tool=[-0.85, -0.1, -0.4], right_elbow=[0.5, 0.2, -0.6], **STEP),
        g(0.35, pelvis=[0.004, 0.045, -0.075], hips=2, chest=6, lean=[13, -1], head=[-6, 2], right_hand=[0.02, 0.30, 0.16], left_hand=[-0.17, 0.03, 0.15], tool=[-0.3, 0.95, 0.1], right_foot=[0.07, -0.10, 0], left_foot=[-0.06, 0.19, 0]),
        g(0.45, pelvis=[0.016, 0.042, -0.055], hips=-24, chest=-36, lean=[4, 6], head=[-10, -3], right_hand=[0.25, 0.18, 0.31], left_hand=[-0.16, 0.05, 0.155], tool=[0.75, 0.55, 0.4], right_foot=[0.07, -0.10, 0], left_foot=[-0.06, 0.19, 0]),
        g(1.0, pelvis=[0.018, 0.036, -0.05], hips=-29, chest=-46, lean=[0, 7], head=[-10, -5], right_hand=[0.29, 0.04, 0.35], left_hand=[-0.155, 0.07, 0.158], tool=[0.85, -0.2, 0.5], right_foot=[0.07, -0.10, 0], left_foot=[-0.06, 0.18, 0]),
        g(1.0, pelvis=[0.008, 0.015, -0.047], hips=-20, chest=-24, lean=[4, 3], right_hand=[0.24, 0.06, 0.2], left_hand=[-0.13, 0.12, 0.16], tool=[0.55, 0.1, 0.83], left_foot=[-0.06, 0.13, 0.006]),
        g(0.8),
    ]),
    # all his weight into the shield
    "shield_breaker": ("he sinks back behind the shield, drives off the rear foot and slams shoulder and shield forward with his whole weight, and stands braced", [
        g(0.4, pelvis=[0, -0.015, -0.055], chest=0, left_hand=[-0.12, 0.09, 0.17]),
        g(1.0, pelvis=[0.004, -0.045, -0.095], hips=0, chest=16, lean=[4, 0], head=[-8, 0], left_hand=[-0.14, 0.02, 0.165], right_hand=[0.2, 0.05, 0.1], right_foot=[0.075, -0.12, 0], left_foot=[-0.06, 0.07, 0.02]),
        g(0.35, pelvis=[0, 0.03, -0.075], hips=-16, chest=-18, lean=[18, 0], head=[-14, 6], left_hand=[-0.05, 0.27, 0.2], right_hand=[0.21, -0.05, 0.1], right_foot=[0.07, -0.16, 0.012], left_foot=[-0.055, 0.17, 0.02]),
        g(0.45, pelvis=[0, 0.075, -0.09], hips=-26, chest=-44, lean=[26, 0], head=[-18, 10], left_hand=[-0.01, 0.335, 0.21], right_hand=[0.215, -0.09, 0.09], right_foot=[0.07, -0.19, 0], left_foot=[-0.055, 0.21, 0], left_elbow=[-0.7, 0.2, -0.5]),
        g(1.4, pelvis=[0, 0.08, -0.095], hips=-27, chest=-46, lean=[27, 0], head=[-18, 10], left_hand=[-0.005, 0.34, 0.208], right_hand=[0.215, -0.09, 0.09], right_foot=[0.07, -0.19, 0], left_foot=[-0.055, 0.21, 0], left_elbow=[-0.7, 0.2, -0.5]),
        g(1.0, pelvis=[0, 0.035, -0.07], hips=-20, chest=-26, lean=[14, 0], left_hand=[-0.06, 0.24, 0.185], right_hand=[0.2, 0.01, 0.1], right_foot=[0.07, -0.11, 0.004], left_foot=[-0.06, 0.15, 0]),
        g(0.8),
    ]),
    # right round the other way, the rim comes out of the turn (SPIN)
    "shield_whirl": ("he turns once right round over his left shoulder and the shield's rim comes flying out of the turn, flat across his front", [
        g(0.5, hips=2, chest=14, left_hand=[-0.08, 0.17, 0.17], right_hand=[0.19, 0.06, 0.11]),
        g(0.9, pelvis=[-0.01, -0.01, -0.085], hips=10, chest=28, lean=[9, -4], head=[-6, -6], left_hand=[0.02, 0.17, 0.165], right_hand=[0.19, 0.04, 0.12], left_elbow=[-0.6, 0.3, -0.6]),
        g(0.45, pelvis=[0, 0.01, -0.065], hips=4, chest=14, lean=[7, 0], left_hand=[-0.05, 0.2, 0.17], right_hand=[0.2, 0.0, 0.12], right_foot=[0.02, 0.0, 0], left_foot=[-0.09, 0.03, 0.04]),
        g(0.45, pelvis=[0, 0.01, -0.055], hips=0, chest=4, lean=[5, -2], left_hand=[-0.16, 0.18, 0.175], right_hand=[0.2, 0.0, 0.12], right_foot=[0.01, 0.0, 0], left_foot=[-0.11, 0.0, 0.05]),
        g(0.45, pelvis=[0, 0.02, -0.06], hips=-6, chest=-6, lean=[8, -3], left_hand=[-0.25, 0.13, 0.18], right_hand=[0.2, 0.0, 0.11], right_foot=[0.04, -0.03, 0], left_foot=[-0.10, 0.07, 0.03], left_elbow=[-1, 0, -0.3]),
        g(0.45, pelvis=[0, 0.035, -0.08], hips=-14, chest=-20, lean=[13, 2], left_hand=[-0.17, 0.27, 0.185], right_hand=[0.205, -0.03, 0.105], right_foot=[0.075, -0.09, 0], left_foot=[-0.07, 0.16, 0], left_elbow=[-1, 0.2, -0.3]),
        g(1.2, pelvis=[0, 0.036, -0.085], hips=-8, chest=2, lean=[12, -4], left_hand=[-0.29, 0.10, 0.18], right_hand=[0.205, -0.02, 0.105], right_foot=[0.075, -0.09, 0], left_foot=[-0.07, 0.16, 0], left_elbow=[-1, 0, -0.3]),
        g(1.0, pelvis=[0, 0.015, -0.058], hips=-12, chest=-4, lean=[8, -1], left_hand=[-0.19, 0.14, 0.17], right_hand=[0.195, 0.05, 0.105], left_foot=[-0.06, 0.12, 0.004]),
        g(0.8),
    ]),
}


def main() -> None:
    poses = json.loads(POSES.read_text())
    timing = {}
    for clip, (words, frames) in CLIPS.items():
        poses[clip] = {"group": "none: written for the shared skeleton (tools/make_combo_moves.py), no pictures", "action_description": words, "frames": [f for _t, f in frames]}
        timing[clip] = [t for t, _f in frames]
        print(clip, len(frames), "frames", round(sum(timing[clip]) / FPS, 2), "s")
    POSES.write_text(json.dumps(poses, indent=1))
    OUT.write_text(json.dumps({"_about": "Made by tools/make_combo_moves.py: how long each frame of a blow's clip lasts, in 1/fps s", "fps": FPS, "clips": timing}, indent=1))


if __name__ == "__main__":
    main()
