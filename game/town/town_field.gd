class_name TownField
extends Node2D
## The farmer's fields (docs/farm.md): earth, crops, stooks, the flowers along the walls, and what lives there. What grows when is
## data/town/fields.json, where it grows TownPlan.PLOTS. It grows by the calendar alone; how far a row is reaped, ploughed and sown is what
## the farmer and his helpers have really done (`done`, FieldWork), or, when nobody looks, what they would have by now (`_due`).
##
## A row of plants is one picture, baked from assets/art/farming/plants.png and standing among `Entities`, so whoever walks between the
## rows is hidden to the knees; crops.gdshader lets the wind go over them. Made by Main; itself flat on the ground (soil.gdshader).

const DATA := "res://data/town/fields.json"
const PLANTS := preload("res://assets/art/farming/plants.png")
const MAP := "res://data/town/farm_plants.json"
const CROPS := preload("res://game/town/crops.gdshader")
const SOIL := preload("res://game/town/soil.gdshader")
const HIGH := 40 ## px of a row's picture, its foot 2 px over the lower edge
const GRAIN: Array[String] = ["wheat", "barley"]
const FLOWERS: Array[String] = ["poppy", "cornflower", "daisy", "meadow"]
const HOURS := Vector2(0.06, 0.58) ## the part of a day in which he reaps
const WADE := 0.72 ## how fast one gets through standing grain
const NEAR := 420.0

static var now: TownField ## the one of this world (Routine asks it for work)

var life: FarmLife
var theft: CropTheft ## a hunter helps himself
var work: FieldWork ## who does what there, what lies about, the ox and the cart
var beds: Array[Dictionary] = [] ## {plot, rows: Rect in px, tiles, data, crop, stage, cut, strips: [{node, key, y}], done: how far each row is (0-1 reaped, -2 ploughed, -3 sown, -4 harrowed)}
var _clock: Node
var _home: Home
var _entities: Node2D
var _data: Dictionary
var _where: Dictionary
var _sheet: Image
var _spilled: Node2D ## grain lying about
var _pictures: Dictionary = {} ## flower -> texture
var _grain := ShaderMaterial.new()
var _leaves := ShaderMaterial.new()
var _soils: Dictionary = {} ## plot -> {material, tiles, masks}
var _flowers: Array[Sprite2D] = []
var _season: StringName = &""
var _look: float = 0.0
var _life: float = 6.0
var _rustle: AudioStreamPlayer2D
var _rustle_left: float = 0.0
var _chaff: CPUParticles2D
var _weather: Weather
var _puddles: Node


func _ready() -> void:
	name = "TownField"
	now = self
	_clock = get_node(^"/root/GameClock")
	_home = get_tree().get_first_node_in_group(&"home") as Home
	_entities = get_tree().get_first_node_in_group(&"player").get_parent() as Node2D
	_weather = get_tree().get_first_node_in_group(&"weather") as Weather
	_puddles = get_tree().get_first_node_in_group(&"puddles")
	_data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	_where = JSON.parse_string(FileAccess.get_file_as_string(MAP))
	_sheet = PLANTS.get_image()
	if _sheet.is_compressed():
		_sheet.decompress()
	_sheet.convert(Image.FORMAT_RGBA8)
	for m: ShaderMaterial in [_grain, _leaves]:
		m.shader = CROPS
	_grain.set_shader_parameter(&"shine", 1.0)
	for id: StringName in TownPlan.PLOTS:
		_lay_soil(id)
	for row: Dictionary in _data["beds"]:
		_make_bed(row)
	_sow_flowers()
	_rustle = AudioStreamPlayer2D.new()
	_rustle.stream = load("res://assets/audio/sfx/grass_rustle.tres")
	_rustle.bus = &"SFX"
	_rustle.max_distance = 260.0
	add_child(_rustle)
	_chaff = CPUParticles2D.new()
	_chaff.amount = 16
	_chaff.lifetime = 5.0
	_chaff.preprocess = 4.0
	_chaff.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_chaff.direction = Vector2(1, -0.12)
	_chaff.spread = 14.0
	_chaff.gravity = Vector2(0, 1.5)
	_chaff.color = Color(0.93, 0.80, 0.48, 0.75)
	_chaff.z_index = 3
	_chaff.emitting = false
	_chaff.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_entities.get_parent().add_child.call_deferred(_chaff)
	if _home:
		_home.connect(&"changed", func() -> void: _look = minf(_look, 0.3); _mark())
	_mark()
	work = FieldWork.new()
	work.name = "FieldWork"
	add_child(work)
	refresh(true)
	theft = CropTheft.new()
	add_child(theft)
	life = FarmLife.new()
	life.name = "FarmLife"
	add_child(life)


func _exit_tree() -> void:
	if now == self:
		now = null


# ---------------------------------------------------------------- where

## The tiles of a plot inside its walls.
static func ground_of(plot: StringName) -> Dictionary:
	var edge := TownPlan.border(plot)
	var r: Rect2i = TownPlan.PLOTS[plot]["rect"]
	var out := {}
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var t := Vector2i(x, y)
			if TownPlan.in_plot(plot, t) and not edge.has(t):
				out[t] = true
	return out


## Is the tile the farmer's own ground?
static func covers(tile: Vector2i) -> bool:
	return TownPlan.PLOTS.keys().any(func(id: StringName) -> bool: return TownPlan.in_plot(id, tile))


func _lay_soil(id: StringName) -> void:
	var r := (TownPlan.PLOTS[id]["rect"] as Rect2i).grow(1) # (room for its edge to fray)
	var tiles := ground_of(id)
	var mask := Image.create(r.size.x, r.size.y, false, Image.FORMAT_L8)
	for t: Vector2i in tiles:
		mask.set_pixelv(t - r.position, Color.WHITE)
	# (the walls stand on it, and openings are trodden)
	var edge := TownPlan.border(id)
	for t: Vector2i in edge:
		mask.set_pixelv(t - r.position, Color(0.72, 0.72, 0.72) if edge[t] == "" else Color(0.40, 0.40, 0.40))
	var m := ShaderMaterial.new()
	m.shader = SOIL
	m.set_shader_parameter(&"inside", ImageTexture.create_from_image(mask))
	var patch := ColorRect.new()
	patch.position = Vector2(r.position * 16)
	patch.size = Vector2(r.size * 16)
	patch.material = m
	patch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(patch)
	_soils[id] = {"material": m, "tiles": tiles, "beds": Image.create(r.size.x, r.size.y, false, Image.FORMAT_RGB8)}


func _make_bed(row: Dictionary) -> void:
	var id := StringName(row["plot"])
	var tiles: Dictionary = _soils[id]["tiles"]
	var top := 9999
	for t: Vector2i in tiles:
		top = mini(top, t.y)
	var from := top + int(row["rows"][0])
	var to := top + int(row["rows"][1])
	var mine := {}
	var left := 9999
	var right := -9999
	for t: Vector2i in tiles:
		if t.y >= from and t.y <= to:
			mine[t] = true
			left = mini(left, t.x)
			right = maxi(right, t.x)
	beds.append({"plot": id, "tiles": mine, "ground": Rect2(left * 16 - 3, from * 16, (right - left + 1) * 16 + 6, (to - from + 1) * 16), "data": row["seasons"],
		"crop": "-", "stage": 0.0, "cut": 0.0, "strips": [], "taken": 0, "done": PackedFloat32Array(), "holes": {}, "at": -1.0, "nr": beds.size()})


# ---------------------------------------------------------------- when

## The day of the season with its hours: 3.5 is noon of the third day.
func date() -> float:
	return float(_clock.get(&"day_in_season")) + clampf(float(_clock.get(&"elapsed")) / float(_clock.get(&"DAY_SECONDS")), 0.0, 0.999)


## What a bed holds at a date: [crop, stage, part harvested].
static func state_of(keys: Array, day: float) -> Array:
	var at: Array = keys[0]
	for i in keys.size():
		if float(keys[i][0]) <= day:
			at = keys[i]
			if i + 1 < keys.size() and keys[i + 1][1] == at[1] and float(keys[i + 1][0]) > day:
				var next: Array = keys[i + 1]
				var k := (day - float(at[0])) / (float(next[0]) - float(at[0]))
				var cut := lerpf(float(at[3]), float(next[3]), k)
				if float(at[3]) != float(next[3]): # by his working hours, not at night
					var whole := floorf(day)
					var worked := whole + clampf((day - whole - HOURS.x) / (HOURS.y - HOURS.x), 0.0, 1.0)
					cut = clampf(lerpf(float(at[3]), float(next[3]), (worked - float(at[0])) / (float(next[0]) - float(at[0]))), 0.0, 1.0)
				return [at[1], lerpf(float(at[2]), float(next[2]), k), cut]
	return [at[1], float(at[2]), float(at[3])]


func _mark() -> void:
	for bed in beds:
		var n := 0
		for t: Vector2i in bed["tiles"]:
			if _home and not _home.piece_at(t, Furnishing.Layer.THING).is_empty() or _home and not _home.piece_at(t, Furnishing.Layer.FLOOR).is_empty() or _home and _home.wall_at(t) != &"":
				n = hash([n, t])
		bed["taken"] = n


## Brings every row up to date. `all`: at once; else a few a frame.
func refresh(all: bool = false) -> void:
	var season: StringName = _clock.get(&"season")
	var day := date()
	if season != _season:
		_season = season
		_dress_flowers()
	var left := 100000 if all else 3
	for bed in beds:
		var keys: Array = (bed["data"] as Dictionary).get(String(season), [[1, "", 0, 0]])
		var s := state_of(keys, day)
		var stamp := "%s %s" % [season, s[0]]
		var fresh: bool = stamp != bed.get("stamp", "") or day < float(bed["at"]) - 0.01
		var skipped := not fresh and day - float(bed["at"]) > 0.9 # (slept through, or a test turned the calendar)
		if fresh:
			work.leaves(bed, day)
		if s[0] != bed["crop"]:
			_new_rows(bed, s[0])
		bed["stamp"] = stamp
		bed["at"] = day
		bed["stage"] = s[1]
		var rows: Array = bed["strips"]
		if fresh:
			bed["done"] = PackedFloat32Array()
			bed["done"].resize(rows.size())
			bed["holes"] = {}
		work.keep_up(bed, _due(bed, keys, day, float(s[2])), fresh, skipped)
		_heal(bed)
		bed["cut"] = 0.0
		for i in rows.size():
			var done := float(bed["done"][i])
			bed["cut"] += clampf(done, 0.0, 1.0) / rows.size()
			var key := "%s %.1f %d %d %d" % [s[0], s[1], int(done * 32.0), bed["taken"], _gaps_in(bed, i)]
			if rows[i]["key"] != key:
				if left <= 0:
					_look = 0.0
					break
				left -= 1
				_bake(bed, i, done)
				rows[i]["key"] = key
		_plough(bed)


## How far the whole bed must be by now if nobody was seen at it: reaped (0-1), then ploughed, sown and harrowed (-4) before the next crop.
func _due(_bed: Dictionary, keys: Array, day: float, cut: float) -> float:
	if cut < 1.0:
		return cut
	for i in keys.size():
		if float(keys[i][3]) >= 1.0 and float(keys[i][0]) <= day:
			var end := float(keys[i + 1][0]) if i + 1 < keys.size() else 15.0
			return 1.0 + 3.0 * clampf((day - float(keys[i][0])) / maxf(end - 0.6 - float(keys[i][0]), 0.1), 0.0, 1.0)
	return cut


## May it be harvested today? (Ripe, and its first day has come.)
func is_open(bed: Dictionary) -> bool:
	var keys: Array = (bed["data"] as Dictionary).get(String(_season), [])
	for i in keys.size() - 1:
		if float(keys[i + 1][3]) >= 1.0 and keys[i][1] == bed["crop"] and date() >= float(keys[i][0]):
			return true
	return false


## The width of a bed in px, and where a row lies.
func row_at(bed: Dictionary, row: int) -> float:
	return float(bed["strips"][row]["y"])


## From plant to plant, and where a row's first one stands (px from the bed's west end).
func gap_of(bed: Dictionary) -> float:
	return float(_data["spacing"][bed["crop"]][0])


func first_of(bed: Dictionary, row: int) -> float:
	return gap_of(bed) * (0.5 if row % 2 == 0 else 0.95)


## A plant somebody pulled out: `value` -1 the bare gap, else the day a new one was set in it (`today`). Key: Vector2i(row, which in the row).
func set_hole(bed: Dictionary, key: Vector2i, value: float) -> void:
	bed["holes"][key] = value
	_look = 0.0


## The day since the game began, with its hours.
func today() -> float:
	return float(_clock.get(&"day")) + clampf(float(_clock.get(&"elapsed")) / float(_clock.get(&"DAY_SECONDS")), 0.0, 0.999)


## How far a new plant has come.
func _regrown(value: float) -> float:
	return (today() - value) * 1.6


func _heal(bed: Dictionary) -> void:
	for key: Vector2i in (bed["holes"] as Dictionary).keys():
		var since := float(bed["holes"][key])
		if since >= 0.0 and _regrown(since) >= float(bed["stage"]):
			(bed["holes"] as Dictionary).erase(key)


func _gaps_in(bed: Dictionary, row: int) -> int:
	var out := 0
	for key: Vector2i in bed["holes"]:
		if key.x == row:
			var since := float(bed["holes"][key])
			out = hash([out, key.y, -1 if since < 0.0 else int(_regrown(since) * 2.0)])
	return out


func set_done(bed: Dictionary, row: int, value: float) -> void:
	if value <= float(bed["done"][row]):
		return
	bed["done"][row] = value
	_look = minf(_look, 0.08)


func _new_rows(bed: Dictionary, crop: String) -> void:
	bed["crop"] = crop
	for row: Dictionary in bed["strips"]:
		(row["node"] as Node).queue_free()
	bed["strips"] = []
	if crop == "":
		return
	var ground: Rect2 = bed["ground"]
	var gap := float(_data["spacing"][crop][1])
	var many := maxi(int(round(ground.size.y / gap)), 1)
	for i in many:
		var y := ground.position.y + (i + 0.72) * ground.size.y / many + (7.0 if crop in _data["tall"] else 2.0) # (clear of the wall north of it)
		var node := Sprite2D.new()
		node.centered = false
		node.offset = Vector2(0, 2 - HIGH)
		node.position = Vector2(ground.position.x, roundf(y) + 0.25)
		node.material = _grain if crop in GRAIN else _leaves
		node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_entities.add_child(node)
		(bed["strips"] as Array).append({"node": node, "key": "", "y": roundf(y)})


static func _bend(x: float) -> float:
	return 2.5 * sin(x * 0.021 + 0.7)


## Paints a row: each plant a little earlier or later than its neighbour, wildflowers among the grain, stubble and stooks where he has been.
func _bake(bed: Dictionary, row: int, done: float) -> void:
	var strip: Dictionary = bed["strips"][row]
	var ground: Rect2 = bed["ground"]
	var crop: String = bed["crop"]
	var gap := float(_data["spacing"][crop][0])
	var im := Image.create(int(ground.size.x), HIGH, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([bed["plot"], crop, row])
	var x := ground.position.x + gap * (0.5 if row % 2 == 0 else 0.95)
	var nth := -1
	while x < ground.end.x - gap * 0.35:
		var at := Vector2(x + rng.randf_range(-0.2, 0.2) * gap, float(strip["y"]) + _bend(x) + rng.randf_range(-1.2, 1.2))
		var roll := rng.randf()
		var other := rng.randf()
		var turned := rng.randf() < 0.5
		var kind := rng.randi_range(0, 2)
		x += gap
		nth += 1
		var gone: float = (bed["holes"] as Dictionary).get(Vector2i(row, nth), INF)
		var t := Vector2i((at / 16.0).floor())
		if not _open_at(bed, at):
			continue
		var stage := clampi(floori(float(bed["stage"]) + 0.5 + (roll - 0.5) * 0.9), 0, 5)
		var along := (at.x - ground.position.x) / ground.size.x
		if gone < 0.0:
			continue
		if gone != INF:
			stage = mini(stage, floori(_regrown(gone) + 0.5))
		if along < done:
			stage = 5
		if done > 1.0 and (along if FieldWork.runs_east(bed, row) else 1.0 - along) < done - 1.0:
			continue
		var pic := "%s_%d" % [crop, stage]
		if crop in GRAIN and stage in [3, 4] and other < 0.045:
			pic = "%s_%d" % [FLOWERS[kind], 1 + (t.x + t.y) % 2]
		_stamp(im, pic, Vector2(at.x - ground.position.x, HIGH - 2 + at.y - float(strip["y"])), turned)
	if done > 2.0: # seed on the open earth, till the harrow has covered it
		for i in int(ground.size.x / 3.0):
			var along := rng.randf()
			var way := along if FieldWork.runs_east(bed, row) else 1.0 - along
			var spot := Vector2i(int(along * (ground.size.x - 2.0)), HIGH - 5 + rng.randi_range(-4, 3))
			if way < done - 2.0 and way > done - 3.0 and _open_at(bed, Vector2(ground.position.x + spot.x, float(strip["y"]))):
				im.set_pixelv(spot, Color("d8bd84") if rng.randf() < 0.6 else Color("a98850"))
	var node: Sprite2D = strip["node"]
	node.texture = ImageTexture.create_from_image(im)


func _open_at(bed: Dictionary, at: Vector2) -> bool:
	var t := Vector2i(((at - Vector2(0, 8)) / 16.0).floor())
	var inside: Dictionary = bed["tiles"]
	if not inside.has(t): # a leaf's breadth into the wall's own tile
		var towards := Vector2i(((at - Vector2(0, 8) + Vector2(5 if inside.has(t + Vector2i.RIGHT) else -5, 0)) / 16.0).floor())
		if not inside.has(towards):
			return false
		t = towards
	return _home == null or (_home.piece_at(t, Furnishing.Layer.THING).is_empty() and _home.piece_at(t, Furnishing.Layer.FLOOR).is_empty() and _home.wall_at(t) == &"")


func _stamp(im: Image, pic: String, foot: Vector2, turned: bool) -> void:
	var r: Array = _where[pic]
	var part := Rect2i(r[0], r[1], r[2], r[3])
	var from := _sheet
	if turned:
		from = _sheet.get_region(part)
		from.flip_x()
		part.position = Vector2i.ZERO
	im.blend_rect(from, part, Vector2i(roundi(foot.x - part.size.x / 2.0), roundi(foot.y) - part.size.y))


## Tells the soil how the rows lie and where straw is left.
func _plough(bed: Dictionary) -> void:
	var soil: Dictionary = _soils[bed["plot"]]
	var straw := 0.0
	var crop: String = bed["crop"]
	var done: PackedFloat32Array = bed["done"]
	var key := hash([crop, Array(done).map(func(d: float) -> int: return roundi(d * 8.0)), roundi(float(bed["stage"]) * 2.0)])
	if bed.get("soil", 0) == key:
		return
	bed["soil"] = key
	var ground: Rect2 = bed["ground"]
	var many := maxi((bed["strips"] as Array).size(), 1)
	var gap := ground.size.y / many if crop != "" else 8.0
	var first := fposmod(ground.position.y + (0.72 if crop != "" else 0.5) * gap + (7.0 if crop in _data["tall"] else 2.0), gap)
	var im: Image = soil["beds"]
	var r := (TownPlan.PLOTS[bed["plot"]]["rect"] as Rect2i).grow(1)
	for t: Vector2i in bed["tiles"]:
		straw = 0.0
		if crop in GRAIN:
			var here := row_of(bed, t.y * 16.0 + 8.0)
			var far := done[here]
			var along := (t.x * 16.0 + 8.0 - ground.position.x) / ground.size.x
			straw = 0.8 if along < far or float(bed["stage"]) >= 4.6 else 0.12
			if far > 1.0 and (along if FieldWork.runs_east(bed, here) else 1.0 - along) < far - 1.0:
				straw = 0.0
		for d: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT * 2, Vector2i.RIGHT * 2]:
			var q := t + d
			if r.has_point(q) and (d == Vector2i.ZERO or not (soil["tiles"] as Dictionary).has(q)):
				im.set_pixelv(q - r.position, Color(gap / 32.0, first / 32.0, straw))
	(soil["material"] as ShaderMaterial).set_shader_parameter(&"beds", ImageTexture.create_from_image(im))


# ---------------------------------------------------------------- the flowers by the walls

func _sow_flowers() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1309
	for id: StringName in TownPlan.PLOTS:
		var r := (TownPlan.PLOTS[id]["rect"] as Rect2i).grow(2)
		var edge := TownPlan.border(id)
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var t := Vector2i(x, y)
				var at := Vector2(t * 16) + Vector2(rng.randf_range(2, 14), rng.randf_range(4, 15))
				var kind := FLOWERS[rng.randi_range(0, 3)] if rng.randf() < 0.7 else "meadow"
				var which := rng.randi_range(0, 5)
				var roll := rng.randf()
				if covers(t):
					continue
				var by_wall := [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT].any(func(d: Vector2i) -> bool: return edge.get(t + d, "") != "")
				if roll > (0.62 if by_wall else 0.26) or not [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)].all(func(c: Vector2) -> bool: return TownPlan.ground(Vector2(t) + c) == 1):
					continue
				if TownPlan.building_at(t) != &"" or _home and _home.is_taken(t):
					continue
				var s := Sprite2D.new()
				s.centered = false
				s.position = at.round()
				s.material = _leaves
				s.set_meta(&"kind", kind)
				s.set_meta(&"which", which)
				s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
				_entities.add_child(s)
				_flowers.append(s)


## Daisies first, poppies and cornflowers in summer, seed heads in autumn, and nearly nothing under the snow.
func _dress_flowers() -> void:
	for s in _flowers:
		var kind := String(s.get_meta(&"kind"))
		var which := int(s.get_meta(&"which"))
		var pic := which
		s.visible = true
		s.modulate = Color.WHITE
		match _season:
			&"spring":
				pic = which % 5 if kind == "daisy" else which % 3 if kind == "meadow" else which % 2
			&"summer":
				pic = which % 5
			&"autumn":
				pic = 5 if which < 4 else which % 2
			_:
				s.visible = which < 2
				pic = 5
				s.modulate = Color(0.86, 0.80, 0.72)
		s.texture = _picture("%s_%d" % [kind, pic])
		s.offset = Vector2(-s.texture.get_width() / 2, 2 - s.texture.get_height())


## One plant on its own, with room at the sides to sway in.
func _picture(pic: String) -> Texture2D:
	if not _pictures.has(pic):
		var r: Array = _where[pic]
		var im := Image.create(int(r[2]) + 12, int(r[3]) + 2, false, Image.FORMAT_RGBA8)
		im.blit_rect(_sheet, Rect2i(r[0], r[1], r[2], r[3]), Vector2i(6, 0))
		_pictures[pic] = ImageTexture.create_from_image(im)
	return _pictures[pic]


# ---------------------------------------------------------------- what goes on there

func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 1.0
		refresh()
		var seasons := Seasons.of(get_tree())
		for id: StringName in _soils:
			var m: ShaderMaterial = _soils[id]["material"]
			m.set_shader_parameter(&"wet", maxf(float(_puddles.get(&"dampness")), float(_puddles.get(&"wetness"))) if _puddles else 0.0)
			m.set_shader_parameter(&"snow", seasons.snow() if seasons else 0.0)
		for m: ShaderMaterial in [_grain, _leaves]:
			m.set_shader_parameter(&"snow", seasons.snow() if seasons else 0.0)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var near := _distance(player.global_position)
	if near > NEAR * CameraZoom.wide():
		_chaff.emitting = false
		return
	var blows := 0.12 + (maxf(_weather.wind, _weather.rain * 0.5) * 0.88 if _weather else 0.0)
	var who := PackedVector4Array()
	for n: Node in [player] + get_tree().get_nodes_in_group(&"player") + get_tree().get_nodes_in_group(&"townsfolk"):
		var body := n as CharacterBody2D
		if body and who.size() < 8 and covers(Vector2i((body.global_position / 16.0).floor())) and not (n is Player and (n as Player).is_flying()):
			who.append(Vector4(body.global_position.x, body.global_position.y, clampf(body.velocity.length() / 80.0, 0.0, 1.0), 0.0))
	for n: Node in get_tree().get_nodes_in_group(&"farm_critter"): # the stalks stir where a mouse runs
		var small := n as FarmCritter
		if small.data.kind == &"field_mouse" and who.size() < 8 and small.state in [Critter.State.MOVE, Critter.State.FLEE] and crop_at(small.global_position) != "":
			who.append(Vector4(small.global_position.x, small.global_position.y, 0.5, 0.55))
			if randf() < delta * 1.6 and near < 200.0:
				_whisper_at(small.global_position, -17.0)
	var many := who.size()
	who.resize(8)
	for m: ShaderMaterial in [_grain, _leaves]:
		m.set_shader_parameter(&"wind", blows)
		m.set_shader_parameter(&"walkers", who)
		m.set_shader_parameter(&"walker_count", many)
		m.set_shader_parameter(&"player", player.global_position if not player.is_flying() else Vector2(-1e5, 0))
	_whisper(player, delta)
	_drift(blows)
	_life -= delta
	if _life <= 0.0:
		_life = randf_range(5.0, 11.0)
		_bring_life(player)


func _distance(at: Vector2) -> float:
	var r := Rect2(TownPlan.YARDS[&"fields"] as Rect2i)
	return at.distance_to(at.clamp(r.position * 16.0, r.end * 16.0))


func row_of(bed: Dictionary, y: float) -> int:
	var ground: Rect2 = bed["ground"]
	var rows := (bed["strips"] as Array).size()
	return clampi(int((y - ground.position.y) / ground.size.y * rows), 0, rows - 1)


## What stands at a place: "" bare earth or stubble or no field at all.
func crop_at(at: Vector2) -> String:
	for bed in beds:
		var ground: Rect2 = bed["ground"]
		if ground.has_point(at) and (bed["tiles"] as Dictionary).has(Vector2i((at / 16.0).floor())) and float(bed["stage"]) < 4.6:
			if (bed["done"] as PackedFloat32Array).is_empty() or (at.x - ground.position.x) / ground.size.x < float(bed["done"][row_of(bed, at.y)]):
				return ""
			return bed["crop"] if float(bed["stage"]) >= 1.5 else ""
	return ""


## How fast one walks there (Player._footing).
func speed_scale_at(at: Vector2) -> float:
	return WADE if crop_at(at) in _data["tall"] else 1.0


func _whisper(player: Player, delta: float) -> void:
	_rustle_left -= delta
	if _rustle_left > 0.0 or player.velocity.length() < 10.0 or player.is_flying() or crop_at(player.global_position) == "":
		return
	_rustle_left = randf_range(0.32, 0.5)
	_whisper_at(player.global_position, -12.0)


func _whisper_at(at: Vector2, loud: float) -> void:
	_rustle.global_position = at
	_rustle.volume_db = loud
	_rustle.pitch_scale = randf_range(1.05, 1.3)
	_rustle.play()


## Bits of straw in the wind while grain is ripe or being cut.
func _drift(blows: float) -> void:
	var from: Dictionary = {}
	for bed in beds:
		if bed["crop"] in GRAIN and float(bed["stage"]) >= 3.6 and float(bed["stage"]) < 4.6 and (from.is_empty() or float(bed["cut"]) > 0.0):
			from = bed
	_chaff.emitting = not from.is_empty() and (_weather == null or _weather.rain < 0.1) and float(_clock.call(&"darkness")) < 0.7
	if from.is_empty():
		return
	var g: Rect2 = from["ground"]
	_chaff.position = g.get_center() - Vector2(20, 14)
	_chaff.emission_rect_extents = g.size / 2.0
	_chaff.initial_velocity_min = 6.0 + blows * 26.0
	_chaff.initial_velocity_max = 14.0 + blows * 52.0


## Crows on open ground and ripe grain out of a scarecrow's sight, or on a wall; butterflies over the flowers.
func _bring_life(player: Player) -> void:
	var spawner := get_tree().get_first_node_in_group(&"critter_spawner") as CritterSpawner
	if spawner == null or float(_clock.call(&"darkness")) > 0.4 or (_weather and _weather.rain > 0.2):
		return
	var about := {}
	for c in get_tree().get_nodes_in_group(&"critter"):
		var kind: StringName = (c as Critter).data.kind
		about[kind] = int(about.get(kind, 0)) + (1 if _distance((c as Critter).global_position) < 40.0 else 0)
	var crow := load("res://data/critters/crow.tres") as CritterData
	if int(about.get(&"crow", 0)) < 2 and spawner.is_out(crow):
		var wall := life.wall_for_crow(player.global_position) if randf() < 0.45 else {}
		if not wall.is_empty():
			spawner.spawn(crow, wall["at"]).fly_in((wall["at"] as Vector2) + Vector2(0, 0.6), wall["high"])
		else:
			var spot := feeding_ground(player.global_position)
			for i in randi_range(1, 3) if spot != Vector2.INF else 0:
				var at := spot + Vector2(randf_range(-22, 22), randf_range(-14, 14))
				if at.distance_to(player.global_position) > crow.flee_radius + 20.0:
					spawner.spawn(crow, at).fly_in(at)
	if _season in [&"spring", &"summer"] and int(about.get(&"butterfly", 0)) < 5 and not _flowers.is_empty():
		var flower := _flowers[randi() % _flowers.size()]
		var fly := load("res://data/critters/%s.tres" % ("butterfly" if randf() < 0.6 else "white_butterfly")) as CritterData
		if flower.position.distance_to(player.global_position) < NEAR and spawner.is_out(fly):
			spawner.spawn(fly, flower.position)


## Bare or freshly sown earth, stubble or ripe grain, where crows find something and no scarecrow stands near (INF: none).
func feeding_ground(from: Vector2) -> Vector2:
	for i in 24:
		var bed := beds[randi() % beds.size()]
		var ground: Rect2 = bed["ground"]
		var at := ground.position + Vector2(randf(), randf()) * ground.size
		var far := at.distance_to(from)
		var grows := crop_at(at)
		if (bed["tiles"] as Dictionary).has(Vector2i((at / 16.0).floor())) and (grows == "" or grows in GRAIN and float(bed["stage"]) > 2.9) and far > 90.0 and far < NEAR and not Home.scared(get_tree(), at):
			return at
	return Vector2.INF


# ---------------------------------------------------------------- places the small ones ask for (FarmLife)

## Beds within `reach` whose crop is one of `crops` and that still stand (or, for "", lie bare).
func _beds_with(at: Vector2, reach: float, crops: Array) -> Array[Dictionary]:
	return beds.filter(func(b: Dictionary) -> bool: return b["crop"] in crops and (b["ground"] as Rect2).grow(reach).has_point(at))


## A plant of one of these crops (its foot), INF if none.
func plant_near(at: Vector2, reach: float, crops: Array, rng: RandomNumberGenerator) -> Vector2:
	var open := _beds_with(at, reach, crops)
	for i in 12 if not open.is_empty() else 0:
		var bed := open[rng.randi() % open.size()]
		var rows: Array = bed["strips"]
		var ground: Rect2 = bed["ground"]
		var spot := Vector2(rng.randf_range(ground.position.x + 6, ground.end.x - 6), float(rows[rng.randi() % rows.size()]["y"]))
		if spot.distance_to(at) < reach and _open_at(bed, spot) and crop_at(spot - Vector2(0, 2)) != "":
			return spot
	return Vector2.INF


## Something in flower: along the walls, flax, beans, peas and pumpkins in their time, the apple trees in spring. {at, high}.
func blossom_near(at: Vector2, reach: float, rng: RandomNumberGenerator) -> Dictionary:
	var out: Array[Dictionary] = []
	for i in 10:
		var bed := beds[rng.randi() % beds.size()]
		var stage := float(bed["stage"])
		if bed["crop"] in ["flax", "bean", "pea"] and stage > 2.3 and stage < 3.7 or bed["crop"] == "pumpkin" and stage > 1.6 and stage < 4.5:
			var spot := plant_near(at, reach, [bed["crop"]], rng)
			if spot != Vector2.INF:
				out.append({"at": spot + Vector2(0, 0.6), "high": 9.0 if bed["crop"] != "pumpkin" else 7.0})
				break
	if _season in [&"spring", &"summer"]:
		for i in 14:
			var f := _flowers[rng.randi() % _flowers.size()]
			if f.visible and f.get_meta(&"kind") != &"meadow" and f.position.distance_to(at) < reach and f.position.distance_to(at) > 8.0:
				out.append({"at": f.position + Vector2(0, 0.6), "high": 7.0})
				break
	if _season == &"spring" and _home and rng.randf() < 0.35:
		var trees := TownPlan.YARD.filter(func(r: Array) -> bool: return r[0] == "apple_tree" and Vector2((r[1] as Vector2i) * 16).distance_to(at) < reach)
		if not trees.is_empty():
			out.append({"at": Vector2((trees[rng.randi() % trees.size()][1] as Vector2i) * 16) + Vector2(8 + rng.randf_range(-20, 20), 16.0), "high": rng.randf_range(26, 44)})
	return out[rng.randi() % out.size()] if not out.is_empty() else {}


## A bit of stubble, where grain fell.
func stubble_near(at: Vector2, reach: float) -> Vector2:
	for bed in _beds_with(at, reach, GRAIN):
		for i in 6:
			var ground: Rect2 = bed["ground"]
			var spot := ground.position + Vector2(randf(), randf()) * ground.size
			if spot.distance_to(at) < reach and (bed["tiles"] as Dictionary).has(Vector2i((spot / 16.0).floor())) and crop_at(spot) == "" and float(bed["cut"]) + float(bed["stage"]) > 4.0:
				return spot
	return Vector2.INF


## Dug earth between the plants.
func soil_near(at: Vector2, reach: float, rng: RandomNumberGenerator) -> Vector2:
	for i in 14:
		var bed := beds[rng.randi() % beds.size()]
		var ground: Rect2 = bed["ground"]
		var spot := ground.position + Vector2(rng.randf(), rng.randf()) * ground.size
		if spot.distance_to(at) < reach and not crop_at(spot) in _data["tall"] and (bed["tiles"] as Dictionary).has(Vector2i((spot / 16.0).floor())):
			return spot
	return Vector2.INF


## Grain that fell off the cart and before the barn: a few specks on the ground.
func spill(places: Array[Vector2]) -> void:
	if _spilled:
		_spilled.queue_free()
	_spilled = Node2D.new()
	add_child(_spilled)
	var spots := places.duplicate()
	_spilled.draw.connect(func() -> void:
		var rng := RandomNumberGenerator.new()
		for p: Vector2 in spots:
			rng.seed = hash(p)
			for i in 26:
				var at := (p + Vector2(rng.randfn(0.0, 7.0), rng.randfn(0.0, 3.4))).round()
				_spilled.draw_rect(Rect2(at, Vector2(2 if rng.randf() < 0.3 else 1, 1)), Color("c9a14e") if rng.randf() < 0.6 else Color("8f6c34")))


func _can_stand(t: Vector2i) -> bool:
	return _home == null or not _home.is_taken(t)
