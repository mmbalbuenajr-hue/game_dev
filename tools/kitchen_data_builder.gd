extends SceneTree
## Makes the kitchen's data (docs/home.md): the kitchen itself, the cooking pot, dishes and their recipes. Files that
## exist are kept. Run: godot --headless --path . --script res://tools/kitchen_data_builder.gd

const Home_ := preload("res://tools/home_data_builder.gd")
const ITEM := "res://data/items/%s.tres"
const MEAL := 600.0 ## seconds a good meal stays with him

## Ghosts of "any of these": id -> [name, food_group, who belongs to it].
const ANY := {
	"any_veg": ["Any Vegetable", &"veg", ["carrot", "cabbage", "turnip", "leek"]],
	"any_berries": ["Any Berries", &"berry", ["bilberries", "rosehips"]],
	"any_herb": ["Any Herb", &"herb", ["marshwort", "wild_garlic"]],
}
## id -> [name, what it is, health, stamina, meal]
const FOOD := {
	"flour": ["Flour", "Ground barley. For the oven.", 0.0, 0.0, {}],
	"boar_meat": ["Boar Meat", "Raw. It wants a fire.", 0.0, 0.0, {}],
	"mushroom_broth": ["Mushroom Broth", "Thin, brown and hot.", 30.0, 15.0, {}],
	"carrot_soup": ["Carrot Soup", "Sweet and simple.", 35.0, 10.0, {}],
	"fish_soup": ["Fish Soup", "Mind the bones.", 45.0, 15.0, {}],
	"barley_porridge": ["Barley Porridge", "Breakfast of anyone with work to do.", 15.0, 50.0, {}],
	"marsh_tea": ["Marsh Tea", "Bitter. It wakes you up.", 10.0, 45.0, {}],
	"berry_compote": ["Berry Compote", "Summer, kept in a bowl.", 20.0, 35.0, {}],
	"hearty_stew": ["Hearty Stew", "It keeps the cold out for hours.", 80.0, 40.0, {&"warm": 1, &"max_health": 20.0}],
	"boar_pottage": ["Boar Pottage", "Thick enough to stand a spoon in.", 90.0, 30.0, {&"defense": 5}],
	"barley_bread": ["Barley Bread", "Dark, dense and good.", 40.0, 40.0, {&"max_stamina": 20.0}],
	"mushroom_pie": ["Mushroom Pie", "Eat it hot, with the lid on.", 60.0, 40.0, {&"precision": 5}],
	"fish_pie": ["Fish Pie", "A fisherman's Sunday.", 70.0, 40.0, {&"mobility": 3}],
	"berry_tart": ["Berry Tart", "Too good to share.", 40.0, 80.0, {&"stamina_regen": 4.0}],
	"roast_boar": ["Roast Boar", "The hunter's own dinner.", 100.0, 50.0, {&"offense": 4}],
	"spit_fish": ["Spit-Roasted Fish", "Crisp skin, herbs inside.", 75.0, 35.0, {&"health_regen": 0.6}],
}
## Recipe: result -> [station, place on the panel, what it takes, how many, seconds over the fire]
const RECIPES := {
	"flour": [&"kitchen", "1e", {"barley": 2}, 2, 0.0],
	"mushroom_broth": [&"pot", "1a", {"mushrooms": 3}, 1, 20.0],
	"carrot_soup": [&"pot", "1b", {"carrot": 3}, 1, 20.0],
	"fish_soup": [&"pot", "1c", {"any_fish": 1, "any_veg": 1}, 1, 25.0],
	"barley_porridge": [&"pot", "1d", {"barley": 2}, 1, 20.0],
	"marsh_tea": [&"pot", "1e", {"marshwort": 2}, 1, 12.0],
	"berry_compote": [&"pot", "1f", {"any_berries": 3}, 1, 20.0],
	"hearty_stew": [&"stew", "2a", {"stew_makings": 1, "any_veg": 1}, 1, 40.0],
	"boar_pottage": [&"stew", "2b", {"boar_meat": 1, "barley": 1, "any_veg": 1}, 1, 45.0],
	"barley_bread": [&"oven", "1a", {"flour": 3}, 2, 35.0],
	"mushroom_pie": [&"oven", "1b", {"flour": 2, "cut_mushrooms": 2}, 1, 40.0],
	"fish_pie": [&"oven", "1c", {"flour": 2, "fish_fillet": 2}, 1, 45.0],
	"berry_tart": [&"oven", "1d", {"flour": 2, "any_berries": 2, "crushed_nuts": 1}, 1, 40.0],
	"roast_boar": [&"spit", "1a", {"boar_meat": 2, "any_herb": 1}, 1, 50.0],
	"spit_fish": [&"spit", "1b", {"any_fish": 2, "any_herb": 1}, 1, 35.0],
}


func _initialize() -> void:
	Home_.build() # the kitchen piece: its row is in THINGS
	for id: String in ANY:
		var row: Array = ANY[id]
		Home_._item(id, row[0], "Whatever there is.", 1, func(item: ItemData) -> void: item.any_of = row[1])
		for member: String in row[2]:
			var it := load(ITEM % member) as ItemData
			if it.food_group == &"":
				it.food_group = row[1]
				Home_._save(it, ITEM % member)
	for id: String in FOOD:
		var row: Array = FOOD[id]
		Home_._item(id, row[0], row[1], 20, func(item: ItemData) -> void:
			item.kind = ItemData.Kind.FOOD
			item.eat_health = row[2]
			item.eat_stamina = row[3]
			item.meal = row[4]
			item.meal_seconds = MEAL if not (row[4] as Dictionary).is_empty() else 0.0)
	Home_._item("cooking_pot", "Cooking Pot", "Hang it over the bonfire for simple hot food.", 1, func(_i: ItemData) -> void: pass)
	Home_._recipe("home_cooking_pot", "cooking_pot", 1, &"workbench", "Kitchen", {"stones": 6, "sticks": 3})
	for id: String in RECIPES:
		var row: Array = RECIPES[id]
		Home_._recipe("food_" + id, id, row[3], row[0], row[1], row[2])
		var path := "res://data/recipes/food_%s.tres" % id
		var r := load(path) as Recipe
		if row[4] > 0.0 and is_zero_approx(r.cook_seconds):
			r.cook_seconds = row[4]
			Home_._save(r, path)
	var meat := load(ITEM % "boar_meat") as ItemData
	for id: String in ["boar", "mossback"]:
		var path := "res://data/monsters/%s.tres" % id
		var m := load(path) as MonsterData
		if not meat in m.drop_items:
			m.drop_items.append(meat)
			m.drop_chances.append(0.9)
			m.drop_min.append(1)
			m.drop_max.append(2)
			Home_._save(m, path)
	print("kitchen data made")
	quit()
