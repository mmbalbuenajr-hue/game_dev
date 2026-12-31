extends SceneTree
## Builds the prototype's resources and scenes from the PixelLab art:
##   game/player/peasant_frames.tres, game/player/player.tscn,
##   game/world/forest_tileset.tres, game/world/props/*.tscn, game/world/test_map.tscn, game/main/main.tscn
## Run after importing art:
##   godot --headless --path . --import
##   godot --headless --path . --script res://tools/build_prototype_scenes.gd
## Scenes are normal Godot scenes afterwards; edit them in the editor freely
## (re-running this script overwrites them).

const ART := "res://assets/art/characters/peasant/"
const FRAME := Vector2i(48, 48)
const FEET_OFFSET := Vector2(0, -12) # feet sit at y=36 in a 48px frame
## Row order of the PixelLab sheets (peasant_idle.png, peasant_walk.png).
const SHEET_ROWS: Array[String] = [
	"south", "south_east", "east", "north_east", "north", "north_west", "west", "south_west",
]
## name, fps, loops. Sheets: paperdoll/<part>_<name>.png (tools/import_paperdoll.py); the body is
## the bare paperdoll base, worn gear is drawn over it as layers.
const ANIMS := [
	["idle", 7.0, true],
	["walk", 10.0, true],
	["fidget_scratch", 8.0, false],
	["tool_chop", 12.0, false], # axe / hoe / pickaxe (left click)
	["tool_dig", 10.0, false], # shovel
	["attack_strike", 13.0, false], # weapons and the torch: a one-handed diagonal strike
	["sprint", 14.0, true], # Shift: PixelLab running-8-frames
	["dash", 32.0, false], # Space: a quick low lunge (frames 1-7 play over the 0.22 s burst)
	["combat_idle", 7.0, true], # combat stance (R): guard up, sword and shield ready
	["combat_walk", 10.0, true], # combat stance: walking on guard (toward the aim)
	["combat_walk_back", 15.0, true], # combat stance: backing away from the aim (long steps; fps matched to speed)
	["combat_strafe_left", 16.0, true], # combat stance: side-shuffling (his left / right of the aim), two shuffles a cycle
	["combat_strafe_right", 16.0, true],
	["shield_bash", 14.0, false], # light attack 1 (left click): shield punched forward
	["shield_swipe", 14.0, false], # light attack 2: shield swept across
	["shield_slam", 14.0, false], # the shield chain's finisher (HHH): shield raised overhead, slammed into the ground
	["sword_heavy_1", 14.0, false], # heavy attack 1 (right click): diagonal cut
	["sword_heavy_2", 14.0, false], # heavy attack 2: horizontal sweep
	["crushing_slash", 14.0, false], # finisher HHL (tools/crushing_slash_builder.gd puts it in without this script)
	["block_raise", 18.0, false], # Shift in combat stance: shield up...
	["block_hold", 5.0, true], # ...and held
	["block_walk", 8.0, true], # ...or held up while shuffling along (30% speed)
	["block_hit_light", 16.0, false], # a light blow on the raised shield: a jolt
	["block_hit_heavy", 14.0, false], # a heavy blow: rocked back on his heels, braces, pushes forward
	["combat_dodge", 30.0, false], # Space with the knight gear: a low leap on guard (frames 1-6 the burst, then the landing)
	["weapon_draw", 14.0, false], # R: sword out of the scabbard into guard (reversed to sheathe)
	["hit_react", 12.0, false], # flinch when hit
]
## Per-frame timing (duration multipliers, 1 = one frame at the clip's fps) for clips with weight:
## slow anticipation, a snappy strike, a held impact, then recovery (docs/combat.md).
const FRAME_TIMING := {
	# guard, coil, coil, held, drive, IMPACT, overshoot, follow-through, recover x3, guard (12 frames)
	"shield_bash": [1.0, 0.9, 1.0, 1.1, 0.5, 1.5, 0.9, 0.9, 0.9, 0.9, 0.9, 0.9],
	"shield_swipe": [1.0, 0.9, 1.0, 1.1, 0.5, 1.4, 1.0, 0.9, 0.9, 0.9, 0.9, 0.9],
	# guard, lift, overhead, held at the peak, down fast, IMPACT (held), hold, crouch, rise, recover x3
	"shield_slam": [1.0, 1.0, 1.2, 2.2, 0.5, 2.0, 1.2, 1.0, 0.9, 0.9, 0.9, 0.9],
	# guard, wind-up x3, held at the top, accelerate, IMPACT, follow-through x2, recover x4, guard (14)
	"sword_heavy_1": [1.0, 1.0, 1.1, 1.2, 1.5, 0.5, 1.3, 1.0, 1.0, 0.9, 0.9, 0.8, 0.8, 0.8],
	"sword_heavy_2": [1.0, 1.0, 1.1, 1.2, 1.4, 0.5, 1.0, 1.1, 1.1, 1.0, 0.9, 0.8, 0.8, 0.8],
	"crushing_slash": [0.7, 0.9, 0.9, 1.0, 1.1, 1.9, 0.5, 1.7, 1.1, 1.4, 0.9, 0.9, 0.8, 0.8, 0.8],
	"block_raise": [0.8, 0.7, 0.9, 1.2, 1.3, 1.0],
	"block_hit_light": [0.6, 1.4, 1.0, 1.0, 1.0],
	"block_hit_heavy": [0.6, 1.2, 1.6, 1.2, 1.0, 1.0, 1.0, 1.0],
	"combat_dodge": [1.0, 0.8, 0.9, 0.9, 1.0, 1.2, 1.2, 1.1, 1.0, 1.0],
	"weapon_draw": [1.0, 1.2, 1.0, 0.8, 0.8, 1.0, 1.0, 1.2],
}
const PAPERDOLL := "res://assets/art/characters/peasant/paperdoll/"
## Paperdoll layer -> the starter item that wears it.
const PAPERDOLL_ITEMS := {"head": "peasant_hood", "chest": "linen_tunic", "feet": "patched_trousers",
	"knight_chest": "knight_breastplate", "knight_legs": "knight_greaves",
	"knight_helm": "knight_helm"} # (its frames, and helmless_*: tools/make_knight_helm.py)

const TILESET_IMAGE := "res://assets/art/tilesets/forest/forest_grass_dirt_16.png"
const PROPS_CATALOG := "res://data/world/forest_props.json"
const PROP_ART := "res://assets/art/environment/forest/"
const PROP_SCENES := "res://game/world/props/"
const T := 16
const MAP_W := 304
const MAP_H := 202
## Props are grouped in chunks of this many tiles a side (shown only near the camera).
const CHUNK := 24
const GRASS := 0 # terrain ids in terrain set 0
const DIRT := 1
## Wang tiles by corners NW, NE, SW, SE (G = grass, D = dirt), from PixelLab's metadata.
const WANG := {
	"GGDG": Vector2i(0, 0), "GDGD": Vector2i(1, 0), "DGDD": Vector2i(2, 0), "GGDD": Vector2i(3, 0),
	"DGGD": Vector2i(0, 1), "GDDD": Vector2i(1, 1), "DDDD": Vector2i(2, 1), "DDDG": Vector2i(3, 1),
	"GDGG": Vector2i(0, 2), "DDGG": Vector2i(1, 2), "DDGD": Vector2i(2, 2), "DGDG": Vector2i(3, 2),
	"GGGG": Vector2i(0, 3), "GGGD": Vector2i(1, 3), "GDDG": Vector2i(2, 3), "DGGG": Vector2i(3, 3),
}
## Full grass and full dirt tiles also get flipped/rotated copies so big areas don't repeat visibly.
const VARIANT_FLAGS := [
	[false, false, false], [true, false, false], [false, true, false], [true, true, false],
	[false, false, true], [true, false, true], [false, true, true], [true, true, true],
]

const LAYER_WORLD := 1 << 0
const LAYER_PLAYER := 1 << 1
const LAYER_INTERACTABLES := 1 << 6
## Wind sway: how much of the sprite (from the bottom) stays rigid, by kind.
## How often each object is picked when scattering (default 1.0).
const PICK_WEIGHT := {
	"oak_large": 1.3, "tree_round": 1.3, "tree_tall": 1.3, "birch": 0.8, "birch_pair": 0.6,
	"tree_young": 0.8, "dead_tree": 0.5, "dead_trunk_broken": 0.25,
	"stump_cut": 0.3, "stump_mossy": 0.6, "mushrooms": 0.6, "stones": 0.7, "rock_small": 0.6,
	"stump_large": 0.5, "boulder_large": 0.6,
}
const SWAY_RIGID := {"tree": 0.35, "prop_large": 0.2, "prop": 0.15, "ground_cover": 0.05, "camp": 0.2, "pond": 0.12,
	"lily": 0.0}
## The starting camp sits in a clearing at the centre of the map: the bonfire in the middle, the
## tent and bedroll west of it (the player wakes between bedroll and fire), firewood and the axe
## stump east, a log seat south facing the fire, and below it the farm field with the well at its
## east end. Nothing scattered may overlap a camp piece (_clear_camp). Prop name -> cell.
const CAMP_CENTER := Vector2i(152, 101)
const CAMP_LAYOUT := {
	"tent_old": Vector2i(147, 99), "bedroll": Vector2i(147, 101), "log_seat": Vector2i(152, 103),
	"firewood_pile": Vector2i(154, 100), "stump_axe": Vector2i(155, 102),
}
const BONFIRE_CELL := Vector2i(152, 101)
## The town (a walled yard with the house in it: Fort.CAMP, Home). The forest is scattered round the old
## camp above, so it never changes; then _lay_out_town moves the camp pieces here, paints the paths and
## clears the yard. Prop name -> cell.
const TOWN := Rect2i(136, 86, 36, 36) ## tiles, the walls included
const TOWN_HOUSE := Rect2i(145, 91, 18, 13) ## tiles, its walls included
const TOWN_LAYOUT := {
	"tent_old": Vector2i(143, 113), "bedroll": Vector2i(147, 114), "log_seat": Vector2i(150, 110),
	"firewood_pile": Vector2i(160, 115), "stump_axe": Vector2i(162, 116),
}
const TOWN_FIRE := Vector2i(153, 110)
const TOWN_SPAWN := Vector2i(154, 113)
## Beaten earth: [from, to, half width], in tile corners.
const TOWN_PATHS := [[Vector2(154, 103), Vector2(154, 127), 2.0], [Vector2(154, 109), Vector2(177, 109), 1.2],
	[Vector2(154, 111), Vector2(143, 112), 1.2], [Vector2(151, 109), Vector2(144, 104), 1.2],
	[Vector2(154, 110.5), Vector2(154.2, 110.5), 4.6], [Vector2(162, 113), Vector2(164.5, 113), 3.4],
	[Vector2(155, 110), Vector2(162, 113), 1.2], [Vector2(141, 91.5), Vector2(143, 95), 1.0]]
const SPAWN_CELL := Vector2i(150, 101)
## Bare ground around the camp, in tiles from CAMP_CENTER.
const CLEARING_RADIUS := 6.5
## Ponds: a PixelLab water / dirt Wang set chained to the forest dirt (assets/art/tilesets/pond/),
## painted on the Water layer over the ground; each pond gets a muddy dirt shore, reeds, cattails,
## sedge, marshwort and mossy stones on the bank and lily pads on the water (art: environment/pond/).
## Placed with their own random numbers so the rest of the forest stays as it was.
const POND_TILESET_IMAGE := "res://assets/art/tilesets/pond/pond_water_dirt_16.png"
const POND_COUNT := 7
const POND_SEED := 4711
const POND_NAMES := ["STILLWATER", "MIRKMERE", "REEDY HOLLOW", "BLACKWATER POOL", "FROGMIRE", "WILLOW MERE",
	"GREYMERE"]
## Keep ponds this many tiles from these spots: the camp, and the open ground the smoke test runs on.
const POND_AVOID := {Vector2i(152, 101): 30.0, Vector2i(40, 34): 14.0, Vector2i(140, 95): 12.0}
## The lake: Duskmere, east of the camp, about 3-4 times the open water of a pond, so it has shallow
## banks, a medium ring and a deep middle (fishing depths, FishingWaters). An uneven union of
## ellipses (lobes: [dx, dy, rx, ry] in tiles from the centre) with a spit of land (spit, same form)
## reaching into it from the north, so there is a way out toward deeper water. Its own random numbers
## (LAKE_SEED), so the ponds and the forest stay as they were.
const LAKE := {"name": "DUSKMERE LAKE", "center": Vector2(194, 97),
	"lobes": [[0.0, 0.0, 12.5, 7.5], [9.5, 4.0, 6.5, 4.5], [-8.5, -2.5, 6.0, 4.0], [2.0, 6.0, 6.0, 3.5]],
	"spit": [3.0, -8.0, 1.7, 4.8]}
const LAKE_SEED := 9137
## Fishing spots: shore cells (bearing in degrees from the lake's centre) kept free of reeds and
## shore plants, so he can stand at the water and cast.
const LAKE_LANDINGS := [0.0, 55.0, 130.0, 200.0, 250.0, 305.0]
## The rowboat's mooring: off the fishing spot at this bearing (the camp side), this many tiles out.
const BOAT_LANDING := 200.0
const BOAT_OFFSHORE := 1.9
const POND_AREA := "res://data/fishing/areas/pond.tres"
const LAKE_AREA := "res://data/fishing/areas/lake.tres"
const WATER := 2 # terrain id of the water in the pond tileset's terrain set (dirt is DIRT)
## Farm: a field south of the camp (tiles there can be tilled with the hoe) and a well beside it
## (two tiles wide: WELL_CELL and the tile to its right). Withered plots: already tilled, with dead
## plants to clear (hoe or E) before planting.
const FARM_FIELD := Rect2i(138, 95, 6, 6)
const WITHERED_PLOTS := Rect2i(138, 95, 4, 2)
const WELL_CELL := Vector2i(141, 104)
## Map icons (minimap): node name -> icon.
const MAP_ICONS := {"TentOld": "tent", "Bonfire": "fire", "Well": "well", "Workbench": "bench",
	"CharcoalKiln": "kiln"}
## The wooden workbench (crafting), east of the fire.
const WORKBENCH_CELL := Vector2i(161, 112)
## The charcoal kiln (logs -> charcoal, the bonfire's fuel), east of the firewood and the axe stump.
const KILN_CELL := Vector2i(165, 113)
const FARM_ART := "res://assets/art/farming/"
const CAMP_ART := "res://assets/art/environment/camp/"
## Items: one ItemData .tres each in data/items/ (made once; the build keeps designer edits).
## [id, name, kind, slot, max_stack, {stats}, tool, base_damage, description]
const ITEMS := [
	["axe", "Axe", "TOOL", "NONE", 1, {}, "axe", 3.0, "Fells trees. A poor weapon in a pinch."],
	["pickaxe", "Pickaxe", "TOOL", "NONE", 1, {}, "pickaxe", 3.0, "Breaks rocks and stone."],
	["hoe", "Hoe", "TOOL", "NONE", 1, {}, "hoe", 2.0, "Tills soil for planting."],
	["shovel", "Shovel", "TOOL", "NONE", 1, {}, "shovel", 2.0, "Digs holes and moves earth."],
	["sickle", "Sickle", "TOOL", "NONE", 1, {}, "sickle", 3.0, "Cuts tall grass in a wide sweep. A poor weapon."],
	["wooden_bucket", "Wooden Bucket", "TOOL", "NONE", 1, {}, "water", 0.0, "Waters crops. Refill it at a well."],
	["torch", "Fire Torch", "TOOL", "NONE", 10, {}, "", 0.0, "A burning brand. Lights the way at night. Burns down in hand, faster in the rain."],
	["carrot_seeds", "Carrot Seeds", "SEED", "NONE", 99, {}, "", 0.0, "Plant on tilled soil. Water daily."],
	["carrot", "Carrot", "FOOD", "NONE", 99, {}, "", 0.0, "Crunchy and sweet."],
	["wooden_club", "Wooden Club", "WEAPON", "PRIMARY", 1, {}, "", 7.0, "A heavy branch, roughly shaped. Blunt."],
	["wooden_buckler", "Wooden Buckler", "WEAPON", "SECONDARY", 1, {"defense": 2}, "", 0.0, "A small plank shield."],
	["peasant_hood", "Peasant Hood", "ARMOR", "HEAD", 1, {"precision": 1}, "", 0.0, "Keeps the rain out of your eyes."],
	["linen_tunic", "Linen Tunic", "ARMOR", "CHEST", 1, {"defense": 1}, "", 0.0, "Worn brown linen with a rope belt."],
	["patched_trousers", "Patched Trousers", "ARMOR", "LEGS", 1, {"endurance": 1, "mobility": 1}, "", 0.0,
		"Mended trousers tucked into soft old boots."],
	# The knight's starting gear (no headgear yet).
	["knight_sword", "Knight's Sword", "WEAPON", "PRIMARY", 1, {}, "", 8.0, "A plain steel arming sword. Slash."],
	["knight_shield", "Round Shield", "WEAPON", "SECONDARY", 1, {"defense": 3}, "", 4.0,
		"Oak boards in a brass rim, with a steel boss. Blunt, and it blocks."],
	["knight_helm", "Knight's Helm", "ARMOR", "HEAD", 1, {"precision": 1, "defense": 2}, "", 0.0,
		"A polished steel kettle helm with a broad brim. Turns blows and rain alike."],
	["knight_breastplate", "Knight's Breastplate", "ARMOR", "CHEST", 1, {"defense": 3, "offense": 1}, "", 0.0,
		"A polished steel breastplate with pauldrons and plate gauntlets."],
	["knight_greaves", "Knight's Greaves", "ARMOR", "LEGS", 1, {"endurance": 2, "mobility": 1}, "", 0.0,
		"Steel greaves and sabatons under a short navy skirt."],
	["sticks", "Sticks", "MATERIAL", "NONE", 99, {}, "", 0.0, "Kindling and crafting."],
	["stones", "Stones", "MATERIAL", "NONE", 99, {}, "", 0.0, "Small stones."],
	["logs", "Logs", "MATERIAL", "NONE", 99, {}, "", 0.0, "Firewood and timber."],
	["charcoal", "Charcoal", "MATERIAL", "NONE", 99, {}, "", 0.0, "Wood burned slow in the kiln. Fuels the bonfire: one lump burns a whole day."],
	["mushrooms", "Mushrooms", "FOOD", "NONE", 20, {}, "", 0.0, "Forest mushrooms. Better cooked."],
	["plant_fiber", "Plant Fiber", "MATERIAL", "NONE", 99, {}, "", 0.0, "Tough strands from bushes, ferns and grass."],
	["marshwort", "Marshwort", "MATERIAL", "NONE", 99, {}, "", 0.0, "A bitter pond-side herb with pale violet flowers. Healers steep it."],
	["earthworm", "Earthworm", "MATERIAL", "NONE", 99, {}, "", 0.0,
		"A fat worm dug from rain-soaked soil. Bait for fishing."],
	# Monster drops (crafting materials for the armour sets).
	["slime_gel", "Slime Gel", "MATERIAL", "NONE", 9999, {}, "", 0.0, "Cool, wobbling goo. Slimes drop it."],
	["slime_core", "Slime Core", "MATERIAL", "NONE", 9999, {}, "", 0.0, "The firm heart of a slime. Rare."],
	["wolf_pelt", "Wolf Pelt", "MATERIAL", "NONE", 9999, {}, "", 0.0, "Thick grey fur from a forest wolf."],
	["wolf_fang", "Wolf Fang", "MATERIAL", "NONE", 9999, {}, "", 0.0, "A long, sharp tooth."],
	["living_bark", "Living Bark", "MATERIAL", "NONE", 9999, {}, "", 0.0, "Bark from a rootling. Still warm."],
	["root_fiber", "Root Fiber", "MATERIAL", "NONE", 9999, {}, "", 0.0, "Tough stringy roots. Good for binding."],
	["heartwood", "Heartwood", "MATERIAL", "NONE", 9999, {}, "", 0.0, "Dense core wood of a rootling. Rare."],
]
## Grip pixel (where the hand holds it) for held items, by id; others use ItemData's default.
const ITEM_GRIPS := {"wooden_buckler": Vector2(5, 5), "wooden_club": Vector2(3, 13), "knight_sword": Vector2(3, 11),
	"axe": Vector2(3, 11), "pickaxe": Vector2(3, 11), "shovel": Vector2(3, 11), "sickle": Vector2(4, 12)}
## Use animation (left click) by id: the body animation played, see ANIMS.
const ITEM_USE := {"axe": "tool_chop", "pickaxe": "tool_chop", "hoe": "tool_chop", "shovel": "tool_dig",
	"wooden_club": "attack_strike", "torch": "attack_strike", "knight_sword": "attack_strike", "sickle": "attack_strike"}
## Damage element by id (default blunt): monsters take more or less of each (data/monsters/).
const ITEM_ELEMENT := {"axe": "slash", "pickaxe": "pierce", "hoe": "slash", "shovel": "blunt",
	"wooden_club": "blunt", "torch": "fire", "knight_sword": "slash", "sickle": "slash"}
## Combat values for items that already exist in data/items/: applied once (when the field is still
## at its old default), so the designer's later edits are kept. id -> {field: [old default, new value]}.
const ITEM_COMBAT_UPGRADE := {
	"wooden_club": {"base_damage": [6.0, 7.0], "use_animation": [&"", &"attack_strike"]},
	"pickaxe": {"base_damage": [2.0, 3.0], "element": [&"blunt", &"pierce"]},
	"axe": {"element": [&"blunt", &"slash"]},
	"hoe": {"element": [&"blunt", &"slash"]},
	"torch": {"base_damage": [0.0, 2.0], "element": [&"blunt", &"fire"], "use_animation": [&"", &"attack_strike"]},
	"knight_shield": {"base_damage": [0.0, 4.0]},
}
## Separate in-hand sprites, by id (assets/art/items/<id>_held.png).
## (axe, pickaxe and shovel: their icons mirrored, so the handle end sits bottom-left in the hand)
const ITEM_HELD := ["wooden_buckler", "axe", "pickaxe", "shovel", "wooden_bucket", "torch", "knight_shield", "sickle"]
## Extra ItemData fields by id (water carriers, seeds).
const ITEM_EXTRA := {
	"wooden_bucket": {"water_capacity": 10, "icon_empty": "wooden_bucket_empty", "grip": Vector2(5, 0)},
	"carrot_seeds": {"crop": "carrot"},
	# Bonfire fuel (game seconds one burns): charcoal a whole day, logs half a day.
	"charcoal": {"burn_seconds": 480.0},
	"logs": {"burn_seconds": 240.0},
	# The sickle sweeps a wide arc in front of him (tall grass, game/world/tall_grass.gd).
	"sickle": {"sweep_reach": 30.0, "sweep_arc": 170.0},
	# Put away out of combat stance (R): the sword in its scabbard at the hip, the shield on the back.
	"knight_sword": {"stow": &"hip", "stowed_texture": "knight_sword_sheathed"},
	"knight_shield": {"stow": &"back"},
	"knight_helm": {"hides_hair": true},
	"torch": {"grip": Vector2(2, 9), "light_radius": 92.0, "light_point": Vector2(2, 2), "held_upright": true, "light_seconds": 200.0,
		"base_damage": 2.0},
}

## Monster armour sets (data/sets/<id>.tres, pieces in data/items/, recipes in data/recipes/; all made
## once). Three pieces each, one per armour slot: headgear, armor (vest and gauntlets in one piece) and
## leggings (leggings and boots in one piece). Worn look: PixelLab draws each piece on the paperdoll
## after its icon (character_equipment, see paperdoll/SOURCE.md), captured into
## paperdoll/gear/<id>_<anim>.png; the build makes data/player/paperdoll/gear/<id>_frames.tres.
## Bonuses by pieces worn (they add up): gear stats, or max_health / max_stamina / health_regen /
## stamina_regen (per second).
## [id, name, {tier: {stat: value}}, {tier: text}, pieces: [id, name, slot, {stats}, description, {ingredient: amount}]]
const SET_DIR := "res://data/sets/"
const RECIPE_DIR := "res://data/recipes/"
## The armour sets' recipes are made switched off (Recipe.enabled): not offered at the workbench for now.
const ARMOR_RECIPES_ENABLED := false
const GEAR_ART := PAPERDOLL + "gear/"
const ARMOR_SETS := [
	["slimeguard", "Slimeguard", {2: {"health_regen": 0.5, "max_stamina": 15.0}, 3: {"max_health": 25.0}},
		{2: "Regain 0.5 health a second, +15 max stamina", 3: "+25 max health"}, [
		["gel_hood", "Gel Hood", "HEAD", {"precision": 2}, "A hood glazed with set slime gel. Sheds rain and blows.", {"slime_gel": 4}],
		["gel_armor", "Gel Armor", "CHEST", {"defense": 2, "offense": 1, "endurance": 1},
			"A springy gel jerkin with tacky gloves. Nothing slips from them.", {"slime_gel": 9, "slime_core": 1}],
		["gel_leggings", "Gel Leggings", "LEGS", {"endurance": 2, "mobility": 2},
			"Wobbly greaves on bouncy gel boots. Light on the feet.", {"slime_gel": 8, "slime_core": 1}],
	]],
	["wolfpelt", "Wolfpelt", {2: {"mobility": 2, "precision": 5}, 3: {"offense": 3, "mobility": 2}},
		{2: "+2 mobility, +5 precision", 3: "+3 offense, +2 mobility"}, [
		["wolfpelt_hood", "Wolfpelt Hood", "HEAD", {"precision": 3}, "A wolf's head pulled low. Sharpens the eye.", {"wolf_pelt": 2, "wolf_fang": 1}],
		["wolfpelt_armor", "Wolfpelt Armor", "CHEST", {"defense": 2, "offense": 3, "mobility": 1},
			"A warm fur vest and gauntlets with fangs over the knuckles.", {"wolf_pelt": 5, "wolf_fang": 3}],
		["wolfpelt_leggings", "Wolfpelt Leggings", "LEGS", {"endurance": 2, "mobility": 3},
			"Fur-lined leggings on soft fur boots. A hunter's quiet step.", {"wolf_pelt": 5, "wolf_fang": 1}],
	]],
	["rootwarden", "Rootwarden", {2: {"defense": 2, "stamina_regen": 1.5}, 3: {"max_health": 30.0, "health_regen": 0.5}},
		{2: "+2 defense, stamina comes back 1.5 a second faster", 3: "+30 max health, regain 0.5 health a second"}, [
		["bark_helm", "Bark Helm", "HEAD", {"precision": 1, "defense": 1}, "A cap of living bark. Heavy, but it holds.", {"living_bark": 3, "root_fiber": 1}],
		["barkplate", "Barkplate", "CHEST", {"defense": 5, "offense": 2, "mobility": -1},
			"Bark plates and root-bound gauntlets. Stout and slow.", {"living_bark": 7, "root_fiber": 5, "heartwood": 1}],
		["bark_greaves", "Bark Greaves", "LEGS", {"endurance": 3, "defense": 2, "mobility": 1},
			"Bark shin guards on rooted boots. Sure-footed on any ground.", {"living_bark": 6, "root_fiber": 3, "heartwood": 1}],
	]],
]

## Monsters (data/monsters/<id>.tres, made once; designer edits kept). Art: assets/art/monsters/<id>/
## (tools/import_monsters.py cuts the PixelLab captures; frames.json gives cell size and counts).
## Basic monsters of the first biome: low health and damage (the player has 100 health).
const MONSTER_DIR := "res://data/monsters/"
const MONSTER_ART := "res://assets/art/monsters/"
const MONSTERS := [
	{"id": "slime", "name": "Slime", "max_health": 14.0, "multipliers": {"blunt": 0.8, "slash": 1.3, "pierce": 1.0, "fire": 1.5},
		"knockback": 150.0, "damage": 4.0, "wander_speed": 12.0, "chase_speed": 30.0, "aggro_radius": 70.0,
		"leash_radius": 200.0, "attack_range": 14.0, "hit_reach": 20.0, "attack_cooldown": 1.6, "attack_windup": 0.4,
		"lunge_speed": 70.0, "bouncy": true, "body_radius": 5.0, "shadow_width": 14.0, "bar_height": 20.0,
		"attack_hit_frame": 4, "fps": {"walk": 8.0, "attack": 11.0, "death": 10.0},
		"drops": [["slime_gel", 0.9, 1, 2], ["slime_core", 0.2, 1, 1]]},
	{"id": "wolf", "name": "Forest Wolf", "max_health": 26.0, "multipliers": {"blunt": 1.2, "slash": 1.0, "pierce": 1.3, "fire": 1.4},
		"knockback": 110.0, "damage": 7.0, "wander_speed": 22.0, "chase_speed": 68.0, "aggro_radius": 110.0,
		"leash_radius": 260.0, "attack_range": 20.0, "hit_reach": 26.0, "attack_cooldown": 1.4, "attack_windup": 0.35,
		"lunge_speed": 110.0, "bouncy": false, "body_radius": 7.0, "shadow_width": 24.0, "bar_height": 30.0,
		"attack_hit_frame": 4, "fps": {"walk": 10.0, "attack": 12.0, "death": 10.0},
		"drops": [["wolf_pelt", 0.8, 1, 1], ["wolf_fang", 0.5, 1, 2]]},
	{"id": "rootling", "name": "Rootling", "max_health": 34.0, "multipliers": {"blunt": 0.7, "slash": 2.0, "pierce": 0.6, "fire": 2.5},
		"knockback": 60.0, "damage": 10.0, "wander_speed": 10.0, "chase_speed": 26.0, "aggro_radius": 60.0,
		"leash_radius": 180.0, "attack_range": 18.0, "hit_reach": 24.0, "attack_cooldown": 2.2, "attack_windup": 0.6,
		"lunge_speed": 0.0, "bouncy": false, "body_radius": 6.0, "shadow_width": 16.0, "bar_height": 34.0,
		"attack_hit_frame": 5, "fps": {"walk": 7.0, "attack": 10.0, "death": 9.0},
		"drops": [["living_bark", 0.85, 1, 2], ["root_fiber", 0.7, 1, 2], ["heartwood", 0.15, 1, 1]]},
]
## Poise, armor and stagger per monster (docs/combat.md): set when the .tres is made, and once on
## monsters made before poise existed (while max_poise is still MonsterData's default, 30).
const MONSTER_COMBAT := {
	"slime": {"max_poise": 12.0, "poise_regen": 6.0, "vulnerable_time": 2.0, "stagger_resistance": 0.0,
		"interrupt_resistance": 1.0},
	"wolf": {"max_poise": 20.0, "poise_regen": 8.0, "vulnerable_time": 2.0, "stagger_resistance": 0.0,
		"interrupt_resistance": 1.3, "status_resistances": {&"bleeding": 0.0}},
	"rootling": {"max_poise": 40.0, "poise_resistance": 0.2, "poise_regen": 5.0, "armor": 4.0, "vulnerable_time": 3.0,
		"stagger_resistance": 1.2, "interrupt_resistance": 1.6, "status_resistances": {&"bleeding": 0.5}},
}
## The Book of Monsters' pages (MonsterData): set when the .tres is made, and once on monsters made before.
const MONSTER_BOOK := {
	"slime": {"book_order": 1, "kind": "OOZE", "habitat": "DAMP FOREST FLOOR",
		"lore": "Old rain that forgot to dry. Slimes gather where rot runs deep, and swallow what the forest drops: leaves, beetles, now and then a boot.",
		"advice": "Fire boils it away and a blade splits it. A club only makes it wobble."},
	"wolf": {"book_order": 2, "kind": "BEAST", "habitat": "DEEP WOODS, IN PACKS",
		"lore": "The Whisperwood packs once kept clear of men. Since the camp was left, they have grown thin, bold and patient. If you see one, two more have already seen you.",
		"advice": "It bites where it aimed: step aside, then strike. Points and fire hurt it most. Don't let the pack get round you."},
	"rootling": {"book_order": 3, "kind": "BLIGHTWOOD", "habitat": "OLD GROVES",
		"lore": "A stump that got up and walked. Woodcutters say each rootling carries the grudge of one felled tree. They count them, and sleep badly.",
		"advice": "Slow, but it hits hard. Its bark turns points and clubs, so bring an axe, a sword or a torch."},
}
## Hit areas over the drawn bodies (MonsterData.hurt_side / hurt_front), relative to the feet: set when the
## .tres is made, and once on monsters made before they existed.
const MONSTER_HURT := {
	"slime": {"hurt_side": Rect2(-9, -15, 18, 15), "hurt_front": Rect2(-9, -15, 18, 15),
		"ground_side": Vector2(10, 5), "ground_front": Vector2(10, 5)},
	"wolf": {"hurt_side": Rect2(-21, -25, 43, 24), "hurt_front": Rect2(-8, -26, 16, 26),
		"ground_side": Vector2(20, 7), "ground_front": Vector2(8, 10)},
	"rootling": {"hurt_side": Rect2(-9, -23, 17, 23), "hurt_front": Rect2(-10, -22, 20, 22),
		"ground_side": Vector2(9, 5), "ground_front": Vector2(9, 5)},
}
## Combat framework data (docs/combat.md), each file made once (designer edits kept):
## data/combat/crowd_control.tres (diminishing returns), data/status/<id>.tres (status effects),
## data/attacks/<id>.tres (attacks), data/weapon_classes/<id>.tres (combo chains, finishers, block).
const COMBAT_DIR := "res://data/combat/"
const STATUS_DIR := "res://data/status/"
const ATTACK_DIR := "res://data/attacks/"
const WEAPON_CLASS_DIR := "res://data/weapon_classes/"
const STATUS_EFFECTS := [
	{"id": "armor_break", "display_name": "Armor Break", "kind": StatusEffectData.Kind.MODIFIER, "stat": &"armor_reduction",
		"strength": 3.0, "duration": 6.0, "max_stacks": 3, "refresh": StatusEffectData.Refresh.ADD_STACK,
		"expire": StatusEffectData.Expire.REMOVE_STACK},
	{"id": "bleeding", "display_name": "Bleeding", "kind": StatusEffectData.Kind.DOT, "strength": 1.0, "tick_interval": 1.0,
		"damage_type": &"slash", "duration": 5.0, "max_stacks": 3, "refresh": StatusEffectData.Refresh.ADD_STACK,
		"buildup_threshold": 100.0, "buildup_decay": 15.0, "requires_damage_type": &"slash", "reapply_cooldown": 2.0},
	{"id": "vulnerable", "display_name": "Vulnerable", "kind": StatusEffectData.Kind.MODIFIER, "stat": &"damage_taken",
		"strength": 0.25, "duration": 3.0},
	{"id": "guarded", "display_name": "Guarded", "kind": StatusEffectData.Kind.MODIFIER, "stat": &"damage_taken",
		"strength": -0.3, "duration": 2.0},
	{"id": "slowed", "display_name": "Slowed", "kind": StatusEffectData.Kind.MODIFIER, "stat": &"speed",
		"strength": -0.35, "duration": 3.0, "refresh": StatusEffectData.Refresh.REFRESH},
	{"id": "stun", "display_name": "Stunned", "kind": StatusEffectData.Kind.CROWD, "cc_category": &"stun", "duration": 1.2,
		"refresh": StatusEffectData.Refresh.IGNORE},
]
## Weapon trail colours (AttackData.trail_color): pale steel for the sword, warm brass for the shield.
const SWORD_TRAIL := Color(0.9, 0.95, 1.0)
const SHIELD_TRAIL := Color(1.0, 0.84, 0.5)
## How fast the attack clips play (1 = the clips' own timing); hit, lunge and cancel frames scale with it.
const ATTACK_SPEED := 2.43
## Sword & Shield: left click (&"light") = the sword, right click (&"heavy") = the shield. Hit frames count
## from 0 in the clip (see FRAME_TIMING for how long each frame is held).
const ATTACKS := [
	{"id": "shield_bash", "display_name": "Shield Bash",
		"description": "A quick punch with the shield. Knocks the foe back and wears down its poise.", "input": &"heavy", "source": AttackData.Source.SECONDARY,
		"animation": &"shield_bash", "speed_scale": ATTACK_SPEED, "damage_scale": 1.0, "poise_damage": 14.0, "stagger_power": 1.5, "knockback": 150.0,
		"hit_frames": [5], "shape": AttackData.Shape.ARC, "reach": 22.0, "arc_degrees": 60.0,
		"move_distance": 6.0, "move_frames": Vector2i(4, 5), "stamina_cost": 7.0, "buffer_from_frame": 3,
		"cancel_from_frame": 9, "hitstop": 0.06, "camera_shake": 1.0, "effect": &"shield_impact", "sound": &"trunk_knock",
		"events": {4: [&"lunge"], 5: [&"impact"]}, "trail_frames": Vector2i(4, 6), "trail_color": SHIELD_TRAIL},
	{"id": "shield_swipe", "display_name": "Shield Swipe",
		"description": "The shield swept across in a wide arc. Hits all in front and cracks their armor.", "input": &"heavy", "source": AttackData.Source.SECONDARY,
		"animation": &"shield_swipe", "speed_scale": ATTACK_SPEED, "damage_scale": 0.9, "poise_damage": 10.0, "stagger_power": 1.2, "knockback": 110.0,
		"hit_frames": [5], "shape": AttackData.Shape.ARC, "reach": 24.0, "arc_degrees": 85.0,
		"move_distance": 4.0, "move_frames": Vector2i(4, 5), "stamina_cost": 7.0, "buffer_from_frame": 3,
		"cancel_from_frame": 9, "hitstop": 0.05, "camera_shake": 0.8, "effect": &"shield_impact", "sound": &"trunk_knock",
		"status": [["armor_break", 1.0]], "events": {5: [&"impact"]}, "trail_frames": Vector2i(4, 7), "trail_color": SHIELD_TRAIL},
	{"id": "sword_heavy_1", "display_name": "Heavy Cut",
		"description": "A slow, heavy diagonal cut. Bites through armor and starts a bleed.", "input": &"light", "source": AttackData.Source.PRIMARY,
		"animation": &"sword_heavy_1", "speed_scale": ATTACK_SPEED, "damage_scale": 1.4, "poise_damage": 16.0, "armor_penetration": 0.3,
		"stagger_power": 1.8, "knockback": 140.0, "hit_frames": [6], "shape": AttackData.Shape.ARC, "reach": 28.0,
		"arc_degrees": 70.0, "move_distance": 8.0, "move_frames": Vector2i(5, 6), "stamina_cost": 14.0,
		"buffer_from_frame": 4, "cancel_from_frame": 10, "hitstop": 0.09, "camera_shake": 2.0, "effect": &"sword_arc",
		"sound": &"skill_slash", "status": [["bleeding", 40.0]], "events": {4: [&"windup_peak"], 6: [&"impact"]},
		"trail_frames": Vector2i(5, 8), "trail_color": SWORD_TRAIL},
	{"id": "sword_heavy_2", "display_name": "Heavy Sweep",
		"description": "A wide sweep that hits everything in front of you twice.", "input": &"light", "source": AttackData.Source.PRIMARY,
		"animation": &"sword_heavy_2", "speed_scale": ATTACK_SPEED, "delivery": AttackData.Delivery.MULTI_HIT, "damage_scale": 0.7, "poise_damage": 7.0,
		"stagger_power": 1.4, "knockback": 90.0, "hit_frames": [6, 7], "shape": AttackData.Shape.ARC, "reach": 30.0,
		"arc_degrees": 115.0, "move_distance": 6.0, "move_frames": Vector2i(5, 6), "stamina_cost": 14.0,
		"buffer_from_frame": 4, "cancel_from_frame": 10, "hitstop": 0.06, "camera_shake": 1.5, "effect": &"sword_sweep",
		"sound": &"skill_slash", "status": [["bleeding", 25.0]], "events": {6: [&"impact"], 7: [&"impact"]},
		"trail_frames": Vector2i(5, 9), "trail_color": SWORD_TRAIL},
	# Finisher of the shield chain (right click x3, "HHH"), a special: he calls "SHIELD SLAM!", raises the
	# shield overhead and slams it into the ground; a circular shockwave staggers everything around him.
	# Built for interrupting and breaking poise, not for damage (1.2x the shield's power, below the
	# sword's hits). A 1 s stun, cut by the crowd-control diminishing returns (stun 100 / 60 / 30% then
	# immune) and by stun resistance; bosses only take the poise damage. Half again as much poise damage
	# on a foe caught winding up or attacking.
	{"id": "shield_slam", "display_name": "Shield Slam",
		"description": "Raise the shield high and drive it into the ground. The shockwave hits all around you and stuns.", "input": &"heavy", "source": AttackData.Source.SECONDARY,
		"animation": &"shield_slam", "speed_scale": 1.875, "finisher_sequence": "HHH", "callout": "Shield Slam!",
		"damage_scale": 1.2, "damage_split": {&"blunt": 1.0}, "poise_damage": 34.0, "interrupt_poise_bonus": 0.5,
		"stagger_power": 2.6, "knockback": 130.0, "crowd_control": &"stun", "cc_duration": 1.0,
		"hit_frames": [5], "shape": AttackData.Shape.CIRCLE, "reach": 40.0, "max_targets": 0,
		"move_distance": 5.0, "move_frames": Vector2i(4, 5), "stamina_cost": 14.0, "buffer_from_frame": 8,
		"cancel_from_frame": 10, "hitstop": 0.13, "camera_shake": 3.0, "effect": &"",
		"sound": &"shield_slam", "events": {2: [&"shield_glint"], 3: [&"windup_peak"], 4: [&"whoosh"],
			5: [&"impact", &"shockwave", &"dust"]}, "trail_frames": Vector2i(4, 5), "trail_color": SHIELD_TRAIL},
]
## Weapon classes: chains per input by combo position (the last position is the finisher slot),
## the finisher sequences reserved for later, and the block. Bow and Dagger: later.
const WEAPON_CLASSES := [
	{"id": "sword_shield", "display_name": "Sword & Shield",
		"chains": {&"light": ["sword_heavy_1", "sword_heavy_2", "sword_heavy_1"], &"heavy": ["shield_bash", "shield_swipe", "shield_bash"]},
		"reserved": ["LLL", "LLH", "LHL", "LHH", "HLL", "HLH", "HHL", "HHH"], "items": ["knight_sword"],
		"finishers": {"HHH": "shield_slam", "HHL": "crushing_slash"}},
]
## Potions beside the orbs (data/potions/<id>.tres, made once; designer edits kept): restore `amount`
## over `seconds`, `max_charges` drinks, refilled by resting at the bonfire. Flask art:
## tools/make_skill_art.py (assets/art/ui/potions/).
const POTION_DIR := "res://data/potions/"
const POTIONS := [
	{"id": "potion_health", "name": "Health Potion", "action": "potion_health", "stat": "health", "amount": 40.0,
		"seconds": 1.2, "max_charges": 5, "cooldown": 1.5, "color": Color(1.0, 0.38, 0.32)},
	{"id": "potion_stamina", "name": "Stamina Potion", "action": "potion_stamina", "stat": "stamina", "amount": 60.0,
		"seconds": 0.8, "max_charges": 5, "cooldown": 1.5, "color": Color(0.55, 1.0, 0.45)},
]
## Ambient critters (data/critters/<id>.tres, made once; designer edits kept). Art: assets/art/critters/
## (tools/import_critters.py: PixelLab captures for squirrel, crow and rabbit; the earthworm,
## butterfly and firefly drawn there). Behaviour per kind: game/critters/critter.gd.
const CRITTER_DIR := "res://data/critters/"
const CRITTER_ART := "res://assets/art/critters/"
const CRITTERS := [
	{"id": "squirrel", "name": "Squirrel", "kind": "squirrel", "habitat": "tree", "active": ["day", "dusk"],
		"max_near": 3, "group_size": 1, "move_speed": 45.0, "flee_speed": 115.0, "wander_radius": 26.0,
		"idle_time": Vector2(2.0, 5.0), "flee_radius": 48.0, "fps": {"idle": 8.0, "move": 14.0},
		"flee_sound": "squirrel_chitter"},
	{"id": "crow", "name": "Crow", "kind": "crow", "habitat": "open", "active": ["day", "dusk"],
		"max_near": 5, "group_size": 3, "move_speed": 18.0, "flee_speed": 85.0, "wander_radius": 30.0,
		"idle_time": Vector2(1.5, 4.0), "flee_radius": 56.0, "fps": {"idle": 9.0, "move": 12.0, "flee": 14.0},
		"idle_sound": "crow_caw", "flee_sound": "wings_flap"},
	{"id": "rabbit", "name": "Rabbit", "kind": "rabbit", "habitat": "plant", "active": ["day", "dusk"],
		"max_near": 3, "group_size": 1, "move_speed": 28.0, "flee_speed": 120.0, "wander_radius": 40.0,
		"idle_time": Vector2(1.5, 4.5), "flee_radius": 64.0, "fps": {"idle": 7.0, "move": 14.0}},
	{"id": "earthworm", "name": "Earthworm", "kind": "worm", "habitat": "wet", "active": ["day", "dusk", "night"],
		"max_near": 4, "group_size": 1, "move_speed": 3.0, "flee_speed": 0.0, "wander_radius": 8.0,
		"idle_time": Vector2(1.0, 3.0), "flee_radius": 18.0, "fps": {"idle": 5.0, "move": 6.0}},
	{"id": "butterfly", "name": "Butterfly", "kind": "butterfly", "habitat": "plant", "active": ["day"],
		"max_near": 6, "group_size": 2, "move_speed": 16.0, "flee_speed": 45.0, "wander_radius": 36.0,
		"idle_time": Vector2(1.0, 2.5), "flee_radius": 24.0, "fps": {"idle": 12.0, "move": 14.0},
		"tints": [Color("e8d6a0"), Color("d8a49a"), Color("c8c6d6"), Color("e0b96a")]},
	{"id": "firefly", "name": "Firefly", "kind": "firefly", "habitat": "plant", "active": ["dusk", "night"],
		"max_near": 14, "group_size": 3, "move_speed": 6.0, "flee_speed": 30.0, "wander_radius": 30.0,
		"idle_time": Vector2(1.0, 3.0), "flee_radius": 26.0, "fps": {"idle": 1.0, "move": 1.0}, "glow": true},
	{"id": "frog", "name": "Frog", "kind": "frog", "habitat": "pond", "active": ["day", "dusk", "night"],
		"max_near": 4, "group_size": 1, "move_speed": 24.0, "flee_speed": 70.0, "wander_radius": 20.0,
		"idle_time": Vector2(2.5, 6.0), "flee_radius": 40.0, "fps": {"idle": 8.0, "move": 14.0},
		"idle_sound": "frog_croak"},
	{"id": "dragonfly", "name": "Dragonfly", "kind": "dragonfly", "habitat": "water", "active": ["day", "dusk"],
		"max_near": 4, "group_size": 1, "move_speed": 55.0, "flee_speed": 70.0, "wander_radius": 34.0,
		"idle_time": Vector2(1.5, 3.5), "flee_radius": 22.0, "fps": {"idle": 20.0, "move": 24.0},
		"tints": [Color("ffffff"), Color("c8d8d0"), Color("d8c8b0")]},
	{"id": "fish", "name": "Fish", "kind": "fish", "habitat": "water", "active": ["day", "dusk", "night"],
		"max_near": 7, "group_size": 2, "move_speed": 9.0, "flee_speed": 45.0, "wander_radius": 40.0,
		"idle_time": Vector2(1.5, 4.5), "flee_radius": 34.0, "fps": {"idle": 6.0, "move": 8.0},
		# seen through the water: dark carp shadows mostly, now and then a muddy-gold one
		"tints": [Color(0.46, 0.55, 0.52, 0.8), Color(0.46, 0.55, 0.52, 0.8), Color(0.55, 0.56, 0.47, 0.8),
			Color(0.92, 0.7, 0.42, 0.85)]},
]
## How many roam the map (in packs of pack size), away from the camp.
const MONSTER_COUNTS := {"slime": 36, "wolf": 18, "rootling": 24}
const MONSTER_PACKS := {"slime": 2, "wolf": 3, "rootling": 1}
## Crops (data/crops/<id>.tres, made once): stage pictures <id>_0.. in FARM_ART, watered days per
## stage, harvest item and count.
const CROPS := [["carrot", "Carrot", 5, [0, 1, 2, 3, 4], "carrot", 1]]
## The knight starts in his armour (no headgear yet) with sword and shield.
const START_EQUIPPED := ["knight_helm", "knight_breastplate", "knight_greaves", "knight_sword", "knight_shield"]
## [id, count, slot]: slots 0-9 are the hotbar (keys 1-0), 10+ the bag.
const START_ITEMS := [["axe", 1, 0], ["pickaxe", 1, 1], ["hoe", 1, 2], ["shovel", 1, 3], ["wooden_bucket", 1, 4],
	["carrot_seeds", 10, 5], ["torch", 3, 6], ["sickle", 1, 7], ["wooden_club", 1, 10], ["wooden_buckler", 1, 11],
	["sticks", 12, 13], ["stones", 8, 14], ["logs", 3, 15], ["mushrooms", 5, 16],
	# For testing the workbench (for now): every monster material, a full stack each, in the bag.
	["slime_gel", 9999, 17], ["slime_core", 9999, 18], ["wolf_pelt", 9999, 19], ["wolf_fang", 9999, 20],
	["living_bark", 9999, 21], ["root_fiber", 9999, 22], ["heartwood", 9999, 23],
	# Fishing: the willow rod in the hotbar (slot 9), the ironwood rod (deep water) and worms in the bag.
	["willow_rod", 1, 8], ["ironwood_rod", 1, 12], ["earthworm", 10, 24]]
## Items added to a start kit made before them (only when it lacks them and the slot is free).
const KIT_ADDITIONS := [["sickle", 1, 7], ["willow_rod", 1, 8], ["ironwood_rod", 1, 12], ["earthworm", 10, 24]]
const ITEM_DIR := "res://data/items/"
## Weather kinds (data/weather/<id>.tres; made once, designer edits are kept). Kept light so the
## world stays readable: dim at most 0.3, fog only in patches (and never right around the player).
## [id, name, rain, clouds, fog, dim, lightning, waters crops, min/max segments,
##  weights autumn/winter/spring/summer, can follow (empty = anything)]
const WEATHER_DIR := "res://data/weather/"
const WEATHER := [
	[&"clear", "Clear", 0.0, 0.0, 0.0, 0.0, false, false, 6, 14, [3.0, 2.0, 2.5, 5.0], []],
	[&"overcast", "Overcast", 0.0, 0.7, 0.0, 0.15, false, false, 4, 10, [3.0, 3.0, 3.0, 2.0], []],
	[&"light_rain", "Light Rain", 0.35, 0.5, 0.0, 0.18, false, true, 4, 10, [3.0, 1.5, 3.5, 1.5],
		[&"overcast", &"fog", &"heavy_rain", &"thunderstorm"]],
	[&"heavy_rain", "Heavy Rain", 1.0, 0.7, 0.0, 0.25, false, true, 3, 8, [2.0, 1.0, 2.0, 1.0],
		[&"overcast", &"light_rain", &"thunderstorm"]],
	[&"thunderstorm", "Thunderstorm", 1.0, 0.75, 0.0, 0.3, true, true, 3, 6, [1.0, 0.3, 1.0, 2.0],
		[&"overcast", &"heavy_rain"]],
	[&"fog", "Fog", 0.0, 0.1, 1.0, 0.08, false, false, 4, 10, [2.0, 2.5, 1.5, 0.5],
		[&"clear", &"overcast", &"light_rain"]],
]
const CROP_DIR := "res://data/crops/"
const ITEM_ART := "res://assets/art/items/"
## Paperdoll layers over the body, in draw order (feet first, head last).
const LAYER_SLOTS := ["Legs", "Chest", "Head"]

## Sound effects (tools/make_sfx.py writes the WAVs): each set becomes an AudioStreamRandomizer .tres.
const SFX_DIR := "res://assets/audio/sfx/"
const SFX_SETS := {"grass_rustle": 5, "leaves_rustle": 4, "twig_snap": 4, "tree_bump": 3, "trunk_knock": 3,
	"axe_chop": 4, "tree_fall": 2, "tree_crash": 2, "wood_break": 3, "pick_hit": 4, "rock_break": 3, "tool_clink": 3,
	"pluck": 3, "dash_whoosh": 3, "skill_slash": 3, "skill_thrust": 3, "potion_drink": 3,
	"crow_caw": 3, "squirrel_chitter": 2, "wings_flap": 2, "frog_croak": 3, "water_plop": 2, "shield_slam": 3, "crushing_slash": 3, "shield_block": 3, "shield_break": 2, "shield_ready": 1, "puddle_step": 4,
	"fishing_cast": 2, "bobber_plop": 3, "fish_nibble": 3, "fish_bite": 2, "reel_click": 3, "line_strain": 2,
	"line_warning": 2, "fish_splash": 3, "line_snap": 2, "fish_catch": 2, "fish_approach": 2,
	"reel_good": 3, "reel_perfect": 2, "reel_miss": 3, "pant": 3}
## Per-set loudness, dB (grass is everywhere, so it is the quietest).
const SOUND_DB := {"grass_rustle": -5.0, "leaves_rustle": -3.0, "twig_snap": -1.0, "tree_bump": 0.0, "trunk_knock": -1.0}
## Music (OpenArt soundtracks, see assets/audio/music/SOURCE.md): day/dusk theme and night theme.
const MUSIC_DAY := "res://assets/audio/music/forest_day.ogg"
const MUSIC_NIGHT := "res://assets/audio/music/forest_night.ogg"

var rng := RandomNumberGenerator.new()


## Runs after autoloads (GameClock) are registered, so scripts that use them compile.
func _initialize() -> void:
	rng.seed = 2026
	_build_audio()
	_build_items()
	_build_weather_types()
	_build_paperdoll_layers()
	_build_sets()
	_build_monsters()
	_build_critters()
	_build_combat()
	_build_potions()
	_build_skeleton()
	var frames := _build_frames()
	_save(frames, "res://game/player/peasant_frames.tres")
	_save_scene(_build_player(frames), "res://game/player/player.tscn")
	var tileset := _build_tileset()
	_save(tileset, "res://game/world/forest_tileset.tres")
	var props := _build_prop_scenes()
	_save_scene(_build_test_map(tileset, props), "res://game/world/test_map.tscn")
	_save_scene(_build_main(), "res://game/main/main.tscn")
	quit()


# ---------------------------------------------------------------- audio

## Buses (Master <- Music, SFX) saved as the project's default bus layout, and one randomizer per
## sound-effect set (random variation, slight pitch and volume spread so repeats don't sound copied).
func _build_audio() -> void:
	AudioServer.bus_count = 3
	for i in [1, 2]:
		AudioServer.set_bus_name(i, ["", "Music", "SFX"][i])
		AudioServer.set_bus_send(i, &"Master")
	AudioServer.set_bus_volume_db(1, -2.0)
	_save(AudioServer.generate_bus_layout(), "res://default_bus_layout.tres")
	for set_name: String in SFX_SETS:
		var r := AudioStreamRandomizer.new()
		r.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
		r.random_pitch = 1.12
		r.random_volume_offset_db = 2.0
		for i in int(SFX_SETS[set_name]):
			r.add_stream(-1, load(SFX_DIR + "%s_%d.wav" % [set_name, i + 1]))
		_save(r, SFX_DIR + set_name + ".tres")


# ---------------------------------------------------------------- items

## Item resources (only made when missing, so a designer's edits in data/items/ are kept) and the
## start kit.
## Weather kinds: one WeatherType .tres each (only made when missing, so a designer's edits are kept).
func _build_weather_types() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(WEATHER_DIR))
	for row: Array in WEATHER:
		var path := WEATHER_DIR + String(row[0]) + ".tres"
		if ResourceLoader.exists(path):
			continue
		var w: Resource = (load("res://game/weather/weather_type.gd") as GDScript).new()
		w.set("id", row[0])
		w.set("display_name", row[1])
		w.set("icon", load("res://assets/art/weather/icon_%s.png" % row[0]))
		w.set("rain", row[2])
		w.set("clouds", row[3])
		w.set("fog", row[4])
		w.set("dim", row[5])
		w.set("lightning", row[6])
		w.set("waters_crops", row[7])
		w.set("min_segments", row[8])
		w.set("max_segments", row[9])
		w.set("season_weights", PackedFloat32Array(row[10]))
		var follows: Array[StringName] = []
		follows.assign(row[11])
		w.set("follows", follows)
		_save(w, path)


## The world's weather (game/weather/weather.gd): just before Entities, so its rain splashes lie on
## the ground under everything standing; its rain, clouds and fog draw on top (z_index).
func _build_weather(root: Node2D) -> void:
	var weather := Node2D.new()
	weather.name = "Weather"
	weather.set_script(load("res://game/weather/weather.gd"))
	var types: Array = []
	for row: Array in WEATHER:
		types.append(load(WEATHER_DIR + String(row[0]) + ".tres"))
	(weather.get("types") as Array).assign(types) # fills the typed Array[WeatherType] in place
	_add(root, weather, root)
	root.move_child(weather, root.get_node("Entities").get_index())


## Rain puddles (game/weather/puddles.gd): on the ground just under the Weather node, so the rain's
## splashes land on top of them and everything standing draws over them.
func _build_puddles(root: Node2D) -> void:
	var puddles := Node2D.new()
	puddles.name = "Puddles"
	puddles.set_script(load("res://game/weather/puddles.gd"))
	_add(root, puddles, root)
	root.move_child(puddles, root.get_node("Weather").get_index())


## The footprint trail (game/weather/footprints.gd): right after Puddles (on the mud), before Weather.
func _build_footprints(root: Node2D) -> void:
	var prints := Node2D.new()
	prints.name = "Footprints"
	prints.set_script(load("res://game/weather/footprints.gd"))
	_add(root, prints, root)
	root.move_child(prints, root.get_node("Weather").get_index())


## Tall grass meadows (game/world/tall_grass.gd): placed at run time, into chunks under Entities.
func _build_tall_grass(root: Node2D) -> void:
	var grass := Node2D.new()
	grass.name = "TallGrass"
	grass.set_script(load("res://game/world/tall_grass.gd"))
	_add(root, grass, root)


func _build_items() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ITEM_DIR))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://data/player/"))
	for row: Array in ITEMS:
		var path: String = ITEM_DIR + String(row[0]) + ".tres"
		if ResourceLoader.exists(path):
			continue
		var item := ItemData.new()
		item.id = StringName(row[0])
		item.display_name = row[1]
		item.kind = ItemData.Kind[row[2]]
		item.slot = ItemData.Slot[row[3]]
		item.max_stack = row[4]
		for stat: String in row[5]:
			item.set(stat, row[5][stat])
		item.tool = StringName(row[6])
		item.base_damage = row[7]
		item.description = row[8]
		item.icon = load(ITEM_ART + String(row[0]) + ".png")
		if ITEM_USE.has(row[0]):
			item.use_animation = StringName(ITEM_USE[row[0]])
		item.element = StringName(ITEM_ELEMENT.get(row[0], "blunt"))
		if ITEM_GRIPS.has(row[0]):
			item.grip = ITEM_GRIPS[row[0]]
		if String(row[0]) in ITEM_HELD:
			item.held_texture = load(ITEM_ART + String(row[0]) + "_held.png")
		var extra: Dictionary = ITEM_EXTRA.get(row[0], {})
		for key: String in extra:
			var value: Variant = extra[key]
			if key == "icon_empty" or key == "stowed_texture":
				value = load(ITEM_ART + String(value) + ".png")
			elif key == "crop":
				value = StringName(value)
			item.set(key, value)
		_save(item, path)
	# Combat values for items made before combat existed (only where still at the old default).
	for id: String in ITEM_COMBAT_UPGRADE:
		var item_path := ITEM_DIR + id + ".tres"
		var existing := load(item_path) as ItemData
		if existing == null:
			continue
		var changed := false
		var fields: Dictionary = ITEM_COMBAT_UPGRADE[id]
		for field: String in fields:
			var pair: Array = fields[field]
			if existing.get(field) == pair[0]:
				existing.set(field, pair[1])
				changed = true
		if changed:
			_save(existing, item_path)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CROP_DIR))
	for row: Array in CROPS:
		var crop_path: String = CROP_DIR + String(row[0]) + ".tres"
		if ResourceLoader.exists(crop_path):
			continue
		var crop := CropData.new()
		crop.id = StringName(row[0])
		crop.display_name = row[1]
		for i in int(row[2]):
			crop.stages.append(load(FARM_ART + "%s_%d.png" % [row[0], i]))
		crop.stage_days.assign(row[3])
		crop.harvest_item = load(ITEM_DIR + String(row[4]) + ".tres")
		crop.harvest_count = row[5]
		_save(crop, crop_path)
	# Fishing: rules, fish, behaviours, rods, lines, hooks, bait, water areas, and the fish / rod items.
	(load("res://tools/fishing_data_builder.gd") as GDScript).call(&"build")
	# Hand recipes, treasure, nuts, the fireflies over water.
	(load("res://tools/survival_data_builder.gd") as GDScript).call(&"build")
	var kit_path := "res://data/player/start_kit.tres"
	if not ResourceLoader.exists(kit_path):
		var kit := StartKit.new()
		for id: String in START_EQUIPPED:
			kit.equipped.append(load(ITEM_DIR + id + ".tres"))
		for pair: Array in START_ITEMS:
			kit.items.append(load(ITEM_DIR + String(pair[0]) + ".tres"))
			kit.counts.append(int(pair[1]))
			kit.slots.append(int(pair[2]) if pair.size() > 2 else -1)
		_save(kit, kit_path)
	else:
		var kit := load(kit_path) as StartKit
		var added := false
		for pair: Array in KIT_ADDITIONS:
			var item := load(ITEM_DIR + String(pair[0]) + ".tres") as ItemData
			if item == null or kit.items.has(item) or kit.slots.has(int(pair[2])):
				continue
			kit.items.append(item)
			kit.counts.append(int(pair[1]))
			kit.slots.append(int(pair[2]))
			added = true
		if added:
			_save(kit, kit_path)


## Per-frame skeleton (data/player/peasant_skeleton.json from tools/make_skeleton.py) as a resource.
func _build_skeleton() -> void:
	var json: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/player/peasant_skeleton.json"))
	var skel := SkeletonFrames.new()
	skel.names = PackedStringArray(json["names"])
	for b: Array in json["bones"]:
		skel.bones.append(Vector2i(int(b[0]), int(b[1])))
	for facing: String in json["z"]:
		skel.depth[facing] = PackedInt32Array(json["z"][facing])
	for anim: String in json["anims"]:
		for facing: String in json["anims"][anim]:
			var seq: Array = []
			for frame: Array in json["anims"][anim][facing]:
				var pts := PackedVector2Array()
				for p: Array in frame:
					pts.append(Vector2(p[0], p[1]))
				seq.append(pts)
			skel.frames["%s_%s" % [anim, facing]] = seq
	var held: Dictionary = json.get("held", {})
	for anim: String in held:
		for facing: String in held[anim]:
			var poses := PackedVector3Array()
			for h: Array in held[anim][facing]:
				poses.append(Vector3(h[0], h[1], h[2]))
			skel.held["%s_%s" % [anim, facing]] = poses
	_save(skel, "res://data/player/peasant_skeleton.tres")


# ---------------------------------------------------------------- player

func _build_frames(part: String = "body", dir: String = PAPERDOLL) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for a: Array in ANIMS:
		var sheet := dir + "%s_%s.png" % [part, a[0]]
		if not ResourceLoader.exists(sheet):
			continue # not drawn for this part (the monster sets have no fidget)
		var tex := load(sheet) as Texture2D
		var columns := tex.get_width() / FRAME.x
		for row in SHEET_ROWS.size():
			var anim_name := StringName("%s_%s" % [a[0], SHEET_ROWS[row]])
			frames.add_animation(anim_name)
			frames.set_animation_speed(anim_name, float(a[1]))
			frames.set_animation_loop(anim_name, bool(a[2]))
			for col in columns:
				var at := AtlasTexture.new()
				at.atlas = tex
				at.region = Rect2(col * FRAME.x, row * FRAME.y, FRAME.x, FRAME.y)
				var timing: Array = FRAME_TIMING.get(a[0], [])
				frames.add_frame(anim_name, at, float(timing[col]) if col < timing.size() else 1.0)
	return frames


## Worn-gear layers: one SpriteFrames per paperdoll part, given to the starter item that wears it
## (only when the item has no layer yet, so a designer's choice is kept).
func _build_paperdoll_layers() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://data/player/paperdoll/"))
	_save(_build_frames("helmless"), "res://data/player/paperdoll/helmless_frames.tres")
	for part: String in PAPERDOLL_ITEMS:
		var path := "res://data/player/paperdoll/%s_frames.tres" % part
		_save(_build_frames(part), path)
		var item_path := ITEM_DIR + String(PAPERDOLL_ITEMS[part]) + ".tres"
		var item := load(item_path) as ItemData
		if item and item.layer_frames == null:
			item.layer_frames = load(path)
			_save(item, item_path)


## Monster armour sets: the pieces (data/items/), their recipes (data/recipes/) and the set
## (data/sets/), each made once. A piece wears its PixelLab layer (paperdoll/gear/) once it is captured.
func _build_sets() -> void:
	for dir: String in [SET_DIR, RECIPE_DIR, "res://data/player/paperdoll/gear/"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	for row: Array in ARMOR_SETS:
		var set_id := String(row[0])
		var pieces: Array[ItemData] = []
		for piece: Array in row[4]:
			var id := String(piece[0])
			# The piece's worn look (rebuilt every time; only once its captures exist).
			var layer_path := "res://data/player/paperdoll/gear/%s_frames.tres" % id
			if ResourceLoader.exists(GEAR_ART + "%s_walk.png" % id):
				_save(_build_frames(id, GEAR_ART), layer_path)
			var path := ITEM_DIR + id + ".tres"
			if not ResourceLoader.exists(path):
				var item := ItemData.new()
				item.id = StringName(id)
				item.display_name = piece[1]
				item.kind = ItemData.Kind.ARMOR
				item.slot = ItemData.Slot[piece[2]]
				item.max_stack = 1
				for stat: String in piece[3]:
					item.set(stat, piece[3][stat])
				item.description = piece[4]
				item.armor_set = StringName(set_id)
				item.icon = load(ITEM_ART + id + ".png")
				if ResourceLoader.exists(layer_path):
					item.layer_frames = load(layer_path)
				_save(item, path)
			else:
				var existing := load(path) as ItemData
				if existing.layer_frames == null and ResourceLoader.exists(layer_path):
					existing.layer_frames = load(layer_path)
					_save(existing, path)
			pieces.append(load(path))
			var recipe_path := RECIPE_DIR + id + ".tres"
			if not ResourceLoader.exists(recipe_path):
				var recipe := Recipe.new()
				recipe.id = StringName(id)
				recipe.result = load(path)
				recipe.category = row[1]
				recipe.enabled = ARMOR_RECIPES_ENABLED
				var needs: Dictionary = piece[5]
				var amounts := PackedInt32Array()
				for ingredient: String in needs:
					recipe.ingredients.append(load(ITEM_DIR + ingredient + ".tres"))
					amounts.append(int(needs[ingredient]))
				recipe.amounts = amounts
				_save(recipe, recipe_path)
		var set_path := SET_DIR + set_id + ".tres"
		if not ResourceLoader.exists(set_path):
			var armor_set := ArmorSet.new()
			armor_set.id = StringName(set_id)
			armor_set.display_name = row[1]
			armor_set.pieces = pieces
			armor_set.bonuses = row[2]
			armor_set.bonus_text = row[3]
			_save(armor_set, set_path)


func _armor_sets() -> Array[ArmorSet]:
	var out: Array[ArmorSet] = []
	for row: Array in ARMOR_SETS:
		out.append(load(SET_DIR + String(row[0]) + ".tres"))
	return out


func _recipes() -> Array[Recipe]:
	var out: Array[Recipe] = []
	for row: Array in ARMOR_SETS:
		for piece: Array in row[4]:
			out.append(load(RECIPE_DIR + String(piece[0]) + ".tres"))
	return out


## Monsters: SpriteFrames from the cut PixelLab strips (assets/art/monsters/<id>/), saved next to
## them and always rebuilt; the MonsterData .tres is made once (designer edits kept).
func _build_monsters() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MONSTER_DIR))
	for m: Dictionary in MONSTERS:
		var id: String = m["id"]
		var art := MONSTER_ART + id + "/"
		var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(art + "frames.json"))
		var cell := int(info["cell"])
		var counts: Dictionary = info["anims"]
		var frames := SpriteFrames.new()
		frames.remove_animation(&"default")
		var fps: Dictionary = m["fps"]
		# One-view monsters (the slime, drawn from the south only) get plain "walk", "attack", "death".
		var one_view := not counts.has("walk_east")
		for key: String in counts:
			var base := key.get_slice("_", 0)
			var anim := StringName(base if one_view else key)
			frames.add_animation(anim)
			frames.set_animation_speed(anim, float(fps.get(base, 10.0)))
			frames.set_animation_loop(anim, base == "walk")
			var tex := load(art + key + ".png") as Texture2D
			for i in int(counts[key]):
				var at := AtlasTexture.new()
				at.atlas = tex
				at.region = Rect2(i * cell, 0, cell, cell)
				frames.add_frame(anim, at)
		var frames_path := art + id + "_frames.tres"
		_save(frames, frames_path)
		var path := MONSTER_DIR + id + ".tres"
		if ResourceLoader.exists(path):
			var existing := load(path) as MonsterData
			if existing and is_equal_approx(existing.max_poise, 30.0) and MONSTER_COMBAT.has(id):
				for field: String in MONSTER_COMBAT[id]:
					existing.set(field, MONSTER_COMBAT[id][field])
				_save(existing, path)
			if existing and (not existing.hurt_side.has_area() or existing.ground_side == Vector2.ZERO) and MONSTER_HURT.has(id):
				for field: String in MONSTER_HURT[id]:
					existing.set(field, MONSTER_HURT[id][field])
				_save(existing, path)
			if existing and existing.lore == "" and MONSTER_BOOK.has(id):
				for field: String in MONSTER_BOOK[id]:
					existing.set(field, MONSTER_BOOK[id][field])
				_save(existing, path)
			continue
		var data := MonsterData.new()
		data.id = StringName(id)
		data.display_name = m["name"]
		for field: String in ["max_health", "knockback", "damage", "wander_speed", "chase_speed", "aggro_radius",
				"leash_radius", "attack_range", "hit_reach", "attack_cooldown", "attack_windup", "lunge_speed",
				"bouncy", "body_radius", "shadow_width", "bar_height", "attack_hit_frame"]:
			data.set(field, m[field])
		var mult := {}
		for element: String in m["multipliers"]:
			mult[StringName(element)] = float(m["multipliers"][element])
		data.multipliers = mult
		for field: String in MONSTER_COMBAT.get(id, {}):
			data.set(field, MONSTER_COMBAT[id][field])
		for field: String in MONSTER_BOOK.get(id, {}):
			data.set(field, MONSTER_BOOK[id][field])
		for field: String in MONSTER_HURT.get(id, {}):
			data.set(field, MONSTER_HURT[id][field])
		var chances := PackedFloat32Array()
		var lo := PackedInt32Array()
		var hi := PackedInt32Array()
		for drop: Array in m["drops"]:
			data.drop_items.append(load(ITEM_DIR + String(drop[0]) + ".tres"))
			chances.append(float(drop[1]))
			lo.append(int(drop[2]))
			hi.append(int(drop[3]))
		data.drop_chances = chances
		data.drop_min = lo
		data.drop_max = hi
		data.frames = load(frames_path)
		# Feet at the node: the frame's lowest opaque row ("base") lands on y = 0.
		data.sprite_offset = Vector2(0, cell / 2.0 - float(info["base"]))
		data.mirror_west = true
		_save(data, path)


## Combat data (crowd control, status effects, attacks, weapon classes), each file made once; the
## weapon class is linked to its items where they have none yet.
func _build_combat() -> void:
	for dir: String in [COMBAT_DIR, STATUS_DIR, ATTACK_DIR, WEAPON_CLASS_DIR]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	if not ResourceLoader.exists(COMBAT_DIR + "crowd_control.tres"):
		_save(CrowdControlRules.new(), COMBAT_DIR + "crowd_control.tres")
	for k: Dictionary in STATUS_EFFECTS:
		var path := STATUS_DIR + String(k["id"]) + ".tres"
		if ResourceLoader.exists(path):
			continue
		var effect := StatusEffectData.new()
		for field: String in k:
			effect.set(field, StringName(k[field]) if field == "id" else k[field])
		_save(effect, path)
	for k: Dictionary in ATTACKS:
		var path := ATTACK_DIR + String(k["id"]) + ".tres"
		if ResourceLoader.exists(path):
			continue
		var attack := AttackData.new()
		for field: String in k:
			match field:
				"id":
					attack.id = StringName(k["id"])
				"hit_frames":
					attack.hit_frames = PackedInt32Array(k["hit_frames"])
				"status":
					var amounts := PackedFloat32Array()
					for pair: Array in k["status"]:
						attack.status_effects.append(load(STATUS_DIR + String(pair[0]) + ".tres") as StatusEffectData)
						amounts.append(float(pair[1]))
					attack.status_amounts = amounts
				_:
					attack.set(field, k[field])
		_save(attack, path)
	for k: Dictionary in WEAPON_CLASSES:
		var path := WEAPON_CLASS_DIR + String(k["id"]) + ".tres"
		if not ResourceLoader.exists(path):
			var wc := WeaponClass.new()
			wc.id = StringName(k["id"])
			wc.display_name = k["display_name"]
			var chains := {}
			for input: StringName in k["chains"]:
				var chain: Array = []
				for attack_id: String in k["chains"][input]:
					chain.append(load(ATTACK_DIR + attack_id + ".tres"))
				chains[input] = chain
			wc.chains = chains
			wc.reserved_sequences = PackedStringArray(k["reserved"])
			_save(wc, path)
		# Finishers are added to the class when made (one already in the file is left as the designer set it).
		var existing := load(path) as WeaponClass
		var added := false
		for seq: String in k.get("finishers", {}):
			if not existing.finishers.has(seq):
				existing.finishers[seq] = load(ATTACK_DIR + String(k["finishers"][seq]) + ".tres")
				added = true
		if added:
			_save(existing, path)
		for item_id: String in k["items"]:
			var item := load(ITEM_DIR + item_id + ".tres") as ItemData
			if item and item.weapon_class == null:
				item.weapon_class = load(path)
				_save(item, ITEM_DIR + item_id + ".tres")


## Potions (data/potions/<id>.tres), each made once.
func _build_potions() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(POTION_DIR))
	for k: Dictionary in POTIONS:
		var path := POTION_DIR + String(k["id"]) + ".tres"
		if ResourceLoader.exists(path):
			continue
		var potion := PotionData.new()
		potion.id = StringName(k["id"])
		potion.display_name = k["name"]
		potion.action = StringName(k["action"])
		potion.stat = StringName(k["stat"])
		for field: String in ["amount", "seconds", "max_charges", "cooldown", "color"]:
			potion.set(field, k[field])
		potion.icon = load("res://assets/art/ui/potions/%s.png" % k["id"])
		_save(potion, path)


## Critters: SpriteFrames from assets/art/critters/<id>/ (always rebuilt, saved there); the
## CritterData .tres is made once (designer edits kept).
func _build_critters() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CRITTER_DIR))
	for k: Dictionary in CRITTERS:
		var id: String = k["id"]
		var art := CRITTER_ART + id + "/"
		var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(art + "frames.json"))
		var cell := Vector2(info["cell"][0], info["cell"][1])
		var frames := SpriteFrames.new()
		frames.remove_animation(&"default")
		var fps: Dictionary = k["fps"]
		for anim: String in info["anims"]:
			frames.add_animation(anim)
			frames.set_animation_speed(anim, float(fps.get(anim, 10.0)))
			frames.set_animation_loop(anim, true)
			var tex := load(art + anim + ".png") as Texture2D
			for i in int(info["anims"][anim]):
				var at := AtlasTexture.new()
				at.atlas = tex
				at.region = Rect2(i * cell.x, 0, cell.x, cell.y)
				frames.add_frame(anim, at)
		var frames_path := art + id + "_frames.tres"
		_save(frames, frames_path)
		var path := CRITTER_DIR + id + ".tres"
		if ResourceLoader.exists(path):
			continue
		var data := CritterData.new()
		data.id = StringName(id)
		data.display_name = k["name"]
		data.kind = StringName(k["kind"])
		data.habitat = StringName(k["habitat"])
		var active: Array[StringName] = []
		for phase: String in k["active"]:
			active.append(StringName(phase))
		data.active = active
		for field: String in ["max_near", "group_size", "move_speed", "flee_speed", "wander_radius", "idle_time", "flee_radius"]:
			data.set(field, k[field])
		if k.has("tints"):
			var tints: Array[Color] = []
			tints.assign(k["tints"])
			data.tints = tints
		data.glow = bool(k.get("glow", false))
		data.idle_sound = StringName(k.get("idle_sound", ""))
		data.flee_sound = StringName(k.get("flee_sound", ""))
		data.frames = load(frames_path)
		# Feet on the node: the cell's lowest opaque row ("base") lands on y = 0.
		data.sprite_offset = Vector2(0, cell.y / 2.0 - float(info["base"]))
		_save(data, path)


func _build_critter_spawner() -> Node2D:
	var spawner := Node2D.new()
	spawner.name = "CritterSpawner"
	spawner.set_script(load("res://game/critters/critter_spawner.gd"))
	var species: Array[CritterData] = []
	for k: Dictionary in CRITTERS:
		species.append(load(CRITTER_DIR + String(k["id"]) + ".tres"))
	for id: String in ["pond_firefly", "duck", "heron", "kingfisher"]: # (made by survival_data_builder.gd, river_life_builder.gd)
		species.append(load(CRITTER_DIR + id + ".tres"))
	(spawner.get("species") as Array).assign(species)
	return spawner


func _build_monster_spawner() -> Node2D:
	var spawner := Node2D.new()
	spawner.name = "MonsterSpawner"
	spawner.set_script(load("res://game/monsters/monster_spawner.gd"))
	var species: Array[MonsterData] = []
	var counts := PackedInt32Array()
	var packs := PackedInt32Array()
	for m: Dictionary in MONSTERS:
		species.append(load(MONSTER_DIR + String(m["id"]) + ".tres"))
		counts.append(int(MONSTER_COUNTS[m["id"]]))
		packs.append(int(MONSTER_PACKS[m["id"]]))
	(spawner.get("species") as Array).assign(species)
	spawner.set("counts", counts)
	spawner.set("pack_sizes", packs)
	spawner.set("rng_seed", 2026)
	return spawner


## The charcoal kiln (game/crafting/charcoal_kiln.gd): a PixelLab tower kiln, 4 frames (cold, 3
## burning) from tools/make_kiln_art.py, a solid round footprint, a warm light from its mouth and
## smoke from its chimney (both shown only while it burns).
func _build_charcoal_kiln() -> Node2D:
	var kiln := Node2D.new()
	kiln.name = "CharcoalKiln"
	kiln.set_script(load("res://game/crafting/charcoal_kiln.gd"))
	kiln.position = _cell_base(KILN_CELL)
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = load("res://assets/art/crafting/charcoal_kiln.png")
	sprite.centered = false
	sprite.region_enabled = true
	sprite.region_rect = Rect2(0, 0, 37, 64)
	sprite.offset = Vector2(-19, -61) # base point on the origin
	kiln.add_child(sprite)
	var body := StaticBody2D.new()
	body.name = "Body"
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	body.add_child(_poly_shape("Footprint", _octagon(30.0, 12.0)))
	kiln.add_child(body)
	var hit := Area2D.new()
	hit.name = "HitArea"
	hit.collision_layer = LAYER_INTERACTABLES
	hit.collision_mask = 0
	var hit_shape := _rect_shape("Box", Vector2(30, 56))
	hit_shape.position = Vector2(0, -28)
	hit.add_child(hit_shape)
	kiln.add_child(hit)
	var glow := GradientTexture2D.new()
	glow.width = 64
	glow.height = 64
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	glow.gradient = g
	var light := PointLight2D.new()
	light.name = "Light"
	light.texture = glow
	light.texture_scale = 1.4
	light.color = Color(1.0, 0.55, 0.25)
	light.energy = 0.5
	light.position = Vector2(1, -5) # the mouth
	light.visible = false
	kiln.add_child(light)
	var smoke := CPUParticles2D.new()
	smoke.name = "Smoke"
	smoke.texture = load("res://assets/art/crafting/smoke_puff.png")
	smoke.emitting = false
	smoke.amount = 20
	smoke.lifetime = 3.6
	smoke.z_index = 20 # over trees and anyone behind the kiln
	smoke.position = Vector2(0, -59) # the chimney top
	smoke.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	smoke.emission_rect_extents = Vector2(2, 0)
	smoke.direction = Vector2(0.1, -1)
	smoke.spread = 8.0
	smoke.gravity = Vector2(3.5, -1)
	smoke.initial_velocity_min = 10.0
	smoke.initial_velocity_max = 14.0
	# puffs leave the chimney small and swell as they thin out
	smoke.scale_amount_min = 0.9
	smoke.scale_amount_max = 1.3
	var swell := Curve.new()
	swell.max_value = 2.0
	swell.add_point(Vector2(0, 0.45))
	swell.add_point(Vector2(0.35, 1.0))
	swell.add_point(Vector2(1, 1.7))
	smoke.scale_amount_curve = swell
	var smc := Gradient.new()
	smc.set_color(0, Color(0.27, 0.25, 0.24, 0.0))
	smc.set_color(1, Color(0.62, 0.6, 0.58, 0.0))
	smc.add_point(0.08, Color(0.3, 0.28, 0.27, 0.9))
	smc.add_point(0.5, Color(0.5, 0.48, 0.46, 0.55))
	smoke.color_ramp = smc
	kiln.add_child(smoke)
	return kiln


func _build_workbench() -> Node2D:
	var bench := Node2D.new()
	bench.name = "Workbench"
	bench.set_script(load("res://game/crafting/workbench.gd"))
	bench.position = _cell_base(WORKBENCH_CELL)
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = load("res://assets/art/crafting/workbench.png")
	sprite.centered = false
	sprite.offset = Vector2(-13, -24) # legs on the origin
	bench.add_child(sprite)
	var body := StaticBody2D.new()
	body.name = "Body"
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	body.add_child(_poly_shape("Footprint", _octagon(24.0, 12.0)))
	bench.add_child(body)
	var hit := Area2D.new()
	hit.name = "HitArea"
	hit.collision_layer = LAYER_INTERACTABLES
	hit.collision_mask = 0
	var hit_shape := _rect_shape("Box", Vector2(26, 22))
	hit_shape.position = Vector2(0, -11)
	hit.add_child(hit_shape)
	bench.add_child(hit)
	return bench


func _build_player(frames: SpriteFrames) -> Node:
	var player := CharacterBody2D.new()
	player.name = "Player"
	player.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON # smooth at any refresh rate
	player.set_script(load("res://game/player/player.gd"))
	player.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	player.collision_layer = LAYER_PLAYER
	player.collision_mask = LAYER_WORLD

	var shadow := Sprite2D.new()
	shadow.name = "Shadow"
	shadow.texture = load(ART + "peasant_shadow.png")
	shadow.offset = FEET_OFFSET
	_add(player, shadow, player)

	# Held items on the far side of the body are drawn here, before the body (see SkeletonRig).
	var behind := Node2D.new()
	behind.name = "BehindBody"
	behind.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF # held items set every frame
	_add(player, behind, player)

	var sprite := AnimatedSprite2D.new()
	sprite.name = "Sprite"
	sprite.sprite_frames = frames
	sprite.animation = &"idle_south"
	sprite.autoplay = "idle_south"
	sprite.offset = FEET_OFFSET
	_add(player, sprite, player)

	# Paperdoll layers (worn gear drawn over the body), kept on the body's frame by the rig.
	var layer_paths: Array[NodePath] = []
	for layer_name: String in LAYER_SLOTS:
		var layer := AnimatedSprite2D.new()
		layer.name = layer_name + "Layer"
		layer.offset = FEET_OFFSET
		layer.visible = false
		_add(player, layer, player)
		layer_paths.append(NodePath("../" + layer.name))

	# Skeleton rig: joint markers that follow the animation, with the held items in the hands.
	var rig := Node2D.new()
	rig.name = "Skeleton"
	# Moves the hands and held items every frame, not in the physics step: drawn as placed (it still
	# rides on the Player's interpolated position).
	rig.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	rig.set_script(load("res://game/player/skeleton_rig.gd"))
	rig.set("data", load("res://data/player/peasant_skeleton.tres"))
	rig.set("layer_paths", layer_paths)
	for marker_name: String in ["Head", "Chest", "Hips", "HandR", "HandL", "FootR", "FootL"]:
		var m := Marker2D.new()
		m.name = marker_name
		rig.add_child(m)
		if marker_name == "HandR" or marker_name == "HandL":
			var held := Sprite2D.new()
			held.name = "MainHand" if marker_name == "HandR" else "OffHand"
			m.add_child(held)
	_add(player, rig, player)

	# Fishing (game/fishing/): casting, bites, the fight; draws the rod and line itself.
	var fishing := Node2D.new()
	fishing.name = "Fishing"
	fishing.set_script(load("res://game/fishing/fishing_controller.gd"))
	fishing.set("rules", load("res://data/fishing/rules.tres"))
	_add(player, fishing, player)

	var inv := Node.new()
	inv.name = "Inventory"
	inv.set_script(load("res://game/items/inventory.gd"))
	_add(player, inv, player)
	var equip := Node.new()
	equip.name = "Equipment"
	equip.set_script(load("res://game/items/equipment.gd"))
	(equip.get("armor_sets") as Array).assign(_armor_sets())
	_add(player, equip, player)
	player.set("start_kit", load("res://data/player/start_kit.tres"))
	var potions: Array[PotionData] = []
	for k: Dictionary in POTIONS:
		potions.append(load(POTION_DIR + String(k["id"]) + ".tres") as PotionData)
	(player.get("potions") as Array).assign(potions)

	var shape := RectangleShape2D.new()
	shape.size = Vector2(10, 5)
	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	col.shape = shape
	col.position = Vector2(0, -2)
	_add(player, col, player)

	var cam := Camera2D.new()
	cam.name = "Camera2D"
	# No built-in smoothing: Player._follow_camera trails him by whole pixels (see there). Updated in
	# the physics step with him, so physics interpolation moves both alike between steps.
	cam.position_smoothing_enabled = false
	cam.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	_add(player, cam, player)
	return player


# ---------------------------------------------------------------- tiles

func _build_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	ts.add_terrain_set()
	ts.set_terrain_set_mode(0, TileSet.TERRAIN_MODE_MATCH_CORNERS)
	ts.add_terrain(0)
	ts.set_terrain_name(0, GRASS, "Grass")
	ts.set_terrain_color(0, GRASS, Color(0.55, 0.6, 0.3))
	ts.add_terrain(0)
	ts.set_terrain_name(0, DIRT, "Dirt")
	ts.set_terrain_color(0, DIRT, Color(0.45, 0.35, 0.25))

	var src := TileSetAtlasSource.new()
	src.texture = load(TILESET_IMAGE)
	src.texture_region_size = Vector2i(T, T)
	ts.add_source(src, 0)
	for key: String in WANG:
		var coords: Vector2i = WANG[key]
		src.create_tile(coords)
		_set_corners(src.get_tile_data(coords, 0), key)
		if key == "GGGG" or key == "DDDD":
			for i in range(1, VARIANT_FLAGS.size()):
				var alt := src.create_alternative_tile(coords)
				var data := src.get_tile_data(coords, alt)
				data.flip_h = VARIANT_FLAGS[i][0]
				data.flip_v = VARIANT_FLAGS[i][1]
				data.transpose = VARIANT_FLAGS[i][2]
				_set_corners(data, key)
	return ts


func _set_corners(data: TileData, key: String) -> void:
	var t := func(c: String) -> int: return GRASS if c == "G" else DIRT
	data.terrain_set = 0
	data.terrain = GRASS if key.count("G") >= 2 else DIRT
	data.set_terrain_peering_bit(TileSet.CELL_NEIGHBOR_TOP_LEFT_CORNER, t.call(key[0]))
	data.set_terrain_peering_bit(TileSet.CELL_NEIGHBOR_TOP_RIGHT_CORNER, t.call(key[1]))
	data.set_terrain_peering_bit(TileSet.CELL_NEIGHBOR_BOTTOM_LEFT_CORNER, t.call(key[2]))
	data.set_terrain_peering_bit(TileSet.CELL_NEIGHBOR_BOTTOM_RIGHT_CORNER, t.call(key[3]))


# ---------------------------------------------------------------- props

## One scene per tree/prop in the catalog. Origin = where it meets the ground (for y-sorting and
## grid placement). Solid things get a footprint (Body, "world" layer); everything collectable gets
## a HitArea on the "interactables" layer for future tools; plants get the wind-sway shader.
func _build_prop_scenes() -> Dictionary:
	var catalog: Array = JSON.parse_string(FileAccess.get_file_as_string(PROPS_CATALOG))
	var sway_shader := load("res://game/world/sway.gdshader") as Shader
	var scenes := {}
	for entry: Dictionary in catalog:
		var prop_name: String = entry["name"]
		var kind: String = entry["kind"]
		var base := Vector2(entry["base"][0], entry["base"][1])
		var root := Node2D.new()
		root.name = prop_name.to_pascal_case()
		# Where critters live: squirrels round trees, rabbits / butterflies / fireflies round plants.
		if kind == "pond" and not prop_name.begins_with("pond_stone"):
			root.set_meta(&"habitat", "pond") # frogs sit among the reeds
		elif kind == "tree" and prop_name != "dead_trunk_broken":
			root.set_meta(&"habitat", "tree")
		elif String(entry["tool"]) == "any" or kind == "ground_cover":
			root.set_meta(&"habitat", "plant")
		if String(entry["tool"]) != "":
			root.set_script(load("res://game/world/harvestable.gd"))
			# Camp pieces stay put: they shake when hit but can't be taken apart.
			root.set("tool", StringName(entry["tool"]) if kind != "camp" else &"none")
			root.set("hits", int(entry["hits"]))
			var drop_items: Array[StringName] = []
			var drop_min := PackedInt32Array()
			var drop_max := PackedInt32Array()
			for d: Array in entry.get("drops", []):
				drop_items.append(StringName(d[0]))
				drop_min.append(int(d[1]))
				drop_max.append(int(d[2]))
			root.set("drop_items", drop_items)
			root.set("drop_min", drop_min)
			root.set("drop_max", drop_max)
			root.set("fx", StringName(entry.get("fx", "wood")))
			root.set("leaves", StringName(entry.get("leaves", "")))
			root.set("falls", bool(entry.get("falls", false)))
			root.set("height", float(entry["base"][1]))
			root.set("cut_height", float(entry.get("cut", 0)))
			root.set("cut_width", float(entry.get("wide", 0)))

		var sprite := Sprite2D.new()
		sprite.name = "Sprite"
		sprite.texture = load(String(entry["art"]))
		sprite.centered = false
		sprite.offset = -base
		if float(entry["sway"]) > 0.0:
			var mat := ShaderMaterial.new()
			mat.shader = sway_shader
			var boost := 1.0 if kind == "tree" else 1.5
			mat.set_shader_parameter("strength", float(entry["sway"]) * boost)
			mat.set_shader_parameter("rigid", SWAY_RIGID[kind])
			mat.set_shader_parameter("speed", 0.8 if kind == "tree" else 1.3)
			var leafy: bool = not prop_name.begins_with("dead") and not prop_name.begins_with("twig")
			mat.set_shader_parameter("rustle", (0.9 if kind == "tree" else 0.6) if leafy else 0.15)
			mat.set_shader_parameter("give", 0.0 if kind == "tree" else 1.0)
			sprite.material = mat
		_add(root, sprite, root)

		if entry["footprint"] != null:
			var body := StaticBody2D.new()
			body.name = "Body"
			body.collision_layer = LAYER_WORLD
			body.collision_mask = 0
			body.add_child(_poly_shape("Footprint", _footprint_points(entry)))
			_add(root, body, root)

		if String(entry["tool"]) != "":
			var area := Area2D.new()
			area.name = "HitArea"
			area.collision_layer = LAYER_INTERACTABLES
			area.collision_mask = 0
			area.monitoring = false
			area.add_child(_rect_shape("Hit", Vector2(entry["hit"][0], entry["hit"][1])))
			_add(root, area, root)

		if (float(entry["sway"]) > 0.0 or String(entry.get("sound", "")) != "") and kind != "camp":
			_add_reactor(root, entry, kind)
		if kind == "tree" or prop_name == "tent_old":
			_add_canopy_fader(root, entry)

		var path := PROP_SCENES + prop_name + ".tscn"
		_save_scene(root, path)
		var foot: Variant = entry["footprint"]
		scenes[prop_name] = {
			"scene": load(path), "kind": kind,
			"footprint_w": float(foot[0]) if foot != null else 0.0,
			"footprint_h": float(foot[1]) if foot != null else 0.0,
			"width": int(entry["size"][0]), "base_x": int(entry["base"][0]),
		}
	return scenes


## Lets plants react to the player: walk-through plants bend away and spring back; trees
## shudder (and drop a few leaves) when the player bumps the trunk. See plant_reactor.gd.
func _add_reactor(root: Node2D, entry: Dictionary, kind: String) -> void:
	var area := Area2D.new()
	area.name = "Reactor"
	area.collision_layer = 0
	area.collision_mask = LAYER_PLAYER
	area.monitorable = false
	area.set_script(load("res://game/world/plant_reactor.gd"))
	var w := float(entry["size"][0]) - 6.0
	var h := float(entry["size"][1])
	var sound_name := String(entry.get("sound", ""))
	if sound_name != "":
		area.set("sound", load(SFX_DIR + sound_name + ".tres"))
		area.set("sound_db", SOUND_DB.get(sound_name, 0.0))
	var rigid := float(entry["sway"]) <= 0.0
	if entry["footprint"] != null:
		# Solid (trees): a ring just outside the footprint, so touching it counts as a bump.
		var grown := Geometry2D.offset_polygon(_footprint_points(entry), 3.0, Geometry2D.JOIN_MITER)
		area.add_child(_poly_shape("Touch", grown[0] if not grown.is_empty() else _footprint_points(entry)))
		area.set("bend", 0.0)
		area.set("kick", 0.0 if rigid else 0.8)
		area.set("stiffness", 160.0)
		area.set("damping", 5.0)
		if kind == "tree" and not String(entry["name"]).begins_with("dead"):
			var burst := CPUParticles2D.new()
			burst.name = "LeafBurst"
			burst.texture = load(PROP_ART + "fx_leaf.png")
			burst.emitting = false
			burst.one_shot = true
			burst.explosiveness = 0.8
			burst.amount = 6
			burst.lifetime = 2.5
			burst.position = Vector2(0, -h * 0.65)
			burst.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			burst.emission_rect_extents = Vector2(w * 0.3, h * 0.15)
			burst.direction = Vector2(0, 1)
			burst.spread = 40.0
			burst.gravity = Vector2(3, 18)
			burst.initial_velocity_min = 2.0
			burst.initial_velocity_max = 8.0
			burst.angular_velocity_min = -150.0
			burst.angular_velocity_max = 150.0
			var tint := Gradient.new()
			tint.set_color(0, Color("92784b"))
			tint.set_color(1, Color("756138"))
			burst.color_initial_ramp = tint
			var fade := Gradient.new()
			fade.set_color(0, Color(1, 1, 1, 1))
			fade.set_color(1, Color(1, 1, 1, 0))
			fade.add_point(0.75, Color(1, 1, 1, 1))
			burst.color_ramp = fade
			root.add_child(burst)
			burst.owner = root
			area.set("burst_path", NodePath("../LeafBurst"))
	else:
		# Walk-through plants: a patch around the base.
		var size := Vector2(clampf(w, 8.0, 22.0), 8.0)
		area.add_child(_rect_shape("Touch", size))
		(area.get_child(0) as CollisionShape2D).position.y += 2.0
		area.set("bend", 0.0 if rigid else (0.45 if kind == "ground_cover" else 0.32))
		area.set("kick", 0.0 if rigid else (2.8 if kind == "ground_cover" else 2.2))
	_add(root, area, root)


## See-through when the player walks behind: an area covering the object's body above the base.
func _add_canopy_fader(root: Node2D, entry: Dictionary) -> void:
	var area := Area2D.new()
	area.name = "Canopy"
	area.collision_layer = 0
	area.collision_mask = LAYER_PLAYER
	area.monitorable = false
	area.set_script(load("res://game/world/canopy_fader.gd"))
	var size := Vector2(float(entry["size"][0]) - 8.0, float(entry["base"][1]) - 4.0)
	var shape := _rect_shape("Cover", size)
	shape.position.y -= 2.0 # starts just above the base line, so standing in front doesn't fade it
	area.add_child(shape)
	_add(root, area, root)


## A solid object's footprint: the polygon fitted to its art in the catalog (points relative to the
## base), or for older entries a rectangle standing on the base.
func _footprint_points(entry: Dictionary) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var poly: Variant = entry.get("footprint_poly")
	if poly is Array and (poly as Array).size() >= 3:
		for p: Array in poly:
			pts.append(Vector2(float(p[0]), float(p[1])))
		return pts
	var w := float(entry["footprint"][0]) / 2.0
	var h := float(entry["footprint"][1])
	return PackedVector2Array([Vector2(-w, -h), Vector2(w, -h), Vector2(w, 0), Vector2(-w, 0)])


func _poly_shape(shape_name: String, points: PackedVector2Array) -> CollisionShape2D:
	var shape := ConvexPolygonShape2D.new()
	shape.points = points
	var col := CollisionShape2D.new()
	col.name = shape_name
	col.shape = shape
	return col


## An octagon w x h standing on the origin (rounded corners, so the player slides round it).
func _octagon(w: float, h: float) -> PackedVector2Array:
	var hw := w / 2.0
	var cx := roundf(w * 0.22)
	var cy := roundf(h * 0.35)
	return PackedVector2Array([Vector2(-hw + cx, -h), Vector2(hw - cx, -h), Vector2(hw, -h + cy),
		Vector2(hw, -cy), Vector2(hw - cx, 0), Vector2(-hw + cx, 0), Vector2(-hw, -cy), Vector2(-hw, -h + cy)])


## A rectangle whose bottom edge sits on the origin (the ground line).
func _rect_shape(shape_name: String, size: Vector2) -> CollisionShape2D:
	var shape := RectangleShape2D.new()
	shape.size = size
	var col := CollisionShape2D.new()
	col.name = shape_name
	col.shape = shape
	col.position = Vector2(0, -size.y / 2.0)
	return col


# ---------------------------------------------------------------- map

func _build_test_map(ts: TileSet, props: Dictionary) -> Node:
	var root := Node2D.new()
	root.name = "TestMap"
	root.set_script(load("res://game/world/test_map.gd"))

	var ground := TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = ts
	_add(root, ground, root)

	var entities := Node2D.new()
	entities.name = "Entities"
	entities.y_sort_enabled = true
	_add(root, entities, root)

	# Corner grid: true = grass. Mossy grass with worn dirt patches and trails.
	var noise := FastNoiseLite.new()
	noise.seed = 2026
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.08
	noise.fractal_octaves = 3
	var spawn := SPAWN_CELL
	var ponds := _plan_ponds()
	var grass: Array[PackedByteArray] = []
	for y in MAP_H + 1:
		var row := PackedByteArray()
		row.resize(MAP_W + 1)
		for x in MAP_W + 1:
			var dirt := noise.get_noise_2d(x, y) > 0.22
			if Vector2(x, y).distance_to(Vector2(CAMP_CENTER)) < CLEARING_RADIUS:
				dirt = true # the camp clearing
			row[x] = 0 if dirt else 1
		grass.append(row)

	# Pond shores are bare mud: dirt round every pond. (The variant rolls below follow the ground as
	# it was before the ponds, so the rest of the forest is laid out exactly as before.)
	var shore: Array[PackedByteArray] = []
	for y in MAP_H + 1:
		var row := grass[y].duplicate()
		for x in MAP_W + 1:
			if _water_value(ponds, Vector2(x, y)) < 1.9:
				row[x] = 0
			var town := _town_ground(Vector2(x, y))
			if town >= 0:
				row[x] = town
		shore.append(row)
	var pond_rng := RandomNumberGenerator.new()
	pond_rng.seed = POND_SEED
	var lake_rng := RandomNumberGenerator.new()
	lake_rng.seed = LAKE_SEED
	for y in MAP_H:
		for x in MAP_W:
			var key := ""
			var before := ""
			for c: Vector2i in [Vector2i(x, y), Vector2i(x + 1, y), Vector2i(x, y + 1), Vector2i(x + 1, y + 1)]:
				key += "G" if shore[c.y][c.x] == 1 else "D"
				before += "G" if grass[c.y][c.x] == 1 else "D"
			var alt := 0
			if before == "GGGG" or before == "DDDD":
				alt = rng.randi_range(0, VARIANT_FLAGS.size() - 1)
			if (key == "GGGG" or key == "DDDD") and key != before:
				var by_lake := _lake_value(Vector2(x, y)) < 3.0
				alt = (lake_rng if by_lake else pond_rng).randi_range(0, VARIANT_FLAGS.size() - 1)
			elif key != "GGGG" and key != "DDDD":
				alt = 0
			ground.set_cell(Vector2i(x, y), 0, WANG[key], alt)
	var water := _build_water_layer(ponds, pond_rng, lake_rng)
	_add(root, water, root)
	root.move_child(water, ground.get_index() + 1)

	_add(root, _build_bounds(), root)
	_scatter_forest(entities, root, props, Vector2(spawn * T))
	_build_ponds(root, entities, props, ponds, water, pond_rng)
	_build_lake(root, entities, props, lake_rng)
	_build_fishing_waters(root, water)
	_build_farm(root, entities)
	_add(entities, _build_workbench(), root)
	_add(entities, _build_charcoal_kiln(), root)
	_build_weather(root)
	_build_puddles(root)
	_build_footprints(root)
	_build_tall_grass(root)
	_lay_out_town(entities)
	_clear_camp(entities)
	_chunk_entities(entities, root)
	_build_boat(entities, root)

	var player := (load("res://game/player/player.tscn") as PackedScene).instantiate() as Node2D
	player.position = Vector2(TOWN_SPAWN * T)
	_add(entities, player, root)
	# Monsters roam the forest away from the camp (spawned at run time into Entities).
	_add(root, _build_monster_spawner(), root)
	# Ambient critters round the player (spawned at run time into Entities, fireflies into NightFX).
	_add(root, _build_critter_spawner(), root)
	# Chopping, mining and breaking things with tools (game/world/harvesting.gd).
	var harvesting := Node.new()
	harvesting.name = "Harvesting"
	harvesting.set_script(load("res://game/world/harvesting.gd"))
	_add(root, harvesting, root)

	_add(root, _build_ambience(), root)
	_add(root, _build_day_night(), root)
	_add(root, _build_night_fx(), root)
	_add(root, _build_vignette(), root)
	return root


## The farm: FarmLand (tilled soil and crops; drawn over the ground, under everything standing) and
## the well, on a field cleared of the scattered props.
func _build_farm(root: Node2D, entities: Node2D) -> void:
	var farm := Node2D.new()
	farm.name = "FarmLand"
	farm.set_script(load("res://game/farming/farm_land.gd"))
	var withered: Array[Vector2i] = []
	for y in range(WITHERED_PLOTS.position.y, WITHERED_PLOTS.end.y):
		for x in range(WITHERED_PLOTS.position.x, WITHERED_PLOTS.end.x):
			withered.append(Vector2i(x, y))
	# (none for now, Manny: farm.set("withered_plots", withered) puts dead plants there again)
	var dead: Array[Texture2D] = []
	var i := 0
	while ResourceLoader.exists(FARM_ART + "withered_%d.png" % i):
		dead.append(load(FARM_ART + "withered_%d.png" % i))
		i += 1
	farm.set("withered_textures", dead)
	_add(root, farm, root)
	root.move_child(farm, root.get_node("Entities").get_index())
	_add(entities, _build_well(), root)


func _build_well() -> Node2D:
	var well := Node2D.new()
	well.name = "Well"
	well.set_script(load("res://game/farming/well.gd"))
	well.position = Vector2((WELL_CELL.x + 1) * T, WELL_CELL.y * T + T - 2)
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = load(FARM_ART + "well.png")
	sprite.centered = false
	sprite.offset = Vector2(-19, -43) # base of the stone ring on the origin
	well.add_child(sprite)
	var body := StaticBody2D.new()
	body.name = "Body"
	body.collision_layer = 1 # world
	body.collision_mask = 0
	body.add_child(_poly_shape("Footprint", _octagon(28.0, 16.0))) # the stone ring's ground
	well.add_child(body)
	return well


## Keeps the camp readable: removes every scattered prop (trees, bushes, rocks, grass) whose picture
## overlaps a camp piece, the bonfire, the well or the farm field, and tags the minimap icons.
## The town's ground at a tile corner: 0 beaten earth, 1 grass, -1 not the town's business.
func _town_ground(at: Vector2) -> int:
	var wobble := 0.35 * sin(at.x * 1.7 + at.y * 0.9) + 0.25 * sin(at.y * 2.3 - at.x * 0.7)
	for path: Array in TOWN_PATHS:
		var near := Geometry2D.get_closest_point_to_segment(at, path[0], path[1])
		if at.distance_to(near) <= float(path[2]) + (wobble if float(path[2]) > 3.0 else wobble * 0.3):
			return 0
	var field := Rect2(FARM_FIELD)
	if field.grow(0.1).has_point(at) or Rect2(TOWN_HOUSE).grow(-1.0).has_point(at):
		return 0
	return 1 if Rect2(TOWN).grow(1.0).has_point(at) else -1


## Moves the camp's pieces to their places in the town and clears its yard: no trees, rocks or bushes
## inside the walls or right in front of them, nothing at all on the paths, the field and under the house.
func _lay_out_town(entities: Node2D) -> void:
	for prop_name: String in TOWN_LAYOUT:
		(entities.get_node(prop_name.to_pascal_case()) as Node2D).position = _cell_base(TOWN_LAYOUT[prop_name])
	(entities.get_node("Bonfire") as Node2D).position = _cell_base(TOWN_FIRE)
	var yard := Rect2(TOWN)
	var front := Rect2(TOWN).grow_individual(2, 0, 2, 5) # crowns there would hide the walls
	for child in entities.get_children():
		var node := child as Node2D
		if not node.has_node("Sprite") or node.name in MAP_ICONS or TOWN_LAYOUT.has(_snake(node.name)):
			continue
		var at := node.position / T
		var gone := false
		if yard.has_point(at):
			gone = node.has_node("Body") or node.has_node("Canopy") or Rect2(TOWN_HOUSE).grow(1.0).has_point(at)
			for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
				gone = gone or _town_ground(at.floor() + corner) == 0
		elif front.has_point(at):
			gone = node.has_node("Canopy") or absf(at.x - 154.0) < 3.5
		if gone:
			entities.remove_child(node)
			node.free()


func _clear_camp(entities: Node2D) -> void:
	var keep: Array[Rect2] = []
	for prop_name: String in TOWN_LAYOUT:
		keep.append(_picture_rect(entities.get_node(prop_name.to_pascal_case()) as Node2D))
	keep.append(_picture_rect(entities.get_node("Well") as Node2D))
	keep.append(_picture_rect(entities.get_node("Workbench") as Node2D).grow(6.0))
	keep.append(_picture_rect(entities.get_node("CharcoalKiln") as Node2D).grow(6.0))
	var fire_base := _cell_base(TOWN_FIRE)
	keep.append(Rect2(fire_base - Vector2(28, 40), Vector2(56, 46)))
	keep.append(Rect2(Vector2(FARM_FIELD.position * T), Vector2(FARM_FIELD.size * T)))
	for child in entities.get_children():
		var node := child as Node2D
		if node.name in MAP_ICONS:
			node.add_to_group(&"map_icon", true)
			node.set_meta(&"map_icon", MAP_ICONS[node.name])
		if not node.has_node("Sprite") or node.name in MAP_ICONS or TOWN_LAYOUT.has(_snake(node.name)):
			continue
		var r := _picture_rect(node)
		for k in keep:
			if r.intersects(k.grow(3.0)):
				entities.remove_child(node)
				node.free()
				break


## Groups the scattered props into CHUNK x CHUNK tile chunks (y-sorted Node2Ds in group map_chunk,
## sorted together with the player). test_map.gd hides chunks far from the camera, so the renderer
## doesn't walk every object of the big map each frame. The camp pieces stay directly in Entities.
func _chunk_entities(entities: Node2D, root: Node) -> void:
	var chunks := {}
	for child in entities.get_children():
		var node := child as Node2D
		if node.name in MAP_ICONS or CAMP_LAYOUT.has(_snake(node.name)) or node.name == "Well":
			continue
		var key := Vector2i((node.position / float(CHUNK * T)).floor())
		if not chunks.has(key):
			var chunk := Node2D.new()
			chunk.name = "Chunk_%d_%d" % [key.x, key.y]
			chunk.y_sort_enabled = true
			chunk.add_to_group(&"map_chunk", true)
			chunk.set_meta(&"chunk_rect", Rect2(Vector2(key * CHUNK * T), Vector2(CHUNK * T, CHUNK * T)))
			chunks[key] = chunk
		entities.remove_child(node)
		(chunks[key] as Node2D).add_child(node)
	var keys := chunks.keys()
	keys.sort()
	for key: Vector2i in keys:
		var chunk := chunks[key] as Node2D
		entities.add_child(chunk)
		chunk.owner = root
		# Only the props themselves belong to the map scene; their insides come from their own
		# scene files (owning those too would save every prop's nodes into test_map.tscn).
		for node in chunk.get_children():
			node.owner = root


## World rectangle of a prop's picture (its Sprite child).
# ---------------------------------------------------------------- ponds

## Where the ponds go: centres (in tile corners) far from the camp, the map edge and each other,
## each an uneven ellipse (rx, ry tiles) with a name for the minimap.
func _plan_ponds() -> Array[Dictionary]:
	var prng := RandomNumberGenerator.new()
	prng.seed = POND_SEED
	var noise := FastNoiseLite.new()
	noise.seed = POND_SEED
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.22
	var ponds: Array[Dictionary] = []
	var tries := 0
	while ponds.size() < POND_COUNT and tries < 2000:
		tries += 1
		var c := Vector2(prng.randf_range(14, MAP_W - 14), prng.randf_range(12, MAP_H - 12))
		var ok := true
		for spot: Vector2i in POND_AVOID:
			if c.distance_to(Vector2(spot)) < float(POND_AVOID[spot]):
				ok = false
		for other in ponds:
			if c.distance_to(other["center"]) < 34.0:
				ok = false
		if not ok:
			continue
		ponds.append({"center": c, "rx": prng.randf_range(5.0, 7.5), "ry": prng.randf_range(3.5, 5.5),
			"name": POND_NAMES[ponds.size() % POND_NAMES.size()], "noise": noise})
	return ponds


## 0 at a pond's middle, 1 on its waterline, growing outward (the nearest pond; uneven edges).
func _pond_value(ponds: Array[Dictionary], at: Vector2) -> float:
	var best := INF
	for pond in ponds:
		var d: Vector2 = (at - pond["center"]) / Vector2(pond["rx"], pond["ry"])
		if d.length_squared() > 9.0:
			continue
		var n := (pond["noise"] as FastNoiseLite).get_noise_2dv(at) * 0.6 # uneven, natural banks
		best = minf(best, d.length_squared() + n)
	return best


var _lake_noise: FastNoiseLite
var _pond_serial: int = 0


## The lake, like _pond_value: 0 deep inside, 1 on its waterline, growing outward (by distance in
## tiles from the waterline, so its muddy shore is as wide as a pond's, not scaled up with it).
func _lake_value(at: Vector2) -> float:
	var c: Vector2 = LAKE["center"]
	if absf(at.x - c.x) > 32.0 or absf(at.y - c.y) > 24.0:
		return INF
	if _lake_noise == null:
		_lake_noise = FastNoiseLite.new()
		_lake_noise.seed = LAKE_SEED
		_lake_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_lake_noise.frequency = 0.16
	var p := at - c
	var dist := INF # tiles outside the waterline (negative inside)
	for lobe: Array in LAKE["lobes"]:
		dist = minf(dist, _ellipse_distance(p - Vector2(lobe[0], lobe[1]), lobe[2], lobe[3]))
	var spit: Array = LAKE["spit"]
	dist = maxf(dist, -_ellipse_distance(p - Vector2(spit[0], spit[1]), spit[2], spit[3]) - 0.6)
	dist += _lake_noise.get_noise_2dv(at) * 1.3 # uneven bays and points
	return 1.0 + 0.4 * dist


## Signed distance (tiles, about) from an ellipse's rim: negative inside.
func _ellipse_distance(p: Vector2, rx: float, ry: float) -> float:
	var r := rx * ry / sqrt(pow(ry * cos(p.angle()), 2.0) + pow(rx * sin(p.angle()), 2.0)) if p.length() > 0.001 else minf(rx, ry)
	return p.length() - r


## The nearest water's value (ponds and the lake).
func _water_value(ponds: Array[Dictionary], at: Vector2) -> float:
	return minf(_pond_value(ponds, at), _lake_value(at))


## The pond water and its muddy bank: a Wang set (water / dirt) whose dirt is the forest's own dirt
## tile, so the bank meets the ground seamlessly. Water quarters of each tile are solid (world layer),
## and each tile says how much of it is water (custom data "water", 0..1) for the minimap.
func _build_water_layer(ponds: Array[Dictionary], prng: RandomNumberGenerator,
		lake_rng: RandomNumberGenerator) -> TileMapLayer:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, WaterRules.LAYER) # nothing but the player goes into the water
	ts.set_physics_layer_collision_mask(0, 0)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(0, "water")
	ts.set_custom_data_layer_type(0, TYPE_FLOAT)
	ts.add_terrain_set()
	ts.set_terrain_set_mode(0, TileSet.TERRAIN_MODE_MATCH_CORNERS)
	ts.add_terrain(0)
	ts.set_terrain_name(0, 0, "Water")
	ts.set_terrain_color(0, 0, Color(0.2, 0.3, 0.3))
	ts.add_terrain(0)
	ts.set_terrain_name(0, 1, "Dirt")
	ts.set_terrain_color(0, 1, Color(0.45, 0.35, 0.25))
	var src := TileSetAtlasSource.new()
	src.texture = load(POND_TILESET_IMAGE)
	src.texture_region_size = Vector2i(T, T)
	ts.add_source(src, 0)
	# Same sheet layout as the forest set: its "upper" (G) is our dirt, its "lower" (D) our water.
	var pond_wang := {}
	for key: String in WANG:
		pond_wang[key.replace("D", "W").replace("G", "D")] = WANG[key]
	var quarters := [Rect2(-8, -8, 8, 8), Rect2(0, -8, 8, 8), Rect2(-8, 0, 8, 8), Rect2(0, 0, 8, 8)]
	for key: String in pond_wang:
		var coords: Vector2i = pond_wang[key]
		src.create_tile(coords)
		var alts := [0]
		if key == "WWWW":
			for i in range(1, VARIANT_FLAGS.size()):
				alts.append(src.create_alternative_tile(coords))
		for alt: int in alts:
			var data := src.get_tile_data(coords, alt)
			if alt > 0:
				data.flip_h = VARIANT_FLAGS[alt][0]
				data.flip_v = VARIANT_FLAGS[alt][1]
				data.transpose = VARIANT_FLAGS[alt][2]
			data.set_custom_data("water", float(key.count("W")) / 4.0)
			data.terrain_set = 0
			data.terrain = 0 if key.count("W") >= 2 else 1
			var bits := [TileSet.CELL_NEIGHBOR_TOP_LEFT_CORNER, TileSet.CELL_NEIGHBOR_TOP_RIGHT_CORNER,
				TileSet.CELL_NEIGHBOR_BOTTOM_LEFT_CORNER, TileSet.CELL_NEIGHBOR_BOTTOM_RIGHT_CORNER]
			for i in 4:
				data.set_terrain_peering_bit(bits[i], 0 if key[i] == "W" else 1)
				if key[i] == "W":
					var q: Rect2 = quarters[i]
					var poly := PackedVector2Array([q.position, Vector2(q.end.x, q.position.y), q.end,
						Vector2(q.position.x, q.end.y)])
					var n := data.get_collision_polygons_count(0)
					data.add_collision_polygon(0)
					data.set_collision_polygon_points(0, n, poly)
	var layer := TileMapLayer.new()
	layer.name = "Water"
	layer.tile_set = ts
	# Moving water: drifting ripple lines, a slow swell, glints (per world pixel, so it stays crisp).
	var water_mat := ShaderMaterial.new()
	water_mat.shader = load("res://game/world/pond_water.gdshader")
	layer.material = water_mat
	layer.add_to_group(&"world_water", true)
	for y in MAP_H:
		for x in MAP_W:
			var key := ""
			for c: Vector2i in [Vector2i(x, y), Vector2i(x + 1, y), Vector2i(x, y + 1), Vector2i(x + 1, y + 1)]:
				key += "W" if _water_value(ponds, Vector2(c)) < 1.0 else "D"
			if key == "DDDD":
				continue
			var roll_rng := lake_rng if _lake_value(Vector2(x, y)) < 3.0 else prng
			var alt := roll_rng.randi_range(0, VARIANT_FLAGS.size() - 1) if key == "WWWW" else 0
			layer.set_cell(Vector2i(x, y), 0, pond_wang[key], alt)
	return layer


## Clears the forest out of the ponds and their shores, then dresses them: reeds, cattails and sedge
## on the bank, marshwort (picked for potions later) and mossy stones near the water, lily pads on it.
## Each pond is a Marker2D in group "pond" (meta pond_name, rx / ry in pixels) for the minimap name
## and the critters (frogs leap in, dragonflies hover over it).
func _build_ponds(root: Node2D, entities: Node2D, props: Dictionary, ponds: Array[Dictionary],
		water: TileMapLayer, prng: RandomNumberGenerator) -> void:
	for child in entities.get_children():
		var node := child as Node2D
		if node and node.has_node("Sprite") and _pond_value(ponds, node.position / T) < 2.3:
			entities.remove_child(node)
			node.free()
	var life := Node2D.new()
	life.name = "PondLife" # fish under the surface and their ripples (CritterSpawner puts them here)
	life.add_to_group(&"pond_life", true)
	_add(root, life, root)
	root.move_child(life, water.get_index() + 1)
	var decor := Node2D.new()
	decor.name = "PondDecor" # lily pads: flat on the water, over the fish, under everything standing
	_add(root, decor, root)
	root.move_child(decor, life.get_index() + 1)
	var markers := Node2D.new()
	markers.name = "Ponds"
	_add(root, markers, root)
	var reeds := ["reeds_1", "reeds_2", "reeds_3", "reeds_4", "cattails_1", "cattails_2", "cattails_3", "cattails_4"]
	var lilies := ["lily_pad_1", "lily_pad_2", "lily_pad_3", "lily_pad_4", "lily_pad_5"]
	for pi in ponds.size():
		var pond := ponds[pi]
		var marker := Marker2D.new()
		marker.name = "Pond%d" % (pi + 1)
		marker.position = (pond["center"] as Vector2) * T
		marker.set_meta(&"pond_name", pond["name"])
		marker.set_meta(&"rx", float(pond["rx"]) * T)
		marker.set_meta(&"ry", float(pond["ry"]) * T)
		marker.set_meta(&"water_area", POND_AREA)
		marker.add_to_group(&"pond", true)
		_add(markers, marker, root)
		var c: Vector2 = pond["center"]
		var lo := Vector2i(int(c.x - pond["rx"] * 2.2), int(c.y - pond["ry"] * 2.2))
		var hi := Vector2i(int(c.x + pond["rx"] * 2.2), int(c.y + pond["ry"] * 2.2))
		var herbs := 0
		var lily_cells := {}
		var shore_cells: Array[Vector2i] = []
		for y in range(maxi(lo.y, 1), mini(hi.y, MAP_H - 1)):
			for x in range(maxi(lo.x, 1), mini(hi.x, MAP_W - 1)):
				var cell := Vector2i(x, y)
				var wet := 0
				for k: Vector2i in [cell, cell + Vector2i(1, 0), cell + Vector2i(0, 1), cell + Vector2i(1, 1)]:
					if _pond_value(ponds, Vector2(k)) < 1.0:
						wet += 1
				var mid := Vector2(cell) + Vector2(0.5, 0.5)
				if wet == 4:
					var near_lily := false
					for d: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, -1), Vector2i(1, -1)]:
						near_lily = near_lily or lily_cells.has(cell + d)
					if not near_lily and prng.randf() < 0.3:
						lily_cells[cell] = true
						var lily: String = lilies[prng.randi() % lilies.size()]
						if prng.randf() < 0.22:
							lily = "lily_flower_%d" % prng.randi_range(1, 2)
						_place_pond_prop(decor, root, props, lily, mid * T + Vector2(prng.randf_range(-3, 3), prng.randf_range(3, 6)), prng)
				elif wet >= 1:
					if prng.randf() < 0.5:
						_place_pond_prop(entities, root, props, reeds[prng.randi() % reeds.size()],
							mid * T + Vector2(prng.randf_range(-3, 3), prng.randf_range(2, 6)), prng)
				elif _pond_value(ponds, mid) < 1.8:
					shore_cells.append(cell)
		prng_shuffle(shore_cells, prng)
		for cell in shore_cells:
			var at := (Vector2(cell) + Vector2(0.5, 0.75)) * T + Vector2(prng.randf_range(-3, 3), 0)
			var roll := prng.randf()
			if herbs < 3 or roll < 0.08:
				_place_pond_prop(entities, root, props, "marshwort_%d" % prng.randi_range(1, 3), at, prng)
				herbs += 1
			elif roll < 0.13:
				_place_pond_prop(entities, root, props, "pond_stone_%d" % prng.randi_range(1, 2), at, prng)
			elif roll < 0.4:
				_place_pond_prop(entities, root, props, "sedge_%d" % prng.randi_range(1, 2), at, prng)


## The lake: clears the forest from it and its shore, puts its marker (group "pond", the lake's
## WaterAreaData), and dresses it like a pond: reeds and cattails at the water's edge (but not at the
## fishing spots, LAKE_LANDINGS), lily pads only near the bank (open water further out), sedge,
## mossy stones and marshwort on the shore.
func _build_lake(root: Node2D, entities: Node2D, props: Dictionary, prng: RandomNumberGenerator) -> void:
	for child in entities.get_children():
		var node := child as Node2D
		if node and node.has_node("Sprite") and _lake_value(node.position / T) < 2.3:
			entities.remove_child(node)
			node.free()
	var c: Vector2 = LAKE["center"]
	var marker := Marker2D.new()
	marker.name = "Lake"
	marker.position = c * T
	marker.set_meta(&"pond_name", LAKE["name"])
	marker.set_meta(&"rx", 20.0 * T)
	marker.set_meta(&"ry", 12.0 * T)
	marker.set_meta(&"water_area", LAKE_AREA)
	marker.add_to_group(&"pond", true)
	_add(root.get_node("Ponds"), marker, root)
	var decor := root.get_node("PondDecor") as Node2D
	var reeds := ["reeds_1", "reeds_2", "reeds_3", "reeds_4", "cattails_1", "cattails_2", "cattails_3", "cattails_4"]
	var lilies := ["lily_pad_1", "lily_pad_2", "lily_pad_3", "lily_pad_4", "lily_pad_5"]
	var lily_cells := {}
	var shore_cells: Array[Vector2i] = []
	var herbs := 0
	for y in range(int(c.y) - 24, int(c.y) + 24):
		for x in range(int(c.x) - 32, int(c.x) + 32):
			var cell := Vector2i(x, y)
			if x < 1 or y < 1 or x >= MAP_W - 1 or y >= MAP_H - 1:
				continue
			var wet := 0
			for k: Vector2i in [cell, cell + Vector2i(1, 0), cell + Vector2i(0, 1), cell + Vector2i(1, 1)]:
				if _lake_value(Vector2(k)) < 1.0:
					wet += 1
			var mid := Vector2(cell) + Vector2(0.5, 0.5)
			var v := _lake_value(mid)
			var landing := _lake_landing(mid)
			if wet == 4:
				var near_lily := false
				for d: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, -1), Vector2i(1, -1)]:
					near_lily = near_lily or lily_cells.has(cell + d)
				# Lilies keep to the shallows (within ~2 tiles of the bank) and off the fishing spots.
				if v > 0.25 and not landing and not near_lily and prng.randf() < 0.35:
					lily_cells[cell] = true
					var lily: String = lilies[prng.randi() % lilies.size()]
					if prng.randf() < 0.22:
						lily = "lily_flower_%d" % prng.randi_range(1, 2)
					_place_pond_prop(decor, root, props, lily, mid * T + Vector2(prng.randf_range(-3, 3), prng.randf_range(3, 6)), prng)
			elif wet >= 1:
				if not landing and prng.randf() < 0.55:
					_place_pond_prop(entities, root, props, reeds[prng.randi() % reeds.size()],
						mid * T + Vector2(prng.randf_range(-3, 3), prng.randf_range(2, 6)), prng)
			elif v < 1.8 and not landing:
				shore_cells.append(cell)
	prng_shuffle(shore_cells, prng)
	for cell in shore_cells:
		var at := (Vector2(cell) + Vector2(0.5, 0.75)) * T + Vector2(prng.randf_range(-3, 3), 0)
		var roll := prng.randf()
		if herbs < 5 or roll < 0.06:
			_place_pond_prop(entities, root, props, "marshwort_%d" % prng.randi_range(1, 3), at, prng)
			herbs += 1
		elif roll < 0.12:
			_place_pond_prop(entities, root, props, "pond_stone_%d" % prng.randi_range(1, 2), at, prng)
		elif roll < 0.36:
			_place_pond_prop(entities, root, props, "sedge_%d" % prng.randi_range(1, 2), at, prng)


## True near one of the lake's fishing spots (a bearing in LAKE_LANDINGS, within ~2.5 tiles of the
## waterline): kept clear so he can walk up to the water there.
func _lake_landing(at: Vector2) -> bool:
	var v := _lake_value(at)
	if v < 0.55 or v > 2.2:
		return false
	var bearing := fposmod(rad_to_deg((at - (LAKE["center"] as Vector2)).angle()), 360.0)
	for b: float in LAKE_LANDINGS:
		if absf(angle_difference(deg_to_rad(bearing), deg_to_rad(b))) < deg_to_rad(7.0):
			return true
	return false


## The rowboat (game/fishing/boat.gd): moored about BOAT_OFFSHORE tiles out from the lake's fishing
## spot at BOAT_LANDING (toward the camp), its bow pointing into the lake. Deep water is fished from it.
## Directly in Entities (it moves, so it isn't put in a chunk).
func _build_boat(entities: Node2D, root: Node) -> void:
	var c: Vector2 = LAKE["center"]
	var dir := Vector2.RIGHT.rotated(deg_to_rad(BOAT_LANDING))
	var r := 0.0
	while _lake_value(c + dir * r) < 1.0 and r < 40.0:
		r += 0.1 # out to the waterline
	var boat := Node2D.new()
	boat.name = "Boat"
	boat.set_script(load("res://game/fishing/boat.gd"))
	boat.position = ((c + dir * (r - BOAT_OFFSHORE)) * T).round()
	boat.set("heading", posmod(roundi((-dir).angle() / (PI / 4.0)), 8))
	_add(entities, boat, root)


## Fishing waters: reads the Water layer at run time for depths, areas and fish stock (FishingWaters).
func _build_fishing_waters(root: Node2D, water: TileMapLayer) -> void:
	var node := Node.new()
	node.name = "Waters"
	node.set_script(load("res://game/fishing/fishing_waters.gd"))
	node.set("default_area", load(POND_AREA))
	_add(root, node, root)
	root.move_child(node, water.get_index() + 1)
	# Reflections of the bank, him, monsters and critters on the water (under fish, lilies, everything).
	var mirror := Node2D.new()
	mirror.name = "WaterReflections"
	mirror.set_script(load("res://game/world/water_reflections.gd"))
	_add(root, mirror, root)
	root.move_child(mirror, water.get_index() + 1)


func prng_shuffle(cells: Array[Vector2i], prng: RandomNumberGenerator) -> void:
	for i in range(cells.size() - 1, 0, -1):
		var j := prng.randi_range(0, i)
		var t := cells[i]
		cells[i] = cells[j]
		cells[j] = t


func _place_pond_prop(parent: Node2D, root: Node, props: Dictionary, prop_name: String, p: Vector2,
		prng: RandomNumberGenerator) -> void:
	var node := (props[prop_name]["scene"] as PackedScene).instantiate() as Node2D
	node.position = p.round()
	_pond_serial += 1 # unique, so names stay readable when the chunks gather them (tests go by name)
	node.name = "%s_P%d" % [prop_name.to_pascal_case(), _pond_serial]
	if prng.randf() < 0.5:
		var sprite := node.get_node("Sprite") as Sprite2D
		sprite.flip_h = true
		sprite.offset.x = -(sprite.texture.get_width() + sprite.offset.x)
	_add(parent, node, root)


func _picture_rect(node: Node2D) -> Rect2:
	var sprite := node.get_node("Sprite") as Sprite2D
	var r := sprite.get_rect()
	r.position += node.position + sprite.position
	return r


func _snake(node_name: String) -> String:
	return node_name.to_snake_case()


## Whole-world tint by Don't Starve phase (the HUD and vignette live on other layers and stay unaffected).
func _build_day_night() -> CanvasModulate:
	var cm := CanvasModulate.new()
	cm.name = "DayNight"
	cm.set_script(load("res://game/world/day_night.gd"))
	cm.set("day_color", Color(1, 1, 1))
	cm.set("dusk_color", Color(0.80, 0.58, 0.50))
	cm.set("night_color", Color(0.27, 0.30, 0.45))
	return cm


## Fireflies on an unshaded layer that tracks the world, fading in at night.
func _build_night_fx() -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.name = "NightFX"
	layer.layer = 1
	layer.follow_viewport_enabled = true
	var holder := Node2D.new()
	holder.name = "Fireflies"
	holder.set_script(load("res://game/world/fireflies.gd"))
	var ff := CPUParticles2D.new()
	ff.name = "Particles"
	ff.texture = load(PROP_ART + "fx_dust.png")
	ff.amount = 28
	ff.lifetime = 6.0
	ff.preprocess = 6.0
	ff.local_coords = false
	ff.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	ff.emission_rect_extents = Vector2(330, 190)
	ff.direction = Vector2(0, -1)
	ff.spread = 180.0
	ff.gravity = Vector2.ZERO
	ff.initial_velocity_min = 2.0
	ff.initial_velocity_max = 6.0
	ff.tangential_accel_min = -5.0
	ff.tangential_accel_max = 5.0
	var c := Gradient.new()
	c.set_color(0, Color(0.85, 1.0, 0.45, 0.0))
	c.set_color(1, Color(0.85, 1.0, 0.45, 0.0))
	c.add_point(0.2, Color(0.9, 1.0, 0.5, 1.0))
	c.add_point(0.35, Color(0.9, 1.0, 0.5, 0.25))
	c.add_point(0.55, Color(0.95, 1.0, 0.55, 1.0))
	c.add_point(0.8, Color(0.9, 1.0, 0.5, 0.3))
	ff.color_ramp = c
	holder.add_child(ff)
	layer.add_child(holder)
	return layer


## Grid-based placement, so every object owns its tile(s) and can later be collected cleanly:
## - solid objects stand at a tile's centre, their footprint covers whole tiles, and a one-tile ring
##   around them stays free of other solids (the player can always walk around and reach them);
## - collectable non-solid props take one free tile each (with a little jitter so it looks natural);
## - ground-cover grass fills gaps anywhere that isn't solid.
## Trees thicken toward the map edges and in clusters; clearings stay open.
func _scatter_forest(entities: Node2D, root: Node, props: Dictionary, spawn_px: Vector2) -> void:
	var density := FastNoiseLite.new()
	density.seed = 77
	density.frequency = 0.012
	var by_kind := {"tree": [], "prop_large": [], "prop": [], "ground_cover": [], "camp": [], "pond": [], "lily": []}
	for prop_name: String in props:
		(by_kind[props[prop_name]["kind"]] as Array).append(prop_name)
	for k: String in by_kind:
		(by_kind[k] as Array).sort()

	var solid := {} # Vector2i -> true: footprint tiles
	var no_solid := {} # Vector2i -> true: ring around solids
	var taken := {} # Vector2i -> true: any collectable object
	var spawn_cell := Vector2i(spawn_px / T)
	var cells: Array[Vector2i] = []
	for y in range(1, MAP_H - 1):
		for x in range(1, MAP_W - 1):
			cells.append(Vector2i(x, y))

	# The starting camp goes first, at fixed tiles.
	for prop_name: String in CAMP_LAYOUT:
		_place_fixed(entities, root, props, prop_name, CAMP_LAYOUT[prop_name], solid, no_solid, taken)
	var bonfire := _build_bonfire()
	bonfire.position = _cell_base(BONFIRE_CELL)
	_add(entities, bonfire, root)
	for dx in range(-1, 2):
		solid[BONFIRE_CELL + Vector2i(dx, 0)] = true
		for dy in range(-1, 2):
			no_solid[BONFIRE_CELL + Vector2i(dx, dy)] = true
			taken[BONFIRE_CELL + Vector2i(dx, dy)] = true

	# Trees first, then large props.
	_shuffle(cells)
	for c in cells:
		var p := _cell_base(c)
		var edge := minf(minf(p.x, MAP_W * T - p.x), minf(p.y, MAP_H * T - p.y))
		var edge_bias := clampf(1.0 - edge / 160.0, 0.0, 1.0)
		var d := (density.get_noise_2dv(p) + 1.0) * 0.5
		var chance := clampf((d - 0.55) * 1.2 + edge_bias * edge_bias * 0.55, 0.0, 0.5)
		if c.distance_to(spawn_cell) < 8.0 or rng.randf() >= chance:
			continue
		_try_place_solid(entities, root, props, _pick(by_kind["tree"]), c, solid, no_solid, taken)
	_shuffle(cells)
	var area := float(MAP_W * MAP_H) / (64.0 * 40.0) # counts below were tuned on a 64x40 map
	for i in int(45 * area):
		var c := cells[i]
		if c.distance_to(spawn_cell) < 5.0:
			continue
		var pool: Array = by_kind["prop_large"]
		_try_place_any(entities, root, props, _pick(pool), c, solid, no_solid, taken)

	# Small collectables: one per free tile.
	_shuffle(cells)
	var small: Array = by_kind["prop"]
	var count := 0
	for c in cells:
		if count >= int(170 * area):
			break
		if c.distance_to(spawn_cell) < 2.5 or taken.has(c) or solid.has(c):
			continue
		var prop_name := _pick(small)
		if props[prop_name]["footprint_w"] > 0.0 and c.distance_to(spawn_cell) < 5.0:
			continue # keep the start area free of anything solid
		if _try_place_any(entities, root, props, prop_name, c, solid, no_solid, taken):
			count += 1

	# Ground-cover grass: decoration, swaying, anywhere not solid (several per tile allowed).
	var cover: Array = by_kind["ground_cover"]
	for i in int(450 * area):
		var c := cells[rng.randi() % cells.size()]
		if solid.has(c):
			continue
		var p := Vector2(c * T) + Vector2(rng.randi_range(2, 14), rng.randi_range(6, 15))
		_place(entities, root, props, _pick(cover), p)


func _cell_base(c: Vector2i) -> Vector2:
	return Vector2(c.x * T + T / 2.0, c.y * T + T - 3.0)


## Tiles a solid object covers, for a base at the centre of cell c: every tile its footprint reaches
## more than FOOT_SLACK px into (rows above the base too: deep footprints like roots and boulders), so
## nothing collectable is placed inside it.
const FOOT_SLACK := 3.0


func _footprint_cells(props: Dictionary, prop_name: String, c: Vector2i) -> Array[Vector2i]:
	var half: float = props[prop_name]["footprint_w"] / 2.0
	var h: float = props[prop_name]["footprint_h"]
	var base := _cell_base(c)
	var x0 := floori((base.x - half + FOOT_SLACK) / T)
	var x1 := floori((base.x + half - FOOT_SLACK) / T)
	var y0 := floori((base.y - h + FOOT_SLACK) / T)
	var out: Array[Vector2i] = []
	for y in range(mini(y0, c.y), c.y + 1):
		for x in range(mini(x0, c.x), maxi(x1, c.x) + 1):
			out.append(Vector2i(x, y))
	return out


func _try_place_solid(entities: Node2D, root: Node, props: Dictionary, prop_name: String, c: Vector2i,
		solid: Dictionary, no_solid: Dictionary, taken: Dictionary) -> bool:
	var tiles := _footprint_cells(props, prop_name, c)
	for t in tiles:
		if t.x < 1 or t.x >= MAP_W - 1 or t.y < 1 or solid.has(t) or no_solid.has(t) or taken.has(t):
			return false
	for t in tiles:
		solid[t] = true
		taken[t] = true
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				no_solid[t + Vector2i(dx, dy)] = true
	_place(entities, root, props, prop_name, _cell_base(c))
	return true


func _try_place_any(entities: Node2D, root: Node, props: Dictionary, prop_name: String, c: Vector2i,
		solid: Dictionary, no_solid: Dictionary, taken: Dictionary) -> bool:
	if props[prop_name]["footprint_w"] > 0.0:
		return _try_place_solid(entities, root, props, prop_name, c, solid, no_solid, taken)
	if taken.has(c) or solid.has(c):
		return false
	taken[c] = true
	var jitter := Vector2(rng.randi_range(-3, 3), rng.randi_range(-2, 1))
	_place(entities, root, props, prop_name, _cell_base(c) + jitter)
	return true


## Places a prop at an exact tile, ignoring spacing rules, and claims its tiles.
func _place_fixed(entities: Node2D, root: Node, props: Dictionary, prop_name: String, c: Vector2i,
		solid: Dictionary, no_solid: Dictionary, taken: Dictionary) -> void:
	var tiles: Array[Vector2i] = [c]
	if props[prop_name]["footprint_w"] > 0.0:
		tiles = _footprint_cells(props, prop_name, c)
		for t in tiles:
			solid[t] = true
	for t in tiles:
		taken[t] = true
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				no_solid[t + Vector2i(dx, dy)] = true
	var node := (props[prop_name]["scene"] as PackedScene).instantiate() as Node2D
	node.position = _cell_base(c)
	node.name = prop_name.to_pascal_case()
	_add(entities, node, root)


## Bonfire: solid stone ring, animated flames, warm flickering light, sparks and a little smoke.
func _build_bonfire() -> Node2D:
	var root := Node2D.new()
	root.name = "Bonfire"
	root.set_script(load("res://game/world/campfire.gd"))
	var base := Vector2(16, 27)

	var body := StaticBody2D.new()
	body.name = "Body"
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	body.add_child(_poly_shape("Footprint", _octagon(28.0, 12.0))) # the stone ring
	root.add_child(body)

	var sheet := load(CAMP_ART + "bonfire_burning.png") as Texture2D
	var frames := SpriteFrames.new()
	frames.set_animation_speed(&"default", 10.0)
	for i in sheet.get_width() / 32:
		var at := AtlasTexture.new()
		at.atlas = sheet
		at.region = Rect2(i * 32, 0, 32, 32)
		frames.add_frame(&"default", at)
	# with little fuel: smaller flames (bonfire_low.png, weakest row first; Campfire.FLAMES)
	var low := load(CAMP_ART + "bonfire_low.png") as Texture2D
	for row in 3:
		var anim := StringName("low_%d" % (row + 1))
		frames.add_animation(anim)
		frames.set_animation_speed(anim, 10.0)
		for i in 8:
			var at := AtlasTexture.new()
			at.atlas = low
			at.region = Rect2(i * 32, row * 32, 32, 32)
			frames.add_frame(anim, at)
	var fire := AnimatedSprite2D.new()
	fire.name = "Fire"
	fire.sprite_frames = frames
	fire.autoplay = "default"
	fire.centered = false
	fire.offset = -base
	root.add_child(fire)

	var glow := GradientTexture2D.new()
	glow.width = 128
	glow.height = 128
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.35, Color(1, 1, 1, 0.55))
	glow.gradient = g
	var light := PointLight2D.new()
	light.name = "Light"
	light.texture = glow
	light.texture_scale = 2.8
	light.color = Color(1.0, 0.7, 0.4)
	light.energy = 1.0
	light.position = Vector2(0, -10)
	root.add_child(light)

	var sparks := CPUParticles2D.new()
	sparks.name = "Sparks"
	sparks.texture = load(PROP_ART + "fx_dust.png")
	sparks.amount = 10
	sparks.lifetime = 1.6
	sparks.position = Vector2(0, -14)
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	sparks.emission_rect_extents = Vector2(5, 2)
	sparks.direction = Vector2(0, -1)
	sparks.spread = 18.0
	sparks.gravity = Vector2(2, -6)
	sparks.initial_velocity_min = 10.0
	sparks.initial_velocity_max = 22.0
	sparks.tangential_accel_min = -8.0
	sparks.tangential_accel_max = 8.0
	var sc := Gradient.new()
	sc.set_color(0, Color(1.0, 0.88, 0.5, 1))
	sc.set_color(1, Color(0.9, 0.3, 0.1, 0))
	sparks.color_ramp = sc
	root.add_child(sparks)

	var smoke := CPUParticles2D.new()
	smoke.name = "Smoke"
	smoke.texture = load(PROP_ART + "fx_leaf.png")
	smoke.amount = 6
	smoke.lifetime = 3.5
	smoke.position = Vector2(0, -22)
	smoke.direction = Vector2(0.3, -1)
	smoke.spread = 12.0
	smoke.gravity = Vector2(3, -3)
	smoke.initial_velocity_min = 4.0
	smoke.initial_velocity_max = 8.0
	smoke.scale_amount_min = 1.0
	smoke.scale_amount_max = 2.0
	var smc := Gradient.new()
	smc.set_color(0, Color(0.45, 0.42, 0.4, 0.0))
	smc.set_color(1, Color(0.45, 0.42, 0.4, 0.0))
	smc.add_point(0.25, Color(0.45, 0.42, 0.4, 0.28))
	smoke.color_ramp = smc
	root.add_child(smoke)
	return root


func _pick(pool: Array) -> String:
	var total := 0.0
	for n: String in pool:
		total += PICK_WEIGHT.get(n, 1.0)
	var r := rng.randf() * total
	for n: String in pool:
		r -= PICK_WEIGHT.get(n, 1.0)
		if r <= 0.0:
			return n
	return pool[-1]


func _shuffle(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


func _place(entities: Node2D, root: Node, props: Dictionary, prop_name: String, p: Vector2) -> void:
	var node := (props[prop_name]["scene"] as PackedScene).instantiate() as Node2D
	if props[prop_name]["kind"] == "ground_cover":
		node.add_to_group(&"ground_cover", true) # cleared when its tile is tilled
	node.position = p.round()
	node.name = "%s_%d" % [prop_name.to_pascal_case(), entities.get_child_count()]
	if rng.randf() < 0.5:
		# Mirror for variety, keeping the base (trunk) on the node's origin.
		var sprite := node.get_node("Sprite") as Sprite2D
		sprite.flip_h = true
		sprite.offset.x = -(sprite.texture.get_width() + sprite.offset.x)
	_add(entities, node, root)


## Falling leaves and drifting dust around the camera.
func _build_ambience() -> Node2D:
	var amb := Node2D.new()
	amb.name = "Ambience"
	amb.set_script(load("res://game/world/ambience.gd"))
	amb.z_index = 20

	var leaves := CPUParticles2D.new()
	leaves.name = "Leaves"
	leaves.texture = load(PROP_ART + "fx_leaf.png")
	leaves.amount = 22
	leaves.lifetime = 10.0
	leaves.preprocess = 10.0
	leaves.local_coords = false
	leaves.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	leaves.emission_rect_extents = Vector2(380, 230)
	leaves.direction = Vector2(0.5, 1.0)
	leaves.spread = 25.0
	leaves.gravity = Vector2(4.0, 6.0)
	leaves.initial_velocity_min = 4.0
	leaves.initial_velocity_max = 11.0
	leaves.angular_velocity_min = -120.0
	leaves.angular_velocity_max = 120.0
	leaves.angle_min = 0.0
	leaves.angle_max = 360.0
	leaves.tangential_accel_min = -6.0
	leaves.tangential_accel_max = 6.0
	var tint := Gradient.new()
	tint.set_color(0, Color("92784b"))
	tint.set_color(1, Color("824b39"))
	tint.add_point(0.5, Color("756138"))
	leaves.color_initial_ramp = tint
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.1, Color(1, 1, 1, 1))
	fade.add_point(0.85, Color(1, 1, 1, 1))
	leaves.color_ramp = fade
	amb.add_child(leaves)

	var dust := CPUParticles2D.new()
	dust.name = "Dust"
	dust.texture = load(PROP_ART + "fx_dust.png")
	dust.amount = 30
	dust.lifetime = 7.0
	dust.preprocess = 7.0
	dust.local_coords = false
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(340, 200)
	dust.direction = Vector2(1.0, -0.3)
	dust.spread = 60.0
	dust.gravity = Vector2.ZERO
	dust.initial_velocity_min = 1.5
	dust.initial_velocity_max = 5.0
	dust.color = Color(0.85, 0.8, 0.65, 0.35)
	var dfade := Gradient.new()
	dfade.set_color(0, Color(1, 1, 1, 0))
	dfade.set_color(1, Color(1, 1, 1, 0))
	dfade.add_point(0.5, Color(1, 1, 1, 1))
	dust.color_ramp = dfade
	amb.add_child(dust)
	return amb


func _build_vignette() -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.name = "Atmosphere"
	layer.layer = 5
	var rect := ColorRect.new()
	rect.name = "Vignette"
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://game/world/vignette.gdshader")
	rect.material = mat
	rect.set_script(load("res://game/world/vignette.gd"))
	layer.add_child(rect)
	return layer


## Invisible walls just outside the map edge.
func _build_bounds() -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = "Bounds"
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	var w := float(MAP_W * T)
	var h := float(MAP_H * T)
	var thick := 32.0
	var rects := [
		Rect2(-thick, -thick, w + thick * 2, thick), # top
		Rect2(-thick, h, w + thick * 2, thick), # bottom
		Rect2(-thick, 0, thick, h), # left
		Rect2(w, 0, thick, h), # right
	]
	for i in rects.size():
		var r: Rect2 = rects[i]
		var shape := RectangleShape2D.new()
		shape.size = r.size
		var col := CollisionShape2D.new()
		col.name = "Edge%d" % i
		col.shape = shape
		col.position = r.get_center()
		body.add_child(col)
	return body


# ---------------------------------------------------------------- main

func _build_main() -> Node:
	var root := Node2D.new()
	root.name = "Main"
	root.set_script(load("res://game/main/main.gd"))
	# Physics interpolation (project setting) only for what moves in the physics step: the Player (and
	# his camera) and the monsters switch it back on. Everything else (tweens, pickups, falling trees,
	# the HUD) is drawn exactly where its code puts it each frame, as before.
	root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var map := (load("res://game/world/test_map.tscn") as PackedScene).instantiate()
	_add(root, map, root)
	_add(root, _build_hud(), root)
	_add(root, _build_music(), root)
	return root


## Background music: day theme through day and dusk, crossfading to the night theme at night.
func _build_music() -> Node:
	var music := Node.new()
	music.name = "Music"
	music.set_script(load("res://game/audio/music.gd"))
	music.process_mode = Node.PROCESS_MODE_ALWAYS # keeps playing while the settings screen pauses the game
	for track: Array in [["Day", MUSIC_DAY], ["Night", MUSIC_NIGHT]]:
		var p := AudioStreamPlayer.new()
		p.name = track[0]
		p.bus = &"Music"
		if ResourceLoader.exists(track[1]):
			p.stream = load(track[1])
		music.add_child(p)
	return music


## Top-left Don't Starve-style clock: segmented dial with the day number, then season and phase.
func _build_hud() -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.name = "HUD"
	layer.layer = 10
	var theme := Theme.new()
	theme.default_font = load("res://assets/fonts/silkscreen.woff2")
	theme.default_font_size = 8

	var margin := MarginContainer.new()
	margin.name = "TopLeft"
	margin.theme = theme
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "top"]:
		margin.add_theme_constant_override("margin_" + side, 6)
	layer.add_child(margin)

	var panel := PanelContainer.new()
	panel.name = "Clock"
	panel.set_script(load("res://game/ui/hud_clock.gd"))
	panel.set("sun", load("res://assets/art/ui/icon_sun.png"))
	panel.set("moon", load("res://assets/art/ui/icon_moon.png"))
	panel.set("horizon", load("res://assets/art/ui/icon_horizon.png"))
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.08, 0.07, 0.06, 0.78)
	box.border_color = Color("554c38")
	box.set_border_width_all(1)
	box.content_margin_left = 3
	box.content_margin_right = 6
	box.content_margin_top = 3
	box.content_margin_bottom = 3
	box.anti_aliasing = false
	panel.add_theme_stylebox_override("panel", box)
	margin.add_child(panel)

	var row := HBoxContainer.new()
	row.name = "Row"
	row.add_theme_constant_override("separation", 5)
	panel.add_child(row)

	var dial := TextureRect.new()
	dial.name = "Dial"
	dial.custom_minimum_size = Vector2(39, 39)
	dial.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	dial.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(dial)
	var day_num := Label.new()
	day_num.name = "DayNumber"
	day_num.text = "1"
	day_num.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	day_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	day_num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	day_num.add_theme_color_override("font_color", Color("e8dcc0"))
	dial.add_child(day_num)

	var info := VBoxContainer.new()
	info.name = "Info"
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 2)
	row.add_child(info)
	var season := Label.new()
	season.name = "Season"
	season.text = "AUTUMN"
	info.add_child(season)
	var phase_row := HBoxContainer.new()
	phase_row.name = "PhaseRow"
	phase_row.add_theme_constant_override("separation", 3)
	info.add_child(phase_row)
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.custom_minimum_size = Vector2(11, 11)
	phase_row.add_child(icon)
	var phase := Label.new()
	phase.name = "Phase"
	phase.text = "DAY"
	phase_row.add_child(phase)
	# Weather now, and the forecast (the dial also marks when it arrives).
	var weather_row := HBoxContainer.new()
	weather_row.name = "WeatherRow"
	weather_row.add_theme_constant_override("separation", 3)
	info.add_child(weather_row)
	var weather_icon := TextureRect.new()
	weather_icon.name = "Icon"
	weather_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	weather_icon.custom_minimum_size = Vector2(11, 11)
	weather_row.add_child(weather_icon)
	var weather_name := Label.new()
	weather_name.name = "Name"
	weather_name.text = "CLEAR"
	weather_row.add_child(weather_name)
	var forecast_row := HBoxContainer.new()
	forecast_row.name = "ForecastRow"
	forecast_row.add_theme_constant_override("separation", 3)
	info.add_child(forecast_row)
	var next_label := Label.new()
	next_label.name = "Next"
	next_label.text = "NEXT"
	forecast_row.add_child(next_label)
	var next_icon := TextureRect.new()
	next_icon.name = "Icon"
	next_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	next_icon.custom_minimum_size = Vector2(11, 11)
	forecast_row.add_child(next_icon)
	var next_name := Label.new()
	next_name.name = "Name"
	next_name.text = ""
	forecast_row.add_child(next_name)
	# Hotbar along the bottom, equipment panel (Tab / I) on the left.
	var bottom := MarginContainer.new()
	bottom.name = "Bottom"
	bottom.theme = theme
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.add_theme_constant_override("margin_bottom", 2)
	layer.add_child(bottom)
	var hotbar := Control.new()
	hotbar.name = "Hotbar"
	hotbar.set_script(load("res://game/ui/hotbar.gd"))
	bottom.add_child(hotbar)
	# Potions beside the orbs: health (Q) up-left of the health orb, stamina (E) up-right of the stamina
	# orb; positions from the bottom centre of the screen.
	for flask: Array in [["HealthPotion", 0, false, Vector2(-220, -83)], ["StaminaPotion", 1, true, Vector2(166, -83)]]:
		var slot := Control.new()
		slot.name = flask[0]
		slot.theme = theme
		slot.set_script(load("res://game/ui/potion_slot.gd"))
		slot.set("index", flask[1])
		slot.set("text_right", flask[2])
		var at: Vector2 = flask[3]
		slot.anchor_left = 0.5
		slot.anchor_right = 0.5
		slot.anchor_top = 1.0
		slot.anchor_bottom = 1.0
		slot.offset_left = at.x
		slot.offset_top = at.y
		slot.offset_right = at.x + 54
		slot.offset_bottom = at.y + 40
		layer.add_child(slot)
	# Combat wheel, lower right: the attack in the middle (left click), dash, heavy attack and block around it.
	var corner := MarginContainer.new()
	corner.name = "BottomRight"
	corner.theme = theme
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corner.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	corner.grow_vertical = Control.GROW_DIRECTION_BEGIN
	corner.add_theme_constant_override("margin_right", 4)
	corner.add_theme_constant_override("margin_bottom", 2)
	layer.add_child(corner)
	var wheel := Control.new()
	wheel.name = "SkillWheel"
	wheel.set_script(load("res://game/ui/skill_wheel.gd"))
	corner.add_child(wheel)
	# Minimap, top right (Diablo 4 style).
	var map_margin := MarginContainer.new()
	map_margin.name = "TopRight"
	map_margin.theme = theme
	map_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	map_margin.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	map_margin.add_theme_constant_override("margin_right", 6)
	map_margin.add_theme_constant_override("margin_top", 6)
	layer.add_child(map_margin)
	var minimap := Control.new()
	minimap.name = "Minimap"
	minimap.set_script(load("res://game/ui/minimap.gd"))
	map_margin.add_child(minimap)
	# The inventory (Tab): craft by hand, gear, bag. It places itself over the hotbar.
	var inventory := Control.new()
	inventory.name = "Inventory"
	inventory.theme = theme
	inventory.set_script(load("res://game/ui/inventory_screen.gd"))
	layer.add_child(inventory)
	# Fishing: the fight meters over the hotbar while a cast is out, and the debug panel (F6).
	var fishing_hud := Control.new()
	fishing_hud.name = "FishingHud"
	fishing_hud.theme = theme
	fishing_hud.set_script(load("res://game/ui/fishing_hud.gd"))
	fishing_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fishing_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(fishing_hud)
	var fishing_debug := PanelContainer.new()
	fishing_debug.name = "FishingDebugPanel"
	fishing_debug.set_script(load("res://game/ui/fishing_debug_panel.gd"))
	fishing_debug.position = Vector2(6, 58)
	layer.add_child(fishing_debug)
	# Full world map (M, or the minimap's corner button); under the settings screen.
	var world_map := Control.new()
	world_map.name = "WorldMap"
	world_map.theme = theme
	world_map.set_script(load("res://game/ui/world_map.gd"))
	world_map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(world_map)
	# Workbench crafting (F at the bench); pauses the game while open.
	var crafting := Control.new()
	crafting.name = "CraftingPanel"
	crafting.theme = theme
	crafting.set_script(load("res://game/ui/crafting_panel.gd"))
	crafting.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	(crafting.get("recipes") as Array).assign(_recipes())
	layer.add_child(crafting)
	# Station panels that float over the bonfire and the charcoal kiln (click them or F); don't pause.
	for station: Array in [["FirePanel", "fire_panel"], ["KilnPanel", "kiln_panel"]]:
		var station_panel := Control.new()
		station_panel.name = station[0]
		station_panel.theme = theme
		station_panel.set_script(load("res://game/ui/%s.gd" % station[1]))
		layer.add_child(station_panel)
	# Settings screen (Esc), over everything; pauses the game while open.
	var settings := Control.new()
	settings.name = "SettingsMenu"
	settings.theme = theme
	settings.set_script(load("res://game/ui/settings_menu.gd"))
	settings.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(settings)
	return layer


# ---------------------------------------------------------------- helpers

func _add(parent: Node, child: Node, owner_node: Node) -> void:
	parent.add_child(child)
	child.owner = owner_node
	# Children created in code (not from a scene file) belong to the saved scene too.
	if child.scene_file_path.is_empty():
		for c in child.get_children():
			_own(c, owner_node)


func _own(node: Node, owner_node: Node) -> void:
	node.owner = owner_node
	for c in node.get_children():
		_own(c, owner_node)


func _save(res: Resource, path: String) -> void:
	var err := ResourceSaver.save(res, path)
	print("%s -> %s" % [path, error_string(err)])
	res.take_over_path(path)


func _save_scene(root: Node, path: String) -> void:
	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, path)
	print("%s -> %s" % [path, error_string(err)])
	packed.take_over_path(path)
	root.free()
