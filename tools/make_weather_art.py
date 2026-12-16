"""Weather pixel art: assets/art/weather/.

- icon_<weather>.png  11x11 HUD icons, same style as assets/art/ui/icon_sun.png (dark outline,
                      two-tone fill): clear, overcast, light_rain, heavy_rain, thunderstorm, fog
- raindrop.png        1x8 falling streak (fades in from the top)
- splash.png          3 frames of 5x3, side by side: a drop hitting the ground

Run: python3 tools/make_weather_art.py
"""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/art/weather"

COLORS = {
    "o": (20, 18, 16, 255),       # outline (as the sun/moon icons)
    "L": (176, 171, 179, 255),    # light cloud
    "G": (139, 135, 142, 255),    # cloud shade
    "D": (98, 94, 104, 255),      # storm cloud
    "d": (72, 69, 78, 255),       # storm cloud shade
    "Y": (253, 224, 138, 255),    # sun / lightning light
    "S": (246, 179, 71, 255),     # sun
    "B": (122, 170, 214, 255),    # rain
    "b": (82, 122, 168, 255),     # rain, darker
    "W": (196, 196, 200, 255),    # fog light
    "F": (130, 128, 136, 255),    # fog shade
}

CLOUD_TOP = [
    "....ooo....",
    "..ooLLLo...",
    ".oLLLLLLoo.",
    "oLLLLLLLLLo",
    "oGGLLLLLGGo",
    ".ooooooooo.",
]
STORM_TOP = [
    "....ooo....",
    "..ooDDDo...",
    ".oDDDDDDoo.",
    "oDDDDDDDDDo",
    "oddDDDDDddo",
    ".ooooooooo.",
]

ICONS = {
    "clear": [
        ".....o.....",
        "..o..Y..o..",
        "...oYYYo...",
        "..oYSSSYo..",
        ".oYSSSSSYo.",
        "oYYSSSSSYYo",
        ".oYSSSSSYo.",
        "..oYSSSYo..",
        "...oYYYo...",
        "..o..Y..o..",
        ".....o.....",
    ],
    "overcast": [
        "...........",
        "...........",
        "...ooo.....",
        "..oLLLooo..",
        ".oLLLLLLLo.",
        "oLLLLLLLLLo",
        "oLLLLLLLLLo",
        "oGGLLLLLGGo",
        "oGGGGGGGGGo",
        ".ooooooooo.",
        "...........",
    ],
    "light_rain": CLOUD_TOP + [
        "..B....B...",
        "..b....b...",
        ".....B.....",
        ".....b.....",
        "...........",
    ],
    "heavy_rain": STORM_TOP + [
        ".B..B..B..B",
        "b..b..b..b.",
        ".B..B..B...",
        "b..b..b....",
        "...........",
    ],
    "thunderstorm": STORM_TOP + [
        "....YY..b..",
        "...YY..b...",
        "..YYYY.....",
        "....YY.....",
        "...Y.......",
    ],
    "fog": [
        "...........",
        ".WWWWWWW...",
        "...........",
        "...FFFFFFF.",
        "...........",
        ".WWWWWWWWW.",
        "...........",
        "..FFFFFF...",
        "...........",
        "....WWWWWW.",
        "...........",
    ],
}


def icon(rows: list[str]) -> Image.Image:
    assert len(rows) == 11 and all(len(r) == 11 for r in rows), rows
    img = Image.new("RGBA", (11, 11), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch != ".":
                img.putpixel((x, y), COLORS[ch])
    return img


def raindrop() -> Image.Image:
    img = Image.new("RGBA", (1, 8), (0, 0, 0, 0))
    for y in range(8):
        a = int(40 + 180 * y / 7)
        img.putpixel((0, y), (200, 214, 230, a))
    return img


def splash() -> Image.Image:
    frames = [
        [".....", "..x..", "....."],
        [".x.x.", "x...x", "....."],
        ["x...x", ".....", "....."],
    ]
    img = Image.new("RGBA", (15, 3), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        for y, row in enumerate(f):
            for x, ch in enumerate(row):
                if ch == "x":
                    img.putpixel((i * 5 + x, y), (200, 214, 230, 200 - i * 50))
    return img


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for name, rows in ICONS.items():
        icon(rows).save(OUT / f"icon_{name}.png")
    raindrop().save(OUT / "raindrop.png")
    splash().save(OUT / "splash.png")
    print("wrote", OUT)


if __name__ == "__main__":
    main()
