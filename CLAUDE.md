# CLAUDE.md

Guidance for Claude (Claude Code or Claude app) working in this repo.

## Project
Top-down 2D pixel-art monster-hunting RPG. Three-person team. Core idea: a stronger weapon is not always the best weapon — monsters have per-element damage multipliers, armor sets have trade-offs, and preparation (crafting, cooking, potions) matters alongside player skill.

Current goal: **first playable hunt** — find and house the blacksmith, prepare a loadout, defeat a monster, forge its gear, use it on the next hunt. Do not build beyond the current milestone without asking.

## Engine
- **Godot 4.8-stable, standard build, GDScript only.** Never change `config/features` or upgrade the engine version.
- Renderer: Compatibility. Base resolution 640×360, integer scaling, stretch mode `canvas_items` (2D drawn at screen resolution: art stays crisp with Nearest filtering, but motion, wind sway and the camera move in screen pixels so they look smooth), 2D pixel snap.
- Headless checks:
  - Import / parse: `godot --headless --path . --import`
  - Run briefly: `godot --headless --path . --quit-after 5`
  - Re-apply settings: `godot --headless --path . --script res://tools/apply_project_settings.gd`
  - Smoke test: `godot --headless --path . --script res://tests/movement_smoke_test.gd` (must print PASS; covers movement, idle, collectables, camp, clock, day/night, music, foliage sounds, equipment, hotbar, skeleton, tool use)
- SceneTree scripts (tools/tests) compile before autoloads exist: do scene work in `_initialize()`, and in tests reach autoloads with `root.get_node("GameClock")`, not the global name.

## Current prototype content
- Player: `game/player/player.tscn` — PixelLab peasant as a **paperdoll**: the body sprite is the bare base (`assets/art/characters/peasant/paperdoll/body_*.png`) and worn gear is drawn over it by layer sprites (`FeetLayer`, `LegsLayer`, `ChestLayer`, `HandsLayer`, `HeadLayer`) from each item's `layer_frames` (starter: hood → head, tunic+belt → chest, boots → feet; see paperdoll/SOURCE.md for how they were made and how to add gear). 8 directions, 48×48 frames, origin at feet. Animations: `idle_*` (8-frame breathing loop), `walk_*`, one-shot `tool_chop_*` / `tool_dig_*`, and one-shot idle fidgets (`fidget_scratch_*`) that play after standing still (`fidget_interval`, `fidgets` on the Player).
- World: `game/world/test_map.tscn` — 64×40 dark forest: PixelLab 16×16 grass/dirt Wang tileset (`assets/art/tilesets/forest/`, a "Match Corners" terrain set for painting), trees/props as scenes in `game/world/props/`, falling leaves + dust (`Ambience`), vignette (`Atmosphere`), invisible `Bounds`.
- World objects are future collectables. `data/world/forest_props.json` (designer-editable) defines per object: base point, solid footprint, hit box, `tool` (hand/axe/pickaxe), `drop`, `hits`, `sway`. `tools/make_forest_catalog.py` regenerates it; footprints of solid objects are hand-set there. Each prop scene: root `Harvestable` (`game/world/harvestable.gd`, `take_hit(tool)` stub, not wired to input yet) → `Sprite` (base-anchored, `sway.gdshader` smooth wind for plants) → `Body` (StaticBody2D footprint, layer world) → `HitArea` (Area2D, layer interactables) → `Reactor` (plants: `plant_reactor.gd`, walk-through plants bend away from the player and spring back; trees shudder and drop leaves when the trunk is bumped) → `Canopy` (trees and the tent: `canopy_fader.gd`, see-through while the player is behind them).
- Starting camp around the spawn (tile 24,22): animated `Bonfire` (flames, flickering PointLight2D, sparks, smoke; `game/world/campfire.gd`), old tent, bedroll, log seat, firewood, stump with axe. Layout in `CAMP_LAYOUT` / `BONFIRE_CELL` in the build script.
- Time (Don't Starve rules): autoload `GameClock` (`game/autoload/game_clock.gd`). A day is 8 real minutes = 16 segments × 30 s, running Day → Dusk → Night; the segment split depends on the season (mid-season day/dusk/night: Autumn 8/6/2, Winter 5/5/6, Spring 5/8/3, Summer 11/1/4; it shifts gradually toward the neighbouring season, halfway on the change-over day). Seasons: Autumn 20 days → Winter 15 → Spring 20 → Summer 15 (70-day year); starts Day 1 of Autumn at dawn. API: `elapsed` (s into the day), `segment()`, `phase()`, `segments` (today's split), `phase_weights()`, `darkness()` (day 0, dusk 0.5, night 1), `advance(seconds)`, `set_phase(phase, seconds_in)`, static `segments_for(season, day_of_season)`; signals `segment_passed`/`phase_changed`/`day_passed`/`season_changed`. Hold **T** (`time_fast`) to run 30× faster for testing.
- Day/night: `DayNight` CanvasModulate (`day_night.gd`, blends day/dusk/night colours by `phase_weights()`, 8 s fades); vignette deepens and fireflies on the `NightFX` layer fade in with `darkness()`; the bonfire light is the main light source at night.
- HUD: `HUD` CanvasLayer in `main.tscn`, top-left Don't Starve-style clock (`game/ui/hud_clock.gd`): 39 px dial drawn pixel by pixel (16 segments, yellow day / red dusk / blue night for today's split, hand sweeping clockwise from the top), day number in the hub, then season name and phase with a sun/horizon/moon icon. Silkscreen pixel font at 8px.
- Items & equipment: `ItemData` resources in `data/items/` (`game/items/item_data.gd`: kind, equip `slot`, stats precision/defense/offense/endurance/mobility, `tool`, `base_damage`/`element`, icon, `held_texture` + `grip`, paperdoll `layer_frames`). The build makes missing ones from `ITEMS` in the build script and never overwrites existing files (designer edits are kept); icons from `tools/make_item_icons.py` (`assets/art/items/`). Player children: `Inventory` (30 slots, first 10 = hotbar, `selected`), `Equipment` (Headgear→Precision, Chest Armor→Defense, Gauntlets→Offense, Leg Armor→Endurance, Boots→Mobility, plus Primary/Secondary weapon; `total_stats()`), `start_kit` (`data/player/start_kit.tres`). Mobility adds 3% speed per point. Held: the selected hotbar tool/weapon in the right hand, else the primary weapon; the secondary in the left, put away while a work tool (Kind TOOL) is in hand. `equip_from_inventory(i)` / `unequip_to_inventory(slot)`.
- Tool use: left click (`attack`, also J) plays the item's `use_animation` toward the mouse (`use_held_item(toward)`), movement paused, held button repeats; `tool_used(item, at)` fires on the impact frame (`use_impact_frames`; not wired to harvesting yet). Animations: `tool_chop` (axe, hoe, pickaxe) and `tool_dig` (shovel), PixelLab skeleton clips drawn empty-handed (paperdoll/SOURCE.md, poses in `paperdoll/tool_poses.json`). The tool swings via `SkeletonFrames.held` (per frame: angle, behind, length; `tools/make_skeleton.py` projects the poses) and `SkeletonRig.swing_transform`; between uses tools hang head-down (`CARRY_ANGLES`). Items behind the body are drawn from the player's `BehindBody` node (never a negative z_index: it sinks under the ground).
- Skeleton: `Skeleton` node on the Player (`game/player/skeleton_rig.gd`) follows the body's animation frame using `data/player/peasant_skeleton.tres` (18 joints per frame, see the peasant SOURCE.md); markers Head/Chest/Hips/HandR/HandL/FootR/FootL; held items sit on the hands, behind the body when that hand is on the far side; paperdoll layer sprites (`FeetLayer`…`HeadLayer`) are kept on the body's frame. **F3** (`debug_skeleton`) draws it.
- HUD hotbar (`game/ui/hotbar.gd`, bottom centre): keys **1–0** / mouse wheel select, left-click selects, right-click equips; item name shows on selection. Equipment panel (`game/ui/character_panel.gd`, **Tab / I**): slots, roles, stat totals; right-click a slot to unequip.
- Audio: buses Master ← `Music`, `SFX` (`default_bus_layout.tres`, made by the build script). Music: `Music` node in `main.tscn` (`game/audio/music.gd`) loops `assets/audio/music/forest_day.ogg` through day and dusk and crossfades to `forest_night.ogg` at night (soundtracks of OpenArt videos, cut into loops; see that folder's SOURCE.md). Foliage SFX: synthesized by `tools/make_sfx.py` into `assets/audio/sfx/` (grass_rustle, leaves_rustle, twig_snap, tree_bump, trunk_knock; one AudioStreamRandomizer `.tres` per set). Each prop's `sound` field in `forest_props.json` picks its set; `plant_reactor.gd` plays it on contact (lazy AudioStreamPlayer2D, 0.25 s cooldown); rigid props with a sound (sticks, branch, dead trunk) get a silent-motion reactor.
- Placement is grid-based: solids stand at tile centres with a free one-tile ring (always reachable), collectables take one tile each, ground-cover grass fills gaps. Keep this when adding objects so cutting/mining stays clean.
- All environment art shares one 32-colour palette (listed in `assets/art/environment/forest/SOURCE.md`); pass it to PixelLab for new environment assets.
- `tools/build_prototype_scenes.gd` regenerates these scenes; re-running it overwrites them, so don't re-run after hand-editing the scenes in the editor.
- Tile size: 16×16.

## PixelLab workflow
- Generate with the PixelLab connector; the workspace cannot download from PixelLab directly. To get pixels, use `pixelart_workbench` `join`/`inspect` and cut the sheet out of the saved preview (drop the label header, key out the flat preview background #1f252c).
- Record each asset's PixelLab id and settings in a SOURCE.md next to it, so it can be extended (new animations, outfits, chained tilesets). Environment object ids: `tools/pixellab_objects.json`.
- Don't use PixelLab frame animations (animate_object v3) for foliage: each frame is redrawn, so trees/bushes shimmer instead of swaying. Plant motion is procedural (`sway.gdshader` + `plant_reactor.gd`).

## Conventions
- Static typing everywhere (`var hp: int`, `func f(x: float) -> void`). Untyped declarations warn.
- Feature folders under `game/`; a scene and its script live side by side, snake_case filenames.
- Game data (monster multipliers, item stats, recipes) lives in `data/` as Resources, not hard-coded in scripts, so the designer can edit it.
- Damage rule: `effective_hit = base_damage × monster_multiplier[element]`. Resistances reduce incoming damage, capped at 75%.
- Use the named physics layers and input actions from `project.godot`; don't add raw keycodes in scripts.
- Prefer signals over direct node paths between features. Keep autoloads few.
- Commit `.uid` files. Never commit `.godot/`.

## Art (PixelLab)
Current standard: 16×16 tiles, characters ~27px tall on 48×48 frames, 8 directions, low top-down view, dark muted medieval palette (see the peasant and grassland assets). Ask before generating new production assets. Exports go in `assets/art/<category>/`.

## Git
Work on a branch and open a PR; `main` must always import and run headless without errors.
