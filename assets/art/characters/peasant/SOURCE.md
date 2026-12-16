# Peasant (starter player character) — PixelLab

Generated with PixelLab `create_character` (pro mode, 40px, low top-down), designed from the hooded figure in the team's
reference screenshot, re-dressed as a peasant with no equipment.

- PixelLab character id: `427d50bf-4eda-407a-9bca-0fd5e3d40e0d`
- Animations: `walk` (template `walking-8-frames`, 8 frames); `idle` = PixelLab group `idle_breathe` (v3 custom, 8 frames: visible breathing, shoulders/head bob); `fidget_scratch` (v3 custom, scratching the back of the head, 8 frames + reference frame dropped). The older 4-frame `breathing-idle` (too subtle) is no longer used.
- v3 animations come on a 40×40 canvas; they are re-gridded to 48×48 with feet aligned to the walk sheet.

Sheets use 48×48 frames, one row per direction, in this order:

| Row | Direction |
|---|---|
| 0 | south |
| 1 | south_east |
| 2 | east |
| 3 | north_east |
| 4 | north |
| 5 | north_west |
| 6 | west |
| 7 | south_west |

Feet sit at y=36 inside each frame, so the sprite uses `offset = (0, -12)` to put the origin at the feet.
`peasant_shadow.png` is a hand-made 48×48 shadow on the same grid.

Cleanup: stray detached pixel islands (<20 px) are removed after export.
Future outfits/equipment can be added to the same PixelLab character (character_equipment / create_character_state).

## Skeleton

PixelLab `estimate_skeleton` (18 humanoid joints) on each of the 8 rotations
(`peasant_rotations_40.png`; results in `skeleton_estimates.json`). `tools/make_skeleton.py` lines
each rotation up with frame 0 of every animation and follows every joint through the frames
(patch matching), writing `data/player/peasant_skeleton.json`; the build turns that into
`data/player/peasant_skeleton.tres` (SkeletonFrames). Re-run both after changing an animation.
Note PixelLab's labels: "RIGHT ARM" = right hand, "RIGHT LEG" = right foot (character's own right).
