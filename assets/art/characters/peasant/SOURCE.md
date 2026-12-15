# Peasant (starter player character) — PixelLab

Generated with PixelLab `create_character` (pro mode, 40px, low top-down), designed from the hooded figure in the team's
reference screenshot, re-dressed as a peasant with no equipment.

- PixelLab character id: `427d50bf-4eda-407a-9bca-0fd5e3d40e0d`
- Animations: `walk` (template `walking-8-frames`, 8 frames) and `idle` (template `breathing-idle`, 4 frames)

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

Cleanup: one stray 10-pixel fragment (idle, east, frame 4) was removed after export.
Future outfits/equipment can be added to the same PixelLab character (character_equipment / create_character_state).
