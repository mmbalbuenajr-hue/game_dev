#!/usr/bin/env python3
"""The menu's painted pieces (SettingsMenu, MenuPage through MenuArt), cut from four OpenArt sheets (assets/art/ui/hud/source/oa_menu_frame, _parts, _icons, _board)
into assets/art/ui/menu/, drawn smoothly:
frame.png   the whole screen's iron, 1792 x 1008 for 640 x 360: a narrow frame for the pages' names, a wide one with its name plate, the long plate for the help line
bar / bar_lit / button / button_lit / tile / groove / molten .png    FINE (4) px for one of the screen's; MenuArt stretches their middles
knob, lamp, lamp_lit, up, down, star .png                            the small things
icons.png   96 x 96 each, 6 x 6: MenuArt.ICONS has their names
board.png / note_1..3.png / seal.png                                 the quests' notice board (made wider) and its scraps of parchment
  python3 tools/make_menu_paintings.py      then import"""
import numpy as np
from PIL import Image

import make_action_bar_art as bar

OUT = bar.HUD.parent / "menu"
FINE = 4


def save(a: np.ndarray, name: str) -> None:
    Image.fromarray((a.clip(0, 1) * 255).round().astype(np.uint8)).save(OUT / f"{name}.png", optimize=True)


def over(under: np.ndarray, top: np.ndarray, x: int, y: int) -> None:
    spot = under[y:y + top.shape[0], x:x + top.shape[1]]
    al, was = top[:spot.shape[0], :spot.shape[1], 3:], spot[..., 3:]
    whole = al + was * (1 - al)
    spot[:] = np.dstack([(top[:spot.shape[0], :spot.shape[1], :3] * al + spot[..., :3] * was * (1 - al)) / np.maximum(whole, 1e-4), whole])


def part(a: np.ndarray, box: tuple, w: float, h: float) -> np.ndarray:
    x0, y0, x1, y1 = box
    return bar.sized(a[y0:y1, x0:x1], round(w), round(h))


def frame(icons: np.ndarray) -> None:
    a = np.asarray(Image.open(bar.HUD / "source/oa_menu_frame.png").convert("RGBA")).astype(float) / 255
    a[..., 3] = np.clip((a[..., 3] - 0.45) / 0.45, 0, 1)
    out = np.zeros((1008, 1792, 4))
    # the narrow one: no ring at its top (the foot's bar instead), and a little narrower
    left = a[40:876, 12:464].copy()
    left[:, 444:, 3] *= np.arange(40, 876)[:, None].repeat(8, 1) < 0  # (the other's spikes)
    left[:130, 165:275] = 0
    foot = left[784 - 2:784 + 36, 165:275]
    row = np.nonzero(left[:130, 140, 3] > 0.5)[0]
    under = np.nonzero(left[700:, 140, 3] > 0.5)[0] + 700
    foot = left[under.min():under.max() + 1, 165:275]
    left[row.min():row.max() + 1, 165:275] = bar.sized(foot, 110, row.max() + 1 - row.min())
    left = np.concatenate([left[:, :118], left[:, 141:300], left[:, 323:]], 1)
    over(out, left, 2, 40)
    # the wide one: wider, its plate without the skull's snout, a smaller skull on top
    right = a[0:876, 466:1784].copy()
    mid = 1124 - 466
    solid = np.nonzero(right[:200, mid - 185, 3] > 0.5)[0]
    top, foot = solid.min(), solid.max()
    right[:top, mid - 200:mid + 200] = 0  # its horns
    plate = right[top:foot + 1, mid - 190:mid - 110].copy()
    plate[:12] = plate[-12:][::-1]
    for k in range(-165, 165, 80):  # the plate without the beast's snout, out of a clean piece of it
        wide = min(80, 165 - k)
        right[top:foot + 1, mid + k:mid + k + wide] = (plate if (k + 165) // 80 % 2 else plate[:, ::-1])[:, :wide]
    strip, strip2 = right[:, 150:190].copy(), right[:, 980:1020].copy()
    right = np.concatenate([right[:, :190], strip[:, ::-1], right[:, 190:980], strip2[:, ::-1], right[:, 980:]], 1)
    over(out, right, 1792 - right.shape[1] + 4, 0)
    skull = bar.sized(icons[0][5], 64, 64)
    cx = 1792 - right.shape[1] + 4 + mid + 40
    print("name plate's middle", cx / 2.8)
    over(out, skull, cx - 32, 0)
    # the long plate, a little lower
    over(out, a[884:980], 0, 884 + 14)
    save(out, "frame")
    holes(out)


def holes(a: np.ndarray) -> None:
    from scipy.ndimage import find_objects, label
    named, n = label(a[..., 3] < 0.4)
    for i, s in enumerate(find_objects(named)):
        if (named[s] == i + 1).sum() > 100000:
            print("  hole (units)", [round(v / 2.8, 1) for v in (s[1].start, s[0].start, s[1].stop, s[0].stop)])


def main() -> None:
    OUT.mkdir(exist_ok=True)
    i = bar.keyed("oa_menu_icons")
    icons = []
    sheet = np.zeros((576, 576, 4))
    for r in range(6):
        icons.append([])
        for c in range(6):
            x, y = round(170.67 * c), round(170.67 * r)
            cell = np.zeros((172, 172, 4))
            got = i[y:y + 171, x:x + 171]
            cell[:got.shape[0], :got.shape[1]] = got
            ys, xs = np.nonzero(cell[..., 3] > 0.5)
            cx, cy = (xs.min() + xs.max()) // 2, (ys.min() + ys.max()) // 2  # each in the middle, as big as it can be
            half = max(xs.max() - xs.min(), ys.max() - ys.min()) // 2 + 5
            big = np.zeros((172 * 3, 172 * 3, 4))
            big[172:344, 172:344] = cell
            cell = big[172 + cy - half:172 + cy + half, 172 + cx - half:172 + cx + half]
            icons[r].append(cell)
            sheet[r * 96:r * 96 + 96, c * 96:c * 96 + 96] = bar.sized(cell, 96, 96)
    save(sheet, "icons")
    frame(icons)
    p = bar.keyed("oa_menu_parts")
    for name, box, h in [("bar", (38, 27, 1313, 134), 16), ("bar_lit", (38, 159, 1313, 268), 16), ("button", (39, 321, 486, 449), 17), ("button_lit", (548, 321, 995, 449), 17),
                         ("tile", (1082, 295, 1271, 481), 36), ("groove", (39, 517, 1304, 569), 7), ("knob", (45, 720, 150, 825), 12), ("lamp", (209, 709, 336, 836), 14),
                         ("lamp_lit", (415, 708, 542, 836), 14), ("up", (825, 693, 924, 837), 9), ("down", (1001, 708, 1109, 837), 9), ("star", (1172, 708, 1309, 845), 9)]:
        w = (box[2] - box[0]) * h / (box[3] - box[1])
        save(part(p, box, w * FINE, h * FINE), name)
        print(name, round(w, 1), "x", h)
    save(part(p, (78, 608, 1262, 642), 1184 / 34 * 3 * FINE, 3 * FINE), "molten")  # only what glows
    # behind a chosen row: the ember, fading out to the right
    e = part(p, (62, 180, 1180, 248), 640, 64)
    e[..., 3] = np.linspace(1, 0, 640)[None, :] ** 1.3
    save(e, "ember")
    b = bar.keyed("oa_menu_board")
    board = b[20:977, 28:1293]
    more = board[:, 420:870]
    board = np.concatenate([board[:, :870], more, board[:, 870:]], 1)
    k = 2.6 / 4.1
    save(bar.sized(board, round(board.shape[1] * k), round(board.shape[0] * k)), "board")
    print("board", board.shape[1] / 4.1, board.shape[0] / 4.1)
    for n, box in enumerate([(1343, 38, 1737, 261), (1337, 287, 1728, 507), (1338, 534, 1733, 754)]):
        save(part(b, box, 92 * FINE, 62 * FINE), f"note_{n + 1}")
    save(part(b, (1436, 777, 1633, 975), 96, 96), "seal")


if __name__ == "__main__":
    main()
