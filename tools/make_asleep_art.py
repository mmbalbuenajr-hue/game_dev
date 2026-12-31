#!/usr/bin/env python3
"""Wilkin asleep on the ground (game/npc/drunkard.gd): four ways to lie, 40 x 32 each, one beside the other. Made of his own figure as the game puts it together
(source/wilkin_poses.png: CharacterRig.still with `posed`, 72 x 72 each), laid down, his eyes shut.
"""
from pathlib import Path

import numpy as np
from PIL import Image

ART = Path(__file__).resolve().parent.parent / "assets/art/characters/townsfolk"
out = Image.new("RGBA", (160, 32))
poses = Image.open(ART / "source/wilkin_poses.png").convert("RGBA")
for n, turn in enumerate([90, -90, -90, 90]):  # head to the left, to the right ...
    a = np.array(poses.crop((n * 72, 0, n * 72 + 72, 72)))
    for y, x in zip(*np.nonzero((a[..., 3] > 0) & (a[..., 2].astype(int) > a[..., 0].astype(int) + 14))):  # what is blue of his eyes (and bits of the ground)
        a[y, x] = a[y + 1, x] if a[y + 1, x, 3] and a[y + 1, x, 2] < a[y + 1, x, 0] else a[y, x - 1]
    im = Image.fromarray(a)
    im = im.crop(im.getbbox()).rotate(turn, expand=True)
    out.alpha_composite(im, (n * 40 + (40 - im.width) // 2, 27 - im.height))
out.save(ART / "wilkin_asleep.png")
