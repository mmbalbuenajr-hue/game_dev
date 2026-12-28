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
const Clips := preload("res://tools/clip_builder.gd")
const STATUS := "res://data/status/sundered_armor.tres"
const ATTACK := "res://data/attacks/crushing_slash.tres"
const CLASS := "res://data/weapon_classes/sword_shield.tres"


func _initialize() -> void:
	Clips.put(CLIP, FPS, TIMING)
	if not ResourceLoader.exists(STATUS):
		Clips.save(_status(), STATUS)
	if not ResourceLoader.exists(ATTACK):
		Clips.save(_attack(), ATTACK)
	var wc := load(CLASS) as WeaponClass
	if wc.finisher_for("HHL") == null:
		wc.finishers["HHL"] = load(ATTACK)
		Clips.save(wc, CLASS)
	print("crushing slash built")
	quit()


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
	a.speed_scale = 1.25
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
