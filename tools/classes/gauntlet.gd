extends RefCounted
## The Gauntlets (docs/weapons.md): always on them, always moving. Small blows, but they never stop. Read by tools/weapon_classes_builder.gd.

const ID := "gauntlet"
const PRE := "fist"
const NOUN := "Gauntlets"
const CLASS := {"against_hunters": 0.62, "skills_harm": 1.75, "blows_harm": 1.05, "display_name": "Gauntlets", "identity": "Fast fists: stay close, stop their blows, give them no rest.",
	"strengths": ["Very fast", "Stops foes that are about to strike", "Breaks a guard by many small blows"], "weaknesses": ["You have to be very close", "Arrows and spells find you on the way"],
	"aims": {&"damage": 2, &"speed": 5, &"defense": 3, &"mobility": 4, &"reach": 1, &"control": 4},
	"two_handed": true, "weapon_guard": true, "combo_length": 3, "combo_grace": 0.45, "block_reduction": 0.6, "block_arc": 65.0, "shield_strength": 32.0, "shield_break_seconds": 4.0,
	"shield_regen": 12.0, "shield_regen_delay": 1.8, "block_poise_damage": 7.0, "block_move_scale": 0.45, "combat_speed_forward": 1.08, "combat_speed_strafe": 1.04, "combat_speed_back": 1.0}
const CHAINS := {&"light": ["fist_jab", "fist_cross", "fist_hook"], &"heavy": ["fist_body", "fist_hammer", "fist_hammer"]}
const ITEM := {"base_damage": 5.0, "element": &"blunt", "pair": true, "on_fists": true}
const FIST := {"sound": &"charge_hit", "reach": 23.0, "arc_degrees": 48.0, "move_frames": Vector2i(1, 3), "buffer_from_frame": 1, "cancel_from_frame": 5, "hit_frames": [3], "damage_split": {&"blunt": 1.0}}

const BLOWS := {
	"fist_jab": {"like": "FIST", "display_name": "Jab", "description": "The left, straight out.", "lasts": 0.29, "damage_scale": 1.65, "poise_damage": 13.0, "stagger_power": 1.2, "knockback": 40.0, "move_distance": 4.0, "hitstop": 0.04, "camera_shake": 0.6},
	"fist_cross": {"like": "FIST", "display_name": "Cross", "description": "The right, with your hip behind it.", "lasts": 0.34, "damage_scale": 2.0, "poise_damage": 17.0, "stagger_power": 1.5, "knockback": 50.0, "move_distance": 5.0, "hitstop": 0.05, "camera_shake": 0.9},
	"fist_hook": {"like": "FIST", "display_name": "Hook", "description": "Round and short. It hits all who stand close.", "lasts": 0.43, "damage_scale": 2.7, "poise_damage": 28.0, "stagger_power": 1.9, "knockback": 100.0, "arc_degrees": 85.0, "move_distance": 4.0, "hitstop": 0.07,
		"camera_shake": 1.5},
	"fist_body": {"like": "FIST", "display_name": "Body Blow", "description": "Low, into the ribs, where the armor is thin.", "lasts": 0.48, "damage_scale": 2.5, "poise_damage": 24.0, "stagger_power": 1.8, "armor_penetration": 0.4, "knockback": 40.0, "move_distance": 7.0,
		"hitstop": 0.06, "camera_shake": 1.2},
	"fist_hammer": {"like": "FIST", "display_name": "Anvil Blow", "description": "From above, like on an anvil.", "lasts": 0.6, "damage_scale": 3.3, "poise_damage": 40.0, "stagger_power": 2.3, "knockback": 90.0, "move_distance": 7.0, "hitstop": 0.09, "camera_shake": 2.0},
}

const SKILLS := {
	"hammer_fist": {"like": "FIST", "rests": 5.0, "mana": 18.0, "display_name": "Hammer Fist", "callout": "Hammer Fist!", "description": "One step and all of you behind one fist. It shakes a foe's guard, most of all one that is about to strike.",
		"events": {0: [&"weapon"], 1: [&"glint"], 2: [&"whoosh"]}, "lasts": 0.75, "damage_scale": 3.8, "poise_damage": 52.0, "interrupt_poise_bonus": 0.6, "stagger_power": 2.8, "knockback": 180.0, "knock_category": &"throw", "reach": 27.0,
		"arc_degrees": 42.0, "move_distance": 15.0, "show": &"flurry", "show_size": 1.4, "hitstop": 0.11, "camera_shake": 2.8},
	"rising_knuckle": {"like": "FIST", "rests": 7.0, "mana": 20.0, "display_name": "Rising Knuckle", "callout": "Rising Knuckle!", "description": "From your heels up under the chin. It makes foes stagger, and throws small ones into the air.",
		"events": {0: [&"weapon"], 1: [&"dust"], 2: [&"whoosh"]}, "lasts": 0.8, "damage_scale": 3.4, "poise_damage": 40.0, "stagger_power": 3.0, "knockback": 30.0, "launch": 24.0, "crowd_control": &"stun", "cc_duration": 0.35, "reach": 25.0,
		"arc_degrees": 45.0, "move_distance": 9.0, "show": &"rise", "show_size": 0.85, "hitstop": 0.1, "camera_shake": 2.4},
	"cyclone_fists": {"like": "FIST", "rests": 8.0, "mana": 24.0, "display_name": "Cyclone Fists", "callout": "Cyclone Fists!", "description": "Turn with your arms out. Everyone round you is hit up to four times.",
		"events": {0: [&"weapon"], 1: [&"dust"], 2: [&"whoosh"], 4: [&"whoosh"]}, "hit_frames": [2, 3, 5, 6], "lasts": 0.9, "cancel_from_frame": 8, "buffer_from_frame": 6, "damage_scale": 1.5, "again_share": 0.75, "first_only": true, "poise_damage": 34.0,
		"stagger_power": 2.2, "knockback": 120.0, "shape": 2, "reach": 30.0, "move_distance": 14.0, "move_frames": Vector2i(2, 6), "show": &"flurry", "show_size": 1.2, "hitstop": 0.04, "camera_shake": 1.4},
	"hundred_fists": {"like": "FIST", "rests": 12.0, "mana": 34.0, "display_name": "Hundred Fists", "callout": "Hundred Fists!", "description": "Left, right, left, right, faster than they can count; then the last one, and that one hurts. You can't turn away meanwhile.",
		"events": {0: [&"weapon"], 1: [&"glint"]}, "hit_frames": [2, 3, 4, 5, 6, 7, 8, 11], "lasts": 1.6, "cancel_from_frame": 13, "buffer_from_frame": 11, "damage_scale": 0.72, "last_scale": 4.0, "first_only": true, "poise_damage": 44.0,
		"stagger_power": 2.6, "knockback": 20.0, "reach": 27.0, "arc_degrees": 45.0, "move_distance": 20.0, "move_frames": Vector2i(2, 11), "show": &"flurry", "show_size": 1.1, "hitstop": 0.03, "camera_shake": 1.2},
	"rush_step": {"rests": 7.0, "mana": 15.0, "display_name": "Rush Step", "description": "Chin down, and you are there.", "events": {1: [&"weapon", &"whoosh"]}, "hit_frames": [], "damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0,
		"move_distance": 56.0, "move_frames": Vector2i(2, 4), "lasts": 0.36, "show": &"rush", "buffer_from_frame": 3, "cancel_from_frame": 5},
	"slip_step": {"rests": 7.0, "mana": 14.0, "display_name": "Slip Step", "description": "A quick step out of the way: back, or to where you walk. Your fists stay up.", "events": {1: [&"weapon", &"whoosh"]}, "hit_frames": [], "damage_scale": 0.0,
		"poise_damage": 0.0, "reach": 0.0, "move_distance": 42.0, "move_angle": 180.0, "move_by_keys": true, "move_frames": Vector2i(2, 4), "lasts": 0.34, "show": &"rush", "buffer_from_frame": 3, "cancel_from_frame": 5},
	"iron_body": {"rests": 15.0, "mana": 20.0, "display_name": "Iron Body", "callout": "Hit me!", "description": "For five seconds most blows don't stop your fists, and they hurt a little less.", "events": {1: [&"weapon"], 2: [&"give", &"dust"]}, "hit_frames": [],
		"damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0, "lasts": 0.6, "show": &"boon", "buffer_from_frame": 2, "cancel_from_frame": 4,
		"gives": {"id": "iron_body", "display_name": "Iron Body", "duration": 5.0, "stats": {&"stagger": 0.6, &"damage_taken": -0.1}, "shows": &"firm"}},
	"fighting_rhythm": {"rests": 16.0, "mana": 24.0, "display_name": "Fighting Rhythm", "description": "Fist on fist, and you find the beat. For seven seconds your plain blows are a good deal faster.", "events": {1: [&"weapon"], 4: [&"give"]}, "hit_frames": [],
		"damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0, "lasts": 0.65, "show": &"boon", "buffer_from_frame": 4, "cancel_from_frame": 6,
		"gives": {"id": "rhythm", "display_name": "Fighting Rhythm", "duration": 7.0, "stats": {&"blow_haste": 0.25}, "shows": &"rallied"}},
}

const WEAPONS := {
	"knight": "Plain plates, well kept. They have shaken many hands, too.", "pyre": "Small flames come out between the fingers when you make a fist.", "furnace": "Two smith's hammers that learned to close.", "bear": "Somewhere there is a bear that wants them back.",
	"storm": "Clap once, and everybody is awake.", "beetle": "Hard outside, warm inside.", "lion": "Two lions. They roar best together.", "dawn": "Hit someone at night, and it is morning for him.", "lantern": "A light on each arm, so you see whom you hit.",
	"grave": "The chains kept something in. Now they keep you in.", "raven": "Feathers on the outside, claws on the other.", "thorn": "They hurt both ways. Only one way shows.", "ivy": "They grow a little tighter every spring.", "mushroom": "Soft knuckles. It hurts all the same.",
	"ossuary": "Hands over your hands.", "ram": "Everything they know is straight ahead.", "alchemist": "A little venom behind every knuckle.", "plague": "For opening boils. And other things.", "toad": "Wet and heavy. People let go of you quickly.",
	"deepsea": "They close by themselves, and don't like to open.", "drowned": "From the diver who went down to look for him.", "turtle": "Put them together, and you have a house.", "tide": "First the left, then the right, as it always was.",
	"pike": "They bite. That is all they do.", "jade": "Scales that turned aside a king's spear.", "steppe": "Wrapped the way wrestlers do it where the grass has no end.", "rootwarden": "Slow to close, and then nothing opens them.",
	"slimeguard": "Everything you hit makes a funny sound.", "wolfpelt": "Warm in winter. Teeth all year."}
