extends SceneTree
## Puts the Crushing Slash (docs/combat.md) into the game: its clip into the knight's SpriteFrames (body, helmless,
## worn layers), its hands and sword angles into the skeleton, and makes its attack, its status and the finisher's
## place in the weapon class. The clip and skeleton are rewritten each time; data files that exist are kept (designer edits).
## Run after tools/make_crushing_slash.py, tools/make_skeleton.py and an import:
##   godot --headless --path . --script res://tools/crushing_slash_builder.gd

const CLIP := "crushing_slash"
const FPS := 14.0
## guard, shield in, coil x2, over the shoulder, held, blade falls, IMPACT, carried through, held, gathers himself x5
const TIMING: Array[float] = [0.7, 0.9, 0.9, 1.0, 1.1, 1.9, 0.5, 1.7, 1.1, 1.4, 0.9, 0.9, 0.8, 0.8, 0.8]
const ROWS := ["south", "south_east", "east", "north_east", "north", "north_west", "west", "south_west"]
const ART := "res://assets/art/characters/peasant/paperdoll/%s_" + CLIP + ".png"
const LAYERS := {"body": "res://game/player/peasant_frames.tres", "helmless": "res://data/player/paperdoll/helmless_frames.tres",
	"knight_chest": "res://data/player/paperdoll/knight_chest_frames.tres", "knight_legs": "res://data/player/paperdoll/knight_legs_frames.tres",
	"knight_helm": "res://data/player/paperdoll/knight_helm_frames.tres"}
const SKELETON := "res://data/player/peasant_skeleton"
const STATUS := "res://data/status/sundered_armor.tres"
const ATTACK := "res://data/attacks/crushing_slash.tres"
const CLASS := "res://data/weapon_classes/sword_shield.tres"


func _initialize() -> void:
	for part: String in LAYERS:
		_clip(LAYERS[part], load(ART % part) as Texture2D)
	_skeleton()
	if not ResourceLoader.exists(STATUS):
		_save(_status(), STATUS)
	if not ResourceLoader.exists(ATTACK):
		_save(_attack(), ATTACK)
	var wc := load(CLASS) as WeaponClass
	if wc.finisher_for("HHL") == null:
		wc.finishers["HHL"] = load(ATTACK)
		_save(wc, CLASS)
	print("crushing slash built")
	quit()


func _clip(path: String, sheet: Texture2D) -> void:
	var frames := load(path) as SpriteFrames
	for row in ROWS.size():
		var anim := StringName("%s_%s" % [CLIP, ROWS[row]])
		if frames.has_animation(anim):
			frames.remove_animation(anim)
		frames.add_animation(anim)
		frames.set_animation_speed(anim, FPS)
		frames.set_animation_loop(anim, false)
		for col in TIMING.size():
			var at := AtlasTexture.new()
			at.atlas = sheet
			at.region = Rect2(col * 48, row * 48, 48, 48)
			frames.add_frame(anim, at, TIMING[col])
	_save(frames, path)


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


func _status() -> StatusEffectData:
	var s := StatusEffectData.new()
	s.id = &"sundered_armor"
	s.display_name = "Sundered Armor"
	s.stat = &"armor_weakened"
	s.strength = 0.2
	s.duration = 5.0
	s.max_stacks = 1
	s.refresh = StatusEffectData.Refresh.REFRESH
	s.expire = StatusEffectData.Expire.REMOVE_ALL
	s.min_damage = 0.1
	return s


func _attack() -> AttackData:
	var a := AttackData.new()
	a.id = &"crushing_slash"
	a.display_name = "Crushing Slash"
	a.description = "Draw the sword over the far shoulder and bring it down with your whole weight. It splits armor: for a few seconds every blow bites deeper."
	a.input = &"light"
	a.source = AttackData.Source.PRIMARY
	a.finisher_sequence = "HHL"
	a.callout = "Crushing Slash!"
	a.animation = &"crushing_slash"
	a.speed_scale = 1.5625
	a.events = {5: [&"windup_peak"], 6: [&"whoosh"], 7: [&"impact", &"dust"]}
	a.sound = &"crushing_slash"
	a.trail_frames = Vector2i(5, 8)
	a.trail_color = Color(0.86, 0.93, 1.0)
	a.trail_inner = 0.1
	a.trail_seconds = 0.2
	a.trail_arc = true
	a.armor_sparks = true
	a.damage_scale = 1.6
	a.damage_split = {&"slash": 1.0}
	a.poise_damage = 26.0
	a.stagger_power = 2.2
	a.knockback = 115.0
	a.status_effects = [load(STATUS) as StatusEffectData]
	a.status_amounts = PackedFloat32Array([1.0])
	a.hit_frames = PackedInt32Array([7])
	a.shape = AttackData.Shape.ARC
	a.reach = 31.0
	a.arc_degrees = 45.0
	a.move_distance = 9.0
	a.move_frames = Vector2i(6, 7)
	a.stamina_cost = 16.0
	a.buffer_from_frame = 9
	a.cancel_from_frame = 12
	a.hitstop = 0.11
	a.camera_shake = 2.5
	return a


func _save(r: Resource, path: String) -> void:
	var err := ResourceSaver.save(r, path)
	if err != OK:
		push_error("%s: %s" % [path, error_string(err)])
