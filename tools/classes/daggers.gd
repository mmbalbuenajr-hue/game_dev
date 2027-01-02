extends RefCounted
## The two Daggers (docs/weapons.md): in when they look away, out before they look back. Read by tools/weapon_classes_builder.gd.

const ID := "daggers"
const PRE := "dagger"
const NOUN := "Daggers"
const CLASS := {"against_hunters": 0.8, "skills_harm": 1.65, "blows_harm": 1.0, "display_name": "Dual Daggers", "identity": "Two quick blades: in from behind, and gone again.",
	"strengths": ["The fastest of all", "Hard to catch", "Terrible from behind"], "weaknesses": ["Very short", "You can't take many blows", "Hardly shakes a guard"],
	"aims": {&"damage": 2, &"speed": 5, &"defense": 1, &"mobility": 5, &"reach": 1, &"control": 2},
	"two_handed": true, "weapon_guard": true, "combo_length": 3, "combo_grace": 0.45, "block_reduction": 0.45, "block_arc": 50.0, "shield_strength": 18.0, "shield_break_seconds": 5.0,
	"shield_regen": 8.0, "block_poise_damage": 3.0, "block_move_scale": 0.45, "combat_speed_forward": 1.15, "combat_speed_strafe": 1.12, "combat_speed_back": 1.05}
const CHAINS := {&"light": ["dagger_cut_r", "dagger_cut_l", "dagger_scissors"], &"heavy": ["dagger_stab", "dagger_twin", "dagger_twin"]}
const ITEM := {"base_damage": 5.0, "element": &"slash", "pair": true, "stow": &"hip"}
const CUT := {"sound": &"blade_cut", "reach": 25.0, "arc_degrees": 60.0, "move_frames": Vector2i(1, 3), "buffer_from_frame": 1, "cancel_from_frame": 4, "hit_frames": [3], "trail_frames": Vector2i(2, 4), "trail_inner": 0.3, "trail_seconds": 0.1}

const BLOWS := {
	"dagger_cut_r": {"like": "CUT", "display_name": "Right Cut", "description": "Quick, across.", "lasts": 0.27, "damage_scale": 1.6, "poise_damage": 6.0, "stagger_power": 0.9, "knockback": 25.0, "move_distance": 5.0, "hitstop": 0.03},
	"dagger_cut_l": {"like": "CUT", "display_name": "Left Cut", "description": "And back.", "lasts": 0.27, "damage_scale": 1.6, "poise_damage": 6.0, "stagger_power": 0.9, "knockback": 25.0, "move_distance": 5.0, "hitstop": 0.03},
	"dagger_scissors": {"like": "CUT", "display_name": "Scissors", "description": "Both blades at once, from outside in.", "lasts": 0.42, "damage_scale": 2.9, "poise_damage": 12.0, "stagger_power": 1.3, "knockback": 60.0, "move_distance": 8.0, "hitstop": 0.05, "camera_shake": 1.0},
	"dagger_stab": {"like": "CUT", "display_name": "Stab", "description": "Point first. It finds the gaps in armor, and hurts more from behind.", "lasts": 0.42, "damage_scale": 2.4, "damage_split": {&"pierce": 1.0}, "armor_penetration": 0.5, "rear_scale": 1.3, "poise_damage": 8.0,
		"stagger_power": 1.1, "knockback": 30.0, "shape": 1, "reach": 31.0, "width": 6.0, "move_distance": 10.0, "hitstop": 0.05, "camera_shake": 0.8},
	"dagger_twin": {"like": "CUT", "display_name": "Two Fangs", "description": "Both from above. It hurts more from behind.", "lasts": 0.55, "damage_scale": 3.2, "damage_split": {&"pierce": 1.0}, "armor_penetration": 0.3, "rear_scale": 1.3, "poise_damage": 14.0, "stagger_power": 1.5,
		"knockback": 40.0, "arc_degrees": 45.0, "move_distance": 8.0, "hitstop": 0.07, "camera_shake": 1.3},
}

const SKILLS := {
	"crosscut": {"like": "CUT", "rests": 5.0, "mana": 16.0, "display_name": "Crosscut", "callout": "", "max_targets": 1, "description": "Right, left: two cuts that cross in one foe.", "events": {1: [&"weapon"], 2: [&"whoosh"]}, "hit_frames": [3, 6], "lasts": 0.55, "cancel_from_frame": 8,
		"buffer_from_frame": 5, "damage_scale": 1.9, "first_only": true, "poise_damage": 14.0, "stagger_power": 1.4, "knockback": 40.0, "reach": 28.0, "arc_degrees": 65.0, "move_distance": 12.0, "move_frames": Vector2i(1, 6), "show": &"cross", "hitstop": 0.05,
		"camera_shake": 1.2, "trail_frames": Vector2i(2, 7)},
	"tendon_slash": {"like": "CUT", "rests": 7.0, "mana": 18.0, "display_name": "Tendon Slash", "callout": "", "max_targets": 1, "description": "Low, behind the knee. The foe can hardly walk for a few seconds.", "events": {1: [&"weapon"]}, "lasts": 0.62, "damage_scale": 2.5, "poise_damage": 12.0,
		"stagger_power": 1.5, "knockback": 0.0, "status": ["pinned"], "reach": 28.0, "arc_degrees": 55.0, "move_distance": 11.0, "show": &"cross", "hitstop": 0.06, "camera_shake": 1.2},
	"whirling_blades": {"like": "CUT", "rests": 8.0, "mana": 24.0, "display_name": "Whirling Blades", "callout": "Whirling Blades!", "description": "Arms out, and round. Everyone near you is cut up to five times.", "events": {1: [&"weapon"], 2: [&"whoosh"], 5: [&"whoosh"]},
		"hit_frames": [2, 3, 4, 5, 6], "lasts": 0.9, "cancel_from_frame": 9, "buffer_from_frame": 7, "damage_scale": 1.2, "again_share": 0.8, "first_only": true, "poise_damage": 20.0, "stagger_power": 1.6, "knockback": 50.0, "shape": 2, "reach": 30.0,
		"move_distance": 16.0, "move_frames": Vector2i(2, 7), "show": &"spin", "show_size": 0.8, "hitstop": 0.02, "camera_shake": 0.8, "trail_frames": Vector2i(2, 7)},
	"silent_execution": {"like": "CUT", "rests": 12.0, "mana": 34.0, "display_name": "Silent Execution", "callout": "", "description": "One thrust where the life is. From behind it hurts almost twice as much.", "events": {1: [&"weapon"], 2: [&"glint", &"windup_peak"]}, "hit_frames": [4],
		"lasts": 1.05, "cancel_from_frame": 6, "buffer_from_frame": 4, "damage_scale": 4.4, "damage_split": {&"pierce": 1.0}, "rear_scale": 1.8, "armor_penetration": 0.5, "poise_damage": 22.0, "stagger_power": 2.2, "knockback": 30.0, "shape": 1, "reach": 35.0,
		"width": 7.0, "max_targets": 1, "move_distance": 17.0, "move_frames": Vector2i(3, 4), "show": &"thrust", "show_size": 0.9, "hitstop": 0.12, "camera_shake": 2.4, "trail_frames": Vector2i(3, 5)},
	"shadowstep": {"rests": 7.0, "mana": 14.0, "display_name": "Shadowstep", "description": "So fast that only your shadow is seen: to where you walk, or where you point.", "events": {1: [&"weapon", &"whoosh"]}, "hit_frames": [], "damage_scale": 0.0,
		"poise_damage": 0.0, "reach": 0.0, "move_distance": 68.0, "move_by_keys": true, "move_frames": Vector2i(2, 4), "lasts": 0.32, "show": &"rush", "buffer_from_frame": 3, "cancel_from_frame": 5},
	"acrobats_escape": {"rests": 8.0, "mana": 14.0, "display_name": "Acrobat's Escape", "description": "A high leap back, or to where you walk, and you land on your feet.", "events": {1: [&"weapon"], 2: [&"whoosh"], 5: [&"land"]}, "hit_frames": [],
		"damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0, "move_distance": 58.0, "move_angle": 180.0, "move_by_keys": true, "move_frames": Vector2i(2, 4), "lasts": 0.5, "show": &"rush", "buffer_from_frame": 4, "cancel_from_frame": 6},
	"elusive_guard": {"rests": 14.0, "mana": 18.0, "display_name": "Elusive Guard", "description": "The next blow within five seconds only half hits you. You also move faster until then.", "events": {1: [&"weapon"], 3: [&"give"]}, "hit_frames": [],
		"damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0, "lasts": 0.55, "show": &"boon", "buffer_from_frame": 3, "cancel_from_frame": 5,
		"gives": {"id": "elusive", "display_name": "Elusive Guard", "duration": 5.0, "stats": {&"soften_next": 0.55, &"speed": 0.12}, "shows": &"swift"}},
	"assassins_focus": {"rests": 16.0, "mana": 24.0, "display_name": "Assassin's Focus", "description": "Look for the one right spot. Your next attack within five seconds hits much harder.", "events": {1: [&"weapon"], 3: [&"give"]}, "hit_frames": [],
		"damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0, "lasts": 0.6, "show": &"boon", "buffer_from_frame": 3, "cancel_from_frame": 4,
		"gives": {"id": "assassin", "display_name": "Assassin's Focus", "duration": 5.0, "stats": {&"next_blow": 0.5}, "shows": &"vengeance"}},
}

const WEAPONS := {
	"knight": "Every knight has one in his boot. You have two in your hands.", "pyre": "Two flames that never burn the same way.", "furnace": "For scraping the slag out. They do it very well.", "bear": "The bear had twenty of them. He won't miss two.",
	"storm": "First the flash. They never hear the rest.", "beetle": "One jaw in each hand. Close them.", "lion": "Short claws for a big cat.", "dawn": "Fine as the first line of light under a door.", "lantern": "Enough light to find the heart.",
	"grave": "For the grass on small graves.", "raven": "Two feathers he lost on purpose.", "thorn": "A rose has more than one.", "ivy": "They look like leaves. That is the point.", "mushroom": "For picking mushrooms. That is what he told the guard.",
	"ossuary": "Sharpened on each other, every evening.", "ram": "Small horns, same temper.", "alchemist": "One drop on the left one, one on the right. Don't mix them.", "plague": "The doctor has steady hands. So should you.", "toad": "Ugly, wet and quick. Toads are quick, if they have to be.",
	"deepsea": "Snip, snip.", "drowned": "Two pieces of the same old blade. The third is still in someone.", "turtle": "Not what one expects of a turtle.", "tide": "One comes, one goes.", "pike": "Straight out of the jaw.", "jade": "Milk teeth. The drake has grown since then.",
	"steppe": "One for the meat, one for the other man.", "rootwarden": "Splinters of a tree that lightning hit.", "slimeguard": "They bend round corners.", "wolfpelt": "The two long ones in front."}
