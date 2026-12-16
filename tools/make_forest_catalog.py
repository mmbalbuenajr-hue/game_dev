"""Builds data/world/forest_props.json from the trimmed sprites in assets/art/environment/forest/.

Each entry: sprite size, base (ground-contact point = scene origin), solid footprint (blocks movement),
hit box (what tools will target), harvest data and wind sway. Footprints/bases of solid objects are set
by hand from the art; everything else is measured. Swaying sprites get 3px side padding so the shader
can move their tops without clipping (run once; padding is detected and not added twice).
Usage: python3 tools/make_forest_catalog.py
"""
import json
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
ART_ROOT = ROOT / 'assets/art/environment'
OUT = ROOT / 'data/world/forest_props.json'
PAD = 3

# name: kind, base (x,y) or None=measure, footprint (w,h) or None=walk-through, hit (w,h) or None=measure,
#       tool, drop, hits, sway (pixels at the top; 0 = rigid); 'sound' comes from SOUND_GROUPS below
SPEC = {
    # trees
    'oak_large':         ('tree', (60, 108), (18, 8), (24, 40), 'axe', 'wood', 6, 2),
    'tree_round':        ('tree', (44, 94), (14, 6), (16, 34), 'axe', 'wood', 5, 2),
    'birch':             ('tree', (28, 108), (8, 5), (10, 40), 'axe', 'birch_wood', 4, 2),
    'dead_tree':         ('tree', (48, 103), (14, 6), (16, 36), 'axe', 'dry_wood', 4, 1),
    'tree_tall':         ('tree', (51, 113), (16, 7), (18, 40), 'axe', 'wood', 6, 2),
    'birch_pair':        ('tree', (36, 109), (16, 6), (18, 40), 'axe', 'birch_wood', 5, 2),
    'tree_young':        ('tree', (28, 99), (6, 4), (10, 30), 'axe', 'wood', 2, 2),
    'dead_trunk_broken': ('tree', (48, 98), (20, 8), (24, 40), 'axe', 'dry_wood', 4, 0),
    # large props
    'twig_shrub_large':  ('prop_large', None, None, None, 'hand', 'twigs', 1, 1),
    'stump_large':       ('prop_large', (31, 47), (28, 8), (32, 30), 'axe', 'wood', 3, 0),
    'log_large':         ('prop_large', (31, 41), (52, 12), (56, 24), 'axe', 'wood', 4, 0),
    'boulder_large':     ('prop_large', (28, 45), (46, 14), (50, 34), 'pickaxe', 'stone', 6, 0),
    'fern_large':        ('prop_large', None, None, None, 'hand', 'fiber', 1, 1),
    'bramble_large':     ('prop_large', None, None, None, 'hand', 'fiber', 2, 1),
    # small props
    'twig_shrub':        ('prop', None, None, None, 'hand', 'twigs', 1, 1),
    'dead_bush':         ('prop', None, None, None, 'hand', 'twigs', 1, 1),
    'stump_cut':         ('prop', (14, 21), (20, 7), (22, 18), 'axe', 'wood', 2, 0),
    'stump_mossy':       ('prop', (15, 24), (22, 7), (24, 20), 'axe', 'wood', 2, 0),
    'bush_round':        ('prop', None, None, None, 'hand', 'fiber', 1, 1),
    'shrub_leafy':       ('prop', None, None, None, 'hand', 'fiber', 1, 1),
    'sapling':           ('prop', None, None, None, 'hand', 'sapling', 1, 1),
    'rock_small':        ('prop', (11, 14), (18, 7), (20, 14), 'pickaxe', 'stone', 2, 0),
    'stones':            ('prop', None, None, None, 'hand', 'stone', 1, 0),
    'fern':              ('prop', None, None, None, 'hand', 'fiber', 1, 1),
    'grass_tuft':        ('prop', None, None, None, 'hand', 'fiber', 1, 1),
    'mushrooms':         ('prop', None, None, None, 'hand', 'mushroom', 1, 0),
    'sticks':            ('prop', None, None, None, 'hand', 'sticks', 1, 0),
    'bramble':           ('prop', None, None, None, 'hand', 'fiber', 1, 1),
    'dead_sapling':      ('prop', None, None, None, 'hand', 'twigs', 1, 1),
    'branch':            ('prop', None, None, None, 'hand', 'sticks', 1, 0),
}
for i in range(1, 9):  # tiny ground-cover grass: decoration only
    SPEC[f'grass_clump_{i}'] = ('ground_cover', None, None, None, '', '', 0, 1)

# Starting camp (placed by hand around the spawn, not scattered). Art in environment/camp/.
CAMP = {
    'tent_old':        ('camp', (31, 54), (48, 14), (50, 44), '', '', 0, 0),
    'log_seat':        ('camp', (15, 18), (26, 7), (28, 14), 'axe', 'wood', 2, 0),
    'firewood_pile':   ('camp', (15, 22), (24, 8), (26, 18), 'hand', 'wood', 1, 0),
    'stump_axe':       ('camp', (12, 26), (18, 7), (20, 18), '', '', 0, 0),
    'bedroll':         ('camp', None, None, None, '', '', 0, 0),
    'cooking_tripod':  ('camp', None, (20, 6), (24, 26), '', '', 0, 0),
}
SPEC.update(CAMP)


def measured_base(a):
    h = a.shape[0]
    band = max(3, int(h * 0.12))
    xs = np.nonzero(a[h - band:, :, 3] > 0)[1]
    return int(round(xs.mean())), h - max(1, band // 3)


# Sound when the player walks into / bumps the object (assets/audio/sfx/<sound>.tres); '' = silent.
SOUND_GROUPS = {
    'grass_rustle': ['grass_tuft'] + [f'grass_clump_{i}' for i in range(1, 9)],
    'leaves_rustle': ['fern', 'fern_large', 'bush_round', 'shrub_leafy', 'sapling'],
    'twig_snap': ['twig_shrub', 'twig_shrub_large', 'dead_bush', 'dead_sapling', 'bramble', 'bramble_large',
                  'sticks', 'branch'],
    'tree_bump': ['oak_large', 'tree_round', 'birch', 'birch_pair', 'tree_tall', 'tree_young'],
    'trunk_knock': ['dead_tree', 'dead_trunk_broken'],
}
SOUND = {n: s for s, names in SOUND_GROUPS.items() for n in names}

entries = []
for name, (kind, base, foot, hit, tool, drop, hits, sway) in SPEC.items():
    folder = 'camp' if kind == 'camp' else 'forest'
    path = ART_ROOT / folder / f'{name}.png'
    img = np.array(Image.open(path).convert('RGBA'))
    padded = img[:, :PAD, 3].max() == 0 and img[:, -PAD:, 3].max() == 0 and img.shape[1] > 2 * PAD + 2
    if sway and not padded:
        img = np.pad(img, ((0, 0), (PAD, PAD), (0, 0)))
        Image.fromarray(img).save(path)
        padded = True
    h, w = img.shape[:2]
    shift = PAD if padded else 0
    if base is None:
        bx, by = measured_base(img)
    else:
        bx, by = base[0] + shift, base[1]
    if hit is None:
        ys = np.nonzero(img[..., 3] > 0)[0]
        hit = (max(8, w - 2 * shift - 4), max(6, int((by - ys.min()) * 0.8)))
    entries.append({
        'name': name, 'kind': kind, 'art': f'res://assets/art/environment/{folder}/{name}.png', 'size': [w, h], 'base': [bx, by],
        'footprint': list(foot) if foot else None, 'hit': list(hit),
        'tool': tool, 'drop': drop, 'hits': hits, 'sway': sway, 'sound': SOUND.get(name, ''),
    })

OUT.write_text(json.dumps(entries, indent=1))
print(f'{len(entries)} entries -> {OUT}')
