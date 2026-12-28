"""The farm's pictures (docs/farm.md), from sheets made with OpenArt (assets/art/farming/source, SOURCE.md): each piece is cut out, made as small
as the knight's world has it, brought to the game's colours and given a dark edge.
python3 tools/make_farm_art.py: writes assets/art/farming/plants.png + data/town/farm_plants.json (crops, flowers) and lantern.png. The pieces that stand
about (walls, barn, cart ...) go into the house's sheet: tools/make_home_art.py calls farm_parts()."""
import colorsys, json, os
import numpy as np
from PIL import Image
from collections import deque

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(HERE, "assets/art/farming/source")
OUT = os.path.join(HERE, "assets/art/farming")
CROPS_1 = ["wheat", "barley", "cabbage", "pumpkin", "carrot", "leek", "pea", "flax"]
CROPS_2 = ["turnip", "onion", "bean", "kale"]
FLOWERS = ["poppy", "cornflower", "daisy", "meadow"]
SCALE = {"wheat": 0.145, "barley": 0.135, "cabbage": 0.080, "pumpkin": 0.118, "carrot": 0.080, "leek": 0.095, "pea": 0.150, "flax": 0.110,
         "turnip": 0.078, "onion": 0.075, "bean": 0.105, "kale": 0.090, "poppy": 0.085, "cornflower": 0.085, "daisy": 0.080, "meadow": 0.085}
SHEETS = {}


def sheet(name):
    """The sheet with its background taken out: float RGBA, 0..1."""
    if name in SHEETS:
        return SHEETS[name]
    im = Image.open(os.path.join(SRC, name + ".png")).convert("RGBA")
    a = np.asarray(im).astype(float) / 255.0
    if name == "things":  # (it came with a real alpha, and a glow round everything)
        a[..., 3] = (a[..., 3] > 0.9).astype(float)
    else:
        rgb = a[..., :3]
        back = np.median(rgb.reshape(-1, 3), axis=0)
        flat = (np.abs(rgb - back).max(-1) < 0.055) & (rgb.max(-1) - rgb.min(-1) < 0.035)
        gone = np.zeros(flat.shape, bool)
        seen = np.zeros(flat.shape, bool)
        h, w = flat.shape
        for y0 in range(0, h, 3):
            for x0 in range(0, w, 3):
                if flat[y0, x0] and not seen[y0, x0]:
                    q, part = deque([(y0, x0)]), []
                    seen[y0, x0] = True
                    while q:
                        y, x = q.popleft()
                        part.append((y, x))
                        for v, u in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
                            if 0 <= v < h and 0 <= u < w and flat[v, u] and not seen[v, u]:
                                seen[v, u] = True
                                q.append((v, u))
                    if len(part) > 90:
                        ys, xs = zip(*part)
                        gone[list(ys), list(xs)] = True
        a[..., 3] = np.where(gone, 0.0, 1.0)
    SHEETS[name] = a
    return a


def tone(rgb, dark=0.90, dull=0.86):
    grey = rgb.mean(-1, keepdims=True)
    return np.clip((grey + (rgb - grey) * dull) * dark, 0, 1)


def small(a, k, edge=0.45, dark=0.90, dull=0.86, size=None, trim=True):
    """Made small by averaging, hard edges, few shades, the outermost pixels darkened."""
    ys, xs = np.nonzero(a[..., 3] > 0.5)
    if trim:
        a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    w, h = size or (max(1, round(a.shape[1] * k)), max(1, round(a.shape[0] * k)))
    pre = np.concatenate([a[..., :3] * a[..., 3:], a[..., 3:]], -1)
    chans = [np.asarray(Image.fromarray((pre[..., i] * 255).astype("uint8")).resize((w, h), Image.BOX)).astype(float) / 255 for i in range(4)]
    al = chans[3]
    rgb = np.stack(chans[:3], -1) / np.maximum(al, 1e-3)[..., None]
    rgb = np.clip((rgb - 0.5) * 1.12 + 0.5, 0, 1)  # (averaging takes the light and the dark out of it)
    on = al > 0.42
    rgb = tone(rgb, dark, dull)
    pad = np.pad(on, 1)
    rim = on & ~(pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:])
    rgb = np.where(rim[..., None], rgb * (1 - edge) + np.array([0.09, 0.055, 0.04]) * edge, rgb)
    rgb = np.round(rgb * 22) / 22
    out = np.zeros((h, w, 4), "uint8")
    out[..., :3] = (rgb * 255).astype("uint8")
    out[..., 3] = on * 255
    out[~on] = 0
    return Image.fromarray(out)


def unsoil(a, ground):
    """The mound of earth under a crop goes: the field has its own."""
    a = a.copy()
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    earth = (r > g * 1.12) & (g > b * 1.02) & (r < 0.50) & (r - b < 0.30)
    h = a.shape[0]
    band = np.arange(h)[:, None] > ground - 34
    a[..., 3] = np.where(band & earth, 0, a[..., 3])
    a[ground - 9:, :, 3] = 0
    # what is left loose in the band
    return a


def cells(name, row, rows=8, cols=6):
    a = sheet(name)
    H, W = a.shape[:2]
    on = a[..., 3] > 0.5
    # the rows are not quite even: the empty lines between them say where one ends
    full = np.nonzero(on.any(1))[0]
    bands, start = [], full[0]
    for p, q in zip(full[:-1], full[1:]):
        if q - p > 1:
            bands.append((start, p + 1)); start = q
    bands.append((start, full[-1] + 1))
    bands = [b for b in bands if b[1] - b[0] > 40]
    if len(bands) != rows:
        raise SystemExit("%s: %d rows seen, not %d: %s" % (name, len(bands), rows, bands))
    y0, y1 = bands[row]
    part = on[y0:y1]
    cols_ = np.nonzero(part.any(0))[0]
    runs, s = [], cols_[0]
    for p, q in zip(cols_[:-1], cols_[1:]):
        if q - p > 26:
            runs.append((s, p + 1)); s = q
    runs.append((s, cols_[-1] + 1))
    if len(runs) != cols:
        raise SystemExit("%s row %d: %d pieces" % (name, row, len(runs)))
    return [a[y0:y1, max(x0, 0):x1].copy() for x0, x1 in runs]


def plants():
    out = {}
    for name, crops in (("crops_1", CROPS_1), ("crops_2_and_flowers", CROPS_2 + FLOWERS)):
        for row, crop in enumerate(crops):
            for i, a in enumerate(cells(name, row)):
                if crop not in FLOWERS:
                    a = unsoil(a, a.shape[0])
                out["%s_%d" % (crop, i)] = small(a, SCALE[crop], edge=0.38)
    return out


def cut(name, box, k, **more):
    x0, y0, x1, y1 = box
    return small(sheet(name)[y0:y1, x0:x1].copy(), k, **more)


def stacked(boxes, w, hs):
    """Stones one behind the other: the top of a wall that runs away from us, a tile of it."""
    out = Image.new("RGBA", (w, 16))
    y = 0
    for box, h in zip(boxes, hs):
        im = small(sheet("lantern_walls_fences")[box[1]:box[3], box[0]:box[2]].copy(), 1, size=(w, h + 1), edge=0.55)
        out.alpha_composite(im, (0, y))
        y += h
    return out


def wattle_up():
    """Wattle that runs away from us: the weave seen from its edge, a stake's head every half tile."""
    im = Image.new("RGBA", (5, 16))
    ink, wood, lit, dim = (30, 19, 12, 255), (92, 62, 38, 255), (128, 92, 57, 255), (70, 46, 29, 255)
    for y in range(16):
        for x, c in enumerate((ink, dim if y % 3 else wood, wood if (y // 2) % 2 else lit, dim, ink)):
            im.putpixel((x, y), c)
    for y0 in (3, 11):
        for x in range(1, 4):
            im.putpixel((x, y0), (156, 116, 74, 255)); im.putpixel((x, y0 + 1), wood); im.putpixel((x, y0 + 2), ink)
    return im


SNOW = [(236, 242, 248), (205, 218, 232), (170, 188, 208)]


def snowed(im, cap=2, roof=0):
    """Snow on whatever looks up: `cap` px deep on every top edge, thick and patchy on a roof as far down as `roof`."""
    out, px = im.copy(), im.load()
    rng = np.random.default_rng(im.width * 31 + im.height)
    lump = np.asarray(Image.fromarray((rng.random((im.height // 3 + 2, im.width // 5 + 2)) * 255).astype("uint8")).resize((im.width, im.height), Image.BICUBIC)).astype(float) / 255
    for x in range(im.width):
        deep = 9
        for y in range(im.height):
            if px[x, y][3] == 0:
                deep = 0
                continue
            deep += 1
            light = sum(px[x, y][:3]) / 3
            if y < roof and (lump[y, x] > 0.30 or deep <= 3) and light > 38:
                out.putpixel((x, y), SNOW[0 if light > 128 else 1 if light > 84 else 2] + (255,))
            elif deep <= cap and light < 235:
                out.putpixel((x, y), SNOW[0 if deep == 1 else 1] + (255,))
    return out


def farm_parts():
    """Pieces of the house's sheet: name -> picture."""
    e, g, t = "lantern_walls_fences", "barn_apple_cart", "things"
    p = {}
    for i, x in enumerate((84, 460)):  # a stretch of wall is two tiles long
        a = sheet(e)[575:692, x:x + 266].copy()
        whole = small(a, 1, size=(32, 14), trim=False)
        p["field_wall_%d" % (i * 2)] = whole.crop((0, 0, 16, 14))
        p["field_wall_%d" % (i * 2 + 1)] = whole.crop((16, 0, 32, 14))
    p["field_wall"] = small(sheet(e)[575:692, 84:350].copy(), 1, size=(32, 14), trim=False)  # (the bag's picture)
    big, mid, low = (1400, 852, 1490, 912), (1552, 876, 1620, 922), (1680, 890, 1742, 928)
    p["field_wall_up_0"] = stacked((big, low, mid), 10, (6, 5, 5))
    p["field_wall_up_1"] = stacked((mid, big, low), 10, (5, 6, 5))
    p["field_stones"] = cut(e, (1100, 812, 1336, 946), 0.115)
    p["broken_wall"] = cut(e, (44, 812, 344, 952), 0.110)
    a = sheet(t)[1048:1220, 52:352].copy()
    whole = small(a, 1, size=(32, 14), trim=False, edge=0.2, dark=1.18)
    p["wattle_0"], p["wattle_1"] = whole.crop((0, 0, 16, 14)), whole.crop((16, 0, 32, 14))
    p["wattle"], p["wattle_up"] = whole, wattle_up()
    p["field_barn"] = cut(g, (60, 40, 1100, 604), 0.096)
    p["hayrick"] = cut(g, (1160, 66, 1740, 612), 0.084)
    for i, x in enumerate(((40, 446), (478, 890), (906, 1316), (1348, 1742))):
        p["apple_tree" + ("_spring", "", "_autumn", "_winter")[i]] = cut(g, (x[0], 636, x[1], 1016), 0.155)
    p["farm_cart_full"] = cut(g, (44, 1068, 418, 1300), 0.112)
    p["farm_cart"] = cut(g, (452, 1096, 794, 1296), 0.112)
    p["plough"] = cut(g, (794, 1106, 1170, 1280), 0.090)
    p["harrow"] = cut(g, (1184, 1160, 1482, 1276), 0.090)
    p["stook"] = cut(t, (46, 66, 318, 312), 0.088, dark=1.0)
    p["dung_heap"] = cut(t, (722, 436, 1040, 634), 0.100)
    p["wheelbarrow"] = cut(t, (1106, 424, 1424, 636), 0.092)
    p["beehives"] = cut(t, (1456, 440, 1766, 618), 0.100)
    p["basket_cabbage"] = cut(t, (56, 712, 306, 920), 0.062)
    p["basket_roots"] = cut(t, (412, 688, 656, 922), 0.062)
    p["pumpkin_pile"] = cut(t, (722, 726, 1030, 920), 0.076)
    man = sheet(t)[356:632, 404:666].copy()
    man[:74, 172:, 3] = 0  # (the crow on its arm: crows keep away from it)
    p["scarecrow"] = small(man, 0.128)
    post = sheet(e)[112:434, 426:634].copy()
    post[52:, 150:, 3] = 0  # without its lantern and chain
    arm = small(post, LAMP)
    p["lantern_post"] = Image.new("RGBA", (41, arm.height))  # (the post in the middle, the arm to the east: the hook at 38, 7)
    p["lantern_post"].paste(arm, (10, 0))
    roofs = {"field_barn": 25, "hayrick": 33}
    for n in ["field_wall_%d" % i for i in range(4)] + ["field_wall_up_0", "field_wall_up_1", "wattle_0", "wattle_1", "field_barn", "hayrick", "farm_cart", "farm_cart_full", "plough",
            "harrow", "dung_heap", "wheelbarrow", "beehives", "basket_cabbage", "basket_roots", "pumpkin_pile", "scarecrow", "lantern_post", "field_stones", "broken_wall"]:
        p[n + "_winter"] = snowed(p[n], 3 if n.startswith("field_wall") and "up" not in n else 2, roofs.get(n, 0))
    for n in ("field_wall_up_0", "field_wall_up_1"):  # (its whole top looks up)
        p[n + "_winter"] = snowed(p[n], 2, 16)
    return p


LAMP = 0.150
SWINGS = 13  # pictures, from -24 to 24 degrees


def scarecrow_sway(im):
    """The scarecrow's tunic and hat brim in the wind: 12 pictures of one long flap (columns), each 6 px wider than the thing itself."""
    n = 12
    out = Image.new("RGBA", ((im.width + 6) * n, im.height))
    px = im.load()
    red = lambda c: c[3] > 0 and c[0] > c[1] * 1.55 and c[0] > 60
    rows = [y for y in range(im.height) if sum(red(px[x, y]) for x in range(im.width)) > 3]
    top, hem = min(rows), max(rows)
    for i in range(n):
        f = Image.new("RGBA", (im.width + 6, im.height))
        for y in range(im.height):
            for x in range(im.width):
                c = px[x, y]
                if not c[3]:
                    continue
                d = 0.0
                if red(c) or (top + 3 <= y <= hem + 1 and c[0] < 60):  # the cloth and its dark edge: more toward the hem, and the sleeves' ends
                    hang = max((y - top - 2) / max(hem - top - 2, 1), 0)
                    out_ = abs(x - im.width / 2) / (im.width / 2)
                    d = (hang * 2.6 + (0.9 if out_ > 0.45 else 0) * out_) * (0.45 + 0.55 * np.sin(2 * np.pi * i / n - y * 0.42))
                X = x + 3 + int(round(d))
                f.putpixel((min(max(X, 0), f.width - 1), y), c)
        # close the seams a shifted row leaves
        q = f.load()
        for y in range(top, hem + 1):
            for x in range(1, f.width - 1):
                if not q[x, y][3] and q[x - 1, y][3] and q[x + 1, y][3]:
                    f.putpixel((x, y), q[x - 1, y])
        out.paste(f, (i * (im.width + 6), 0))
    return out


def lantern():
    """The lantern with its chain at every angle it swings to (columns), out and lit (rows): it hangs from the top middle of its cell, 32x24."""
    e = sheet("lantern_walls_fences")
    out = Image.new("RGBA", (32 * SWINGS, 48))
    for row, x in enumerate((584, 1268)):
        a = e[167:298, x:x + 62]
        for i in range(SWINGS):
            big = np.zeros((320, 214, 4))
            big[167:298, 76:138] = a
            im = Image.fromarray((np.concatenate([big[..., :3] * big[..., 3:], big[..., 3:]], -1) * 255).astype("uint8"))
            im = im.rotate(-24 + 4 * i, Image.BICUBIC, center=(107, 160))
            b = np.asarray(im).astype(float) / 255
            b[..., :3] /= np.maximum(b[..., 3:], 1e-3)
            pic = small(b[160:320], LAMP, size=(32, 24), trim=False, dark=1.0 if row else 0.9, dull=1.0 if row else 0.86)
            out.paste(pic, (32 * i, row * 24))
    return out


def main():
    pics = plants()
    W, x, y, row, where = 256, 0, 0, 0, {}
    for n in sorted(pics, key=lambda n: (-pics[n].height, n)):
        im = pics[n]
        if x + im.width + 1 > W:
            x, y, row = 0, y + row + 1, 0
        where[n] = [x, y, im.width, im.height]
        x += im.width + 1
        row = max(row, im.height)
    sheet_ = Image.new("RGBA", (W, y + row))
    for n, (px, py, w, h) in where.items():
        sheet_.paste(pics[n], (px, py))
    sheet_.save(os.path.join(OUT, "plants.png"))
    json.dump(where, open(os.path.join(HERE, "data/town/farm_plants.json"), "w"), indent=0, sort_keys=True)
    lantern().save(os.path.join(OUT, "lantern.png"))
    man = farm_parts()["scarecrow"]
    both = [scarecrow_sway(man), scarecrow_sway(snowed(man, 2))]
    flap = Image.new("RGBA", (both[0].width, man.height * 2))
    flap.paste(both[0], (0, 0)); flap.paste(both[1], (0, man.height))
    flap.save(os.path.join(OUT, "scarecrow_wind.png"))
    print("plants.png", sheet_.size, len(where))


if __name__ == "__main__":
    main()
