"""The Battleaxe (docs/weapons.md): the head pulls, and he goes with it. Every blow runs on into the next; nothing is held back. Right hand under the head, left at the butt."""
from weapon_moves import chop, clip, dashes, p, stance, swing

TWO, LONG = -0.24, 0.66
G = p(1.0, az=62, el=30, out=0.15, up=0.10, hz=26, yaw=-32, hips=-20, lean=(9, 2), head=(-9, 10), pel=(0, 0, -0.065), rf=(0.085, -0.09, 0), lf=(-0.07, 0.11, 0))
H = p(1.0, az=-72, el=22, out=0.20, up=0.21, hz=20, yaw=-18, hips=-14, lean=(7, 0), head=(-6, 6), pel=(0, -0.01, -0.08), rf=(0.09, -0.10, 0), lf=(-0.075, 0.12, 0))
BACK = p(1.0, az=150, el=60, out=0.10, up=0.30, hz=60, yaw=-30, hips=-12, lean=(2, 3), pel=(0, 0, -0.03))
c = lambda frames, words="", **k: clip(frames, words, two=TWO, long=LONG, **k)
SHOULDER = p(1.0, az=120, el=45, out=0.13, up=0.20, hz=50, yaw=-36, hips=-20, lean=(10, 3), pel=(0, 0, -0.06))

CLIPS = stance("axe", G, H, two=TWO, long=LONG, draw_from=BACK) | {
    "axe_hew_1": c(swing(G, (128, 48, 0.14, 0.22), [(70, 22, 0.20, 0.19), (8, -6, 0.22, 0.11), (-50, -16, 0.20, 0.07)], (-92, -10, 0.17, 0.07), hold=0.8, lean=18), "from his right shoulder down across to his left knee"),
    "axe_hew_2": c(swing(p(1, -92, -10, 0.17, 0.07, yaw=40, lean=(10, -4), pel=(0, 0.02, -0.08)), (-112, -6, 0.16, 0.08), [(-56, -4, 0.20, 0.10), (4, 10, 0.22, 0.15), (56, 30, 0.20, 0.22)], (98, 44, 0.16, 0.25), hold=0.7, lean=15),
                   "the head has come down by his left foot; hips and back tear it up again to the right"),
    "axe_hew_3": c(chop(G, top=(178, 40, 0.06, 0.35), down=(0, -24, 0.20, 0.07), hold=0.8, hop=0.03, lean=38, stay=1.1), "once round over his head and down with a hop"),
    "axe_chop": c(chop(G, top=(150, 46, 0.10, 0.33), down=(-14, -20, 0.20, 0.07), hold=1.0, lean=32, stay=1.2), "the plain chop: shoulder, hips, and the head falls by its own weight"),
    "axe_reap": c(swing(G, (136, 6, 0.15, 0.09), [(72, -6, 0.20, 0.085), (4, -8, 0.22, 0.08), (-62, -4, 0.20, 0.085)], (-116, 10, 0.16, 0.11), hold=1.0, lean=20, sink=0.05), "flat and low round before him, like a scythe in wheat"),
    # skills
    "hooking_hew": c([
        (0.45, G[1]), p(0.7, 90, 46, 0.14, 0.20, yaw=-38, lean=(2, 3), pel=(0, -0.02, -0.06)), p(0.9, 112, 52, 0.12, 0.25, hz=48, yaw=-46, hips=-30, lean=(-2, 4), pel=(0.01, -0.035, -0.065), rf=(0.09, -0.12, 0)),
        p(0.4, 46, 34, 0.20, 0.25, yaw=-16, hips=-4, lean=(16, 2), pel=(0, 0.02, -0.06), lf=(-0.07, 0.17, 0.02)), p(0.35, 6, -4, 0.24, 0.16, yaw=6, hips=8, lean=(26, 0), pel=(0, 0.06, -0.085), lf=(-0.07, 0.19, 0)),
        p(0.9, 2, -12, 0.235, 0.13, yaw=8, hips=8, lean=(27, 0), pel=(0, 0.06, -0.09), lf=(-0.07, 0.19, 0)), p(0.5, 10, -4, 0.15, 0.11, yaw=-16, hips=-12, lean=(4, 0), pel=(0, -0.03, -0.10), rf=(0.09, -0.13, 0), lf=(-0.07, 0.16, 0)),
        p(1.2, 20, 6, 0.10, 0.11, hz=40, yaw=-34, hips=-24, lean=(-6, 2), head=(2, 8), pel=(0, -0.05, -0.11), rf=(0.09, -0.15, 0), lf=(-0.07, 0.14, 0)), (1.0, G[1]), (0.6, G[1])],
        "the beard of the axe goes in behind them, and he throws himself back and pulls"),
    "rend": c(swing(G, (-118, 54, 0.14, 0.27), [(-60, 30, 0.19, 0.23), (2, -2, 0.23, 0.13), (52, -18, 0.21, 0.07)], (92, -14, 0.17, 0.06), hold=1.1, lean=22, sink=0.05), "from his left shoulder, drawn through them with the whole length of the edge"),
    "reapers_arc": c([
        (0.45, G[1]), p(0.8, 104, 20, 0.15, 0.13, yaw=-44, lean=(8, 4), pel=(0.01, -0.03, -0.09)), p(1.2, 138, 4, 0.14, 0.10, hz=56, yaw=-60, hips=-42, lean=(12, 8), head=(-8, 18), pel=(0.02, -0.045, -0.12), rf=(0.10, -0.14, 0)),
        p(0.4, 104, -2, 0.18, 0.09, yaw=-44, hips=-20, lean=(16, 5), pel=(0.01, 0, -0.115), lf=(-0.08, 0.16, 0.015)), p(0.3, 50, -5, 0.21, 0.08, yaw=-18, hips=2, lean=(20, 2), pel=(0, 0.03, -0.115), lf=(-0.08, 0.17, 0)),
        p(0.3, -4, -6, 0.22, 0.08, yaw=8, hips=16, lean=(22, 0), pel=(0, 0.04, -0.115), lf=(-0.08, 0.17, 0)), p(0.3, -58, -4, 0.21, 0.085, yaw=34, hips=30, lean=(20, -3), pel=(0, 0.045, -0.11), lf=(-0.08, 0.17, 0)),
        p(0.4, -110, 2, 0.18, 0.10, yaw=54, hips=42, lean=(16, -6), pel=(-0.01, 0.045, -0.10), lf=(-0.08, 0.17, 0)), p(1.5, -144, 12, 0.15, 0.12, hz=-52, yaw=64, hips=48, lean=(12, -9), pel=(-0.015, 0.04, -0.095), lf=(-0.08, 0.17, 0)),
        p(1.1, -70, 34, 0.15, 0.13, yaw=24, hips=12, lean=(9, -2), pel=(0, 0.01, -0.08)), (0.8, G[1])], "he lets the head fly out as far as the haft is long, and turns under it", turns=True),
    "headsmans_fall": c(chop(G, top=(180, 30, 0.04, 0.35), down=(0, -28, 0.20, 0.05), hold=2.0, hop=0.05, lean=44, sink=0.10, step=0.11, stay=2.2, t=(0.5, 1.0, 0.5, 0.32, 0.3, 1.3, 1.3, 0.9)), "high, still for a breath, and then it falls like on the block"),
    "warstride": c(dashes(G, reach=0.19, lean=28, arms=SHOULDER), "axe on the shoulder, head down, three steps in one"),
    "reavers_pivot": c([
        (0.35, G[1]), p(0.5, 84, 16, 0.17, 0.10, yaw=-36, lean=(12, 3), pel=(0, 0, -0.10)), p(0.45, 84, 6, 0.19, 0.10, yaw=-30, lean=(12, 3), pel=(0, 0, -0.06), rf=(0.07, -0.06, 0.05), lf=(-0.06, 0.06, 0)),
        p(0.45, 84, 4, 0.19, 0.10, yaw=-30, lean=(10, 3), pel=(0, 0, -0.045), rf=(0.07, 0.06, 0.03), lf=(-0.06, -0.06, 0.02)), p(0.45, 84, 6, 0.19, 0.10, yaw=-30, lean=(10, 3), pel=(0, 0, -0.045), rf=(0.07, -0.02, 0), lf=(-0.06, 0.08, 0.04)),
        p(0.5, 80, 12, 0.17, 0.10, yaw=-32, lean=(11, 2), pel=(0, 0, -0.08)), (0.9, G[1] | {"pelvis": [0, 0, -0.105], "lean": [14, 2]}), (0.6, G[1])], "he goes round with the swinging head and stands beside them", spin=[1.6, 5.4, 1]),
    "berserkers_resolve": c([
        (0.4, G[1]), p(0.7, 70, 10, 0.17, 0.07, yaw=-30, lean=(18, 0), head=(6, 0), pel=(0, 0, -0.10), rf=(0.10, -0.08, 0), lf=(-0.10, 0.08, 0)), p(0.6, 20, 64, 0.17, 0.24, yaw=-8, lean=(-4, 0), pel=(0, 0, -0.05), rf=(0.11, -0.07, 0), lf=(-0.11, 0.07, 0)),
        p(0.5, -80, 6, 0.12, 0.20, hz=10, yaw=0, hips=0, lean=(8, 0), head=(-4, 0), pel=(0, 0, -0.08), rf=(0.11, -0.07, 0), lf=(-0.11, 0.07, 0)), p(0.5, -86, 0, 0.10, 0.19, hz=10, yaw=0, hips=0, lean=(-8, 0), head=(-22, 0), pel=(0, 0, -0.07), rf=(0.11, -0.07, 0), lf=(-0.11, 0.07, 0)),
        p(2.2, -86, 0, 0.10, 0.185, hz=10, yaw=0, hips=0, lean=(-10, 0), head=(-26, 0), pel=(0, 0, -0.075), rf=(0.11, -0.07, 0), lf=(-0.11, 0.07, 0)), p(0.9, 10, 30, 0.14, 0.14, yaw=-16, lean=(8, 0), pel=(0, 0, -0.075)), (0.7, G[1])],
        "the haft struck across his chest, feet wide, and he roars at the sky"),
    "battle_temper": c([
        (0.4, G[1]), p(0.8, 86, 30, 0.14, 0.14, yaw=-34, lean=(4, 2), pel=(0, 0, -0.06)), p(0.4, 40, -40, 0.20, 0.12, yaw=-14, lean=(16, 0), pel=(0, 0.01, -0.09)), p(0.5, 40, -44, 0.19, 0.11, yaw=-14, lean=(18, 0), pel=(0, 0.01, -0.10)),
        p(0.6, 70, 50, 0.15, 0.20, yaw=-26, lean=(-3, 2), head=(-8, 4), pel=(0, 0, -0.04)), p(1.8, 84, 64, 0.14, 0.24, yaw=-28, lean=(-5, 2), head=(-10, 6), pel=(0, 0, -0.04), rf=(0.09, -0.10, 0), lf=(-0.08, 0.12, 0)), (1.0, G[1]), (0.5, G[1])],
        "the head knocks on the ground, once, and comes up; now he is in the mood"),
}
