#!/usr/bin/env python3
"""The lands round the giants' lairs (game/world/lairland.gd, docs/factions.md "Lairlands"): four trees, from a little changed to wholly his, and eight
things on the ground for each, cut from the sheets in assets/art/environment/lairs/source/ (OpenArt, ids in ../SOURCE.md), and the seven grounds.

- assets/art/environment/lairs/land_<id>_tree_<1..4>.png (and _b, another of its kind), land_<id>_<1..8>.png
- assets/art/seasons/{autumn,winter,long_dusk}/<the same>.png    what looks different then
- assets/art/environment/lairs/grounds.png                       7 floors of 128 px side by side
- source/bases.json                                              read by make_forest_catalog.py
Run: python3 tools/make_lair_art.py, make_forest_catalog.py, godot --import, tools/forest_props_builder.gd
"""
import json, os, zlib
import numpy as np
from PIL import Image
import make_forest_art as F
import make_ground_art as G

HERE = os.path.join(F.ART, "environment/lairs")
F.SRC = os.path.join(HERE, "source")
F.OUT = HERE
# id: heights of the four trees (px), [width of each thing (px), what it is] ; what: r rock, w wood, p plant, b bones and the like (solid), l low (walked over)
LANDS = {
    "web": ((112, 116, 116, 110), "38p 38r 50w 32p 44l 46b 40b 27t", "gg.."),
    "grove": ((112, 116, 112, 132), "46w 38p 24l 32p 44r 26p 34w 32p", "g..."),
    "bear": ((132, 134, 136, 118), "44r 48w 34p 40l 40p 26t 46r 34w", "...."),
    "moss": ((112, 116, 118, 124), "40r 38p 48b 36r 50w 28p 38p 36w", "g..."),
    "drowned": ((112, 114, 116, 112), "54b 36b 40b 38r 38l 36b 30b 44w", "gg.."),
    "ash": ((114, 110, 116, 104), "36w 46b 34b 36b 32b 40p 50w 32b", "...."),
    "silent": ((116, 114, 112, 124), "18b 40l 30b 44r 28p 32b 28r 36p", ".g.."),
}
CUT = {"web": 53, "grove": 54, "bear": 54.5, "moss": 52, "drowned": 52.5, "ash": 50, "silent": 51.5}  # % of the sheet where the trees end
bases = {}


def trees(land, C, tall, green):
    for i in range(4):
        a = C[(0, i)]
        name = f"land_{land}_tree_{i + 1}"
        k = tall[i] / a.shape[0]
        made = []
        for tail, v in (("", a), ("_b", F.other(np.pad(a, ((40, 0), (40, 40), (0, 0))), zlib.crc32(name.encode()) % 997, 0.80))):
            made.append((tail, F.small(v, k, 0.36, 0.7)))
        spots = [F.foot(m[1][1]) for m in made]
        half = 0
        for (t, m), p in zip(made, spots):  # how wide it stands
            row = m[1][max(0, p[1] - 5):p[1]].any(0)
            xs = np.nonzero(row)[0]
            half = max(half, min(int(np.ptp(xs)) / 2, 26))
        left = max(p[0] - np.nonzero(m[1][1])[1].min() for p, m in zip(spots, made)) + 4
        right = max(np.nonzero(m[1][1])[1].max() - p[0] for p, m in zip(spots, made)) + 5
        up = max(p[1] - np.nonzero(m[1][1])[0].min() for p, m in zip(spots, made)) + 1
        size = (left + right, up + 9, left, up)
        r = F.rng(name)
        bases[name] = {"base": [left, up], "oval": [int(max(10, half * 1.5)), int(max(6, half * 0.6))], "cut": 9}
        for (tail, (c, on, leaf)), base in zip(made, spots):
            m = on & (leaf > 0.22)
            shade = [(half * 1.25, 3, 4.5, 105, 0), ((left + right) * 0.36, 7, 8, 42 if m.sum() > 500 else 22, 2)]
            F.keep(F.finish(c, on, base, size, shade, 36), name + tail)
            if green[i] == "g":
                F.keep(F.finish(F.tint(c, m, F.GOLD, F.RUSSET, r, 11), on, base, size, shade, 36), name + tail, "autumn")
            F.keep(F.finish(F.snow(F.cold(c, on, 0.25), on, r, 2, 0.75, 3), on, base, size, shade, 34), name + tail, "winter")
            F.keep(F.finish(F.dusk(c, on, on & False, r), on, base, size, shade, 28), name + tail, "long_dusk")
            if not tail:
                top = base[1] - 9
                xs = np.nonzero(on[top])[0]
                xs = xs[np.abs(xs - base[0]) < half + 4]
                bases[name]["wide"] = int(np.ptp(xs)) + 1 if len(xs) else 8
        print(name, size, bases[name])


def things(land, C, what):
    for i, w in enumerate(what.split()):
        name, kind = f"land_{land}_{i + 1}", w[-1]
        a = C[(2 + i // 4, i % 4)]
        c, on, leaf = F.small(a, int(w[:-1]) / a.shape[1], 0.36, 0.6)
        base = F.foot(on, 3)
        ys, xs = np.nonzero(on)
        base = (int(round((xs.min() + xs.max()) / 2)) if kind != "t" else base[0], int(ys.max()) + (1 if kind in "tp" else -1))
        size = (int(np.ptp(xs)) + 9, base[1] - int(ys.min()) + 6, base[0] - int(xs.min()) + 4, base[1] - int(ys.min()) + 1)
        r = F.rng(name)
        bases[name] = {"base": [size[2], size[3]], "hull": max(5, min(14, int(np.ptp(ys) * 0.36))), "what": kind}
        F.keep(F.finish(c, on, base, size, "own", 30), name)
        F.keep(F.finish(F.snow(F.cold(c, on, 0.25), on, r, 1 if kind in "pl" else 2, 0.8, 2), on, base, size, "own", 28), name, "winter")
        F.keep(F.finish(F.dusk(c, on, on & False, r), on, base, size, "own", 24), name, "long_dusk")


# ---------------------------------------------------------------- the second sheets (source/<id>2.png): nothing alike, for a natural wood
# id: where the trunk of each of the four trees stands (share of its width), [what the four border pieces are, the six low things], px of theirs for one of the world
MORE = {
    "web": ((.49, .70, .20, .5), "wwrt", "ppplll"), "grove": ((.5, .42, .52, .35), "wwtr", "ppplpp"), "bear": ((.5, .5, .40, .5), "rwrr", "ppplll"[:3] + "llp"),
    "moss": ((.42, .45, .25, .54), "wrwr", "pppplp"), "drowned": ((.5, .33, .5, .5), "wwrr", "pplpll"), "ash": ((.46, .28, .20, .5), "wwrw", "ppplll"),
    "silent": ((.46, .28, .47, .53), "rrwr", "ppppll"), "deep": ((.46, .5, .38, .72), "wwbb", "pplpll"),
}
LEAVES = {"web": "...g", "grove": "....", "bear": "....", "moss": "gggg", "drowned": "g...", "ash": "..g.", "silent": ".g..", "deep": "g.g."}  # which turn in autumn
HANGS = {"web_edge_1", "web_edge_4", "grove_edge_1", "grove_edge_2", "grove_edge_3", "moss_edge_1", "moss_edge_3", "drowned_edge_4", "deep_edge_4", "bear_edge_4"}  # these move in the wind


def parts(a):
    """The things of a second sheet: four rows of 4, 4, 6 and 6, wherever they lie."""
    on = a[..., 3] > 0
    lab, n = F.nd.label(F.nd.binary_dilation(on, iterations=2))
    H = on.shape[0]
    rows = [[], [], [], []]
    for i, s in enumerate(F.nd.find_objects(lab), 1):
        size = int(((lab[s] == i) & on[s]).sum())
        if size < 12:
            continue
        y = (s[0].start + s[0].stop) / 2 / H
        rows[0 if y < .38 else 1 if y < .66 else 2 if y < .813 else 3].append([s[1].start, s[1].stop, s[0].start, s[0].stop, size, [i]])
    out = []
    for r, want in zip(rows, (4, 4, 6, 6)):
        while len(r) > want:  # the smallest belongs to whoever is nearest
            q = min(r, key=lambda b: b[4]); r.remove(q)
            t = min(r, key=lambda b: max(b[0] - q[1], q[0] - b[1], 0) + abs((b[0] + b[1]) - (q[0] + q[1])) * .01)
            t[0], t[1], t[2], t[3], t[4] = min(t[0], q[0]), max(t[1], q[1]), min(t[2], q[2]), max(t[3], q[3]), t[4] + q[4]
            t[5] += q[5]
        assert len(r) == want, [b[:5] for b in r]
        row = []
        for x0, x1, y0, y1, _s, ids in sorted(r):
            part = a[y0:y1, x0:x1].copy()
            part[..., 3] *= np.isin(lab[y0:y1, x0:x1], ids)
            ys, xs = np.nonzero(part[..., 3])
            row.append(part[ys.min():ys.max() + 1, xs.min():xs.max() + 1])
        out.append(row)
    return out


def both(name, a, k, crown, at, sharp=0.7):
    """It and another of its kind: [colors, solid, leaf, foot] each."""
    out = []
    for tail, v, f in (("", a, at), ("_b", F.other(np.pad(a, ((30, 0), (40, 40), (0, 0))), zlib.crc32(name.encode()) % 997, crown), None)):
        c, on, leaf = F.small(v, k, 0.34, sharp)
        lab, n = F.nd.label(F.nd.binary_dilation(on, iterations=2))  # (no lost dots)
        on &= (F.nd.sum(on, lab, range(n + 1)) > 14)[lab]
        x = f * a.shape[1] if f is not None else a.shape[1] + 40 - at * a.shape[1]
        ys = np.nonzero(on)[0]
        out.append((tail, c, on, leaf, (int(round(x * k)), int(ys.max()) + 1)))
    return out


def canvas(made):
    left = max(p[0] - np.nonzero(on)[1].min() for _t, _c, on, _l, p in made) + 4
    right = max(np.nonzero(on)[1].max() - p[0] for _t, _c, on, _l, p in made) + 5
    up = max(p[1] - np.nonzero(on)[0].min() for _t, _c, on, _l, p in made) + 1
    return int(left), int(right), int(up)


def more(land):
    trunk, border, low = MORE[land]
    R = parts(F.sheet(land + "2"))
    for i, a in enumerate(R[0]):
        name = f"land_{land}_tree_{i + 5}"
        made = both(name, a, 0.25 if land == "deep" else 0.235, 0.80, trunk[i])
        left, right, up = canvas(made)
        size = (left + right, up + 9, left, up)
        half = 0
        for _t, _c, on, _l, p in made:  # its trunk over the roots, as far as it goes without a gap
            row = on[max(0, p[1] - 11):p[1] - 4].mean(0) > 0.55
            l = r = min(max(p[0], 0), len(row) - 1)
            while l > 0 and row[max(0, l - 3):l].any(): l -= 1
            while r < len(row) - 1 and row[r + 1:r + 4].any(): r += 1
            half = max(half, min((r - l) / 2, 21))
        half = max(half, 6)
        bases[name] = {"base": [left, up], "oval": [int(max(11, half * 1.6)), int(max(6, half * 0.62))], "cut": 9, "wide": int(half * 2)}
        for tail, c, on, leaf, p in made:
            m = on & (leaf > 0.22)
            r = F.rng(name)
            shade = [(half * 1.3, 3, 4.5, 105, 0), (max(min(left, right) * 0.72, half * 1.7), 7, 8, 40 if m.sum() > 500 else 22, 2)]
            F.keep(F.finish(c, on, p, size, shade, 36), name + tail)
            if LEAVES[land][i] == "g":
                F.keep(F.finish(F.tint(c, m, F.GOLD, F.RUSSET, r, 11), on, p, size, shade, 36), name + tail, "autumn")
            F.keep(F.finish(F.snow(F.cold(c, on, 0.25), on, r, 2, 0.75, 3), on, p, size, shade, 34), name + tail, "winter")
            F.keep(F.finish(F.dusk(c, on, on & False, r), on, p, size, shade, 28), name + tail, "long_dusk")
        print(name, size, bases[name]["oval"])
    for kind, row, what, k in (("edge", R[1], border, 0.20), ("low", R[2], low, 0.108)):
        for i, a in enumerate(row):
            name = f"land_{land}_{kind}_{i + 1}"
            kk = 0.155 if land == "deep" and kind == "edge" else k
            made = both(name, a, kk, 0.75 if kind == "edge" else 0.9, 0.5, 0.7 if kind == "edge" else 0.9)
            left, right, up = canvas(made)
            size = (left + right, up + 5, left, up)
            bases[name] = {"base": [left, up], "hull": max(6, min(15, int(up * 0.30))), "what": what[i], "kind": kind, "hangs": f"{land}_{kind}_{i + 1}" in HANGS}
            for tail, c, on, leaf, p in made:
                r = F.rng(name)
                F.keep(F.finish(c, on, p, size, "own", 30), name + tail)
                F.keep(F.finish(F.snow(F.cold(c, on, 0.25), on, r, 1 if kind == "low" else 2, 0.8, 2), on, p, size, "own", 28), name + tail, "winter")
                F.keep(F.finish(F.dusk(c, on, on & False, r), on, p, size, "own", 24), name + tail, "long_dusk")
    for i, a in enumerate(R[3]):  # flat on the ground, their rims frayed into it
        name = f"land_{land}_flat_{i + 1}"
        if name == "land_ash_flat_4":  # (soles of our time)
            a = a[:, ::-1] * 0 + R[3][0][np.arange(a.shape[0]) * R[3][0].shape[0] // a.shape[0]][:, np.arange(a.shape[1]) * R[3][0].shape[1] // a.shape[1]]
        c, on, leaf = F.small(a, {("bear", 1): .25, ("moss", 2): .25}.get((land, i), 0.19), 0.42, 0.5)
        h, w = on.shape
        y, x = np.mgrid[0:h, 0:w]
        r = F.rng(name)
        rim = F.nd.distance_transform_edt(np.pad(on, 1))[1:-1, 1:-1]
        thin = rim[on].mean() < 3.4  # leaves, roots: every px counts
        al = np.where(on, 0.86 if thin else np.clip(0.30 + rim * 0.16, 0, 0.94), 0) * np.where(r.random(on.shape) < (1.0 if thin else np.clip(rim / 4.0, 0.35, 1)), 1, 0)
        for season, q in ((None, c), ("winter", F.cold(c * 0.55 + 105, on, 0.3)), ("long_dusk", F.dusk(c, on, on & False, r))):
            F.keep(Image.fromarray(np.dstack([np.clip(q, 0, 255), al * 255]).astype("uint8")), name, season)
        bases[name] = {"base": [w // 2, h // 2], "what": "f", "kind": "flat"}


def grounds():
    im = Image.open(os.path.join(F.SRC, "grounds.png")).convert("RGB")
    w, h = im.width // 4, im.height // 2
    out = np.zeros((128, 128 * 7, 3), "uint8")
    # how much of its own contrast and color each keeps, how light it is: things and fighters must stand out from it
    for i, (calm, sat, lit, k) in enumerate([(0.95, 0.8, 84, 128), (0.72, 0.85, 74, 140), (0.66, 0.85, 80, 140), (0.5, 0.95, 82, 130), (0.62, 0.9, 74, 140), (0.75, 0.9, 62, 140), (0.60, 0.85, 88, 140)]):
        x, y = i % 4 * w, i // 4 * h
        part = np.asarray(im.crop((x + 8, y + 8, x + w - 8, y + h - 8)).resize((k, k), Image.BOX)).astype(float)
        a = G.quilt(part, 128)
        g = a @ np.array([0.3, 0.59, 0.11])
        a = (g[..., None] + (a - g[..., None]) * sat)
        a = np.clip((a - g.mean()) * calm + lit, 0, 255)
        q = Image.fromarray(a.astype("uint8")).quantize(18, Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
        out[:, i * 128:(i + 1) * 128] = np.asarray(q)
    Image.fromarray(out).save(os.path.join(HERE, "grounds.png"))


if __name__ == "__main__":
    for land, (tall, what, green) in LANDS.items():
        a = F.sheet(land)
        y = int(a.shape[0] * CUT[land] / 100)
        up, low = F.cells(a[:y], 1, 4), F.cells(np.where((np.arange(a.shape[0]) >= y)[:, None, None], a, 0), 4, 4)
        C = {**up, **low}
        trees(land, C, tall, green)
        things(land, C, what)
    for land in MORE:
        more(land)
    grounds()
    json.dump(bases, open(os.path.join(F.SRC, "bases.json"), "w"), indent=1, default=int)
