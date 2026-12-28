# Forest trees, rocks, wood, bushes and ground (OpenArt)

Made on 2026-12-28 with OpenArt (`gpt-image-2-5-sunburst`, 2k, medium; 5 sheets), cut, reduced, coloured for the seasons and given their
shadows by `tools/make_forest_art.py`; docs/seasons.md "Wild things". The sheets are in `source/` (not imported by Godot):

| Sheet | What | OpenArt history id |
|---|---|---|
| trees.png | oak, lime, birch, two birches, elm, wild cherry, dead oak, broken trunk | emupms8WlWLD2Lu2N4TV |
| trees_bare.png | the very same trees without their leaves (image2image of the first) | bnzFCsprTjgrlSxcL03E |
| floor.png | stumps, log, rocks, stones, sticks, branches, mushrooms, bushes, ferns, brambles | pl2NnQG5bC6GG5gOqYmu |
| grasses.png | tufts, tall grass, saplings, stubble, heather | sPSNl5l4BeCtdnbzuhl1 |
| grounds.png | turf, earth, moss, old leaves (`tools/make_ground_art.py`) | Hp2GqRaC89Lz4vEn2vAb |

`<name>_b.png`, `_c.png`: others of the same kind on the same canvas (`Seasons.kinds_of`). `source/bases.json`: where each stands.
`fx_leaf.png` / `fx_dust.png` are hand-made particle textures.

The first set (PixelLab, until version 0.1.148) had these ids and this palette, which the pond plants still use:

| Set | PixelLab object ids (tag `forest`) | Canvas |
|---|---|---|
| Trees: oak_large, tree_round, birch, dead_tree | 5b4562db…, e42c8ce7…, 12ec946e…, fa891bf6… | 128 |
| Trees: tree_tall, birch_pair, tree_young, dead_trunk_broken | 9097d403…, c22e361a…, 8956504f…, 259e642b… | 128 |
| Large props: twig_shrub_large, stump_large, log_large, boulder_large, fern_large, bramble_large | from the 64px set | 64 |
| Small props (16) | from the 32px set | 32 |

Palette (hex): 141210 1f1910 291d0f 2c2416 3a2516 332c1c 3e331f 4d311f 463c26 573928 514428 614030 554c38 67522b
6d4838 635637 824b39 6c5f42 756138 8a5c4c 876e3f 7f6e48 887754 92784b 97695a 79747a 988056 a07368 8b878e af7f73 c38b80 b0abb3

