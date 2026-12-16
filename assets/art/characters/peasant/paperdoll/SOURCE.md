# Peasant paperdoll (body + swappable gear layers)

PixelLab paperdoll base: character `18ae889d-3d52-4a1b-9221-fa694237ea4b` ("Peasant (starter) (paperdoll)"),
made with `create_character_state(paperdoll_base=true)` from the peasant `427d50bf-…`. It is the same
character bare; his outfit came back as items (`character_equipment`, item ids `000f611c-b278-47c4-9cf0-c65e9e4aa824:<slot>:item`):
head (dark grey hooded cowl), top (linen tunic), waist (rope belt), shoes (worn leather boots),
bottoms and hair (both came back EMPTY: the tunic and hood hid them on the original).

Animations on the base (groups): walk `27beabe5-…` (template walking-8-frames, 48px canvas),
idle_breathe `efd6256f-…` (v3 custom, 8 frames, 40px), fidget_scratch `686bbad3-…` (v3 custom,
8 frames, 40px). Every item was fitted to all three with `dress_animation`.

## How the pixels were captured (no download access)
`pixelart_workbench join <GIF links> --as rows` fetches PixelLab's own GIF exports server-side
(`/mcp/characters/<id>/gif?animation_group_id=…&direction=…[&outfit=worn]`). Single-item GIFs
merge identical frames, so instead the character wore ONE item at a time (wear/take_off are free)
and the worn composite was captured; `tools/import_paperdoll.py` subtracts the bare body to get
each layer, lines idle/fidget up on walk, and puts the feet at y=36 on 48x48 frames.
Captured sheets: `source/` (`*_bare_top` = bare rows 0-7; `walkidle_<layer>` = walk rows 0-7,
idle rows 8-15; `fidget_<layer>`). Layers: chest = tunic + rope belt, feet = boots, head = hood.

Outputs: `body_<anim>.png`, `chest_|feet_|head_<anim>.png` (rows = directions, see the peasant SOURCE.md).
Skeleton: `skeleton_estimates.json` (estimate_skeleton on `rotations_40.png`), tracked by `tools/make_skeleton.py`.

To add gear: `character_equipment make_item` (slot + description) on the base, `dress_animation`
for the three groups, capture it the same way, add a layer name to `tools/import_paperdoll.py`
and `PAPERDOLL_ITEMS` in the build script.
