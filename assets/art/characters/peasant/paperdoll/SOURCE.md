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

Sprint and dash (starter outfit only, the armour sets are not drawn for them):
- sprint `43d29e14-4b33-4e51-9ef5-59ae66143455`: skeleton-v3 template `running-8-frames`, 8 directions,
  48px canvas like walk (24 generations); dressed with hood + tunic + belt + boots (82).
- dash `96f4aa2e-f672-4a3d-bf40-25c5fcae85b3`: skeleton-v3 custom poses "quick low forward dash"
  (8 frames: crouch, burst leaning forward with the arms swept back, hold, recover; PixelLab trimmed the
  lean on frames 2-4 to keep the hands in reach), 8 directions (24); dressed with the same four (79).
  The poses are in `tool_poses.json` under `dash`.
Captured as `source/move_bare.png` (no outfit parameter: with nothing worn `outfit=worn` returns 409)
and `source/move_<layer>.png` (rows 0-7 sprint, 8-15 dash). The skeleton tracks them like walk.

Monster armour sets (`gear/<piece>_<anim>.png`): one PixelLab equipment item per piece, made on
this character with `character_equipment` (make_item, then dressed on walk, idle, tool_chop, tool_dig
and attack_strike; not on fidget_scratch, so set gear has no fidget and the Player skips it). Three
pieces per set: headgear (slot head), armor = vest + gauntlets (slot top), leggings = leggings +
boots (slot bottoms), described from the workbench icons so the worn look matches them.

| piece | PixelLab item id |
|---|---|
| gel_hood | d4cbb4ec-a5bb-485b-a507-292f23950dbe |
| gel_armor | 758843a5-6fee-4b3b-877c-32c8e85c08b9 |
| gel_leggings | 6df9bbb5-2789-4bd1-9e08-2317d9816203 |
| wolfpelt_hood | 65fd88a7-252d-4538-bbc7-1d72ac92e51c |
| wolfpelt_armor | c92b1fb1-e16c-45a7-a4e5-45aeb8cde36a |
| wolfpelt_leggings | 7314db9a-5893-4ad2-995e-1266ee5e29c6 |
| bark_helm | b9635797-baff-45b9-8e47-2b3c912da387 |
| barkplate | b2c4f456-88ef-4607-8e14-17b7af6a0ddd |
| bark_greaves | 8e827a2f-92a8-4199-b281-835388e133b2 |

Captures in `source/gear/`: `walkidle_<id>.png` (walk rows 0-7, idle rows 8-15),
`tools_<id>.png` (chop rows 0-7, dig rows 8-15), `attack_<id>.png` (8 rows), each the raw join
preview (18px label header, #1f252c background) with only that piece worn. PixelLab redraws the dig
dirt per item, so the importer keeps only layer pixels within 3px of the body (`near_body`).
Cost for the 9 pieces: 54 generations to make, about 830 to dress the five animations.
To add a piece: make_item on this character, dress the five groups, wear it alone, join the three
captures, add its id to `GEAR` in `tools/import_paperdoll.py`, run it, then the build.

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

## The knight (current player look)
The same paperdoll base, dressed as a blond knight (an original design). Items made
with `character_equipment make_item` on this character:

| piece | slot | PixelLab item id |
|---|---|---|
| Golden Hair (gold) | hair | 89a6f237-5e5c-4b57-9c82-2ffa378bd8dc (a recolour, #dcb453, of cf4e0703-ea5b-47fa-85aa-491277f58142) |
| Knight Breastplate (steel breastplate, pauldrons, navy collar, plate gauntlets) | top | 12d4673c-9012-4217-a2a3-41efcb46d8ae |
| Knight Greaves (steel greaves, short navy skirt, sabatons) | bottoms | 9e50a78b-b21a-47af-9c20-158cf72ec28c |

(The peasant's own hair item came back empty under his hood, so the hair was made new.) Two clips were
added for the combat stance, skeleton-v3 custom motion, 8 frames, 8 directions, 48px canvas like walk
(24 generations each), drawn empty-handed (the game draws the sword and shield):
- combat_idle = PixelLab `combat_idle_wide` `880a26ba-54d3-4fd9-bc08-a82330b0f994`: poses written out, a wide low
  fighting stance (feet apart, left foot forward, knees bent, slow bob), hands on guard.
- combat_walk = PixelLab `combat_walk_low` `47da8910-b58c-49a7-a78e-c1915038881e`: library move `walk` (energy 1.0)
  with the pelvis held low and the same guard hands.
(The first, upright versions, `combat_idle` 5f9ac8cd-… and `combat_walk` c2afd741-…, are still on the character but
unused.)
The hand positions are in `tool_poses.json` (`combat_idle`, `combat_walk`); `tools/make_skeleton.py`
projects them (their first frame is the guard, so patch tracking can't start from the rotation).
All three items were dressed on all ten animations (42-63 generations each, ~500 in all).

Captured one item worn at a time into `source/knight/` (see `tools/import_paperdoll.py`):
`<state>_walkidle|tools|attackfidget|move|combat.png` for state hair / chest / legs (GIF joins,
`outfit=worn`) and `combat_bare.png` (the bare combat clips, joined from `character:<id>:<dir>:combat_idle`
refs, since bare GIFs merge identical frames). GIFs can still drop a repeated frame from a worn
capture: the importer puts it back (`unmerge`). The importer writes `body_<anim>.png` from the hair
capture (the hair is part of him) and `knight_chest_<anim>.png` / `knight_legs_<anim>.png`.

**Knight Helm** (slot head): item `857fba20-4aa9-4d56-8e44-3010168b1242`, 6 generations: "a polished steel kettle
helm: a tall rounded steel dome covering the whole top, sides and back of the head and all the hair, a raised ridge
running over the middle, a wide flared steel brim with a dark rolled edge low over the brow, bright white highlights
on grey steel, face open below the brim, no plume, no visor". Not dressed on the clips (26 clips would cost hundreds):
its 8 rotation layers (`source/knight/helm_rotations.png`, S SE E NE N NW W SW, joined from the item's layer links)
are seated on his head in every frame by `tools/make_knight_helm.py`, which finds the head of
`hair_rotations.png` (the same rotations bareheaded) in each `body_*` frame. Any rigid headgear can be made this way.

### Combat framework clips (docs/combat.md)
The first skeleton-v3 combat clips, poses written out in `tool_poses.json` (each starts and ends on the guard
pose, so they chain), all 8 directions generated (nothing mirrored: the sword stays in the right hand),
drawn empty-handed. Descriptions say "bare empty hands, no weapon": with "sword" or "shield" in the
description PixelLab drew one (those frames were regenerated).

| clip | frames | PixelLab group |
|---|---|---|
| block_hold | 6 | 4c03766f-a83c-4ede-84a9-2e2585206c74 |
| weapon_draw | 8 | aa38fb64-ff0f-4595-b063-9e21c12d5798 |
| hit_react | 6 | a980d11a-2267-4120-80ca-b4560764fe9d |
| block_walk | 8 | 792bc60a-1bea-4e14-bba4-2e49c1c5ba93 (shield-up shuffle; sheet `blockwalk`) |
| shield_slam | 12 | 639fbb48-147f-41e6-8adc-6b9c3bc67c25 (the HHH finisher: shield raised overhead, slammed into the ground; sheet `slam`; 24 to generate, 63 to dress. The first, forward-slam version ce2be126-8ea8-4795-8d8c-2fb67eea0415 is unused) |

### Combat animation overhaul (docs/combat.md "Animation quality")
These replace the first versions of the attacks, block raise, strafes and back-step (old groups:
shield_bash 31416aa4-…, shield_swipe 485eba15-…, sword_heavy_1 6772990d-…, sword_heavy_2 3e6f8257-…,
block_raise bbc29a10-…, combat_walk_back bd8b93f1-…, strafes 9f9610dc-… / 3c77dd0f-…; unused now) and
add the blocked-hit recoils and the knight's dodge. Each attack has anticipation → acceleration → impact →
follow-through → recovery, with per-frame timing in the build script's `FRAME_TIMING`. 24 generations a
clip (3 per direction), 42-63 to dress with the three knight items.

| clip | frames | PixelLab group | sheet |
|---|---|---|---|
| sword_heavy_1 | 14 | e5d64b02-163b-4d43-ab48-d57b7a7b1ee2 | heavy1v2 |
| sword_heavy_2 | 14 | 1d194e5d-3b05-477e-b026-c9588213dc78 | heavy2v2 |
| shield_bash | 12 | 4246d3ef-eb20-47e3-88c7-99173fe1d13e | bashv2 |
| shield_swipe | 12 | 4f88bf11-7078-4c6a-ac88-f613495c5365 | swipev2 |
| block_raise | 6 | e402f51c-780b-48dc-a78a-247744bf7a39 | raisev2 |
| block_hit_light | 5 | 72558da3-b3ad-495b-af04-9de6a0d237f8 | blockhitl |
| block_hit_heavy | 8 | 2c4e7885-38c3-40b4-956f-e0f73b7ae381 | blockhith |
| combat_strafe_left | 8 | 148c9f0a-2c9f-46f3-8507-f13aee689acb | strafel2 |
| combat_strafe_right | 8 | df6011c5-3d52-464a-83df-be1d01bcf097 | strafer2 |
| combat_walk_back | 8 | d2c9989d-e5c2-4436-bfca-b7f58322da97 | walkback2 |
| combat_dodge | 10 | 4635c4d2-7184-4e49-9ec3-13e842e37545 | dodge |

**crushing_slash** (15 frames, the HHL finisher): not PixelLab. Put together by `tools/make_crushing_slash.py` from legs,
torso and head of the heavy cut, heavy sweep and shield bash, lined up by their 3D poses, with the sword arm painted
where none of them holds it; all layers (body, helmless, chest, legs, helm) alike. Its poses follow one OpenArt sheet
(`source/knight/oa_crushing_slash.png`, GPT Image 2.5 Sunburst, history 44Pn8GhriTjb6ooZDaiW, 10 credits), which is only a
guide: drawn far finer than he is, so nothing of it is in the game. New clips can be made this way without credits.

**storm_helm / storm_chest / storm_legs, headless** (the Storm set): `tools/make_storm_gear.py`. The closed helm is drawn by
hand from five sides (the others mirrored) and seated like the knight's; plate and greaves take the knight's cut, in black
steel, with gold laid on each frame by the skeleton's joints, and cover what he leaves bare; `headless_*` is the body with no
head (a closed helm, `ItemData.hides_head`). The look follows two OpenArt sheets, guides only: `source/storm/oa_storm_turnaround.png`
(GPT Image 2.5 Sunburst, image2image, 2k, history skBghMGa0jRewbzJDnmm) and `oa_storm_items.png` (text2image, 1k, history
tMQUzEhQDGNY2rQ88olI).

Strafes: a first try with both feet spreading at once (188467e2-…, 92c0a84b-…, unused) had PixelLab
drop him into the splits on the wide frames: keep the feet within ~0.22 box units and move one foot at a
time. New clips are cheapest to try in two directions (south, east) first, then add the other six to the
same group without poses. Hair captures (`hairitem_<sheet>.png`, `outfit=<hair id>`) usually come back a
frame or two short per row (identical frames merged): the importer puts them back.

All three knight items dressed on each (42-55 generations a clip). Captures in `source/knight/`:
`bare_<sheet>.png` from `character:<id>:<dir>:<group or name>` refs and `<state>_<sheet>.png` GIF joins
(`outfit=worn`, one item worn at a time) for the sheets shield, heavy, block, steps (walk_back + strafe_left),
drawstrafe (weapon_draw + strafe_right) and react. **Join the eight directions in the importer's row order:
south, south-east, east, north-east, north, north-west, west, south-west.** The overhaul sheets and the
slam (`MIRRORED_ORDER_SHEETS` in the importer) were joined the other way round (south, south-west, west, ...),
which put the west drawing in the east row (he faced away from his swings); the importer reorders those rows,
so leave them as they are and keep new captures out of that list. `import_paperdoll.py` (`import_knight_clips`) keeps only
the figure (`keep_figure`: PixelLab sometimes draws a loose swoosh streak beside a swing).
`make_skeleton.py`: the sword clips and the draw are projected with held sword angles (TOOL_ANIMS); the
shield clips, block_raise, hit_react, the blocked-hit recoils and the dodge per frame without them
(PLAIN_ANIMS; the recoils, RECOIL_ANIMS, take block_hold's grip moved by the pose's offset from it, so the
shield doesn't jump when a hit lands); block_hold, walk_back and the strafes with one guard grip per
direction (GUARD_ANIMS); shield_slam is a PLAIN_ANIMS clip. Other finisher clips and Bow / Dagger clips are
not made yet (docs/combat.md).
