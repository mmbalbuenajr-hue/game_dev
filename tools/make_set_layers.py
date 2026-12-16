"""Worn look of the monster armour sets: the starter hood / tunic+belt / boots paperdoll layers
recoloured into each set's colours (taken from its monster's PixelLab palette).

Each pixel's brightness, ranked within its part, picks a step of the set's ramp (darkest = outline),
so shading and outlines keep their shape. Writes
assets/art/characters/peasant/paperdoll/sets/<set>/<part>_<anim>.png for every body animation;
the build turns them into layer SpriteFrames for the set's head / chest / feet pieces.
"""
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
PAPERDOLL = ROOT / "assets/art/characters/peasant/paperdoll"
ANIMS = ["walk", "idle", "fidget_scratch", "tool_chop", "tool_dig", "attack_strike"]
PARTS = ["head", "chest", "feet"]
# Dark -> light. Slime: olive jelly; wolf: grey-brown fur with cream; rootling: bark browns.
RAMPS = {
    "slimeguard": ["#151d0f", "#2c3320", "#3f4329", "#4e5430", "#616638", "#74783e", "#939a52"],
    "wolfpelt": ["#170f0e", "#2b2221", "#383130", "#4b4441", "#615952", "#88796b", "#b8a894"],
    "rootwarden": ["#120c0b", "#211615", "#302922", "#402c24", "#5a4032", "#7c5a45", "#8b664c"],
}
# Per part, a lift up the ramp so e.g. the boots don't vanish into the trousers.
LIFT = {"head": 0, "chest": 0, "feet": 0}


def hex_rgb(h: str) -> np.ndarray:
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)])


def luminance(rgb: np.ndarray) -> np.ndarray:
    return rgb[..., 0] * 0.299 + rgb[..., 1] * 0.587 + rgb[..., 2] * 0.114


def main() -> None:
    for part in PARTS:
        sheets = {a: np.array(Image.open(PAPERDOLL / f"{part}_{a}.png").convert("RGBA")).astype(int) for a in ANIMS}
        # Brightness levels of every colour this part uses, ranked (so each set uses its whole ramp).
        lum_all = np.concatenate([luminance(s[..., :3])[s[..., 3] > 0] for s in sheets.values()])
        levels = np.unique(np.round(lum_all))
        for set_id, ramp_hex in RAMPS.items():
            ramp = np.array([hex_rgb(h) for h in ramp_hex])
            out_dir = PAPERDOLL / "sets" / set_id
            out_dir.mkdir(parents=True, exist_ok=True)
            for anim, s in sheets.items():
                lum = np.round(luminance(s[..., :3]))
                rank = np.searchsorted(levels, lum) / max(len(levels) - 1, 1)
                idx = np.clip(np.round(rank * (len(ramp) - 1)).astype(int) + LIFT[part], 0, len(ramp) - 1)
                out = s.copy()
                out[..., :3] = ramp[idx]
                out[..., 3] = s[..., 3]
                Image.fromarray(out.astype(np.uint8), "RGBA").save(out_dir / f"{part}_{anim}.png")
        print(part, "levels", len(levels))


if __name__ == "__main__":
    main()
