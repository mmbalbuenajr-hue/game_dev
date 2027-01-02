"""The Staff (docs/weapons.md): slow, upright, sure. The right hand has the staff, the left one shapes what comes out of it."""
from weapon_moves import but, clip, dashes, q, stance, swing

LONG = 0.80
FEET = dict(rf=(0.075, -0.07, 0), lf=(-0.06, 0.10, 0))
G = q(1.0, (0.185, 0.10, 0.155), (-0.10, 0.17, 0.10), yaw=-20, hips=-14, lean=(3, 0), head=(-4, 6), pel=(0, 0, -0.04), az=30, el=80, **FEET)
H = q(1.0, (0.06, 0.19, 0.17), (-0.06, 0.19, 0.21), yaw=-8, hips=-8, lean=(5, 0), pel=(0, -0.01, -0.07), az=-78, el=22, rf=(0.085, -0.10, 0), lf=(-0.07, 0.12, 0))
BACK = q(1.0, (0.13, -0.02, 0.27), (-0.14, 0.08, 0.05), yaw=-22, lean=(2, 0), pel=(0, 0, -0.03), az=140, el=60, re=[0.9, -0.6, 0.3])


def cast(gather, let, hold=1.1, t=(0.4, 0.7, 0.4, 0.35, 1.1, 0.9, 0.6)):
    """0 guard, 1 on the way, 2 gathers it (`hold`), 3 goes, 4 IT COMES OUT, 5 stays, 6 back, 7 guard. gather, let: frames."""
    from weapon_moves import mix
    g, a, b = G[1], gather[1], let[1]
    return [(t[0], g), (t[1], mix(g, a, 0.7)), (hold, a), (t[2], mix(a, b, 0.55)), (t[3], b), (t[4], mix(b, a, 0.04)), (t[5], mix(b, g, 0.6)), (t[6], g)]


DRAWN = q(1, (0.20, -0.04, 0.20), (-0.06, 0.20, 0.20), yaw=-42, hips=-26, lean=(0, 2), head=(-4, 14), pel=(0, -0.03, -0.06), az=40, el=58, re=[0.8, -0.8, 0.1], **FEET)
FORTH = q(1, (0.07, 0.27, 0.21), (-0.16, 0.06, 0.16), yaw=18, hips=8, lean=(17, 0), head=(-10, -4), pel=(0, 0.05, -0.07), az=2, el=14, rf=(0.075, -0.12, 0), lf=(-0.06, 0.18, 0))
HIGH = q(1, (0.12, 0.05, 0.40), (-0.12, 0.10, 0.34), yaw=-8, hips=-6, lean=(-7, 0), head=(-16, 0), pel=(0, 0, -0.02), az=20, el=82, re=[0.9, 0, 0.3], le=[-0.9, 0, 0.2], **FEET)
DOWN = q(1, (0.10, 0.22, 0.13), (-0.12, 0.17, 0.02), yaw=4, hips=2, lean=(20, 0), head=(-6, 0), pel=(0, 0.02, -0.11), az=4, el=66, rf=(0.085, -0.11, 0), lf=(-0.07, 0.14, 0))

CLIPS = stance("staff", G, H, long=LONG, draw_from=BACK) | {
    "staff_bolt_1": clip(cast(DRAWN, FORTH, hold=0.5, t=(0.35, 0.5, 0.35, 0.32, 0.7, 0.7, 0.45)), "drawn back to the shoulder and pointed", long=LONG),
    "staff_bolt_2": clip(cast(q(1, (-0.02, 0.16, 0.22), (-0.15, 0.10, 0.16), yaw=26, hips=12, lean=(2, -2), pel=(0, -0.01, -0.06), az=-62, el=46, **FEET), q(1, (0.10, 0.27, 0.20), (-0.14, 0.05, 0.14), yaw=4, hips=2, lean=(15, 0), pel=(0, 0.045, -0.07), az=6, el=12, rf=(0.075, -0.12, 0), lf=(-0.06, 0.17, 0)),
                              hold=0.45, t=(0.3, 0.5, 0.35, 0.32, 0.7, 0.7, 0.45)), "over the left shoulder, and again", long=LONG),
    "staff_bolt_3": clip(cast(HIGH, FORTH, hold=0.8, t=(0.35, 0.6, 0.4, 0.32, 0.9, 0.8, 0.5)), "from high over his head", long=LONG),
    "staff_sweep": clip(swing(G, (110, 30, 0.15, 0.17), [(58, 8, 0.19, 0.15), (2, -4, 0.21, 0.12), (-52, 0, 0.19, 0.12)], (-88, 12, 0.16, 0.14), hold=0.7, lean=12), "the wood itself, round before him, to get room", two=-0.16, long=LONG),
    "staff_knock": clip(cast(HIGH, DOWN, hold=0.7, t=(0.35, 0.6, 0.35, 0.3, 1.0, 0.8, 0.5)), "the foot of the staff knocked on the ground", long=LONG),
    "arcane_lance": clip(cast(but(DRAWN, 1, rh=[0.20, -0.07, 0.22], lh=[-0.02, 0.24, 0.23], yaw=-54, el=40), but(FORTH, 1, rh=[0.05, 0.31, 0.215], yaw=32, lean=[22, 0]), hold=1.4, t=(0.4, 0.8, 0.34, 0.34, 1.2, 0.9, 0.6)), "the left hand aims, the right one throws the whole staff after it", long=LONG),
    "runic_eruption": clip(cast(HIGH, DOWN, hold=1.0, t=(0.4, 0.8, 0.35, 0.3, 1.4, 1.0, 0.6)), "raised, and the foot struck into the ground: far off it answers", long=LONG),
    "binding_sigil": clip([
        but(G, 0.4), q(0.8, (0.12, 0.20, 0.25), (-0.13, 0.14, 0.12), yaw=-6, lean=(4, 0), pel=(0, 0, -0.05), az=-40, el=46, **FEET), q(0.5, (0.02, 0.24, 0.22), (-0.14, 0.12, 0.12), yaw=14, lean=(8, 0), pel=(0, 0.01, -0.06), az=-60, el=18, **FEET),
        q(0.5, (0.08, 0.25, 0.14), (-0.14, 0.12, 0.13), yaw=4, lean=(12, 0), pel=(0, 0.01, -0.075), az=0, el=-4, **FEET), q(0.5, (0.19, 0.19, 0.17), (-0.14, 0.14, 0.15), yaw=-20, lean=(8, 0), pel=(0, 0.01, -0.07), az=58, el=18, **FEET),
        q(0.5, (0.14, 0.18, 0.28), (-0.10, 0.18, 0.20), yaw=-10, lean=(2, 0), pel=(0, 0.01, -0.05), az=20, el=56, **FEET), q(1.1, (0.09, 0.26, 0.20), (-0.09, 0.25, 0.20), yaw=-2, lean=(14, 0), pel=(0, 0.04, -0.07), az=4, el=22, lf=(-0.06, 0.16, 0), rf=(0.075, -0.1, 0)), but(G, 0.9), but(G, 0.5)],
        "he writes a ring in the air and pushes it away from him", long=LONG),
    "astral_descent": clip([
        but(G, 0.5), q(0.9, (0.15, 0.10, 0.26), (-0.13, 0.13, 0.16), yaw=-14, lean=(0, 0), head=(-10, 0), pel=(0, 0, -0.03), az=30, el=78, **FEET), q(1.4, (0.13, 0.04, 0.40), (-0.14, 0.06, 0.36), yaw=-6, lean=(-9, 0), head=(-22, 0), pel=(0, 0, -0.01), az=30, el=84, re=[0.9, 0, 0.3], le=[-0.9, 0, 0.2], **FEET),
        q(3.6, (0.12, 0.03, 0.41), (-0.13, 0.05, 0.37), yaw=-4, lean=(-11, 0), head=(-26, 0), pel=(0, 0, 0.0), az=20, el=88, re=[0.9, 0, 0.3], le=[-0.9, 0, 0.2], **FEET), q(0.5, (0.12, 0.16, 0.34), (-0.12, 0.15, 0.30), yaw=-4, lean=(6, 0), head=(-10, 0), pel=(0, 0.01, -0.03), az=10, el=68, **FEET),
        q(0.4, (0.09, 0.27, 0.16), (-0.10, 0.25, 0.12), yaw=0, lean=(24, 0), head=(-10, 0), pel=(0, 0.04, -0.10), az=2, el=6, rf=(0.085, -0.13, 0), lf=(-0.07, 0.17, 0)), q(2.0, (0.09, 0.265, 0.14), (-0.10, 0.245, 0.10), yaw=0, lean=(26, 0), head=(-10, 0), pel=(0, 0.04, -0.11), az=2, el=2, rf=(0.085, -0.13, 0), lf=(-0.07, 0.17, 0)),
        but(G, 1.1), but(G, 0.6)], "both hands to the sky, and he waits till it has heard him; then he pulls it down", long=LONG),
    "rift_step": clip([
        but(G, 0.3), q(0.7, (0.12, 0.17, 0.16), (-0.08, 0.20, 0.16), yaw=-4, lean=(16, 0), head=(4, 0), pel=(0, 0, -0.11), az=10, el=78, **FEET), q(0.5, (0.11, 0.18, 0.17), (-0.07, 0.20, 0.17), yaw=0, lean=(20, 0), head=(8, 0), pel=(0, 0, -0.13), az=6, el=84, **FEET),
        q(0.5, (0.17, 0.12, 0.20), (-0.15, 0.13, 0.17), yaw=-10, lean=(0, 0), pel=(0, 0, -0.03), az=30, el=74, **FEET), but(G, 0.9, pel=[0, 0, -0.075]), but(G, 0.5)], "he folds himself together, and isn't there any more", long=LONG),
    "arcane_drift": clip([
        but(G, 0.3), but(G, 0.5, pel=[0, 0.01, -0.07], lean=[12, 0]), q(0.6, (0.18, -0.02, 0.18), (-0.17, 0.08, 0.15), yaw=-18, lean=(20, 0), head=(-14, 0), pel=(0, 0.02, 0.0), az=150, el=30, rf=(0.06, -0.13, 0.05), lf=(-0.05, 0.02, 0.07)),
        q(1.3, (0.185, -0.03, 0.19), (-0.18, 0.06, 0.17), yaw=-18, lean=(22, 0), head=(-16, 0), pel=(0, 0.02, 0.02), az=155, el=24, rf=(0.06, -0.14, 0.075), lf=(-0.05, -0.01, 0.085)), q(0.6, (0.185, 0.03, 0.17), (-0.15, 0.12, 0.14), yaw=-18, lean=(10, 0), pel=(0, 0.01, -0.02), az=100, el=50, rf=(0.07, -0.08, 0.02), lf=(-0.055, 0.10, 0.02)),
        but(G, 0.8, pel=[0, 0, -0.075]), but(G, 0.5)], "his feet leave the ground by a hand's width and he glides", long=LONG),
    "arcane_ward": clip([
        but(G, 0.4), q(0.7, (0.16, 0.12, 0.20), (-0.03, 0.18, 0.20), yaw=-14, lean=(4, 0), head=(2, 0), pel=(0, 0, -0.06), az=20, el=82, **FEET), q(0.7, (0.10, 0.17, 0.22), (-0.06, 0.18, 0.24), yaw=-4, lean=(2, 0), pel=(0, 0, -0.05), az=0, el=88, **FEET),
        q(0.6, (0.19, 0.12, 0.20), (-0.20, 0.10, 0.20), yaw=-6, lean=(-4, 0), head=(-6, 0), pel=(0, 0, -0.03), az=40, el=80, rf=(0.09, -0.06, 0), lf=(-0.09, 0.07, 0)), q(1.5, (0.195, 0.11, 0.20), (-0.205, 0.09, 0.21), yaw=-6, lean=(-5, 0), head=(-6, 0), pel=(0, 0, -0.03), az=40, el=80, rf=(0.09, -0.06, 0), lf=(-0.09, 0.07, 0)),
        but(G, 0.9), but(G, 0.5)], "he opens his arms, and the air round him closes", long=LONG),
    "spellweavers_focus": clip([
        but(G, 0.4), q(0.9, (0.10, 0.15, 0.18), (-0.05, 0.17, 0.25), yaw=-4, lean=(6, 0), head=(10, 0), pel=(0, 0, -0.06), az=0, el=86, **FEET), q(2.2, (0.09, 0.15, 0.185), (-0.02, 0.17, 0.27), yaw=-2, lean=(7, 0), head=(12, 0), pel=(0, 0, -0.065), az=0, el=88, **FEET),
        q(1.2, (0.15, 0.12, 0.22), (-0.14, 0.15, 0.22), yaw=-10, lean=(-2, 0), head=(-8, 0), pel=(0, 0, -0.04), az=20, el=82, **FEET), but(G, 0.8), but(G, 0.5)], "his brow against the wood, his lips move", long=LONG),
}
