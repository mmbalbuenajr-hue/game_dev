extends SceneTree
## The Storm Slam's data (docs/combat.md): the attack, its field, the slow and its place on the Storm Sword; the sounds'
## sets. Data that exists is kept (designer edits). Run after tools/make_storm_slam_art.py, tools/make_sfx.py and an import:
##   godot --headless --path . --script res://tools/storm_slam_builder.gd

const SLAM := "res://data/attacks/storm_slam.tres"
const FIELD := "res://data/attacks/storm_field.tres"
const SLOW := "res://data/status/storm_slow.tres"
const SWORD := "res://data/items/storm_sword.tres"
const SFX := "res://assets/audio/sfx/"


func _initialize() -> void:
	for id: Array in [["storm_charge", 2], ["storm_strike", 2], ["storm_bolt", 4], ["storm_field", 1]]:
		if not ResourceLoader.exists(SFX + id[0] + ".tres"):
			var r := AudioStreamRandomizer.new()
			r.random_pitch = 1.06
			for i in int(id[1]):
				r.add_stream(i, load(SFX + "%s_%d.wav" % [id[0], i + 1]))
			_save(r, SFX + id[0] + ".tres")
	if not ResourceLoader.exists(SLOW):
		var s := StatusEffectData.new()
		s.id = &"storm_slow"
		s.display_name = "Shocked"
		s.stat = &"speed"
		s.strength = -0.5
		s.duration = 0.6
		_save(s, SLOW)
	if not ResourceLoader.exists(FIELD):
		var f := AttackData.new()
		f.id = &"storm_field"
		f.display_name = "Electric Field"
		f.delivery = AttackData.Delivery.ZONE
		f.shape = AttackData.Shape.CIRCLE
		f.damage_scale = 0.0 # (what the sword and the gear carry in lightning, nothing more)
		f.damage_split = {&"lightning": 1.0}
		f.poise_damage = 7.0
		f.stagger_power = 0.8
		f.knockback = 0.0
		f.hitstop = 0.07
		f.reach = 69.0
		f.zone_tick = 0.65
		f.zone_duration = 1.95
		_save(f, FIELD)
	if not ResourceLoader.exists(SLAM):
		var a := (load("res://data/attacks/shield_slam.tres") as AttackData).duplicate() as AttackData
		a.id = &"storm_slam"
		a.display_name = "Storm Slam"
		a.description = "With the Storm Sword in hand the slam calls the storm. The quake leaves an electric field: all in it are slow, and lightning strikes them three times."
		a.callout = "Storm Slam!"
		a.sound = &"shield_slam"
		a.events = {2: [&"storm_charge"], 3: [&"windup_peak"], 4: [&"whoosh"], 5: [&"impact", &"storm_strike", &"dust"]}
		a.trail_color = Color("9fd6ff")
		a.hitstop = 0.17
		a.camera_shake = 0.0 # (StormSlam shakes it, hit or miss)
		a.field = load(FIELD)
		a.field_status = load(SLOW)
		_save(a, SLAM)
	var sword := load(SWORD) as ItemData
	if not sword.finishers.has("HHH"):
		sword.finishers = {"HHH": load(SLAM)}
		_save(sword, SWORD)
	print("storm slam built")
	quit()


func _save(r: Resource, path: String) -> void:
	r.resource_path = path
	var err := ResourceSaver.save(r, path)
	assert(err == OK, path)
