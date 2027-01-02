extends RefCounted
## The Battleaxe (docs/weapons.md): keeps going. The longer the fight, the better it gets. Read by tools/weapon_classes_builder.gd.

const ID := "battleaxe"
const PRE := "axe"
const NOUN := "Battleaxe"
const CLASS := {"against_hunters": 0.56, "skills_harm": 1.4, "blows_harm": 0.97, "display_name": "Battleaxe", "identity": "Blow after blow: open wounds, and don't stop.",
	"strengths": ["Cuts through many", "Wounds that go on bleeding", "Gets stronger in a long fight"], "weaknesses": ["Every blow can be seen coming", "Open after each swing"],
	"aims": {&"damage": 4, &"speed": 2, &"defense": 3, &"mobility": 3, &"reach": 3, &"control": 3},
	"two_handed": true, "weapon_guard": true, "combo_length": 3, "combo_grace": 0.6, "block_reduction": 0.62, "block_arc": 58.0, "shield_strength": 38.0, "shield_break_seconds": 5.0,
	"shield_regen": 8.0, "block_poise_damage": 8.0, "block_move_scale": 0.3, "combat_speed_forward": 0.95, "combat_speed_strafe": 0.9, "combat_speed_back": 0.82}
const CHAINS := {&"light": ["axe_hew_1", "axe_hew_2", "axe_hew_3"], &"heavy": ["axe_chop", "axe_reap", "axe_hew_3"]}
const ITEM := {"base_damage": 11.0, "element": &"slash", "stow": &"back"}
const HEW := {"sound": &"execution", "hit_frames": [3, 4, 5], "swept": true, "reach": 36.0, "arc_degrees": 90.0, "move_frames": Vector2i(3, 5), "buffer_from_frame": 4, "cancel_from_frame": 7, "trail_frames": Vector2i(3, 6), "trail_inner": 0.45, "trail_seconds": 0.13,
	"armor_sparks": true, "events": {3: [&"whoosh"]}}
const CHOP := {"sound": &"club_slam", "hit_frames": [5], "reach": 37.0, "arc_degrees": 40.0, "move_frames": Vector2i(3, 5), "buffer_from_frame": 5, "cancel_from_frame": 7, "trail_frames": Vector2i(3, 5), "trail_inner": 0.35, "trail_arc": true, "trail_seconds": 0.16,
	"armor_sparks": true}
const WOUND := {"id": "rend", "display_name": "Rend", "kind": 1, "duration": 6.0, "strength": 1.9, "max_stacks": 2, "refresh": 1, "tick_interval": 1.0, "damage_type": &"slash", "look": &"blood"}

const BLOWS := {
	"axe_hew_1": {"like": "HEW", "display_name": "Hew", "description": "From your shoulder down across, through all of them.", "lasts": 0.7, "damage_scale": 1.75, "poise_damage": 23.0, "stagger_power": 1.8, "knockback": 90.0, "move_distance": 8.0, "hitstop": 0.08, "camera_shake": 1.9},
	"axe_hew_2": {"like": "HEW", "display_name": "Back Hew", "description": "Torn up again from below.", "lasts": 0.68, "damage_scale": 1.75, "poise_damage": 23.0, "stagger_power": 1.8, "knockback": 90.0, "move_distance": 8.0, "hitstop": 0.08, "camera_shake": 1.9},
	"axe_hew_3": {"like": "CHOP", "display_name": "Leaping Hew", "description": "Once over your head and down with a hop. It bites into armor.", "lasts": 0.95, "damage_scale": 2.6, "poise_damage": 38.0, "stagger_power": 2.3, "armor_penetration": 0.35, "knockback": 90.0, "move_distance": 15.0, "hitstop": 0.11,
		"camera_shake": 2.8, "events": {3: [&"whoosh"]}},
	"axe_chop": {"like": "CHOP", "display_name": "Chop", "description": "Like wood. It bites into armor.", "input": &"heavy", "lasts": 0.9, "damage_scale": 2.4, "poise_damage": 32.0, "stagger_power": 2.1, "armor_penetration": 0.4, "knockback": 70.0, "move_distance": 8.0, "hitstop": 0.1,
		"camera_shake": 2.4, "events": {3: [&"whoosh"]}},
	"axe_reap": {"like": "HEW", "display_name": "Low Reap", "description": "Flat over the ground, wide and low.", "input": &"heavy", "lasts": 0.8, "damage_scale": 1.9, "poise_damage": 26.0, "stagger_power": 1.9, "knockback": 110.0, "arc_degrees": 105.0, "move_distance": 7.0, "hitstop": 0.08,
		"camera_shake": 2.0},
}

const SKILLS := {
	"hooking_hew": {"like": "CHOP", "rests": 6.0, "mana": 19.0, "display_name": "Hooking Hew", "callout": "Come here!", "description": "Hook the axe behind them and pull. Foes that aren't too heavy land right before you.", "events": {1: [&"weapon"], 3: [&"whoosh"]}, "hit_frames": [4],
		"lasts": 0.95, "cancel_from_frame": 8, "buffer_from_frame": 6, "damage_scale": 1.9, "poise_damage": 26.0, "stagger_power": 2.2, "knockback": 0.0, "draws": 260.0, "reach": 47.0, "arc_degrees": 38.0, "move_distance": 6.0, "move_frames": Vector2i(3, 4),
		"show": &"arc", "show_size": 0.8, "hitstop": 0.08, "camera_shake": 2.0, "trail_frames": Vector2i(3, 7)},
	"rend": {"like": "HEW", "rests": 7.0, "mana": 20.0, "display_name": "Rend", "callout": "Rend!", "description": "Draw the whole edge through them. The wound bleeds for six seconds. A second one makes it worse, a third one doesn't.", "events": {1: [&"weapon"], 2: [&"glint"], 3: [&"whoosh"]},
		"lasts": 0.9, "damage_scale": 1.7, "poise_damage": 24.0, "stagger_power": 2.0, "knockback": 50.0, "status": [WOUND], "reach": 38.0, "arc_degrees": 80.0, "move_distance": 10.0, "show": &"arc", "show_size": 0.85, "hitstop": 0.09, "camera_shake": 2.2},
	"reapers_arc": {"like": "HEW", "rests": 8.0, "mana": 25.0, "display_name": "Reaper's Arc", "callout": "Reaper's Arc!", "description": "The axe flies out as far as the haft is long and goes through everyone before you.", "events": {1: [&"weapon"], 2: [&"dust", &"glint"], 3: [&"whoosh"]},
		"hit_frames": [4, 5, 6, 7], "lasts": 1.05, "cancel_from_frame": 9, "buffer_from_frame": 7, "damage_scale": 2.2, "poise_damage": 36.0, "stagger_power": 2.4, "knockback": 120.0, "reach": 41.0, "arc_degrees": 115.0, "move_distance": 12.0,
		"move_frames": Vector2i(3, 6), "show": &"arc", "show_size": 1.1, "hitstop": 0.09, "camera_shake": 2.8, "trail_frames": Vector2i(3, 8)},
	"headsmans_fall": {"like": "CHOP", "rests": 12.0, "mana": 36.0, "display_name": "Headsman's Fall", "callout": "Headsman's Fall!", "description": "High, still for a breath, and down. It hits much harder if the foe bleeds from your Rend.", "events": {1: [&"weapon"], 2: [&"glint", &"windup_peak"], 3: [&"whoosh"]},
		"lasts": 1.5, "damage_scale": 3.5, "if_status": &"rend", "status_scale": 1.4, "armor_penetration": 0.35, "poise_damage": 54.0, "stagger_power": 3.0, "knockback": 90.0, "reach": 40.0, "move_distance": 17.0, "show": &"heavy", "show_size": 0.9, "hitstop": 0.14,
		"camera_shake": 4.0},
	"warstride": {"rests": 9.0, "mana": 15.0, "display_name": "Warstride", "description": "Head down and forward. It does no harm.", "events": {1: [&"weapon"], 2: [&"whoosh"], 5: [&"land"]}, "hit_frames": [], "damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0,
		"move_distance": 60.0, "move_frames": Vector2i(2, 4), "lasts": 0.5, "show": &"rush", "buffer_from_frame": 4, "cancel_from_frame": 6},
	"reavers_pivot": {"rests": 9.0, "mana": 15.0, "display_name": "Reaver's Pivot", "description": "Swing round with the axe and stand beside them, or where you walk.", "events": {1: [&"weapon"], 2: [&"whoosh"], 5: [&"step"]}, "hit_frames": [], "damage_scale": 0.0,
		"poise_damage": 0.0, "reach": 0.0, "move_distance": 48.0, "move_angle": -48.0, "move_by_keys": true, "move_frames": Vector2i(1, 4), "lasts": 0.5, "show": &"rush", "buffer_from_frame": 4, "cancel_from_frame": 6},
	"berserkers_resolve": {"rests": 16.0, "mana": 24.0, "display_name": "Berserker's Resolve", "callout": "Raaah!", "description": "For six seconds blows hurt you less, and many of them don't stop you.", "events": {1: [&"weapon"], 4: [&"give", &"dust"]}, "hit_frames": [],
		"damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0, "lasts": 0.8, "show": &"boon", "buffer_from_frame": 4, "cancel_from_frame": 6,
		"gives": {"id": "berserk", "display_name": "Berserker's Resolve", "duration": 6.0, "stats": {&"damage_taken": -0.18, &"stagger": 0.45}, "shows": &"firm"}},
	"battle_temper": {"rests": 18.0, "mana": 24.0, "display_name": "Battle Temper", "description": "For nine seconds every attack that hits makes the next ones a little harder, up to five times.", "events": {1: [&"weapon"], 3: [&"step"], 5: [&"give"]}, "hit_frames": [],
		"damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0, "lasts": 0.7, "show": &"boon", "buffer_from_frame": 4, "cancel_from_frame": 6,
		"gives": {"id": "temper", "display_name": "Battle Temper", "duration": 9.0, "stats": {&"temper": 1.0}, "shows": &"vengeance"}},
}

const WEAPONS := {
	"knight": "For gates, they said. The gate was open, so he used it on the rest.", "pyre": "It cut the wood for the fire they put him on.", "furnace": "Too heavy to lift, until you are angry.", "bear": "The paw swings it as much as you do.", "storm": "It falls like thunder, only the other way round.",
	"beetle": "It closes on things.", "lion": "He bites into the blade so that nobody else can.", "dawn": "A piece of the sun, cut off at the horizon.", "lantern": "The executioner worked at night. He liked to see what he did.", "grave": "There is a cross cut out of it, so that it can be forgiven.",
	"raven": "It comes down out of the sky, and it knows where.", "thorn": "Two sides, both of them bad.", "ivy": "An axe out of wood. The trees find it funny.", "mushroom": "It spreads.", "ossuary": "The shoulder of a giant. He swung an axe himself.", "ram": "Head first, as always.",
	"alchemist": "It leaks a little. Aim away from friends.", "plague": "When the small knives no longer help.", "toad": "Jumps, lands, sits there.", "deepsea": "It held on to the rope even when the rope was cut.", "drowned": "His anchor. This time it holds.", "turtle": "Half a shell. The other half is the shield.",
	"tide": "It rises, it stands, it falls.", "pike": "Open wide.", "jade": "It fans you on the way up.", "steppe": "A long beard and a short temper.", "rootwarden": "It doesn't cut trees. Ask it, and it says no.", "slimeguard": "A good half of it stays in the wound.", "wolfpelt": "He watches both edges."}
