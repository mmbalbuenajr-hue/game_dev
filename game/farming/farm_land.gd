class_name FarmLand
extends Node2D
## Farm plots, Stardew-style: the hoe turns an empty tile into tilled soil, seeds are planted on
## it, the bucket waters it (dark, wet soil), and a planted crop grows one day for each day it was
## watered (checked when the day rolls over; the soil then dries). A grown crop is harvested by
## using anything on it, or with F (interact). The shovel fills a tilled tile back in (untill).
##
## Withered plots (withered_plots) start tilled with a dead plant on them: the hoe or F clears it,
## then the plot can be planted.
##
## The player asks every node in group "item_use_handler" to handle a seed / bucket use
## (handle_item_use) and F presses (interact). Tilling (hoe) and filling soil back in (shovel) come
## from the player's tool_used signal.

signal plot_changed(cell: Vector2i)

const T := 16
const SOIL_TEXTURE := preload("res://assets/art/farming/soil.png")
## soil.png holds this many looks of each tile, side by side (tools/make_farm_tiles.py).
const SOIL_VARIANTS := 4
const CURSOR_OK := Color(0.92, 0.86, 0.75, 0.75)
const CURSOR_WATER := Color(0.55, 0.72, 0.9, 0.85)
const CURSOR_BAD := Color(0.8, 0.35, 0.3, 0.55)
const SPLASH := Color("7d9bb8")

## Physics layers that make a tile not empty: world (solids) and interactables (collectables).
@export_flags_2d_physics var blocking_mask: int = (1 << 0) | (1 << 6) | (1 << 8)
## Where crop sprites go (y-sorted with the player and props).
@export var entities_path: NodePath = ^"../Entities"
## The ground; tiles outside its used area can't be tilled.
@export var ground_path: NodePath = ^"../Ground"
## Plots that start tilled with a withered plant on them.
@export var withered_plots: Array[Vector2i] = []
## Pictures of withered plants (one is picked per plot).
@export var withered_textures: Array[Texture2D] = []

## Vector2i -> {"watered": bool, "crop": CropData or null, "days": int (watered days grown),
## "withered": bool, "sprite": Sprite2D or null}
var plots: Dictionary = {}

var _soil: TileMapLayer
var _cursor: Node2D
var _cursor_cell := Vector2i.ZERO
var _cursor_color := Color.TRANSPARENT
var _player: Player
var _entities: Node2D
var _ground: TileMapLayer
var _weather: Weather


func _ready() -> void:
	add_to_group(&"item_use_handler")
	add_to_group(&"farm_land")
	_entities = get_node_or_null(entities_path) as Node2D
	_ground = get_node_or_null(ground_path) as TileMapLayer
	_soil = TileMapLayer.new()
	_soil.name = "Soil"
	_soil.tile_set = _make_tileset()
	add_child(_soil)
	_cursor = Node2D.new()
	_cursor.name = "Cursor"
	_cursor.draw.connect(_draw_cursor)
	add_child(_cursor)
	_add_withered_plots.call_deferred()
	var clock := get_node_or_null(^"/root/GameClock")
	if clock:
		clock.day_passed.connect(_on_day_passed)
	_bind_player.call_deferred()


func _bind_player() -> void:
	_player = get_tree().get_first_node_in_group(&"player") as Player
	if _player:
		_player.tool_used.connect(_on_tool_used)
	_weather = get_tree().get_first_node_in_group(&"weather") as Weather
	if _weather:
		_weather.weather_changed.connect(func(_w: WeatherType) -> void: _rain_on_plots())


## Rain waters every plot (and keeps doing so after the daily drying while it lasts).
func _rain_on_plots() -> void:
	if _weather == null or not _weather.is_raining():
		return
	for cell: Vector2i in plots:
		if not plots[cell]["watered"]:
			plots[cell]["watered"] = true
			_refresh_soil(cell)
			plot_changed.emit(cell)


## A tile tilled while it rains is watered right away.
func _rained_on(cell: Vector2i) -> void:
	if _weather and _weather.is_raining() and plots.has(cell):
		plots[cell]["watered"] = true


func _add_withered_plots() -> void:
	for cell in withered_plots:
		plots[cell] = _new_plot()
		plots[cell]["withered"] = not withered_textures.is_empty()
	for cell in withered_plots:
		_refresh_soil(cell)
		_refresh_crop(cell)


func _make_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	var src := TileSetAtlasSource.new()
	src.texture = SOIL_TEXTURE
	src.texture_region_size = Vector2i(T, T)
	for y in 8:
		for x in 4 * SOIL_VARIANTS:
			src.create_tile(Vector2i(x, y))
	ts.add_source(src, 0)
	return ts


# ---------------------------------------------------------------- queries

func cell_at(p: Vector2) -> Vector2i:
	return Vector2i((p / T).floor())


func cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell * T) + Vector2(T, T) / 2.0


func is_tilled(cell: Vector2i) -> bool:
	return plots.has(cell)


func is_watered(cell: Vector2i) -> bool:
	return plots.has(cell) and plots[cell]["watered"]


func crop_at(cell: Vector2i) -> CropData:
	return plots[cell]["crop"] if plots.has(cell) else null


## Growth stage of the crop on a tile (-1: none).
func stage_at(cell: Vector2i) -> int:
	var crop := crop_at(cell)
	return crop.stage_for(plots[cell]["days"]) if crop else -1


func is_withered(cell: Vector2i) -> bool:
	return plots.has(cell) and plots[cell]["withered"]


func is_grown(cell: Vector2i) -> bool:
	var crop := crop_at(cell)
	return crop != null and crop.is_grown(plots[cell]["days"])


## Inside the map, not tilled yet, and nothing standing on it (trees, rocks, collectables, the well).
func can_till(cell: Vector2i) -> bool:
	if plots.has(cell):
		return is_withered(cell) # the hoe clears a withered plant
	if _ground and not Wilds.land(get_tree()).grow(-1).has_point(cell):
		return false
	return _tile_is_free(cell)


func can_plant(cell: Vector2i) -> bool:
	return plots.has(cell) and plots[cell]["crop"] == null and not plots[cell]["withered"]


## Plots that lie under a wall or a house now are gone (a save from before the town was laid out anew).
func settle_town() -> void:
	for cell: Vector2i in plots.keys():
		if _built_on(cell):
			untill(cell)


func _built_on(cell: Vector2i) -> bool:
	if TownField.now and TownField.covers(cell):
		return true # the farmer's own
	for g: StringName in [&"fort", &"home"]:
		var builder := get_tree().get_first_node_in_group(g)
		if builder and bool(builder.call(&"is_taken", cell)):
			return true
	return false


func _tile_is_free(cell: Vector2i) -> bool:
	if _built_on(cell):
		return false
	var shape := RectangleShape2D.new()
	shape.size = Vector2(T - 4, T - 4)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, cell_center(cell))
	query.collision_mask = blocking_mask
	query.collide_with_areas = true
	query.collide_with_bodies = true
	return get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


# ---------------------------------------------------------------- actions

## Hoe: empty tile -> tilled soil (clears ground-cover grass on it). False if it can't be tilled.
func till(cell: Vector2i) -> bool:
	if is_withered(cell):
		return clear_withered(cell)
	if not can_till(cell):
		return false
	plots[cell] = _new_plot()
	for grass: Node in get_tree().get_nodes_in_group(&"ground_cover"):
		if grass is Node2D and cell_at((grass as Node2D).global_position) == cell:
			grass.queue_free()
	_rained_on(cell)
	_refresh_soil(cell)
	_puff(cell, Color("614030"))
	plot_changed.emit(cell)
	return true


## Takes every dead plot off a piece of ground: plain ground again.
func drop_withered(ground: Rect2i) -> void:
	for cell: Vector2i in plots.keys():
		if ground.has_point(cell) and is_withered(cell):
			untill(cell)


## Pulls the withered plant off a plot (it stays tilled, ready to plant).
func clear_withered(cell: Vector2i) -> bool:
	if not is_withered(cell):
		return false
	plots[cell]["withered"] = false
	_refresh_crop(cell)
	_puff(cell, Color("6c5f42"))
	plot_changed.emit(cell)
	return true


## Shovel: fills a tilled tile back in, so it is plain ground again. Whatever grew on it (a crop
## or a withered plant) is dug up with it. False if the tile isn't tilled.
func untill(cell: Vector2i) -> bool:
	if not plots.has(cell):
		return false
	var sprite: Sprite2D = plots[cell]["sprite"]
	if sprite:
		sprite.queue_free()
	plots.erase(cell)
	_refresh_soil(cell) # also re-joins the neighbouring beds
	_puff(cell, Color("4d311f"))
	plot_changed.emit(cell)
	return true


func _new_plot() -> Dictionary:
	return {"watered": false, "crop": null, "days": 0, "lead": 0.0, "withered": false, "sprite": null}


func plant(cell: Vector2i, crop: CropData) -> bool:
	if crop == null or not can_plant(cell):
		return false
	var now := Seasons.of(get_tree())
	if now and not crop.grows_in(now.season):
		if _player:
			SpeechBubble.say(_player, "NOT IN " + now.data.display_name.to_upper(), 36.0, 1.6)
		return false
	plots[cell]["crop"] = crop
	plots[cell]["days"] = 0
	_refresh_crop(cell)
	plot_changed.emit(cell)
	return true


## Waters a tilled tile for today (any tile gets the splash). False if there is no plot there.
func water(cell: Vector2i) -> bool:
	_splash(cell)
	if not plots.has(cell):
		return false
	plots[cell]["watered"] = true
	_refresh_soil(cell)
	plot_changed.emit(cell)
	return true


## Picks a grown crop: its harvest goes into the player's inventory, the soil stays tilled.
func harvest(cell: Vector2i) -> ItemData:
	if not is_grown(cell):
		return null
	var crop := crop_at(cell)
	if _player and crop.harvest_item:
		_player.inventory.add(crop.harvest_item, crop.harvest_count)
	plots[cell]["crop"] = null
	plots[cell]["days"] = 0
	if _player and crop.seed_item:
		_player.inventory.add(crop.seed_item, 2 if randf() < crop.seed_chance else 1)
	_refresh_crop(cell)
	_puff(cell, Color("7f6e48"))
	plot_changed.emit(cell)
	return crop.harvest_item


## A new day: crops that were watered grow a day, then all soil dries.
func _on_day_passed(_day: int) -> void:
	if Coop.guest():
		return # the host's crops grow; each plot is told
	var now := Seasons.of(get_tree())
	for cell: Vector2i in plots:
		var plot: Dictionary = plots[cell]
		var crop := plot["crop"] as CropData
		if crop and now and now.data.kills_crops and not crop.hardy: # the frost takes it
			plot["crop"] = null
			plot["withered"] = true
			_refresh_crop(cell)
		elif crop and plot["watered"] and (now == null or crop.grows_in(now.season)):
			plot["lead"] = float(plot.get("lead", 0.0)) + (now.data.growth if now else 1.0)
			plot["days"] += int(plot["lead"])
			plot["lead"] = fmod(plot["lead"], 1.0)
			_refresh_crop(cell)
		plot["watered"] = false
		_refresh_soil(cell)
		plot_changed.emit(cell)
	_rain_on_plots()


# ---------------------------------------------------------------- player hooks

func _on_tool_used(item: ItemData, at: Vector2) -> void:
	if item.tool == &"hoe":
		till(cell_at(at))
	elif item.tool == &"shovel":
		untill(cell_at(at))


## Seeds / bucket used on the tile at `at` (slot = the inventory slot used). Returns what
## happened: &"harvested", &"planted", &"filled", &"watered", &"poured", &"empty", or &"" (nothing).
func handle_item_use(slot: int, at: Vector2) -> StringName:
	if _player == null:
		return &""
	var inv := _player.inventory
	var stack := inv.get_stack(slot)
	if stack.is_empty():
		return &""
	var item := stack.item
	var cell := cell_at(at)
	if is_grown(cell):
		harvest(cell)
		return &"harvested"
	if item.crop != &"":
		if plant(cell, CropData.load_crop(item.crop)):
			inv.remove(slot, 1)
			return &"planted"
		return &""
	if item.water_capacity > 0:
		if not plots.has(cell) and _water_source_at(at):
			inv.set_water(slot, item.water_capacity)
			_splash(cell)
			return &"filled"
		if stack.water <= 0:
			return &"empty"
		inv.set_water(slot, stack.water - 1)
		return &"watered" if water(cell) else &"poured"
	return &""


## F / using an item with no use of its own: harvest a grown crop there, or pull a withered plant.
func interact(at: Vector2) -> bool:
	var cell := cell_at(at)
	return harvest(cell) != null or clear_withered(cell)


func _water_source_at(at: Vector2) -> bool:
	for source: Node in get_tree().get_nodes_in_group(&"water_source"):
		if source.has_method(&"reaches") and source.reaches(at):
			return true
	return false


# ---------------------------------------------------------------- visuals

func _process(_delta: float) -> void:
	var color := Color.TRANSPARENT
	var cell := _cursor_cell
	if _player and not _player.is_using():
		var item := _player.inventory.selected_item()
		cell = _player.aim_cell()
		if item:
			if item.tool == &"hoe":
				color = CURSOR_OK if can_till(cell) else CURSOR_BAD
			elif item.tool == &"shovel" and plots.has(cell):
				color = CURSOR_OK # the shovel fills tilled soil back in
			elif item.crop != &"":
				color = CURSOR_OK if (can_plant(cell) or is_grown(cell)) else CURSOR_BAD
			elif item.water_capacity > 0:
				if not plots.has(cell) and _water_source_at(cell_center(cell)):
					color = CURSOR_WATER
				else:
					var stack := _player.inventory.get_stack(_player.inventory.selected)
					color = CURSOR_WATER if stack.water > 0 and plots.has(cell) else CURSOR_BAD
		if color == Color.TRANSPARENT and (is_grown(cell) or is_withered(cell)):
			color = CURSOR_OK
	if cell != _cursor_cell or color != _cursor_color:
		_cursor_cell = cell
		_cursor_color = color
		_cursor.queue_redraw()


func _draw_cursor() -> void:
	if _cursor_color.a <= 0.0:
		return
	var r := Rect2(Vector2(_cursor_cell * T), Vector2(T, T))
	_cursor.draw_rect(r.grow(-0.5), _cursor_color, false, 1.0)


## Soil tile for a cell and its four neighbours (tilled neighbours join into one bed).
func _refresh_soil(cell: Vector2i) -> void:
	for c: Vector2i in [cell, cell + Vector2i.UP, cell + Vector2i.RIGHT, cell + Vector2i.DOWN, cell + Vector2i.LEFT]:
		if not plots.has(c):
			_soil.erase_cell(c)
			continue
		var mask := (1 if plots.has(c + Vector2i.UP) else 0) | (2 if plots.has(c + Vector2i.RIGHT) else 0) \
			| (4 if plots.has(c + Vector2i.DOWN) else 0) | (8 if plots.has(c + Vector2i.LEFT) else 0)
		var wet := 4 if plots[c]["watered"] else 0
		var variant := absi(c.x * 7 + c.y * 13) % SOIL_VARIANTS # so big beds don't repeat one tile
		_soil.set_cell(c, 0, Vector2i(variant * 4 + mask % 4, mask / 4 + wet))


func _refresh_crop(cell: Vector2i) -> void:
	var plot: Dictionary = plots[cell]
	var crop: CropData = plot["crop"]
	var sprite: Sprite2D = plot["sprite"]
	var texture: Texture2D = null
	if plot["withered"] and not withered_textures.is_empty():
		texture = withered_textures[absi(cell.x * 7 + cell.y * 13) % withered_textures.size()]
	elif crop and not crop.stages.is_empty():
		texture = crop.stages[crop.stage_for(plot["days"])]
	if texture == null:
		if sprite:
			sprite.queue_free()
			plot["sprite"] = null
		return
	if sprite == null:
		sprite = Sprite2D.new()
		sprite.name = "Crop_%d_%d" % [cell.x, cell.y]
		sprite.centered = false
		sprite.offset = Vector2(-T / 2.0, -(T - 2))
		sprite.position = Vector2(cell.x * T + T / 2.0, cell.y * T + T - 2)
		(_entities if _entities else self).add_child(sprite)
		plot["sprite"] = sprite
	sprite.texture = texture
	sprite.offset = Vector2(-texture.get_width() / 2.0, -(texture.get_height() - 2)) # (tall crops reach over the tile behind)


func _splash(cell: Vector2i) -> void:
	_burst(cell, SPLASH, 10, Vector2(0, 160), 0.45)


func _puff(cell: Vector2i, color: Color) -> void:
	_burst(cell, color, 8, Vector2(0, 60), 0.35)


func _burst(cell: Vector2i, color: Color, amount: int, gravity: Vector2, life: float) -> void:
	var p := CPUParticles2D.new()
	p.position = cell_center(cell) + Vector2(0, 2)
	p.one_shot = true
	p.emitting = false
	p.amount = amount
	p.lifetime = life
	p.explosiveness = 0.9
	p.direction = Vector2.UP
	p.spread = 70.0
	p.initial_velocity_min = 20.0
	p.initial_velocity_max = 45.0
	p.gravity = gravity
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.color = color
	p.z_index = 1
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


# ---------------------------------------------------------------- saving (SaveGame)


func save_state() -> Dictionary:
	var out := {}
	for cell: Vector2i in plots:
		out[cell] = plot_state(cell)
	return out


## One plot, for saving and co-op ({}: untilled).
func plot_state(cell: Vector2i) -> Dictionary:
	if not plots.has(cell):
		return {}
	var p: Dictionary = plots[cell]
	var crop := p["crop"] as CropData
	return {"watered": p["watered"], "crop": crop.resource_path if crop else "", "days": p["days"], "lead": p.get("lead", 0.0), "withered": p["withered"]}


## Makes a plot as another player left it (co-op).
func set_plot(cell: Vector2i, saved: Dictionary) -> void:
	if saved.is_empty():
		if plots.has(cell):
			untill(cell)
		return
	if not plots.has(cell):
		plots[cell] = _new_plot()
		for grass: Node in get_tree().get_nodes_in_group(&"ground_cover"):
			if grass is Node2D and cell_at((grass as Node2D).global_position) == cell:
				grass.queue_free()
	if saved["watered"] and not plots[cell]["watered"]:
		_splash(cell)
	plots[cell]["watered"] = bool(saved["watered"])
	plots[cell]["crop"] = SaveGame.resource(String(saved["crop"])) as CropData
	plots[cell]["days"] = int(saved["days"])
	plots[cell]["lead"] = float(saved.get("lead", 0.0))
	plots[cell]["withered"] = bool(saved["withered"])
	_refresh_soil(cell)
	_refresh_crop(cell)


func load_state(state: Dictionary) -> void:
	var old := plots.keys()
	for cell: Vector2i in old:
		var sprite := plots[cell]["sprite"] as Sprite2D
		if sprite:
			sprite.queue_free()
	plots.clear()
	for cell: Vector2i in old:
		_refresh_soil(cell)
	for cell: Vector2i in state:
		var saved: Dictionary = state[cell]
		plots[cell] = _new_plot()
		plots[cell]["watered"] = bool(saved["watered"])
		plots[cell]["crop"] = SaveGame.resource(String(saved["crop"])) as CropData
		plots[cell]["days"] = int(saved["days"])
		plots[cell]["lead"] = float(saved.get("lead", 0.0))
		plots[cell]["withered"] = bool(saved["withered"])
	for grass: Node in get_tree().get_nodes_in_group(&"ground_cover"):
		if grass is Node2D and plots.has(cell_at((grass as Node2D).global_position)):
			grass.queue_free()
	for cell: Vector2i in plots:
		_refresh_soil(cell)
		_refresh_crop(cell)
