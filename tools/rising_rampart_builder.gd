extends SceneTree
## Puts the Rising Rampart (docs/combat.md) into the game: its clip and hands (tools/clip_builder.gd), its attack, and its
## place as the finisher of three shield blows. The clip is rewritten each time; data that exists is kept (designer edits).
## Run after tools/make_rising_rampart.py, tools/make_skeleton.py and an import:
##   godot --headless --path . --script res://tools/rising_rampart_builder.gd

const Clips := preload("res://tools/clip_builder.gd")
const ATTACK := "res://data/attacks/rising_rampart.tres"
const CLASS := "res://data/weapon_classes/sword_shield.tres"


func _initialize() -> void:
	var even: Array = []
	even.resize(54)
	even.fill(1.0)
	Clips.put("shield_rampart", 60.0, even)
	if not ResourceLoader.exists(ATTACK):
		Clips.save(_attack(), ATTACK)
	var wc := load(CLASS) as WeaponClass
	if wc.finisher_for("HHH") == null or wc.finisher_for("HHH").id != &"rising_rampart":
		wc.finishers["HHH"] = load(ATTACK)
		Clips.save(wc, CLASS)
	print("rising rampart built")
	quit()


func _attack() -> AttackData:
	var a := AttackData.new()
	a.id = &"rising_rampart"
	a.display_name = "Rising Rampart"
	a.description = "Sink low, then drive the shield up with your whole body. It breaks a foe's footing, stuns it and throws small ones into the air."
	a.input = &"heavy"
	a.source = AttackData.Source.SECONDARY
	a.finisher_sequence = "HHH"
	a.callout = "Rising Rampart!"
	a.animation = &"shield_rampart"
	a.speed_scale = 1.0
	a.events = {4: [&"rampart"], 17: [&"windup_peak"], 20: [&"stomp"], 22: [&"whoosh"], 27: [&"impact"], 36: [&"dust"]}
	a.hit_sound = &"rising_rampart"
	a.impact_kind = &"rampart"
	a.damage_scale = 1.2
	a.damage_split = {&"blunt": 1.0}
	a.poise_damage = 36.0
	a.stagger_power = 2.6
	a.knockback = 130.0
	a.launch = 11.0
	a.crowd_control = &"stun"
	a.cc_duration = 1.0
	a.hit_frames = PackedInt32Array([27, 28, 29])
	a.hit_once = true
	a.reach_steps = PackedFloat32Array([21.0, 25.0, 25.0])
	a.shape = AttackData.Shape.ARC
	a.reach = 25.0
	a.arc_degrees = 32.0
	a.move_distance = 8.0
	a.move_frames = Vector2i(20, 27)
	a.stamina_cost = 14.0
	a.buffer_from_frame = 34
	a.cancel_from_frame = 44
	a.hitstop = 0.12
	a.camera_shake = 3.5
	return a
