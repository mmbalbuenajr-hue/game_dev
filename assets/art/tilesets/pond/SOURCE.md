# Pond water tileset (PixelLab)

PixelLab `create_topdown_tileset`, pro mode, 16×16, view low top-down, transition 0.25 (a sunken muddy
bank, step_slope 1.2, boundary_amplitude 0.12, raggedness 0.35), palette = the forest's 32 colours plus
eight dark slate-teal water shades (151b1c 1b2426 22302f 2a3b39 334744 3e5551 4e6662 667c76).

- Tileset id: `6dff7a6b-2026-4d07-8a5e-4b6d8c4ebb7f`
- Lower: dark still forest pond water (base tile `6698ac90-0c27-4fbb-a7f7-1fb1b1430d4c`)
- Upper: the forest tileset's dirt, chained (base tile `bcc16065-321e-4d6b-9e2b-251d81a94581`): pro pastes it
  exactly, so the full-dirt tile is byte-identical to the forest one and banks meet the ground seamlessly.

`pond_water_dirt_16.png` has the same 4×4 layout as `../forest/forest_grass_dirt_16.png`, with its "G"
(upper) = dirt and "D" (lower) = water. The build (`_build_water_layer`) paints it on the `Water`
TileMapLayer over the ground, makes each tile's water quarters solid (world layer) and stores how much
of the tile is water in custom data `water` (the minimap reads it).
