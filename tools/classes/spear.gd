extends RefCounted
## The Spear (docs/weapons.md): a fight about one step. Who has the right distance wins. Read by tools/weapon_classes_builder.gd.

const ID := "spear"
const PRE := "spear"
const NOUN := "Spear"
const CLASS := {"against_hunters": 0.6, "skills_harm": 1.6, "blows_harm": 1.0, "display_name": "Spear", "identity": "Long and exact: keep them at the point.",
	"strengths": ["Reaches farther than any other blade", "The point hurts most", "Stops those who run at you"], "weaknesses": ["Weaker when foes get past the point", "You strike in one line only"],
	"aims": {&"damage": 3, &"speed": 3, &"defense": 2, &"mobility": 3, &"reach": 4, &"control": 4},
	"two_handed": true, "weapon_guard": true, "combo_length": 3, "combo_grace": 0.55, "block_reduction": 0.55, "block_arc": 52.0, "shield_strength": 30.0, "shield_break_seconds": 5.0,
	"shield_regen": 8.0, "block_poise_damage": 6.0, "block_move_scale": 0.35, "combat_speed_forward": 0.95, "combat_speed_strafe": 0.95, "combat_speed_back": 0.95}
const CHAINS := {&"light": ["spear_jab_1", "spear_jab_2", "spear_jab_3"], &"heavy": ["spear_swing", "spear_butt", "spear_jab_3"]}
const ITEM := {"base_damage": 8.5, "element": &"pierce", "stow": &"back"}
const JAB := {"sound": &"skill_thrust", "shape": 1, "reach": 54.0, "width": 6.0, "tip_from": 32.0, "tip_scale": 1.2, "hit_frames": [4], "move_frames": Vector2i(3, 4), "buffer_from_frame": 3, "cancel_from_frame": 6, "trail_frames": Vector2i(3, 5),
	"trail_inner": 0.6, "trail_seconds": 0.1, "armor_sparks": true}
const SWING := {"sound": &"skill_slash", "damage_split": {&"slash": 1.0}, "hit_frames": [3, 4, 5], "swept": true, "reach": 46.0, "arc_degrees": 85.0, "move_frames": Vector2i(3, 5), "buffer_from_frame": 4, "cancel_from_frame": 7, "trail_frames": Vector2i(3, 6),
	"trail_inner": 0.6, "trail_seconds": 0.11, "armor_sparks": true}

const BLOWS := {
	"spear_jab_1": {"like": "JAB", "display_name": "Jab", "description": "Out and back. The point hurts more than the shaft.", "lasts": 0.46, "damage_scale": 1.35, "poise_damage": 11.0, "stagger_power": 1.3, "knockback": 60.0, "move_distance": 5.0, "hitstop": 0.05, "camera_shake": 0.8},
	"spear_jab_2": {"like": "JAB", "display_name": "High Jab", "description": "At once again, higher.", "lasts": 0.46, "damage_scale": 1.35, "poise_damage": 11.0, "stagger_power": 1.3, "knockback": 60.0, "move_distance": 5.0, "hitstop": 0.05, "camera_shake": 0.8},
	"spear_jab_3": {"like": "JAB", "display_name": "Long Thrust", "description": "With a long step behind it. It pushes them back to where you want them.", "lasts": 0.74, "damage_scale": 2.2, "poise_damage": 24.0, "stagger_power": 1.9, "armor_penetration": 0.2, "knockback": 150.0, "reach": 60.0,
		"tip_from": 36.0, "move_distance": 12.0, "hitstop": 0.08, "camera_shake": 1.6},
	"spear_swing": {"like": "SWING", "display_name": "Swing", "description": "Round before you, to keep them off.", "input": &"heavy", "lasts": 0.62, "damage_scale": 1.4, "poise_damage": 20.0, "stagger_power": 1.7, "knockback": 150.0, "move_distance": 4.0, "hitstop": 0.07, "camera_shake": 1.4},
	"spear_butt": {"like": "SWING", "display_name": "Back Swing", "description": "And back again.", "input": &"heavy", "lasts": 0.58, "damage_scale": 1.4, "poise_damage": 20.0, "stagger_power": 1.7, "knockback": 150.0, "move_distance": 4.0, "hitstop": 0.07, "camera_shake": 1.4},
}

const SKILLS := {
	"piercing_thrust": {"like": "JAB", "rests": 5.0, "mana": 18.0, "display_name": "Piercing Thrust", "callout": "Piercing Thrust!", "description": "One long thrust. If only the point hits, it hurts much more.", "events": {1: [&"weapon"], 2: [&"glint"], 3: [&"whoosh"]}, "lasts": 0.85,
		"damage_scale": 2.5, "tip_scale": 1.35, "tip_from": 34.0, "armor_penetration": 0.3, "poise_damage": 22.0, "stagger_power": 1.9, "knockback": 90.0, "reach": 66.0, "move_distance": 11.0, "show": &"thrust", "show_size": 1.1, "hitstop": 0.09, "camera_shake": 2.0},
	"reaping_sweep": {"like": "SWING", "rests": 7.0, "mana": 22.0, "display_name": "Reaping Sweep", "callout": "Reaping Sweep!", "description": "A wide half circle with the point. It throws everyone back to where you want them.", "events": {1: [&"weapon"], 2: [&"dust"], 3: [&"whoosh"]},
		"hit_frames": [4, 5, 6, 7], "lasts": 0.95, "cancel_from_frame": 9, "buffer_from_frame": 7, "damage_scale": 2.0, "poise_damage": 32.0, "stagger_power": 2.3, "knockback": 240.0, "knock_category": &"throw", "reach": 52.0, "arc_degrees": 115.0,
		"move_distance": 8.0, "move_frames": Vector2i(3, 6), "show": &"arc", "show_size": 0.9, "hitstop": 0.09, "camera_shake": 2.4, "trail_frames": Vector2i(3, 8)},
	"impaling_line": {"like": "JAB", "rests": 9.0, "mana": 28.0, "display_name": "Impaling Line", "callout": "Impaling Line!", "description": "Aim, then go with the spear through the whole row. Each foe behind the first is hurt a little less.", "events": {1: [&"weapon"], 2: [&"glint", &"windup_peak"], 3: [&"whoosh"]},
		"lasts": 1.25, "damage_scale": 3.2, "through_share": 0.82, "tip_scale": 1.0, "armor_penetration": 0.35, "poise_damage": 34.0, "stagger_power": 2.5, "knockback": 120.0, "reach": 84.0, "width": 9.0, "move_distance": 20.0, "show": &"thrust", "show_size": 1.6,
		"hitstop": 0.11, "camera_shake": 3.0},
	"punishing_pike": {"like": "JAB", "rests": 10.0, "mana": 24.0, "display_name": "Punishing Pike", "callout": "Come on, then!", "description": "Crouch and let them come. A foe that runs at you in that moment hurts itself terribly.", "events": {1: [&"weapon"], 2: [&"glint", &"windup_peak"], 3: [&"whoosh"]},
		"lasts": 1.15, "damage_scale": 2.5, "coming_scale": 1.9, "tip_scale": 1.0, "interrupt_poise_bonus": 0.8, "poise_damage": 40.0, "stagger_power": 3.0, "knockback": 190.0, "knock_category": &"throw", "reach": 64.0, "width": 9.0, "move_distance": 9.0,
		"show": &"thrust", "show_size": 1.3, "hitstop": 0.11, "camera_shake": 2.8},
	"lancers_advance": {"rests": 8.0, "mana": 14.0, "display_name": "Lancer's Advance", "description": "Two quick steps forward, the point before you.", "events": {1: [&"weapon", &"whoosh"]}, "hit_frames": [], "damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0,
		"move_distance": 50.0, "move_frames": Vector2i(2, 4), "lasts": 0.42, "show": &"rush", "buffer_from_frame": 4, "cancel_from_frame": 5},
	"measured_retreat": {"rests": 8.0, "mana": 14.0, "display_name": "Measured Retreat", "description": "Two quick steps back. The point stays on the foe.", "events": {1: [&"weapon", &"whoosh"]}, "hit_frames": [], "damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0,
		"move_distance": 50.0, "move_angle": 180.0, "move_frames": Vector2i(2, 4), "lasts": 0.42, "show": &"rush", "buffer_from_frame": 4, "cancel_from_frame": 5},
	"brace_position": {"rests": 15.0, "mana": 20.0, "display_name": "Brace Position", "callout": "Hold!", "description": "For six seconds blows from the front can hardly stop you or push you away.", "events": {1: [&"weapon"], 2: [&"give", &"dust"]}, "hit_frames": [],
		"damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0, "lasts": 0.7, "show": &"boon", "buffer_from_frame": 3, "cancel_from_frame": 5,
		"gives": {"id": "braced", "display_name": "Brace Position", "duration": 6.0, "stats": {&"stagger_front": 0.8, &"push_resist": 0.7}, "shows": &"firm"}},
	"reach_discipline": {"rests": 16.0, "mana": 22.0, "display_name": "Reach Discipline", "description": "Hold the spear farther back. For eight seconds your thrusts reach a little farther.", "events": {1: [&"weapon"], 5: [&"give"]}, "hit_frames": [],
		"damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0, "lasts": 0.75, "show": &"boon", "buffer_from_frame": 5, "cancel_from_frame": 6,
		"gives": {"id": "reach", "display_name": "Reach Discipline", "duration": 8.0, "stats": {&"reach": 0.18}, "shows": &"rallied"}},
}

const WEAPONS := {
	"knight": "For boars, they say. It was never only for boars.", "pyre": "Carried at the head of the line, so that the others saw the way.", "furnace": "They used it to stir the iron. The iron stirred back.", "bear": "Cold all the way down the shaft. Keep your gloves on.",
	"storm": "Lightning looks for the highest point. Hold it low.", "beetle": "The jaws close once they are in.", "lion": "The flag is gone. People still step aside.", "dawn": "First light is always a thin line.", "lantern": "It showed the night watch who was coming. Then it stopped him.",
	"grave": "It pulls as well as it pushes.", "raven": "One wing, and a long way to fly.", "thorn": "Long stem, one flower, no mercy.", "ivy": "The shaft grows a hand's width a year. Cut it in autumn.", "mushroom": "They grew on it in one night. It was a wet night.",
	"ossuary": "One back, put in order.", "ram": "He never ran round anything.", "alchemist": "Keep the flask away from your own feet.", "plague": "So the doctor doesn't have to come close.", "toad": "A wide tongue on a long stick.", "deepsea": "It held the gate of a city that is under the sea now.",
	"drowned": "He threw it at the whale. They went down together.", "turtle": "Shell in front, patience behind.", "tide": "It goes out far, and it always comes back.", "pike": "A pike on a pike. The smith laughed for a week.", "jade": "From horseback it takes off a helmet. From a drake, more.",
	"steppe": "The white hair keeps the blood off your hands.", "rootwarden": "It was a fence post, and proud of it.", "slimeguard": "It goes in easily. Getting it back is the work.", "wolfpelt": "Two beasts that never met, on one stick."}
