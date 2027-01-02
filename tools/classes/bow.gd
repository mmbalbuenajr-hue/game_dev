extends RefCounted
## The Bow (docs/weapons.md): far, exact, and helpless when they are on him. Read by tools/weapon_classes_builder.gd.

const ID := "bow"
const PRE := "bow"
const NOUN := "Bow"
const CLASS := {"against_hunters": 0.8, "skills_harm": 1.45, "blows_harm": 1.12, "display_name": "Bow", "identity": "Far and exact: keep your distance, and lead your shots.",
	"strengths": ["Hits from far away", "Quick on your feet", "Arrows that go through a whole row"], "weaknesses": ["Weak when foes are close", "Arrows need time to arrive", "A poor guard"],
	"aims": {&"damage": 3, &"speed": 3, &"defense": 2, &"mobility": 4, &"reach": 5, &"control": 3},
	"two_handed": true, "weapon_guard": true, "combo_length": 3, "combo_grace": 0.6, "block_reduction": 0.45, "block_arc": 50.0, "shield_strength": 20.0, "shield_break_seconds": 5.0,
	"shield_regen": 6.0, "block_poise_damage": 3.0, "block_move_scale": 0.35, "combat_speed_forward": 1.0, "combat_speed_strafe": 1.0, "combat_speed_back": 0.92}
const CHAINS := {&"light": ["bow_quick", "bow_quick", "bow_double"], &"heavy": ["bow_aimed", "bow_aimed", "bow_aimed"]}
const ITEM := {"base_damage": 8.0, "element": &"pierce", "stow": &"back", "bow": true}
const SHOT := {"delivery": 1, "show": &"arrow", "projectile_speed": 330.0, "projectile_range": 260.0, "sound": &"bow_shot", "damage_split": {&"pierce": 1.0}, "armor_sparks": true, "reach": 4.0, "hit_frames": [4],
	"buffer_from_frame": 3, "hitstop": 0.03}

const BLOWS := {
	"bow_quick": {"like": "SHOT", "display_name": "Quick Shot", "description": "One arrow, fast.", "lasts": 0.6, "cancel_from_frame": 6, "damage_scale": 1.3, "poise_damage": 8.0, "stagger_power": 1.1, "knockback": 50.0},
	"bow_double": {"like": "SHOT", "display_name": "Two Arrows", "description": "Two arrows side by side. Up close both can hit the same foe.", "lasts": 0.85, "cancel_from_frame": 6, "damage_scale": 1.0, "again_share": 0.8, "first_only": true,
		"projectile_count": 2, "projectile_spread": 5.0, "poise_damage": 12.0, "stagger_power": 1.3, "knockback": 60.0},
	"bow_aimed": {"like": "SHOT", "display_name": "Aimed Shot", "description": "Draw the bow to your cheek. Slower, but it flies faster and goes deep into armor.", "input": &"heavy", "events": {2: [&"draw"]}, "lasts": 1.25, "cancel_from_frame": 6, "can_haste": true,
		"damage_scale": 2.7, "poise_damage": 20.0, "stagger_power": 1.9, "armor_penetration": 0.35, "knockback": 90.0, "projectile_speed": 430.0, "projectile_range": 320.0, "show_size": 1.2, "camera_shake": 1.2},
}

const SKILLS := {
	"piercing_arrow": {"like": "SHOT", "rests": 6.0, "mana": 20.0, "display_name": "Piercing Arrow", "callout": "Piercing Arrow!", "description": "One hard arrow that goes through everyone in its way. Each foe behind the first is hurt a little less.",
		"events": {1: [&"weapon"], 3: [&"glint"]}, "lasts": 1.05, "cancel_from_frame": 6, "can_haste": true, "damage_scale": 2.5, "through_share": 0.8, "projectile_pierce": 9, "poise_damage": 22.0, "stagger_power": 1.8,
		"armor_penetration": 0.3, "knockback": 70.0, "projectile_speed": 420.0, "projectile_range": 320.0, "show_size": 1.5, "camera_shake": 1.4, "move_distance": 5.0, "move_angle": 180.0, "move_frames": Vector2i(4, 5)},
	"splinter_volley": {"like": "SHOT", "rests": 7.0, "mana": 24.0, "display_name": "Splinter Volley", "callout": "Splinter Volley!", "description": "A fan of seven arrows before you. Good against many. One foe alone isn't hurt by all of them in full.",
		"events": {1: [&"weapon"]}, "lasts": 0.95, "cancel_from_frame": 6, "can_haste": true, "damage_scale": 1.05, "again_share": 0.3, "first_only": true, "projectile_count": 7, "projectile_spread": 9.0, "poise_damage": 16.0,
		"stagger_power": 1.5, "knockback": 90.0, "projectile_range": 165.0, "camera_shake": 1.2},
	"pinning_shot": {"like": "SHOT", "rests": 8.0, "mana": 18.0, "display_name": "Pinning Shot", "callout": "Stay there!", "description": "Low at their feet. The foe you hit is slow for a few seconds.",
		"events": {1: [&"weapon"]}, "lasts": 0.95, "cancel_from_frame": 6, "can_haste": true, "damage_scale": 1.6, "poise_damage": 16.0, "stagger_power": 1.6, "knockback": 10.0, "status": ["pinned"], "projectile_range": 280.0, "show_size": 1.2},
	"deadeye": {"like": "SHOT", "rests": 12.0, "mana": 36.0, "display_name": "Deadeye", "callout": "Deadeye!", "description": "Kneel, draw, hold your breath. One arrow that hits terribly hard. You stand still for a long time before it flies.",
		"events": {1: [&"weapon"], 3: [&"glint", &"windup_peak"]}, "lasts": 2.0, "cancel_from_frame": 6, "damage_scale": 5.2, "poise_damage": 46.0, "stagger_power": 3.0, "armor_penetration": 0.5, "knockback": 150.0,
		"projectile_speed": 560.0, "projectile_range": 400.0, "show_size": 2.0, "hitstop": 0.1, "camera_shake": 3.0, "hunters_harm": 0.85, "move_distance": 8.0, "move_angle": 180.0, "move_frames": Vector2i(4, 5)},
	"vaulting_retreat": {"rests": 8.0, "mana": 15.0, "display_name": "Vaulting Retreat", "description": "A high leap back. Your eyes stay on the foe.", "events": {1: [&"weapon"], 2: [&"whoosh"], 5: [&"land"]}, "hit_frames": [],
		"damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0, "move_distance": 54.0, "move_angle": 180.0, "move_frames": Vector2i(2, 4), "lasts": 0.55, "show": &"rush", "buffer_from_frame": 4, "cancel_from_frame": 6},
	"windstep": {"rests": 10.0, "mana": 15.0, "display_name": "Windstep", "description": "One light step to where you walk, or to the side if you stand.", "events": {1: [&"weapon"], 2: [&"whoosh"]}, "hit_frames": [],
		"damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0, "move_distance": 60.0, "move_angle": 90.0, "move_by_keys": true, "move_frames": Vector2i(2, 4), "lasts": 0.42, "show": &"rush", "buffer_from_frame": 4, "cancel_from_frame": 6},
	"hunters_focus": {"rests": 16.0, "mana": 24.0, "display_name": "Hunter's Focus", "description": "Your next four drawn shots are ready sooner, and your arrows fly faster for eight seconds.", "events": {1: [&"weapon"], 3: [&"give"]},
		"hit_frames": [], "damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0, "lasts": 0.75, "show": &"boon", "buffer_from_frame": 3, "cancel_from_frame": 5,
		"gives": {"id": "focus", "display_name": "Hunter's Focus", "duration": 8.0, "uses": 4, "stats": {&"haste": 0.35, &"shot_speed": 0.3}, "shows": &"rallied"}},
	"trailwise": {"rests": 15.0, "mana": 18.0, "display_name": "Trailwise", "description": "You know where to put your feet. For seven seconds cold, mud and hard blows slow you and push you much less.", "events": {1: [&"weapon"], 3: [&"give"]},
		"hit_frames": [], "damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0, "lasts": 0.75, "show": &"boon", "buffer_from_frame": 3, "cancel_from_frame": 5,
		"gives": {"id": "trailwise", "display_name": "Trailwise", "duration": 7.0, "stats": {&"slow_resist": 0.7, &"push_resist": 0.6, &"speed": 0.1}, "shows": &"swift"}},
}

const WEAPONS := {
	"knight": "Yew from the king's own forest, and a grip worn smooth by a better archer.", "pyre": "The limbs are burnt black inside. They should have broken long ago.", "furnace": "Iron plates and rivets. It takes a smith's arms to bend it.",
	"bear": "Two icicles that don't melt, tied with white fur.", "storm": "It hums when the sky gets dark.", "beetle": "Beetle horn bends, but it never forgets its shape.", "lion": "The lion on the grip looks where you aim.",
	"dawn": "Shoot it at first light, and you can follow the arrow with your eyes.", "lantern": "A small light at each end. It helps to find the arrows again.", "grave": "Two old scythes, back to back.", "raven": "Two wings. It wants to follow the arrow.",
	"thorn": "Rose stems, twisted and dried. Wear gloves.", "ivy": "Leave it in the rain and it grows a new leaf.", "mushroom": "Soft to hold, and it smells of the forest floor.", "ossuary": "Ribs bend better than one would think.",
	"ram": "Two horns of the same old ram, still angry.", "alchemist": "A drop for every arrow. Don't shake it.", "plague": "Thin and black. One hears nothing when it lets go.", "toad": "It croaks a little when you draw it.",
	"deepsea": "The arms of something that lived deep down. They still pull.", "drowned": "Driftwood from his ship. It always points to the sea.", "turtle": "Plates of shell. Slow to bend, hard to break.", "tide": "Two waves, and your arrow between them.",
	"pike": "Teeth down both limbs. Mind your fingers.", "jade": "Young drake wings. In strong wind hold on tight.", "steppe": "Made for a rider: short, hard and quick.", "rootwarden": "The tree gave this branch by itself.",
	"slimeguard": "It stretches very far. Where the arrow goes is another matter.", "wolfpelt": "Hunts in silence, like the one it was made from."}
