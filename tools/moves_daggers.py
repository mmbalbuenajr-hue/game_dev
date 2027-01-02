"""The two Daggers (docs/arts.md): an assassin's hands. Both blades in the reverse grip, along the forearm: the front one across his face, the rear one low behind him, ready.
Deep in the knees, side on, never still. az/el the right blade, az_l/el_l the left one."""
from weapon_moves import but, clip, legs_of, mix, q, stance

LONG = 0.41
FEET = dict(rf=(0.10, -0.17, 0), lf=(-0.05, 0.17, 0))
#            the rear hand, low            the front hand, before his eyes
G = q(1.0, (0.19, -0.07, 0.085), (-0.05, 0.235, 0.225), yaw=-52, hips=-38, lean=(25, 3), head=(-22, 34), pel=(0.01, -0.01, -0.135), az=148, el=-8, az_l=-98, el_l=6, **FEET)
H = q(1.0, (0.07, 0.20, 0.20), (-0.05, 0.21, 0.23), yaw=-14, hips=-20, lean=(14, 0), head=(-10, 8), pel=(0, -0.02, -0.13), az=62, el=34, az_l=-62, el_l=34, **FEET)
BACK = q(1.0, (0.10, -0.06, 0.05), (-0.10, -0.06, 0.05), yaw=-8, lean=(8, 0), pel=(0, 0, -0.06), az=150, el=-30, az_l=-150, el_l=-30, **FEET)
# running: folded forward, both arms straight back, the blades behind him
RUN = q(1.0, (0.15, -0.20, 0.10), (-0.15, -0.20, 0.10), yaw=0, lean=(44, 0), head=(-38, 0), pel=(0, 0, -0.07), az=168, el=12, az_l=-168, el_l=12, **FEET)
c = lambda frames, words="", **k: clip(frames, words, long=LONG, hold="pair", **k)
g = G[1]


def cuts(wind, blow, after, t=(0.15, 0.35, 0.22, 0.4, 0.45, 0.3)):
    """0 guard, 1 wound up, 2 on the way, 3 THE CUT, 4 carried on, 5 guard."""
    return [(t[0], g), (t[1], wind[1]), (t[2], mix(wind[1], blow[1], 0.55)), (t[3] * 0.6, blow[1]), (t[3], after[1]), (t[4], mix(after[1], g, 0.7)), (t[5], g)]


S = dict(rf=(0.09, -0.20, 0), lf=(-0.05, 0.23, 0))
# the right one: a hook from behind, the blade trailing out of the bottom of his fist
R_BACK = q(1, (0.23, -0.10, 0.19), (-0.07, 0.21, 0.19), yaw=-66, hips=-44, lean=(20, 4), head=(-18, 48), pel=(0.01, -0.03, -0.135), az=120, el=14, az_l=-95, el_l=8, **FEET)
R_CUT = q(1, (0.07, 0.30, 0.20), (-0.17, 0.02, 0.10), yaw=10, hips=6, lean=(28, 0), head=(-24, -4), pel=(0, 0.05, -0.14), az=92, el=4, az_l=-150, el_l=-4, **S)
R_OUT = q(1, (-0.15, 0.20, 0.20), (-0.19, -0.04, 0.09), yaw=54, hips=32, lean=(22, -5), head=(-18, -40), pel=(0, 0.055, -0.13), az=34, el=0, az_l=-160, el_l=-4, **S)
# the left one: back out of the turn
L_BACK = q(1, (0.18, -0.06, 0.09), (-0.23, 0.00, 0.20), yaw=40, hips=20, lean=(20, -4), head=(-18, -30), pel=(-0.01, 0.01, -0.135), az=150, el=-6, az_l=-118, el_l=12, **S)
L_CUT = q(1, (0.19, -0.02, 0.09), (-0.03, 0.31, 0.19), yaw=-34, hips=-18, lean=(28, 0), head=(-24, 20), pel=(0, 0.055, -0.14), az=150, el=-4, az_l=-92, el_l=2, **S)
L_OUT = q(1, (0.20, -0.06, 0.09), (0.15, 0.20, 0.18), yaw=-64, hips=-40, lean=(22, 5), head=(-18, 44), pel=(0, 0.055, -0.13), az=155, el=-4, az_l=-36, el_l=0, **S)
WIDE = q(1, (0.25, 0.0, 0.24), (-0.25, 0.0, 0.24), yaw=-4, hips=-6, lean=(6, 0), pel=(0, -0.01, -0.10), az=100, el=24, az_l=-100, el_l=24, **FEET)
FOLD = q(1, (-0.07, 0.15, 0.20), (0.07, 0.17, 0.17), yaw=-10, hips=-12, lean=(30, 0), head=(-10, 6), pel=(0, -0.02, -0.16), az=-120, el=10, az_l=120, el_l=6, **FEET)
FLING = q(1, (0.25, 0.10, 0.20), (-0.25, 0.10, 0.20), yaw=0, hips=-4, lean=(20, 0), head=(-18, 0), pel=(0, 0.03, -0.14), az=70, el=6, az_l=-70, el_l=6, **S)
OVER = q(1, (0.08, 0.06, 0.40), (-0.08, 0.06, 0.40), yaw=0, hips=-4, lean=(-4, 0), head=(-8, 0), pel=(0, 0.01, -0.02), az=0, el=-60, az_l=0, el_l=-60, rf=(0.08, -0.14, 0.07), lf=(-0.06, 0.06, 0.09))
FANGS = q(1, (0.06, 0.27, 0.09), (-0.06, 0.27, 0.09), yaw=0, hips=0, lean=(40, 0), head=(-26, 0), pel=(0, 0.06, -0.15), az=0, el=-72, az_l=0, el_l=-72, **S)
RIP = q(1, (0.24, 0.10, 0.22), (-0.24, 0.10, 0.22), yaw=0, hips=0, lean=(14, 0), head=(-10, 0), pel=(0, 0.04, -0.12), az=50, el=-10, az_l=-50, el_l=-10, **S)
BALL = lambda t: q(t, (0.11, 0.15, 0.10), (-0.11, 0.15, 0.10), yaw=0, lean=(46, 0), head=(18, 0), pel=(0, 0, -0.07), az=52, el=4, az_l=-52, el_l=4, rf=(0.06, 0.05, 0.10), lf=(-0.06, 0.07, 0.12))
AXIS = lambda t, y: q(t, (0.27, 0.04, 0.18), (-0.27, 0.04, 0.14), yaw=y, hips=y, lean=(12, 0), pel=(0, 0, -0.12), az=100, el=2, az_l=-100, el_l=2, rf=(0.07, -0.07, 0.01), lf=(-0.06, 0.08, 0.01))
LOW = q(1, (0.24, -0.02, 0.10), (-0.20, 0.10, 0.03), yaw=-40, hips=-30, lean=(36, 6), head=(-30, 30), pel=(0.02, 0, -0.19), az=120, el=4, az_l=-70, el_l=-6, rf=(0.10, -0.26, 0), lf=(-0.07, 0.17, 0))
TALL = q(1, (0.05, 0.17, 0.27), (-0.15, 0.02, 0.08), yaw=-12, hips=-10, lean=(-2, 0), head=(14, 0), pel=(0, 0, -0.02), az=-30, el=72, az_l=-165, el_l=-30, rf=(0.06, -0.04, 0), lf=(-0.05, 0.05, 0))

CLIPS = {k: v | {"hold": "pair"} for k, v in stance("dagger", G, H, long=LONG, draw_from=BACK, breathe=0.010).items()}
# he shifts from foot to foot, and the rear blade turns in his fingers
sway = lambda t, x, z, a: but(G, t, pel=[0.01 + x, -0.01, -0.135 + z], rh=[0.19 + x * 0.6, -0.07, 0.085 + z], lh=[-0.05 + x * 0.6, 0.235, 0.225 + z * 1.6], az=148 + a, az_l=-98 - a * 0.3, lean=[25, 3 + x * 160])
CLIPS["dagger_idle"] = c([sway(1, 0, 0, 0), sway(1, 0.008, 0.006, 5), sway(1, 0.012, 0.010, 9), sway(1, 0.006, 0.005, 4), sway(1, -0.004, 0, -2), sway(1, -0.010, 0.006, -6), sway(1, -0.008, 0.008, -4), sway(1, -0.002, 0.003, -1)], loop=True)
CLIPS["dagger_walk"] = c(legs_of("sprint", RUN[1] | {"chest": 0}, 8, bob=0.010, turn=7.0), loop=True, like="sprint")
CLIPS |= {
    "dagger_cut_r": c(cuts(R_BACK, R_CUT, R_OUT), "a hook from behind, the blade out of the bottom of the fist"),
    "dagger_cut_l": c(cuts(L_BACK, L_CUT, L_OUT), "out of the same turn, the other"),
    "dagger_scissors": c([but(G, 0.15), but(FOLD, 0.35), AXIS(0.2, 20), AXIS(0.2, 0), AXIS(0.22, -20), but(FLING, 0.4), but(G, 0.35), but(G, 0.3)], "and once round, both at once", spin=[1.3, 4.6, 1]),
    "dagger_stab": c([but(G, 0.15), but(OVER, 0.4, pel=[0, -0.02, -0.06]), but(OVER, 0.35), but(FANGS, 0.3), but(FANGS, 0.55), but(G, 0.4), but(G, 0.3)], "a hop, and both points down"),
    "dagger_twin": c([but(FANGS, 0.2), but(FANGS, 0.25, pel=[0, 0.05, -0.17]), (0.2, mix(FANGS[1], RIP[1], 0.5)), but(RIP, 0.3), but(RIP, 0.5), but(G, 0.4), but(G, 0.3)], "and torn out again, to both sides"),
    # the eight
    "seven_ravens": c([but(G, 0.15), but(FOLD, 0.55), (0.2, mix(FOLD[1], FLING[1], 0.5)), but(FLING, 0.35), but(FLING, 0.7, rh=[0.27, 0.05, 0.22], lh=[-0.27, 0.05, 0.22]), but(G, 0.45), but(G, 0.3)], "arms folded over his chest; and thrown open"),
    "ravens_home": c([but(G, 0.12), but(FLING, 0.3, lh=[-0.04, 0.33, 0.24], rh=[0.20, -0.06, 0.10]), (0.3, mix(FLING[1], FOLD[1], 0.5)), but(FOLD, 0.35, pel=[0, 0, -0.12], lean=[10, 0]), but(FOLD, 0.6, pel=[0, 0, -0.10], lean=[4, 0], head=[6, 0]), but(G, 0.45), but(G, 0.3)], "one hand out, and drawn to his chest"),
    "between_heartbeats": c([but(G, 0.2), but(LOW, 0.5), but(LOW, 1.3), but(LOW, 1.3, yaw=40, hips=20, lh=[-0.24, -0.02, 0.10], rh=[0.20, 0.12, 0.03]), but(LOW, 1.3), but(LOW, 1.3, yaw=40, hips=20, lh=[-0.24, -0.02, 0.10], rh=[0.20, 0.12, 0.03]), but(LOW, 1.5), (0.6, mix(LOW[1], g, 0.6)), but(G, 0.4)], "gone; and there again, one knee nearly on the ground, his back to them"),
    "razor_wheel": c([but(G, 0.15), but(FOLD, 0.35), BALL(0.6)] + [BALL(1.0) for _ in range(6)] + [but(LOW, 0.5), (0.5, mix(LOW[1], g, 0.5)), but(G, 0.35)], "over his own head, blades out, again and again"),
    "last_breath": c([but(G, 0.25), but(TALL, 0.6), but(TALL, 0.9), but(TALL, 1.1, rh=[0.03, 0.18, 0.28], head=[20, 0]), but(TALL, 0.3, rh=[0.17, 0.03, 0.10], az=160, el=-40), but(TALL, 1.1, rh=[0.17, 0.02, 0.09], az=165, el=-42, head=[22, 0]), but(G, 0.5), but(G, 0.3)], "he stands up straight, looks at the blade, and lets it drop"),
    "shadow_left": c([but(G, 0.15), (0.25, mix(g, RUN[1], 0.6)), but(RUN, 0.4, rf=[0.07, -0.24, 0.05], lf=[-0.06, 0.20, 0.05], pel=[0, 0, -0.08]), but(RUN, 0.6, rf=[0.07, -0.22, 0.09], lf=[-0.06, 0.24, 0.07], pel=[0, 0.02, -0.06]), but(LOW, 0.5), (0.5, mix(LOW[1], g, 0.6)), but(G, 0.3)], "folded forward and away, and part of him stays"),
    "trade_places": c([but(H, 0.15), but(FOLD, 0.3), but(FOLD, 0.35), but(LOW, 0.5), (0.5, mix(LOW[1], g, 0.6)), but(G, 0.3)], "arms crossed, and he is the other one"),
    "at_your_back": c([but(G, 0.15), but(FOLD, 0.35), but(OVER, 0.4, rh=[0.16, 0.16, 0.30], lh=[-0.16, 0.16, 0.30], az=-70, el=6, az_l=70, el_l=6, pel=[0, 0.02, -0.04]), but(H, 0.9, rh=[-0.02, 0.25, 0.24], lh=[0.02, 0.26, 0.22], az=-80, el=8, az_l=80, el_l=8), but(G, 0.4), but(G, 0.3)], "there, and both blades at the throat"),
    "night_jar": c([but(G, 0.15), but(TALL, 0.5, rh=[0.21, -0.08, 0.34], az=170, el=10, yaw=-50), but(R_CUT, 0.3, rh=[0.05, 0.28, 0.28]), but(R_OUT, 0.5, rh=[-0.08, 0.26, 0.12], lean=[30, 0]), but(G, 0.45), but(G, 0.3)], "a small jar, underhand, and it breaks"),
    "three_of_me": c([but(G, 0.2), but(FOLD, 0.5), but(FOLD, 0.9, pel=[0, -0.02, -0.18]), but(FLING, 0.35, pel=[0, 0, -0.10]), but(FLING, 0.7, pel=[0, 0, -0.10], rh=[0.27, 0.02, 0.24], lh=[-0.27, 0.02, 0.24]), but(G, 0.5), but(G, 0.3)], "he folds up; and opens, and there are three"),
}
