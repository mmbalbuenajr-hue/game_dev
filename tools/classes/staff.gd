extends RefCounted
## The Staff (docs/weapons.md): he says where it will hurt, and when; the art is to have them there. Read by tools/weapon_classes_builder.gd.

const ID := "staff"
const PRE := "staff"
const NOUN := "Staff"
const CLASS := {"against_hunters": 0.62, "skills_harm": 1.35, "blows_harm": 1.0, "display_name": "Staff", "identity": "Magic that needs a moment: think ahead, and choose the ground.",
	"strengths": ["Spells from far away", "Holds and slows many at once", "Shows what the element can do"], "weaknesses": ["A blow can break your spell", "Spells can be seen coming", "Little armor behind it"],
	"aims": {&"damage": 4, &"speed": 2, &"defense": 2, &"mobility": 3, &"reach": 5, &"control": 5},
	"two_handed": true, "weapon_guard": true, "combo_length": 3, "combo_grace": 0.6, "block_reduction": 0.5, "block_arc": 55.0, "shield_strength": 24.0, "shield_break_seconds": 5.0,
	"shield_regen": 7.0, "block_poise_damage": 4.0, "block_move_scale": 0.3, "combat_speed_forward": 0.9, "combat_speed_strafe": 0.9, "combat_speed_back": 0.85}
const CHAINS := {&"light": ["staff_bolt_1", "staff_bolt_2", "staff_bolt_3"], &"heavy": ["staff_sweep", "staff_knock", "staff_knock"]}
const ITEM := {"base_damage": 9.0, "element": &"blunt", "stow": &"back"}
const BOLT := {"delivery": 1, "show": &"bolt", "projectile_speed": 235.0, "projectile_range": 210.0, "reach": 5.0, "hit_frames": [4], "buffer_from_frame": 3, "cancel_from_frame": 6, "hitstop": 0.03, "can_haste": true}

const BLOWS := {
	"staff_bolt_1": {"like": "BOLT", "display_name": "Bolt", "description": "A small bolt of what sleeps in the staff.", "lasts": 0.72, "damage_scale": 1.3, "poise_damage": 9.0, "stagger_power": 1.2, "knockback": 50.0, "sound": &"dash_whoosh"},
	"staff_bolt_2": {"like": "BOLT", "display_name": "Second Bolt", "description": "Another one, from the other side.", "lasts": 0.7, "damage_scale": 1.3, "poise_damage": 9.0, "stagger_power": 1.2, "knockback": 50.0, "sound": &"dash_whoosh"},
	"staff_bolt_3": {"like": "BOLT", "display_name": "Heavy Bolt", "description": "From high over your head: bigger, and it goes through the first foe.", "lasts": 1.0, "damage_scale": 2.0, "poise_damage": 18.0, "stagger_power": 1.7, "knockback": 90.0,
		"projectile_pierce": 1, "show_size": 1.5, "sound": &"dash_whoosh", "camera_shake": 1.0},
	"staff_sweep": {"display_name": "Wooden Sweep", "description": "The staff itself, round before you. It gives you room.", "input": &"heavy", "hit_frames": [3, 4, 5], "swept": true, "lasts": 0.7, "damage_scale": 1.1, "poise_damage": 18.0, "stagger_power": 1.8,
		"knockback": 190.0, "reach": 34.0, "arc_degrees": 95.0, "sound": &"trunk_knock", "trail_frames": Vector2i(3, 6), "trail_inner": 0.5, "buffer_from_frame": 4, "cancel_from_frame": 7, "hitstop": 0.06, "camera_shake": 1.4},
	"staff_knock": {"display_name": "Ground Knock", "description": "Knock on the ground: it breaks out all round you.", "input": &"heavy", "hit_frames": [4], "events": {1: [&"weapon"]}, "lasts": 0.95, "damage_scale": 1.5, "poise_damage": 24.0, "stagger_power": 2.0,
		"knockback": 150.0, "shape": 2, "ahead": 9.0, "reach": 34.0, "show": &"slam", "show_size": 0.95, "sound": &"trunk_knock", "buffer_from_frame": 4, "cancel_from_frame": 6, "hitstop": 0.05, "camera_shake": 1.8},
}

const SKILLS := {
	"arcane_lance": {"like": "BOLT", "rests": 5.0, "mana": 20.0, "display_name": "Arcane Lance", "callout": "Arcane Lance!", "description": "A long spear of magic, straight where you point. It goes through two foes.", "show": &"lance", "events": {1: [&"weapon"], 2: [&"glint"]},
		"lasts": 1.0, "damage_scale": 2.5, "through_share": 0.85, "projectile_pierce": 2, "projectile_speed": 330.0, "projectile_range": 260.0, "poise_damage": 24.0, "stagger_power": 1.9, "knockback": 100.0, "show_size": 1.3,
		"sound": &"skill_thrust", "camera_shake": 1.6},
	"runic_eruption": {"rests": 8.0, "mana": 26.0, "display_name": "Runic Eruption", "callout": "Runic Eruption!", "description": "Draw a ring of runes where you point. A moment later the ground breaks open there. Foes who stay in it are hurt badly.",
		"events": {1: [&"weapon"]}, "hit_frames": [4], "delivery": 3, "show": &"rune", "shape": 2, "reach": 31.0, "place_range": 170.0, "place_delay": 0.7, "lasts": 1.0, "can_haste": true, "damage_scale": 2.7, "poise_damage": 38.0,
		"stagger_power": 2.4, "knockback": 120.0, "sound": &"trunk_knock", "buffer_from_frame": 4, "cancel_from_frame": 6},
	"binding_sigil": {"rests": 10.0, "mana": 26.0, "display_name": "Binding Sigil", "callout": "Binding Sigil!", "description": "A ring that stays for four seconds. It bites everyone inside again and again, and they are slow.",
		"events": {1: [&"weapon"]}, "hit_frames": [6], "delivery": 4, "show": &"sigil", "shape": 2, "reach": 38.0, "place_range": 150.0, "place_delay": 0.35, "zone_duration": 4.0, "zone_tick": 0.5, "lasts": 1.0, "can_haste": true,
		"damage_scale": 0.42, "first_only": true, "poise_damage": 14.0, "stagger_power": 1.2, "knockback": 0.0, "status": ["slowed"], "buffer_from_frame": 6, "cancel_from_frame": 7},
	"astral_descent": {"rests": 14.0, "mana": 42.0, "display_name": "Astral Descent", "callout": "Astral Descent!", "description": "Call something down from the sky. It takes its time, and everybody sees where it will fall; but nothing stands up where it does.",
		"events": {1: [&"weapon"], 3: [&"glint", &"windup_peak"]}, "hit_frames": [5], "delivery": 3, "show": &"descent", "shape": 2, "reach": 36.0, "place_range": 180.0, "place_delay": 0.55, "lasts": 1.9, "can_haste": true,
		"damage_scale": 5.2, "poise_damage": 72.0, "stagger_power": 3.4, "knockback": 170.0, "knock_category": &"throw", "camera_shake": 4.5, "hunters_harm": 0.85, "buffer_from_frame": 6, "cancel_from_frame": 7},
	"rift_step": {"rests": 10.0, "mana": 16.0, "display_name": "Rift Step", "description": "Gone here, there at once: where you walk, or where you point. Not through walls.", "events": {1: [&"weapon"], 3: [&"blink", &"land"]}, "hit_frames": [],
		"damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0, "move_distance": 66.0, "move_by_keys": true, "blink": true, "move_frames": Vector2i(2, 3), "lasts": 0.45, "show": &"rift", "buffer_from_frame": 3, "cancel_from_frame": 4},
	"arcane_drift": {"rests": 9.0, "mana": 15.0, "display_name": "Arcane Drift", "description": "Your feet leave the ground, and you glide to where you walk, or away from where you point.", "events": {1: [&"weapon"], 2: [&"whoosh"]}, "hit_frames": [],
		"damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0, "move_distance": 72.0, "move_angle": 180.0, "move_by_keys": true, "move_frames": Vector2i(2, 4), "lasts": 0.6, "show": &"rush", "buffer_from_frame": 4, "cancel_from_frame": 5},
	"arcane_ward": {"rests": 16.0, "mana": 26.0, "display_name": "Arcane Ward", "callout": "Arcane Ward!", "description": "A shell of light that takes the next blows for you: thirty points of harm, or six seconds.", "events": {1: [&"weapon"], 3: [&"give"]}, "hit_frames": [],
		"damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0, "lasts": 0.75, "show": &"boon", "buffer_from_frame": 3, "cancel_from_frame": 5,
		"gives": {"id": "ward", "display_name": "Arcane Ward", "duration": 6.0, "stats": {&"barrier": 30.0}, "shows": &"ward"}},
	"spellweavers_focus": {"rests": 18.0, "mana": 26.0, "display_name": "Spellweaver's Focus", "description": "Your next three spells are ready much sooner. It is gone after ten seconds.", "events": {1: [&"weapon"], 3: [&"give"]}, "hit_frames": [],
		"damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0, "lasts": 0.8, "show": &"boon", "buffer_from_frame": 3, "cancel_from_frame": 5,
		"gives": {"id": "spellweaver", "display_name": "Spellweaver's Focus", "duration": 10.0, "uses": 3, "stats": {&"haste": 0.45}, "shows": &"rallied"}},
}

const WEAPONS := {
	"knight": "The court wizard's own. He asked for it back, twice.", "pyre": "The basket was for a watch fire. Nobody has put wood on it for years.", "furnace": "Open the little door only if you mean it.", "bear": "The paw will not let go of the ice.",
	"storm": "Don't carry it over open fields.", "beetle": "The amber has been warm since the day it was found.", "lion": "He holds the light between his teeth, very gently.", "dawn": "Hold it up, and the cocks begin to crow.",
	"lantern": "It was made to look for lost people. It found some.", "grave": "It stood on a grave for a hundred years. The light came by itself.", "raven": "It tells you things. Most of them are true.", "thorn": "The rose opens when it smells blood.",
	"ivy": "A branch that said yes.", "mushroom": "It doesn't do magic. It just knows things under the ground.", "ossuary": "There are two skulls on it. They don't agree.", "ram": "An old shepherd's. His flock still follows it.",
	"alchemist": "All his life's work in one flask. He won't say what it is.", "plague": "The smoke keeps the sickness away. Or brings it.", "toad": "The toad isn't carved. It is only patient.", "deepsea": "The pearl shines like the moon seen from below.",
	"drowned": "The light that should have shown him the harbor.", "turtle": "Very old, very calm, and never in a hurry.", "tide": "Twice a day it gets heavier.", "pike": "The river gave it teeth.", "jade": "The little drake on it sleeps with one eye open.",
	"steppe": "Feathers for the wind, hair for the horses, and a stone for the earth.", "rootwarden": "Put it in the ground overnight, and you have to pull hard in the morning.", "slimeguard": "Something moves in there. It looks happy.",
	"wolfpelt": "It howls at the full moon. Put something over it."}
