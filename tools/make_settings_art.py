"""Pixel-art pieces of the settings screen (Esc): assets/art/ui/settings/.

- panel.png          dark slate panel with a bevelled edge and cream filigree corner brackets
- ribbon.png         green cloth banner with folded tails, for the "SETTINGS" title
- knob.png           cream diamond: the slider handle
- knob_end.png       small hollow diamond at each end of a slider
- bullet.png         small diamond marking the selected row
- ribbon_wide.png    the banner over the menu's page
- tab.png, tab_on.png  a category plate with pointed ends (plain iron; lit brass with a leaf pattern)
- icon_<name>.png    small pictures: the categories, the elements, mouse buttons, a lock

Original drawings in a dark medieval look (slate, parchment cream, banner green), lit from the
top-left. Layout and colours must match game/ui/settings_menu.gd.
Run: python3 tools/make_settings_art.py
"""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/art/ui/settings"

PANEL_W, PANEL_H = 232, 116
RIBBON_W, RIBBON_H = 96, 19


def c(h: str, a: int = 255) -> tuple[int, int, int, int]:
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


INK = c("0c1014")  # outlines
SLATE = c("182029")
SLATE_LIT = c("242e3a")
SLATE_DARK = c("10151b")
CREAM = c("caa982")
CREAM_SHADE = c("8a7356")
GREEN = c("397a41")
GREEN_LIT = c("4f9a57")
GREEN_DARK = c("25552c")
GREEN_DEEP = c("193d1f")


def put(img: Image.Image, x: int, y: int, col: tuple[int, int, int, int]) -> None:
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), col)


def panel() -> Image.Image:
    w, h = PANEL_W, PANEL_H
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for y in range(h):
        for x in range(w):
            img.putpixel((x, y), SLATE)
    # Bevel: outline, lit top/left, dark bottom/right, then a faint inner groove.
    for x in range(w):
        put(img, x, 0, INK)
        put(img, x, h - 1, INK)
        put(img, x, 1, SLATE_LIT)
        put(img, x, h - 2, SLATE_DARK)
    for y in range(h):
        put(img, 0, y, INK)
        put(img, w - 1, y, INK)
        put(img, 1, y, SLATE_LIT)
        put(img, w - 2, y, SLATE_DARK)
    for x in range(5, w - 5):
        put(img, x, 5, SLATE_DARK)
        put(img, x, h - 6, SLATE_LIT)
    for y in range(5, h - 5):
        put(img, 5, y, SLATE_DARK)
        put(img, w - 6, y, SLATE_LIT)
    # Corner filigree: an L bracket with a stepped inner curl and a dot, mirrored to each corner.
    bracket = [
        "CCCCCCCCCCC.",
        "CSSSSSSSSSS.",
        "CS..........",
        "CS.CCCC.....",
        "CS.CS.......",
        "CS.C..C.....",
        "CS.C........",
        "CS..........",
        "CS..C.......",
        "CS..........",
        "CS..........",
        "............",
    ]
    for (fx, fy) in ((False, False), (True, False), (False, True), (True, True)):
        for by, row in enumerate(bracket):
            for bx, ch in enumerate(row):
                if ch == ".":
                    continue
                x = 3 + bx
                y = 3 + by
                if fx:
                    x = w - 1 - x
                if fy:
                    y = h - 1 - y
                put(img, x, y, CREAM if ch == "C" else CREAM_SHADE)
    return img


def ribbon(w: int = RIBBON_W) -> Image.Image:
    h = RIBBON_H
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    tail = 9  # width of each folded tail
    body_top, body_bottom = 1, h - 4
    # Tails: lower and darker, notched at the outer end, behind the body.
    for side in (0, 1):
        for i in range(tail + 2):
            x = i if side == 0 else w - 1 - i
            top, bottom = 5, h - 1
            for y in range(top, bottom + 1):
                mid = (top + bottom) / 2
                if i < 4 and abs(y - mid) < 4 - i:
                    continue  # the swallow-tail notch
                edge = y in (top, bottom) or i == 0 or (i < 4 and abs(y - mid) < 5 - i)
                put(img, x, y, INK if edge else GREEN_DARK)
            # fold shadow where the tail tucks behind the body
            if i in (tail, tail + 1):
                for y in range(top + 1, bottom):
                    put(img, x, y, GREEN_DEEP)
    # Body.
    for y in range(body_top, body_bottom + 1):
        for x in range(tail, w - tail):
            if y in (body_top, body_bottom) or x in (tail, w - tail - 1):
                col = INK
            elif y == body_top + 1:
                col = GREEN_LIT
            elif y >= body_bottom - 1:
                col = GREEN_DARK
            else:
                col = GREEN
            put(img, x, y, col)
    # Little cloth wrinkles.
    for x in range(tail + 6, w - tail - 6, 13):
        put(img, x, body_top + 2, GREEN_LIT)
        put(img, x + 1, body_bottom - 2, GREEN_DARK)
    return img


def diamond(size: int, hollow: bool) -> Image.Image:
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    r = size // 2
    for y in range(size):
        for x in range(size):
            d = abs(x - r) + abs(y - r)
            if d > r:
                continue
            if d == r:
                col = INK
            elif hollow and d < r - 1:
                col = SLATE
            elif x + y < size - 1 and d == r - 1:
                col = c("efdcb6")  # lit upper-left facet
            elif d == r - 1:
                col = CREAM_SHADE
            else:
                col = CREAM
            put(img, x, y, col)
    return img


TAB_W, TAB_H = 132, 17


def tab(on: bool) -> Image.Image:
    """A plate with pointed ends: a dark one with an iron edge, or the chosen one in brass."""
    w, h = TAB_W, TAB_H
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    mid = h // 2
    edge, edge_low = (c("f3dfae"), c("a37a42")) if on else (c("8d8a86"), c("4a4a4c"))
    for y in range(h):
        inset = abs(y - mid)
        for x in range(inset, w - inset):
            d = min(x - inset, w - 1 - inset - x, y, h - 1 - y)
            if d == 0:
                col = INK
            elif d == 1 or (x - inset == 2 and d == 2) or (w - 1 - inset - x == 2 and d == 2):
                col = edge if y <= mid else edge_low
            elif on:
                f = y / (h - 1)
                a, b = (176, 134, 84), (112, 76, 44)
                col = tuple(int(a[i] + (b[i] - a[i]) * f) for i in range(3)) + (255,)
            else:
                f = y / (h - 1)
                a, b = (30, 32, 36), (14, 16, 19)
                col = tuple(int(a[i] + (b[i] - a[i]) * f) for i in range(3)) + (238,)
            put(img, x, y, col)
    if on:  # a row of little oak leaves pressed into the brass
        leaf = ["..o..", ".ooo.", "ooooo", ".ooo.", "..o..", "..o.."]
        for x0 in range(14, w - 18, 11):
            for ly, row in enumerate(leaf):
                for lx, ch in enumerate(row):
                    if ch == "o":
                        put(img, x0 + lx, mid - 3 + ly, c("93683c") if lx != 2 else c("a0744a"))
    return img


# Small pictures. C cream, L light, D shade, K ink, S steel, s dark steel, B wood, R red, O orange, Y yellow,
# G green.
COLORS = {"T": (110, 190, 255, 255), "C": CREAM, "L": c("efdcb6"), "D": CREAM_SHADE, "K": INK, "S": c("c6ccd2"), "s": c("7d858e"), "B": c("7a5638"),
          "R": c("c0392b"), "O": c("e8792a"), "Y": c("ffd65c"), "G": GREEN_LIT}
ICONS = {
    "audio": ["....C......", "...CC...C..", "..CCC.C..C.", "CCCCC..C.C.", "CCCCC..C.C.", "CCCCC..C.C.", "..CCC.C..C.",
              "...CC...C..", "....C......"],
    "controls": [".CCCCCCCCC.", "C.........C", "C.C.C.C.C.C", "C.........C", "C..C.C.C..C", "C.........C", "C..CCCCC..C",
                 "C.........C", ".CCCCCCCCC."],
    "keys": ["CCCCCCCCCCC", "CDDDDDDDDDC", "CDCCCCCCCDC", "CDCKKCKKCDC", "CDCKKKKCCDC", "CDCKKCKKCDC", "CDCCCCCCCDC", "CDDDDDDDDDC", "CCCCCCCCCCC"],
    "combos": ["S.........S", "SS.......SS", ".SS.....SS.", "..SS...SS..", "...SS.SS...", "....SSS....", "...SS.SS...",
               "D.SS...SS.D", ".DS.....SD.", ".BD.....DB.", "B..D...D..B"],
    "monsters": ["CC.......CC", "CDC.....CDC", "CDDCCCCCDDC", ".CDDDDDDDC.", ".CDDDDDDDC.", ".CRDDDDDRC.", "..CDDDDDC..",
                 "...CDDDC...", "...CKKKC...", "....CCC...."],
    "items": ["...CCCCC...", "....CDC....", "...YYYYY...", "..CBBBBBC..", ".CBBBBBBBC.", "CBBBBBBBBBC", "CBBBYYYBBBC", "CBBBYDYBBBC",
              "CBBBYYYBBBC", ".CBBBBBBBC.", "..CCCCCCC.."],
    "town": [".....C.....", "....CBC....", "...CBBBC...", "..CBBBBBC..", ".CBBBBBBBC.", "CCCCCCCCCCC", ".CDDDDDDDC.", ".CDYDDKKDC.",
             ".CDDDDKKDC.", ".CCCCCCCCC."],
    "folk": ["...CCC.....", "..CCCCC....", "..CDDDC....", "..CDDDC.CC.", "...CCC.CDDC", ".BBBBB.CDDC", "BBBBBBB.CC.", "BBBBBBBRRRR", "BBBBBBBRRRR", "BBBBBBBRRRR"],
    "quests": [".CCCCCCCC..", "CD.......C.", "CDCCCCCC.C.", ".C.......C.", ".C.DDDDD.C.", ".C.......C.", ".C.DDD...C.",
               ".C.....RRC.", ".C.....RRC.", ".CCCCCCCCCC"],
    "save": [".CCCCCCCCC.", "CBBBBBBBBBC", "CBCCCCCCCBC", "CBCDDDDDCBC", "CBCCCCCCCBC", "CBBBBBBBBBC", "CBBBBBBBBBC",
             "CLLLLLLLLLC", "CDDDDDDDDDC", ".CCCCCCCCC."],
    "conquest": [".....C.....", "....CCC....", ".....C.....", "...CCCCC...", "....CDC....", "....CDC....", "....CDC....", "...CCDCC...", "..CCCDDCC..", ".CCCCCCCCC."],
    "coop": ["...CC......", "..CCCC.....", "..CCCC.DD..", "...CC.DDDD.", ".CCCCCDDDD.", "CCCCCC.DD..", "CCCCCCDDDD.",
             "CCCCCCDDDDD", "CCCCCCDDDDD", "CCCCCCDDDDD"],
    "display": ["CCCCCCCCCCC", "CBBBBBBBBBC", "CBBBBBLBBBC", "CBBLBBBBBBC", "CBBBBDBBBBC", "CBBBDDDBBBC", "CBDBDDDDBBC",
                "CDDDDDDDDBC", "CCCCCCCCCCC", "....CCC....", "..CCCCCCC.."],
    "resume": ["CC.........", "CCCC.......", "CCCCCC.....", "CCCCCCCC...", "CCCCCCCCCC.", "CCCCCCCC...", "CCCCCC.....",
               "CCCC.......", "CC........."],
    "slash": [".........SS", "........SLS", ".......SLS.", "......SLS..", ".....SLS...", "....SLS....", "D..SLS.....",
              ".DSLS......", "..DS.......", ".B.D.......", "B...D......"],
    "blunt": [".....ssss..", "....sSSSSs.", "...sSSSSSSs", "...sSSSSSSs", "...sSSSSSSs", "....sSSSSs.", "...BBssss..",
              "..BB.......", ".BB........", "BB.........", "B.........."],
    "pierce": [".......SSSS", "........SSS", ".......BSSS", "......BB..S", ".....BB....", "....BB.....", "...BB......",
               "..BB.......", ".BB........", "BB.........", "R.........."],
    "lightning": ["......TTT..", ".....TTT...", "....TTT....", "...TTT.....", "..TTTTTTT..", "....TTTTT..", ".....TTT...", "....TTT....", "...TTT.....", "...TT......", "..T........"],
    "fire": [".....O.....", ".....OO....", "...O.OO....", "...OOOOO...", "..OOOOOOO..", ".OOOYYOOO..", ".OOYYYYOO..",
             ".OOYLLYOO..", ".OOYLLYOO..", "..OOYYOO...", "...OOOO...."],
    "lmb": ["..CCCCC..", ".RRRCDDC.", "RRRRCDDDC", "RRRRCDDDC", "RRRRCDDDC", "CCCCCCCCC", "CDDDDDDDC", "CDDDDDDDC", "CDDDDDDDC",
            "CDDDDDDDC", ".CDDDDDC.", "..CCCCC.."],
    "rmb": ["..CCCCC..", ".CDDCRRR.", "CDDDCRRRR", "CDDDCRRRR", "CDDDCRRRR", "CCCCCCCCC", "CDDDDDDDC", "CDDDDDDDC", "CDDDDDDDC",
            "CDDDDDDDC", ".CDDDDDC.", "..CCCCC.."],
    "wheel": ["..CCCCC..", ".CDDRDDC.", "CDDRRRDDC", "CDDRRRDDC", "CDDRRRDDC", "CDDDRDDDC", "CDDDDDDDC", "CDDDDDDDC", "CDDDDDDDC",
              "CDDDDDDDC", ".CDDDDDC.", "..CCCCC.."],
    "lock": ["..sss..", ".s...s.", ".s...s.", "sssssss", "sSSSSSs", "sSSKSSs", "sSSKSSs", "sssssss"],
}


def icon(rows: list[str]) -> Image.Image:
    img = Image.new("RGBA", (max(map(len, rows)), len(rows)), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in COLORS:
                put(img, x, y, COLORS[ch])
    return img


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    panel().save(OUT / "panel.png")
    ribbon().save(OUT / "ribbon.png")
    ribbon(168).save(OUT / "ribbon_wide.png")
    tab(False).save(OUT / "tab.png")
    tab(True).save(OUT / "tab_on.png")
    for name, rows in ICONS.items():
        icon(rows).save(OUT / f"icon_{name}.png")
    diamond(9, False).save(OUT / "knob.png")
    diamond(7, True).save(OUT / "knob_end.png")
    diamond(5, False).save(OUT / "bullet.png")
    print("wrote", OUT)


if __name__ == "__main__":
    main()
