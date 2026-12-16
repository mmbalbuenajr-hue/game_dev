# Peasant paperdoll (body + swappable gear layers)

PixelLab paperdoll base: character `18ae889d-3d52-4a1b-9221-fa694237ea4b` ("Peasant (starter) (paperdoll)"),
made with `create_character_state(paperdoll_base=true)` from the peasant `427d50bf-…`. It is the same
character bare; his outfit came back as items (`character_equipment`, item ids `000f611c-b278-47c4-9cf0-c65e9e4aa824:<slot>:item`):
head (dark grey hooded cowl), top (linen tunic), waist (rope belt), shoes (worn leather boots),
bottoms and hair (both came back EMPTY: the tunic and hood hid them on the original).

Animations on the base (groups): walk `27beabe5-…` (template walking-8-frames, 48px canvas),
idle_breathe `efd6256f-…` (v3 custom, 8 frames, 40px), fidget_scratch `686bbad3-…` (v3 custom,
8 frames, 40px), tool_chop `bfdba9a6-8096-4fb9-9dc6-04e669796dea` and tool_dig
`4fec6fac-64f5-4fa0-b8fd-fdd570774d4e` (skeleton-v3 custom poses, 8 frames, 48px canvas lined up with
walk; the poses are in `tool_poses.json`). Every item was fitted to all of them with `dress_animation`
(84 generations per 8-direction animation for hood + tunic + belt + boots).

Tool clips: drawn with empty hands (the game draws the held tool from the item's icon, turned per
frame). "two-handed overhead chop" is used by the axe, hoe and pickaxe; "digging, two-handed" by the
shovel (PixelLab added a little flying dirt to it, kept). Captured as `source/tools_bare.png` and
`source/tools_<layer>.png` (rows 0-7 chop, 8-15 dig, 48px cells).

Weapon strike: attack_strike `8da5ff98-a163-44a7-841c-d499ade81aea` (skeleton-v3 custom poses,
"one-handed diagonal strike, empty hands", 8 frames, 8 directions, 48px canvas lined up with walk;
24 generations, dressed with hood + tunic + belt + boots for 82). Used by the club and the torch.
The poses and the weapon direction per frame are in `tool_poses.json` (`attack_strike`, impact
frame 3). A first try described "swings a club down" and PixelLab drew a club into his hand (the game
draws it already), so it was deleted: keep weapon clips empty-handed. Captured as
`source/attack_bare.png` and `source/attack_<layer>.png` (rows = the 8 directions).

Monster armour sets (`sets/<set>/<part>_<anim>.png`): not new PixelLab art. `tools/make_set_layers.py`
recolours the hood, tunic+belt and boots layers into each set's colours (Slimeguard olive gel,
Wolfpelt grey fur, Rootwarden bark), ranked by brightness so outlines and shading keep their shape.
The set's head / chest / feet pieces wear them; gloves and greaves have no layer yet (their icons
show them).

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
