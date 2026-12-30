extends SceneTree
## The Shield Slam by element, as data (docs/combat.md): six attacks (the storm's is storm_slam), the field each leaves, what it does to a foe, and their
## place in the Sword & Shield class. What is there already is kept (designer edits). Run after tools/make_element_slam_art.py, tools/element_slash_builder.gd
## and an import:   godot --headless --path . --script res://tools/element_slam_builder.gd

const SLAM := "res://data/attacks/shield_slam.tres"
const CLASS := "res://data/weapon_classes/sword_shield.tres"
## element -> name, words, statuses its strikes put on a foe, the status of whoever is inside, the field's numbers
const KINDS := {
	&"fire": ["Fire Slam", "The ground bursts into flames all around you. The fire hits everything in it three times, and foes keep burning.",
		["burning"], "", {"zone_tick": 0.65, "zone_duration": 1.95, "poise_damage": 6.0}],
	&"frost": ["Frost Slam", "The ground freezes all around you. Foes turn to ice and can't move for a moment. After that they are slow while they stand on it.",
		[], "chilled", {"zone_tick": 2.0, "zone_duration": 2.0, "poise_damage": 10.0, "crowd_control": &"freeze", "cc_duration": 1.5}],
	&"earth": ["Quake Slam", "The ground breaks open and shakes three times. Every shake pushes foes back and makes them easier to stun.",
		["off_balance"], "", {"zone_tick": 0.6, "zone_duration": 1.8, "poise_damage": 14.0, "knockback": 90.0, "stagger_power": 2.4}],
	&"holy": ["Sun Slam", "Sunlight breaks out of the ground. It hurts foes, and every hunter standing in it gets health back.",
		[], "", {"zone_tick": 0.8, "zone_duration": 2.4, "poise_damage": 6.0, "gives_health": 5.0}],
	&"dark": ["Shadow Slam", "A black pit opens. It pulls foes to the middle and leaves a curse: everything hurts them more.",
		["cursed"], "", {"zone_tick": 0.9, "zone_duration": 1.8, "poise_damage": 6.0, "pull": 42.0}],
	&"blood": ["Blood Slam", "A pool of blood spreads all around you. It holds foes in place and makes them bleed, and each one it hits gives you back a little health.",
		["deep_wound", "held"], "", {"zone_tick": 0.8, "zone_duration": 1.6, "poise_damage": 6.0, "gives_health": 2.0}],
	&"nature": ["Ivy Slam", "Moss and leaves run out all around you. They hold foes in place, and you get a little health back while you stand in them.",
		["held"], "", {"zone_tick": 0.9, "zone_duration": 1.8, "poise_damage": 6.0, "gives_health": 3.0}],
	&"wind": ["Gale Slam", "A whirlwind turns around you. It pulls foes in and hits them three times. They are easier to stun.",
		["windswept"], "", {"zone_tick": 0.55, "zone_duration": 1.65, "poise_damage": 8.0, "pull": 55.0}],
	&"bone": ["Bone Slam", "The ground cracks and bones burst out of it two times. Splinters make the armor of foes weaker.",
		["splintered"], "", {"zone_tick": 0.7, "zone_duration": 1.4, "poise_damage": 14.0, "damage_scale": 0.3}],
	&"poison": ["Venom Slam", "A pool of venom boils around you. It poisons everyone in it, again and again.",
		["poisoned"], "", {"zone_tick": 0.7, "zone_duration": 2.8, "poise_damage": 4.0}],
	&"water": ["Tide Slam", "Water breaks out of the ground and washes foes back two times. Foes are slow while they stand in it.",
		["soaked"], "soaked", {"zone_tick": 0.8, "zone_duration": 1.6, "poise_damage": 8.0, "knockback": 120.0}],
}


func _initialize() -> void:
	if not ResourceLoader.exists("res://data/status/held.tres"): # (a thorn round the leg: it stands, but can still bite)
		var s := StatusEffectData.new()
		s.id = &"root"
		s.display_name = "Held"
		s.kind = StatusEffectData.Kind.CROWD
		s.cc_category = &"root"
		s.duration = 1.8
		s.refresh = StatusEffectData.Refresh.IGNORE
		_save(s, "res://data/status/held.tres")
	var wc := load(CLASS) as WeaponClass
	for element: StringName in KINDS:
		var path := "res://data/attacks/shield_slam_%s.tres" % element
		if not ResourceLoader.exists(path):
			_attack(element, KINDS[element], path)
		wc.element_finishers["%s/HHH" % element] = load(path)
	_save(wc, CLASS)
	print("element slams built")
	quit()


func _attack(element: StringName, of: Array, path: String) -> void:
	var field_path := "res://data/attacks/slam_field_%s.tres" % element
	if not ResourceLoader.exists(field_path):
		var f := AttackData.new()
		f.id = StringName("slam_field_" + element)
		f.display_name = of[0]
		f.delivery = AttackData.Delivery.ZONE
		f.shape = AttackData.Shape.CIRCLE
		f.damage_scale = 0.0 # (what the sword and the gear carry of the element, nothing more)
		f.damage_split = {element: 1.0}
		f.reach = 68.0
		f.stagger_power = 0.8
		f.knockback = 0.0
		f.hitstop = 0.05
		var statuses: Array[StatusEffectData] = []
		for id: String in of[2]:
			statuses.append(load("res://data/status/%s.tres" % id))
		f.status_effects = statuses
		var amounts := PackedFloat32Array()
		amounts.resize(statuses.size())
		amounts.fill(1.0)
		f.status_amounts = amounts
		for key: String in of[4]:
			f.set(key, of[4][key])
		_save(f, field_path)
	var a := (load(SLAM) as AttackData).duplicate() as AttackData
	a.id = StringName("shield_slam_" + element)
	a.display_name = of[0]
	a.description = of[1]
	a.callout = of[0] + "!"
	a.look = element
	a.events = {2: [&"element_charge"], 3: [&"windup_peak"], 4: [&"whoosh"], 5: [&"impact", &"element_slam", &"dust"]}
	a.trail_color = Elements.color(element)
	a.camera_shake = 0.0 # (ElementSlam shakes it, hit or miss)
	a.field = load(field_path)
	if of[3] != "":
		a.field_status = load("res://data/status/%s.tres" % of[3])
	_save(a, path)


func _save(r: Resource, path: String) -> void:
	r.take_over_path(path)
	var err := ResourceSaver.save(r, path)
	assert(err == OK, path)
