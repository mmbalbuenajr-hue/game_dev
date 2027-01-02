extends SceneTree
## Puts the later weapon classes into the game (docs/weapons.md): their attacks, boons, classes and weapons, out of tools/classes/<class>.gd (one file each: everything about a
## class that is a number or a word). Their movements: tools/moves_<class>.py, tools/make_moves.py. Data files that exist are kept (designer edits); `-- again` makes them
## all anew, `-- again greatsword` only that class's. Run it after an import; run an import afterwards.
##   godot --headless --path . --script res://tools/weapon_classes_builder.gd [-- again [class]]

const CLASSES: Array[String] = ["greatsword", "bow", "staff", "gauntlet", "daggers", "spear", "battleaxe"]
## Every armor set (and the three old ones without an element): element, what its sword adds, tint of the aura
const SETS := "res://data/sets/%s.tres"

var again: bool = false
var only: String = ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	again = "again" in args
	for a in args:
		if a in CLASSES:
			only = a
	_boon({"id": "tempered", "display_name": "Battle Temper", "duration": 9.0, "stats": {&"damage_dealt": 0.04}, "max_stacks": 5, "refresh": 1, "shows": &"none"})
	for c in CLASSES:
		if (only == "" or only == c) and ResourceLoader.exists("res://tools/classes/%s.gd" % c):
			_class(load("res://tools/classes/%s.gd" % c))
	quit()


func _wants(path: String) -> bool:
	return again or not ResourceLoader.exists(path)


func _put(a: Resource, what: Dictionary) -> void:
	for key: String in what:
		var v: Variant = what[key]
		if key == "hit_frames":
			v = PackedInt32Array(v)
		elif key == "sweep":
			v = PackedFloat32Array(v)
		elif key in ["strengths", "weaknesses", "skills"]:
			v = PackedStringArray(v)
		elif v is Dictionary:
			v = (v as Dictionary).duplicate(true)
		assert(key in a, key)
		a.set(key, v)


func _boon(of: Dictionary) -> StatusEffectData:
	var path := "res://data/status/%s.tres" % of["id"]
	if _wants(path):
		var s := StatusEffectData.new()
		_put(s, of)
		_save(s, path)
	return load(path)


## The blade's angle from the aim at the end of each of its hit frames: whoever it has passed by then is hit (AttackData.sweep).
func _sweep(clip: String, frames: PackedInt32Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for f in frames:
		var w := CharacterMoves.way(clip, f + 0.9)
		out.append(snappedf(rad_to_deg(atan2(w.x, w.y)), 0.1))
	return out


func _attack(id: String, of: Dictionary, skill: bool) -> AttackData:
	var path := "res://data/attacks/%s.tres" % id
	if _wants(path):
		var a := AttackData.new()
		a.id = StringName(id)
		a.animation = StringName(id)
		a.input = &"skill" if skill else &"light"
		a.finisher_sequence = id if skill else ""
		a.extra_share = -1.0
		var more := of.duplicate()
		for key: String in ["gives", "status", "swept"]:
			more.erase(key)
		_put(a, more)
		if of.has("gives"):
			a.gives = _boon(of["gives"])
		if of.has("status"):
			var all: Array[StatusEffectData] = []
			for s: Variant in of["status"]:
				all.append(_boon(s) if s is Dictionary else load("res://data/status/%s.tres" % s))
			a.status_effects = all
			var amounts := PackedFloat32Array()
			for i in all.size():
				amounts.append(float(all[i].buildup_threshold) if all[i].buildup_threshold > 0.0 else 1.0)
			a.status_amounts = amounts
		if of.get("swept", false):
			a.sweep = _sweep(String(a.animation), a.hit_frames)
		_save(a, path)
	return load(path)


func _class(c: GDScript) -> void:
	var data: Dictionary = c.get_script_constant_map()
	var id: String = data["ID"]
	var path := "res://data/weapon_classes/%s.tres" % id
	var wc: WeaponClass = load(path) if ResourceLoader.exists(path) else WeaponClass.new()
	wc.id = StringName(id)
	_put(wc, data["CLASS"])
	var clips := {}
	for what: StringName in WeaponClass.STANCE:
		clips[what] = StringName("%s_%s" % [data["PRE"], what])
	wc.clips = clips
	wc.chains = {}
	for input: StringName in data["CHAINS"]:
		var row: Array[AttackData] = []
		for blow: String in data["CHAINS"][input]:
			row.append(_attack(blow, data["BLOWS"][blow], false))
		wc.chains[input] = row
	for blow: String in data["BLOWS"]: # (which click it hangs on)
		var a := _attack(blow, data["BLOWS"][blow], false)
		if blow in data["CHAINS"][&"heavy"] and not blow in data["CHAINS"][&"light"] and a.input != &"heavy":
			a.input = &"heavy"
			_save(a, a.resource_path)
	var names := PackedStringArray()
	wc.finishers = {}
	for skill: String in data["SKILLS"]:
		var of: Dictionary = (data["SKILLS"][skill] as Dictionary).duplicate()
		wc.skill_rests[skill] = of["rests"] if again else wc.skill_rests.get(skill, of["rests"])
		wc.skill_mana[skill] = of["mana"] if again else wc.skill_mana.get(skill, of["mana"])
		of.erase("rests")
		of.erase("mana")
		wc.finishers[skill] = _attack(skill, of, true)
		names.append(skill)
	wc.skills = names
	_save(wc, path)
	var made := _weapons(data, load(path))
	print(id, ": ", data["BLOWS"].size(), " blows, ", names.size(), " skills, ", made, " weapons")


## Its weapons, one for every armor set: what the set's sword is, in this shape.
func _weapons(data: Dictionary, wc: WeaponClass) -> int:
	var words: Dictionary = data["WEAPONS"]
	var grips: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rig/%ss.json" % data["ID"])) if FileAccess.file_exists("res://data/rig/%ss.json" % data["ID"]) else {}
	var n := 0
	for set_: String in words:
		var path := "res://data/items/%s_%s.tres" % [set_, data["ID"]]
		n += 1
		if not _wants(path):
			continue
		var item := ItemData.new()
		var sword := load("res://data/items/%s_sword.tres" % set_) as ItemData if ResourceLoader.exists("res://data/items/%s_sword.tres" % set_) else null
		var plain := load("res://data/items/knight_sword.tres") as ItemData
		_put(item, data["ITEM"])
		item.id = StringName("%s_%s" % [set_, data["ID"]])
		item.display_name = words[set_][0]
		item.description = words[set_][1]
		item.kind = ItemData.Kind.WEAPON
		item.slot = ItemData.Slot.PRIMARY
		item.use_animation = &"attack_strike"
		item.weapon_class = wc
		# an elemental sword cuts with three quarters of the steel one's weight and adds its element; so does this
		var full := item.base_damage
		if sword and not sword.extra_damage.is_empty():
			item.base_damage = snappedf(full * sword.base_damage / plain.base_damage, 0.1)
			for type: StringName in sword.extra_damage:
				item.extra_damage[type] = snappedf(float(sword.extra_damage[type]) * full / plain.base_damage, 0.1)
			item.aura = sword.aura
			item.aura_tint = sword.aura_tint
		var held := "res://assets/art/items/%s_%s_held.png" % [set_, data["ID"]]
		item.held_texture = load(held)
		item.icon = load("res://assets/art/items/%s_%s.png" % [set_, data["ID"]])
		if grips.has(set_):
			item.grip = Vector2(grips[set_][0], grips[set_][1])
		_save(item, path)
		var set_path := SETS % set_
		if ResourceLoader.exists(set_path): # (so that it has the set's element, and lies with it in the armoury)
			var of := load(set_path) as ArmorSet
			var all := of.weapons.filter(func(w: ItemData) -> bool: return w != null and w.id != item.id)
			all.append(load(path))
			of.weapons.assign(all)
			_save(of, set_path)
	return n


func _save(r: Resource, path: String) -> void:
	r.take_over_path(path)
	var err := ResourceSaver.save(r, path)
	assert(err == OK, path)
