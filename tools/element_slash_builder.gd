extends SceneTree
## The Crushing Slash by element, as data (docs/combat.md): seven attacks, the line each runs on through, what it leaves on a foe, and their place in the
## Sword & Shield class. What is there already is kept (designer edits). Run after tools/make_element_slash_art.py and an import:
##   godot --headless --path . --script res://tools/element_slash_builder.gd

const SLASH := "res://data/attacks/crushing_slash.tres"
const CLASS := "res://data/weapon_classes/sword_shield.tres"
## element -> name, words, [status: id, name, kind, stat or damage type, strength, seconds, tick], poise of the line, what else
const KINDS := {
	&"fire": ["Burning Slash", "Fire runs along the ground and stays for a moment. Foes in it keep burning.",
		["burning", "Burning", &"dot", &"fire", 1.0, 3.0, 1.0], 5.0, {"zone_tick": 0.9, "zone_duration": 1.8}],
	&"frost": ["Frost Slash", "Ice breaks out of the ground in a line. Foes it hits are cold and slow for three seconds.",
		["chilled", "Chilled", &"stat", &"speed", -0.5, 3.0, 1.0], 8.0, {}],
	&"lightning": ["Thunder Slash", "Lightning runs along the ground and jumps to two more foes nearby. They are slow for a moment.",
		["shocked", "Shocked", &"stat", &"speed", -0.5, 1.2, 1.0], 8.0, {"stagger_power": 2.0}],
	&"earth": ["Earthbreaker", "Rock bursts out of the ground. It pushes foes back and puts them off balance: they are easier to stun.",
		["off_balance", "Off Balance", &"stat", &"poise_taken", 0.35, 5.0, 1.0], 22.0, {"knockback": 150.0, "stagger_power": 2.6}],
	&"holy": ["Slash of Dawn", "Light breaks out of the ground. Foes it hits can't see for a moment, and stop.",
		[], 8.0, {"crowd_control": &"stun", "cc_duration": 0.7}],
	&"dark": ["Shadow Slash", "Black claws grab at foes and leave a curse. Everything hurts them more for five seconds.",
		["cursed", "Cursed", &"stat", &"damage_taken", 0.2, 5.0, 1.0], 6.0, {}],
	&"blood": ["Blood Slash", "The cut opens the ground red. Foes in its way keep bleeding, and each one gives you back a little health.",
		["deep_wound", "Deep Wound", &"dot", &"blood", 1.0, 4.0, 0.5], 6.0, {"gives_health": 3.0}],
	&"nature": ["Ivy Slash", "Green things shoot up out of the ground in a line and hold foes in place.",
		["held", "Held", &"stat", &"speed", 0.0, 1.8, 1.0], 8.0, {}],
	&"wind": ["Gale Slash", "A hard wind runs ahead of the blade. It throws foes far back and leaves them easy to stun.",
		["windswept", "Windswept", &"stat", &"poise_taken", 0.3, 4.0, 1.0], 10.0, {"knockback": 230.0, "stagger_power": 2.0, "reach": 92.0}],
	&"bone": ["Bone Slash", "Bones burst out of the ground. Splinters stick in the armor of foes and make it weaker.",
		["splintered", "Splintered", &"stat", &"armor_weakened", 0.25, 5.0, 1.0], 14.0, {"damage_scale": 0.25}],
	&"poison": ["Venom Slash", "Venom boils up in a line and stays for a while. Foes in it are poisoned.",
		["poisoned", "Poisoned", &"dot", &"poison", 1.0, 7.0, 1.0], 5.0, {"zone_tick": 0.6, "zone_duration": 1.8}],
	&"water": ["Tide Slash", "A wave runs ahead of the blade. It pushes foes back and leaves them wet and slow.",
		["soaked", "Soaked", &"stat", &"speed", -0.35, 4.0, 1.0], 9.0, {"knockback": 160.0, "reach": 86.0}],
}


func _initialize() -> void:
	var wc := load(CLASS) as WeaponClass
	for element: StringName in KINDS:
		var of: Array = KINDS[element]
		var path := "res://data/attacks/crushing_slash_%s.tres" % element
		if not ResourceLoader.exists(path):
			_attack(element, of, path)
		wc.element_finishers["%s/HHL" % element] = load(path)
	_save(wc, CLASS)
	print("element slashes built")
	quit()


func _attack(element: StringName, of: Array, path: String) -> void:
	var line := AttackData.new()
	line.id = StringName("slash_line_" + element)
	line.display_name = of[0]
	line.delivery = AttackData.Delivery.ZONE
	line.shape = AttackData.Shape.LINE
	line.damage_scale = 0.0 # (what the sword and the gear carry of the element, nothing more)
	line.damage_split = {element: 1.0}
	line.reach = 78.0
	line.width = 13.0
	line.poise_damage = of[3]
	line.stagger_power = 1.2
	line.knockback = 20.0
	line.hitstop = 0.04
	line.zone_tick = 1.0
	line.zone_duration = 1.0
	for key: String in of[4]:
		line.set(key, of[4][key])
	if not (of[2] as Array).is_empty():
		line.status_effects = [_status(element, of[2])] as Array[StatusEffectData]
		line.status_amounts = PackedFloat32Array([1.0])
	var line_path := "res://data/attacks/slash_line_%s.tres" % element
	if not ResourceLoader.exists(line_path):
		_save(line, line_path)
	var a := (load(SLASH) as AttackData).duplicate() as AttackData
	a.id = StringName("crushing_slash_" + element)
	a.display_name = of[0]
	a.description = of[1] + " Like every Crushing Slash it also splits armor."
	a.callout = of[0] + "!"
	a.look = element
	a.field = load(line_path)
	var events := a.events.duplicate(true)
	events[7] = (events[7] as Array) + [&"element_slash"]
	a.events = events
	_save(a, path)


func _status(element: StringName, of: Array) -> StatusEffectData:
	var path := "res://data/status/%s.tres" % of[0]
	if ResourceLoader.exists(path):
		return load(path)
	var s := StatusEffectData.new()
	s.id = StringName(of[0])
	s.display_name = of[1]
	s.look = element
	s.strength = of[4]
	s.duration = of[5]
	if of[2] == &"dot":
		s.kind = StatusEffectData.Kind.DOT
		s.damage_type = of[3]
		s.tick_interval = of[6]
	else:
		s.stat = of[3]
	_save(s, path)
	return s


func _save(r: Resource, path: String) -> void:
	r.take_over_path(path)
	var err := ResourceSaver.save(r, path)
	assert(err == OK, path)
