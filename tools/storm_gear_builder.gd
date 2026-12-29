extends SceneTree
## The storm knight's gear as items (docs/combat.md "Storm gear"): the sword, the shield, three pieces of armor, their
## set, their recipes, a place in the start kit's bag (to try them, for now), and what lightning does to each monster.
## Data that exists is kept (designer edits). Run after tools/make_storm_gear.py, tools/make_sovereign_armor.py and tools/sovereign_builder.gd:
##   godot --headless --path . --script res://tools/storm_gear_builder.gd

const ART := "res://assets/art/items/%s.png"
const ITEM := "res://data/items/%s.tres"
const LAYER := "res://data/player/paperdoll/%s_frames.tres"
const SET := "res://data/sets/storm.tres"
const KIT := "res://data/player/start_kit.tres"
## id -> [name, words, what it takes to make]
const PIECES := {
	"storm_sword": ["Storm Sword", "Lightning lives in the blade. Best on wet things, poor on wood.", {"iron_ingot": 4, "moonstone": 3, "leather": 1}],
	"storm_shield": ["Storm Shield", "Black steel with a storm-stone. Lighter than it looks, but it stops less.", {"iron_ingot": 4, "moonstone": 2, "leather": 2}],
	"storm_helm": ["Sovereign Helm", "A drake's horned helm. The slit never goes dark, and lightning circles behind it.", {"iron_ingot": 3, "moonstone": 1, "leather": 1}],
	"storm_plate": ["Sovereign Plate", "Ivory scales round a storm-stone that beats like a heart. Its cape ends in a thundercloud.", {"iron_ingot": 6, "moonstone": 2, "leather": 2}],
	"storm_greaves": ["Sovereign Greaves", "Ivory scales over dark cloth. Sparks jump where you step.", {"iron_ingot": 4, "linen_cloth": 2, "leather": 1}],
}
## How lightning takes each kind (MonsterData.multipliers): wet, slimy and iron-clad ones badly, wood hardly.
const LIGHTNING := {"slime": 1.8, "frost_slime": 2.0, "dusk_slime": 1.8, "wolf": 1.0, "winterfang": 1.2, "dusk_wolf": 1.0, "rootling": 0.5,
	"autumn_rootling": 0.5, "dusk_rootling": 0.5, "spider": 1.2, "venomweaver": 1.2, "dusk_spider": 1.2, "boar": 0.8, "dusk_boar": 0.8,
	"goblin": 1.3, "frostbound_goblin": 1.5, "dusk_goblin": 1.3, "gloom_wisp": 0.4, "mossback": 1.5, "duskwarden": 0.8}


func _initialize() -> void:
	for id: String in PIECES:
		if not ResourceLoader.exists(ITEM % id):
			_save(_item(id), ITEM % id)
	var set_: ArmorSet
	if ResourceLoader.exists(SET):
		set_ = load(SET)
	else:
		set_ = ArmorSet.new()
		set_.id = &"storm"
		set_.display_name = "Storm Sovereign"
		set_.pieces = [load(ITEM % "storm_helm"), load(ITEM % "storm_plate"), load(ITEM % "storm_greaves")] as Array[ItemData]
		set_.bonuses = {2: {&"precision": 3}, 3: {&"strike_lightning": 2.0, &"max_stamina": 15}}
		set_.bonus_text = {2: "+3 precision", 3: "+2 lightning on every hit, +15 max stamina"}
		_save(set_, SET)
	for id: String in PIECES:
		var path := "res://data/recipes/%s.tres" % id
		if not ResourceLoader.exists(path):
			var r := Recipe.new()
			r.id = StringName(id)
			r.result = load(ITEM % id)
			r.category = "Storm"
			for what: String in PIECES[id][2]:
				r.ingredients.append(load(ITEM % what) as ItemData)
				r.amounts.append(int(PIECES[id][2][what]))
			_save(r, path)
	var kit := load(KIT) as StartKit
	var slot := 31
	for id: String in PIECES:
		var item := load(ITEM % id) as ItemData
		if not kit.items.has(item):
			kit.items.append(item)
			kit.counts.append(1)
			kit.slots.append(slot)
		slot += 1
	_save(kit, KIT)
	for id: String in LIGHTNING:
		var m := load("res://data/monsters/%s.tres" % id) as MonsterData
		if m and not m.multipliers.has(&"lightning"):
			m.multipliers[&"lightning"] = float(LIGHTNING[id])
			_save(m, m.resource_path)
	print("storm gear built")
	quit()


func _item(id: String) -> ItemData:
	var i := ItemData.new()
	i.id = StringName(id)
	i.display_name = PIECES[id][0]
	i.description = PIECES[id][1]
	i.icon = load(ART % id)
	match id:
		"storm_sword":
			i.kind = ItemData.Kind.WEAPON
			i.slot = ItemData.Slot.PRIMARY
			i.base_damage = 6.0
			i.element = &"slash"
			i.extra_damage = {&"lightning": 3.0}
			i.use_animation = &"attack_strike"
			i.weapon_class = load("res://data/weapon_classes/sword_shield.tres")
			i.grip = Vector2(3, 14)
			i.stow = &"hip"
			i.stowed_texture = load(ART % "storm_sword_sheathed")
			i.aura = &"lightning"
		"storm_shield":
			i.kind = ItemData.Kind.WEAPON
			i.slot = ItemData.Slot.SECONDARY
			i.base_damage = 3.0
			i.extra_damage = {&"lightning": 2.0}
			i.defense = 2
			i.held_texture = load(ART % "storm_shield_held")
			i.stow = &"back"
			i.aura = &"lightning"
		"storm_helm":
			_armor(i, ItemData.Slot.HEAD, "sovereign_helm")
			i.precision = 2
			i.defense = 2
			i.hides_hair = true
			i.hides_head = true
		"storm_plate":
			_armor(i, ItemData.Slot.CHEST, "sovereign_chest")
			i.defense = 4
			i.offense = 1
			i.mobility = -1
		"storm_greaves":
			_armor(i, ItemData.Slot.LEGS, "sovereign_legs")
			i.endurance = 2
			i.defense = 1
	return i


func _armor(i: ItemData, slot: ItemData.Slot, layer: String) -> void:
	i.kind = ItemData.Kind.ARMOR
	i.slot = slot
	i.armor_set = &"storm"
	i.layer_frames = load(LAYER % layer)
	i.living = &"storm"
	i.suit = "sovereign"


func _save(r: Resource, path: String) -> void:
	var err := ResourceSaver.save(r, path)
	if err != OK:
		push_error("%s: %s" % [path, error_string(err)])
