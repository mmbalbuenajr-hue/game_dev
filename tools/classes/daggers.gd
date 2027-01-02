extends RefCounted
## The two Daggers (docs/weapons.md): in when they look away, out before they look back. Read by tools/weapon_classes_builder.gd.

const ID := "daggers"
const PRE := "dagger"
const NOUN := "Daggers"
const CLASS := {"against_hunters": 0.8, "skills_harm": 1.0, "blows_harm": 1.0, "display_name": "Dual Daggers", "identity": "Mark them, vanish, and let every mark open at once.",
	"strengths": ["The fastest feet of all", "Gone before they turn round", "A whole horde at one snap"], "weaknesses": ["Very short", "You can't take many blows", "Without marks your blades are small"],
	"aims": {&"damage": 4, &"speed": 5, &"defense": 1, &"mobility": 5, &"reach": 1, &"control": 2},
	"two_handed": true, "weapon_guard": true, "can_block": false, "marks": 5, "strike_move": 0.55, "dash_rest": 1.1, "combo_length": 3, "combo_grace": 0.5, "block_reduction": 0.45, "block_arc": 50.0, "shield_strength": 18.0,
	"shield_break_seconds": 5.0, "shield_regen": 8.0, "block_poise_damage": 3.0, "block_move_scale": 0.45, "combat_speed_forward": 1.42, "combat_speed_strafe": 1.2, "combat_speed_back": 1.1}
const CHAINS := {&"light": ["dagger_cut_r", "dagger_cut_l", "dagger_scissors"], &"heavy": ["dagger_stab", "dagger_twin", "dagger_twin"]}
const ITEM := {"base_damage": 5.0, "element": &"slash", "pair": true, "stow": &"hip"}
const CUT := {"sound": &"blade_cut", "reach": 25.0, "arc_degrees": 60.0, "move_frames": Vector2i(1, 3), "buffer_from_frame": 1, "cancel_from_frame": 4, "hit_frames": [3], "trail_frames": Vector2i(2, 4), "trail_inner": 0.3, "trail_seconds": 0.1}

const BLOWS := {
	"dagger_cut_r": {"like": "CUT", "display_name": "Hook", "description": "From behind his back, across. Every cut leaves a mark.", "lasts": 0.2, "damage_scale": 1.25, "poise_damage": 5.0, "stagger_power": 0.9, "knockback": 15.0, "move_distance": 7.0, "hitstop": 0.025},
	"dagger_cut_l": {"like": "CUT", "display_name": "Back Hook", "description": "And out of the same turn with the other hand.", "lasts": 0.2, "damage_scale": 1.25, "poise_damage": 5.0, "stagger_power": 0.9, "knockback": 15.0, "move_distance": 7.0, "hitstop": 0.025},
	"dagger_scissors": {"like": "CUT", "display_name": "Full Turn", "description": "Once round, both blades out, and everyone near you is cut.", "hit_frames": [4], "lasts": 0.36, "cancel_from_frame": 6, "buffer_from_frame": 3, "damage_scale": 1.9, "poise_damage": 10.0, "stagger_power": 1.3, "knockback": 40.0,
		"shape": 2, "reach": 27.0, "move_distance": 10.0, "move_frames": Vector2i(1, 4), "hitstop": 0.04, "camera_shake": 0.9, "trail_frames": Vector2i(2, 5)},
	"dagger_stab": {"like": "CUT", "display_name": "Two Fangs", "description": "A hop, and both points come down. Two marks.", "hit_frames": [3], "leaves": 2, "lasts": 0.36, "damage_scale": 2.2, "damage_split": {&"pierce": 1.0}, "armor_penetration": 0.4, "rear_scale": 1.3, "poise_damage": 9.0,
		"stagger_power": 1.2, "knockback": 10.0, "reach": 27.0, "arc_degrees": 50.0, "move_distance": 16.0, "hitstop": 0.05, "camera_shake": 1.0},
	"dagger_twin": {"like": "CUT", "display_name": "Tear", "description": "And out again to both sides. Two more marks.", "hit_frames": [3], "leaves": 2, "lasts": 0.34, "damage_scale": 2.2, "rear_scale": 1.3, "poise_damage": 9.0, "stagger_power": 1.3,
		"knockback": 35.0, "arc_degrees": 70.0, "move_distance": 4.0, "hitstop": 0.05, "camera_shake": 1.1},
}

## What a skill becomes when its key is pressed again.
const AFTER := {
	"ravens_home": {"art": &"dagger/home", "numbers": {"home_share": 1.0, "wide": 9.0}, "display_name": "Come Home", "description": "All your knives fly back to you, through everyone on the way.", "events": {1: [&"art"]}, "hit_frames": [], "leaves": 1,
		"lasts": 0.3, "damage_scale": 1.5, "poise_damage": 6.0, "stagger_power": 1.1, "knockback": 0.0, "reach": 0.0, "show": &"art", "buffer_from_frame": 2, "cancel_from_frame": 4},
	"trade_places": {"art": &"dagger/trade", "numbers": {"round": 34.0}, "display_name": "Trade Places", "description": "You are where your shadow stood, and it is where you were. Foes there are slow for a moment.", "events": {1: [&"art"]}, "hit_frames": [],
		"lasts": 0.2, "damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0, "show": &"art", "buffer_from_frame": 1, "cancel_from_frame": 3},
}

const SKILLS := {
	"seven_ravens": {"art": &"dagger/ravens", "numbers": {"knives": 7, "spread": 72.0, "far": 150.0, "stay": 6.0}, "next": "ravens_home", "next_for": 6.0, "rests": 6.0, "mana": 20.0, "display_name": "Seven Ravens", "description": "Throw seven knives. They stick where they land. Press the key again and they all fly home, through everyone.",
		"events": {1: [&"art"]}, "hit_frames": [], "lasts": 0.3, "damage_scale": 1.6, "poise_damage": 6.0, "stagger_power": 1.2, "knockback": 10.0, "reach": 0.0, "show": &"art", "buffer_from_frame": 3, "cancel_from_frame": 4},
	"between_heartbeats": {"hunters_harm": 0.55, "art": &"dagger/heartbeats", "numbers": {"cuts": 8, "cuts_alone": 5, "range": 120.0, "round": 78.0, "beat": 0.05, "silence": 0.13, "alone": 0.9}, "place_range": 120.0, "rests": 9.0, "mana": 30.0, "display_name": "Between Heartbeats",
		"description": "You are gone. A cut runs from foe to foe, eight of them, and nobody feels a thing. Then all of them do.", "events": {1: [&"art"]}, "hit_frames": [], "lasts": 0.72, "damage_scale": 2.7, "poise_damage": 12.0, "stagger_power": 1.8, "knockback": 20.0, "leaves": 2,
		"reach": 0.0, "show": &"art", "buffer_from_frame": 5, "cancel_from_frame": 7},
	"razor_wheel": {"art": &"dagger/wheel", "numbers": {"wide": 17.0, "turn": 0.105, "drags": 190.0}, "rests": 7.0, "mana": 24.0, "display_name": "Razor Wheel", "description": "Head over heels through the middle of them, blades out, like a saw. It takes them along.", "events": {1: [&"art"]},
		"hit_frames": [], "lasts": 0.62, "damage_scale": 1.8, "poise_damage": 14.0, "stagger_power": 1.6, "knockback": 0.0, "reach": 0.0, "move_distance": 118.0, "move_frames": Vector2i(2, 9), "show": &"art", "camera_shake": 1.0, "buffer_from_frame": 7, "cancel_from_frame": 10},
	"last_breath": {"hunters_harm": 0.6, "art": &"dagger/last_breath", "numbers": {"range": 230.0, "round": 70.0, "hush": 0.55, "spill": 30.0, "spill_share": 0.9, "breath": 1.5}, "rests": 11.0, "mana": 32.0, "display_name": "Last Breath",
		"description": "Stand up. Snap your fingers. Every mark you left opens at once. Five on one foe also tear at those beside it. Each one that falls gives you this back sooner.", "events": {1: [&"art"]}, "hit_frames": [], "lasts": 0.66, "damage_scale": 2.4, "poise_damage": 18.0,
		"stagger_power": 2.4, "knockback": 0.0, "leaves": 0, "reach": 0.0, "show": &"art", "can_haste": true, "buffer_from_frame": 4, "cancel_from_frame": 5},
	"shadow_left": {"art": &"dagger/left_behind", "numbers": {"stay": 5.0}, "next": "trade_places", "next_for": 5.0, "rests": 7.0, "mana": 14.0, "display_name": "Shadow Left Behind", "description": "Dash to where you walk, or back. Your shadow stays where you stood. Press the key again to trade places with it.",
		"events": {1: [&"art"]}, "hit_frames": [], "lasts": 0.26, "damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0, "move_distance": 84.0, "move_angle": 180.0, "move_by_keys": true, "move_frames": Vector2i(1, 3), "show": &"art", "buffer_from_frame": 2, "cancel_from_frame": 4},
	"at_your_back": {"art": &"dagger/back", "numbers": {"range": 170.0, "marks": 2}, "place_range": 170.0, "rests": 6.0, "mana": 16.0, "display_name": "At Your Back", "description": "Point at a foe and stand behind it. It gets two marks, and your next attack hurts far more.",
		"events": {1: [&"art"]}, "hit_frames": [], "lasts": 0.26, "damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0, "show": &"art", "buffer_from_frame": 1, "cancel_from_frame": 3,
		"gives": {"id": "behind", "display_name": "At Your Back", "duration": 2.0, "stats": {&"next_blow": 0.6}, "shows": &"none"}},
	"night_jar": {"art": &"dagger/jar", "numbers": {"range": 120.0, "round": 50.0, "stay": 5.0}, "place_range": 120.0, "rests": 15.0, "mana": 22.0, "display_name": "Night in a Jar", "description": "Break a jar full of night. In the smoke nobody can find you, foes are slow, and all you do hurts more.",
		"events": {1: [&"art"]}, "hit_frames": [], "lasts": 0.34, "damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0, "status": ["pinned"], "show": &"art", "buffer_from_frame": 2, "cancel_from_frame": 4,
		"gives": {"id": "in_the_dark", "display_name": "Night in a Jar", "duration": 0.6, "stats": {&"damage_dealt": 0.25, &"speed": 0.15}, "shows": &"none"}},
	"three_of_me": {"art": &"dagger/three", "numbers": {"stay": 8.0, "share": 0.3}, "rests": 18.0, "mana": 26.0, "display_name": "Three of Me", "description": "For eight seconds two shadows stand beside you and strike whatever you strike.",
		"events": {1: [&"art"]}, "hit_frames": [], "lasts": 0.4, "damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0, "show": &"art", "buffer_from_frame": 3, "cancel_from_frame": 5},
}

const WEAPONS := {
	"knight": "Every knight has one in his boot. You have two in your hands.", "pyre": "Two flames that never burn the same way.", "furnace": "For scraping the slag out. They do it very well.", "bear": "The bear had twenty of them. He won't miss two.",
	"storm": "First the flash. They never hear the rest.", "beetle": "One jaw in each hand. Close them.", "lion": "Short claws for a big cat.", "dawn": "Fine as the first line of light under a door.", "lantern": "Enough light to find the heart.",
	"grave": "For the grass on small graves.", "raven": "Two feathers he lost on purpose.", "thorn": "A rose has more than one.", "ivy": "They look like leaves. That is the point.", "mushroom": "For picking mushrooms. That is what he told the guard.",
	"ossuary": "Sharpened on each other, every evening.", "ram": "Small horns, same temper.", "alchemist": "One drop on the left one, one on the right. Don't mix them.", "plague": "The doctor has steady hands. So should you.", "toad": "Ugly, wet and quick. Toads are quick, if they have to be.",
	"deepsea": "Snip, snip.", "drowned": "Two pieces of the same old blade. The third is still in someone.", "turtle": "Not what one expects of a turtle.", "tide": "One comes, one goes.", "pike": "Straight out of the jaw.", "jade": "Milk teeth. The drake has grown since then.",
	"steppe": "One for the meat, one for the other man.", "rootwarden": "Splinters of a tree that lightning hit.", "slimeguard": "They bend round corners.", "wolfpelt": "The two long ones in front."}
