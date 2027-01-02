"""The two Daggers (docs/weapons.md): low, loose, never where he was. In and out; the hands work apart from each other. az/el the right blade, az_l/el_l the left one."""
from weapon_moves import but, clip, dashes, mix, q, stance

LONG = 0.41
FEET = dict(rf=(0.08, -0.10, 0), lf=(-0.06, 0.12, 0))
G = q(1.0, (0.16, 0.13, 0.13), (-0.10, 0.20, 0.145), yaw=-26, hips=-20, lean=(17, 0), head=(-14, 9), pel=(0, 0, -0.10), az=-22, el=24, az_l=34, el_l=10, **FEET)
H = q(1.0, (0.05, 0.19, 0.20), (-0.04, 0.20, 0.17), yaw=-8, hips=-12, lean=(10, 0), pel=(0, -0.01, -0.105), az=-58, el=34, az_l=56, el_l=30, rf=(0.085, -0.11, 0), lf=(-0.07, 0.12, 0))
BACK = q(1.0, (0.09, 0.10, 0.03), (-0.09, 0.10, 0.03), yaw=-10, lean=(4, 0), pel=(0, 0, -0.04), az=-40, el=-40, az_l=40, el_l=-40, **FEET)
c = lambda frames, words="", **k: clip(frames, words, long=LONG, hold="pair", **k)


def cuts(wind, blow, after, t=(0.2, 0.4, 0.28, 0.4, 0.5, 0.3)):
    """0 guard, 1 wound up, 2 on the way, 3 THE CUT, 4 carried on, 5 guard."""
    g = G[1]
    return [(t[0], g), (t[1], wind[1]), (t[2], mix(wind[1], blow[1], 0.55)), (t[3] * 0.6, blow[1]), (t[3], after[1]), (t[4], mix(after[1], g, 0.7)), (t[5], g)]


S = dict(rf=(0.08, -0.12, 0), lf=(-0.06, 0.17, 0))
R_BACK = q(1, (0.21, -0.01, 0.17), (-0.07, 0.19, 0.15), yaw=-46, hips=-28, lean=(12, 2), pel=(0, -0.01, -0.10), az=70, el=12, az_l=30, el_l=10, **FEET)
R_CUT = q(1, (0.05, 0.29, 0.15), (-0.13, 0.10, 0.15), yaw=14, hips=10, lean=(22, 0), pel=(0, 0.045, -0.11), az=10, el=2, az_l=36, el_l=10, **S)
R_OUT = q(1, (-0.10, 0.22, 0.14), (-0.15, 0.06, 0.16), yaw=44, hips=26, lean=(17, -4), pel=(0, 0.045, -0.105), az=-70, el=0, az_l=40, el_l=16, **S)
L_BACK = q(1, (0.12, 0.14, 0.14), (-0.20, 0.03, 0.17), yaw=26, hips=12, lean=(12, -2), pel=(0, 0, -0.10), az=-20, el=20, az_l=-70, el_l=10, **FEET)
L_CUT = q(1, (0.14, 0.07, 0.14), (-0.02, 0.30, 0.15), yaw=-34, hips=-16, lean=(22, 0), pel=(0, 0.045, -0.11), az=-20, el=20, az_l=-8, el_l=2, **S)
L_OUT = q(1, (0.16, 0.04, 0.14), (0.11, 0.22, 0.14), yaw=-56, hips=-30, lean=(17, 4), pel=(0, 0.045, -0.105), az=-20, el=20, az_l=72, el_l=2, **S)
WIDE = q(1, (0.24, 0.02, 0.19), (-0.24, 0.05, 0.19), yaw=-4, hips=-6, lean=(4, 0), pel=(0, -0.01, -0.09), az=60, el=20, az_l=-60, el_l=20, **FEET)
CROSS = q(1, (-0.03, 0.27, 0.17), (0.03, 0.28, 0.15), yaw=4, hips=2, lean=(26, 0), pel=(0, 0.06, -0.12), az=-38, el=6, az_l=38, el_l=4, **S)
STAB = q(1, (0.03, 0.34, 0.16), (-0.13, 0.08, 0.16), yaw=38, hips=24, lean=(24, 0), head=(-14, -10), pel=(0, 0.07, -0.105), az=0, el=0, az_l=40, el_l=16, rf=(0.08, -0.14, 0), lf=(-0.055, 0.21, 0))
AXIS = lambda t, y: q(t, (0.26, 0.08, 0.16), (-0.26, 0.06, 0.15), yaw=y, hips=y, lean=(8, 0), pel=(0, 0, -0.085), az=78, el=2, az_l=-78, el_l=2, rf=(0.06, -0.04, 0.02), lf=(-0.05, 0.05, 0.02))

CLIPS = {k: v | {"hold": "pair"} for k, v in stance("dagger", G, H, long=LONG, draw_from=BACK).items()} | {
    "dagger_cut_r": c(cuts(R_BACK, R_CUT, R_OUT), "the right, across"),
    "dagger_cut_l": c(cuts(L_BACK, L_CUT, L_OUT), "the left, across"),
    "dagger_scissors": c(cuts(WIDE, CROSS, but(CROSS, 1, rh=[-0.09, 0.20, 0.13], lh=[0.09, 0.21, 0.13], az=-70, az_l=70), t=(0.2, 0.5, 0.28, 0.5, 0.6, 0.35)), "both at once, from outside in"),
    "dagger_stab": c(cuts(but(R_BACK, 1, rh=[0.19, -0.05, 0.14], az=6, el=4), STAB, but(STAB, 1), t=(0.2, 0.5, 0.26, 0.7, 0.6, 0.35)), "point first, the whole body long"),
    "dagger_twin": c([but(G, 0.2), but(WIDE, 0.5, rh=[0.13, 0.02, 0.36], lh=[-0.13, 0.03, 0.36], az=0, el=60, az_l=0, el_l=60, pel=[0, -0.01, -0.06]), (0.28, mix(WIDE[1], CROSS[1], 0.5)), but(CROSS, 0.5, rh=[0.07, 0.28, 0.06], lh=[-0.07, 0.28, 0.06], az=-4, el=-30, az_l=4, el_l=-30, lean=[32, 0]),
                      but(CROSS, 0.7, rh=[0.07, 0.27, 0.05], lh=[-0.07, 0.27, 0.05], az=-4, el=-32, az_l=4, el_l=-32, lean=[32, 0]), but(G, 0.5), but(G, 0.3)], "both, from above"),
    "crosscut": c([but(G, 0.25), but(R_BACK, 0.6), (0.3, mix(R_BACK[1], R_CUT[1], 0.6)), but(R_CUT, 0.25), (0.35, mix(R_OUT[1], L_BACK[1], 0.5)), (0.28, mix(L_BACK[1], L_CUT[1], 0.6)), but(L_CUT, 0.25), but(L_OUT, 0.8), but(G, 0.6), but(G, 0.35)], "right, left, a cross in the air"),
    "tendon_slash": c(cuts(but(L_BACK, 1, pel=[0, 0, -0.145], lean=[20, -4], rh=[0.15, 0.10, 0.10]), but(L_CUT, 1, lh=[-0.02, 0.31, -0.02], pel=[0, 0.05, -0.165], lean=[40, 0], az_l=-8, el_l=-6), but(L_OUT, 1, lh=[0.13, 0.22, 0.0], pel=[0, 0.05, -0.155], lean=[32, 4], el_l=-4), t=(0.25, 0.7, 0.3, 0.6, 0.7, 0.4)),
                           "nearly lying on the ground, behind the knee"),
    "whirling_blades": c([but(G, 0.25), but(R_BACK, 0.5), AXIS(0.38, 10), AXIS(0.34, 0), AXIS(0.34, 10), AXIS(0.34, 0), AXIS(0.34, 10), AXIS(0.38, 0), but(R_OUT, 0.7), but(G, 0.5), but(G, 0.3)], "both arms out, and round", spin=[1.7, 7.4, 1]),
    "silent_execution": c([but(G, 0.3), but(R_BACK, 0.8, rh=[0.15, -0.08, 0.22], az=0, el=14, pel=[0, -0.03, -0.14], lean=[14, 2], yaw=-54), but(R_BACK, 1.5, rh=[0.15, -0.10, 0.23], az=0, el=10, pel=[0, -0.04, -0.155], lean=[16, 2], yaw=-58), (0.28, mix(R_BACK[1], STAB[1], 0.6)),
                           but(STAB, 0.4, rh=[0.02, 0.365, 0.19], pel=[0, 0.09, -0.095], lean=[28, 0], el=8), but(STAB, 1.3, rh=[0.02, 0.36, 0.185], pel=[0, 0.09, -0.10], lean=[28, 0], el=8), but(G, 0.9, pel=[0, 0.02, -0.11]), but(G, 0.5)], "no sound, no hurry; then one thrust, up under the ribs"),
    "shadowstep": c(dashes(G, reach=0.20, lift=0.0, lean=34, arms=but(G, 1, rh=[0.17, -0.04, 0.10], lh=[-0.17, -0.02, 0.10], az=160, el=10, az_l=-160, el_l=10), t=(0.2, 0.3, 0.3, 0.5, 0.3, 0.55, 0.55, 0.35)), "blades back, head down, gone"),
    "acrobats_escape": c(dashes(G, reach=0.13, lift=0.13, lean=6, back=True, arms=WIDE, t=(0.25, 0.45, 0.4, 0.8, 0.45, 0.7, 0.6, 0.4)), "up and away, arms wide, and down like a cat"),
    "elusive_guard": c([but(G, 0.3), but(H, 0.6), q(0.5, (-0.03, 0.18, 0.21), (0.03, 0.19, 0.18), yaw=10, lean=(14, -6), pel=(-0.02, 0, -0.13), az=-60, el=40, az_l=60, el_l=36, **FEET), q(0.5, (-0.02, 0.18, 0.21), (0.03, 0.19, 0.18), yaw=-22, lean=(14, 7), pel=(0.02, 0, -0.13), az=-60, el=40, az_l=60, el_l=36, **FEET),
                        but(H, 1.3, pel=[0, 0, -0.12]), but(G, 0.6), but(G, 0.4)], "blades crossed, he sways left, right, and smiles"),
    "assassins_focus": c([but(G, 0.3), q(0.7, (0.06, 0.18, 0.22), (-0.06, 0.18, 0.20), yaw=-4, lean=(6, 0), head=(8, 0), pel=(0, 0, -0.07), az=-50, el=50, az_l=50, el_l=50, **FEET), q(0.5, (0.015, 0.20, 0.23), (-0.02, 0.20, 0.215), yaw=0, lean=(6, 0), head=(10, 0), pel=(0, 0, -0.07), az=-40, el=60, az_l=40, el_l=60, **FEET),
                          q(1.6, (0.07, 0.19, 0.20), (-0.07, 0.19, 0.20), yaw=-6, lean=(9, 0), head=(4, 0), pel=(0, 0, -0.085), az=-60, el=44, az_l=60, el_l=44, **FEET), but(G, 0.6), but(G, 0.4)], "one blade drawn along the other, slowly"),
}
