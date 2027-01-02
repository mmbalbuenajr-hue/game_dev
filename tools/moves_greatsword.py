"""The Greatsword (docs/weapons.md): heavy. The body always goes first and the blade comes after; it carries him on past the blow, and he has to stop it.
Both hands on the grip, the left 4 px behind the right. See tools/weapon_moves.py."""
from weapon_moves import clip, p, stance

TWO, LONG = -0.135, 0.88
G = lambda t=1.0, **m: p(t, **(dict(az=78, el=52, out=0.15, up=0.085, hz=18, yaw=-34, hips=-20, lean=(5, 2), head=(-5, 10), pel=(0, -0.005, -0.055), rf=(0.085, -0.09, 0), lf=(-0.07, 0.10, 0)) | m))
H = p(1.0, az=-68, el=34, out=0.19, up=0.20, hz=24, yaw=-26, hips=-18, lean=(7, 0), head=(-6, 8), pel=(0, -0.01, -0.075), rf=(0.09, -0.10, 0), lf=(-0.075, 0.12, 0))
BACK = p(1.0, az=150, el=60, out=0.10, up=0.30, hz=60, yaw=-30, hips=-12, lean=(2, 3), pel=(0, 0, -0.03))
WIDE = dict(rf=(0.095, -0.12, 0), lf=(-0.075, 0.15, 0))
c = lambda frames, words, **k: clip(frames, words, two=TWO, long=LONG, **k)

CLIPS = stance("great", G(), H, two=TWO, long=LONG, draw_from=BACK) | {
    # left click
    "great_cut_1": c([
        G(0.5), G(0.8, az=110, el=38, yaw=-46, hips=-30, lean=(3, 5), pel=(0.014, -0.03, -0.07)), G(1.1, az=132, el=26, hz=40, up=0.13, yaw=-56, hips=-36, lean=(2, 7), pel=(0.02, -0.04, -0.085), rf=(0.095, -0.12, 0)),
        p(0.5, 80, 8, 0.20, 0.12, hz=30, yaw=-28, hips=-8, lean=(12, 3), pel=(0.008, 0.01, -0.085), **WIDE), p(0.35, 15, -2, 0.215, 0.10, hz=8, yaw=6, hips=12, lean=(18, 0), pel=(0, 0.04, -0.095), **WIDE),
        p(0.4, -55, -4, 0.20, 0.095, hz=-22, yaw=36, hips=26, lean=(17, -3), pel=(-0.008, 0.045, -0.095), **WIDE), p(0.6, -105, 6, 0.17, 0.11, hz=-40, yaw=52, hips=34, lean=(13, -6), pel=(-0.012, 0.04, -0.088), **WIDE),
        p(1.5, -122, 14, 0.155, 0.13, hz=-46, yaw=56, hips=36, lean=(10, -7), pel=(-0.012, 0.035, -0.08), **WIDE), p(1.2, -70, 40, 0.16, 0.13, hz=-22, yaw=28, hips=14, lean=(8, -3), pel=(0, 0.015, -0.068)), G(1.1, el=62, az=20, yaw=-10, hips=-8), G(0.8)],
        "the blade sinks back to his right, hips and shoulders pull, and it comes round flat before him and carries him on"),
    "great_cut_2": c([
        p(0.5, -112, 16, 0.155, 0.13, hz=-46, yaw=54, hips=34, lean=(8, -7), pel=(-0.012, 0.02, -0.08), **WIDE), p(1.0, -128, 28, 0.15, 0.17, hz=-48, yaw=60, hips=38, lean=(4, -8), pel=(-0.018, 0.0, -0.085), **WIDE),
        p(0.5, -85, 12, 0.19, 0.14, hz=-32, yaw=36, hips=20, lean=(13, -4), pel=(-0.008, 0.025, -0.09), **WIDE), p(0.35, -20, 2, 0.215, 0.11, hz=-6, yaw=4, hips=0, lean=(18, 0), pel=(0, 0.045, -0.095), **WIDE),
        p(0.4, 50, 2, 0.205, 0.11, hz=26, yaw=-28, hips=-16, lean=(15, 4), pel=(0.01, 0.045, -0.092), **WIDE), p(0.6, 100, 12, 0.18, 0.13, hz=44, yaw=-50, hips=-30, lean=(10, 7), pel=(0.016, 0.035, -0.085), **WIDE),
        p(1.5, 118, 22, 0.165, 0.15, hz=46, yaw=-56, hips=-34, lean=(6, 8), pel=(0.016, 0.025, -0.078), **WIDE), G(1.3, az=98, el=40, yaw=-42), G(0.8)],
        "out of the first cut, back the other way, from his left round to his right"),
    "great_cut_3": c([
        G(0.5), p(0.8, 140, 62, 0.13, 0.24, hz=40, yaw=-30, hips=-20, lean=(-2, 3), head=(-4, 8), pel=(0, -0.03, -0.05)), p(1.2, 170, 48, 0.07, 0.33, hz=30, yaw=-20, hips=-14, lean=(-8, 2), head=(-4, 4), pel=(0, -0.04, -0.045), rf=(0.085, -0.11, 0)),
        p(0.45, 172, 82, 0.10, 0.36, hz=10, yaw=-8, hips=-6, lean=(4, 0), pel=(0, 0.01, -0.025), **WIDE), p(0.35, 2, 50, 0.20, 0.28, hz=4, yaw=4, hips=2, lean=(18, 0), pel=(0, 0.04, -0.05), **WIDE),
        p(0.4, 0, -8, 0.215, 0.10, hz=0, yaw=8, hips=6, lean=(30, 0), head=(-10, 0), pel=(0, 0.06, -0.11), **WIDE), p(1.9, 0, -20, 0.20, 0.07, hz=0, yaw=8, hips=6, lean=(34, 0), head=(-8, 0), pel=(0, 0.06, -0.12), **WIDE),
        p(1.3, 12, 8, 0.19, 0.09, hz=8, yaw=-4, hips=-2, lean=(22, 0), pel=(0, 0.03, -0.09), **WIDE), G(1.2, az=50, el=44, yaw=-22), G(0.8)],
        "up over his head, his back bends, and the whole weight of it falls before him; he pulls it up out of the ground"),
    # right click
    "great_thrust": c([
        G(0.5), p(0.9, 14, 10, 0.06, 0.13, hz=70, yaw=-44, hips=-30, lean=(6, 3), pel=(0.012, -0.05, -0.085), rf=(0.085, -0.13, 0)), p(0.9, 6, 4, 0.03, 0.13, hz=80, yaw=-50, hips=-34, lean=(8, 3), pel=(0.014, -0.06, -0.095), rf=(0.085, -0.14, 0)),
        p(0.35, 0, 2, 0.17, 0.15, hz=10, yaw=-10, hips=-4, lean=(20, 0), pel=(0, 0.03, -0.085), rf=(0.08, -0.16, 0.01), lf=(-0.06, 0.19, 0.02)), p(0.5, 0, 0, 0.225, 0.155, hz=2, yaw=14, hips=10, lean=(26, 0), pel=(0, 0.08, -0.10), rf=(0.08, -0.19, 0), lf=(-0.06, 0.23, 0)),
        p(1.5, 0, 0, 0.225, 0.15, hz=2, yaw=14, hips=10, lean=(27, 0), pel=(0, 0.085, -0.10), rf=(0.08, -0.19, 0), lf=(-0.06, 0.23, 0)), p(1.1, 10, 14, 0.17, 0.12, hz=14, yaw=-10, hips=-6, lean=(16, 0), pel=(0, 0.04, -0.08), lf=(-0.06, 0.17, 0)), G(1.2, az=45, el=40), G(0.7)],
        "the sword drawn back level at the hip, then his whole weight goes in behind the point"),
    "great_rise": c([
        p(0.6, 60, -8, 0.16, 0.05, hz=28, yaw=-34, hips=-24, lean=(14, 4), pel=(0.01, -0.01, -0.10), **WIDE), p(1.0, 95, -18, 0.15, 0.04, hz=40, yaw=-48, hips=-32, lean=(16, 6), pel=(0.014, -0.02, -0.12), **WIDE),
        p(0.45, 45, -18, 0.20, 0.05, hz=22, yaw=-22, hips=-8, lean=(18, 2), pel=(0.004, 0.02, -0.11), **WIDE), p(0.35, 2, 8, 0.22, 0.13, hz=2, yaw=6, hips=10, lean=(12, 0), pel=(0, 0.04, -0.08), **WIDE),
        p(0.4, -30, 48, 0.19, 0.26, hz=-10, yaw=22, hips=18, lean=(0, -3), pel=(-0.004, 0.045, -0.045), **WIDE), p(0.6, -75, 70, 0.14, 0.34, hz=-24, yaw=34, hips=22, lean=(-7, -5), head=(-6, -6), pel=(-0.006, 0.04, -0.03), **WIDE),
        p(1.3, -110, 64, 0.12, 0.33, hz=-30, yaw=38, hips=24, lean=(-8, -6), pel=(-0.006, 0.03, -0.035), **WIDE), p(1.2, -30, 74, 0.13, 0.20, hz=-8, yaw=8, hips=2, lean=(2, 0), pel=(0, 0.01, -0.05)), G(0.9)],
        "low by his right foot, then legs and back heave it up across to his left"),
    # skills
    "titans_cleave": c([
        G(0.5), G(0.9, az=115, el=30, hz=38, yaw=-50, hips=-34, lean=(6, 6), pel=(0.016, -0.03, -0.09), rf=(0.10, -0.13, 0)), p(0.9, 150, 10, 0.14, 0.09, hz=56, yaw=-62, hips=-42, lean=(10, 9), head=(-8, 20), pel=(0.024, -0.05, -0.12), rf=(0.105, -0.15, 0), lf=(-0.075, 0.11, 0)),
        p(1.7, 158, 6, 0.135, 0.085, hz=60, yaw=-64, hips=-44, lean=(11, 10), head=(-8, 22), pel=(0.026, -0.055, -0.128), rf=(0.105, -0.15, 0), lf=(-0.075, 0.11, 0)),
        p(0.5, 118, 0, 0.18, 0.09, hz=46, yaw=-44, hips=-20, lean=(16, 6), pel=(0.014, -0.01, -0.12), rf=(0.10, -0.13, 0), lf=(-0.08, 0.17, 0.02)), p(0.32, 62, -4, 0.21, 0.08, hz=26, yaw=-20, hips=4, lean=(22, 2), pel=(0.004, 0.03, -0.12), rf=(0.10, -0.11, 0), lf=(-0.085, 0.18, 0)),
        p(0.32, 5, -5, 0.22, 0.075, hz=2, yaw=8, hips=18, lean=(24, 0), pel=(0, 0.045, -0.125), rf=(0.10, -0.10, 0), lf=(-0.085, 0.18, 0)), p(0.32, -52, -4, 0.21, 0.08, hz=-22, yaw=36, hips=32, lean=(22, -3), pel=(-0.008, 0.05, -0.12), rf=(0.09, -0.08, 0.01), lf=(-0.085, 0.18, 0)),
        p(0.4, -105, 2, 0.18, 0.095, hz=-42, yaw=56, hips=44, lean=(18, -7), pel=(-0.014, 0.05, -0.11), rf=(0.07, -0.04, 0.02), lf=(-0.085, 0.18, 0)), p(0.8, -142, 12, 0.15, 0.12, hz=-54, yaw=66, hips=50, lean=(13, -10), pel=(-0.018, 0.045, -0.10), rf=(0.06, -0.02, 0), lf=(-0.085, 0.18, 0)),
        p(2.0, -152, 16, 0.145, 0.13, hz=-56, yaw=68, hips=50, lean=(11, -10), pel=(-0.018, 0.04, -0.10), rf=(0.06, -0.02, 0), lf=(-0.085, 0.18, 0)), p(1.4, -95, 38, 0.15, 0.13, hz=-34, yaw=38, hips=22, lean=(8, -5), pel=(-0.006, 0.02, -0.08)), G(1.3, az=15, el=60, yaw=-8, hips=-6), G(0.8)],
        "he turns away till his back shows, sinks, holds it; then legs, hips and back swing the whole blade round him, and it nearly takes him along", turns=True),
    "earthsplitter": c([
        G(0.5), p(0.9, 120, 72, 0.13, 0.22, hz=36, yaw=-28, hips=-20, lean=(0, 3), pel=(0, -0.03, -0.06)), p(1.0, 172, 50, 0.06, 0.35, hz=20, yaw=-12, hips=-10, lean=(-9, 1), head=(-10, 2), pel=(0, -0.045, -0.04), rf=(0.085, -0.12, 0)),
        p(1.2, 178, 40, 0.04, 0.355, hz=10, yaw=-10, hips=-8, lean=(-12, 1), head=(-12, 2), pel=(0, -0.05, -0.03), rf=(0.085, -0.12, 0.012)), p(0.5, 178, 70, 0.07, 0.38, hz=4, yaw=-4, hips=-4, lean=(0, 0), pel=(0, 0.01, 0.02), rf=(0.08, -0.10, 0.03), lf=(-0.07, 0.15, 0.06)),
        p(0.35, 0, 62, 0.18, 0.32, hz=0, yaw=2, hips=0, lean=(18, 0), pel=(0, 0.05, -0.02), rf=(0.085, -0.13, 0.01), lf=(-0.075, 0.2, 0.03)), p(0.3, 0, -6, 0.22, 0.10, hz=0, yaw=6, hips=4, lean=(36, 0), head=(-6, 0), pel=(0, 0.075, -0.12), rf=(0.09, -0.15, 0), lf=(-0.08, 0.2, 0)),
        p(0.5, 0, -24, 0.20, 0.05, hz=0, yaw=6, hips=4, lean=(44, 0), head=(-2, 0), pel=(0, 0.07, -0.145), rf=(0.09, -0.16, 0), lf=(-0.08, 0.2, 0)), p(2.6, 0, -25, 0.195, 0.045, hz=0, yaw=6, hips=4, lean=(45, 0), head=(-4, 0), pel=(0, 0.068, -0.148), rf=(0.09, -0.16, 0), lf=(-0.08, 0.2, 0)),
        p(1.5, 4, -10, 0.19, 0.07, hz=4, yaw=-2, hips=0, lean=(30, 0), pel=(0, 0.05, -0.11), **WIDE), G(1.4, az=40, el=36, yaw=-20), G(0.8)],
        "up over his head, he rises on his toes, and drives it into the ground on one deep knee; it sticks, he wrenches it out"),
    "rising_judgment": c([
        G(0.45), p(0.8, 80, 0, 0.16, 0.06, hz=34, yaw=-44, hips=-30, lean=(14, 5), pel=(0.012, -0.02, -0.11), **WIDE), p(1.3, 118, -14, 0.15, 0.04, hz=46, yaw=-56, hips=-38, lean=(20, 8), head=(-14, 16), pel=(0.018, -0.035, -0.145), rf=(0.10, -0.14, 0), lf=(-0.075, 0.12, 0)),
        p(0.45, 70, -20, 0.19, 0.045, hz=32, yaw=-34, hips=-14, lean=(20, 4), pel=(0.008, 0.01, -0.13), **WIDE), p(0.3, 16, -10, 0.22, 0.09, hz=8, yaw=-4, hips=8, lean=(14, 0), pel=(0, 0.04, -0.09), **WIDE),
        p(0.3, 0, 34, 0.21, 0.22, hz=0, yaw=8, hips=10, lean=(2, 0), pel=(0, 0.05, -0.03), **WIDE), p(0.4, -8, 72, 0.16, 0.34, hz=-2, yaw=12, hips=10, lean=(-8, 0), head=(-10, 0), pel=(0, 0.05, 0.01), rf=(0.085, -0.09, 0.03), lf=(-0.07, 0.15, 0.012)),
        p(0.8, -60, 86, 0.11, 0.39, hz=-10, yaw=14, hips=10, lean=(-13, 0), head=(-14, 0), pel=(0, 0.04, 0.02), rf=(0.085, -0.08, 0.035), lf=(-0.07, 0.15, 0.015)), p(1.8, -150, 78, 0.10, 0.37, hz=-10, yaw=12, hips=8, lean=(-12, 0), head=(-12, 0), pel=(0, 0.03, -0.02), rf=(0.085, -0.09, 0), lf=(-0.07, 0.14, 0)),
        p(1.3, -60, 78, 0.13, 0.22, hz=-8, yaw=0, hips=-4, lean=(0, 0), pel=(0, 0.01, -0.05)), G(0.9)],
        "nearly to the ground beside his rear foot, and then straight up before him with everything he has, to his toes"),
    "colossus_breaker": c([
        G(0.5), p(1.0, 100, 66, 0.14, 0.17, hz=34, yaw=-34, hips=-24, lean=(2, 4), pel=(0, -0.02, -0.07)), p(1.2, 150, 52, 0.08, 0.30, hz=34, yaw=-34, hips=-24, lean=(-4, 4), head=(-8, 8), pel=(0, -0.05, -0.08), rf=(0.10, -0.15, 0), lf=(-0.08, 0.12, 0)),
        p(2.4, 176, 34, 0.04, 0.345, hz=10, yaw=-22, hips=-18, lean=(-9, 3), head=(-10, 6), pel=(0, -0.06, -0.10), rf=(0.10, -0.15, 0), lf=(-0.08, 0.12, 0)), p(3.4, 180, 26, 0.03, 0.345, hz=10, yaw=-24, hips=-19, lean=(-11, 3), head=(-12, 7), pel=(0, -0.065, -0.11), rf=(0.10, -0.15, 0), lf=(-0.08, 0.12, 0)),
        p(0.7, 180, 46, 0.05, 0.375, hz=6, yaw=-10, hips=-10, lean=(-6, 0), head=(-8, 2), pel=(0, -0.01, 0.0), rf=(0.09, -0.12, 0.03), lf=(-0.08, 0.17, 0.08)), p(0.4, 180, 86, 0.11, 0.39, hz=0, yaw=-2, hips=-2, lean=(8, 0), pel=(0, 0.05, 0.02), rf=(0.085, -0.13, 0.04), lf=(-0.08, 0.22, 0.05)),
        p(0.28, 0, 36, 0.21, 0.27, hz=0, yaw=6, hips=4, lean=(28, 0), pel=(0, 0.09, -0.05), rf=(0.085, -0.15, 0.02), lf=(-0.08, 0.24, 0)), p(0.3, 0, -12, 0.215, 0.07, hz=0, yaw=10, hips=8, lean=(46, 0), head=(0, 0), pel=(0, 0.10, -0.145), rf=(0.09, -0.17, 0), lf=(-0.08, 0.24, 0)),
        p(3.8, 0, -26, 0.195, 0.035, hz=0, yaw=10, hips=8, lean=(52, 0), head=(2, 0), pel=(0, 0.095, -0.16), rf=(0.09, -0.18, 0), lf=(-0.08, 0.24, 0)), p(2.2, 0, -18, 0.185, 0.05, hz=2, yaw=4, hips=4, lean=(42, 0), head=(-4, 0), pel=(0, 0.07, -0.13), **WIDE),
        p(1.6, 20, 14, 0.17, 0.08, hz=12, yaw=-12, hips=-8, lean=(20, 0), pel=(0, 0.03, -0.09), **WIDE), G(1.2, az=60), G(0.8)],
        "he heaves it up behind his back and stands there, drawn like a bow, for everybody to see; then a stride and a blow that would split a gate. After it he is spent", turns=False),
    "titans_advance": c([
        G(0.4), G(0.8, az=96, el=46, pel=(0, -0.02, -0.11), lean=(16, 2)), G(0.5, az=110, el=36, up=0.12, yaw=-40, pel=(0, 0.01, -0.05), lean=(20, 3), rf=(0.08, -0.18, 0.02), lf=(-0.07, 0.14, 0.05)),
        G(0.9, az=120, el=30, up=0.14, yaw=-42, pel=(0, 0.02, 0.03), lean=(14, 4), rf=(0.08, -0.14, 0.08), lf=(-0.07, 0.18, 0.07)), G(0.6, az=112, el=34, up=0.12, yaw=-40, pel=(0, 0.02, -0.02), lean=(12, 3), rf=(0.085, -0.15, 0.05), lf=(-0.07, 0.2, 0.01)),
        G(1.3, az=86, el=44, pel=(0, 0.01, -0.125), lean=(18, 2), rf=(0.09, -0.14, 0), lf=(-0.08, 0.17, 0)), G(1.1, pel=(0, 0, -0.085), lean=(9, 2), rf=(0.085, -0.11, 0), lf=(-0.075, 0.14, 0)), G(0.7)],
        "he sinks, throws the sword's weight forward over his shoulder and goes after it in one long low leap; the ground shakes as he lands"),
    "recoil_step": c([
        G(0.4), p(0.7, 30, 4, 0.19, 0.08, hz=14, yaw=-16, hips=-14, lean=(16, 2), pel=(0, 0.02, -0.11), **WIDE), p(0.45, 60, 2, 0.20, 0.10, hz=30, yaw=-30, hips=-22, lean=(4, 4), pel=(0, -0.01, -0.06), rf=(0.085, -0.14, 0.04), lf=(-0.07, 0.15, 0)),
        p(0.7, 95, 10, 0.18, 0.13, hz=42, yaw=-46, hips=-30, lean=(2, 5), pel=(0, -0.03, 0.01), rf=(0.085, -0.13, 0.07), lf=(-0.07, 0.13, 0.05)), p(0.6, 112, 22, 0.165, 0.13, hz=44, yaw=-50, hips=-32, lean=(6, 5), pel=(0, -0.03, -0.03), rf=(0.09, -0.16, 0.01), lf=(-0.07, 0.10, 0.05)),
        G(1.2, az=104, el=38, yaw=-44, pel=(0, -0.03, -0.115), lean=(12, 3), rf=(0.09, -0.15, 0), lf=(-0.07, 0.11, 0)), G(1.0, az=88, el=48, pel=(0, -0.012, -0.08)), G(0.7)],
        "he lets the blade swing out to his side and its weight pulls him away with it; he catches it at the shoulder"),
    "unyielding_stance": c([
        G(0.4), p(0.8, 10, 70, 0.17, 0.19, hz=6, yaw=-8, hips=-6, lean=(-3, 0), pel=(0, -0.01, -0.04), lf=(-0.085, 0.07, 0.05)), p(0.7, 0, 88, 0.17, 0.22, hz=0, yaw=-2, hips=-2, lean=(-5, 0), head=(-4, 0), pel=(0, -0.01, -0.03), rf=(0.10, -0.08, 0), lf=(-0.10, 0.07, 0.08)),
        p(0.35, 0, -60, 0.19, 0.27, hz=0, yaw=0, hips=0, lean=(6, 0), pel=(0, 0, -0.07), rf=(0.11, -0.07, 0), lf=(-0.11, 0.06, 0)), p(0.5, 0, -84, 0.185, 0.235, hz=0, yaw=0, hips=0, lean=(12, 0), head=(-4, 0), pel=(0, 0, -0.10), rf=(0.115, -0.07, 0), lf=(-0.115, 0.06, 0)),
        p(2.8, 0, -85, 0.185, 0.235, hz=0, yaw=0, hips=0, lean=(9, 0), head=(-9, 0), pel=(0, 0, -0.095), rf=(0.115, -0.07, 0), lf=(-0.115, 0.06, 0)), p(1.0, 20, -40, 0.18, 0.17, hz=10, yaw=-10, hips=-6, lean=(7, 0), pel=(0, 0, -0.075)), G(0.9)],
        "he lifts the sword and plants it in the ground before him, both hands on it, feet wide: nobody moves him"),
    "focused_might": c([
        G(0.4), p(0.9, 50, 76, 0.16, 0.13, hz=20, yaw=-18, hips=-12, lean=(4, 0), pel=(0, 0, -0.05)), p(0.9, 5, 86, 0.15, 0.20, hz=6, yaw=-4, hips=-4, lean=(8, 0), head=(6, 0), pel=(0, 0, -0.06)), p(2.2, 0, 88, 0.145, 0.205, hz=4, yaw=-2, hips=-2, lean=(9, 0), head=(9, 0), pel=(0, 0, -0.065)),
        p(0.5, 20, 78, 0.16, 0.24, hz=10, yaw=-10, hips=-8, lean=(-2, 0), head=(-8, 0), pel=(0, 0, -0.03)), p(1.5, 60, 60, 0.16, 0.19, hz=20, yaw=-26, hips=-18, lean=(0, 2), head=(-8, 6), pel=(0, 0, -0.06), **WIDE), G(0.9)],
        "he brings the blade up before his face, breathes in with his eyes shut, and opens them"),
}
