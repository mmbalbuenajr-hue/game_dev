extends SceneTree
## Makes the goblins' data: once, existing files are kept (designer edits); `-- again` writes them anew.
## godot --headless --path . --script res://tools/goblin_builder.gd

const ITEMS := "res://data/items/%s.tres"
const MONSTERS := "res://data/monsters/goblin_%s.tres"
const BANDS := "res://data/monsters/goblins/bands/%s.tres"
const NEW_ITEMS := {
	"goblin_tooth": ["Goblin Tooth", "Yellow, crooked and not clean. The town pays a coin or two for each."],
	"crude_iron": ["Crude Iron", "Bad iron from a goblin's fire. Melt it again and it is good iron."],
	"witch_ember": ["Witch Ember", "It burns green and never goes out. It is not hot. Do not lick it."],
	"war_token": ["War Token", "The sign of a goblin warchief. Now they have no chief. You have this."],
}
const S := MonsterMove.Kind.STRIKE
const L := MonsterMove.Kind.LINE
const R := MonsterMove.Kind.RING
## what a move has besides the defaults of MonsterMove
const MOVES := {
	"grunt": [
		{"id": &"chop", "kind": S, "clip": "chop", "damage": 5.0, "reach": 27.0, "width": 100.0, "to_range": 25.0, "cooldown": 1.0, "rest": 1.1, "lunge": 90.0},
		{"id": &"leap", "kind": MonsterMove.Kind.LEAP, "clip": "leap", "damage": 7.0, "reach": 72.0, "width": 15.0, "from_range": 36.0, "to_range": 76.0, "cooldown": 7.0, "weight": 0.7, "rest": 1.4, "push": 40.0},
	],
	"spear": [
		{"id": &"thrust", "kind": L, "clip": "thrust", "damage": 7.0, "reach": 44.0, "width": 5.0, "to_range": 42.0, "cooldown": 1.0, "rest": 1.0, "lunge": 85.0},
		{"id": &"thrusts", "kind": L, "clip": "thrusts", "damage": 6.0, "reach": 44.0, "width": 5.0, "to_range": 46.0, "cooldown": 6.0, "weight": 0.8, "rest": 1.4, "lunge": 105.0},
	],
	"archer": [
		{"id": &"shoot", "kind": MonsterMove.Kind.SHOT, "clip": "shoot", "damage": 6.0, "from_range": 44.0, "to_range": 200.0, "cooldown": 1.2, "rest": 1.3, "shot_speed": 200.0},
		{"id": &"volley", "kind": MonsterMove.Kind.SHOT, "clip": "shoot", "speed": 0.72, "damage": 5.0, "count": 3, "spread": 15.0, "from_range": 50.0, "to_range": 170.0, "cooldown": 9.0, "weight": 0.8, "rest": 1.7, "shot_speed": 190.0},
		{"id": &"hop", "kind": MonsterMove.Kind.HOP, "clip": "hop", "to_range": 34.0, "cooldown": 4.5, "weight": 4.0, "rest": 0.5, "next": [&"shoot"], "next_chance": 0.7},
	],
	"shaman": [
		{"id": &"bolt", "kind": MonsterMove.Kind.SHOT, "clip": "bolt", "shot": &"fire", "damage": 8.0, "from_range": 30.0, "to_range": 200.0, "cooldown": 1.8, "rest": 1.2, "shot_speed": 125.0},
		{"id": &"witchfire", "kind": MonsterMove.Kind.GROUND, "clip": "plant", "damage": 12.0, "width": 24.0, "late": 0.95, "to_range": 210.0, "cooldown": 7.5, "weight": 1.2, "rest": 1.3},
		{"id": &"mend", "kind": MonsterMove.Kind.MEND, "clip": "pray", "damage": 16.0, "reach": 140.0, "to_range": 260.0, "cooldown": 9.0, "weight": 2.5, "rest": 0.8},
		{"id": &"raise", "kind": MonsterMove.Kind.RAISE, "clip": "pray", "speed": 0.85, "count": 2, "reach": 160.0, "to_range": 260.0, "cooldown": 17.0, "weight": 4.0, "rest": 1.2},
	],
	"brute": [
		{"id": &"sweep", "kind": S, "clip": "sweep", "damage": 12.0, "reach": 50.0, "width": 190.0, "to_range": 44.0, "cooldown": 2.2, "rest": 1.0, "push": 150.0, "lunge": 60.0, "next": [&"slam"], "next_chance": 0.4, "shake": 0.8},
		{"id": &"slam", "kind": R, "clip": "slam", "damage": 16.0, "reach": 34.0, "width": 31.0, "to_range": 54.0, "cooldown": 4.0, "rest": 1.4, "push": 120.0, "shake": 2.6, "sign": true},
		{"id": &"charge", "kind": MonsterMove.Kind.CHARGE, "clip": "bellow", "damage": 15.0, "reach": 200.0, "width": 13.0, "from_range": 72.0, "to_range": 210.0, "cooldown": 10.0, "weight": 1.6, "rest": 1.6, "push": 250.0, "sign": true, "shake": 0.0},
	],
	"warchief": [
		{"id": &"cleave", "kind": S, "clip": "cleave", "damage": 13.0, "reach": 56.0, "width": 175.0, "to_range": 50.0, "cooldown": 1.2, "rest": 1.0, "push": 90.0, "lunge": 90.0, "next": [&"backhand"], "next_chance": 0.75, "shake": 0.8},
		{"id": &"backhand", "kind": S, "clip": "backhand", "damage": 13.0, "reach": 56.0, "width": 175.0, "to_range": 62.0, "only_next": true, "rest": 1.1, "push": 110.0, "lunge": 110.0, "next": [&"split", &"whirl"], "next_chance": 0.5, "shake": 0.8},
		{"id": &"split", "kind": L, "clip": "slam", "speed": 1.05, "damage": 18.0, "reach": 128.0, "width": 11.0, "to_range": 118.0, "cooldown": 6.0, "rest": 1.5, "push": 120.0, "shake": 3.0, "sign": true},
		{"id": &"leap", "kind": MonsterMove.Kind.LEAP, "clip": "leap", "damage": 18.0, "reach": 165.0, "width": 36.0, "from_range": 58.0, "to_range": 180.0, "cooldown": 8.0, "weight": 1.6, "rest": 1.5, "push": 170.0, "shake": 3.6, "sign": true},
		{"id": &"war_cry", "kind": MonsterMove.Kind.CALL, "clip": "roar", "count": 3, "to_range": 320.0, "below": 0.75, "cooldown": 28.0, "weight": 8.0, "rest": 0.6, "shake": 1.6},
		{"id": &"whirl", "kind": MonsterMove.Kind.SPIN, "clip": "cleave", "speed": 0.62, "damage": 11.0, "reach": 50.0, "late": 2.4, "to_range": 90.0, "below": 0.5, "cooldown": 13.0, "weight": 2.0, "rest": 2.4, "push": 130.0},
	],
}
const WEAK := {&"blood": 1.5, &"blunt": 1.0, &"bone": 1.2, &"dark": 1.0, &"earth": 1.0, &"fire": 1.2, &"frost": 1.1, &"holy": 1.2, &"lightning": 1.3, &"nature": 1.6, &"pierce": 1.2, &"poison": 1.7, &"slash": 1.3, &"water": 1.0, &"wind": 1.0}
## what differs for each kind (elements: over WEAK)
const KINDS := {
	"grunt": {"body": "grunt", "display_name": "Goblin Grunt", "book_order": 21, "max_health": 17.0, "max_poise": 14.0, "vulnerable_time": 1.8, "stagger_resistance": 0.5, "interrupt_resistance": 1.0, "knockback": 135.0,
		"wander_speed": 22.0, "chase_speed": 62.0, "aggro_radius": 125.0, "leash_radius": 340.0, "attack_range": 20.0, "body_radius": 5.0, "shadow_width": 14.0, "bar_height": 30.0,
		"box": [Rect2(-7, -23, 14, 23), Rect2(-8, -23, 16, 23)], "ground": Vector2(6.0, 4.0), "elements": {},
		"kind": "Goblin", "habitat": "Everywhere in the forest, never alone",
		"lore": "Small, hungry and many. A grunt gets the worst food and the oldest knife. He is brave as long as somebody bigger stands behind him.",
		"advice": "He lifts his blade high before he chops: step to the side. When he bends low, he will jump at you. Kill his leader and he runs.",
		"drops": [["goblin_tooth", 0.55, 1, 1], ["coin", 0.5, 1, 3], ["tattered_leather", 0.3, 1, 1], ["wolf_fang", 0.10, 1, 1], ["wolf_pelt", 0.08, 1, 1], ["torch", 0.05, 1, 1]]},
	"spear": {"body": "spear", "id": &"goblin_spearman", "display_name": "Goblin Spearman", "book_order": 22, "max_health": 26.0, "armor": 2.0, "max_poise": 24.0, "vulnerable_time": 2.0, "stagger_resistance": 0.8, "interrupt_resistance": 1.3, "knockback": 100.0, "guard": 0.7,
		"wander_speed": 20.0, "chase_speed": 52.0, "aggro_radius": 125.0, "leash_radius": 340.0, "attack_range": 32.0, "body_radius": 5.5, "shadow_width": 16.0, "bar_height": 32.0,
		"box": [Rect2(-8, -25, 16, 25), Rect2(-9, -25, 18, 25)], "ground": Vector2(7.0, 4.5), "elements": {&"slash": 1.0, &"pierce": 1.0, &"blunt": 1.4},
		"kind": "Goblin", "habitat": "Hordes and camps",
		"lore": "He was a grunt once, and he lived. So they gave him a helmet, a shield and a long stick with something sharp on it.",
		"advice": "His shield stops cuts from the front. Hit it with something blunt, or get behind him. Some of them stab twice.",
		"drops": [["goblin_tooth", 0.5, 1, 1], ["crude_iron", 0.4, 1, 1], ["coin", 0.6, 2, 4], ["tattered_leather", 0.35, 1, 1], ["wolf_fang", 0.08, 1, 1]]},
	"archer": {"body": "archer", "id": &"goblin_archer", "display_name": "Goblin Archer", "book_order": 23, "max_health": 15.0, "max_poise": 12.0, "vulnerable_time": 1.8, "stagger_resistance": 0.3, "interrupt_resistance": 0.8, "knockback": 140.0,
		"wander_speed": 22.0, "chase_speed": 58.0, "aggro_radius": 165.0, "leash_radius": 360.0, "attack_range": 120.0, "keeps_off": Vector2(72, 150), "body_radius": 5.0, "shadow_width": 14.0, "bar_height": 32.0,
		"box": [Rect2(-8, -25, 16, 25), Rect2(-8, -25, 16, 25)], "ground": Vector2(6.0, 4.0), "elements": {},
		"kind": "Goblin", "habitat": "Behind the others",
		"lore": "Good eyes, thin arms. He makes his own arrows from crow feathers, and he counts them. He wants them back.",
		"advice": "Watch the bow. When the string is back, move. If he waits longer, three arrows come. Get close and he jumps away.",
		"drops": [["goblin_tooth", 0.5, 1, 1], ["coin", 0.55, 1, 4], ["spider_silk", 0.22, 1, 1], ["sticks", 0.4, 1, 3], ["wolf_pelt", 0.08, 1, 1]]},
	"shaman": {"body": "shaman", "id": &"goblin_shaman", "display_name": "Goblin Shaman", "book_order": 24, "max_health": 36.0, "max_poise": 20.0, "vulnerable_time": 2.4, "stagger_resistance": 0.8, "interrupt_resistance": 1.0, "knockback": 90.0,
		"wander_speed": 15.0, "chase_speed": 40.0, "aggro_radius": 165.0, "leash_radius": 340.0, "attack_range": 120.0, "keeps_off": Vector2(84, 150), "body_radius": 5.5, "shadow_width": 17.0, "bar_height": 38.0,
		"box": [Rect2(-8, -26, 16, 26), Rect2(-9, -26, 18, 26)], "ground": Vector2(7.0, 4.5), "elements": {&"poison": 0.6, &"holy": 1.6, &"dark": 0.8},
		"kind": "Goblin", "habitat": "Camps and large hordes",
		"lore": "Old for a goblin. He talks to bones, and he says that they answer. The dead ones near him do get up again, so maybe it is true.",
		"advice": "Kill him first. He heals the others and wakes the dead. When green light shows on the ground, walk out of it. Hit him while he prays.",
		"drops": [["witch_ember", 0.7, 1, 1], ["goblin_tooth", 0.5, 1, 2], ["coin", 0.8, 3, 7], ["heartwood", 0.18, 1, 1], ["slime_gel", 0.2, 1, 2], ["root_fiber", 0.25, 1, 2]]},
	"brute": {"body": "brute", "id": &"goblin_brute", "display_name": "Goblin Brute", "book_order": 25, "max_health": 115.0, "armor": 4.0, "max_poise": 70.0, "poise_resistance": 0.1, "vulnerable_time": 3.0, "stagger_resistance": 2.5, "interrupt_resistance": 4.0, "knockback": 25.0, "cc_resistance": 0.4,
		"wander_speed": 16.0, "chase_speed": 44.0, "aggro_radius": 130.0, "leash_radius": 340.0, "attack_range": 34.0, "body_radius": 9.0, "shadow_width": 32.0, "bar_height": 48.0,
		"box": [Rect2(-13, -39, 26, 39), Rect2(-16, -39, 32, 39)], "ground": Vector2(13.0, 7.0), "elements": {&"blunt": 0.7, &"pierce": 1.3, &"fire": 1.3},
		"kind": "Goblin", "habitat": "Camps and large hordes",
		"lore": "Nobody knows why some goblins do not stop growing. The others give him food and stay out of his way. He carries a tree.",
		"advice": "The red circle shows where the club lands. When he stamps his feet, he will run at you: stand before a tree and step aside. The tree wins.",
		"drops": [["crude_iron", 0.8, 1, 3], ["goblin_tooth", 0.8, 1, 2], ["coin", 0.9, 5, 11], ["boar_hide", 0.45, 1, 1], ["boar_tusk", 0.4, 1, 2], ["boar_meat", 0.5, 1, 2]]},
	"warchief": {"body": "chief", "id": &"goblin_warchief", "display_name": "Goblin Warchief", "book_order": 26, "max_health": 340.0, "armor": 6.0, "max_poise": 130.0, "poise_resistance": 0.2, "vulnerable_time": 3.6, "stagger_resistance": 9.0, "interrupt_resistance": 9.0, "knockback": 10.0, "cc_resistance": 0.7, "is_boss": true,
		"wander_speed": 20.0, "chase_speed": 54.0, "aggro_radius": 190.0, "leash_radius": 420.0, "attack_range": 38.0, "body_radius": 9.0, "shadow_width": 30.0, "bar_height": 56.0,
		"box": [Rect2(-12, -46, 24, 46), Rect2(-15, -46, 30, 46)], "ground": Vector2(12.0, 7.0), "elements": {&"blunt": 1.1, &"slash": 0.9, &"pierce": 1.1, &"poison": 1.2, &"nature": 1.2, &"blood": 1.2},
		"kind": "Goblin", "habitat": "The big tent of a camp",
		"lore": "Every goblin wants to be chief. This one still is. His armor comes from knights who came to his camp before you.",
		"advice": "He comes out when his camp has fallen. One swing is followed by the next, so do not step in after the first. At half his health he gets angry and spins. After the spin he is tired: that is your time.",
		"drops": [["war_token", 1.0, 1, 1], ["crude_iron", 1.0, 3, 5], ["coin", 1.0, 25, 45], ["witch_ember", 0.6, 1, 2], ["goblin_tooth", 1.0, 2, 4]]},
}
## [id, {kind: [least, most]}, how often, from so many tiles off the town, a camp's]
const BANDS_ARE := [
	["scouts", {"grunt": [3, 4], "archer": [0, 1]}, 1.2, 0.0, false],
	["pack", {"grunt": [3, 5], "spearman": [1, 2], "archer": [1, 2]}, 1.6, 0.0, false],
	["spears", {"grunt": [2, 3], "spearman": [3, 4], "archer": [1, 2]}, 1.0, 40.0, false],
	["witch_band", {"grunt": [4, 5], "spearman": [1, 2], "archer": [1, 1], "shaman": [1, 1]}, 1.0, 40.0, false],
	["war_band", {"grunt": [4, 6], "spearman": [2, 3], "archer": [1, 2], "brute": [1, 1]}, 1.0, 60.0, false],
	["great_horde", {"grunt": [5, 7], "spearman": [2, 3], "archer": [2, 3], "shaman": [1, 1], "brute": [1, 1]}, 0.6, 90.0, false],
	["camp_small", {"grunt": [4, 5], "spearman": [2, 3], "archer": [2, 2], "shaman": [1, 1]}, 1.0, 0.0, true],
	["camp_large", {"grunt": [6, 7], "spearman": [3, 4], "archer": [3, 3], "shaman": [1, 2], "brute": [1, 1]}, 1.0, 0.0, true],
]

var again := false


func _initialize() -> void:
	again = "again" in OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://data/monsters/goblins/bands"))
	for id: String in NEW_ITEMS:
		if _keep(ITEMS % id):
			continue
		var it := ItemData.new()
		it.id = StringName(id)
		it.display_name = NEW_ITEMS[id][0]
		it.description = NEW_ITEMS[id][1]
		it.icon = load("res://assets/art/items/%s.png" % id)
		it.max_stack = 9999
		_save(it, ITEMS % id)
	if not _keep("res://data/recipes/trade_crude_iron.tres"):
		var like := load("res://data/recipes/trade_iron_ingot.tres") as Recipe
		var r := like.duplicate() as Recipe
		r.id = &"trade_crude_iron"
		r.ingredients = [load(ITEMS % "crude_iron"), load(ITEMS % "charcoal")] as Array[ItemData]
		r.amounts = PackedInt32Array([2, 1])
		_save(r, "res://data/recipes/trade_crude_iron.tres")
	for name_: String in KINDS:
		_monster(name_, KINDS[name_])
	for row: Array in BANDS_ARE:
		if _keep(BANDS % row[0]):
			continue
		var b := GoblinBand.new()
		b.id = StringName(row[0])
		for kind: String in row[1]:
			b.kinds.append(load(MONSTERS % kind))
			b.least.append(row[1][kind][0])
			b.most.append(row[1][kind][1])
		b.weight = row[2]
		b.from_town = row[3]
		b.camp = row[4]
		_save(b, BANDS % row[0])
	quit()


func _keep(path: String) -> bool:
	return ResourceLoader.exists(path) and not again


func _save(r: Resource, path: String) -> void:
	r.take_over_path(path)
	print(path, " ", error_string(ResourceSaver.save(r, path)))


func _monster(name_: String, k: Dictionary) -> void:
	var file := {"spear": "spearman"}.get(name_, name_) as String
	if _keep(MONSTERS % file):
		return
	var d := MonsterData.new()
	d.id = k.get("id", StringName("goblin_" + file))
	for key: String in k:
		if key not in ["box", "ground", "elements", "drops", "id"]:
			d.set(key, k[key])
	var weak := WEAK.duplicate()
	weak.merge(k["elements"], true)
	d.multipliers = weak
	d.hurt_side = k["box"][0]
	d.hurt_front = k["box"][1]
	d.ground_side = k["ground"]
	d.ground_front = k["ground"]
	d.poise_regen = 7.0
	d.mirror_west = false
	d.brain = load("res://game/monsters/goblins/goblin.gd")
	d.damage = float(MOVES[name_][0].get("damage", 5.0))
	for row: Dictionary in MOVES[name_]:
		var m := MonsterMove.new()
		for key: String in row:
			if key == "next":
				var ids: Array[StringName] = []
				ids.assign(row[key])
				m.next = ids
			else:
				m.set(key, row[key])
		if m.kind == MonsterMove.Kind.CALL:
			m.calls = load(MONSTERS % "grunt")
		d.moves.append(m)
	for q: Array in k["drops"]:
		d.drop_items.append(load(ITEMS % q[0]))
		d.drop_chances.append(q[1])
		d.drop_min.append(q[2])
		d.drop_max.append(q[3])
	_save(d, MONSTERS % file)
