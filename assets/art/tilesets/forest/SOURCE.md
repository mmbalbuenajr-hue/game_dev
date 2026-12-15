# Forest ground tileset (PixelLab)

PixelLab `create_topdown_tileset`, pro mode, 16×16, low top-down, same 32-colour palette as the forest props
(see `assets/art/environment/forest/SOURCE.md`).

- Tileset id: `c2b377fe-cb49-4126-8763-944194993ce0`
- Lower: dark earthy forest dirt (base tile `bcc16065-321e-4d6b-9e2b-251d81a94581`)
- Upper: dark mossy olive grass (base tile `6a8dd79b-6956-4542-81b6-b97328e1bb99`)
- Chain a third terrain (e.g. barren earth, stone path) by passing a base tile id as `lower_base_tile_id`/`upper_base_tile_id`.

`forest_grass_dirt_16.png` is a 4×4 Wang sheet; corners per tile (NW NE SW SE, G = grass, D = dirt):
0,0 GGDG · 1,0 GDGD · 2,0 DGDD · 3,0 GGDD · 0,1 DGGD · 1,1 GDDD · 2,1 DDDD · 3,1 DDDG ·
0,2 GDGG · 1,2 DDGG · 2,2 DDGD · 3,2 DGDG · 0,3 GGGG · 1,3 GGGD · 2,3 GDDG · 3,3 DGGG.
In Godot it is a "Match Corners" terrain set (Grass, Dirt) for painting in the editor.
