extends SceneTree
## The Raven Oath as data (docs/character.md "Raven Oath"): sword, shield, hood, plate, greaves, their set and recipes, into the bag of a new hunter; and
## the starting armor's pieces (`suit`). Items that are there already are kept (a designer may have changed them). Run after
## tools/make_rig_sets.py and an import:
##   godot --headless --path . --script res://tools/raven_builder.gd

const ITEM := "res://data/items/%s.tres"
const ART := "res://assets/art/items/%s.png"
const KIT := "res://data/player/start_kit.tres"
## id -> [name, words, ingredients, slot in a new hunter's bag]
const PIECES := {
	"raven_sword": ["Ravenwing Sword", "Two gold wings guard the hand. The blade was blackened in the smoke of a burnt chapel.", {"iron_ingot": 4, "leather": 1, "charcoal": 4}, 18],
	"raven_shield": ["Raven Shield", "Tall enough to hide a man. The gold raven has more scars than he has.", {"iron_ingot": 3, "logs": 4, "leather": 2}, 20],
	"raven_helm": ["Raven Hood", "A beaked steel mask under a heavy hood. Two small lights burn where the eyes should be.", {"iron_ingot": 2, "linen_cloth": 2}, 21],
	"raven_plate": ["Raven Mantle", "Black steel under a coat of raven feathers. The oath is written on the ribbon.", {"iron_ingot": 5, "linen_cloth": 2, "leather": 2}, 22],
	"raven_greaves": ["Raven Greaves", "Dark plates with worn gold edges, and a torn white cloth from an old war.", {"iron_ingot": 3, "linen_cloth": 1, "leather": 1}, 23],
}
const OLD := {"knight_helm": "knight", "knight_breastplate": "knight", "knight_greaves": "knight"}


func _initialize() -> void:
	for id: String in PIECES:
		if not ResourceLoader.exists(ITEM % id):
			_save(_item(id), ITEM % id)
	for id: String in OLD:
		var item := load(ITEM % id) as ItemData
		item.suit = OLD[id]
		_save(item, ITEM % id)
	if not ResourceLoader.exists("res://data/sets/raven.tres"):
		var set_ := ArmorSet.new()
		set_.id = &"raven"
		set_.display_name = "Raven Oath"
		set_.pieces = [load(ITEM % "raven_helm"), load(ITEM % "raven_plate"), load(ITEM % "raven_greaves")] as Array[ItemData]
		set_.bonuses = {2: {&"offense": 1}, 3: {&"offense": 2, &"max_health": 15}}
		set_.bonus_text = {2: "+1 offense", 3: "+2 offense more, +15 max health"}
		_save(set_, "res://data/sets/raven.tres")
	for id: String in PIECES:
		var path := "res://data/recipes/%s.tres" % id
		if not ResourceLoader.exists(path):
			var r := Recipe.new()
			r.id = StringName(id)
			r.result = load(ITEM % id)
			r.category = "Raven"
			for what: String in PIECES[id][2]:
				var need := load(ITEM % what) as ItemData
				if need:
					r.ingredients.append(need)
					r.amounts.append(int(PIECES[id][2][what]))
			_save(r, path)
	var kit := load(KIT) as StartKit
	for old: String in ["slime_core", "wolf_fang", "living_bark", "root_fiber", "heartwood"]: # test things for armor that can't be made any more: their room
		var at := kit.items.find(load(ITEM % old))
		if at >= 0:
			kit.items.remove_at(at)
			kit.counts.remove_at(at)
			kit.slots.remove_at(at)
	for id: String in PIECES:
		var item := load(ITEM % id) as ItemData
		if not kit.items.has(item):
			kit.items.append(item)
			kit.counts.append(1)
			kit.slots.append(PIECES[id][3])
	_save(kit, KIT)
	print("raven oath built")
	quit()


func _item(id: String) -> ItemData:
	var i := ItemData.new()
	i.id = StringName(id)
	i.display_name = PIECES[id][0]
	i.description = PIECES[id][1]
	i.icon = load(ART % id)
	match id:
		"raven_sword":
			i.kind = ItemData.Kind.WEAPON
			i.slot = ItemData.Slot.PRIMARY
			i.use_animation = &"attack_strike"
			i.base_damage = 9.0
			i.element = &"slash"
			i.weapon_class = load("res://data/weapon_classes/sword_shield.tres")
			i.held_texture = load(ART % "raven_sword_held")
			i.grip = Vector2(5, 14)
			i.stow = &"hip"
			i.stowed_texture = load(ART % "raven_sword_sheathed_held")
		"raven_shield":
			i.kind = ItemData.Kind.WEAPON
			i.slot = ItemData.Slot.SECONDARY
			i.defense = 3
			i.base_damage = 5.0
			i.held_texture = load(ART % "raven_shield_held")
			i.held_side = load(ART % "raven_shield_side")
			i.held_back = load(ART % "raven_shield_back")
			i.stow = &"back"
		_:
			i.kind = ItemData.Kind.ARMOR
			i.armor_set = &"raven"
			i.suit = "raven"
			i.slot = {"raven_helm": ItemData.Slot.HEAD, "raven_plate": ItemData.Slot.CHEST, "raven_greaves": ItemData.Slot.LEGS}[id]
			i.precision = 2 if id == "raven_helm" else 0
			i.defense = {"raven_helm": 2, "raven_plate": 4, "raven_greaves": 2}[id]
			i.offense = 1 if id == "raven_plate" else 0
			i.endurance = 1 if id == "raven_greaves" else 0
	return i


func _save(r: Resource, path: String) -> void:
	var err := ResourceSaver.save(r, path)
	if err != OK:
		push_error("%s: %s" % [path, error_string(err)])
