#!/usr/bin/env python3
"""The painted clock, map frame, buttons and small icons of the HUD, cut from OpenArt sheets (assets/art/ui/hud/source/oa_clock, oa_map, oa_dial, oa_icons)
into assets/art/ui/hud/frame/, FINE (4) px for one of the screen's 640 x 360, as the action bar's (tools/make_action_bar_art.py).
clock.png    a slim ring (hole clear) and the plate for two lines of words (he found the raven and the big frames too much: slim_ring)
sky.png      three round skies side by side, 176 px each: day, dusk, night        hand.png  the clock's hand, its pivot is the ring at its foot
map.png      the map's slim ring and the name plate                                ring.png  the big button's ring      plaque.png  a key's little plate
icons.png    96 x 96 each, 5 x 5: HudArt.ICONS has their names
Prints where things are, in units.   python3 tools/make_hud_paintings.py      then import"""
import numpy as np
from PIL import Image
from scipy.ndimage import label, map_coordinates

import make_action_bar_art as bar

FINE = bar.FINE


def rgba(name: str) -> np.ndarray:
    a = np.asarray(Image.open(bar.HUD / f"source/{name}.png").convert("RGBA")).astype(float) / 255
    a[..., 3] = np.clip((a[..., 3] - 0.5) / 0.45, 0, 1)
    return a


def fitted(a: np.ndarray, unit: float) -> np.ndarray:
    """Cut to what is there, then smaller: `unit` px of it for one of the screen."""
    ys, xs = np.nonzero(a[..., 3] > 0.5)
    x0, y0, x1, y1 = max(xs.min() - 3, 0), max(ys.min() - 3, 0), xs.max() + 4, ys.max() + 4
    a = a[y0:y1, x0:x1]
    w, h = int(np.ceil(a.shape[1] / unit)) * FINE, int(np.ceil(a.shape[0] / unit)) * FINE
    big = np.zeros((round(h * unit / FINE), round(w * unit / FINE), 4))
    big[:min(a.shape[0], big.shape[0]), :min(a.shape[1], big.shape[1])] = a[:big.shape[0], :big.shape[1]]
    return bar.sized(big, w, h)


def hole(a: np.ndarray, what: str) -> None:
    named, n = label(a[..., 3] < 0.5)
    sizes = [(int((named == i).sum()), i) for i in range(1, n + 1) if not (named[0] == i).any() and not (named[-1] == i).any()]
    yy, xx = np.nonzero(named == max(sizes)[1])
    print(what, a.shape[1] / FINE, "x", a.shape[0] / FINE, " hole at", (xx.min() + xx.max()) / 2 / FINE, (yy.min() + yy.max()) / 2 / FINE,
          "radius", (xx.max() - xx.min()) / 2 / FINE)


def slim_ring(a: np.ndarray, middle: tuple, inner: float, outer: float, hole_: float, much: float, parts: int, turn: float) -> np.ndarray:
    """A plain, thinner ring round a hole of `hole_` units, made of a clean quarter of a painted one (its lower left), laid round `parts` times, every
    other one mirrored: no antlers, no raven, no spikes. All in units; `much`: how much smaller the iron is."""
    side = int(np.ceil((hole_ + (outer - inner) * much) + 1)) * 2 * FINE
    yy, xx = (np.mgrid[:side, :side] + 0.5 - side / 2) / FINE
    r, way = np.hypot(xx, yy), (np.degrees(np.arctan2(yy, xx)) - 90 + turn) % 360
    each = 360 / parts
    k = np.floor(way / each)
    f = way / each - k
    f = np.where(k % 2 == 1, 1 - f, f)
    src = np.radians(90 + 90 * f)
    rr = inner + (r - hole_) / much
    at = [(middle[1] + rr * np.sin(src)) * FINE - 0.5, (middle[0] + rr * np.cos(src)) * FINE - 0.5]
    out = np.dstack([map_coordinates(a[..., i], at, order=1, mode="nearest") for i in range(4)])
    rim = np.clip((r - hole_ + 0.3) * FINE, 0, 1) * np.clip((hole_ + (outer - inner) * much - r) * FINE, 0, 1)
    out[..., 3] = np.maximum(out[..., 3], rim * 0.0) * rim
    return out


def over(under: np.ndarray, top: np.ndarray, x: int, y: int) -> None:
    spot = under[y:y + top.shape[0], x:x + top.shape[1]]
    al, was = top[..., 3:], spot[..., 3:]
    whole = al + was * (1 - al)
    spot[:] = np.dstack([(top[..., :3] * al + spot[..., :3] * was * (1 - al)) / np.maximum(whole, 1e-4), whole])


def main() -> None:
    # the clock
    a = bar.keyed("oa_clock")
    unit = 10.2
    tip, mid, more = 1396, 556, 144
    ring_edge = 612
    ring = a.copy()
    ring[:, ring_edge:] = 0
    plate = a[:, ring_edge - 40:tip].copy()
    plate[:436] = 0  # (the ring's own rim beside it)
    plate[671:] = 0
    row = plate[mid - more // 2:mid]
    small = plate[436:671].copy()  # as it was painted: two lines of words
    plate = np.concatenate([plate[:mid], row[::-1], row, plate[mid:]], 0)
    point = a[430:680, tip:]
    end = a[436:671, tip:]
    point = bar.sized(point, point.shape[1], 250 + more)
    tall = np.zeros((a.shape[0] + more, a.shape[1], 4))
    tall[:, ring_edge - 40:tip] = plate
    tall[430:430 + 250 + more, tip:] = point
    whole = np.zeros((a.shape[0] + more, a.shape[1], 4))
    whole[more // 2:more // 2 + a.shape[0]] = ring
    al = whole[..., 3:]
    out = np.dstack([whole[..., :3] * al + tall[..., :3] * (1 - al), al + tall[..., 3:] * (1 - al)])
    c = fitted(out, unit)
    ring = slim_ring(c, (29.6, 49.7), 21.2, 29.2, 15.5, 0.6, 6, 0.0)
    small = np.concatenate([small[:, :500], small[:, 620:], end], 1)  # shorter
    unit = 9.4
    small = bar.sized(small, round(small.shape[1] / unit * FINE), 25 * FINE)
    out = np.zeros((ring.shape[0], ring.shape[1] - 7 * FINE + small.shape[1], 4))
    over(out, small, ring.shape[1] - 7 * FINE, (ring.shape[0] - small.shape[0]) // 2)
    over(out, ring, 0, 0)
    bar.save(out, "clock")
    print("clock", out.shape[1] / FINE, out.shape[0] / FINE, "ring", ring.shape[0] / FINE, "plate from", ring.shape[1] / FINE - 7)
    # the skies, the hand, the ring, the plaque
    d = rgba("oa_dial")
    skies = [d[29:435, 58:468], d[27:433, 562:975], d[29:436, 1067:1480]]
    bar.save(np.concatenate([bar.sized(s, 176, 176) for s in skies], 1), "sky")
    h = fitted(d[455:975, 222:304], 520 / 26.0)
    bar.save(h, "hand")
    print("hand", h.shape[1] / FINE, h.shape[0] / FINE)
    bar.save(bar.sized(d[453:966, 505:1018], 50 * FINE, 50 * FINE), "ring")
    bar.save(bar.sized(d[643:796, 1084:1462], 28 * FINE, 11 * FINE), "plaque")
    # the map's frame, its plate a little smaller and nearer
    a = bar.keyed("oa_map")
    cut = 826
    upper, lower = a[:cut - 22].copy(), a[cut:]
    ys, xs = np.nonzero(lower[..., 3] > 0.5)
    lower = lower[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    lower = bar.sized(lower, round(lower.shape[1] * 0.86), round(lower.shape[0] * 0.86))
    out = np.zeros((1024, 1024, 4))
    out[:upper.shape[0]] = upper
    x = 511 - lower.shape[1] // 2
    y = upper.shape[0] - 8
    al = lower[..., 3:]
    spot = out[y:y + lower.shape[0], x:x + lower.shape[1]]
    spot[:] = np.dstack([lower[..., :3] * al + spot[..., :3] * (1 - al), al + spot[..., 3:] * (1 - al)])
    m = fitted(out, 6.5)
    ring = slim_ring(m, (63.4, 69.6), 44.4, 52.3, 36.0, 0.6, 6, 30.0)
    name = m[int(121.5 * FINE):int(144.5 * FINE), 20 * FINE:107 * FINE]
    name = bar.sized(name, 66 * FINE, 16 * FINE)
    out = np.zeros((ring.shape[0] + 11 * FINE, ring.shape[1], 4))
    over(out, ring, 0, 0)
    over(out, name, (ring.shape[1] - name.shape[1]) // 2, out.shape[0] - name.shape[0])
    bar.save(out, "map")
    print("map", out.shape[1] / FINE, out.shape[0] / FINE, "ring", ring.shape[0] / FINE)
    # the small icons: painted on black, the black taken out
    a = np.asarray(Image.open(bar.HUD / "source/oa_icons.png").convert("RGB")).astype(float) / 255
    sheet = np.zeros((5 * 96, 5 * 96, 4))
    for r in range(5):
        for c in range(5):
            p = a[max(round(115 + 193.6 * r) - 95, 0):round(115 + 193.6 * r) + 95, max(round(102 + 204 * c) - 100, 0):round(102 + 204 * c) + 100]
            v = p.max(-1)
            ys, xs = np.nonzero(v > 0.16)
            mx, my, half = (xs.min() + xs.max()) / 2, (ys.min() + ys.max()) / 2, max(np.ptp(xs), np.ptp(ys)) / 2 + 5
            x0, y0, s = int(mx - half), int(my - half), int(half * 2)
            box = np.zeros((s, s, 3))
            for yy in range(s):
                for_y = y0 + yy
                if 0 <= for_y < p.shape[0]:
                    lo, hi = max(x0, 0), min(x0 + s, p.shape[1])
                    box[yy, lo - x0:hi - x0] = p[for_y, lo:hi]
            al = np.clip((box.max(-1) - 0.035) / 0.2, 0, 1)
            rgb = np.clip(np.clip(box / np.maximum(al[..., None], 0.25), 0, 1) * 1.12, 0, 1)
            sheet[r * 96 + 2:r * 96 + 94, c * 96 + 2:c * 96 + 94] = bar.sized(np.dstack([rgb, al]), 92, 92)
    bar.save(sheet, "icons")


if __name__ == "__main__":
    main()
