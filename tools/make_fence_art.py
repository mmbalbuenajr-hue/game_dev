"""The wooden fences and gates (docs/farm.md "Fences and gates"), cut from the OpenArt sheet assets/art/farming/source/lantern_walls_fences.png: posts with their lashings,
logs whole and broken, and a gate leaf seen at every angle it swings to, each as it looks in every season.
fence_parts() goes into the house's sheet (tools/make_home_art.py); python3 tools/make_fence_art.py writes assets/art/farming/gate.png."""
import os
import numpy as np
from PIL import Image
from make_farm_art import sheet, small, snowed, OUT

K = 0.145
SEASONS = ["", "_spring", "_autumn", "_winter", "_long_dusk"]  # ("": summer, and wherever there are no seasons)
CELL, HINGE, TURNS = (40, 52), (20, 34), 36  # the gate's pictures: one every 10 degrees, clockwise from one that points east


def green(a):
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    return (g > r * 1.06) & (g > b * 1.15)


def wood(a, k, **more):
    """Weathered oak: the sheet's orange taken out, the grain kept."""
    a = a.copy()
    leaf = green(a)
    rgb = a[..., :3]
    grey = rgb.mean(-1, keepdims=True)
    aged = np.clip((grey + (rgb - grey) * 0.70 - 0.40) * 1.18 + 0.40, 0, 1) * np.array([0.98, 0.97, 0.96])
    a[..., :3] = np.where(leaf[..., None], rgb * np.array([0.72, 0.74, 0.7]), aged)
    return small(a, k, edge=0.34, dark=0.98, dull=0.96, **more)


def tops(im):
    """The pixels that look up: (x, y)."""
    px = im.load()
    return [(x, y) for x in range(im.width) for y in range(im.height) if px[x, y][3] and (y == 0 or not px[x, y - 1][3])]


def mix(c, d, k):
    return tuple(int(c[i] * (1 - k) + d[i] * k) for i in range(3)) + (255,)


def in_season(im, season, seed=1, vine=False, hang=True, cap=2):
    """A piece as the season leaves it: moss and shoots, sun-bleached with bindweed, wet with fallen leaves, under snow, or dead."""
    rng = np.random.default_rng(seed * 97 + len(season))
    out = im.convert("RGBA")
    a = np.asarray(out).astype(float)
    on = a[..., 3] > 0
    leaf = green(a / 255.0) & on
    y, x = np.indices(on.shape)
    grain = rng.random(on.shape)
    rgb = a[..., :3]
    if season == "":
        rgb[on & ~leaf] = np.clip(rgb[on & ~leaf] * np.array([1.10, 1.06, 0.98]) + 4, 0, 255)
    elif season == "_spring":
        moss = on & ~leaf & (grain < 0.10) & (rgb.sum(-1) > 150)
        rgb[moss] = rgb[moss] * 0.45 + np.array([84, 104, 46]) * 0.55
        rgb[leaf] = np.clip(rgb[leaf] * np.array([1.0, 1.12, 1.0]), 0, 255)
    elif season == "_autumn":
        rgb[on & ~leaf] *= np.array([0.86, 0.82, 0.82])
        light = rgb[leaf].mean(-1, keepdims=True)
        rgb[leaf] = np.clip(light * np.array([1.55, 1.22, 0.62]), 0, 255)
    elif season == "_winter":
        grey = rgb.mean(-1, keepdims=True)
        rgb[:] = np.where((on & ~leaf)[..., None], (grey + (rgb - grey) * 0.72) * np.array([0.92, 0.95, 1.02]), rgb)
        rgb[leaf] = np.clip(rgb[leaf].mean(-1, keepdims=True) * np.array([1.5, 1.6, 1.7]) + 40, 0, 255)
    else:
        grey = rgb.mean(-1, keepdims=True)
        rgb[:] = np.where(on[..., None], (grey + (rgb - grey) * 0.25) * np.array([0.78, 0.74, 0.86]), rgb)
        rot = on & (grain < 0.035)
        rgb[rot] = np.array([96, 74, 128])
    out = Image.fromarray(np.dstack([np.clip(rgb, 0, 255), a[..., 3]]).astype("uint8"))
    px = out.load()
    if season == "_spring":
        for x_, y_ in tops(out):
            if rng.random() < 0.30:
                out.putpixel((x_, y_), mix(px[x_, y_], (98, 122, 52), 0.75))
    elif season == "_autumn":
        for x_, y_ in tops(out):
            if rng.random() < 0.085:
                c = [(196, 104, 38), (206, 152, 52), (158, 62, 34)][rng.integers(3)]
                out.putpixel((x_, y_), c + (255,))
                if x_ + 1 < out.width and px[x_ + 1, y_][3]:
                    out.putpixel((x_ + 1, y_), mix(c, (60, 30, 16), 0.35))
    elif season == "_winter":
        bare, out = out, snowed(out, 2 if cap == 2 else 1)
        if cap < 2:  # (a gate that is used shakes its lower bars free)
            out.paste(bare.crop((0, 4, bare.width, bare.height)), (0, 4))
        px = out.load()
        for x_ in range(out.width if hang else 0):  # icicles under the logs
            for y_ in range(1, out.height - 3):
                if px[x_, y_ - 1][3] and not px[x_, y_][3] and rng.random() < 0.13:
                    for n in range(rng.integers(1, 4)):
                        if not px[x_, y_ + n][3]:
                            out.putpixel((x_, y_ + n), [(214, 232, 246), (182, 210, 234), (156, 190, 220)][n] + (255,))
    if vine and season in ("", "_spring", "_autumn"):
        green_ = {"": (88, 122, 52), "_spring": (104, 138, 60), "_autumn": (150, 96, 40)}[season]
        body = [x_ for x_ in range(out.width) if px[x_, 6][3]]
        left, right = min(body), max(body)
        for y_ in range(out.height - 3, 2, -1):  # bindweed round the post
            x_ = round((left + right) / 2 + (right - left) / 2 * np.sin(y_ * 0.95))
            for q, k in ((x_, 0.9), (x_ + 1, 0.55)):
                if 0 <= q < out.width and out.getpixel((q, y_))[3]:
                    out.putpixel((q, y_), mix(green_, (28, 34, 18), 1 - k))
            if y_ % 4 == 1 and season != "_autumn":
                q = min(max(x_ - 1, 0), out.width - 1)
                out.putpixel((q, y_), (232, 226, 214, 255) if season == "" else (126, 164, 72, 255))
    return out


def rails(box, lean=0.0):
    """The two logs between a pair of posts, 32 px long; `lean`: how far the sheet's drop, hi-res px, is taken out."""
    a = sheet("lantern_walls_fences")[box[1]:box[3], box[0]:box[2]].copy()
    a[green(a)] = 0
    if lean:
        b = np.zeros_like(a)
        for x in range(a.shape[1]):
            d = int(round(lean * (x / a.shape[1] - 0.5)))
            b[:, x] = np.roll(a[:, x], -d, axis=0)
        a = b
    return wood(a, 1, size=(32, 14), trim=False)


def post(x0):
    a = sheet("lantern_walls_fences")[1094:1244, x0 - 40:x0 + 40].copy()
    a[:104, :13, 3] = 0
    a[:104, 67:, 3] = 0
    return wood(a, K, size=(12, 21), trim=False)


def leaf():
    """A gate of four split bars pinned to two stiles, and the brace that keeps it from sagging; the light shows between the bars."""
    rng = np.random.default_rng(12)
    ink, low, mid, lit, pale = (38, 25, 17), (80, 56, 38), (118, 85, 58), (152, 114, 78), (180, 142, 100)
    im = Image.new("RGBA", (17, 17))
    put = lambda x, y, c: im.putpixel((x, y), c + (255,))
    for k in range(14):  # the brace, behind the bars, from the hinge's foot up to the latch
        y = 14 - round(k * 0.86)
        put(1 + k, y, mid); put(1 + k, y + 1, low)
    for n, y in enumerate((1, 5, 9, 13)):
        for x in range(17):
            dip = 1 if n in (0, 2) and 5 < x < 11 else 0  # (split wood is never straight)
            put(x, y + dip, pale if rng.random() < 0.22 else lit if rng.random() < 0.75 else mid)
            put(x, y + 1 + dip, low if rng.random() < 0.30 else mid)
            put(x, y + 2 + (dip if y < 13 else 0), ink)
    for x0 in (0, 14):  # the stiles
        for y in range(0, 17):
            put(x0 if x0 == 0 else x0 + 2, y, lit if y % 5 else pale); put(x0 + 1, y, mid if y % 4 else low); put(x0 + 2 if x0 == 0 else x0, y, ink)
        put(x0 if x0 == 0 else x0 + 2, 0, pale); put(x0 + 1, 0, pale)
        for y in (2, 6, 10, 14):
            put(x0 + 1, y, ink)  # the pegs
    return im


def gate_post():
    return wood(sheet("lantern_walls_fences")[804:934, 476:499].copy(), 1, size=(5, 23), trim=False)


def fence_parts():
    p = {}
    whole, broken = rails((142, 1120, 298, 1216)), rails((508, 1120, 664, 1216))
    uneven = rails((866, 1118, 996, 1222), 16)
    logs = [whole, whole.transpose(Image.FLIP_LEFT_RIGHT), uneven, broken]
    lying = wood(np.rot90(sheet("lantern_walls_fences")[1125:1163, 142:298], -1).copy(), 1, size=(5, 32), trim=False)
    posts = [post(110), post(110).transpose(Image.FLIP_LEFT_RIGHT), post(110)]
    for s in SEASONS:
        for i, im in enumerate(logs):
            p["rail_%d%s" % (i, s)] = in_season(im, s, 3 + i)
        for i in range(2):
            up = lying if i == 0 else lying.transpose(Image.FLIP_TOP_BOTTOM)
            up = in_season(up, s, 11 + i, hang=False)
            if s == "_winter":  # (all of it looks up)
                up = snowed(up, 1, 32)
            p["rail_up_%d%s" % (i, s)] = up
        for i, im in enumerate(posts):
            p["rail_post_%d%s" % (i, s)] = in_season(im, s, 21 + i, vine=i == 2, hang=False)
        p["gate_post%s" % s] = in_season(gate_post(), s, 31, hang=False)
    icon = Image.new("RGBA", (34, 22))
    icon.alpha_composite(p["rail_0"], (1, 4)); icon.alpha_composite(p["rail_post_0"], (0, 1)); icon.alpha_composite(p["rail_post_1"], (22, 1))
    p["fence"] = icon
    icon = Image.new("RGBA", (22, 23))
    icon.alpha_composite(leaf(), (3, 5)); icon.alpha_composite(p["gate_post"], (0, 0)); icon.alpha_composite(p["gate_post"], (17, 0))
    p["pen_gate"] = icon
    return p


def swung(im, angle):
    """The leaf turned about its hinge, seen from above and in front: its height stays upright, its foot swings over the ground."""
    n = 7
    tex = np.asarray(im.resize((im.width * n, im.height * n), Image.NEAREST)).astype(float) / 255
    H, L = tex.shape[:2]
    out = np.zeros((CELL[1] * n, CELL[0] * n, 4))
    a = np.deg2rad(angle)
    c, s = np.cos(a), np.sin(a)
    light = 0.80 + 0.20 * abs(c) - (0.07 if s > 0 else 0.0)
    rows = np.arange(H)
    ds = np.arange(0, L, 0.5)
    for w in sorted(np.arange(-10, 10.5, 1.0), key=lambda w: w * c):  # its thickness, the far side first
        shade = light * (1.0 if w * c > 7 or abs(c) < 0.25 else 0.66)
        for d in (ds if s >= 0 else ds[::-1]):
            x, y = int(HINGE[0] * n + d * c - w * s), int(HINGE[1] * n + d * s + w * c)
            col = tex[:, int(d)]
            to = y - H + rows
            ok = (to >= 0) & (to < out.shape[0]) & (col[:, 3] > 0.5)
            if 0 <= x < out.shape[1]:
                out[to[ok], x, :3] = col[ok, :3] * shade
                out[to[ok], x, 3] = 1
    al = out[..., 3].reshape(CELL[1], n, CELL[0], n).mean((1, 3))
    rgb = (out[..., :3] * out[..., 3:]).reshape(CELL[1], n, CELL[0], n, 3).mean((1, 3)) / np.maximum(al, 1e-3)[..., None]
    on = al > 0.45
    return Image.fromarray(np.dstack([np.where(on[..., None], np.clip(rgb, 0, 1) * 255, 0), on * 255]).astype("uint8"))


def main():
    out = Image.new("RGBA", (CELL[0] * TURNS, CELL[1] * len(SEASONS)))
    for row, s in enumerate(SEASONS):
        im = in_season(leaf(), s, 41, hang=False, cap=1)
        for i in range(TURNS):
            out.paste(swung(im, i * 10), (i * CELL[0], row * CELL[1]))
    out.save(os.path.join(OUT, "gate.png"))
    print("gate.png", out.size)


if __name__ == "__main__":
    main()
