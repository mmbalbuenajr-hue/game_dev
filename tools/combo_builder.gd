extends SceneTree
## Puts the four-blow combos (docs/combat.md "Four-blow combos") into the game: the clips' timing, his hands in the skeleton, the blows, and which blow stands
## at the end of which row of clicks (WeaponClass.blows). The movements: tools/make_combo_moves.py, make_skeleton.py, make_moves.py first.
## Data files that exist are kept (designer edits), unless told "again":
##   godot --headless --path . --script res://tools/combo_builder.gd [-- again]

const TIMES := "res://data/player/combo_clips.json"
const SKELETON := "res://data/player/peasant_skeleton"
const CLASS := "res://data/weapon_classes/sword_shield.tres"
const ROWS := ["south", "south_east", "east", "north_east", "north", "north_west", "west", "south_west"]
const FRAMES := ["res://game/player/peasant_frames.tres", "res://data/player/paperdoll/helmless_frames.tres", "res://data/player/paperdoll/nobody_frames.tres",
	"res://data/player/paperdoll/knight_chest_frames.tres", "res://data/player/paperdoll/knight_legs_frames.tres", "res://data/player/paperdoll/knight_helm_frames.tres"]
const STEEL := Color(0.9, 0.95, 1.0)
const BRASS := Color(1.0, 0.84, 0.5)
## id -> what it is. `status`: [data/status, how much].
const BLOWS := {
	"back_cut": {"display_name": "Back Cut", "description": "The sword comes back the way it went, up from the left. Wide and quick.", "speed_scale": 0.74, "damage_scale": 1.2, "poise_damage": 12.0, "stagger_power": 1.5, "knockback": 90.0,
		"hit_frames": [4], "reach": 29.0, "arc_degrees": 85.0, "trail_frames": Vector2i(3, 5), "effect": &"sword_sweep", "move_distance": 6.0, "move_frames": Vector2i(3, 4), "hitstop": 0.06, "camera_shake": 1.2, "cancel_from_frame": 6},
	"high_cut": {"display_name": "High Cut", "description": "Straight down from over the head. Narrow, but it bites deep.", "speed_scale": 0.76, "damage_scale": 1.7, "poise_damage": 20.0, "stagger_power": 1.9, "knockback": 100.0, "armor_penetration": 0.2,
		"hit_frames": [4], "reach": 29.0, "arc_degrees": 45.0, "trail_frames": Vector2i(3, 5), "effect": &"sword_arc", "move_distance": 7.0, "move_frames": Vector2i(3, 4), "hitstop": 0.08, "camera_shake": 1.8, "cancel_from_frame": 6, "events": {4: [&"dust"]}},
	"low_cut": {"display_name": "Low Cut", "description": "Down on one knee and at their legs. Foes it hits are slow for a while.", "speed_scale": 0.76, "damage_scale": 1.0, "poise_damage": 10.0, "stagger_power": 1.4, "knockback": 60.0,
		"hit_frames": [4], "reach": 31.0, "arc_degrees": 110.0, "trail_frames": Vector2i(3, 6), "effect": &"sword_sweep", "move_distance": 5.0, "move_frames": Vector2i(3, 4), "hitstop": 0.06, "camera_shake": 1.2, "cancel_from_frame": 7, "status": ["slowed", 1.0]},
	"quick_thrust": {"display_name": "Quick Thrust", "description": "The point goes out past the shield's edge. Far, narrow, and through armor.", "speed_scale": 0.74, "damage_scale": 1.25, "poise_damage": 10.0, "stagger_power": 1.4, "knockback": 80.0, "armor_penetration": 0.4,
		"shape": AttackData.Shape.LINE, "hit_frames": [4], "reach": 38.0, "width": 8.0, "trail_frames": Vector2i(3, 4), "damage_split": {&"pierce": 1.0}, "sound": &"skill_thrust", "move_distance": 8.0, "move_frames": Vector2i(3, 4), "hitstop": 0.06, "camera_shake": 1.0, "cancel_from_frame": 5},
	"shield_lift": {"source": 1, "display_name": "Shield Lift", "description": "The rim comes up from below, under the chin. Shakes a foe hard.", "speed_scale": 0.76, "damage_scale": 1.1, "poise_damage": 20.0, "stagger_power": 2.0, "knockback": 90.0,
		"hit_frames": [4], "reach": 24.0, "arc_degrees": 60.0, "trail_frames": Vector2i(3, 5), "effect": &"shield_impact", "sound": &"trunk_knock", "move_distance": 6.0, "move_frames": Vector2i(3, 4), "hitstop": 0.07, "camera_shake": 1.4, "cancel_from_frame": 6},
	# the fourth blows
	"whirl_cut": {"display_name": "Whirl Cut", "description": "The last blow of the row: once right round with the sword at arm's length. Hits everyone about you.", "speed_scale": 0.78, "damage_scale": 2.0, "poise_damage": 20.0, "stagger_power": 2.0, "knockback": 150.0,
		"shape": AttackData.Shape.CIRCLE, "hit_frames": [4], "reach": 33.0, "arc_degrees": 180.0, "trail_frames": Vector2i(2, 7), "trail_arc": true, "trail_seconds": 0.2, "trail_inner": 0.3, "move_distance": 6.0, "move_frames": Vector2i(2, 5), "hitstop": 0.08, "camera_shake": 2.2, "cancel_from_frame": 8,
		"events": {2: [&"dust"], 6: [&"dust"]}},
	"great_cut": {"display_name": "Great Cut", "description": "The last blow of the row: a leap, and the sword comes down with all your weight. The strongest of them.", "speed_scale": 0.74, "damage_scale": 2.6, "poise_damage": 32.0, "stagger_power": 2.4, "knockback": 130.0, "armor_penetration": 0.35,
		"hit_frames": [4], "reach": 31.0, "arc_degrees": 48.0, "trail_frames": Vector2i(2, 5), "trail_arc": true, "trail_seconds": 0.17, "effect": &"sword_arc", "move_distance": 14.0, "move_frames": Vector2i(2, 4), "hitstop": 0.12, "camera_shake": 3.0, "cancel_from_frame": 6,
		"events": {2: [&"dust"], 4: [&"dust", &"impact_burst"]}},
	"lunge_cut": {"display_name": "Long Lunge", "description": "The last blow of the row: a long step, and the point goes through everyone in line.", "speed_scale": 0.72, "damage_scale": 2.1, "poise_damage": 22.0, "stagger_power": 2.0, "knockback": 160.0, "armor_penetration": 0.5,
		"shape": AttackData.Shape.LINE, "hit_frames": [3], "reach": 50.0, "width": 9.0, "trail_frames": Vector2i(2, 4), "damage_split": {&"pierce": 1.0}, "sound": &"skill_thrust", "move_distance": 20.0, "move_frames": Vector2i(2, 3), "hitstop": 0.1, "camera_shake": 2.2, "cancel_from_frame": 5,
		"events": {2: [&"dust"], 3: [&"whoosh"]}},
	"cross_cut": {"display_name": "Cross Cut", "description": "The last blow of the row: two cuts, one across the other. Foes bleed.", "speed_scale": 0.74, "damage_scale": 1.15, "poise_damage": 12.0, "stagger_power": 1.8, "knockback": 90.0, "delivery": AttackData.Delivery.MULTI_HIT,
		"hit_frames": [2, 5], "reach": 30.0, "arc_degrees": 80.0, "trail_frames": Vector2i(2, 6), "trail_seconds": 0.17, "effect": &"sword_sweep", "move_distance": 9.0, "move_frames": Vector2i(2, 4), "hitstop": 0.06, "camera_shake": 1.8, "cancel_from_frame": 7, "status": ["bleeding", 40.0]},
	"shield_breaker": {"source": 1, "display_name": "Shield Ram", "description": "The last blow of the row: shoulder and shield with all your weight. Throws foes back and cracks their armor.", "speed_scale": 0.74, "damage_scale": 1.8, "poise_damage": 40.0, "stagger_power": 2.6, "knockback": 240.0,
		"hit_frames": [3], "reach": 28.0, "arc_degrees": 62.0, "trail_frames": Vector2i(2, 4), "effect": &"shield_impact", "sound": &"trunk_knock", "move_distance": 16.0, "move_frames": Vector2i(2, 3), "hitstop": 0.12, "camera_shake": 2.8, "cancel_from_frame": 5, "status": ["armor_break", 1.0],
		"events": {2: [&"dust"], 3: [&"impact_burst"]}},
	"shield_whirl": {"source": 1, "display_name": "Shield Whirl", "description": "The last blow of the row: you turn right round and the rim comes flying after. Stuns for a moment.", "speed_scale": 0.76, "damage_scale": 1.3, "poise_damage": 26.0, "stagger_power": 2.2, "knockback": 140.0,
		"hit_frames": [5], "reach": 29.0, "arc_degrees": 105.0, "trail_frames": Vector2i(3, 6), "trail_arc": true, "trail_seconds": 0.17, "effect": &"shield_impact", "sound": &"trunk_knock", "move_distance": 9.0, "move_frames": Vector2i(3, 5), "hitstop": 0.09, "camera_shake": 2.2, "cancel_from_frame": 7, "crowd_control": &"stun", "cc_duration": 0.7,
		"events": {2: [&"dust"], 5: [&"impact"]}},
}
## Which blow ends which row of clicks (L: the sword, H: the shield).
const ROW := {
	"L": "sword_heavy_1", "H": "shield_bash",
	"LL": "back_cut", "LH": "shield_swipe", "HL": "sword_heavy_2", "HH": "shield_swipe",
	"LLL": "high_cut", "LLH": "shield_lift", "LHL": "low_cut", "LHH": "shield_bash", "HLL": "back_cut", "HLH": "shield_lift", "HHL": "quick_thrust", "HHH": "shield_lift",
	"LLLL": "whirl_cut", "LLLH": "shield_breaker", "LLHL": "great_cut", "LLHH": "shield_whirl", "LHLL": "cross_cut", "LHLH": "shield_breaker", "LHHL": "lunge_cut", "LHHH": "shield_whirl",
	"HLLL": "cross_cut", "HLLH": "shield_whirl", "HLHL": "lunge_cut", "HLHH": "shield_breaker", "HHLL": "whirl_cut", "HHLH": "shield_whirl", "HHHL": "great_cut", "HHHH": "shield_breaker",
}

var again: bool = false


func _initialize() -> void:
	again = "again" in OS.get_cmdline_user_args()
	_clips()
	_skeleton()
	for id: String in BLOWS:
		var path := "res://data/attacks/%s.tres" % id
		if again or not ResourceLoader.exists(path):
			_save(_blow(id), path)
	var wc := load(CLASS) as WeaponClass
	wc.blows = {}
	for row: String in ROW:
		wc.blows[row] = load("res://data/attacks/%s.tres" % ROW[row])
	wc.combo_length = 4
	wc.combo_grace = 0.55
	wc.combat_speed_forward = 1.0
	wc.combat_speed_strafe = 1.0
	wc.combat_speed_back = 1.0
	_save(wc, CLASS)
	print("combos built")
	quit()


func _blow(id: String) -> AttackData:
	var of: Dictionary = BLOWS[id]
	var a := AttackData.new()
	a.id = StringName(id)
	a.animation = StringName(id)
	var shield: bool = int(of.get("source", 0)) == 1
	a.input = &"heavy" if shield else &"light"
	a.trail_color = BRASS if shield else STEEL
	a.sound = &"skill_slash"
	a.stamina_cost = 3.0 if shield else 5.0
	a.buffer_from_frame = 1
	a.armor_sparks = true
	for key: String in of:
		match key:
			"hit_frames": a.hit_frames = PackedInt32Array(of[key])
			"status":
				a.status_effects = [load("res://data/status/%s.tres" % of[key][0]) as StatusEffectData]
				a.status_amounts = PackedFloat32Array([of[key][1]])
			"events", "damage_split": a.set(key, (of[key] as Dictionary).duplicate(true))
			_: a.set(key, of[key])
	return a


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
