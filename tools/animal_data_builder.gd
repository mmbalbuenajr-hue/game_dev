extends SceneTree
## Makes the farm animals (data/animals/), what they give and what is made of it, and Hodge the herdsman (docs/animals.md).
## Once: existing files are kept. Run after tools/make_animal_art.py, make_home_art.py and make_sfx.py, and after --import:
## godot --headless --path . --script res://tools/animal_data_builder.gd

const H := preload("res://tools/home_data_builder.gd")
const ITEM := "res://data/items/%s.tres"
const GREEN: Array[StringName] = [&"spring", &"summer", &"autumn"]
## id: [name, what it is, stack, health, stamina, food group]; the first three only: a material
const GOODS := {
	"hay": ["Hay", "Last summer, tied in a bundle. Cut tall grass with the sickle.", 99],
	"feathers": ["Feathers", "Goose would be better. Hen will do.", 99],
	"wool": ["Wool", "Greasy, warm and full of burrs.", 99],
	"raw_hide": ["Raw Hide", "Wants tanning, and soon.", 99],
	"animal_fat": ["Animal Fat", "For candles, soap and squeaking doors.", 99],
	"egg": ["Egg", "Still warm.", 20, 6.0, 6.0, &""],
	"milk": ["Milk", "This morning's. Churn it, or drink it.", 20, 8.0, 14.0, &""],
	"butter": ["Butter", "An hour at the churn.", 20, 6.0, 16.0, &""],
	"cheese": ["Cheese", "Milk that learned patience.", 20, 22.0, 20.0, &""],
	"fowl": ["Fowl", "Plucked. It wants the spit.", 20, 0.0, 0.0, &"meat"],
	"beef": ["Beef", "Raw. A lord's dinner.", 20, 0.0, 0.0, &"meat"],
	"mutton": ["Mutton", "Raw. Good in a pot.", 20, 0.0, 0.0, &"meat"],
	"pork": ["Pork", "Raw. Salt it or roast it.", 20, 0.0, 0.0, &"meat"],
}
const DISHES := {
	"herb_omelette": ["Herb Omelette", "Eggs, butter and whatever grew by the door.", 45.0, 40.0, {&"max_stamina": 12.0}],
	"mutton_stew": ["Mutton Stew", "It has been on the fire since matins.", 85.0, 45.0, {&"warm": 1, &"max_health": 15.0}],
	"cheese_tart": ["Cheese Tart", "Brie and eggs in a crust, as the king's cook does it.", 65.0, 55.0, {&"health_regen": 0.5}],
	"roast_fowl": ["Roast Fowl", "Crisp outside. There is never enough of it.", 85.0, 45.0, {&"offense": 3}],
}
const ANIMALS := {
	"chicken": {"name": "Hen", "young": "Chick", "looks": ["buff", "white", "black"], "house": "chicken_coop", "room": 10, "live": ["live_hen", "Live Hen", "She has opinions. Put her in a chicken coop."],
		"eats": {&"barley": 1.0, &"barley_seeds": 0.5, &"carrot_seeds": 0.5, &"cabbage_seeds": 0.5, &"nuts": 0.7}, "appetite": 0.2, "grazes": false,
		"gives": [{"item": &"egg", "count": 1, "days": 1.0}, {"item": &"feathers", "count": 1, "days": 3.0}], "butcher": {&"fowl": 1, &"feathers": 4}, "breed": 5.0, "grow": 4.0, "speed": 17.0, "sound": &"hen_cluck", "height": 12.0},
	"cow": {"name": "Cow", "young": "Calf", "looks": ["red", "pied"], "house": "cattle_barn", "room": 4, "live": ["live_calf", "Live Calf", "Follows anyone with a bucket. Put it in a cattle barn."],
		"eats": {&"hay": 1.0, &"barley": 1.0}, "appetite": 1.5, "grazes": true,
		"gives": [{"item": &"milk", "count": 2, "days": 1.0}], "butcher": {&"beef": 6, &"raw_hide": 3, &"animal_fat": 2}, "breed": 14.0, "grow": 10.0, "speed": 13.0, "sound": &"cow_moo", "height": 26.0},
	"sheep": {"name": "Sheep", "young": "Lamb", "looks": ["woolly"], "house": "sheep_fold", "room": 6, "live": ["live_lamb", "Live Lamb", "All legs. Put it in a sheep fold."],
		"eats": {&"hay": 1.0}, "appetite": 0.8, "grazes": true, "fleece": 9.0,
		"gives": [{"item": &"milk", "count": 1, "days": 2.5, "seasons": [&"spring", &"summer"]}], "butcher": {&"mutton": 3, &"raw_hide": 1, &"wool": 2}, "breed": 11.0, "grow": 7.0, "speed": 13.0, "sound": &"sheep_baa", "height": 18.0},
	"pig": {"name": "Pig", "young": "Piglet", "looks": ["pink", "spotted"], "house": "pigsty", "room": 5, "live": ["live_piglet", "Live Piglet", "It is already looking for a way out. Put it in a pigsty."],
		"eats": {&"turnip": 1.0, &"cabbage": 1.0, &"carrot": 1.0, &"leek": 1.0, &"mushrooms": 0.7, &"barley": 1.0, &"nuts": 0.5}, "appetite": 0.6, "grazes": false,
		"gives": [], "butcher": {&"pork": 5, &"animal_fat": 4, &"raw_hide": 1}, "breed": 6.0, "grow": 6.0, "speed": 14.0, "sound": &"pig_grunt", "height": 17.0},
	"goat": {"name": "Goat", "young": "Kid", "looks": ["brown", "dun"], "house": "goat_shed", "room": 5, "live": ["live_kid", "Live Kid", "Has eaten the string it was tied with. Put it in a goat shed."],
		"eats": {&"hay": 1.0, &"plant_fiber": 0.4, &"sticks": 0.2}, "appetite": 0.6, "grazes": true,
		"gives": [{"item": &"milk", "count": 1, "days": 1.0}], "butcher": {&"mutton": 2, &"raw_hide": 1}, "breed": 9.0, "grow": 6.0, "speed": 16.0, "sound": &"goat_bleat", "height": 20.0},
}


func _initialize() -> void:
	H.build()
	for id: String in ["hen_cluck", "cow_moo", "sheep_baa", "goat_bleat", "pig_grunt"]:
		var path := "res://assets/audio/sfx/%s.tres" % id
		if not ResourceLoader.exists(path):
			var set_ := AudioStreamRandomizer.new()
			set_.random_pitch = 1.06
			var i := 1
			while ResourceLoader.exists("res://assets/audio/sfx/%s_%d.wav" % [id, i]):
				set_.add_stream(-1, load("res://assets/audio/sfx/%s_%d.wav" % [id, i]))
				i += 1
			H._save(set_, path)
	for id: String in GOODS:
		var row: Array = GOODS[id]
		H._item(id, row[0], row[1], row[2], func(item: ItemData) -> void:
			if row.size() > 3:
				item.kind = ItemData.Kind.FOOD
				item.eat_health = row[3]
				item.eat_stamina = row[4]
				item.food_group = row[5])
	for id: String in DISHES:
		var row: Array = DISHES[id]
		H._item(id, row[0], row[1], 20, func(item: ItemData) -> void:
			item.kind = ItemData.Kind.FOOD
			item.eat_health = row[2]
			item.eat_stamina = row[3]
			item.meal = row[4]
			item.meal_seconds = 600.0)
	H._item("tallow_candle", "Tallow Candle", "A small light that smells of supper. Burns down in hand.", 20, func(item: ItemData) -> void:
		var torch := load(ITEM % "torch") as ItemData
		item.kind = ItemData.Kind.TOOL
		item.held_texture = item.icon
		item.held_upright = true
		item.grip = Vector2(8, 13)
		item.light_point = Vector2(8, 2)
		item.light_radius = 58.0
		item.light_color = torch.light_color
		item.light_seconds = 420.0)
	H._item("arrows", "Arrows", "Straight sticks, hen's feathers. The bowyer's stall buys them by the sheaf.", 99, func(_i: ItemData) -> void: pass)
	H._item("padded_gambeson", "Padded Gambeson", "Wool quilted between linen. Stops a cudgel, and the cold can't slow you.", 1, func(item: ItemData) -> void:
		item.kind = ItemData.Kind.ARMOR
		item.slot = ItemData.Slot.CHEST
		item.defense = 3
		item.warm = true
		item.layer_frames = load("res://data/player/paperdoll/gambeson_frames.tres"))
	H._recipe("yard_candle", "tallow_candle", 3, &"workbench", "Trades", {"animal_fat": 1, "plant_fiber": 1})
	H._recipe("yard_arrows", "arrows", 6, &"workbench", "Trades", {"feathers": 2, "sticks": 2, "stones": 1})
	H._recipe("yard_gambeson", "padded_gambeson", 1, &"workbench", "Trades", {"wool": 8, "plant_fiber": 6})
	H._recipe("yard_leather", "leather", 1, &"workbench", "Trades", {"raw_hide": 1, "marshwort": 1})
	H._recipe("food_butter", "butter", 1, &"kitchen", "3a", {"milk": 1})
	H._recipe("food_cheese", "cheese", 1, &"kitchen", "3b", {"milk": 2})
	for row: Array in [["herb_omelette", &"pot", "1g", {"egg": 2, "butter": 1, "any_herb": 1}, 20.0], ["mutton_stew", &"stew", "2c", {"mutton": 1, "any_veg": 2, "barley": 1}, 45.0],
			["cheese_tart", &"oven", "1e", {"flour": 2, "cheese": 1, "egg": 1}, 40.0], ["roast_fowl", &"spit", "1c", {"fowl": 1, "butter": 1, "any_herb": 1}, 45.0]]:
		H._recipe("food_" + row[0], row[0], 1, row[1], row[2], row[3])
		var r := load("res://data/recipes/food_%s.tres" % row[0]) as Recipe
		if is_zero_approx(r.cook_seconds):
			r.cook_seconds = row[4]
			H._save(r, "res://data/recipes/food_%s.tres" % row[0])
	for id: String in ANIMALS:
		_animal(id, ANIMALS[id])
	_hodge()
	_others()
	print("animals made")
	quit()


func _animal(id: String, a: Dictionary) -> void:
	var live: Array = a["live"]
	H._item(live[0], live[1], live[2], 10, func(_i: ItemData) -> void: pass)
	var path := "res://data/animals/%s.tres" % id
	if ResourceLoader.exists(path):
		return
	var d := AnimalData.new()
	d.id = StringName(id)
	d.display_name = a["name"]
	d.young_name = a["young"]
	d.looks = PackedStringArray(a["looks"])
	d.house = StringName(a["house"])
	d.room = a["room"]
	d.live = load(ITEM % live[0])
	d.eats = a["eats"]
	d.appetite = a["appetite"]
	d.grazes = a["grazes"]
	d.gives.assign(a["gives"])
	d.butcher = a["butcher"]
	d.fleece = a.get("fleece", 0.0)
	d.breed_days = a["breed"]
	d.grow_days = a["grow"]
	d.speed = a["speed"]
	d.call_sound = a["sound"]
	d.height = a["height"]
	H._save(d, path)


func _hodge() -> void:
	var path := "res://data/town/hodge.tres"
	if ResourceLoader.exists(path):
		return
	var d := TownsmanData.new()
	d.id = &"hodge"
	d.display_name = "HODGE"
	d.trade = "Herdsman"
	d.order = 10
	d.home = &"hodge"
	d.workplace = &"pens"
	d.works_at = [&"hay_rack", &"water_trough", &"feed_trough"]
	d.outdoors = true
	d.needs_pieces = [&"hay_rack"]
	var none := {}
	d.makes = [{"item": &"hay", "count": 5.0, "needs": none, "seasons": GREEN}, {"item": &"cheese", "count": 1.0, "needs": {&"milk": 2}}, {"item": &"butter", "count": 1.0, "needs": {&"milk": 1}}]
	for id: StringName in [&"egg", &"milk", &"wool", &"feathers", &"beef", &"mutton", &"pork", &"fowl", &"raw_hide", &"animal_fat"]:
		d.makes.append({"item": id, "count": 0.0, "needs": none})
	d.keeps = {&"milk": 2, &"hay": 10}
	d.commons_share = 0.5
	d.likes = [&"ale", &"wooden_bowl"]
	d.starts_with = {&"hay": 20, &"milk": 2, &"egg": 4, &"cheese": 2}
	d.gold = 22
	d.outgoing = 0.5
	for c: String in ["peasant_hood", "linen_tunic", "patched_trousers"]:
		d.clothes.append(load(ITEM % c))
	d.hood_tint = Color("a8745c")
	d.still = load("res://assets/art/characters/townsfolk/%s_still.png" % d.id)
	d.abed = load("res://assets/art/characters/townsfolk/%s_abed.png" % d.id)
	d.chest_tint = Color("8fa06a")
	d.legs_tint = Color("6b5644")
	d.hair_dark = Color("6a4a24")
	d.hair_light = Color("a8803c")
	d.lines = PackedStringArray(["THE RED COW KNOWS HER NAME. NOT MINE.", "SHUT THE GATE, SIR. ALWAYS THE GATE.", "A GOAT IS A SHEEP THAT READ A BOOK", "WARM HAY, WARM BREATH. BEST BED THERE IS."])
	H._save(d, path)


## What the others make of it: the cook dishes, the lamplighter candles.
func _others() -> void:
	for row: Array in [["bart", {"item": &"mutton_stew", "count": 1.5, "needs": {&"mutton": 1, &"any_veg": 1}}], ["bart", {"item": &"herb_omelette", "count": 1.5, "needs": {&"egg": 2}}],
			["bart", {"item": &"roast_fowl", "count": 1.0, "needs": {&"fowl": 1}}], ["tam", {"item": &"tallow_candle", "count": 2.0, "needs": {&"animal_fat": 1, &"plant_fiber": 1}}]]:
		var path := "res://data/town/%s.tres" % row[0]
		var d := load(path) as TownsmanData
		if not d.makes.any(func(l: Dictionary) -> bool: return l["item"] == row[1]["item"]):
			d.makes.append(row[1])
			H._save(d, path)
