#!/usr/bin/env python3
"""Draws the fishing art into assets/art/fishing/ (hand-built pixel art, no PixelLab):

  fish_s / fish_m / fish_l / fish_xl / eel  fish seen from above under the water, head east, 4-frame
      tail beat in a horizontal strip; pale (tinted dark and see-through in the game, like the
      pond's fish critters), so one picture serves every species of that size.
  bobber.png        the float: a goose-quill tip in a twine-bound cork (5x9), medieval style
  bobber_low.png    the float half under (a nibble): the quill and the cork's top (5x5)
  boat.png          the rowboat seen from above in 8 directions (rows, east first, clockwise) x 2 oar
                    strokes (columns), 52x44 cells, the seat at the middle; boat_front.png is its near
                    half only, drawn over him so he sits in it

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


FLOAT_COLS = {"o": c("2c2416"), "w": c("e8e4da"), "q": c("b0abb3"), "c": c("b8a070"), "C": c("92784b"),
              "b": c("573928")}


def _draw(rows: list[str]) -> Image.Image:
    img = Image.new("RGBA", (len(rows[0]), len(rows)), (0, 0, 0, 0))
    px = img.load()
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in FLOAT_COLS:
                px[x, y] = FLOAT_COLS[ch]
    return img


def bobber() -> Image.Image:
    """A medieval float: a goose-quill tip standing out of a cork body bound with a twine band."""
    return _draw(["..w..", "..w..", "..q..", ".oco.", "occCo", "obbbo", "occCo", ".oCo.", "..o.."])


def bobber_low() -> Image.Image:
    """The float pulled half under (a nibble): the quill and the top of the cork."""
    return _draw(["..w..", "..w..", "..q..", ".oco.", "occCo"])


# ---------------------------------------------------------------- the rowboat

BOAT_CELL = (52, 44)   # each picture; the hull's middle (the seat) at the cell's centre
BOAT_LEN, BOAT_WID = 34.0, 15.0
FORESHORTEN = 0.8      # the low top-down view squashes north-south distances


def _hull_half(u: float) -> float:
    """Half the hull's width at u along it (−stern .. +bow): a pointed bow, a blunt stern."""
    h = BOAT_WID / 2.0
    if u > 3.0:
        k = (u - 3.0) / (BOAT_LEN / 2.0 - 3.0)
        return h * max(0.0, 1.0 - k ** 1.7)
    if u < -BOAT_LEN / 2.0 + 4.0:
        k = (-BOAT_LEN / 2.0 + 4.0 - u) / 4.0
        return h * max(0.0, 1.0 - 0.45 * k ** 2) if u >= -BOAT_LEN / 2.0 else 0.0
    return h


def _to_local(x: float, y: float, ang: float) -> tuple[float, float]:
    """Screen offset from the centre -> (u along the boat, v across it)."""
    wy = y / FORESHORTEN
    ca, sa = math.cos(ang), math.sin(ang)
    return x * ca + wy * sa, -x * sa + wy * ca


def _to_screen(u: float, v: float, ang: float) -> tuple[float, float]:
    ca, sa = math.cos(ang), math.sin(ang)
    return u * ca - v * sa, (u * sa + v * ca) * FORESHORTEN


def boat(direction: int, oar: int) -> tuple[Image.Image, Image.Image]:
    """One rowboat picture (and its near half, drawn over him so his legs sit inside) heading in one of
    8 directions (0 east, clockwise), oars back (0) or forward (1)."""
    w, h = BOAT_CELL
    cx, cy = w / 2.0, h / 2.0
    ang = direction * math.pi / 4.0
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    rim, plank, plank2, floor, seat, side, wale = (c("2c2416"), c("824b39"), c("614030"), c("4d311f"),
                                                   c("a07368"), c("4d311f"), c("614030"))
    gunwale = c("b8a070")

    def inside(x: float, y: float) -> bool:
        u, v = _to_local(x, y, ang)
        return abs(v) <= _hull_half(u) and -BOAT_LEN / 2.0 <= u <= BOAT_LEN / 2.0

    for y in range(h):
        for x in range(w):
            sx, sy = x + 0.5 - cx, y + 0.5 - cy
            if inside(sx, sy):
                u, v = _to_local(sx, sy, ang)
                edge = _hull_half(u) - abs(v)
                if edge < 1.1 or u > BOAT_LEN / 2.0 - 1.2 or u < -BOAT_LEN / 2.0 + 1.0:
                    px[x, y] = rim
                elif edge < 2.2 or u > BOAT_LEN / 2.0 - 2.4:
                    px[x, y] = gunwale  # the lit top of the sides
                elif -1.6 <= u <= 1.6 or -BOAT_LEN / 2.0 + 2.0 <= u <= -BOAT_LEN / 2.0 + 4.0:
                    px[x, y] = seat  # the thwart he stands by, and the stern seat
                elif edge < 3.4:
                    px[x, y] = plank
                else:
                    px[x, y] = plank2 if int((v + 10) / 2.2) % 2 else floor
            else:
                # the hull's side, seen below its rim on the near (south) side
                for k in (1, 2, 3):
                    if inside(sx, sy - k):
                        px[x, y] = wale if k == 1 else side
                        if k == 3:
                            px[x, y] = c("291d0f")
                        break
    # oars from the oarlocks, swept back or forward
    for s in (-1, 1):
        sweep = (-0.55 if oar == 0 else 0.35)
        for i in range(2, 17):
            u = 0.5 + math.sin(sweep) * i * 0.9
            v = s * (BOAT_WID / 2.0 + math.cos(sweep) * i * 0.7)
            x, y = _to_screen(u, v, ang)
            ix, iy = int(math.floor(x + cx)), int(math.floor(y + cy))
            if 0 <= ix < w and 0 <= iy < h and px[ix, iy][3] == 0:
                px[ix, iy] = c("b8a070") if i < 12 else c("92784b")  # shaft, then the blade
    front = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    fp = front.load()
    for y in range(h):
        for x in range(w):
            if px[x, y][3] and y + 0.5 - cy > -1.0:
                fp[x, y] = px[x, y]
    return img, front


def boat_sheets() -> tuple[Image.Image, Image.Image]:
    """boat.png / boat_front.png: 8 directions down (east first, clockwise), 2 oar frames across."""
    w, h = BOAT_CELL
    full = Image.new("RGBA", (w * 2, h * 8), (0, 0, 0, 0))
    near = Image.new("RGBA", (w * 2, h * 8), (0, 0, 0, 0))
    for d in range(8):
        for f in range(2):
            a, b = boat(d, f)
            full.paste(a, (f * w, d * h))
            near.paste(b, (f * w, d * h))
    return full, near


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    art = {"fish_s": fish(11, 5), "fish_m": fish(15, 7), "fish_l": fish(21, 9), "fish_xl": fish(29, 13),
           "eel": eel(23, 7), "bobber": bobber(), "bobber_low": bobber_low()}
    art["boat"], art["boat_front"] = boat_sheets()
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
