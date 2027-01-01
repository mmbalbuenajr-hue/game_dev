"""Builds data/world/forest_props.json from the trimmed sprites in assets/art/environment/forest/.

Each entry: sprite size, base (ground-contact point = scene origin), solid footprint (blocks movement),
hit box (what tools will target), harvest data and wind sway. Bases of solid objects are set by hand
from the art; their footprints are polygons fitted to the art (FOOT_SHAPE below); everything else is
measured. Swaying sprites get 3px side padding so the shader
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
    'iron_rock':         ('prop', None, (18, 7), (20, 14), 'pickaxe', 'iron_ore', 4, 0),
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


# Where the pictures of tools/make_forest_art.py stand, and how solid they are.
MADE = json.loads((ART_ROOT / 'forest/source/bases.json').read_text())
for _n in ('stump_oak', 'stump_birch', 'stump_birches', 'stump_elm', 'stump_dead'):
    SPEC[_n] = ('prop', None, (8, 5), (12, 12), 'axe', 'logs', 2, 0)


# The lands round the giants' lairs (tools/make_lair_art.py): land_<id>_tree_1..4 and land_<id>_1..8. Art in environment/lairs/.
LAIRS = json.loads((ART_ROOT / 'lairs/source/bases.json').read_text())
MADE.update(LAIRS)
LAIR_SPEC = {}  # what: tool, drops, fx, sway, sound
for _n, _b in LAIRS.items():
    _land = _n.split('_')[1]
    if _b.get('kind') in ('edge', 'low', 'flat'):  # the second sheets: borders of a clearing, low growth, patches on the ground
        _w = _b['what']
        _big = _b['kind'] == 'edge'
        if _w == 'f':
            LAIR_SPEC[_n] = ('flat', None, '', 0, 0, [['', 0, 0]], '', '', '')
        elif _big:
            LAIR_SPEC[_n] = ('lair', (8, 5), {'r': 'pickaxe', 'w': 'axe', 't': 'any', 'b': 'any'}[_w], {'r': 6, 'w': 5, 't': 3, 'b': 2}[_w], 1 if _b['hangs'] else 0,
                             {'r': [['stones', 4, 7]], 'w': [['logs', 3, 5]], 't': [['sticks', 2, 3]], 'b': [['sticks', 1, 2]]}[_w], {'r': 'stone', 'w': 'wood', 't': 'twig', 'b': 'twig'}[_w], '',
                             'twig_snap' if _b['hangs'] else '')
        else:
            LAIR_SPEC[_n] = ('ground_cover', None, '', 0, 1 if _w == 'p' else 0, [['', 0, 0]], '', '', 'grass_rustle' if _w == 'p' else '')
        continue
    if '_tree_' in _n:
        _i = int(_n[-1])
        _bare = _i >= 3 and not (_land == 'bear' and _i == 3 or _land == 'moss') if _i < 5 else \
            _n in ('land_web_tree_5', 'land_web_tree_6', 'land_web_tree_7', 'land_grove_tree_6', 'land_grove_tree_7', 'land_bear_tree_8', 'land_drowned_tree_6', 'land_drowned_tree_7',
                   'land_drowned_tree_8', 'land_ash_tree_5', 'land_ash_tree_6', 'land_ash_tree_8', 'land_silent_tree_7', 'land_silent_tree_8', 'land_deep_tree_8')
        LAIR_SPEC[_n] = ('lair_tree', (8, 5), 'axe', 5, 1 if _bare else 2, [['logs', 3, 5], ['sticks', 1, 2]], 'wood',
                         'stump_dead' if _i >= 3 else 'stump_elm', 'trunk_knock' if _bare else 'tree_bump')
    else:
        _w = _b['what']
        LAIR_SPEC[_n] = {'r': ('lair', (8, 5), 'pickaxe', 4, 0, [['stones', 3, 5]], 'stone', '', ''),
                         'w': ('lair', (8, 5), 'axe', 3, 0, [['logs', 1, 3]], 'wood', '', ''),
                         'b': ('lair', (8, 5), 'any', 2, 0, [['sticks', 1, 2]], 'twig', '', ''),
                         't': ('lair', (8, 5), 'any', 1, 1, [['sticks', 1, 2]], 'twig', '', 'twig_snap'),
                         'p': ('lair', None, 'any', 1, 1, [['plant_fiber', 1, 2]], 'leaf', '', 'leaves_rustle'),
                         'l': ('lair', None, 'any', 1, 0, [['plant_fiber', 1, 1]], 'shroom', '', '')}[_w]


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
    'oak_large':         _h([['logs', 5, 7], ['sticks', 1, 2]], 'wood', 'stump_oak', True, 10),
    'tree_round':        _h([['logs', 4, 5], ['sticks', 0, 2]], 'wood', 'stump_cut', True, 9),
    'birch':             _h([['logs', 3, 4], ['sticks', 1, 1]], 'wood', 'stump_birch', True, 9),
    'dead_tree':         _h([['logs', 2, 3], ['sticks', 2, 3]], 'wood', 'stump_dead', True, 9),
    'tree_tall':         _h([['logs', 5, 7], ['sticks', 1, 2]], 'wood', 'stump_elm', True, 9),
    'birch_pair':        _h([['logs', 4, 6], ['sticks', 1, 1]], 'wood', 'stump_birches', True, 8),
    'tree_young':        _h([['logs', 1, 2], ['sticks', 1, 1]], 'wood', '', True, 4),
    'dead_trunk_broken': _h([['logs', 3, 4]], 'wood'),
    'stump_large':       _h([['logs', 2, 3]], 'wood'),
    'stump_cut':         _h([['logs', 1, 2]], 'wood'),
    'stump_oak':         _h([['logs', 2, 2]], 'wood'),
    'stump_birch':       _h([['logs', 1, 1]], 'wood'),
    'stump_birches':     _h([['logs', 1, 2]], 'wood'),
    'stump_elm':         _h([['logs', 1, 2]], 'wood'),
    'stump_dead':        _h([['logs', 1, 2]], 'wood'),
    'stump_mossy':       _h([['logs', 1, 2], ['mushrooms', 0, 1]], 'wood'),
    'log_large':         _h([['logs', 4, 5]], 'wood'),
    'boulder_large':     _h([['stones', 6, 9]], 'stone'),
    'rock_small':        _h([['stones', 2, 3]], 'stone'),
    'iron_rock':         _h([['iron_ore', 2, 3], ['stones', 1, 2]], 'stone'),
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

# Solid footprints: the ground an object visibly covers, so nobody walks into its roots or rock.
# ('hull', band): convex hull of the art's opaque pixels from `band` px above the base down to the base
#   (per row only the run holding / nearest the base, so loose debris beside it is ignored).
# ('oval', w, h): an octagon w x h px sitting on the base, for trees (their art has a ground patch and
#   grass round the trunk that is walkable; the roots and trunk are not).
# Points are relative to the base (y up is negative); 'footprint' keeps the bounding size (w, h).
FOOT_SHAPE = {
    'oak_large': ('oval', 50, 16), 'tree_round': ('oval', 22, 8), 'birch': ('oval', 12, 6),
    'dead_tree': ('oval', 26, 11), 'tree_tall': ('oval', 26, 10), 'birch_pair': ('oval', 26, 9),
    'tree_young': ('oval', 9, 5), 'dead_trunk_broken': ('oval', 46, 14),
    'stump_large': ('hull', 24), 'log_large': ('hull', 22), 'boulder_large': ('hull', 26),
    'stump_cut': ('hull', 12), 'stump_mossy': ('hull', 13), 'rock_small': ('hull', 10),
    'tent_old': ('hull', 30), 'log_seat': ('hull', 11), 'firewood_pile': ('hull', 14),
    'stump_axe': ('hull', 13), 'cooking_tripod': ('hull', 6),
}


def _convex_hull(pts):
    pts = sorted(set(pts))
    if len(pts) < 3:
        return pts

    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lo, up = [], []
    for p in pts:
        while len(lo) >= 2 and cross(lo[-2], lo[-1], p) <= 0:
            lo.pop()
        lo.append(p)
    for p in reversed(pts):
        while len(up) >= 2 and cross(up[-2], up[-1], p) <= 0:
            up.pop()
        up.append(p)
    return lo[:-1] + up[:-1]


def _simplify(poly, min_area=3.0, max_points=12):
    """Drops hull corners that barely bend the outline (tiny triangles), keeping at most max_points."""
    poly = list(poly)
    while len(poly) > 4:
        areas = []
        for i in range(len(poly)):
            a, b, c = poly[i - 1], poly[i], poly[(i + 1) % len(poly)]
            areas.append(abs((b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])) / 2.0)
        i = int(np.argmin(areas))
        if areas[i] >= min_area and len(poly) <= max_points:
            break
        poly.pop(i)
    return poly


def footprint_poly(img, bx, by, shape):
    if shape[0] == 'oval':
        w, h = shape[1], shape[2]
        hw, cx, cy = w / 2.0, round(w * 0.22), round(h * 0.35)
        pts = [(-hw + cx, -h), (hw - cx, -h), (hw, -h + cy), (hw, -cy), (hw - cx, 0), (-hw + cx, 0),
               (-hw, -cy), (-hw, -h + cy)]
        return [[round(x, 1), y] for x, y in pts]
    a = img[..., 3] > 0
    pts = []
    for y in range(max(0, by - shape[1]), min(a.shape[0], by)):
        xs = np.nonzero(a[y])[0]
        if not len(xs):
            continue
        runs, start, prev = [], xs[0], xs[0]
        for x in xs[1:]:
            if x - prev > 3:
                runs.append((start, prev))
                start = x
            prev = x
        runs.append((start, prev))
        r = min(runs, key=lambda r: 0 if r[0] <= bx <= r[1] else min(abs(r[0] - bx), abs(r[1] - bx)))
        pts += [(int(r[0]), y), (int(r[1]) + 1, y), (int(r[0]), y + 1), (int(r[1]) + 1, y + 1)]
    return [[int(x - bx), int(y - by)] for x, y in _simplify(_convex_hull(pts))]


for _n, (_k, _foot, _tool, _hits, _sway, _drops, _fx, _leaves, _sound) in LAIR_SPEC.items():
    SPEC[_n] = ('tree' if _k == 'lair_tree' else _k if _k in ('flat', 'ground_cover') else 'prop', None, _foot, (12, 34) if _k == 'lair_tree' else None, _tool, _drops[0][0], _hits, _sway)
    HARVEST[_n] = _h(_drops, _fx, _leaves, _k == 'lair_tree', 9 if _k == 'lair_tree' else 0)
    SOUND[_n] = _sound
entries = []
for name, (kind, base, foot, hit, tool, drop, hits, sway) in SPEC.items():
    folder = 'lairs' if name.startswith('land_') else {'camp': 'camp', 'pond': 'pond', 'lily': 'pond'}.get(kind, 'forest')
    path = ART_ROOT / folder / f'{name}.png'
    img = np.array(Image.open(path).convert('RGBA'))
    padded = img[:, :PAD, 3].max() == 0 and img[:, -PAD:, 3].max() == 0 and img.shape[1] > 2 * PAD + 2
    made = MADE.get(name)
    if made:
        base, padded = made['base'], False
        img = img.copy()
        if kind != 'flat':
            img[img[..., 3] < 200] = 0  # its shadow is no part of it
    elif sway and not padded:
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
        hit = (max(8, (int(np.ptp(np.nonzero(img[..., 3])[1])) + 2 if made else w - 2 * shift) - 4), max(6, int((by - ys.min()) * 0.8)))
    if made and foot and kind != 'tree':
        hit = (8, 6)
    poly = None
    if foot:
        shape = FOOT_SHAPE.get(name)
        if made:
            shape = ('oval', *made['oval']) if 'oval' in made else ('hull', made['hull'])
        poly = footprint_poly(img, bx, by, shape)
        xs_, ys_ = [p[0] for p in poly], [p[1] for p in poly]
        foot = (int(round(2 * max(-min(xs_), max(xs_)))), int(round(-min(ys_))))
        # tools must still find it from anywhere round the (now bigger) footprint
        hit = (max(hit[0], foot[0] + 4), max(hit[1], foot[1] + 6))
    entries.append({
        'name': name, 'kind': kind, 'art': f'res://assets/art/environment/{folder}/{name}.png', 'size': [w, h], 'base': [bx, by],
        'footprint': list(foot) if foot else None, 'footprint_poly': poly, 'hit': list(hit),
        'tool': tool, 'drop': drop, 'hits': hits, 'sway': sway, 'sound': SOUND.get(name, ''),
        **HARVEST.get(name, {}), **({'wide': int(made['wide'])} if made and 'wide' in made else {}),
    })

OUT.write_text(json.dumps(entries, indent=1))
print(f'{len(entries)} entries -> {OUT}')
