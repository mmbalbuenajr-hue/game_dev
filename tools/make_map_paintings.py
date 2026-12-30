#!/usr/bin/env python3
"""The painted pieces of both maps, cut from OpenArt sheets (assets/art/ui/hud/source/oa_map_land, oa_map_frame, oa_map_pins) into assets/art/ui/hud/map/.
parchment.png, forest.png, water.png, leather.png    what the land is painted with (game/ui/map_land.gdshader); they join at their edges
frame.png    the world map's iron frame, 1792 x 1008 for the whole 640 x 360
pins.png     80 x 80 each, 6 x 6: MapArt.PINS has their names, the field of each shield in the colour of what it stands for
python3 tools/make_map_paintings.py      then import"""
import numpy as np
from PIL import Image

import make_action_bar_art as bar

OUT = bar.HUD / "map"
JOIN = 56  # px that melt into the other edge
# pin -> the colour of its field: what burns and works, water, ways to travel, danger, the dead, trades
FIELDS = {0: (150, 62, 18), 1: (38, 78, 104), 2: (104, 74, 30), 3: (110, 58, 26), 4: (34, 74, 98), 5: (84, 50, 122),
          6: (52, 86, 40), 7: (142, 106, 30), 8: (134, 20, 18), 9: (66, 68, 74), 10: (104, 74, 30)}
TRADE = (66, 50, 34)


def joined(a: np.ndarray) -> np.ndarray:
    """Its far edges melted into the near ones, so it can be laid side by side."""
    for axis in (0, 1):
        a = np.moveaxis(a, axis, 0)
        n = a.shape[0] - JOIN
        k = np.linspace(0, 1, JOIN)[:, None, None]
        head = a[:JOIN] * k + a[n:] * (1 - k)
        a = np.moveaxis(np.concatenate([head, a[JOIN:n]], 0), 0, axis)
    return a


def even(a: np.ndarray, much: float) -> np.ndarray:
    """Large blotches made calmer, so that the repeat isn't seen."""
    small = Image.fromarray(np.uint8(a.clip(0, 255))).resize((4, 4), Image.BOX).resize((a.shape[1], a.shape[0]), Image.BICUBIC)
    return a - (np.asarray(small).astype(float) - a.mean((0, 1))) * much


def main() -> None:
    OUT.mkdir(exist_ok=True)
    land = np.asarray(Image.open(bar.HUD / "source/oa_map_land.png").convert("RGB")).astype(float)
    for name, x, y, size in [("parchment", 0, 0, 256), ("forest", 512, 0, 384), ("water", 0, 512, 256), ("leather", 512, 512, 256)]:
        a = even(joined(land[y + 5:y + 507, x + 5:x + 507]), 0.8)
        Image.fromarray(np.uint8(a.clip(0, 255))).resize((size, size), Image.LANCZOS).save(OUT / f"{name}.png")
    frame = bar.keyed("oa_map_frame")
    Image.fromarray(np.uint8(frame.clip(0, 1) * 255)).save(OUT / "frame.png")
    pins = bar.keyed("oa_map_pins")
    sheet = np.zeros((480, 480, 4))
    for i in range(36):
        cx, cy = 85 + 170.6 * (i % 6), 88 + 170.6 * (i // 6)
        x, y = round(cx - 80), round(cy - 80)
        a = np.zeros((160, 160, 4))
        part = pins[max(y, 0):y + 160, max(x, 0):x + 160]
        a[max(-y, 0):max(-y, 0) + part.shape[0], max(-x, 0):max(-x, 0) + part.shape[1]] = part
        if i < 30:
            lum = a[..., :3].max(2)
            yy, xx = np.mgrid[:160, :160]
            field = np.clip((0.34 - lum) / 0.1, 0, 1) * (np.abs(xx - 80) < 47 - np.clip(yy - 80, 0, 99) ** 1.6 * 0.07) * (yy > 22) * (yy < 128)
            c = np.array(FIELDS.get(i, TRADE)) / 255
            shade = 0.55 + 1.5 * lum[..., None]
            a[..., :3] = a[..., :3] * (1 - field[..., None]) + c * shade * field[..., None]
        sheet[i // 6 * 80:i // 6 * 80 + 80, i % 6 * 80:i % 6 * 80 + 80] = bar.sized(a, 80, 80)
    Image.fromarray(np.uint8(sheet.clip(0, 1) * 255)).save(OUT / "pins.png")
    bg = Image.new("RGBA", (480, 480), (120, 100, 70, 255))
    bg.alpha_composite(Image.open(OUT / "pins.png"))
    bg.save("/tmp/pins_look.png")


if __name__ == "__main__":
    main()
