#!/usr/bin/env python3
"""The painted clock, map frame, buttons and small icons of the HUD, cut from OpenArt sheets (assets/art/ui/hud/source/oa_clock, oa_map, oa_dial, oa_icons)
into assets/art/ui/hud/frame/, FINE (4) px for one of the screen's 640 x 360, as the action bar's (tools/make_action_bar_art.py).
clock.png    the ring (hole clear), the raven, the plate for the words (made higher in its middle, nothing is stretched but its point)
sky.png      three round skies side by side, 176 px each: day, dusk, night        hand.png  the clock's hand, its pivot is the ring at its foot
map.png      the map's ring, antlers, chains and the name plate                    ring.png  the big button's ring      plaque.png  a key's little plate
icons.png    96 x 96 each, 5 x 5: HudArt.ICONS has their names
Prints where things are, in units.   python3 tools/make_hud_paintings.py      then import"""
import numpy as np
from PIL import Image
from scipy.ndimage import label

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
    plate = np.concatenate([plate[:mid], row[::-1], row, plate[mid:]], 0)
    point = a[430:680, tip:]
    point = bar.sized(point, point.shape[1], 250 + more)
    tall = np.zeros((a.shape[0] + more, a.shape[1], 4))
    tall[:, ring_edge - 40:tip] = plate
    tall[430:430 + 250 + more, tip:] = point
    whole = np.zeros((a.shape[0] + more, a.shape[1], 4))
    whole[more // 2:more // 2 + a.shape[0]] = ring
    al = whole[..., 3:]
    out = np.dstack([whole[..., :3] * al + tall[..., :3] * (1 - al), al + tall[..., 3:] * (1 - al)])
    c = fitted(out, unit)
    bar.save(c, "clock")
    hole(c, "clock")
    col = c[:, int(c.shape[1] * 0.75), 3] > 0.5
    print("  plate y", np.nonzero(col)[0].min() / FINE, np.nonzero(col)[0].max() / FINE)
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
    bar.save(m, "map")
    hole(m, "map")
    ys, _ = np.nonzero(a[..., 3] > 0.5)
    print("  name plate y", (y - ys.min() + 3) / 6.5, (y + lower.shape[0] - ys.min() + 3) / 6.5)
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
