class_name Cooker
extends Node2D
## What cooks over a fire: the kitchen's pot, oven and spit, or the cooking pot hung over the bonfire. A child of
## its fire (FuelFire), group cooker. Each of its `kinds` cooks one dish at a time, on game time (T speeds it up)
## and only while the fire burns; done, the dish waits until someone takes it out (it doesn't burn). KitchenPanel
## starts dishes and takes them out. What cooks shows: steam over the pot, embers in the oven, a roast on the
## spit, and the finished dish bobbing over it.
##
## Recipes (data/recipes/food_*.tres) by station: &"kitchen" is cut up on the table (no fire); &"pot" are the basic
## dishes, for any pot; &"stew", &"oven" and &"spit" need the kitchen.

signal changed

const ART := preload("res://assets/art/home/home.png")
const STEAM := Color(0.86, 0.86, 0.84)

static var _all: Array[Recipe] = []

## What it has: &"pot", &"oven", &"spit".
var kinds: Array[StringName] = [&"pot"]
## The kitchen: also the advanced dishes.
var advanced: bool = false
var fire: FuelFire
## Kind -> where it cooks, from here (steam and the finished dish show there).
var spots: Dictionary = {}
## Kind -> {"recipe": Recipe, "left": game seconds}.
var jobs: Dictionary = {}
var tell: Callable ## called when someone here started or took something: the others must hear of it
## Kitchen only: pictures (regions of ART) drawn over the flames, and where.
var pot_pic: Rect2
var roast_pic: Rect2
var pics_at := Vector2.ZERO

var _t: float = 0.0


func _ready() -> void:
	add_to_group(&"cooker")


static func recipes_at(station: StringName) -> Array[Recipe]:
	if _all.is_empty():
		for file in ResourceLoader.list_directory("res://data/recipes/"):
			if file.begins_with("food_"):
				var r := load("res://data/recipes/" + file) as Recipe
				if r and r.enabled:
					_all.append(r)
		_all.sort_custom(func(a: Recipe, b: Recipe) -> bool: return a.category < b.category if a.category != b.category else a.id < b.id)
	var out: Array[Recipe] = []
	for r in _all:
		if r.station == station:
			out.append(r)
	return out


## The dishes it can make in `kind`: basic ones first.
func dishes(kind: StringName) -> Array[Recipe]:
	if kind != &"pot":
		return recipes_at(kind)
	var out := recipes_at(&"pot")
	if advanced:
		out.append_array(recipes_at(&"stew"))
	return out


func is_free(kind: StringName) -> bool:
	return not jobs.has(kind)


func is_ready_to_eat(kind: StringName) -> bool:
	return jobs.has(kind) and float(jobs[kind]["left"]) <= 0.0


func is_empty() -> bool:
	return jobs.is_empty()


## 0..1 of the way there.
func progress(kind: StringName) -> float:
	if not jobs.has(kind):
		return 0.0
	return 1.0 - clampf(float(jobs[kind]["left"]) / maxf((jobs[kind]["recipe"] as Recipe).cook_seconds, 0.01), 0.0, 1.0)


## Puts a dish on, with what it takes out of the bag.
func start(kind: StringName, recipe: Recipe, inventory: Inventory) -> bool:
	if not kind in kinds or not is_free(kind) or not fire.is_lit() or not recipe in dishes(kind) or not recipe.can_craft(inventory):
		return false
	for i in recipe.ingredients.size():
		Recipe.take(inventory, recipe.ingredients[i], recipe.amount(i))
	jobs[kind] = {"recipe": recipe, "left": recipe.cook_seconds}
	_told()
	return true


## The finished dish into the bag. False if it isn't done or there is no room.
func collect(kind: StringName, inventory: Inventory) -> bool:
	if not is_ready_to_eat(kind):
		return false
	var recipe := jobs[kind]["recipe"] as Recipe
	if not inventory.has_room(recipe.result, recipe.result_count):
		return false
	inventory.add(recipe.result, recipe.result_count)
	jobs.erase(kind)
	_told()
	return true


## Cooks on for `seconds` of game time.
func advance(seconds: float) -> void:
	if not fire.is_lit():
		return
	for kind: StringName in jobs:
		var left := float(jobs[kind]["left"])
		if left > 0.0:
			jobs[kind]["left"] = left - seconds
			if left - seconds <= 0.0:
				changed.emit()
				var player := get_tree().get_first_node_in_group(&"player") as Player
				if player and player.global_position.distance_to(global_position) < 260.0:
					player.play_sound(&"shield_ready")


func _told() -> void:
	changed.emit()
	queue_redraw()
	if tell.is_valid():
		tell.call()


func _process(delta: float) -> void:
	_t += delta
	advance(fire.game_time(delta))
	if not jobs.is_empty():
		queue_redraw()


func _draw() -> void:
	if pot_pic.has_area():
		draw_texture_rect_region(ART, Rect2(pics_at, pot_pic.size), pot_pic)
	if roast_pic.has_area() and jobs.has(&"spit"):
		var turn := roundf(sin(_t * 2.0) * 0.6) if not is_ready_to_eat(&"spit") and fire.is_lit() else 0.0
		draw_texture_rect_region(ART, Rect2(pics_at + Vector2(0, turn), roast_pic.size), roast_pic)
	for kind: StringName in jobs:
		var at: Vector2 = spots.get(kind, Vector2.ZERO)
		if is_ready_to_eat(kind):
			var icon := (jobs[kind]["recipe"] as Recipe).result.icon
			var up := roundf(sin(_t * 3.0) * 1.5)
			draw_circle(at + Vector2(0, -13 + up), 10.0, Color(0.05, 0.04, 0.03, 0.55))
			draw_arc(at + Vector2(0, -13 + up), 10.0, 0.0, TAU, 24, Color("e8b341"), 1.0)
			draw_texture(icon, (at + Vector2(-8, -21 + up)).round())
		elif fire.is_lit():
			if kind == &"oven":
				for i in 5: # embers in its mouth
					var heat := 0.5 + 0.5 * sin(_t * 5.0 + i * 1.7)
					draw_rect(Rect2((at + Vector2(-4 + i * 2, 2 - i % 2)).round(), Vector2(2, 1)), Color("c9501d").lerp(Color("f9c14e"), heat))
			for i in 6: # steam
				var age := fposmod(_t * 0.45 + i / 6.0, 1.0)
				var p := at + Vector2(sin(age * 5.0 + i * 2.1) * 3.0, -3.0 - age * 17.0)
				draw_rect(Rect2(p.round(), Vector2(2, 2) if age < 0.7 else Vector2.ONE), Color(STEAM, 0.55 * (1.0 - age)))


# ---------------------------------------------------------------- saving, co-op

func save_state() -> Dictionary:
	var out := {}
	for kind: StringName in jobs:
		out[kind] = [(jobs[kind]["recipe"] as Recipe).resource_path, float(jobs[kind]["left"])]
	return out


func load_state(state: Dictionary) -> void:
	jobs.clear()
	for kind: Variant in state:
		var recipe := SaveGame.resource(String(state[kind][0])) as Recipe
		if recipe and StringName(kind) in kinds:
			jobs[StringName(kind)] = {"recipe": recipe, "left": float(state[kind][1])}
	changed.emit()
	queue_redraw()
