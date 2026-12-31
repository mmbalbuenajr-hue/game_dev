extends SceneTree
## Puts Sword & Shield's skills 5 to 10 into the game (docs/combat.md "Skills 5 to 10"): the clips' timing, his hands and blade in the skeleton, the
## attacks, what they give (boons), their twelve element forms and what the element does, and their places in the class. Run tools/make_skill_moves.py,
## tools/make_skeleton.py <clips> and tools/make_moves.py first, then an import. The clips have no pictures (CharacterRig draws him): their frames hold
## the guard's first picture. Data files that exist are kept (designer edits); `-- again` makes them all anew.
##   godot --headless --path . --script res://tools/skills_builder.gd [-- again]

const ROWS := ["south", "south_east", "east", "north_east", "north", "north_west", "west", "south_west"]
const FRAMES := ["res://game/player/peasant_frames.tres", "res://data/player/paperdoll/helmless_frames.tres", "res://data/player/paperdoll/nobody_frames.tres",
	"res://data/player/paperdoll/knight_chest_frames.tres", "res://data/player/paperdoll/knight_legs_frames.tres", "res://data/player/paperdoll/knight_helm_frames.tres"]
const SKELETON := "res://data/player/peasant_skeleton"
const CLASS := "res://data/weapon_classes/sword_shield.tres"
const TIMES := "res://data/player/skill_clips.json"
const ORDER: Array[StringName] = [&"fire", &"frost", &"lightning", &"earth", &"holy", &"dark", &"blood", &"nature", &"wind", &"bone", &"poison", &"water"]
## The status an element's blows bring
const BRINGS := {&"fire": "burning", &"frost": "chilled", &"lightning": "shocked", &"earth": "off_balance", &"holy": "", &"dark": "cursed", &"blood": "deep_wound",
	&"nature": "held", &"wind": "windswept", &"bone": "splintered", &"poison": "poisoned", &"water": "soaked"}
const RESTS := {"charge": 7.0, "pin": 5.0, "bulwark": 10.0, "execution": 12.0, "guard": 9.0, "rally": 15.0}

## The six as they are with plain steel. (P = the sword, S = the shield supplies the harm.)
const PLAIN := {
	"charge": {"id": "shield_charge", "display_name": "Shield Charge", "source": 1, "callout": "Shield Charge!", "animation": &"shield_charge", "speed_scale": 0.9,
		"description": "Run a short way behind your shield and ram everyone in front of you. Weak foes are thrown back, very heavy ones stop you. Blows from the front hurt less while you run.",
		"events": {1: [&"shield_charge"], 3: [&"windup_peak", &"dust"]}, "hit_frames": [], "ram_frames": Vector2i(4, 9), "guard_frames": Vector2i(3, 10), "front_guard": 0.3,
		"damage_scale": 1.2, "damage_split": {&"blunt": 1.0}, "poise_damage": 26.0, "stagger_power": 2.2, "knockback": 230.0, "knock_category": &"throw",
		"shape": 0, "reach": 22.0, "arc_degrees": 70.0, "move_distance": 46.0, "move_frames": Vector2i(4, 11), "buffer_from_frame": 9, "cancel_from_frame": 12, "hitstop": 0.07, "camera_shake": 3.2},
	"pin": {"id": "pinning_thrust", "display_name": "Pinning Thrust", "source": 0, "callout": "Pinning Thrust!", "animation": &"pin_thrust", "speed_scale": 0.925,
		"description": "One quick, straight thrust. It hits only the first foe in line, goes deep, and makes it slow for a short time.",
		"events": {1: [&"pin_thrust"], 3: [&"windup_peak"]}, "hit_frames": [5], "damage_scale": 1.7, "damage_split": {&"pierce": 1.0}, "poise_damage": 9.0, "stagger_power": 0.9,
		"knockback": 20.0, "shape": 1, "reach": 50.0, "width": 6.0, "max_targets": 1, "move_distance": 8.0, "move_frames": Vector2i(4, 5), "buffer_from_frame": 6, "cancel_from_frame": 7,
		"hitstop": 0.07, "camera_shake": 1.4, "armor_sparks": true, "trail_frames": Vector2i(4, 5), "trail_seconds": 0.12},
	"bulwark": {"id": "iron_bulwark", "display_name": "Iron Bulwark", "source": 1, "callout": "Iron Bulwark!", "animation": &"iron_bulwark", "speed_scale": 0.95,
		"description": "Stand like a wall. For 4 seconds everything hurts you less, and light blows no longer stop you. It deals no harm.",
		"events": {1: [&"iron_bulwark"], 4: [&"give"]}, "hit_frames": [], "damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0, "move_distance": 5.0, "move_angle": 180.0, "move_frames": Vector2i(1, 2),
		"buffer_from_frame": 4, "cancel_from_frame": 7},
	"execution": {"id": "execution", "display_name": "Execution", "source": 0, "callout": "Execution!", "animation": &"execution", "speed_scale": 0.85,
		"description": "Leap and bring the sword down with all your weight. Very strong against a foe whose guard is broken. Slow: you stand open before and after it.",
		"events": {1: [&"execution"], 3: [&"windup_peak"]}, "hit_frames": [7], "damage_scale": 2.2, "broken_scale": 3.0, "damage_split": {&"slash": 1.0}, "poise_damage": 16.0, "stagger_power": 2.0,
		"knockback": 110.0, "shape": 0, "reach": 34.0, "arc_degrees": 42.0, "move_distance": 20.0, "move_frames": Vector2i(4, 6), "buffer_from_frame": 9, "cancel_from_frame": 11,
		"hitstop": 0.13, "camera_shake": 4.0, "armor_sparks": true},
	"guard": {"id": "vengeful_guard", "display_name": "Vengeful Guard", "source": 1, "callout": "", "animation": &"vengeful_guard", "speed_scale": 0.64,
		"description": "Raise your shield and wait. If a foe strikes you from the front in that short time, most of the blow is stopped and you cut back at once. If nobody strikes, nothing happens.",
		"events": {1: [&"vengeful_guard"]}, "hit_frames": [], "damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0, "guard_frames": Vector2i(2, 4), "front_guard": 0.75,
		"buffer_from_frame": 4, "cancel_from_frame": 6},
	"rally": {"id": "rallying_blade", "display_name": "Rallying Blade", "source": 0, "callout": "To arms!", "animation": &"rally_blade", "speed_scale": 0.875,
		"description": "Strike your shield and raise your sword. For 6 seconds your blows are stronger, and so are those of every hunter close to you.",
		"events": {1: [&"rally_blade"], 6: [&"give"]}, "hit_frames": [], "damage_scale": 0.0, "poise_damage": 0.0, "reach": 0.0, "gives_radius": 64.0, "move_distance": 4.0, "move_frames": Vector2i(1, 2),
		"buffer_from_frame": 6, "cancel_from_frame": 8},
}
## The cut that answers a blow into the Vengeful Guard.
const COUNTER := {"id": "vengeful_counter", "display_name": "Vengeful Guard", "source": 0, "callout": "Vengeance!", "animation": &"vengeful_counter", "speed_scale": 1.062,
	"events": {0: [&"counter_slash"]}, "hit_frames": [3, 4, 5], "sweep": [30.0, -30.0, -180.0], "guard_frames": Vector2i(0, 5), "front_guard": 0.75, "damage_scale": 1.8, "damage_split": {&"slash": 1.0}, "poise_damage": 30.0,
	"stagger_power": 2.2, "knockback": 120.0, "shape": 0, "reach": 36.0, "arc_degrees": 75.0, "move_distance": 9.0, "move_frames": Vector2i(3, 4), "buffer_from_frame": 6, "cancel_from_frame": 8,
	"hitstop": 0.11, "camera_shake": 2.8, "finisher_sequence": "counter"}

## skill -> element -> [name, words, what the attack has besides, the echo of the element (its `field`) or {}]
const KINDS := {
	"charge": {
		&"fire": ["Fire Charge", "You leave a line of flames behind you. Foes who stand in it burn.", {}, {"zone_tick": 0.4, "zone_duration": 1.2}],
		&"frost": ["Frost Charge", "The ground freezes behind you. Foes on the ice take harm once more and are slowed.", {}, {"zone_tick": 0.6, "zone_duration": 0.6, "damage_scale": 0.3, "poise_damage": 6.0}],
		&"lightning": ["Storm Charge", "From every foe you ram, lightning jumps to another one near it.", {}, {"damage_scale": 0.4, "zone_tick": 0.1, "zone_duration": 0.1}],
		&"earth": ["Stone Charge", "Where you stop, rocks break out of the ground in front of you and knock foes off balance.", {}, {"shape": 0, "arc_degrees": 55.0, "reach": 44.0, "zone_tick": 0.12, "zone_duration": 0.12, "damage_scale": 0.3, "poise_damage": 14.0, "knockback": 60.0}],
		&"holy": ["Sun Charge", "Every foe you ram gives you health. When you stop, sunlight hits those in front of you once more.", {"gives_health": 4.0}, {"shape": 0, "arc_degrees": 60.0, "reach": 40.0, "zone_tick": 0.2, "zone_duration": 0.2}],
		&"dark": ["Shadow Charge", "Your shadow runs after you and rams the same foes again. Cursed foes are hurt more by everything.", {}, {"zone_tick": 0.35, "zone_duration": 0.35, "damage_scale": 0.4, "poise_damage": 8.0, "knockback": 60.0}],
		&"blood": ["Blood Charge", "Foes you ram bleed. A moment later the wounds open again and give you health.", {}, {"shape": 0, "arc_degrees": 80.0, "reach": 54.0, "zone_tick": 0.4, "zone_duration": 0.4, "gives_health": 2.5}],
		&"nature": ["Ivy Charge", "Roots grow on the way you ran and hold everyone who stands there.", {"knockback": 150.0}, {"zone_tick": 0.3, "zone_duration": 0.6, "brings": true}],
		&"wind": ["Gale Charge", "The wind carries you farther. When you stop it runs on and blows foes away.", {"move_distance": 62.0}, {"shape": 0, "arc_degrees": 45.0, "reach": 66.0, "zone_tick": 0.1, "zone_duration": 0.1, "damage_scale": 0.15, "knockback": 200.0}],
		&"bone": ["Bone Charge", "Splinters fly from your shield when you stop. They stick in armor and make it weaker.", {}, {"shape": 0, "arc_degrees": 50.0, "reach": 58.0, "zone_tick": 0.08, "zone_duration": 0.08, "damage_scale": 0.35, "brings": true}],
		&"poison": ["Venom Charge", "You leave a trail of venom. Foes in it are poisoned for a long time.", {}, {"zone_tick": 0.5, "zone_duration": 1.5, "brings": true}],
		&"water": ["Tide Charge", "You ride a wave. When you stop it rolls on, throws foes back and leaves them wet and slow.", {}, {"shape": 0, "arc_degrees": 58.0, "reach": 60.0, "zone_tick": 0.18, "zone_duration": 0.18, "damage_scale": 0.2, "knockback": 190.0, "brings": true}],
	},
	"pin": {
		&"fire": ["Burning Needle", "The blade is so hot that the foe burns from inside. A moment later the fire breaks out.", {}, {"zone_tick": 0.5, "damage_scale": 0.35}],
		&"frost": ["Ice Needle", "Ice spreads from the wound. The foe is slowed much more, and the ice breaks a moment later.", {}, {"zone_tick": 0.7, "damage_scale": 0.25, "poise_damage": 8.0}],
		&"lightning": ["Storm Needle", "The sword in the wound calls the lightning. It strikes that foe from above.", {}, {"zone_tick": 0.28, "damage_scale": 0.45, "poise_damage": 6.0}],
		&"earth": ["Stone Needle", "Rocks close round the foe's legs. It loses its balance and its guard breaks sooner.", {}, {"zone_tick": 0.25, "damage_scale": 0.1, "poise_damage": 16.0}],
		&"holy": ["Sun Needle", "A ray of sunlight falls on the foe you hit and gives you health.", {}, {"zone_tick": 0.3, "damage_scale": 0.15, "gives_health": 7.0}],
		&"dark": ["Shadow Needle", "The shadow pulls the foe to your sword and curses it: everything hurts it more.", {}, {"zone_tick": 0.2, "damage_scale": 0.15, "knockback": 130.0}],
		&"blood": ["Blood Needle", "A deep wound. The foe bleeds, and the thrust gives you some health.", {}, {"zone_tick": 0.4, "damage_scale": 0.15, "gives_health": 5.0}],
		&"nature": ["Thicket Needle", "Vines hold the foe where it stands for a moment. After that it is still slow.", {}, {"zone_tick": 0.6, "damage_scale": 0.15}],
		&"wind": ["Gale Needle", "The wind makes the sword longer. The thrust reaches farther than any other.", {"reach": 72.0, "move_distance": 11.0}, {"zone_tick": 0.2, "damage_scale": 0.15}],
		&"bone": ["Bone Needle", "The point goes through half of the armor, and a splinter stays in it and makes it weaker.", {"armor_penetration": 0.5}, {"zone_tick": 0.3, "damage_scale": 0.15}],
		&"poison": ["Venom Needle", "Venom goes straight into the wound. The foe is poisoned for a long time.", {}, {"zone_tick": 0.6, "damage_scale": 0.1, "brings": true}],
		&"water": ["Tide Needle", "A thin, hard jet of water. The foe is wet and slowed much more.", {}, {"zone_tick": 0.3, "damage_scale": 0.2}],
	},
	"execution": {
		&"fire": ["Burning Verdict", "The ground burns where the sword came down and hurts everyone who stays there.", {}, {"zone_tick": 0.4, "zone_duration": 1.2, "reach": 24.0}],
		&"frost": ["Frozen Verdict", "Ice breaks out round the blow and hits everyone near. Foes are slowed.", {}, {"zone_tick": 0.18, "zone_duration": 0.18, "reach": 30.0, "damage_scale": 0.3}],
		&"lightning": ["Storm Verdict", "The lightning follows the sword down and strikes the same place again.", {}, {"zone_tick": 0.2, "zone_duration": 0.2, "reach": 22.0, "damage_scale": 0.45}],
		&"earth": ["Stone Verdict", "The earth breaks open round the blow. Foes near it lose their balance.", {}, {"zone_tick": 0.12, "zone_duration": 0.12, "reach": 36.0, "damage_scale": 0.2, "poise_damage": 16.0, "knockback": 50.0}],
		&"holy": ["Verdict of the Sun", "Sunlight falls on the place. It hits foes once more and gives you health for each.", {}, {"zone_tick": 0.25, "zone_duration": 0.25, "reach": 28.0, "damage_scale": 0.15, "gives_health": 6.0}],
		&"dark": ["Verdict of the Void", "A dark hole opens under the blow and pulls foes in. They are cursed: everything hurts them more.", {}, {"zone_tick": 0.2, "zone_duration": 0.4, "reach": 40.0, "damage_scale": 0.1, "knockback": 0.0}],
		&"blood": ["Blood Verdict", "The wound is terrible. The foe bleeds, and you get some health back.", {"gives_health": 0.0}, {"zone_tick": 0.3, "zone_duration": 0.3, "reach": 24.0, "damage_scale": 0.2, "gives_health": 8.0}],
		&"nature": ["Verdict of the Woods", "Roots come up round the blow and hold everyone near it.", {}, {"zone_tick": 0.2, "zone_duration": 0.2, "reach": 32.0, "damage_scale": 0.15, "brings": true}],
		&"wind": ["Gale Verdict", "The air you pushed down comes back up and throws the others away from you.", {}, {"zone_tick": 0.12, "zone_duration": 0.12, "reach": 42.0, "damage_scale": 0.12, "knockback": 200.0}],
		&"bone": ["Bone Verdict", "Sharp bones come up round the blow. They go through armor and leave it weaker.", {"armor_penetration": 0.35}, {"zone_tick": 0.22, "zone_duration": 0.22, "reach": 28.0, "damage_scale": 0.35, "armor_penetration": 0.5}],
		&"poison": ["Venom Verdict", "A pool of venom stays where the sword came down. Foes in it are poisoned.", {}, {"zone_tick": 0.5, "zone_duration": 1.5, "reach": 25.0, "brings": true}],
		&"water": ["Tide Verdict", "The blow throws up a ring of water that pushes foes back and slows them.", {}, {"zone_tick": 0.15, "zone_duration": 0.15, "reach": 40.0, "damage_scale": 0.15, "knockback": 140.0, "brings": true}],
	},
	"guard": { # (words for the guard; the rest goes to the counter-attack)
		&"fire": ["Vengeful Flame", "Your answer sets everyone it hits on fire.", {}, {"zone_tick": 0.35, "zone_duration": 0.35, "damage_scale": 0.15}],
		&"frost": ["Vengeful Frost", "Your answer covers foes in ice. They are slowed, and the ice breaks a moment later.", {}, {"zone_tick": 0.45, "zone_duration": 0.45, "damage_scale": 0.25, "poise_damage": 8.0}],
		&"lightning": ["Vengeful Storm", "From every foe your answer hits, lightning jumps to another one.", {}, {"zone_tick": 0.14, "zone_duration": 0.14, "damage_scale": 0.4}],
		&"earth": ["Vengeful Stone", "Your answer breaks the ground. Rock shoots up behind the blade and knocks foes off balance.", {}, {"zone_tick": 0.18, "zone_duration": 0.18, "reach": 50.0, "damage_scale": 0.2, "poise_damage": 12.0}],
		&"holy": ["Vengeful Sun", "Your answer is a bow of sunlight. Each foe it hits gives you back some of the health you lost.", {}, {"zone_tick": 0.2, "zone_duration": 0.2, "damage_scale": 0.15, "gives_health": 6.0}],
		&"dark": ["Vengeful Shadow", "Your answer curses foes: everything hurts them more for a while.", {}, {"zone_tick": 0.3, "zone_duration": 0.3, "damage_scale": 0.3}],
		&"blood": ["Vengeful Blood", "Blood for blood. Foes bleed, and each one you hit gives you health.", {"gives_health": 4.0}, {"zone_tick": 0.4, "zone_duration": 0.4, "gives_health": 2.0}],
		&"nature": ["Vengeful Thorn", "Vines follow your blade and hold every foe it hits.", {}, {"zone_tick": 0.35, "zone_duration": 0.35, "damage_scale": 0.15}],
		&"wind": ["Vengeful Gale", "Your answer is a gust. It hits farther out and throws foes away from you.", {"knockback": 200.0}, {"zone_tick": 0.12, "zone_duration": 0.12, "reach": 60.0, "damage_scale": 0.15, "knockback": 160.0}],
		&"bone": ["Vengeful Bone", "Splinters fly with your answer. They stick in armor and make it weaker.", {"armor_penetration": 0.4}, {"zone_tick": 0.2, "zone_duration": 0.2, "reach": 46.0, "damage_scale": 0.3}],
		&"poison": ["Vengeful Venom", "Your answer leaves venom in every wound.", {}, {"zone_tick": 0.5, "zone_duration": 0.5, "damage_scale": 0.1, "brings": true}],
		&"water": ["Vengeful Tide", "A wave follows your answer, pushes foes back and leaves them wet and slow.", {}, {"zone_tick": 0.2, "zone_duration": 0.2, "reach": 54.0, "damage_scale": 0.2, "knockback": 150.0, "brings": true}],
	},
	# what they give instead of an echo: the boon's own (on top of the plain one's)
	"bulwark": {
		&"fire": ["Bulwark of Embers", "Whoever strikes you begins to burn.", {}, {"answer": "burning"}],
		&"frost": ["Bulwark of Ice", "Whoever strikes you is chilled and becomes slow.", {}, {"answer": "chilled"}],
		&"lightning": ["Bulwark of Storms", "Whoever strikes you gets a shock and is thrown back a little.", {}, {"answer": "shocked", "answer_push": 90.0}],
		&"earth": ["Bulwark of Stone", "You stand as firm as a rock: almost nothing can stop you while it lasts.", {}, {"stats": {&"damage_taken": -0.3, &"stagger": 0.5}, "answer": "off_balance"}],
		&"holy": ["Bulwark of the Sun", "The light heals you slowly while it lasts.", {}, {"stats": {&"damage_taken": -0.3, &"stagger": 0.25, &"heal": 3.0}}],
		&"dark": ["Bulwark of Shadow", "Whoever strikes you is cursed: everything hurts it more.", {}, {"answer": "cursed"}],
		&"blood": ["Bulwark of Blood", "Every blow you take gives you a little health back.", {}, {"stats": {&"damage_taken": -0.3, &"stagger": 0.25, &"heal_struck": 2.5}}],
		&"nature": ["Bulwark of Ivy", "Your strength comes back faster, and you heal a little.", {}, {"stats": {&"damage_taken": -0.3, &"stagger": 0.25, &"heal": 1.5, &"stamina_regen": 8.0}}],
		&"wind": ["Bulwark of Gales", "You move faster, and whoever strikes you is blown back.", {}, {"stats": {&"damage_taken": -0.3, &"stagger": 0.25, &"speed": 0.15}, "answer_push": 170.0}],
		&"bone": ["Bulwark of Bone", "Splinters fly at whoever strikes you and make its armor weaker.", {}, {"answer": "splintered"}],
		&"poison": ["Bulwark of Venom", "Whoever strikes you is poisoned.", {}, {"answer": "poisoned"}],
		&"water": ["Bulwark of the Tide", "Cold and venom are washed off you, and whoever strikes you becomes wet and slow.", {}, {"answer": "soaked", "washes": true}],
	},
	"rally": {
		&"fire": ["Rally of Flame", "Your blows set foes on fire while it lasts.", {}, {"brings": "burning"}],
		&"frost": ["Rally of Frost", "Your blows chill foes and make them slow while it lasts.", {}, {"brings": "chilled"}],
		&"lightning": ["Rally of Storms", "Your blows shock foes while it lasts.", {}, {"brings": "shocked"}],
		&"earth": ["Rally of Stone", "Your blows shake foes much more: their guard breaks sooner.", {}, {"stats": {&"damage_dealt": 0.15, &"poise_dealt": 0.3}}],
		&"holy": ["Rally of the Sun", "It also heals you and your friends slowly.", {}, {"stats": {&"damage_dealt": 0.15, &"poise_dealt": 0.1, &"heal": 2.0}}],
		&"dark": ["Rally of Shadow", "Your blows curse foes: everything hurts them more.", {}, {"stats": {&"damage_dealt": 0.1, &"poise_dealt": 0.1}, "brings": "cursed"}],
		&"blood": ["Rally of Blood", "Every foe you hit gives you a little health.", {}, {"stats": {&"damage_dealt": 0.15, &"poise_dealt": 0.1, &"heal_hit": 1.0}}],
		&"nature": ["Rally of the Woods", "Your strength comes back faster.", {}, {"stats": {&"damage_dealt": 0.15, &"poise_dealt": 0.1, &"stamina_regen": 8.0}}],
		&"wind": ["Rally of Gales", "You and your friends move faster.", {}, {"stats": {&"damage_dealt": 0.15, &"poise_dealt": 0.1, &"speed": 0.15}}],
		&"bone": ["Rally of Bone", "Your blows go through a part of the armor.", {}, {"stats": {&"damage_dealt": 0.15, &"poise_dealt": 0.1, &"armor_pierce": 0.25}}],
		&"poison": ["Rally of Venom", "Your blows poison foes while it lasts.", {}, {"brings": "poisoned"}],
		&"water": ["Rally of the Tide", "Cold and venom are washed off you and your friends. Your blows leave foes wet and slow.", {}, {"brings": "soaked", "washes": true}],
	},
}
const BOONS := {"bulwark": [&"bulwark", "Iron Bulwark", 4.0, {&"damage_taken": -0.3, &"stagger": 0.25}], "rally": [&"rallied", "Rallied", 6.0, {&"damage_dealt": 0.15, &"poise_dealt": 0.1}]}
## The echo's first shape by skill
const ECHO := {"charge": {"shape": 1, "reach": 60.0, "width": 11.0}, "pin": {"shape": 2, "reach": 12.0}, "execution": {"shape": 2, "reach": 26.0}, "guard": {"shape": 0, "reach": 38.0, "arc_degrees": 85.0}}

var again: bool = false


func _initialize() -> void:
	again = "again" in OS.get_cmdline_user_args()
	_clips()
	_skeleton()
	if _wants("res://data/status/pinned.tres"):
		var s := StatusEffectData.new()
		s.id = &"pinned"
		s.display_name = "Pinned"
		s.duration = 2.5
		s.stat = &"speed"
		s.strength = -0.35
		_save(s, "res://data/status/pinned.tres")
	var wc := load(CLASS) as WeaponClass
	var names := PackedStringArray(["HHL", "HHH", "HLH", "HLL"])
	for skill: String in PLAIN:
		names.append(skill)
		wc.skill_rests[skill] = wc.skill_rests.get(skill, RESTS[skill])
		var path := "res://data/attacks/%s.tres" % PLAIN[skill]["id"]
		if _wants(path):
			_save(_plain(skill), path)
		wc.finishers[skill] = load(path)
		for element in ORDER:
			var at := "res://data/attacks/%s_%s.tres" % [PLAIN[skill]["id"], element]
			if _wants(at):
				_form(skill, element, path, at)
			wc.element_finishers["%s/%s" % [element, skill]] = load(at)
	wc.skills = names
	_save(wc, CLASS)
	print("skills built")
	quit()


func _wants(path: String) -> bool:
	return again or not ResourceLoader.exists(path)


func _put(a: Resource, what: Dictionary) -> void:
	for key: String in what:
		var v: Variant = what[key]
		if key == "hit_frames":
			v = PackedInt32Array(v)
		elif key == "sweep":
			v = PackedFloat32Array(v)
		elif v is Dictionary:
			v = (v as Dictionary).duplicate(true)
		a.set(key, v)


func _plain(skill: String) -> AttackData:
	var a := AttackData.new()
	a.input = &"skill"
	a.stamina_cost = 0.0
	a.finisher_sequence = skill
	_put(a, PLAIN[skill])
	if skill == "pin":
		a.status_effects = [load("res://data/status/pinned.tres") as StatusEffectData]
		a.status_amounts = PackedFloat32Array([1.0])
	if BOONS.has(skill):
		a.gives = _boon(skill, &"", {})
	if skill == "guard":
		var path := "res://data/attacks/vengeful_counter.tres"
		if _wants(path):
			var c := AttackData.new()
			c.stamina_cost = 0.0
			_put(c, COUNTER)
			_save(c, path)
		a.counter = load(path)
	return a


func _boon(skill: String, element: StringName, more: Dictionary) -> StatusEffectData:
	var of: Array = BOONS[skill]
	var path := "res://data/status/%s%s.tres" % [of[0], "_" + element if element != &"" else ""]
	if _wants(path):
		var s := StatusEffectData.new()
		s.id = of[0]
		s.display_name = KINDS[skill][element][0] if element != &"" else of[1]
		s.duration = of[2]
		s.stats = (of[3] as Dictionary).duplicate()
		s.look = element
		for key: String in more:
			match key:
				"answer": s.answers = load("res://data/status/%s.tres" % more[key])
				"brings": s.brings = load("res://data/status/%s.tres" % more[key])
				"stats": s.stats = (more[key] as Dictionary).duplicate()
				_: s.set(key, more[key])
		_save(s, path)
	return load(path)


## The same movement and the same use; the element adds its own.
func _form(skill: String, element: StringName, plain: String, path: String) -> void:
	var of: Array = KINDS[skill][element]
	var a := (load(plain) as AttackData).duplicate() as AttackData
	a.id = StringName("%s_%s" % [PLAIN[skill]["id"], element])
	a.display_name = of[0]
	a.description = _words(skill, of[1])
	a.look = element
	if a.callout != "" and skill != "rally":
		a.callout = of[0] + "!"
	if BOONS.has(skill):
		a.gives = _boon(skill, element, of[3])
		_save(a, path)
		return
	var hits := a # who carries what the element does: the blow, or the guard's answer
	var hits_path := ""
	if skill == "guard":
		hits_path = "res://data/attacks/vengeful_counter_%s.tres" % element
		hits = (load("res://data/attacks/vengeful_counter.tres") as AttackData).duplicate() as AttackData
		hits.id = StringName("vengeful_counter_" + element)
		hits.display_name = of[0]
		hits.look = element
	_put(hits, of[2])
	var status: String = BRINGS[element]
	if status != "":
		var list: Array[StatusEffectData] = hits.status_effects.duplicate()
		list.append(load("res://data/status/%s.tres" % status) as StatusEffectData)
		hits.status_effects = list
		var ones := PackedFloat32Array()
		ones.resize(list.size())
		ones.fill(1.0)
		hits.status_amounts = ones
	var echo := AttackData.new()
	echo.id = StringName("%s_echo_%s" % [PLAIN[skill]["id"], element])
	echo.display_name = of[0]
	echo.delivery = AttackData.Delivery.ZONE
	echo.damage_scale = 0.0 # (what the sword and the gear carry of the element, and what the table adds)
	echo.damage_split = {element: 1.0}
	echo.poise_damage = 4.0
	echo.stagger_power = 0.7
	echo.knockback = 0.0
	echo.hitstop = 0.03
	echo.zone_duration = 0.0
	_put(echo, ECHO[skill])
	var more: Dictionary = (of[3] as Dictionary).duplicate()
	if more.erase("brings"):
		echo.status_effects = [load("res://data/status/%s.tres" % status) as StatusEffectData]
		echo.status_amounts = PackedFloat32Array([1.0])
	_put(echo, more)
	var echo_path := "res://data/attacks/%s.tres" % echo.id
	if _wants(echo_path):
		_save(echo, echo_path)
	hits.field = load(echo_path)
	if hits != a:
		if _wants(hits_path):
			_save(hits, hits_path)
		a.counter = load(hits_path)
	_save(a, path)


const FIRST := {"charge": "Run behind your shield and ram everyone in front of you. ", "pin": "One quick thrust at the first foe in line. ",
	"bulwark": "For 4 seconds everything hurts you less. ", "execution": "A leap and one great blow, very strong against a foe whose guard is broken. ",
	"guard": "Wait behind your shield. If a foe strikes you from the front, you cut back at once. ", "rally": "For 6 seconds you and hunters near you strike harder. "}

func _words(skill: String, more: String) -> String:
	return FIRST[skill] + more


func _clips() -> void:
	var times: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TIMES))
	for path: String in FRAMES:
		var frames := load(path) as SpriteFrames
		for clip: String in times["clips"]:
			for row: String in ROWS:
				var anim := "%s_%s" % [clip, row]
				if frames.has_animation(anim):
					frames.remove_animation(anim)
				frames.add_animation(anim)
				frames.set_animation_speed(anim, times["fps"])
				frames.set_animation_loop(anim, false)
				for t: float in times["clips"][clip]:
					frames.add_frame(anim, frames.get_frame_texture("combat_idle_" + row, 0), t)
		_save(frames, path)


func _skeleton() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SKELETON + ".json"))
	var times: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TIMES))
	var skel := load(SKELETON + ".tres") as SkeletonFrames
	for clip: String in times["clips"]:
		for facing: String in ROWS:
			var seq: Array[PackedVector2Array] = []
			for f: Array in data["anims"][clip][facing]:
				var pts := PackedVector2Array()
				for p: Array in f:
					pts.append(Vector2(p[0], p[1]))
				seq.append(pts)
			skel.frames["%s_%s" % [clip, facing]] = seq
			var poses := PackedVector3Array()
			for h: Array in data["held"][clip][facing]:
				poses.append(Vector3(h[0], h[1], h[2]))
			skel.held["%s_%s" % [clip, facing]] = poses
	_save(skel, SKELETON + ".tres")


func _save(r: Resource, path: String) -> void:
	r.take_over_path(path)
	var err := ResourceSaver.save(r, path)
	assert(err == OK, path)
