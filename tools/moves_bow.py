"""The Bow (docs/weapons.md): he stands with his left side to the foe, the left arm is a beam, the back does the work. The bow is in the LEFT hand (az_l, el_l: where it aims);
the right hand has the string while `el` is 90 (BowString draws string and arrow from that), else it hangs free. See tools/weapon_moves.py."""
from weapon_moves import but, clip, dashes, q, stance

FREE, HELD = 0.0, 90.0
FEET = dict(rf=(0.07, -0.10, 0), lf=(-0.05, 0.12, 0))
G = q(1.0, (0.10, 0.11, 0.07), (-0.10, 0.19, 0.06), yaw=-44, hips=-34, lean=(7, 0), head=(-6, 14), pel=(0, 0, -0.06), el=FREE, az_l=-14, el_l=-22, **FEET)
H = q(1.0, (0.12, 0.05, 0.10), (-0.05, 0.20, 0.17), yaw=-30, hips=-24, lean=(3, 0), pel=(0, -0.015, -0.08), el=FREE, az_l=-40, el_l=20, rf=(0.08, -0.11, 0), lf=(-0.06, 0.12, 0))
BACK = q(1.0, (0.12, -0.02, 0.24), (-0.14, 0.08, 0.05), yaw=-20, lean=(2, 0), pel=(0, 0, -0.03), el=FREE, az_l=-30, el_l=-50, re=[0.9, -0.6, 0.3])
ANCHOR = (0.035, 0.03, 0.255)


def shoot(hold=0.9, aim=0.0, up=0.235, yaw=-74, sink=0.0, lean=3, t=(0.35, 0.55, 0.6, 0.28, 0.9, 0.7, 0.5), feet=None, pull=ANCHOR, more=0.0):
    """0 guard, 1 takes an arrow to the string, 2 raises and draws, 3 drawn (`hold`), 4 LETS GO, 5 stays on the aim, 6 lowers, 7 guard."""
    f = feet or dict(rf=(0.075, -0.13, 0), lf=(-0.05, 0.14, 0))
    pz = -0.055 - sink
    nock = q(t[1], (0.0, 0.20, 0.13), (-0.05, 0.245, 0.14), yaw=-50, hips=-40, lean=(7, 0), head=(0, 14), pel=(0, 0, pz), el=HELD, az_l=0, el_l=-12, **f)
    half = q(t[2], (0.02, 0.15, 0.22), (-0.015, 0.325, up), yaw=yaw * 0.85, hips=-46, lean=(lean + 1, 0), pel=(0, 0.004, pz), el=HELD, az_l=0, el_l=aim, re=[0.6, -0.9, 0.4], **f)
    full = q(hold, pull, (-0.01, 0.35, up), yaw=yaw, hips=-50, lean=(lean - 2, 0), head=(-3, 22), pel=(0, -0.006, pz), el=HELD, az_l=0, el_l=aim, re=[0.35, -1, 0.35], **f)
    go = q(t[3], (0.075, -0.085 - more, 0.235), (-0.01, 0.36, up - 0.004), yaw=yaw - 6, hips=-50, lean=(lean - 3, 0), head=(-3, 22), pel=(0, -0.01, pz), el=FREE, az_l=-3, el_l=aim + 4, re=[0.4, -1, 0.2], **f)
    stay = but(go, t[4], lh=[-0.02, 0.35, up - 0.012], rh=[0.10, -0.07, 0.20], el_l=aim - 4, az_l=-8)
    low = q(t[5], (0.11, 0.06, 0.12), (-0.07, 0.25, 0.13), yaw=-54, hips=-40, lean=(5, 0), pel=(0, 0, pz), el=FREE, az_l=-12, el_l=-14, **FEET)
    return [but(G, t[0]), nock, half, full, go, stay, low, but(G, t[6])]


KNEEL = dict(rf=(0.085, -0.17, 0), lf=(-0.065, 0.15, 0))
FLY = q(1.0, (0.02, 0.17, 0.19), (-0.03, 0.30, 0.20), yaw=-58, hips=-40, lean=(5, 0), pel=(0, 0, -0.05), el=FREE, az_l=-4, el_l=-4, **FEET)

CLIPS = stance("bow", G, H, long=0.3, draw_from=BACK) | {
    "bow_quick": clip(shoot(hold=0.35, t=(0.25, 0.45, 0.45, 0.26, 0.5, 0.5, 0.35)), "nock, pull, gone, in one movement"),
    "bow_double": clip(shoot(hold=0.55, t=(0.25, 0.5, 0.5, 0.26, 0.7, 0.6, 0.4), yaw=-78), "two arrows on the string, a hand's width apart"),
    "bow_aimed": clip(shoot(hold=1.6, t=(0.35, 0.6, 0.7, 0.28, 1.0, 0.7, 0.5), sink=0.012), "drawn to the cheek, one breath, and away"),
    "piercing_arrow": clip(shoot(hold=1.5, t=(0.35, 0.6, 0.8, 0.26, 1.2, 0.8, 0.5), sink=0.025, yaw=-80, lean=5, more=0.02), "he leans into the bow till it creaks"),
    "splinter_volley": clip(shoot(hold=1.0, t=(0.3, 0.8, 0.6, 0.28, 0.9, 0.7, 0.5), up=0.215, sink=0.02, lean=5, more=0.02), "a whole fan of arrows between his fingers"),
    "pinning_shot": clip(shoot(hold=1.1, aim=-7, up=0.175, sink=0.075, lean=10, feet=KNEEL, pull=(0.04, 0.03, 0.215)), "down on one knee, and low at their feet"),
    "deadeye": clip(shoot(hold=5.0, t=(0.4, 0.8, 1.2, 0.26, 1.8, 1.0, 0.6), sink=0.04, yaw=-84, lean=2, feet=KNEEL, pull=(0.05, 0.0, 0.258), more=0.045), "he goes still. Draws past the cheek, and waits till there is nothing else in the world"),
    "vaulting_retreat": clip(dashes(G, reach=0.17, lift=0.08, lean=8, back=True, arms=FLY), "a high leap backward, his eyes and the bow on the foe"),
    "windstep": clip(dashes(G, reach=0.18, lift=0.02, lean=16, arms=FLY, t=(0.25, 0.4, 0.4, 0.7, 0.4, 0.7, 0.7, 0.5)), "light as a leaf to the side"),
    "hunters_focus": clip([but(G, 0.4), q(0.8, (0.02, 0.19, 0.20), (-0.06, 0.25, 0.17), yaw=-40, lean=(4, 0), head=(8, 6), pel=(0, 0, -0.055), el=HELD, az_l=-4, el_l=-20, **FEET),
                           q(2.4, (0.03, 0.14, 0.26), (-0.04, 0.29, 0.19), yaw=-52, lean=(2, 0), head=(4, 12), pel=(0, 0, -0.06), el=HELD, az_l=0, el_l=-14, re=[0.7, -0.8, 0.2], **FEET),
                           q(0.7, (0.05, 0.08, 0.27), (-0.02, 0.32, 0.22), yaw=-66, lean=(1, 0), head=(-4, 18), pel=(0, 0, -0.05), el=HELD, az_l=0, el_l=0, re=[0.5, -1, 0.3], **FEET), but(G, 0.9), but(G, 0.5)], "he runs the string through his fingers, and listens"),
    "trailwise": clip([but(G, 0.4), q(0.8, (0.09, 0.19, -0.06), (-0.12, 0.17, 0.05), yaw=-20, lean=(30, 0), head=(4, 0), pel=(0, 0.01, -0.15), el=FREE, az_l=-30, el_l=10, rf=(0.085, -0.16, 0), lf=(-0.07, 0.13, 0)),
                       q(1.8, (0.08, 0.20, -0.075), (-0.12, 0.17, 0.05), yaw=-20, lean=(32, 0), head=(2, 0), pel=(0, 0.01, -0.155), el=FREE, az_l=-30, el_l=10, rf=(0.085, -0.16, 0), lf=(-0.07, 0.13, 0)),
                       q(0.8, (0.11, 0.14, 0.20), (-0.11, 0.17, 0.06), yaw=-26, lean=(4, 0), head=(-10, 6), pel=(0, 0, -0.05), el=FREE, az_l=-20, el_l=-10, **FEET), but(G, 0.8), but(G, 0.5)], "a hand on the ground, he smells the earth on his fingers, and knows where to put his feet"),
}
