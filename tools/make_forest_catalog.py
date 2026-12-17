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
    'oak_large':         ('tree', (60, 108), (18, 8), (24, 40), 'axe', 'logs', 6, 2),
    'tree_round':        ('tree', (44, 94), (14, 6), (16, 34), 'axe', 'logs', 5, 2),
    'birch':             ('tree', (28, 108), (8, 5), (10, 40), 'axe', 'logs', 4, 2),
    'dead_tree':         ('tree', (48, 103), (14, 6), (16, 36), 'axe', 'logs', 4, 1),
    'tree_tall':         ('tree', (51, 113), (16, 7), (18, 40), 'axe', 'logs', 6, 2),
    'birch_pair':        ('tree', (36, 109), (16, 6), (18, 40), 'axe', 'logs', 5, 2),
    'tree_young':        ('tree', (28, 99), (6, 4), (10, 30), 'axe', 'logs', 2, 2),
    'dead_trunk_broken': ('tree', (48, 98), (20, 8), (24, 40), 'axe', 'logs', 4, 0),
    # large props
    'twig_shrub_large':  ('prop_large', None, None, None, 'any', 'sticks', 1, 1),
    'stump_large':       ('prop_large', (31, 47), (28, 8), (32, 30), 'axe', 'logs', 3, 0),
    'log_large':         ('prop_large', (31, 41), (52, 12), (56, 24), 'axe', 'logs', 4, 0),
    'boulder_large':     ('prop_large', (28, 45), (46, 14), (50, 34), 'pickaxe', 'stones', 6, 0),
    'fern_large':        ('prop_large', None, None, None, 'any', 'plant_fiber', 1, 1),
    'bramble_large':     ('prop_large', None, None, None, 'any', 'plant_fiber', 2, 1),
    # small props
    'twig_shrub':        ('prop', None, None, None, 'any', 'sticks', 1, 1),
    'dead_bush':         ('prop', None, None, None, 'any', 'sticks', 1, 1),
    'stump_cut':         ('prop', (14, 21), (20, 7), (22, 18), 'axe', 'logs', 2, 0),
    'stump_mossy':       ('prop', (15, 24), (22, 7), (24, 20), 'axe', 'logs', 2, 0),
    'bush_round':        ('prop', None, None, None, 'any', 'plant_fiber', 1, 1),
    'shrub_leafy':       ('prop', None, None, None, 'any', 'plant_fiber', 1, 1),
    'sapling':           ('prop', None, None, None, 'any', 'plant_fiber', 1, 1),
    'rock_small':        ('prop', (11, 14), (18, 7), (20, 14), 'pickaxe', 'stones', 2, 0),
    'stones':            ('prop', None, None, None, 'hand', 'stones', 1, 0),
    'fern':              ('prop', None, None, None, 'any', 'plant_fiber', 1, 1),
    'grass_tuft':        ('prop', None, None, None, 'any', 'plant_fiber', 1, 1),
    'mushrooms':         ('prop', None, None, None, 'hand', 'mushrooms', 1, 0),
    'sticks':            ('prop', None, None, None, 'hand', 'sticks', 1, 0),
    'bramble':           ('prop', None, None, None, 'any', 'plant_fiber', 1, 1),
    'dead_sapling':      ('prop', None, None, None, 'any', 'sticks', 1, 1),
    'branch':            ('prop', None, None, None, 'hand', 'sticks', 1, 0),
}
for i in range(1, 9):  # tiny ground-cover grass: decoration only
    SPEC[f'grass_clump_{i}'] = ('ground_cover', None, None, None, '', '', 0, 1)

# Starting camp (placed by hand around the spawn, not scattered). Art in environment/camp/.
CAMP = {
    'tent_old':        ('camp', (31, 54), (48, 14), (50, 44), '', '', 0, 0),
    'log_seat':        ('camp', (15, 18), (26, 7), (28, 14), 'axe', 'logs', 2, 0),
    'firewood_pile':   ('camp', (15, 22), (24, 8), (26, 18), 'hand', 'logs', 1, 0),
    'stump_axe':       ('camp', (12, 26), (18, 7), (20, 18), '', '', 0, 0),
    'bedroll':         ('camp', None, None, None, '', '', 0, 0),
    'cooking_tripod':  ('camp', None, (20, 6), (24, 26), '', '', 0, 0),
}
SPEC.update(CAMP)

# Ponds (placed round the ponds by the build script, not scattered). Art in environment/pond/
# (tools/import_pond_art.py). 'pond' = shore plants and stones; 'lily' = flat pads on the water.
POND = {}
for i in range(1, 5):
    POND[f'reeds_{i}'] = ('pond', None, None, None, 'any', 'plant_fiber', 1, 1)
    POND[f'cattails_{i}'] = ('pond', None, None, None, 'any', 'plant_fiber', 1, 1)
for i in range(1, 4):
    POND[f'marshwort_{i}'] = ('pond', None, None, None, 'hand', 'marshwort', 1, 1)
for i in range(1, 3):
    POND[f'sedge_{i}'] = ('pond', None, None, None, 'any', 'plant_fiber', 1, 1)
    POND[f'pond_stone_{i}'] = ('pond', None, None, None, 'hand', 'stones', 1, 0)
    POND[f'lily_flower_{i}'] = ('lily', None, None, None, '', '', 0, 0)
for i in range(1, 6):
    POND[f'lily_pad_{i}'] = ('lily', None, None, None, '', '', 0, 0)
SPEC.update(POND)


def measured_base(a):
    h = a.shape[0]
    band = max(3, int(h * 0.12))
    xs = np.nonzero(a[h - band:, :, 3] > 0)[1]
    return int(round(xs.mean())), h - max(1, band // 3)


# Sound when the player walks into / bumps the object (assets/audio/sfx/<sound>.tres); '' = silent.
SOUND_GROUPS = {
    'grass_rustle': ['grass_tuft'] + [f'grass_clump_{i}' for i in range(1, 9)]
                    + [f'reeds_{i}' for i in range(1, 5)] + [f'cattails_{i}' for i in range(1, 5)] + ['sedge_1', 'sedge_2'],
    'leaves_rustle': ['fern', 'fern_large', 'bush_round', 'shrub_leafy', 'sapling', 'marshwort_1', 'marshwort_2',
                      'marshwort_3'],
    'twig_snap': ['twig_shrub', 'twig_shrub_large', 'dead_bush', 'dead_sapling', 'bramble', 'bramble_large',
                  'sticks', 'branch'],
    'tree_bump': ['oak_large', 'tree_round', 'birch', 'birch_pair', 'tree_tall', 'tree_young'],
    'trunk_knock': ['dead_tree', 'dead_trunk_broken'],
}
SOUND = {n: s for s, names in SOUND_GROUPS.items() for n in names}

# What breaking an object gives and how it breaks (read by tools/build_prototype_scenes.gd):
#   drops   [[item id (data/items/), min, max], ...] popped out as pickups
#   leaves  prop left standing where it was (a felled tree's stump)
#   falls   trees topple over away from the player instead of bursting
#   cut     height (px above the base) where a falling tree is cut: the part above falls, the stump stays
#   fx      particles per hit / on breaking: wood (chips), stone (shards), leaf, twig, shroom
# 'tool': axe / pickaxe need that tool; 'any' = any tool or weapon swing breaks it; 'hand' = also
# picked up with F (or bare hands).
def _h(drops, fx, leaves='', falls=False, cut=0):
    return {'drops': drops, 'fx': fx, 'leaves': leaves, 'falls': falls, 'cut': cut}


HARVEST = {
    'oak_large':         _h([['logs', 5, 7], ['sticks', 1, 2]], 'wood', 'stump_cut', True, 13),
    'tree_round':        _h([['logs', 4, 5], ['sticks', 0, 2]], 'wood', 'stump_cut', True, 13),
    'birch':             _h([['logs', 3, 4], ['sticks', 1, 1]], 'wood', 'stump_cut', True, 13),
    'dead_tree':         _h([['logs', 2, 3], ['sticks', 2, 3]], 'wood', 'stump_mossy', True, 14),
    'tree_tall':         _h([['logs', 5, 7], ['sticks', 1, 2]], 'wood', 'stump_cut', True, 13),
    'birch_pair':        _h([['logs', 4, 6], ['sticks', 1, 1]], 'wood', 'stump_cut', True, 13),
    'tree_young':        _h([['logs', 1, 2], ['sticks', 1, 1]], 'wood', '', True, 4),
    'dead_trunk_broken': _h([['logs', 3, 4]], 'wood'),
    'stump_large':       _h([['logs', 2, 3]], 'wood'),
    'stump_cut':         _h([['logs', 1, 2]], 'wood'),
    'stump_mossy':       _h([['logs', 1, 2], ['mushrooms', 0, 1]], 'wood'),
    'log_large':         _h([['logs', 4, 5]], 'wood'),
    'boulder_large':     _h([['stones', 6, 9]], 'stone'),
    'rock_small':        _h([['stones', 2, 3]], 'stone'),
    'stones':            _h([['stones', 1, 2]], 'stone'),
    'twig_shrub_large':  _h([['sticks', 2, 3]], 'twig'),
    'twig_shrub':        _h([['sticks', 1, 2]], 'twig'),
    'dead_bush':         _h([['sticks', 1, 2]], 'twig'),
    'dead_sapling':      _h([['sticks', 1, 1]], 'twig'),
    'sticks':            _h([['sticks', 1, 2]], 'twig'),
    'branch':            _h([['sticks', 2, 2]], 'twig'),
    'bush_round':        _h([['plant_fiber', 1, 2], ['sticks', 0, 1]], 'leaf'),
    'shrub_leafy':       _h([['plant_fiber', 1, 2]], 'leaf'),
    'fern':              _h([['plant_fiber', 1, 1]], 'leaf'),
    'fern_large':        _h([['plant_fiber', 1, 2]], 'leaf'),
    'bramble':           _h([['plant_fiber', 1, 1], ['sticks', 0, 1]], 'twig'),
    'bramble_large':     _h([['plant_fiber', 1, 2], ['sticks', 1, 1]], 'twig'),
    'grass_tuft':        _h([['plant_fiber', 1, 1]], 'leaf'),
    'sapling':           _h([['plant_fiber', 1, 1], ['sticks', 0, 1]], 'leaf'),
    'mushrooms':         _h([['mushrooms', 1, 2]], 'shroom'),
}
for _i in range(1, 5):
    HARVEST[f'reeds_{_i}'] = _h([['plant_fiber', 1, 2]], 'leaf')
    HARVEST[f'cattails_{_i}'] = _h([['plant_fiber', 1, 2]], 'leaf')
for _i in range(1, 4):
    HARVEST[f'marshwort_{_i}'] = _h([['marshwort', 1, 2]], 'leaf')
for _i in range(1, 3):
    HARVEST[f'sedge_{_i}'] = _h([['plant_fiber', 1, 1]], 'leaf')
    HARVEST[f'pond_stone_{_i}'] = _h([['stones', 1, 2]], 'stone')

entries = []
for name, (kind, base, foot, hit, tool, drop, hits, sway) in SPEC.items():
    folder = {'camp': 'camp', 'pond': 'pond', 'lily': 'pond'}.get(kind, 'forest')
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
        **HARVEST.get(name, {}),
    })

OUT.write_text(json.dumps(entries, indent=1))
print(f'{len(entries)} entries -> {OUT}')
