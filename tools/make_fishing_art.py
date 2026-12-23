#!/usr/bin/env python3
"""Draws the fishing art into assets/art/fishing/ (hand-built pixel art, no PixelLab):

  fish_s / fish_m / fish_l / fish_xl / eel  fish seen from above under the water, head east, 4-frame
      tail beat in a horizontal strip; pale (tinted dark and see-through in the game, like the
      pond's fish critters), so one picture serves every species of that size.
  bobber.png        the float: red cap, white body, dark rim (5x7)
  bobber_low.png    the float half under (a nibble): just the cap (5x4)

Run: python3 tools/make_fishing_art.py
"""
import math
from pathlib import Path

from PIL import Image

OUT = Path(__file__).resolve().parent.parent / "assets" / "art" / "fishing"


def c(h: str, a: int = 255) -> tuple[int, int, int, int]:
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


EDGE, BODY, BACK, FIN = c("8f918a"), c("c4c6bd"), c("e8e8de"), c("a7a9a0")


def fish(w: int, h: int, frames: int = 4) -> Image.Image:
    """Top-down fish shadow: a tapered body (widest a third from the head), pectoral fins, a forked
    tail that beats side to side."""
    sheet = Image.new("RGBA", (w * frames, h), (0, 0, 0, 0))
    tail_len = max(2, w // 5)
    body_x0 = tail_len
    cy = (h - 1) / 2.0
    for f in range(frames):
        img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        px = img.load()
        sway = [0, 1, 0, -1][f % 4]
        for x in range(body_x0, w):
            t = (x - body_x0) / max(1, w - 1 - body_x0)  # 0 at the tail end of the body, 1 at the snout
            half = (h / 2.0 - 0.4) * math.sqrt(max(0.0, 1.0 - ((t - 0.5) / 0.53) ** 2))
            half = max(half, 0.6)
            bend = sway * (1.0 - t) * 0.9  # the rear of the body follows the tail a little
            for y in range(h):
                dy = y - cy - bend
                if abs(dy) <= half:
                    px[x, y] = BACK if abs(dy) < max(0.6, half * 0.35) and t < 0.95 else (
                        EDGE if abs(dy) > half - 0.8 else BODY)
        # pectoral fins, a third back from the head
        fx = body_x0 + int((w - body_x0) * 0.62)
        half_at = (h / 2.0 - 0.4)
        for s in (-1, 1):
            y = int(round(cy + s * (half_at + 0.6)))
            if 0 <= y < h:
                px[fx, y] = FIN
                px[fx - 1, y] = FIN
        # forked tail: two lobes spreading from the wrist, beating side to side
        top_spread = max(1.0, h / 2.0 - 0.5)
        for i in range(tail_len):
            x = tail_len - 1 - i  # i = 0 at the wrist
            k = (i + 1) / tail_len
            centre = cy + sway * k
            for s in (-1, 1):
                y = int(round(centre + s * top_spread * k))
                if 0 <= y < h:
                    px[x, y] = FIN
            if k < 0.6:
                px[x, int(round(centre))] = FIN
            elif h >= 9:
                for s in (-1, 1):
                    y = int(round(centre + s * top_spread * k * 0.5))
                    px[x, y] = EDGE
        sheet.paste(img, (f * w, 0))
    return sheet


def eel(w: int, h: int, frames: int = 4) -> Image.Image:
    """A long eel shadow swimming in an S: the wave travels down its body frame by frame."""
    sheet = Image.new("RGBA", (w * frames, h), (0, 0, 0, 0))
    cy = (h - 1) / 2.0
    for f in range(frames):
        img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        px = img.load()
        for x in range(w):
            t = x / (w - 1)  # 0 tail, 1 head
            amp = (h / 2.0 - 1.0) * (1.0 - t) ** 0.7
            y0 = cy + amp * math.sin(t * 9.0 - f * math.pi / 2.0)
            thick = 0.5 + 0.9 * min(1.0, t * 1.8) * (1.0 if t < 0.93 else 0.6)
            for y in range(h):
                if abs(y - y0) <= thick:
                    px[x, y] = BACK if abs(y - y0) < 0.5 else BODY
        sheet.paste(img, (f * w, 0))
    return sheet


def bobber() -> Image.Image:
    img = Image.new("RGBA", (5, 7), (0, 0, 0, 0))
    px = img.load()
    rows = ["..o..", ".oro.", "orrRo", "owwWo", "owwWo", ".owo.", "..o.."]
    cols = {"o": c("1f1910"), "r": c("a8382c"), "R": c("d0604a"), "w": c("c8c4ba"), "W": c("e8e4da")}
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in cols:
                px[x, y] = cols[ch]
    return img


def bobber_low() -> Image.Image:
    img = Image.new("RGBA", (5, 4), (0, 0, 0, 0))
    px = img.load()
    rows = ["..o..", ".oro.", "orrRo", ".ooo."]
    cols = {"o": c("1f1910"), "r": c("a8382c"), "R": c("d0604a")}
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in cols:
                px[x, y] = cols[ch]
    return img


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    art = {"fish_s": fish(11, 5), "fish_m": fish(15, 7), "fish_l": fish(21, 9), "fish_xl": fish(29, 13),
           "eel": eel(23, 7), "bobber": bobber(), "bobber_low": bobber_low()}
    for name, img in art.items():
        img.save(OUT / f"{name}.png")
        print(name, img.size)
    sheet = Image.new("RGBA", (130, 80), (40, 60, 64, 255))
    y = 2
    for name in ("fish_s", "fish_m", "fish_l", "fish_xl", "eel"):
        sheet.alpha_composite(art[name], (2, y))
        y += art[name].height + 3
    sheet.alpha_composite(art["bobber"], (120, 2))
    sheet.alpha_composite(art["bobber_low"], (120, 12))
    sheet.resize((sheet.width * 6, sheet.height * 6), Image.NEAREST).save("/tmp/fishing_art.png")


if __name__ == "__main__":
    main()
