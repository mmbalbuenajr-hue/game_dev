# Forest trees and props (PixelLab)

Generated with PixelLab `create_1_direction_object`, every asset locked to one 32-colour "dark forest dusk" palette
sampled from the team's mood reference (a dark, muted olive/brown forest), so they all match the ground tileset.
Original drawings in that mood — not copies of any game's sprites.

| Set | PixelLab object ids (tag `forest`) | Canvas |
|---|---|---|
| Trees: oak_large, tree_round, birch, dead_tree | 5b4562db…, e42c8ce7…, 12ec946e…, fa891bf6… | 128 |
| Trees: tree_tall, birch_pair, tree_young, dead_trunk_broken | 9097d403…, c22e361a…, 8956504f…, 259e642b… | 128 |
| Large props: twig_shrub_large, stump_large, log_large, boulder_large, fern_large, bramble_large | from the 64px set | 64 |
| Small props (16) | from the 32px set | 32 |

Palette (hex): 141210 1f1910 291d0f 2c2416 3a2516 332c1c 3e331f 4d311f 463c26 573928 514428 614030 554c38 67522b
6d4838 635637 824b39 6c5f42 756138 8a5c4c 876e3f 7f6e48 887754 92784b 97695a 79747a 988056 a07368 8b878e af7f73 c38b80 b0abb3

| Ground cover: grass_clump_1..8 | 8 picks from a 16px set (tag `forest`) | 16 |

Each PNG is trimmed to its pixels; swaying ones have 3px transparent side padding for the wind shader.
`data/world/forest_props.json` (built by `tools/make_forest_catalog.py`) holds each sprite's base point, solid footprint,
hit box and harvest data. `fx_leaf.png` / `fx_dust.png` are hand-made particle textures.

## iron_rock
Drawn by script from the small rock: `tools/make_iron_rock.py` (rust veins; winter and Long Dusk pictures too).
