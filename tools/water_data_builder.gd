extends SceneTree
## Makes the river's data once (docs/rivers.md); existing files are kept: its fish (data/fishing/areas/river.tres) and the
## rowboat's item and recipe. The bridge deck comes from home_data_builder.gd.
## godot --headless --path . --script res://tools/water_data_builder.gd

## fish and weights: by the bank, further out, in the deep
const FISH: Array = [
	{"silver_roach": 34, "reed_perch": 30, "mud_carp": 14, "ghostscale_trout": 3},
	{"silver_roach": 20, "ashen_bream": 22, "bog_pike": 20, "ghostscale_trout": 12, "gloomfin_eel": 10, "barbed_catfish": 6},
	{"ghostscale_trout": 28, "ironjaw_sturgeon": 22, "barbed_catfish": 22, "bog_pike": 14, "gloomfin_eel": 12, "old_mossback": 2},
]


func _initialize() -> void:
	var path := "res://data/fishing/areas/river.tres"
	if not ResourceLoader.exists(path):
		var a := WaterAreaData.new()
		a.id = &"river"
		a.display_name = "River"
		a.kind = WaterAreaData.Kind.RIVER
		a.shallow_max = 1.4
		a.medium_max = 3.1
		var tables: Array[FishTable] = []
		for i in 3:
			var t := FishTable.new()
			for f: String in FISH[i]:
				t.fish.append(load("res://data/fishing/fish/%s.tres" % f))
				t.weights.append(FISH[i][f])
			t.population = [60, 50, 30][i]
			t.regrow_per_day = [30, 25, 12][i]
			tables.append(t)
		a.shallow = tables[0]
		a.medium = tables[1]
		a.deep = tables[2]
		a.bite_wait = Vector2(4, 9)
		_save(a, path)
	path = "res://data/items/rowboat.tres"
	if not ResourceLoader.exists(path):
		var item := ItemData.new()
		item.id = &"rowboat"
		item.display_name = "Rowboat"
		item.description = "Click on water to launch it, F to board. An axe takes it apart again."
		item.kind = ItemData.Kind.MATERIAL
		item.max_stack = 1
		item.icon = load("res://assets/art/items/rowboat.png")
		_save(item, path)
	path = "res://data/recipes/rowboat.tres"
	if not ResourceLoader.exists(path):
		var r := Recipe.new()
		r.id = &"rowboat"
		r.result = load("res://data/items/rowboat.tres")
		r.station = &"workbench"
		r.category = "River"
		for need: Array in [["logs", 12], ["plant_fiber", 10], ["charcoal", 2]]:
			r.ingredients.append(load("res://data/items/%s.tres" % need[0]))
			r.amounts.append(need[1])
		_save(r, path)
	quit()


func _save(what: Resource, path: String) -> void:
	print(path, " ", error_string(ResourceSaver.save(what, path)))
