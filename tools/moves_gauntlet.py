"""The Gauntlets (docs/weapons.md): hands up, chin down, always moving. The hip throws the fist; it is back at the chin before they have seen it. (az, el aren't used: the
gauntlets sit on his hands and go with the forearms.)"""
from weapon_moves import but, clip, dashes, mix, q, stance

FEET = dict(rf=(0.075, -0.09, 0), lf=(-0.055, 0.10, 0))
G = q(1.0, (0.085, 0.125, 0.215), (-0.05, 0.19, 0.225), yaw=-28, hips=-22, lean=(11, 0), head=(-4, 10), pel=(0, 0, -0.07), re=[0.6, -0.3, -0.9], le=[-0.7, -0.1, -0.9], **FEET)
H = q(1.0, (0.045, 0.145, 0.27), (-0.045, 0.16, 0.275), yaw=-14, hips=-16, lean=(15, 0), head=(6, 4), pel=(0, -0.01, -0.095), re=[0.4, 0.2, -1], le=[-0.4, 0.2, -1], rf=(0.08, -0.10, 0), lf=(-0.065, 0.11, 0))
BACK = q(1.0, (0.10, 0.14, 0.12), (-0.06, 0.16, 0.14), yaw=-10, lean=(3, 0), pel=(0, 0, -0.03), **FEET)
STRAIGHT = q(1, (0.01, 0.34, 0.235), (-0.08, 0.10, 0.225), yaw=46, hips=30, lean=(20, 0), head=(-12, -12), pel=(0, 0.05, -0.08), re=[0.8, -0.2, -0.4], le=[-0.7, -0.2, -0.9], rf=(0.065, -0.07, 0.01), lf=(-0.055, 0.14, 0))
JAB = q(1, (0.085, 0.10, 0.22), (-0.01, 0.345, 0.24), yaw=-52, hips=-34, lean=(14, 0), head=(-8, 16), pel=(0, 0.035, -0.075), re=[0.6, -0.3, -0.9], le=[-0.8, -0.2, -0.4], rf=(0.075, -0.09, 0), lf=(-0.05, 0.14, 0))
HOOK = q(1, (0.0, 0.27, 0.235), (-0.09, 0.09, 0.22), yaw=58, hips=40, lean=(12, -5), head=(-6, -12), pel=(-0.006, 0.03, -0.08), re=[1, 0.3, 0.15], le=[-0.7, -0.2, -0.9], rf=(0.05, -0.03, 0.01), lf=(-0.06, 0.12, 0))
COCK = q(1, (0.15, -0.06, 0.19), (-0.03, 0.20, 0.23), yaw=-52, hips=-32, lean=(7, 2), head=(-4, 16), pel=(0.006, -0.03, -0.09), re=[0.7, -0.9, -0.2], le=[-0.7, -0.1, -0.9], rf=(0.08, -0.11, 0), lf=(-0.055, 0.10, 0))
COIL = q(1, (0.06, 0.13, 0.22), (-0.15, 0.03, 0.18), yaw=24, hips=12, lean=(9, -2), pel=(-0.005, -0.01, -0.085), re=[0.6, -0.2, -0.9], le=[-0.7, -0.9, -0.2], **FEET)


def punch(wind, blow, t=(0.25, 0.45, 0.3, 0.6, 0.6, 0.35), go=0.55):
    """0 guard, 1 wound up, 2 on the way, 3 THE BLOW, 4 a moment, 5 back, 6 guard."""
    g, w, b = G[1], wind[1], blow[1]
    return [(t[0], g), (t[1], w), (t[2], mix(w, b, go)), (t[3] * 0.5, b), (t[3], mix(b, g, 0.08)), (t[4], mix(b, g, 0.75)), (t[5], g)]


def flurry(n=7):
    """Left, right, left ... each fist on the way out while the other comes home. Frame 2 + i is the i-th blow."""
    out = [but(G, 0.3), but(COCK, 0.8)]
    for i in range(n):
        b = (JAB if i % 2 == 0 else STRAIGHT)[1]
        other = (STRAIGHT if i % 2 == 0 else JAB)[1]
        f = mix(b, other, 0.12)
        f["pelvis"] = [0, 0.02 + 0.005 * i, -0.085]
        h = "left_hand" if i % 2 == 0 else "right_hand"
        f[h] = [f[h][0] + (0.03 if i % 3 == 0 else -0.02 if i % 3 == 1 else 0), b[h][1], 0.20 + 0.03 * (i % 3)]
        out.append((0.38, f))
    return out + [but(COCK, 0.9, pel=[0.005, -0.02, -0.12]), (0.3, mix(COCK[1], STRAIGHT[1], 0.6)), but(STRAIGHT, 0.4, rh=[0.0, 0.365, 0.225], lean=[28, 0], pel=[0, 0.08, -0.10], lf=[-0.055, 0.22, 0], rf=[0.07, -0.12, 0]),
                  but(STRAIGHT, 1.5, rh=[0.0, 0.36, 0.22], lean=[28, 0], pel=[0, 0.08, -0.105], lf=[-0.055, 0.22, 0], rf=[0.07, -0.12, 0]), but(G, 0.9, pel=[0, 0.02, -0.09]), but(G, 0.5)]


UP = q(1, (0.03, 0.20, 0.42), (-0.09, 0.09, 0.19), yaw=34, hips=26, lean=(-6, 0), head=(-14, -6), pel=(0, 0.045, 0.015), re=[0.8, 0.4, -0.5], le=[-0.7, -0.3, -0.9], rf=(0.06, -0.05, 0.03), lf=(-0.055, 0.12, 0.01))
LOW = q(1, (0.14, 0.03, 0.03), (-0.04, 0.19, 0.22), yaw=-44, hips=-28, lean=(18, 4), head=(-10, 14), pel=(0.005, -0.01, -0.15), re=[0.7, -0.8, -0.1], le=[-0.7, -0.1, -0.9], rf=(0.085, -0.11, 0), lf=(-0.065, 0.11, 0))
ROUND = lambda t, r, l, y=0.0: q(t, r, l, yaw=y, hips=y * 0.5, lean=(8, 0), pel=(0, 0, -0.07), re=[1, 0, 0], le=[-1, 0, 0], rf=(0.07, -0.05, 0.015), lf=(-0.06, 0.06, 0.015))

CLIPS = stance("fist", G, H, long=0.1, draw_from=BACK) | {
    "fist_jab": clip(punch(COIL, JAB, t=(0.2, 0.3, 0.25, 0.45, 0.45, 0.25)), "the left, straight out and home"),
    "fist_cross": clip(punch(COCK, STRAIGHT, t=(0.2, 0.35, 0.25, 0.5, 0.5, 0.3)), "the right, with the hip behind it"),
    "fist_hook": clip(punch(but(COCK, 1, rh=[0.19, 0.02, 0.21]), HOOK, t=(0.2, 0.4, 0.28, 0.6, 0.6, 0.3)), "round and short, elbow high"),
    "fist_body": clip(punch(LOW, but(STRAIGHT, 1, rh=[0.02, 0.31, 0.11], lean=[26, 0], pel=[0, 0.05, -0.14]), t=(0.2, 0.5, 0.28, 0.6, 0.6, 0.35)), "low, into the ribs"),
    "fist_hammer": clip(punch(q(1, (0.10, 0.0, 0.40), (-0.04, 0.19, 0.23), yaw=-26, lean=(-4, 0), pel=(0, -0.02, -0.05), re=[0.9, -0.2, 0.3], le=[-0.7, -0.1, -0.9], **FEET), q(1, (0.03, 0.29, 0.10), (-0.10, 0.08, 0.20), yaw=26, hips=16, lean=(30, 0), pel=(0, 0.05, -0.11), le=[-0.7, -0.3, -0.9], rf=(0.07, -0.10, 0), lf=(-0.06, 0.16, 0)),
                              t=(0.25, 0.7, 0.3, 0.8, 0.7, 0.35)), "from over his head, like on an anvil"),
    "hammer_fist": clip(punch(but(COCK, 1, rh=[0.16, -0.10, 0.20], pel=[0.01, -0.05, -0.115], yaw=-64), but(STRAIGHT, 1, rh=[0.0, 0.365, 0.225], lean=[26, 0], pel=[0, 0.085, -0.095], lf=[-0.055, 0.22, 0], rf=[0.07, -0.13, 0]), t=(0.3, 1.0, 0.3, 1.0, 0.8, 0.4)),
                        "he winds up till his back cracks, one step, and all of him is in that fist"),
    "rising_knuckle": clip(punch(but(LOW, 1, pel=[0.008, -0.01, -0.165]), UP, t=(0.3, 0.9, 0.32, 1.0, 0.8, 0.4)), "down on his heels, and up through the chin to his toes"),
    "cyclone_fists": clip([but(G, 0.3), but(COCK, 0.6), ROUND(0.45, (0.27, 0.12, 0.20), (-0.20, -0.06, 0.20), 10), ROUND(0.42, (0.28, 0.08, 0.21), (-0.25, 0.10, 0.20), 20), ROUND(0.42, (0.26, 0.14, 0.19), (-0.27, 0.06, 0.21), -6), ROUND(0.42, (0.28, 0.07, 0.21), (-0.25, 0.12, 0.19), 14),
                           ROUND(0.45, (0.27, 0.12, 0.20), (-0.24, 0.02, 0.20), 6), but(HOOK, 0.9), but(G, 0.7), but(G, 0.4)], "arms out, once right round, and whoever is there gets one", spin=[1.8, 6.6, 1]),
    "hundred_fists": clip(flurry(), "left right left right, faster than one can count, and then the last one"),
    "rush_step": clip(dashes(G, reach=0.18, lift=0.0, lean=26, arms=H, t=(0.2, 0.35, 0.35, 0.55, 0.35, 0.6, 0.6, 0.4)), "chin down, and he is there"),
    "slip_step": clip(dashes(G, reach=0.15, lift=0.0, lean=8, back=True, arms=H, t=(0.2, 0.3, 0.35, 0.5, 0.35, 0.55, 0.55, 0.4)), "out of the line, hands up"),
    "iron_body": clip([but(G, 0.35), q(0.7, (0.02, 0.17, 0.10), (-0.02, 0.19, 0.13), yaw=-6, lean=(20, 0), head=(8, 0), pel=(0, 0, -0.10), rf=(0.10, -0.06, 0), lf=(-0.10, 0.06, 0)),
                       q(0.5, (0.19, 0.08, 0.07), (-0.19, 0.08, 0.07), yaw=0, lean=(-4, 0), head=(-10, 0), pel=(0, 0, -0.10), re=[1, -0.4, 0], le=[-1, -0.4, 0], rf=(0.115, -0.05, 0), lf=(-0.115, 0.05, 0)),
                       q(2.0, (0.185, 0.085, 0.06), (-0.185, 0.085, 0.06), yaw=0, lean=(-3, 0), head=(-10, 0), pel=(0, 0, -0.105), re=[1, -0.4, 0], le=[-1, -0.4, 0], rf=(0.115, -0.05, 0), lf=(-0.115, 0.05, 0)), but(G, 0.8), but(G, 0.4)],
                      "fists crossed, then down to his sides; every muscle he has is a wall"),
    "fighting_rhythm": clip([but(G, 0.3), q(0.45, (0.03, 0.19, 0.20), (-0.05, 0.17, 0.21), yaw=-4, lean=(8, 0), pel=(0, 0, -0.06), **FEET), q(0.35, (0.01, 0.20, 0.205), (-0.005, 0.20, 0.205), yaw=-2, lean=(9, 0), pel=(0, 0, -0.065), **FEET), q(0.45, (0.09, 0.16, 0.20), (-0.09, 0.17, 0.20), yaw=-4, lean=(6, 0), pel=(0, 0, -0.045), **FEET),
                             q(0.35, (0.01, 0.20, 0.205), (-0.005, 0.20, 0.205), yaw=-2, lean=(9, 0), pel=(0, 0, -0.065), **FEET), but(G, 0.5, pel=[0, 0, -0.03], rf=[0.075, -0.07, 0.03], lf=[-0.055, 0.08, 0.02]), but(G, 0.5, pel=[0, 0, -0.085]), but(G, 0.5, pel=[0, 0, -0.035], rf=[0.075, -0.07, 0.02], lf=[-0.055, 0.08, 0.03]), but(G, 0.5)],
                            "fist on fist, twice, and he starts to dance"),
}
