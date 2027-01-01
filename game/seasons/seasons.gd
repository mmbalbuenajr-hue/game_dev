class_name Seasons
extends Node
## The four seasons of the forest (docs/seasons.md). Group: seasons. Made by the forest's map (test_map.gd) and
## found nowhere else: ask Seasons.of(tree), which is null in a place without seasons (a dungeon), and treat
## null as "as usual". When the season is comes from GameClock; what it brings from data/seasons/<id>.tres.
##
## It turns the forest from one look to the next: pictures (assets/art/seasons/<season>/<same name>.png, same
## size as the usual ones) on every prop, the tall grass, the camp and the fort, one after the other over
## `turn_seconds`; the ground by a shader that spreads the new ground in patches; ice on the ponds in winter
## (he can walk on it; the lake is too deep to freeze); what drifts in the air. A loaded game or a jump in time
## shows the new season at once.

signal changed(season: StringName)

const FOLDER := "res://data/seasons/%s.tres"
const ART := "res://assets/art/seasons/%s/%s.png"
const GROUND_ART := "ground"
const GROUND_NOISE := preload("res://assets/art/tilesets/forest/ground_noise.png")
const LAIR_GROUNDS := preload("res://assets/art/environment/lairs/grounds.png")
const GROUND_SHADER := preload("res://game/seasons/ground.gdshader")
const DECOR := {&"spring": 1, &"summer": 2, &"autumn": 3, &"winter": 4, &"long_dusk": 5}
const PARTS_DIR := "res://assets/art/"

@export var turn_seconds: float = 90.0

var season: StringName = &""
var data: SeasonData
## How far the forest has turned to this season's look (0..1).
var turned: float = 1.0
## The ponds' ice (0 open water .. 1 frozen over).
var ice: float = 0.0
var forage: Forage
var shrines: Shrines

var _clock: Node
var _from: StringName = &""
var _queue: Array[Sprite2D] = []
var _queue_all: int = 1
var _ground: ShaderMaterial
var _water: TileMapLayer
var _lake_wall: TileMapLayer
var _waters: FishingWaters
var _age: float = 0.0
static var _kinds: Dictionary = {} # a picture's path -> all of its kind
var _art: Dictionary = {} # "season/name" -> Texture2D or null


## The seasons of the place he is in, or null where there are none.
static func of(tree: SceneTree) -> Seasons:
	return tree.get_first_node_in_group(&"seasons") as Seasons if tree else null


## The season's data where there are seasons, or null.
static func now(tree: SceneTree) -> SeasonData:
	var s := of(tree)
	return s.data if s else null


func _init() -> void:
	name = "Seasons"


func _ready() -> void:
	add_to_group(&"seasons")
	_clock = get_node(^"/root/GameClock")
	_clock.connect(&"season_changed", _on_season_changed)
	_clock.connect(&"day_passed", _on_day_passed)
	forage = Forage.new()
	add_child(forage)
	shrines = Shrines.new()
	add_child(shrines)
	season = _clock.get(&"season")
	data = load(FOLDER % season) as SeasonData
	_start.call_deferred()


func _exit_tree() -> void:
	_clock.set(&"dusk_darkness", 0.5)


func _start() -> void:
	await get_tree().physics_frame
	var ground := get_tree().get_first_node_in_group(&"world_ground") as TileMapLayer
	if ground:
		_ground = ShaderMaterial.new()
		_ground.shader = GROUND_SHADER
		var source := ground.tile_set.get_source(ground.tile_set.get_source_id(0)) as TileSetAtlasSource
		_ground.set_shader_parameter(&"stride", 18.0 if source.use_texture_padding else 16.0)
		_ground.set_shader_parameter(&"noise", GROUND_NOISE)
		_ground.set_shader_parameter(&"lair_floor", LAIR_GROUNDS)
		if Wilds.of(get_tree()) and ResourceLoader.exists(Lairland.MAP):
			_ground.set_shader_parameter(&"lair_map", Lairland.picture())
			_ground.set_shader_parameter(&"wither", Lairland.withers())
			_ground.set_shader_parameter(&"land", Vector4(WildsGen.RECT.position.x, WildsGen.RECT.position.y, WildsGen.RECT.size.x, WildsGen.RECT.size.y) * 16.0)
		ground.material = _ground
	_water = get_tree().get_first_node_in_group(&"world_water") as TileMapLayer
	_waters = get_tree().get_first_node_in_group(&"fishing_waters") as FishingWaters
	_show_at_once()


## This season now, all of it at once: the look, the ice, weather that belongs to it and its monsters (testing:
## the buttons under the clock).
func jump_to(to: StringName) -> void:
	if to == season or Coop.guest():
		return
	_clock.call(&"jump_to", to)
	_become(to, true)
	_clock.emit_signal(&"season_changed", to)
	SeasonCard.show_for(get_tree(), data)
	var weather := get_tree().get_first_node_in_group(&"weather") as Weather
	if weather:
		if to == &"long_dusk" and weather.current.id != &"gloom":
			weather.set_weather(&"gloom")
		weather.settle()
	var spawner := get_tree().get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	if spawner:
		spawner.renew()


func _on_season_changed(next: StringName) -> void:
	if next == season:
		return
	_become(next, _age < 3.0)
	if _age >= 3.0:
		SeasonCard.show_for(get_tree(), data)


func _on_day_passed(_day: int) -> void:
	forage.new_day()
	if data and data.morning_fog > 0.0 and not Coop.guest():
		var weather := get_tree().get_first_node_in_group(&"weather") as Weather
		if weather and not weather.is_raining() and randf() < data.morning_fog:
			weather.set_weather(&"fog", false, 2)


func _become(next: StringName, at_once: bool) -> void:
	_from = season
	season = next
	data = load(FOLDER % season) as SeasonData
	if at_once:
		_show_at_once()
	else:
		turned = 0.0
		_set_ground()
		_queue = _sprites()
		_queue.shuffle()
		_queue_all = maxi(_queue.size(), 1)
	changed.emit(season)


func _show_at_once() -> void:
	_from = season
	turned = 1.0
	_queue.clear()
	for s in _sprites():
		dress(s)
	_set_ground()
	_finish_turn()
	ice = 1.0 if season == &"winter" else 0.0
	_set_ice()


func _process(delta: float) -> void:
	_age += delta
	if _clock.get(&"season") != season: # a loaded game, or the time was set
		_become(_clock.get(&"season"), true)
	if turned < 1.0:
		var speed: float = _clock.get(&"time_scale")
		if Input.is_action_pressed(&"time_fast"):
			speed *= float(_clock.get(&"fast_forward"))
		turned = minf(turned + delta * speed / turn_seconds, 1.0)
		var left := int(_queue_all * (1.0 - turned))
		while _queue.size() > left:
			var s: Variant = _queue.pop_back()
			if is_instance_valid(s):
				dress(s as Sprite2D)
		if _ground:
			_ground.set_shader_parameter(&"turn", turned)
		if season == &"winter" or _from == &"winter":
			ice = turned if season == &"winter" else 1.0 - turned
			_set_ice()
		if turned >= 1.0:
			_finish_turn()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_season") and not Coop.guest():
		_clock.call(&"next_season")


# ---------------------------------------------------------------- pictures

## The season's picture of `usual` (the usual one where there is none).
func art(usual: Texture2D) -> Texture2D:
	return art_named(usual.resource_path.get_file().get_basename(), usual) if usual else null


func art_named(file: String, usual: Texture2D) -> Texture2D:
	var key := "%s/%s" % [season, file]
	if not _art.has(key):
		var path := ART % [season, file]
		var now_ := load(path) as Texture2D if ResourceLoader.exists(path) else null
		# (one of another size is left over from an older version of the art)
		_art[key] = now_ if now_ and (usual == null or now_.get_size() == usual.get_size()) else null
	return _art[key] if _art[key] else usual


## Out of the light in a season whose dark is dangerous?
func in_dread(at: Vector2) -> bool:
	return data != null and data.dread and not NightVision.lit(get_tree(), at)


## Things of one kind aren't all alike: <name>_b.png, _c.png beside a picture are others of it, on the same canvas.
## Which one stands at a spot is always the same (on every PC, and from the air).
static func kinds_of(usual: Texture2D) -> Array[Texture2D]:
	var path := usual.resource_path
	if not _kinds.has(path):
		var out: Array[Texture2D] = [usual]
		if path.contains("/environment/forest/") or path.contains("/environment/lairs/") or path.contains("/environment/goblin_camp/"):
			for tail: String in ["_b", "_c"]:
				var more := path.get_basename() + tail + ".png"
				if not ResourceLoader.exists(more):
					break
				out.append(load(more) as Texture2D)
		_kinds[path] = out
	return _kinds[path]


static func kind_at(usual: Texture2D, at: Vector2) -> Texture2D:
	var all := kinds_of(usual)
	return all[which(at, all.size())]


static func which(at: Vector2, count: int) -> int:
	var x := roundi(at.x)
	var y := roundi(at.y)
	return posmod((x * 73 + y * 151) ^ (x * 7 + y * 3 >> 3), count) if count > 1 else 0


## Gives a world object's sprite its picture for this season.
func dress(s: Sprite2D) -> void:
	if s == null or s.texture == null:
		return
	if not s.has_meta(&"usual_art"):
		if not s.texture.resource_path.begins_with(PARTS_DIR):
			return
		s.set_meta(&"usual_art", kind_at(s.texture, (s.get_parent() as Node2D).global_position if s.get_parent() is Node2D else s.global_position))
	s.texture = art(s.get_meta(&"usual_art") as Texture2D)


## Every standing thing's sprite: props (in their chunks), the camp's pieces, the lilies, the tall grass.
func _sprites() -> Array[Sprite2D]:
	var out: Array[Sprite2D] = []
	var map := get_parent()
	var holders: Array[Node] = [map.get_node_or_null(^"Entities"), map.get_node_or_null(^"PondDecor")]
	for holder in holders:
		if holder == null:
			continue
		for n in holder.get_children():
			for thing: Node in (n.get_children() if n.is_in_group(&"map_chunk") else [n]):
				if thing is Player or thing is Monster:
					continue
				var s := thing.get_node_or_null(^"Sprite") as Sprite2D
				if s:
					out.append(s)
	for n in get_tree().get_nodes_in_group(&"ground_cover"):
		var s := (n as Sprite2D) if n is Sprite2D else n.get_node_or_null(^"Sprite") as Sprite2D
		if s and not s in out:
			out.append(s)
	var grass := get_tree().get_first_node_in_group(&"tall_grass") as TallGrass
	if grass:
		out.append_array(grass.sprites())
	return out


func _finish_turn() -> void:
	var map := get_parent()
	var ambience := map.get_node_or_null(^"Ambience")
	if ambience:
		ambience.call(&"set_drift", data.drift, data.drift_colors)
	var fort := get_tree().get_first_node_in_group(&"fort") as Fort
	if fort:
		fort.set_art(art_named("fort", load(Fort.ART_PATH) as Texture2D))
	var minimap := get_tree().get_first_node_in_group(&"minimap") as Minimap
	if minimap:
		minimap.set_season(season)


func _set_ground() -> void:
	RenderingServer.set_default_clear_color(Color("8fa0b4") if season == &"winter" else Color("24402f")) # never grey where the land isn't up yet
	_clock.set(&"dusk_darkness", data.dusk_darkness)
	if _ground == null:
		return
	_ground.set_shader_parameter(&"look_a", load(ART % [_from if _from != &"" else season, GROUND_ART]))
	_ground.set_shader_parameter(&"look_b", load(ART % [season, GROUND_ART]))
	_ground.set_shader_parameter(&"decor_a", DECOR.get(_from, 0))
	_ground.set_shader_parameter(&"decor_b", DECOR.get(season, 0))
	_ground.set_shader_parameter(&"turn", turned)


## How snowy the ground is (0..1): footprints go deep, and nothing is muddy.
func snow() -> float:
	if season == &"winter":
		return turned
	return 1.0 - turned if _from == &"winter" else 0.0


# ---------------------------------------------------------------- ice

func _is_lake(at: Vector2) -> bool:
	if _waters and _waters.is_river(at): # running water doesn't freeze
		return true
	var body := _waters.body_at(at) if _waters else -1
	var marker := _waters.body_marker(body) if body >= 0 else null
	return marker != null and marker.name == &"Lake"


## A frozen pond there?
func frozen_at(at: Vector2) -> bool:
	return ice >= 0.5 and _waters != null and _waters.is_water(at) and not _is_lake(at)


## Is it slippery there (a frozen pond, wherever there are seasons)?
static func slippery(tree: SceneTree, at: Vector2) -> bool:
	var s := of(tree)
	return s != null and s.ice >= 0.5 and s.frozen_at(at)


func _set_ice() -> void:
	if _water == null:
		return
	var mat := _water.material as ShaderMaterial
	mat.set_shader_parameter(&"ice", ice)
	mat.set_shader_parameter(&"snow", snow())
	var solid := ice >= 0.5
	if solid == (_lake_wall != null):
		return
	if solid:
		# the ponds carry him; the lake keeps its banks (the same tiles again, unseen)
		_lake_wall = TileMapLayer.new()
		_lake_wall.name = "LakeWall"
		_lake_wall.tile_set = _water.tile_set
		_lake_wall.visible = false
		_lake_wall.add_to_group(&"water_wall")
		var tile := Vector2(_water.tile_set.tile_size)
		var lake := Rect2()
		var duskmere := get_parent().get_node_or_null(^"Ponds/Lake") as Node2D
		var near := Rect2(duskmere.global_position, Vector2.ZERO).grow(640.0) if duskmere else Rect2()
		for cell in _water.get_used_cells():
			if not near.has_point(Vector2(cell * 16)):
				continue
			var at := _water.to_global(_water.map_to_local(cell))
			var mine := false
			for d: Vector2 in [Vector2.ZERO, Vector2(tile.x, 0), Vector2(-tile.x, 0), Vector2(0, tile.y), Vector2(0, -tile.y), tile, -tile, Vector2(tile.x, -tile.y), Vector2(-tile.x, tile.y)]:
				if _is_lake(at + d):
					mine = true
					break
			if mine:
				_lake_wall.set_cell(cell, _water.get_cell_source_id(cell), _water.get_cell_atlas_coords(cell), _water.get_cell_alternative_tile(cell))
				lake = Rect2(at - tile / 2.0, tile) if not lake.has_area() else lake.merge(Rect2(at - tile / 2.0, tile))
		var rivers := Rivers.of(get_tree())
		for cell: Vector2i in (rivers.tiles if rivers else {}):
			_lake_wall.set_cell(cell, _water.get_cell_source_id(cell), _water.get_cell_atlas_coords(cell), _water.get_cell_alternative_tile(cell))
		get_parent().add_child(_lake_wall)
		mat.set_shader_parameter(&"lake", Vector4(lake.position.x, lake.position.y, lake.end.x, lake.end.y))
		_water.collision_enabled = false
	else:
		_lake_wall.queue_free()
		_lake_wall = null
		_put_ashore()
		_water.collision_enabled = true


## The ice breaks up: whoever stands on it is on the nearest bank.
func _put_ashore() -> void:
	var on_ice: Array[Node2D] = []
	for p in Coop.players(get_tree()):
		if not p.in_boat():
			on_ice.append(p)
	for m in get_tree().get_nodes_in_group(&"monster"):
		on_ice.append(m as Node2D)
	for who in on_ice:
		if not _waters or not _waters.is_water(who.global_position):
			continue
		for r in range(1, 40):
			var found := Vector2.INF
			for a in 24:
				var at := who.global_position + Vector2.RIGHT.rotated(TAU * a / 24.0) * r * 8.0
				if _water.get_cell_source_id(_water.local_to_map(_water.to_local(at))) < 0:
					found = at
					break
			if found != Vector2.INF:
				who.global_position = found
				who.reset_physics_interpolation()
				break
