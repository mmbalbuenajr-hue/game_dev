# Monsters (first biome)

PixelLab characters (`create_character_pro_flash`, styled on the clothed peasant's south frame so
they share his look; not copied from the reference sheet):

| monster | character id | size | animations (groups) |
|---|---|---|---|
| slime | `bf183399-6da8-45a1-9b40-bf396ed24b30` | 48 | v3, south only: hop `3f871c89-09ce-4cf5-9d9e-b86ba705d4a2`, attack `40694eda-1f46-4f8d-9534-5593648db248`, death "melts into a puddle" `e0c93961-de71-4353-80ba-06334d8f8af4` |
| wolf | `c6177578-b1c8-4eff-a936-b616db2c7f4a` | 64 (dog template) | south/east/north: walk `e94b7632-4ff1-44e0-b4af-41f60a670ed8` (walk-6-frames), attack `e1674962-b5cb-4a33-86df-fe5f24a64f5d` (move bite), death `a3ebcc5c-b4f9-4764-bcab-acc51da796f3` (fall_over) |
| rootling | `70b383a8-add0-4b80-9d39-378c71e3477c` | 48 (mannequin template) | south/east/north: walk `0d37df19-f062-40d8-a683-d2949fe81b35` (walking-6-frames), attack `9b5d02e4-4c7e-4708-84ac-387fa06f7a33` (move slash, "swipes with a twig arm"), death `8113d109-5be0-42ef-8661-351a6a17bc29` (move fall_back) |

West is east mirrored in the game; the slime is drawn the same from every side.

Capture: `pixelart_workbench join character:<id>:<dir>:<group> ... --as rows` saved as
`<id>/source/<id>_sheet.png` (rows in the order of `tools/import_monsters.py`), then
`python3 tools/import_monsters.py` cuts `<anim>_<dir>.png` strips and `frames.json`
(cell size, frame counts, feet row). The build makes `<id>_frames.tres` and `data/monsters/<id>.tres`.
To add a direction or animation: queue it on the same character, capture again, add the row to ROWS.
