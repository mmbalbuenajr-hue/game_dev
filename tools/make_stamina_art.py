#!/usr/bin/env python3
"""The stamina gauge under the action bar (Hotbar) and the emblems of the Book of Monsters (MonsterPage), cut from two OpenArt sheets
(assets/art/ui/hud/source/oa_stamina.png, oa_monster_kinds.png):
hud/frame/stamina.png        the empty gauge, 236 x 9 units (4 px each), its hollow clear
hud/frame/stamina_full.png, stamina_spent.png   what is in it, green and ember red, 212 x 5 units
menu/kinds.png               ten round emblems, 96 x 96 each, in a row: MonsterPage.KINDS has their order
  python3 tools/make_stamina_art.py      then import"""
import numpy as np
from PIL import Image

import make_action_bar_art as bar

MENU = bar.HUD.parent / "menu"
W, H = 236, 9.0


def main() -> None:
    a = np.asarray(Image.open(bar.HUD / "source/oa_stamina.png").convert("RGBA")).astype(float) / 255
    print("alpha", a[..., 3].min(), a[..., 3].max())
    a[..., 3] = np.clip((a[..., 3] - 0.55) / 0.35, 0, 1)
    g = a[200:380]
    ys, xs = np.nonzero(g[..., 3] > 0.5)
    g = g[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    print("gauge", g.shape)
    # thicker than painted: 236 x 9
    bar.save(bar.sized(g, W * 4, round(H * 4)), "stamina")
    for name, y0, y1 in (("stamina_full", 470, 600), ("stamina_spent", 645, 775)):
        p = a[y0:y1]
        ys, xs = np.nonzero(p[..., 3] > 0.5)
        p = p[ys.min() + 3:ys.max() - 3, xs.min() + 8:xs.max() - 8].copy()
        p[..., 3] = 1
        print(name, p.shape)
        if name == "stamina_full":  # not so loud: moss
            grey = p[..., :3].mean(-1, keepdims=True)
            p[..., :3] = np.clip((p[..., :3] * 0.72 + grey * 0.28) * np.array([1.18, 0.95, 1.0]), 0, 1)
        bar.save(bar.sized(p, 212 * 4, 5 * 4), name)
    k = bar.keyed("oa_monster_kinds")
    row = np.zeros((96, 960, 4))
    for i in range(10):
        cx, cy = (122 + i % 5 * 226.5) * 2, (183 + i // 5 * 270) * 2
        cell = k[int(cy) - 225:int(cy) + 225, max(int(cx) - 225, 0):int(cx) + 225]
        ys, xs = np.nonzero(cell[..., 3] > 0.5)
        cell = cell[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        high = 94
        wide = round(cell.shape[1] * high / cell.shape[0])
        cell = bar.sized(np.clip(cell * np.array([1.15, 1.15, 1.15, 1]), 0, 1), min(wide, 96), high)
        x = i * 96 + (96 - cell.shape[1]) // 2
        row[1:95, x:x + cell.shape[1]] = cell
    Image.fromarray((row * 255).round().astype(np.uint8)).save(MENU / "kinds.png", optimize=True)


if __name__ == "__main__":
    main()
