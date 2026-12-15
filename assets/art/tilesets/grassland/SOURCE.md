# Grassland tileset (PixelLab)

Generated with PixelLab `create_topdown_tileset` (pro mode, 16×16, low top-down), styled from a crop of the team's reference screenshot.

- PixelLab tileset id: `2fe8c799-291d-4805-b650-4419327a3eab`
- Lower terrain: dry bare brown dirt with small pebbles (base tile `f94f0bd4-e687-4b50-b9e1-84afbee1107b`)
- Upper terrain: olive green grass with small wildflowers (base tile `130b2a18-fb98-49ff-8d90-08c98108c085`)
- To add a third terrain that joins seamlessly, pass one of those base tile ids to the next tileset as `lower_base_tile_id` / `upper_base_tile_id`.

`grass_dirt_16.png` is a 4×4 sheet of Wang (corner) tiles. Corners per tile, from PixelLab's metadata
(G = grass, D = dirt; order NW NE SW SE):

| col,row | corners |   | col,row | corners |
|---|---|---|---|---|
| 0,0 | GGDG | | 0,2 | GDGG |
| 1,0 | GDGD | | 1,2 | DDGG |
| 2,0 | DGDD | | 2,2 | DDGD |
| 3,0 | GGDD | | 3,2 | DGDG |
| 0,1 | DGGD | | 0,3 | GGGG |
| 1,1 | GDDD | | 1,3 | GGGD |
| 2,1 | DDDD | | 2,3 | GDDG |
| 3,1 | DDDG | | 3,3 | DGGG |

In Godot these are set up as a "Match Corners" terrain set (Grass, Dirt), so you can paint with the Terrains tab.
