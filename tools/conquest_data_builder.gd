extends SceneTree
## Makes the figurines, abilities, bonuses and rules of Crown & Conquest once (docs/conquest.md); files that are there are kept
## (designer edits), unless run with `-- force`. godot --headless --path . --script res://tools/conquest_data_builder.gd

const A := FigurineAbility.Aim
const R := FigurineData.Role
const D := FigurineEffect.Kind.DAMAGE
const H := FigurineEffect.Kind.HEAL
const S := FigurineEffect.Kind.SHIELD
const ST := FigurineEffect.Kind.STATUS
const OUT := "res://data/conquest/"

const ABILITIES := { # name, words, aim, effects [kind, power, status, seconds], {the rest}
	"sweep": ["Wide Sweep", "Hits all enemies around him.", A.AROUND, [[D, 1.5]], {}],
	"dare": ["Come On!", "All enemies near must fight him. A shield covers him.", A.AROUND, [[ST, 0.0, "taunt", 3.0]], {"radius": 2, "self": [[S, 0.18]]}],
	"brace": ["Brace", "Stops riders who charge at him, and hurts them badly.", A.BRACE, [[ST, 0.0, "stun", 1.8]], {"power": 0.4}],
	"pinning_shot": ["Pinning Shot", "A strong arrow. The enemy can not walk for a while.", A.TARGET, [[D, 2.2], [ST, 0.0, "root", 2.0]], {"reach": 5}],
	"lance_charge": ["Charge", "Rides fast into the enemy. Hits hard and stuns.", A.CHARGE, [[D, 2.4], [ST, 0.0, "stun", 1.2]], {"reach": 9, "cooldown": 5.0}],
	"royal_order": ["Royal Order", "Friends near hit harder and wear better armor for a while.", A.FRIENDS, [[ST, 0.25, "might", 5.0], [ST, 3.0, "guard", 5.0]], {"radius": 2}],
	"mend": ["Healing Hands", "Heals the friend who is hurt the most.", A.FRIEND, [[H, 5.5]], {"reach": 4, "cooldown": 2.0}],
	"raise_banner": ["Raise the Banner", "Friends near hit faster and get a small shield.", A.FRIENDS, [[ST, 0.28, "haste", 4.0], [S, 0.08]], {"radius": 2}],
	"deep_frost": ["Deep Frost", "Ice holds an enemy and those beside it.", A.AREA, [[D, 1.1], [ST, 0.0, "freeze", 1.4]], {"reach": 4}],
	"fire_pot": ["Fire Pot", "Breaks on a tile. All enemies there burn.", A.AREA, [[D, 1.3], [ST, 0.45, "burn", 4.0]], {"reach": 4}],
	"backstab": ["Out of the Dark", "Jumps to a weak enemy at the back. His knife is poisoned.", A.LEAP, [[D, 1.9], [ST, 0.3, "poison", 4.0]], {"reach": 9, "cooldown": 6.0}],
	"torn_flesh": ["Torn Flesh", "Every hit leaves a wound that bleeds.", A.ON_HIT, [[ST, 0.22, "bleed", 3.0]], {}],
	"ground_slam": ["Ground Slam", "Hits the ground. All enemies around are stunned.", A.AROUND, [[D, 1.2], [ST, 0.0, "stun", 1.2]], {"cooldown": 5.0}],
	"rise_again": ["Up Again", "Falls, and gets up again. Once.", A.RISE, [], {"power": 0.5}],
	"grave_arrows": ["Grave Arrows", "Old, dirty arrows. Every hit is poison.", A.ON_HIT, [[ST, 0.18, "poison", 3.0]], {}],
	"call_bones": ["Wake the Dead", "Two skeletons come to help.", A.CALL, [], {"summons": "called_bones", "count": 2, "cooldown": 6.0}],
}
# name, words, role, faction, cost, [health, armor, magic, steady], [damage, kind, attacks/s, range, crit], tiles/s, ability, [energy max, start, per attack]
const UNITS := {
	"man_at_arms": ["Man-at-Arms", "A trained soldier with a good sword.", R.WARRIOR, "crown", 2, [90, 2, 0, 0.0], [9.5, &"slash", 0.9, 1, 0.08], 1.6, "sweep", [50, 10, 10]],
	"pikeman": ["Pikeman", "His long pike keeps riders away.", R.SPEARMAN, "crown", 2, [82, 1, 0, 0.0], [10, &"pierce", 0.8, 2, 0.05], 1.4, "brace", [0, 0, 0]],
	"longbowman": ["Longbowman", "He hits an apple at a hundred steps.", R.ARCHER, "crown", 2, [44, 0, 0, 0.0], [8, &"pierce", 0.8, 5, 0.12], 1.4, "pinning_shot", [60, 10, 10]],
	"shield_warden": ["Shield Warden", "A wall with legs. He stands in front.", R.TANK, "crown", 3, [142, 5, 2, 0.2], [7.5, &"blunt", 0.7, 1, 0.03], 1.3, "dare", [60, 45, 8]],
	"lancer": ["Lancer", "A knight on a war horse. He likes a long run.", R.CAVALRY, "crown", 4, [166, 3, 1, 0.1], [16.5, &"pierce", 0.85, 1, 0.08], 2.3, "lance_charge", [60, 60, 8]],
	"king": ["Old King", "He leads from behind his men. They fight better when he watches.", R.COMMANDER, "crown", 4, [175, 4, 3, 0.3], [16, &"slash", 0.8, 1, 0.1], 1.3, "royal_order", [60, 40, 8]],
	"standard_bearer": ["Banner Bearer", "Where the banner stands, nobody runs away.", R.SUPPORT, "cloister", 2, [66, 1, 2, 0.1], [5, &"blunt", 0.8, 2, 0.05], 1.5, "raise_banner", [50, 30, 8]],
	"monk": ["Healing Monk", "Clean cloth, warm hands, a long prayer.", R.HEALER, "cloister", 3, [62, 0, 3, 0.1], [5.5, &"holy", 0.7, 3, 0.03], 1.5, "mend", [30, 15, 10]],
	"frost_scholar": ["Frost Scholar", "He read one book too many about winter.", R.CONTROLLER, "cloister", 3, [66, 0, 4, 0.1], [9, &"frost", 0.7, 4, 0.05], 1.4, "deep_frost", [55, 25, 10]],
	"fire_brewer": ["Fire Brewer", "Oil, tar and a clay pot. Stand back.", R.ARCHER, "cloister", 3, [56, 0, 2, 0.0], [9.5, &"fire", 0.7, 4, 0.05], 1.4, "fire_pot", [55, 20, 10]],
	"goblin_knife": ["Goblin Knife", "You see him when it is too late.", R.ASSASSIN, "wilds", 3, [76, 0, 1, 0.0], [12, &"slash", 1.2, 1, 0.22], 2.2, "backstab", [50, 50, 6]],
	"werewolf": ["Werewolf", "By day he is a baker. This is not the day.", R.MONSTER, "wilds", 4, [160, 1, 1, 0.1], [13, &"slash", 1.15, 1, 0.12], 2.4, "torn_flesh", [0, 0, 0]],
	"ogre": ["Marsh Ogre", "Big, slow and in a bad mood.", R.MONSTER, "wilds", 5, [255, 2, 0, 0.3], [21, &"blunt", 0.55, 1, 0.05], 1.3, "ground_slam", [60, 20, 14]],
	"bone_soldier": ["Bone Soldier", "He has died before. He did not like it.", R.WARRIOR, "grave", 1, [38, 1, 0, 0.0], [6.5, &"slash", 0.85, 1, 0.05], 1.5, "rise_again", [0, 0, 0]],
	"bone_archer": ["Bone Archer", "No eyes, and still he hits.", R.ARCHER, "grave", 2, [46, 0, 1, 0.0], [7.5, &"pierce", 0.85, 5, 0.05], 1.4, "grave_arrows", [0, 0, 0]],
	"necromancer": ["Necromancer", "He is never alone for long.", R.SUMMONER, "grave", 4, [90, 0, 3, 0.1], [10, &"dark", 0.7, 3, 0.05], 1.4, "call_bones", [60, 50, 10]],
	"called_bones": ["Woken Bones", "Somebody called. They came.", R.WARRIOR, "grave", 1, [28, 0, 0, 0.0], [5, &"slash", 0.85, 1, 0.03], 1.6, "", [0, 0, 0]],
}
const SYNERGIES := { # name, words, kind, key, steps, bonuses, for all
	"crown": ["Crown", "Soldiers of the king wear better armor.", 0, "crown", [3, 5], [{"armor": 1.0, "health": 5}, {"armor": 2.0, "health": 12}], false],
	"cloister": ["Cloister", "A prayer covers them. Their abilities come sooner.", 0, "cloister", [2, 4], [{"shield": 12, "energy": 10}, {"shield": 22, "energy": 20, "magic": 2.0}], false],
	"wilds": ["Wilds", "Hungry things hit harder and run faster.", 0, "wilds", [2, 3], [{"damage": 10, "move": 10}, {"damage": 20, "move": 15}], false],
	"grave": ["Grave", "The dead heal by themselves and fear nothing.", 0, "grave", [2, 3], [{"regen": 1.0, "steady": 20}, {"regen": 2.0, "steady": 40, "damage": 10}], false],
	"warrior": ["Brothers in Arms", "Many warriors, more health.", 1, "warrior", [3, 5], [{"health": 10}, {"health": 20}], false],
	"spearman": ["Pike Block", "Pikes together hit harder.", 1, "spearman", [2, 3], [{"damage": 12, "armor": 1.0}, {"damage": 20, "armor": 2.0}], false],
	"archer": ["Many Bows", "More archers, more lucky shots.", 1, "archer", [3, 5], [{"crit": 10}, {"crit": 20}], false],
	"tank": ["Strong Wall", "Tanks protect the whole army a little.", 1, "tank", [2], [{"armor": 1.0}], true],
	"cavalry": ["Thunder", "Riders together are faster and stronger.", 1, "cavalry", [2, 3], [{"health": 10, "damage": 10}, {"health": 15, "damage": 20}], false],
	"monster": ["The Pack", "Monsters together lose their fear.", 1, "monster", [2, 3], [{"speed": 10}, {"speed": 20}], false],
	"shield_wall": ["Shield Wall", "3 or more fighters on foot, side by side.", 2, "shield_wall", [3, 5], [{"armor": 1.5}, {"armor": 2.5}], false],
	"bow_line": ["Bow Line", "3 or more archers, side by side.", 2, "bow_line", [3, 4], [{"damage": 10}, {"damage": 16}], false],
	"bodyguard": ["Bodyguard", "A leader with 3 or more friends around him.", 2, "bodyguard", [4, 6], [{"health": 10}, {"health": 15, "armor": 1.0}], false],
	"wedge": ["Wedge", "A rider with a friend behind him on each side.", 2, "wedge", [3], [{"damage": 15, "move": 15}], false],
}

var _force := false


func _initialize() -> void:
	_force = "force" in OS.get_cmdline_user_args()
	for folder: String in ["abilities", "units", "synergies"]:
		DirAccess.make_dir_recursive_absolute(OUT + folder)
	_save(ConquestRules.new(), "rules")
	var made := {}
	for id: String in ABILITIES:
		var v: Array = ABILITIES[id]
		var a := FigurineAbility.new()
		var more: Dictionary = v[4]
		a.id = StringName(id)
		a.display_name = v[0]
		a.words = v[1]
		a.aim = v[2]
		a.effects = _effects(v[3])
		a.self_effects = _effects(more.get("self", []))
		for k: String in ["radius", "reach", "power", "cooldown", "count"]:
			if more.has(k):
				a.set(k, more[k])
		a.summons = StringName(more.get("summons", ""))
		_save(a, "abilities/" + id)
		made[id] = load(OUT + "abilities/%s.tres" % id)
	for id: String in UNITS:
		var v: Array = UNITS[id]
		var d := FigurineData.new()
		d.id = StringName(id)
		d.display_name = v[0]
		d.words = v[1]
		d.role = v[2]
		d.faction = StringName(v[3])
		d.cost = v[4]
		d.health = v[5][0]
		d.armor = v[5][1]
		d.magic_resist = v[5][2]
		d.status_resist = v[5][3]
		d.damage = v[6][0]
		d.damage_kind = v[6][1]
		d.attack_speed = v[6][2]
		d.attack_range = v[6][3]
		d.crit_chance = v[6][4]
		d.move_speed = v[7]
		if v[8] != "":
			d.ability = made[v[8]]
		d.energy_max = v[9][0]
		d.energy_start = v[9][1]
		d.energy_per_attack = v[9][2]
		d.one_only = id == "king"
		d.called_only = id.begins_with("called_")
		_save(d, "units/" + id)
	for id: String in SYNERGIES:
		var v: Array = SYNERGIES[id]
		var s := FigurineSynergy.new()
		s.id = StringName(id)
		s.display_name = v[0]
		s.words = v[1]
		s.kind = v[2]
		s.key = StringName(v[3])
		s.steps = PackedInt32Array(v[4])
		s.bonuses.assign(v[5])
		s.for_all = v[6]
		_save(s, "synergies/" + id)
	quit()


func _effects(list: Array) -> Array[FigurineEffect]:
	var out: Array[FigurineEffect] = []
	for v: Array in list:
		var x := FigurineEffect.new()
		x.kind = v[0]
		x.power = v[1]
		if v.size() > 2:
			x.status = StringName(v[2])
			x.seconds = v[3]
		out.append(x)
	return out


func _save(r: Resource, file: String) -> void:
	var path := OUT + file + ".tres"
	if ResourceLoader.exists(path) and not _force:
		return
	r.take_over_path(path)
	var err := ResourceSaver.save(r, path)
	if err != OK:
		print(path, " ", error_string(err))
