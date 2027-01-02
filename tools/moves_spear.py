"""The Spear (docs/weapons.md): the point never leaves the foe. Small, exact movements of the hands; the feet keep the distance. Right hand at the back, left before it."""
from weapon_moves import clip, dashes, p, stance, swing, thrust

TWO, LONG = 0.22, 1.0  # (the left hand is the front one)
G = p(1.0, az=-20, el=1, out=0.075, up=0.135, hz=88, yaw=-42, hips=-28, lean=(7, 1), head=(-7, 14), pel=(0, 0, -0.065), rf=(0.08, -0.10, 0), lf=(-0.06, 0.12, 0))
H = p(1.0, az=-56, el=40, out=0.12, up=0.12, hz=66, yaw=-36, hips=-22, lean=(6, 0), head=(-6, 10), pel=(0, -0.01, -0.08), rf=(0.085, -0.11, 0), lf=(-0.07, 0.12, 0))
BACK = p(1.0, az=150, el=60, out=0.10, up=0.26, hz=60, yaw=-30, hips=-12, lean=(2, 3), pel=(0, 0, -0.03))
c = lambda frames, words="", **k: clip(frames, words, two=TWO, long=LONG, **k)
T = dict(back=(-2, 6, 0.05, 0.12), out=(0, 0, 0.16, 0.16), hz=95, yaw=(-54, -14))

CLIPS = stance("spear", G, H, two=TWO, long=LONG, draw_from=BACK) | {
    "spear_jab_1": c(thrust(G, hold=0.5, lunge=0.05, lean=18, stay=0.5, **T), "the rear hand pushes, the front one only guides"),
    "spear_jab_2": c(thrust(G, hold=0.45, lunge=0.06, lean=18, stay=0.5, back=(3, 12, 0.06, 0.17), out=(0, 6, 0.16, 0.21), hz=92, yaw=(-52, -12)), "at once again, higher"),
    "spear_jab_3": c(thrust(G, hold=0.8, lunge=0.13, lean=27, stay=0.9, back=(-2, 4, 0.06, 0.10), out=(0, -2, 0.18, 0.145), hz=100, yaw=(-58, -4)), "and the third with a long step and his whole back behind it"),
    "spear_swing": c(swing(G, (112, 16, 0.10, 0.14), [(60, 4, 0.14, 0.12), (4, -2, 0.15, 0.11), (-50, 0, 0.14, 0.12)], (-88, 8, 0.12, 0.13), hold=0.8, lean=13), "the shaft swings round before him and keeps them off"),
    "spear_butt": c(swing(p(1, -88, 8, 0.12, 0.13, yaw=34, lean=(8, -3), pel=(0, 0.02, -0.07)), (-100, 20, 0.12, 0.16), [(-50, 8, 0.14, 0.14), (0, 2, 0.15, 0.13), (52, 6, 0.14, 0.14)], (86, 14, 0.12, 0.15), hold=0.5, lean=12), "and back again"),
    # skills
    "piercing_thrust": c(thrust(G, hold=1.1, lunge=0.15, lean=30, stay=1.0, back=(-3, 4, 0.085, 0.105), out=(0, 0, 0.19, 0.15), hz=108, yaw=(-62, 0)), "drawn far back along his side; then arm, shoulder, hip and leg are one line"),
    "reaping_sweep": c([
        (0.4, G[1]), p(0.7, 90, 14, 0.11, 0.13, hz=70, yaw=-52, lean=(8, 4), pel=(0.01, -0.02, -0.085)), p(1.0, 136, 6, 0.11, 0.11, hz=86, yaw=-62, hips=-44, lean=(10, 7), head=(-8, 20), pel=(0.02, -0.04, -0.11), rf=(0.095, -0.13, 0)),
        p(0.38, 92, 0, 0.13, 0.10, yaw=-42, hips=-20, lean=(14, 4), pel=(0.01, 0, -0.11), lf=(-0.075, 0.15, 0.015)), p(0.3, 38, -3, 0.15, 0.10, yaw=-16, hips=2, lean=(17, 1), pel=(0, 0.02, -0.11), lf=(-0.075, 0.16, 0)),
        p(0.3, -18, -4, 0.15, 0.10, yaw=12, hips=18, lean=(18, 0), pel=(0, 0.03, -0.11), lf=(-0.075, 0.16, 0)), p(0.3, -74, -2, 0.14, 0.10, yaw=38, hips=32, lean=(16, -3), pel=(0, 0.035, -0.10), lf=(-0.075, 0.16, 0)),
        p(0.45, -122, 4, 0.13, 0.11, yaw=56, hips=42, lean=(12, -6), pel=(-0.01, 0.035, -0.095), lf=(-0.075, 0.16, 0)), p(1.2, -138, 10, 0.12, 0.13, yaw=60, hips=44, lean=(9, -7), pel=(-0.012, 0.03, -0.09), lf=(-0.075, 0.16, 0)),
        p(1.0, -60, 26, 0.10, 0.13, yaw=10, hips=4, lean=(7, -1), pel=(0, 0.01, -0.075)), (0.7, G[1])], "he lets the shaft run out to its end and mows a half circle with the point", turns=True),
    "impaling_line": c(thrust(G, hold=1.7, lunge=0.19, lean=36, sink=0.065, stay=1.5, back=(-3, 2, 0.095, 0.09), out=(0, -1, 0.20, 0.14), hz=112, yaw=(-64, 8), t=(0.4, 0.9, 0.34, 0.4, 1.2, 0.8)), "he sinks, aims, waits; then he goes with the spear, all the way through"),
    "punishing_pike": c([
        (0.4, G[1]), p(0.7, -2, -2, 0.10, 0.07, hz=100, yaw=-52, hips=-36, lean=(12, 2), pel=(0, -0.03, -0.115), rf=(0.085, -0.15, 0), lf=(-0.065, 0.13, 0)), p(2.2, 0, 10, 0.10, 0.05, hz=104, yaw=-54, hips=-38, lean=(14, 2), head=(-14, 18), pel=(0, -0.04, -0.14), rf=(0.085, -0.17, 0), lf=(-0.07, 0.14, 0)),
        p(0.32, 0, 9, 0.14, 0.11, hz=90, yaw=-30, hips=-16, lean=(20, 0), pel=(0, 0.01, -0.11), rf=(0.085, -0.18, 0), lf=(-0.065, 0.18, 0.01)), p(0.45, 0, 8, 0.19, 0.16, hz=60, yaw=-2, hips=2, lean=(28, 0), pel=(0, 0.06, -0.09), rf=(0.085, -0.19, 0), lf=(-0.06, 0.22, 0)),
        p(1.2, 0, 7, 0.19, 0.155, hz=60, yaw=-2, hips=2, lean=(28, 0), pel=(0, 0.06, -0.095), rf=(0.085, -0.19, 0), lf=(-0.06, 0.22, 0)), (1.1, G[1] | {"pelvis": [0, 0.02, -0.09], "lean": [14, 1]}), (0.7, G[1])],
        "down low, the butt against his rear foot, the point up where they will run into it; then he rises into them"),
    "lancers_advance": c(dashes(G, reach=0.17, lift=0.01, lean=19, t=(0.3, 0.45, 0.4, 0.6, 0.45, 0.7, 0.7, 0.5)), "two quick steps, the point steady before him"),
    "measured_retreat": c(dashes(G, reach=0.15, lift=0.015, lean=10, back=True, t=(0.3, 0.45, 0.4, 0.6, 0.45, 0.7, 0.7, 0.5)), "two quick steps back, and the point hasn't moved"),
    "brace_position": c([
        (0.4, G[1]), p(0.7, 0, 50, 0.13, 0.17, hz=70, yaw=-34, lean=(0, 0), pel=(0, 0, -0.04), lf=(-0.065, 0.13, 0.05)), p(0.5, 0, 24, 0.11, 0.05, hz=100, yaw=-44, hips=-30, lean=(14, 0), pel=(0, -0.02, -0.13), rf=(0.09, -0.15, 0), lf=(-0.075, 0.15, 0)),
        p(0.7, 0, 22, 0.11, 0.04, hz=102, yaw=-46, hips=-32, lean=(15, 0), head=(-14, 14), pel=(0, -0.025, -0.145), rf=(0.09, -0.16, 0), lf=(-0.08, 0.16, 0)), p(1.9, 0, 22, 0.11, 0.045, hz=102, yaw=-46, hips=-32, lean=(14, 0), head=(-14, 14), pel=(0, -0.02, -0.14), rf=(0.09, -0.16, 0), lf=(-0.08, 0.16, 0)),
        (0.9, G[1] | {"pelvis": [0, 0, -0.09]}), (0.6, G[1])], "the butt rammed into the ground behind him, one knee nearly down"),
    "reach_discipline": c([
        (0.35, G[1]), p(0.6, 40, 50, 0.12, 0.16, hz=60, yaw=-30, lean=(2, 0), pel=(0, 0, -0.05)), p(0.45, 120, 30, 0.14, 0.19, hz=40, yaw=-20, lean=(0, 0), pel=(0, 0, -0.045)), p(0.4, 220, 20, 0.14, 0.21, hz=30, yaw=-16, lean=(0, 0), pel=(0, 0, -0.045)),
        p(0.4, 310, 20, 0.13, 0.19, hz=50, yaw=-26, lean=(4, 0), pel=(0, 0, -0.055)), p(1.8, 357, 5, 0.10, 0.13, hz=92, yaw=-44, hips=-30, lean=(9, 1), pel=(0, 0.01, -0.085), lf=(-0.06, 0.15, 0)), p(0.9, 357, 9, 0.075, 0.115, hz=88, yaw=-42, hips=-28, lean=(7, 1), head=(-7, 14), pel=(0, 0, -0.065), rf=(0.08, -0.10, 0), lf=(-0.06, 0.12, 0))],
        "once round in his hands, and the grip slides back a hand's width"),
}
