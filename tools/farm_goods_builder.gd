extends SceneTree
## Makes the data of the farm's goods (docs/farm.md): crops, seeds, dishes, linen, the harvest's tools, their recipes; and brings the tools' grips, the
## crops' pictures and Osric's and Edith's trades up to date. Items and recipes that exist are kept. Run after tools/make_fieldwork_art.py:
## godot --headless --path . --script res://tools/farm_goods_builder.gd

const Home_ := preload("res://tools/home_data_builder.gd")
const ITEM := "res://data/items/%s.tres"
const CROP := "res://data/crops/%s.tres"
const MEAL := 600.0

## id -> [name, what it is, health, stamina, kind of food]
const GOODS := {
	"wheat": ["Wheat", "Threshed and clean. It makes the best bread.", 4.0, 8.0, &""],
	"pumpkin": ["Pumpkin", "Heavy and sweet. One feeds a whole table.", 12.0, 8.0, &"veg"],
	"pea": ["Peas", "Sweet when fresh. Dried, they last all winter.", 5.0, 7.0, &"veg"],
	"bean": ["Broad Beans", "They fill the belly and feed the soil.", 6.0, 8.0, &"veg"],
	"onion": ["Onion", "It makes you cry, and every dish better.", 4.0, 5.0, &"veg"],
	"kale": ["Kale", "Dark leaves that like the frost.", 7.0, 5.0, &"veg"],
	"apple": ["Apple", "Crisp and sweet, from the farm's old trees.", 7.0, 10.0, &""],
}
## crop -> [seeds, days to each stage, harvest, seasons, hardy]
const CROPS := {
	"wheat": ["Wheat Seeds", [0, 1, 2, 4, 6], 2, [&"spring", &"summer"], false],
	"pumpkin": ["Pumpkin Seeds", [0, 2, 3, 5, 7], 1, [&"summer", &"autumn"], false],
	"pea": ["Pea Seeds", [0, 1, 2, 3, 4], 2, [&"spring", &"summer"], false],
	"bean": ["Bean Seeds", [0, 1, 2, 4, 5], 2, [&"spring", &"summer"], false],
	"onion": ["Onion Seeds", [0, 1, 2, 3, 5], 1, [&"spring", &"summer", &"autumn"], false],
	"kale": ["Kale Seeds", [0, 1, 3, 4, 5], 1, [&"autumn", &"winter"], true],
	"flax": ["Flax Seeds", [0, 1, 2, 3, 5], 2, [&"spring", &"summer"], false],
}
const OLD_CROPS := ["barley", "cabbage", "carrot", "leek", "turnip"]
## tool -> where the hand holds its picture (px)
const GRIPS := {"axe": Vector2(4, 10), "pickaxe": Vector2(4, 12), "hoe": Vector2(6, 9), "shovel": Vector2(6, 12), "sickle": Vector2(2, 9), "wooden_bucket": Vector2(5, 0)}


func _initialize() -> void:
	for id: String in GOODS:
		var row: Array = GOODS[id]
		Home_._item(id, row[0], row[1], 99, func(item: ItemData) -> void:
			item.kind = ItemData.Kind.FOOD
			item.eat_health = row[2]
			item.eat_stamina = row[3]
			item.food_group = row[4])
	Home_._item("flax", "Flax", "Pulled, not cut. Its long threads become linen.", 99, func(_i: ItemData) -> void: pass)
	Home_._item("linen_cloth", "Linen Cloth", "Woven from flax. Cool in summer, strong all year.", 50, func(_i: ItemData) -> void: pass)
	Home_._item("wheat_bread", "Wheat Bread", "White inside, with a golden crust.", 20, func(item: ItemData) -> void:
		item.kind = ItemData.Kind.FOOD
		item.eat_health = 55.0
		item.eat_stamina = 50.0
		item.meal = {&"max_stamina": 30.0}
		item.meal_seconds = MEAL)
	Home_._item("pumpkin_soup", "Pumpkin Soup", "Thick, sweet and orange as a fire.", 20, func(item: ItemData) -> void:
		item.kind = ItemData.Kind.FOOD
		item.eat_health = 55.0
		item.eat_stamina = 25.0
		item.meal = {&"warm": 1}
		item.meal_seconds = MEAL)
	for id: String in CROPS:
		_crop(id, CROPS[id])
	for id: String in OLD_CROPS:
		var c := load(CROP % id) as CropData
		c.stages = _stages(id)
		Home_._save(c, CROP % id)
	_tools()
	Home_._recipe("food_wheat_flour", "flour", 3, &"kitchen", "1f", {"wheat": 2})
	Home_._recipe("food_wheat_bread", "wheat_bread", 2, &"oven", "1f", {"flour": 3, "wheat": 1})
	Home_._recipe("food_pumpkin_soup", "pumpkin_soup", 2, &"pot", "1h", {"pumpkin": 1, "onion": 1})
	for r: Array in [["food_wheat_bread", 35.0], ["food_pumpkin_soup", 25.0]]:
		var cooked := load("res://data/recipes/%s.tres" % r[0]) as Recipe
		cooked.cook_seconds = r[1]
		Home_._save(cooked, "res://data/recipes/%s.tres" % r[0])
	Home_._recipe("trade_linen_cloth", "linen_cloth", 1, &"workbench", "Trades", {"flax": 3})
	Home_._recipe("trade_linen_tunic", "linen_tunic", 1, &"workbench", "Trades", {"linen_cloth": 2})
	Home_._recipe("yard_scythe", "scythe", 1, &"workbench", "Farmyard", {"sticks": 4, "iron_ingot": 1})
	Home_._recipe("yard_flail", "flail", 1, &"workbench", "Farmyard", {"sticks": 3, "leather": 1})
	Home_._recipe("yard_hay_fork", "hay_fork", 1, &"workbench", "Farmyard", {"sticks": 3, "iron_ingot": 1})
	Home_._item("any_grain", "Any Grain", "Wheat or barley, whatever there is.", 1, func(item: ItemData) -> void: item.any_of = &"grain")
	for id: String in ["wheat", "barley"]:
		var grain := load(ITEM % id) as ItemData
		grain.food_group = &"grain"
		Home_._save(grain, ITEM % id)
	_trades()
	print("farm goods made")
	quit()


func _stages(id: String) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for i in 5:
		out.append(load("res://assets/art/farming/%s_%d.png" % [id, i]))
	return out


func _crop(id: String, row: Array) -> void:
	var names: Array = (row[3] as Array).map(func(s: StringName) -> String: return String(s))
	var when: String = " and ".join(names) if names.size() < 3 else ", ".join(names.slice(0, -1)) + " and " + names[-1]
	Home_._item(id + "_seeds", row[0], "Grows in %s. Water daily." % when, 99, func(item: ItemData) -> void:
		item.kind = ItemData.Kind.SEED
		item.crop = StringName(id))
	if ResourceLoader.exists(CROP % id):
		return
	var c := CropData.new()
	c.id = StringName(id)
	c.display_name = GOODS[id][0] if GOODS.has(id) else id.capitalize()
	c.stages = _stages(id)
	c.stage_days.assign(row[1])
	c.seasons.assign(row[3])
	c.hardy = row[4]
	c.seed_item = load(ITEM % (id + "_seeds"))
	c.harvest_item = load(ITEM % id)
	c.harvest_count = row[2]
	Home_._save(c, CROP % id)


func _tools() -> void:
	for id: String in GRIPS:
		var it := load(ITEM % id) as ItemData
		it.held_texture = load("res://assets/art/items/%s_held.png" % id)
		it.grip = GRIPS[id]
		if id == "hoe":
			it.description = "Breaks the soil for planting, and pulls up weeds."
		Home_._save(it, ITEM % id)
	var held := func(item: ItemData, tool: StringName, clip: StringName, damage: float, element: StringName, grip: Vector2) -> void:
		item.kind = ItemData.Kind.TOOL
		item.tool = tool
		item.use_animation = clip
		item.base_damage = damage
		item.element = element
		item.held_texture = load("res://assets/art/items/%s_held.png" % item.id)
		item.grip = grip
	Home_._item("scythe", "Scythe", "Mows a wide strip of tall grass with every sweep.", 1, func(i: ItemData) -> void:
		held.call(i, &"sickle", &"attack_strike", 4.0, &"slash", Vector2(5, 13))
		i.sweep_reach = 42.0
		i.sweep_arc = 170.0)
	Home_._item("flail", "Threshing Flail", "Two sticks and a strap. It beats the grain out of the ears.", 1, func(i: ItemData) -> void: held.call(i, &"flail", &"tool_chop", 4.0, &"blunt", Vector2(4, 12)))
	Home_._item("hay_fork", "Hay Fork", "For hay and sheaves. Keep the points away from your feet.", 1, func(i: ItemData) -> void: held.call(i, &"fork", &"attack_strike", 4.0, &"pierce", Vector2(6, 14)))


## What Osric sells comes out of the real field now (FieldWork): his lines only say that these are his goods. Edith weaves his flax.
func _trades() -> void:
	var osric := load("res://data/town/osric.tres") as TownsmanData
	var his: Array[Dictionary] = []
	for id: String in ["wheat", "barley", "cabbage", "carrot", "turnip", "leek", "onion", "pea", "bean", "kale", "pumpkin", "apple", "flax"]:
		his.append({"item": StringName(id), "count": 0.0, "needs": {}, "seasons": []})
	for id: String in ["wheat", "barley", "cabbage", "carrot", "turnip", "leek", "onion", "pea", "bean", "kale", "pumpkin", "flax"]:
		his.append({"item": StringName(id + "_seeds"), "count": 0.0, "needs": {}, "seasons": []})
	osric.makes = his
	osric.tool = load(ITEM % "hoe")
	Home_._save(osric, "res://data/town/osric.tres")
	var bart := load("res://data/town/bart.tres") as TownsmanData
	for line: Dictionary in bart.makes:
		if (line["needs"] as Dictionary).has(&"barley"):
			line["needs"][&"any_grain"] = line["needs"][&"barley"]
			(line["needs"] as Dictionary).erase(&"barley")
	bart.keeps[&"wheat"] = 6
	Home_._save(bart, "res://data/town/bart.tres")
	var edith := load("res://data/town/edith.tres") as TownsmanData
	if not edith.makes.any(func(l: Dictionary) -> bool: return l["item"] == &"linen_cloth"):
		edith.makes.append({"item": &"linen_cloth", "count": 1.0, "needs": {&"flax": 2}, "seasons": []})
		Home_._save(edith, "res://data/town/edith.tres")
