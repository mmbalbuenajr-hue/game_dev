extends SceneTree
## Puts the Crescent Slash (HLL, docs/combat.md) into the game: its clip's timing, his hands and blade in the skeleton, the attack, its twelve element
## forms with what each does afterwards, and their places in the Sword & Shield class. The movement is in tool_poses.json: run tools/make_skeleton.py
## crescent_slash, tools/make_moves.py and tools/make_crescent_art.py first, then an import. The clip has no pictures (hunters are drawn by
## CharacterRig): its frames hold the guard's first picture. Data files that exist are kept (designer edits).
##   godot --headless --path . --script res://tools/crescent_slash_builder.gd

const CLIP := "crescent_slash"
const FPS := 14.0
## out of the sweep, back to his left x2, coiled, HELD, hips first, the CUT x5, carried through HELD, gathers himself x6
const TIMING: Array[float] = [0.35, 0.6, 0.7, 0.8, 1.5, 0.8, 0.6, 0.5, 0.5, 0.55, 0.7, 1.7, 1.2, 1.1, 1.1, 1.0, 0.8, 0.6]
const ROWS := ["south", "south_east", "east", "north_east", "north", "north_west", "west", "south_west"]
const FRAMES := ["res://game/player/peasant_frames.tres", "res://data/player/paperdoll/helmless_frames.tres", "res://data/player/paperdoll/nobody_frames.tres",
	"res://data/player/paperdoll/knight_chest_frames.tres", "res://data/player/paperdoll/knight_legs_frames.tres", "res://data/player/paperdoll/knight_helm_frames.tres"]
const SKELETON := "res://data/player/peasant_skeleton"
const ATTACK := "res://data/attacks/crescent_slash.tres"
const CLASS := "res://data/weapon_classes/sword_shield.tres"
## element -> name, words, status, what the element does afterwards (AttackData.field)
const KINDS := {
	&"fire": ["Fire Crescent", "The cut leaves a ring of flames. They burn on for a moment and hit everyone in them two more times.", "burning",
		{"zone_tick": 0.45, "zone_duration": 0.9}],
	&"frost": ["Frost Crescent", "Ice grows where the blade passed. A moment later it bursts and hits everyone again. Foes are slowed.", "chilled",
		{"zone_tick": 0.5, "zone_duration": 0.5, "damage_scale": 0.35, "poise_damage": 8.0}],
	&"lightning": ["Storm Crescent", "Lightning jumps from every foe you cut to another one close by.", "shocked",
		{"zone_tick": 0.16, "zone_duration": 0.16, "damage_scale": 0.3}],
	&"earth": ["Stone Crescent", "The cut breaks the ground open. Rock shoots up farther out and hits those the blade can't reach.", "off_balance",
		{"zone_tick": 0.22, "zone_duration": 0.22, "reach": 54.0, "damage_scale": 0.3, "poise_damage": 10.0, "knockback": 60.0}],
	&"holy": ["Sun Crescent", "A wide arc of sunlight. It hits foes again and gives health to you and every hunter close to you.", "",
		{"zone_tick": 0.25, "zone_duration": 0.25, "reach": 46.0, "gives_health": 7.0}],
	&"dark": ["Shadow Crescent", "Your shadow makes the same cut again, the other way round. Cursed foes are hurt more by everything.", "cursed",
		{"zone_tick": 0.55, "zone_duration": 0.55, "damage_scale": 0.4}],
	&"blood": ["Blood Crescent", "Foes bleed. A moment later the wounds burst open and hurt them again, and each one gives you a little health.", "deep_wound",
		{"zone_tick": 0.5, "zone_duration": 0.5, "gives_health": 2.0}],
	&"nature": ["Ivy Crescent", "Vines grow out of the cut and hold everyone it hit. A moment later they pull tight and hurt them again.", "held",
		{"zone_tick": 0.5, "zone_duration": 0.5, "damage_scale": 0.3}],
	&"wind": ["Gale Crescent", "The cut calls the wind back. It hits foes even farther out and blows them all together in front of you.", "windswept",
		{"zone_tick": 0.3, "zone_duration": 0.3, "reach": 64.0, "damage_scale": 0.25, "knockback": 110.0}],
	&"bone": ["Bone Crescent", "Splinters stick in their armor and make it weaker. Then sharp bones shoot up from under everyone you cut.", "splintered",
		{"zone_tick": 0.45, "zone_duration": 0.45, "damage_scale": 0.45, "poise_damage": 10.0}],
	&"poison": ["Venom Crescent", "Foes are poisoned for a long time. Pools of venom stay on the ground and boil up two more times.", "poisoned",
		{"zone_tick": 0.5, "zone_duration": 1.0}],
	&"water": ["Tide Crescent", "The cut turns into a wave. It rolls out farther than the blade, throws foes back and leaves them wet and slow.", "soaked",
		{"zone_tick": 0.24, "zone_duration": 0.24, "reach": 60.0, "damage_scale": 0.3, "poise_damage": 8.0, "knockback": 120.0}],
}


## Statuses of the later elements: id -> [name, seconds, look, what to set]
const MARKS := {
	&"windswept": ["Windswept", 4.0, &"wind", {"stat": &"poise_taken", "strength": 0.3}],
	&"splintered": ["Splintered", 5.0, &"bone", {"stat": &"armor_weakened", "strength": 0.25}],
	&"poisoned": ["Poisoned", 7.0, &"poison", {"kind": 1, "strength": 1.0, "damage_type": &"poison", "tick_interval": 1.0}],
	&"soaked": ["Soaked", 4.0, &"water", {"stat": &"speed", "strength": -0.35}],
}


func _initialize() -> void:
	for id: StringName in MARKS:
		var at := "res://data/status/%s.tres" % id
		if not ResourceLoader.exists(at):
			var s := StatusEffectData.new()
			s.id = id
			s.display_name = MARKS[id][0]
			s.duration = MARKS[id][1]
			s.look = MARKS[id][2]
			for key: String in MARKS[id][3]:
				s.set(key, MARKS[id][3][key])
			_save(s, at)
	for path: String in FRAMES:
		var frames := load(path) as SpriteFrames
		for row: String in ROWS:
			var anim := "%s_%s" % [CLIP, row]
			if frames.has_animation(anim):
				frames.remove_animation(anim)
			frames.add_animation(anim)
			frames.set_animation_speed(anim, FPS)
			frames.set_animation_loop(anim, false)
			for t in TIMING:
				frames.add_frame(anim, frames.get_frame_texture("combat_idle_" + row, 0), t)
		_save(frames, path)
	_skeleton()
	if not ResourceLoader.exists(ATTACK):
		_save(_attack(), ATTACK)
	var wc := load(CLASS) as WeaponClass
	wc.finishers["HLL"] = load(ATTACK)
	wc.reserved_sequences = PackedStringArray(["HHL", "HHH", "HLH", "HLL", "LLL", "LLH", "LHL", "LHH"]) # (the made ones first, as the Combo Skills page shows them)
	for element: StringName in KINDS:
		var path := "res://data/attacks/crescent_slash_%s.tres" % element
		if not ResourceLoader.exists(path):
			_form(element, KINDS[element], path)
		wc.element_finishers["%s/HLL" % element] = load(path)
	_save(wc, CLASS)
	print("crescent slash built")
	quit()


func _skeleton() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SKELETON + ".json"))
	var skel := load(SKELETON + ".tres") as SkeletonFrames
	for facing: String in ROWS:
		var seq: Array[PackedVector2Array] = []
		for f: Array in data["anims"][CLIP][facing]:
			var pts := PackedVector2Array()
			for p: Array in f:
				pts.append(Vector2(p[0], p[1]))
			seq.append(pts)
		skel.frames["%s_%s" % [CLIP, facing]] = seq
		var poses := PackedVector3Array()
		for h: Array in data["held"][CLIP][facing]:
			poses.append(Vector3(h[0], h[1], h[2]))
		skel.held["%s_%s" % [CLIP, facing]] = poses
	_save(skel, SKELETON + ".tres")


func _attack() -> AttackData:
	var a := AttackData.new()
	a.id = &"crescent_slash"
	a.display_name = "Crescent Slash"
	a.description = "Coil low, then let your whole body unwind into one wide cut. It hits everyone round you hard but hardly moves them. Weak against thick armor."
	a.input = &"light"
	a.source = AttackData.Source.PRIMARY
	a.finisher_sequence = "HLL"
	a.callout = "Crescent Slash!"
	a.animation = &"crescent_slash"
	a.speed_scale = 1.5
	a.events = {4: [&"windup_peak", &"dust"], 5: [&"crescent_slash"], 7: [&"dust"], 9: [&"dust"]}
	a.damage_scale = 1.8
	a.damage_split = {&"slash": 1.0}
	a.poise_damage = 18.0
	a.stagger_power = 1.8
	a.knockback = 35.0
	a.hit_frames = PackedInt32Array([7, 8, 9, 10])
	a.sweep = PackedFloat32Array([-50.0, 6.0, 58.0, 180.0])
	a.shape = AttackData.Shape.ARC
	a.reach = 36.0
	a.arc_degrees = 105.0
	a.move_distance = 7.0
	a.move_frames = Vector2i(6, 8)
	a.move_angle = 20.0
	a.stamina_cost = 16.0
	a.buffer_from_frame = 12
	a.cancel_from_frame = 14
	a.hitstop = 0.09
	a.camera_shake = 1.6
	return a


## The same movement and cut; then the element does its own.
func _form(element: StringName, of: Array, path: String) -> void:
	var f := AttackData.new()
	f.id = StringName("crescent_echo_" + element)
	f.display_name = of[0]
	f.delivery = AttackData.Delivery.ZONE
	f.shape = AttackData.Shape.ARC
	f.arc_degrees = 110.0
	f.reach = 40.0
	f.damage_scale = 0.0 # (what the sword and the gear carry of the element, and what the table adds)
	f.damage_split = {element: 1.0}
	f.poise_damage = 5.0
	f.stagger_power = 0.8
	f.knockback = 0.0
	f.hitstop = 0.04
	for key: String in of[3]:
		f.set(key, of[3][key])
	var field_path := "res://data/attacks/crescent_echo_%s.tres" % element
	if not ResourceLoader.exists(field_path):
		_save(f, field_path)
	var a := (load(ATTACK) as AttackData).duplicate() as AttackData
	a.id = StringName("crescent_slash_" + element)
	a.display_name = of[0]
	a.description = of[1]
	a.callout = of[0] + "!"
	a.look = element
	a.field = load(field_path)
	if of[2] != "":
		a.status_effects = [load("res://data/status/%s.tres" % of[2]) as StatusEffectData]
		a.status_amounts = PackedFloat32Array([1.0])
	_save(a, path)


func _save(r: Resource, path: String) -> void:
	r.take_over_path(path)
	var err := ResourceSaver.save(r, path)
	assert(err == OK, path)
