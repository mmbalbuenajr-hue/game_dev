extends SceneTree
## Puts the Shield Sweep (HLH, docs/combat.md) into the game: its clip's timing, his hands in the skeleton, the attack, its seven element forms, and their
## places in the Sword & Shield class. The movement itself is in tool_poses.json: run tools/make_skeleton.py shield_sweep and tools/make_moves.py first.
## The clip has no pictures (hunters are drawn by CharacterRig): its frames hold the guard's first picture. Data files that exist are kept (designer edits).
##   godot --headless --path . --script res://tools/shield_sweep_builder.gd

const CLIP := "shield_sweep"
const FPS := 14.0
## out of the slash, sword in, shield across, wound up, HELD, the foot out, SWEEP x4, through, held, gathers himself x4
const TIMING: Array[float] = [0.35, 0.65, 0.75, 0.9, 1.5, 0.75, 0.55, 0.5, 0.5, 0.55, 1.6, 1.2, 1.2, 1.1, 1.0, 0.8]
const ROWS := ["south", "south_east", "east", "north_east", "north", "north_west", "west", "south_west"]
const FRAMES := ["res://game/player/peasant_frames.tres", "res://data/player/paperdoll/helmless_frames.tres", "res://data/player/paperdoll/nobody_frames.tres",
	"res://data/player/paperdoll/knight_chest_frames.tres", "res://data/player/paperdoll/knight_legs_frames.tres", "res://data/player/paperdoll/knight_helm_frames.tres"]
const SKELETON := "res://data/player/peasant_skeleton"
const ATTACK := "res://data/attacks/shield_sweep.tres"
const CLASS := "res://data/weapon_classes/sword_shield.tres"
## element -> name, words, status, other numbers
const KINDS := {
	&"fire": ["Fire Sweep", "The shield drags a wall of flames round with it. Foes are thrown back burning.", "burning", {}],
	&"frost": ["Frost Sweep", "Ice breaks off the shield. Foes are thrown back and stay slow for a while.", "chilled", {}],
	&"lightning": ["Storm Sweep", "Lightning jumps off the shield's edge. Foes are thrown back and shocked: the next blows hurt them more.", "shocked", {}],
	&"earth": ["Stone Sweep", "The shield tears up the ground. Throws foes back the farthest and leaves them easy to stun.", "off_balance", {"knockback": 350.0, "poise_damage": 36.0}],
	&"holy": ["Sun Sweep", "Bright sunlight follows the shield. Throws foes back, and each one it hits gives you health.", "", {"gives_health": 3.0}],
	&"dark": ["Shadow Sweep", "Shadows follow the shield. Foes are thrown back cursed: everything hurts them more.", "cursed", {}],
	&"blood": ["Blood Sweep", "The shield tears wounds open all around you. Foes bleed, and each one gives you a little health.", "deep_wound", {"gives_health": 1.5}],
	&"nature": ["Ivy Sweep", "Leaves whirl after the shield. Foes are thrown back and held where they land.", "held", {}],
	&"wind": ["Gale Sweep", "The wind goes round with the shield. Throws foes back very far and leaves them easy to stun.", "windswept", {"knockback": 380.0}],
	&"bone": ["Bone Sweep", "Splinters of bone fly off the shield. Foes are thrown back and their armor is weaker.", "splintered", {}],
	&"poison": ["Venom Sweep", "Venom flies off the shield. Foes are thrown back poisoned.", "poisoned", {}],
	&"water": ["Tide Sweep", "A wave follows the shield. Foes are thrown back wet and slow.", "soaked", {"knockback": 320.0}],
}


func _initialize() -> void:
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
	wc.finishers["HLH"] = load(ATTACK)
	wc.reserved_sequences = PackedStringArray(["HHL", "HHH", "HLH", "HLL", "LLL", "LLH", "LHL", "LHH"]) # (the made ones first, as the Combo Skills page shows them)
	for element: StringName in KINDS:
		var path := "res://data/attacks/shield_sweep_%s.tres" % element
		if not ResourceLoader.exists(path):
			_form(element, KINDS[element], path)
		wc.element_finishers["%s/HLH" % element] = load(path)
	_save(wc, CLASS)
	print("shield sweep built")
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
	a.id = &"shield_sweep"
	a.display_name = "Shield Sweep"
	a.description = "Turn out of the sword blow and sweep the shield all the way round in front of you. Little harm, but it throws everyone back: use it when they crowd you."
	a.input = &"heavy"
	a.source = AttackData.Source.SECONDARY
	a.finisher_sequence = "HLH"
	a.callout = "Shield Sweep!"
	a.animation = &"shield_sweep"
	a.speed_scale = 1.5
	a.events = {3: [&"dust"], 4: [&"windup_peak"], 5: [&"shield_sweep"], 6: [&"dust"], 8: [&"dust"], 10: [&"dust"]}
	a.damage_scale = 0.8
	a.damage_split = {&"blunt": 1.0}
	a.poise_damage = 30.0
	a.stagger_power = 2.4
	a.knockback = 290.0
	a.knock_category = &"throw"
	a.hit_frames = PackedInt32Array([6, 7, 8, 9, 10])
	a.sweep = PackedFloat32Array([18.0, -12.0, -48.0, -85.0, -180.0])
	a.shape = AttackData.Shape.ARC
	a.reach = 34.0
	a.arc_degrees = 100.0
	a.move_distance = 8.0
	a.move_frames = Vector2i(5, 7)
	a.move_angle = -65.0
	a.stamina_cost = 14.0
	a.buffer_from_frame = 11
	a.cancel_from_frame = 13
	a.hitstop = 0.07
	a.camera_shake = 2.2
	return a


## The same movement and blow; the element rides on the shield.
func _form(element: StringName, of: Array, path: String) -> void:
	var a := (load(ATTACK) as AttackData).duplicate() as AttackData
	a.id = StringName("shield_sweep_" + element)
	a.display_name = of[0]
	a.description = of[1]
	a.callout = of[0] + "!"
	a.look = element
	a.extra_damage = {element: 2.0}
	if of[2] != "":
		a.status_effects = [load("res://data/status/%s.tres" % of[2]) as StatusEffectData]
		a.status_amounts = PackedFloat32Array([1.0])
	for key: String in of[3]:
		a.set(key, of[3][key])
	_save(a, path)


func _save(r: Resource, path: String) -> void:
	r.take_over_path(path)
	var err := ResourceSaver.save(r, path)
	assert(err == OK, path)
