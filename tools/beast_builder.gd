extends SceneTree
## The beasts' numbers and words (docs/mounts.md), made once: data/mounts/<id>.tres, data/attacks/beast_*.tres, the truffle.
##   godot --headless --path . --script res://tools/beast_builder.gd [-- again]      (again: overwrites what is there)

const COMMON := {"beast": true, "art": "", "sheet": ""}
const BEASTS := {
	"stag": {"display_name": "Stag", "role": "Long journeys", "about": "Proud, and light on its feet. It could run all day.", "trot_speed": 124.0, "gallop_speed": 224.0, "gallop_cost": 4.0, "recovery": 16.0, "shoved": 0.3,
		"skill": &"sprint", "skill_name": "Graceful Sprint", "skill_text": "For four seconds it runs as fast as the wind and does not tire.", "skill_time": 4.0, "skill_rest": 9.0, "skill_speed": 300.0,
		"trait_text": "Needs only half the stamina to gallop.", "call_sound": &"stag_bell", "rest_sound": &"horse_snort", "hoof_sound": &"hoof_step"},
	"wolf": {"display_name": "Dire Wolf", "role": "Hunting", "about": "It has a scar on its ear and does not talk about it.", "trot_speed": 122.0, "gallop_speed": 228.0, "gallop_cost": 8.0, "shoved": 0.3, "hooves": false,
		"skill": &"sense", "skill_name": "Predator's Sense", "skill_text": "It smells every monster far around and shows you the tracks to them.", "skill_time": 1.2, "skill_rest": 10.0,
		"trait_text": "Finds monsters and their tracks, even at night.", "call_sound": &"wolf_howl", "rest_sound": &"wolf_growl", "hoof_sound": &"paw_step"},
	"bear": {"display_name": "Grizzly Bear", "role": "Carrying", "about": "Slow to start, hard to stop, and always a little hungry.", "trot_speed": 104.0, "gallop_speed": 184.0, "gallop_cost": 9.0, "acceleration": 230.0, "shoved": 0.1, "thrown_by": 0.3, "hooves": false, "bags": 20,
		"skill": &"roar", "skill_name": "Mighty Roar", "skill_text": "Monsters all around stand frozen with fear for a moment.", "skill_time": 1.5, "skill_rest": 12.0, "blow": "roar",
		"trait_text": "Its saddlebags have room for 20 more things. Press V.", "call_sound": &"bear_roar", "rest_sound": &"wolf_growl", "hoof_sound": &"paw_step"},
	"boar": {"display_name": "War Boar", "role": "Charging", "about": "Iron on its brow, and very little behind it.", "trot_speed": 112.0, "gallop_speed": 204.0, "gallop_cost": 8.0, "shoved": 0.0, "thrown_by": 0.6,
		"skill": &"rampage", "skill_name": "Rampage", "skill_text": "It storms on for three seconds and runs down whoever is in the way.", "skill_time": 3.0, "skill_rest": 11.0, "skill_speed": 262.0, "blow": "rampage",
		"trait_text": "Nothing can push it back or throw you off.", "call_sound": &"pig_grunt", "rest_sound": &"pig_grunt", "hoof_sound": &"hoof_step"},
	"ram": {"display_name": "Woolly Ram", "role": "Winter journeys", "about": "Warm to sit on. Stubborn to talk to.", "trot_speed": 110.0, "gallop_speed": 196.0, "gallop_cost": 7.5, "in_grass": 0.9,
		"skill": &"headbutt", "skill_name": "Headbutt", "skill_text": "Head down, and one hard blow that knocks a monster off its feet.", "skill_time": 0.7, "skill_rest": 6.0, "skill_speed": 330.0, "blow": "headbutt",
		"trait_text": "The cold can not slow you while you ride it.", "warm": true, "call_sound": &"sheep_baa", "rest_sound": &"sheep_baa", "hoof_sound": &"hoof_step"},
	"goat": {"display_name": "Mountain Goat", "role": "Rough ground", "about": "It looks at every wall as if it were a stair.", "trot_speed": 112.0, "gallop_speed": 200.0, "gallop_cost": 7.5, "in_grass": 1.0,
		"skill": &"cliff_jump", "skill_name": "Cliff Jump", "skill_text": "One great leap over rocks, fences and streams.", "skill_time": 0.62, "skill_rest": 3.0, "skill_speed": 178.0,
		"trait_text": "High grass and ice do not slow it.", "call_sound": &"goat_bleat", "rest_sound": &"goat_bleat", "hoof_sound": &"hoof_step"},
	"lizard": {"display_name": "Giant Lizard", "role": "Speed", "about": "It likes warm stones, wet mud and nobody at all.", "trot_speed": 114.0, "gallop_speed": 206.0, "gallop_cost": 8.0, "hooves": false,
		"skill": &"dash", "skill_name": "Quick Dash", "skill_text": "It shoots forward, low over the ground.", "skill_time": 0.5, "skill_rest": 4.0, "skill_speed": 430.0,
		"trait_text": "Faster on mud, wet ground and in shallow water.", "in_mud": 1.3, "call_sound": &"lizard_hiss", "rest_sound": &"lizard_hiss", "hoof_sound": &"paw_step"},
	"frog": {"display_name": "Giant Frog", "role": "Crossing water", "about": "Hold on to the saddle. Then hold on tighter.", "trot_speed": 108.0, "gallop_speed": 188.0, "gallop_cost": 8.0, "hooves": false,
		"skill": &"leap", "skill_name": "Leap", "skill_text": "A long jump, from land into water or out of it again.", "skill_time": 0.7, "skill_rest": 3.0, "skill_speed": 190.0,
		"trait_text": "Swims where other mounts turn back. Only the deep stops it.", "swims": true, "in_mud": 1.1, "call_sound": &"frog_croak", "rest_sound": &"frog_croak", "hoof_sound": &"paw_step"},
	"hedgehog": {"display_name": "Giant Hedgehog", "role": "Safe journeys", "about": "Shy, round, and nobody ever bit it twice.", "trot_speed": 106.0, "gallop_speed": 182.0, "gallop_cost": 7.5, "hooves": false, "thrown_by": 0.3,
		"skill": &"roll", "skill_name": "Spike Roll", "skill_text": "It rolls up and rolls on, spikes first. Keep running on top!", "skill_time": 2.4, "skill_rest": 9.0, "skill_speed": 250.0, "blow": "roll",
		"trait_text": "Blows hurt you 40 percent less while you ride it.", "harm": 0.6, "call_sound": &"hedgehog_snuffle", "rest_sound": &"hedgehog_snuffle", "hoof_sound": &"paw_step"},
	"pig": {"display_name": "Chubby Pig", "role": "Finding things", "about": "Too small for you. It does not know that.", "trot_speed": 104.0, "gallop_speed": 172.0, "gallop_cost": 7.0,
		"skill": &"sniff", "skill_name": "Treasure Sniff", "skill_text": "It smells where a truffle or a chest is buried and shows you the way.", "skill_time": 1.5, "skill_rest": 5.0,
		"trait_text": "Digs up what is buried when it walks over it. No shovel needed.", "call_sound": &"pig_grunt", "rest_sound": &"pig_grunt", "hoof_sound": &"paw_step"},
}
const BLOWS := {
	"headbutt": {"display_name": "Headbutt", "extra_damage": {&"blunt": 18.0}, "poise_damage": 40.0, "stagger_power": 4.0, "knockback": 240.0, "hitstop": 0.09},
	"rampage": {"display_name": "Rampage", "extra_damage": {&"blunt": 12.0}, "poise_damage": 22.0, "stagger_power": 3.0, "knockback": 190.0, "hitstop": 0.04},
	"roll": {"display_name": "Spike Roll", "extra_damage": {&"pierce": 10.0}, "poise_damage": 14.0, "stagger_power": 2.0, "knockback": 150.0, "hitstop": 0.03},
	"roar": {"display_name": "Mighty Roar", "extra_damage": {&"blunt": 1.0}, "poise_damage": 18.0, "stagger_power": 3.0, "knockback": 60.0, "crowd_control": &"stun", "cc_duration": 1.8},
}


func _initialize() -> void:
	var again := "again" in OS.get_cmdline_user_args()
	for id: String in BLOWS:
		var path := "res://data/attacks/beast_%s.tres" % id
		if again or not ResourceLoader.exists(path):
			var a := AttackData.new()
			a.id = StringName("beast_" + id)
			for k: String in BLOWS[id]:
				if a.get(k) is Dictionary:
					(a.get(k) as Dictionary).assign(BLOWS[id][k])
				else:
					a.set(k, BLOWS[id][k])
			a.damage_scale = 0.0
			ResourceSaver.save(a, path)
	for id: String in BEASTS:
		var path := "res://data/mounts/%s.tres" % id
		if not again and ResourceLoader.exists(path):
			continue
		var m := MountData.new()
		m.id = StringName(id)
		m.hears = 640.0
		for from: Dictionary in [COMMON, BEASTS[id]]:
			for k: String in from:
				m.set(k, load("res://data/attacks/beast_%s.tres" % from[k]) if k == "blow" else from[k])
		ResourceSaver.save(m, path)
	var truffle := "res://data/items/truffle.tres"
	if again or not ResourceLoader.exists(truffle):
		var t := ItemData.new()
		t.id = &"truffle"
		t.display_name = "Truffle"
		t.description = "Black, ugly and worth a lot. Only a pig can find one."
		t.icon = load("res://assets/art/items/truffle.png")
		t.kind = 4
		t.max_stack = 99
		t.eat_health = 14.0
		t.eat_stamina = 14.0
		ResourceSaver.save(t, truffle)
	for id: String in ["stag_bell", "wolf_howl", "wolf_growl", "bear_roar", "lizard_hiss", "hedgehog_snuffle", "paw_step"]:
		var set_ := AudioStreamRandomizer.new()
		set_.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
		set_.random_pitch = 1.08
		for i in 5:
			var wav := "res://assets/audio/sfx/%s_%d.wav" % [id, i + 1]
			if ResourceLoader.exists(wav):
				set_.add_stream(-1, load(wav))
		ResourceSaver.save(set_, "res://assets/audio/sfx/%s.tres" % id)
	print("beasts: done")
	quit()
