#!/usr/bin/env python3
"""The wild animals and the swamp's creatures (docs/factions.md) on the mounts' skeleton: make_beasts.py does the cutting. Their pictures are the mounts' own
painted again without saddle and bridle, in the same places, so the joints measured there hold here too. A giant is made half as large as he is: the giants'
stage draws him twice as big.
  assets/art/monsters/<family>/source/<id>.png -> assets/art/monsters/wild/<id>.png, data/monsters/wild/<id>.json
  python3 tools/make_wild.py [id ...]      then import
"""
import copy
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import make_beasts as b  # noqa: E402

# id: (family, whose joints, px of the painting for one of the world, eyes or None = the same)
WILD = {
    "wildwolf": ("beasts", "wolf", 26.0, (250, 176, 50)), "direwolf": ("beasts", "wolf", 16.5, (236, 244, 190)), "wildboar": ("beasts", "boar", 26.0, (226, 120, 44)), "warboar": ("beasts", "boar", 17.5, (255, 60, 30)),
    "grizzly": ("beasts", "bear", 14.6, (18, 12, 10)), "ancientbear": ("beasts", "bear", 8.6, (250, 190, 70)),
    "hopper": ("mire", "frog", 22.0, None), "hopper_leap": ("mire", "frog_leap", 22.0, None), "toad": ("mire", "frog", 14.0, None), "stalker": ("mire", "lizard", 16.0, (150, 255, 150)),
    "stag": ("beasts", "stag", 25.0, None), "hind": ("beasts", "stag", 27.5, None), "fox": ("beasts", "wolf", 47.0, (214, 150, 40)),
    "shellback": ("mire", "hedgehog", 6.4, (240, 180, 70)), "spore": ("nature", "hedgehog", 19.0, None),
}



def make_hind():
    """The hind is the stag without his antlers."""
    import numpy as np
    from PIL import Image
    d = b.ROOT / "assets/art/monsters/beasts/source"
    a = np.array(Image.open(d / "stag.png").convert("RGB"))
    grey = np.median(a[:40].reshape(-1, 3), 0)
    top = np.full(a.shape[1], 404)
    top[1358:1478] = 420  # seen from the side they grow lower
    for x in range(a.shape[1]):
        a[:top[x], x] = grey
    Image.fromarray(a).save(d / "hind.png")


make_hind()
b.ART = b.ROOT / "assets/art/monsters/wild"
b.DATA = b.ROOT / "data/monsters/wild"
for name in sys.argv[1:] or WILD:
    family, like, px, eyes = WILD[name]
    b.SRC = b.ROOT / f"assets/art/monsters/{family}/source"
    k = copy.deepcopy(b.BEASTS[like])
    k["px"] = px
    b.BEASTS[name] = k
    if like in b.EYES and eyes:
        b.EYES[name] = (eyes, b.EYES[like][1])
    b.make(name)
