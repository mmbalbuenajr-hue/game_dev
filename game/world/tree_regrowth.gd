class_name TreeRegrowth
extends Node
## Felled trees grow back where they stood: the stump sprouts a sapling after `sapling_days`, which is a
## young tree after `young_days` more, and the old tree again after `mature_days` more. Cutting it on the
## way starts it over. Dead trees don't come back, and nothing grows under him, a monster or a farm plot
## (it tries again the next day). A child of Harvesting, which reports what falls and saves it. In co-op
## the host's days count and he tells each step.

enum Stage { STUMP, SAPLING, YOUNG, MATURE }

const PROPS := "res://game/world/props/%s.tscn"
const STAGE_PROP := {Stage.SAPLING: "sapling", Stage.YOUNG: "tree_young"}
const NEVER: Array[String] = ["dead_tree", "dead_trunk_broken"]

@export var sapling_days: int = 2
@export var young_days: int = 3
@export var mature_days: int = 4

## Where a tree stood (rounded) -> {"prop": its scene's name, "flip", "stage", "day": when that stage began}
var trees: Dictionary = {}

var harvesting: Harvesting


func _ready() -> void:
	var clock := get_node_or_null(^"/root/GameClock")
	if clock:
		clock.connect(&"day_passed", func(_d: int) -> void: grow())


func _today() -> int:
	var clock := get_node_or_null(^"/root/GameClock")
	return int(clock.get(&"day")) if clock else 1


## Something broke at `at`. True if it was something regrown here (so not one of the map's own things).
func broke(at: Vector2, prop: String, flip: bool, fell: bool) -> bool:
	var key := Vector2i(at.round())
	if trees.has(key):
		if int(trees[key]["stage"]) == Stage.STUMP:
			return false # its stump
		trees[key]["stage"] = Stage.STUMP
		trees[key]["day"] = _today()
		return true
	if fell and not prop in NEVER:
		trees[key] = {"prop": prop, "flip": flip, "stage": Stage.STUMP, "day": _today()}
	return false


## A day has passed: everything that is due takes its next step.
func grow() -> void:
	if Coop.guest():
		return
	for key: Vector2i in trees.keys():
		var t: Dictionary = trees[key]
		var wait: int = [sapling_days, young_days, mature_days][int(t["stage"])]
		if _today() - int(t["day"]) >= wait and not _blocked(Vector2(key), int(t["stage"]) + 1):
			step(key, int(t["stage"]) + 1)
			Coop.tell(&"grow", [key, trees[key]["stage"] if trees.has(key) else Stage.MATURE])


## Brings the tree at `key` to `stage` (fully grown: it is one of the map's own trees again).
func step(key: Vector2i, stage: int, animate: bool = true) -> void:
	if not trees.has(key):
		return
	var t: Dictionary = trees[key]
	if stage == Stage.YOUNG and t["prop"] == STAGE_PROP[Stage.YOUNG]:
		stage = Stage.MATURE
	t["stage"] = stage
	t["day"] = _today()
	_place(Vector2(key), STAGE_PROP.get(stage, t["prop"]), bool(t["flip"]), animate)
	if stage == Stage.MATURE:
		trees.erase(key)
		harvesting.forget(Vector2(key))


## A piece of the wilds is back: the trees growing again in it stand as high as they are.
func restore(area: Rect2) -> void:
	for key: Vector2i in trees:
		var stage := int(trees[key]["stage"])
		if stage != Stage.STUMP and area.has_point(Vector2(key)) and Wilds.is_wild(Vector2(key)):
			_place(Vector2(key), STAGE_PROP.get(stage, trees[key]["prop"]), bool(trees[key]["flip"]), false)


func _blocked(at: Vector2, stage: int) -> bool:
	var room := 14.0 if stage == Stage.SAPLING else 26.0
	for who in Coop.players(get_tree()):
		if who.global_position.distance_to(at) < room:
			return true
	for m in get_tree().get_nodes_in_group(&"monster"):
		if (m as Node2D).global_position.distance_to(at) < room:
			return true
	if Fort.enclosed(get_tree(), at):
		return true # walled land stays clear
	var fort := get_tree().get_first_node_in_group(&"fort") as Fort
	if fort and fort.is_taken(Vector2i((at / 16.0).floor())):
		return true
	var farm := get_tree().get_first_node_in_group(&"farm_land") as FarmLand
	if farm:
		var cell := farm.cell_at(at)
		for y in range(-1, 2):
			for x in range(-1, 2):
				if farm.plots.has(cell + Vector2i(x, y)):
					return true
	return false


func _place(at: Vector2, prop: String, flip: bool, animate: bool) -> void:
	var wilds := Wilds.of(get_tree())
	if wilds and not wilds.is_loaded(at):
		return # it grows unseen; restore() sets it there when someone comes
	var old := harvesting.thing_at(at)
	if old:
		old.queue_free()
	var node := (load(PROPS % prop) as PackedScene).instantiate() as Harvestable
	node.position = at
	var sprite := node.get_node(^"Sprite") as Sprite2D
	if flip:
		sprite.flip_h = true
		sprite.offset.x = -(sprite.texture.get_width() + sprite.offset.x)
	harvesting.chunk_for(at).add_child(node)
	if animate:
		sprite.scale = Vector2(0.6, 0.35)
		var t := sprite.create_tween()
		t.tween_property(sprite, ^"scale", Vector2(1.04, 1.06), 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(sprite, ^"scale", Vector2.ONE, 0.2)
	var critters := get_tree().get_first_node_in_group(&"critter_spawner") as CritterSpawner
	if critters:
		critters.add_prop(node)
	harvesting.object_broken.emit(at, false) # the minimap paints this spot again


# ---------------------------------------------------------------- saving (Harvesting)

func save_state() -> Array:
	var out: Array = []
	for key: Vector2i in trees:
		var t: Dictionary = trees[key]
		out.append([key, t["prop"], t["flip"], t["stage"], t["day"]])
	return out


func load_state(saved: Array) -> void:
	trees.clear()
	for row: Array in saved:
		var prop := String(row[1])
		if not ResourceLoader.exists(PROPS % prop) or prop.contains("/"):
			continue
		trees[row[0]] = {"prop": prop, "flip": row[2], "stage": int(row[3]), "day": int(row[4])}
		if int(row[3]) != Stage.STUMP:
			step(row[0], int(row[3]), false)
			trees[row[0]]["day"] = int(row[4])
