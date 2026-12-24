extends SceneTree
## Makes the house's things (docs/home.md): for each a Furnishing (data/home/), a bag item (data/items/home_*)
## and a workbench recipe (data/recipes/home_*). Once: existing files are kept (designer edits).
## godot --headless --path . --script res://tools/home_data_builder.gd

const F := Furnishing.Layer
## id: [name, tab at the workbench, layer, size, pics (each a way to turn it), {materials}, what it is, {the rest}]
const THINGS := {
	"wall": ["Timber Wall", "House", F.WALL, Vector2i(1, 1), ["wall_face_0"], {"logs": 2}, "Close a room in and the rain stays out.", {"wall": &"wall", "many": 2}],
	"window": ["Shuttered Window", "House", F.WALL, Vector2i(1, 1), ["wall_face_0"], {"logs": 2, "sticks": 2}, "Horn panes in an iron lattice.", {"wall": &"window"}],
	"door": ["Plank Door", "House", F.WALL, Vector2i(1, 1), ["wall_face_0"], {"logs": 3, "stones": 1}, "Opens for you. Two side by side make a wide one.", {"wall": &"door"}],
	"plank_floor": ["Plank Floor", "House", F.FLOOR, Vector2i(1, 1), ["floor_plank"], {"logs": 1}, "Good dry boards. A shovel lifts them.", {"many": 4}],
	"stone_floor": ["Flagstone Floor", "House", F.FLOOR, Vector2i(1, 1), ["floor_stone"], {"stones": 1}, "For kitchens and hearths.", {"many": 2}],

	"double_bed": ["Oak Bed", "Furniture", F.THING, Vector2i(3, 3), ["double_bed"], {"logs": 6, "plant_fiber": 8}, "Linen, wool and a proper headboard.", {}],
	"single_bed": ["Fur Bed", "Furniture", F.THING, Vector2i(2, 3), ["single_bed"], {"logs": 4, "plant_fiber": 4, "wolf_pelt": 1}, "Narrow, but the fur is warm.", {}],
	"straw_bed": ["Straw Bedroll", "Furniture", F.THING, Vector2i(2, 1), ["straw_bed", "straw_bed:flip"], {"plant_fiber": 6}, "Better than the ground.", {"solid": false}],
	"table": ["Oak Table", "Furniture", F.THING, Vector2i(4, 2), ["table_laid", "table"], {"logs": 5, "sticks": 2}, "Seats six. Right click clears it.", {"light": 40.0, "light_at": Vector2(14, -38)}],
	"round_table": ["Small Table", "Furniture", F.THING, Vector2i(2, 1), ["round_table", "round_table:flip"], {"logs": 2, "sticks": 1}, "A mug and a candle on it.", {"light": 34.0, "light_at": Vector2(4, -22)}],
	"chair": ["Oak Chair", "Furniture", F.THING, Vector2i(1, 1), ["chair_front", "chair_side", "chair_back", "chair_side:flip"], {"logs": 1, "sticks": 2}, "Right click turns it.", {}],
	"bench": ["Long Bench", "Furniture", F.THING, Vector2i(4, 1), ["bench"], {"logs": 2, "sticks": 2}, "Room for friends.", {}],
	"stool": ["Milking Stool", "Furniture", F.THING, Vector2i(1, 1), ["stool"], {"logs": 1, "sticks": 1}, "Three legs never wobble.", {}],
	"nightstand": ["Bedside Table", "Furniture", F.THING, Vector2i(1, 1), ["nightstand"], {"logs": 2}, "With a candle.", {"light": 40.0, "light_at": Vector2(0, -23)}],
	"desk": ["Writing Desk", "Furniture", F.THING, Vector2i(3, 1), ["desk", "desk:flip"], {"logs": 3, "sticks": 2}, "Parchment, quill and candle.", {"light": 42.0, "light_at": Vector2(15, -39)}],
	"spinning_wheel": ["Spinning Wheel", "Furniture", F.THING, Vector2i(2, 1), ["spinning_wheel", "spinning_wheel:flip"], {"logs": 2, "sticks": 4, "plant_fiber": 2}, "For long evenings.", {}],
	"rug_big": ["Great Rug", "Furniture", F.RUG, Vector2i(6, 4), ["rug_big"], {"plant_fiber": 12}, "Green wool with a gold border.", {}],
	"rug_small": ["Small Rug", "Furniture", F.RUG, Vector2i(3, 2), ["rug_small"], {"plant_fiber": 5}, "For cold mornings.", {}],
	"bear_rug": ["Bear Hide", "Furniture", F.RUG, Vector2i(4, 4), ["bear_rug"], {"wolf_pelt": 4}, "It lost.", {}],

	"counter": ["Kitchen Counter", "Kitchen", F.THING, Vector2i(4, 1), ["counter", "counter:flip"], {"logs": 4, "stones": 2}, "Bread, pan and flour sacks. Holds 5 things.", {"slots": 5}],
	"cauldron": ["Iron Cauldron", "Kitchen", F.THING, Vector2i(2, 1), ["cauldron"], {"stones": 6}, "Black with old soup.", {}],
	"wash_stand": ["Wash Stand", "Kitchen", F.THING, Vector2i(2, 1), ["wash_stand"], {"logs": 1, "stones": 1}, "Bowl and jug.", {}],
	"wash_tub": ["Wash Tub", "Kitchen", F.THING, Vector2i(2, 1), ["wash_tub"], {"logs": 3}, "Saturday's.", {}],
	"churn": ["Butter Churn", "Kitchen", F.THING, Vector2i(1, 1), ["churn"], {"logs": 1, "sticks": 1}, "Honest work.", {}],
	"keg": ["Ale Keg", "Kitchen", F.THING, Vector2i(2, 1), ["keg", "keg:flip"], {"logs": 3, "sticks": 1}, "Tapped and ready.", {}],
	"basket": ["Harvest Basket", "Kitchen", F.THING, Vector2i(2, 1), ["basket"], {"plant_fiber": 3}, "Apples and turnips.", {}],
	"veg_crate": ["Vegetable Crate", "Kitchen", F.THING, Vector2i(2, 1), ["veg_crate"], {"logs": 1, "sticks": 1}, "Cabbages and carrots.", {}],
	"grain_sacks": ["Grain Sacks", "Kitchen", F.THING, Vector2i(2, 1), ["grain_sacks"], {"plant_fiber": 4}, "Two sacks of barley.", {}],
	"broom": ["Straw Broom", "Kitchen", F.THING, Vector2i(1, 1), ["broom", "broom:flip"], {"sticks": 1, "plant_fiber": 1}, "It doesn't sweep by itself.", {"solid": false}],

	"chest": ["Iron-bound Chest", "Storage", F.THING, Vector2i(2, 1), ["chest"], {"logs": 4, "stones": 3}, "Holds 20 things.", {"slots": 20, "open": "chest_open"}],
	"crate": ["Storage Crate", "Storage", F.THING, Vector2i(1, 1), ["crate", "crate_plain"], {"logs": 3}, "Holds 10 things.", {"slots": 10}],
	"barrel": ["Oak Barrel", "Storage", F.THING, Vector2i(1, 1), ["barrel"], {"logs": 2, "stones": 1}, "Holds 5 things.", {"slots": 5}],
	"wardrobe": ["Wardrobe", "Storage", F.THING, Vector2i(3, 1), ["wardrobe"], {"logs": 6, "stones": 1}, "Holds 20 things.", {"slots": 20}],
	"dresser": ["Pewter Dresser", "Storage", F.THING, Vector2i(3, 1), ["dresser"], {"logs": 5, "stones": 1}, "Holds 10 things.", {"slots": 10}],
	"bookshelf": ["Shelf of Books", "Storage", F.THING, Vector2i(3, 1), ["bookshelf"], {"logs": 5, "plant_fiber": 2}, "Books, scrolls and jars. Holds 10 things.", {"slots": 10}],

	"hearth": ["Stone Hearth", "Fire and light", F.THING, Vector2i(4, 1), ["hearth"], {"stones": 14, "logs": 4}, "Always burning. Rest by it to refill your potions.", {"light": 120.0, "light_at": Vector2(0, -17), "fire": true, "rest": true}],
	"wall_torch": ["Wall Torch", "Fire and light", F.HUNG, Vector2i(1, 1), ["wall_torch", "wall_torch:flip"], {"sticks": 1, "plant_fiber": 1, "stones": 1}, "For house walls and log walls. Rain beats it low outdoors.", {"light": 78.0, "light_at": Vector2(3, -10), "fire": true}],
	"candle_stand": ["Candle Stand", "Fire and light", F.THING, Vector2i(1, 1), ["candle_stand"], {"stones": 3}, "Wrought iron, three candles.", {"light": 62.0, "light_at": Vector2(0, -26)}],
	"books": ["Books and Candle", "Fire and light", F.THING, Vector2i(1, 1), ["books"], {"logs": 1, "plant_fiber": 1}, "Read by it, not into it.", {"light": 36.0, "light_at": Vector2(0, -25)}],

	"wall_shelf": ["Shelf of Jars", "On the wall", F.HUNG, Vector2i(2, 1), ["wall_shelf", "wall_shelf:flip"], {"logs": 1, "stones": 1}, "Salves and spices.", {}],
	"cloth_shelf": ["Wash Shelf", "On the wall", F.HUNG, Vector2i(2, 1), ["cloth_shelf", "cloth_shelf:flip"], {"logs": 1, "plant_fiber": 1}, "Bowl, jug and linen.", {}],
	"herbs": ["Drying Herbs", "On the wall", F.HUNG, Vector2i(2, 1), ["herbs"], {"sticks": 1, "marshwort": 1}, "They smell of the marsh.", {}],
	"sausages": ["Meat Rack", "On the wall", F.HUNG, Vector2i(2, 1), ["sausages"], {"sticks": 3}, "Sausages and garlic.", {}],
	"antlers": ["Stag Antlers", "On the wall", F.HUNG, Vector2i(2, 1), ["antlers"], {"logs": 1, "wolf_fang": 1}, "He was old, and you were quick.", {}],
	"shield_plaque": ["Shield and Swords", "On the wall", F.HUNG, Vector2i(2, 1), ["shield_plaque"], {"logs": 1, "stones": 4}, "Your grandfather's, you say.", {}],
	"banner": ["Stag Banner", "On the wall", F.HUNG, Vector2i(2, 1), ["banner"], {"plant_fiber": 5, "sticks": 1}, "The colours of the house.", {}],

	"armour_stand": ["Armour Stand", "Hall and yard", F.THING, Vector2i(2, 1), ["armour_stand"], {"logs": 1, "stones": 5}, "Mail and kettle helm.", {}],
	"weapon_rack": ["Weapon Rack", "Hall and yard", F.THING, Vector2i(2, 1), ["weapon_rack"], {"logs": 2, "stones": 4}, "Spears, axe and sword.", {}],
	"sword_barrel": ["Barrel of Blades", "Hall and yard", F.THING, Vector2i(1, 1), ["sword_barrel"], {"logs": 2, "stones": 3}, "Mind your fingers.", {}],
	"anvil": ["Anvil", "Hall and yard", F.THING, Vector2i(2, 1), ["anvil", "anvil:flip"], {"stones": 10, "logs": 1}, "It waits for a smith.", {}],
	"log_stack": ["Stacked Logs", "Hall and yard", F.THING, Vector2i(2, 1), ["log_stack"], {"logs": 6}, "Split and dry.", {}],
	"bucket": ["Water Bucket", "Hall and yard", F.THING, Vector2i(1, 1), ["bucket"], {"logs": 1}, "Full to the brim.", {}],
	"potted_herb": ["Potted Herb", "Hall and yard", F.THING, Vector2i(1, 1), ["potted_herb"], {"stones": 1, "marshwort": 1}, "Something green.", {}],
}


func _initialize() -> void:
	build()
	quit()


static func build() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://data/home"))
	for id: String in THINGS:
		var row: Array = THINGS[id]
		var rest: Dictionary = row[7]
		var path := "res://data/home/%s.tres" % id
		if not ResourceLoader.exists(path):
			var f := Furnishing.new()
			f.id = StringName(id)
			f.layer = row[2]
			f.size = row[3]
			f.pics = PackedStringArray(row[4])
			f.wall = rest.get("wall", &"")
			f.solid = rest.get("solid", row[2] == F.THING or row[2] == F.WALL)
			f.slots = rest.get("slots", 0)
			f.open_pic = rest.get("open", "")
			f.light = rest.get("light", 0.0)
			f.light_at = rest.get("light_at", Vector2.ZERO)
			f.fire = rest.get("fire", false)
			f.rest = rest.get("rest", false)
			_save(f, path)
		var item_path := "res://data/items/home_%s.tres" % id
		if not ResourceLoader.exists(item_path):
			var item := ItemData.new()
			item.id = StringName("home_" + id)
			item.display_name = row[0]
			item.description = row[6]
			item.kind = ItemData.Kind.MATERIAL
			item.max_stack = 999
			item.furnishing = load(path)
			item.icon = load("res://assets/art/items/home_%s.png" % id)
			_save(item, item_path)
		var recipe_path := "res://data/recipes/home_%s.tres" % id
		if not ResourceLoader.exists(recipe_path):
			var r := Recipe.new()
			r.id = StringName("home_" + id)
			r.result = load(item_path)
			r.result_count = rest.get("many", 1)
			r.station = &"workbench"
			r.category = row[1]
			for need: String in row[5]:
				r.ingredients.append(load("res://data/items/%s.tres" % need))
				r.amounts.append(int(row[5][need]))
			_save(r, recipe_path)


static func _save(res: Resource, path: String) -> void:
	if ResourceSaver.save(res, path) != OK:
		push_error("can't save " + path)
