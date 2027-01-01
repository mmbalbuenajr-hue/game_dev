class_name HomeStarter
extends RefCounted
## His house as it stands on the first day, and with it the whole town of TownPlan. All ordinary pieces: he can
## take his own down, move them, and craft more; the town's stay (Home.towns). Tiles.

const HOUSE := Rect2i(145, 91, 18, 13) ## its walls included
const DOORS: Array[Vector2i] = [Vector2i(153, 103), Vector2i(154, 103)]
const WINDOWS: Array[Vector2i] = [Vector2i(148, 103), Vector2i(159, 103)]
const KITCHEN: Array[Rect2i] = [Rect2i(146, 92, 6, 5), Rect2i(146, 97, 4, 6)] ## flagstones
## [what, tile (north-west), turn]
const INSIDE: Array = [
	["rug_big", Vector2i(151, 97), 0], ["bear_rug", Vector2i(152, 93), 0], ["rug_small", Vector2i(157, 98), 0],
	["bookshelf", Vector2i(156, 92), 0], ["dresser", Vector2i(159, 92), 0], ["kitchen", Vector2i(146, 92), 0], ["hearth", Vector2i(152, 92), 0],
	["nightstand", Vector2i(158, 95), 0], ["double_bed", Vector2i(159, 95), 0],
	["churn", Vector2i(146, 97), 0], ["barrel", Vector2i(146, 98), 0],
	["chest", Vector2i(146, 100), 0], ["crate", Vector2i(148, 100), 1], ["barrel", Vector2i(146, 101), 0], ["crate", Vector2i(147, 101), 0],
	["grain_sacks", Vector2i(146, 102), 0], ["veg_crate", Vector2i(148, 102), 0], ["broom", Vector2i(147, 98), 0],
	["table", Vector2i(152, 98), 0], ["chair", Vector2i(153, 97), 0], ["chair", Vector2i(154, 97), 0],
	["chair", Vector2i(153, 100), 2], ["chair", Vector2i(154, 100), 2], ["chair", Vector2i(151, 99), 1], ["chair", Vector2i(156, 99), 3],
	["candle_stand", Vector2i(149, 98), 0],
	["potted_herb", Vector2i(161, 98), 0], ["candle_stand", Vector2i(158, 97), 0], ["chest", Vector2i(160, 99), 0], ["chest", Vector2i(160, 101), 0],
	["chest", Vector2i(146, 95), 0], ["chest", Vector2i(148, 95), 0], ["chest", Vector2i(150, 95), 0], ["chest", Vector2i(155, 102), 0],
	["chest", Vector2i(149, 100), 0], ["chest", Vector2i(157, 102), 0], ["chest", Vector2i(157, 100), 0], ["keg", Vector2i(150, 102), 0],
	["wall_torch", Vector2i(152, 103), 1], ["wall_torch", Vector2i(155, 103), 0], ["banner", Vector2i(150, 103), 0], ["banner", Vector2i(156, 103), 0],
]
const LOOK := "stone_" ## what his walls are of ("": logs, "stone_", "daub_")
const ROOF: Array = [&"shingle", "long", true] ## Home._cover
const STOCK := 999 ## of every piece, in the chests (for testing)
## In the kitchen's chest: materials, fuel and something to cook with.
const MATERIALS := {"logs": 99, "sticks": 99, "stones": 99, "plant_fiber": 99, "charcoal": 40, "marshwort": 10, "carrot": 20,
	"mushrooms": 20, "nuts": 20, "mud_carp": 6, "barley": 20, "boar_meat": 10, "bilberries": 12, "wild_garlic": 8, "cooking_pot": 1,
	"hay": 40, "live_hen": 4, "live_calf": 2, "live_lamb": 2, "live_piglet": 2, "live_kid": 2} # (the animals: for testing)
## On the shelves, slot by slot.
const BOOKS: Array = [["book_red", 3], ["book_green", 2], [], ["scrolls", 3], ["great_tome", 1], [], ["book_blue", 3], [], [], ["scrolls", 1],
	["book_brown", 2], []]
const WARE: Array = [["pewter_plate", 1], ["pewter_plate", 1], [], ["clay_jug", 1], ["wooden_bowl", 2], ["pewter_cup", 2], [], []]


static func furnish(home: Home) -> void:
	for y in range(HOUSE.position.y, HOUSE.end.y):
		for x in range(HOUSE.position.x, HOUSE.end.x):
			var t := Vector2i(x, y)
			home.put(&"stone_floor" if KITCHEN.any(func(r: Rect2i) -> bool: return r.has_point(t)) else &"plank_floor", t)
			if x == HOUSE.position.x or x == HOUSE.end.x - 1 or y == HOUSE.position.y or y == HOUSE.end.y - 1:
				home.put(StringName(LOOK + ("door" if t in DOORS else "window" if t in WINDOWS else "wall")), t)
	raise_town(home)
	var stock := _stock()
	for row: Array in INSIDE:
		var contents: Array = []
		if row[0] == "chest" and row[1] == Vector2i(146, 100):
			for id: String in MATERIALS:
				contents.append(["res://data/items/%s.tres" % id, MATERIALS[id], 0, 0.0])
		elif row[0] == "chest":
			contents = stock.slice(0, 20)
			stock = stock.slice(20)
		elif row[0] in ["bookshelf", "dresser"]:
			for e: Array in (BOOKS if row[0] == "bookshelf" else WARE):
				contents.append(["res://data/items/%s.tres" % e[0], e[1], 0, 0.0] if not e.is_empty() else [])
		home.put(StringName(row[0]), row[1], row[2], contents)
		home.stock_fire(row[1], home.kind(StringName(row[0])))


## Everything of the town but his own house.
static func raise_town(home: Home) -> void:
	home.noting = true
	for id: StringName in TownPlan.BUILDINGS:
		_raise(home, TownPlan.BUILDINGS[id])
	for kind: StringName in TownPlan.PENS:
		raise_pen(home, TownPlan.PENS[kind]["rect"], TownPlan.PENS[kind]["gate"], TownPlan.PENS[kind]["things"], TownPlan.PENS[kind]["cut"])
	fence_fields(home)
	for row: Array in TownPlan.YARD:
		home.put(StringName(row[0]), row[1], row[2])
		home.stock_fire(row[1], home.kind(StringName(row[0])))
	home.noting = false


## The walls, fences and scarecrows of the fields, wherever nothing else stands.
static func fence_fields(home: Home) -> void:
	for id: StringName in TownPlan.PLOTS:
		var edge := TownPlan.border(id)
		for at: Vector2i in edge:
			if edge[at] != "" and not home.is_taken(at):
				home.put(StringName(edge[at]), at)
	for at in TownPlan.SCARECROWS:
		if not home.is_taken(at):
			home.put(&"scarecrow", at)


## An older game's plain wall as the house it belongs to has it now.
static func dressed(id: StringName, at: Vector2i) -> StringName:
	if not id in [&"wall", &"window", &"door"]:
		return id
	if HOUSE.has_point(at):
		return StringName(LOOK + id)
	var b := TownPlan.building_at(at)
	return StringName(String(TownPlan.BUILDINGS[b]["look"]) + id) if b != &"" else id


## A fence round `r` with a gate in it, and what stands inside.
static func raise_pen(home: Home, r: Rect2i, gate: Vector2i, things: Array, cuts: Array = []) -> void:
	for at in TownPlan.ring(r, cuts):
		home.put(&"pen_gate" if at == gate else &"fence", at)
	for row: Array in things:
		home.put(StringName(row[0]), row[1], row[2])


## One building of the town: floor, walls, doors, windows, and what is in it.
static func _raise(home: Home, b: Dictionary) -> void:
	var r: Rect2i = b["rect"]
	var look: String = b["look"]
	var parted: int = b.get("inner_x", -1)
	var whole := r.merge(b["wing"]) if b.has("wing") else r
	for y in whole.size.y:
		for x in whole.size.x:
			var at := Vector2i(x, y)
			if not TownPlan.covers(b, r.position + at):
				continue
			home.put(b["floor_right"] if parted >= 0 and x > parted else b["floor"], r.position + at)
			if range(9).any(func(k: int) -> bool: return not TownPlan.covers(b, r.position + at + Vector2i(k % 3 - 1, k / 3 - 1))):
				home.put(StringName(look + ("door" if at in b["doors"] else "window" if at in b["windows"] else "wall")), r.position + at)
			elif x == parted:
				home.put(StringName(look + ("door" if y == int(b["inner_door"]) else "wall")), r.position + at)
	for row: Array in b["things"]:
		var at: Vector2i = r.position + (row[1] as Vector2i)
		home.put(StringName(row[0]), at, row[2], _contents(row))
		home.stock_fire(at, home.kind(StringName(row[0])))
	for row: Array in b.get("out", []):
		home.put(StringName(row[0]), row[1], row[2], _contents(row))
		home.stock_fire(row[1], home.kind(StringName(row[0])))


static func _contents(row: Array) -> Array:
	return (row[3] as Array).map(func(e: Array) -> Array: return ["res://data/items/%s.tres" % e[0], e[1], 0, 0.0] if not e.is_empty() else []) if row.size() > 3 else []


## Every piece there is, in the order of the workbench's tabs, as storage slots.
static func _stock() -> Array:
	var by_tab := {}
	for file in ResourceLoader.list_directory("res://data/recipes/"):
		if file.begins_with("home_"):
			var r := load("res://data/recipes/" + file) as Recipe
			if not r.enabled:
				continue
			if not by_tab.has(r.category):
				by_tab[r.category] = []
			(by_tab[r.category] as Array).append([r.result.resource_path, STOCK, 0, 0.0])
	var out: Array = []
	for tab: String in ["House", "Furniture", "Kitchen", "Storage", "Fire and light", "On the wall", "Hall and yard", "Farmyard", "Trades"]:
		out.append_array(by_tab.get(tab, []))
	return out
