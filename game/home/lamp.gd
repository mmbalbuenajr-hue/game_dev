class_name Lamp
extends FuelFire
## A fire or candle of the house or a tower's lantern: moving flames, a warm glow, strongest at night (group
## night_light), sparks for real fires. It burns charcoal or logs (FuelFire) and is dark without them. Rain
## beats an outdoor fire down (`shelter`), a roof keeps it whole. Home and Fort make it and open its panel.

const NEAR := 330.0 ## px from the player: those further off keep their light out (nobody sees it)
const FPS := 11.0
const FRAMES := 8
const ART := preload("res://assets/art/home/home.png")

static var _glow: GradientTexture2D
static var _strips: Dictionary = {} # flame -> [Rect2, ...] in ART

var radius: float = 62.0
var day: float = 0.0 ## how strong it glows by day
var fire: bool = false
var rest_radius: float = 0.0 ## > 0: a place to rest (group rest_point)
var stands_at := Vector2.INF ## the spot on the ground that says whether it is under a roof
var flame: StringName = &"" ## &"candle", &"torch", &"hearth" ("": the picture shows no flame)
var flames: PackedVector2Array = PackedVector2Array() ## where each flame's foot is, from here
var title: String = "LANTERN" ## its panel's name
var tell: Callable ## called with nothing when someone changed its fuel here: the others must hear of it
var cooker: Cooker ## the kitchen: what cooks over it
var glow_pic: Rect2 ## the kitchen: the lit fireplace, drawn under the flames while it burns
var glow_at := Vector2.ZERO
var _by_day: float = 0.0 ## `day` under a roof; out in the sun its glow is lost
var _light: PointLight2D
var _sparks: CPUParticles2D
var _t: float = randf() * 10.0
var _dark: float = 0.0
var _burning: float = 1.0
var _look: float = 0.0
var _frame: int = -1
var _seen: bool = true
var _owed: float = 0.0 ## time not yet burned


func _ready() -> void:
	add_to_group(&"night_light")
	add_to_group(&"lamp")
	if rest_radius > 0.0:
		add_to_group(&"rest_point")
	if _glow == null:
		_glow = GradientTexture2D.new()
		_glow.width = 128
		_glow.height = 128
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		var g := Gradient.new()
		g.set_color(0, Color.WHITE)
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.45, Color(1, 1, 1, 0.45))
		_glow.gradient = g
	_light = PointLight2D.new()
	_light.texture = _glow
	_light.texture_scale = radius / 64.0
	_light.color = Color(1.0, 0.68, 0.36)
	_light.enabled = false
	add_child(_light)
	if fire:
		_sparks = CPUParticles2D.new()
		_sparks.amount = 5
		_sparks.lifetime = 0.9
		_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
		_sparks.emission_sphere_radius = 3.0
		_sparks.direction = Vector2.UP
		_sparks.spread = 25.0
		_sparks.gravity = Vector2(0, -18)
		_sparks.initial_velocity_min = 5.0
		_sparks.initial_velocity_max = 14.0
		var ramp := Gradient.new()
		ramp.set_color(0, Color("fde08a"))
		ramp.set_color(1, Color(0.9, 0.35, 0.15, 0.0))
		_sparks.color_ramp = ramp
		add_child(_sparks)
	_show_lit(is_lit())


## Filled up as on the first day: how far each has burned differs, so they don't all go out at once.
func stock(rng: RandomNumberGenerator) -> void:
	fuel.clear()
	var coal := load(CHARCOAL) as ItemData
	for i in fuel_slots:
		fuel.append(coal)
	burn_left = coal.burn_seconds * rng.randf_range(0.35, 1.0)
	_show_lit(true)


## 1 in the dry, down to a low flicker in the rain, 0 when it is out.
func burning() -> float:
	return _burning if is_lit() else 0.0


func _show_lit(on: bool) -> void:
	_look = 0.0
	if _sparks:
		_sparks.emitting = on and _seen
	queue_redraw()


func _added(_item: ItemData, _count: int) -> void:
	if tell.is_valid():
		tell.call()


func _taken(_slot: int) -> void:
	if tell.is_valid():
		tell.call()


func _spent() -> void:
	if Coop.hosting() and tell.is_valid():
		tell.call()


## F or a click on it: its fuel (FirePanel).
func open_panel(toggle: bool = false) -> bool:
	var panel := get_tree().get_first_node_in_group(&"fire_panel") as StationPanel
	if panel == null:
		return false
	if toggle and panel.is_open_for(self):
		panel.close()
	else:
		panel.open_at(self)
	return true


func _process(delta: float) -> void:
	_t += delta
	_owed += delta
	_look -= delta
	if not _seen and _look > 0.0:
		return # far away: a look now and then does (there are sixty of them in town)
	burn(game_time(_owed))
	_owed = 0.0
	if _look <= 0.0:
		_look = 0.4
		var player := get_tree().get_first_node_in_group(&"player") as Node2D
		_seen = player != null and player.global_position.distance_to(global_position) < NEAR * CameraZoom.wide()
		var near := player != null and player.global_position.distance_to(global_position) < NEAR * CameraZoom.wide() * (0.25 + 0.75 * Graphics.share(&"lights"))
		_by_day = day if Home.sheltered(get_tree(), stands_at if stands_at != Vector2.INF else global_position) else 0.0
		_light.enabled = near and is_lit() and (_dark > 0.02 or _by_day > 0.0) and not (_dark < 0.4 and _shut_away())
		if _sparks:
			_sparks.emitting = _seen and is_lit()
		_light.range_item_cull_mask = 1 if Home.sheltered(get_tree(), stands_at if stands_at != Vector2.INF else global_position) else 1 | Roof.LAYER
		var weather := get_tree().get_first_node_in_group(&"weather") as Weather
		var rain := weather.rain if weather and fire else 0.0
		_burning = 1.0 if rain <= 0.0 or Home.sheltered(get_tree(), stands_at if stands_at != Vector2.INF else global_position) else lerpf(1.0, 0.45, rain)
	_dark = float(get_node(^"/root/GameClock").call(&"darkness"))
	var flicker := 1.0 + 0.07 * sin(_t * 9.0) + 0.05 * sin(_t * 23.0)
	if _burning < 0.95:
		flicker *= 0.85 + 0.15 * signf(sin(_t * 17.0) + sin(_t * 6.1))
	_light.energy = lerpf(_by_day, 1.0, _dark) * flicker * _burning
	var f := int(_t * FPS)
	if flame != &"" and _seen and is_lit() and f != _frame:
		_frame = f
		queue_redraw()


## In a house nobody looks into: by day its light would only cost time.
func _shut_away() -> bool:
	var home := get_tree().get_first_node_in_group(&"home") as Home
	return home != null and home.is_hidden(stands_at if stands_at != Vector2.INF else global_position)


func _draw() -> void:
	if flame == &"" or not is_lit():
		return
	if _strips.is_empty():
		var map: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Home.ART_MAP))
		for kind: StringName in [&"candle", &"torch", &"hearth"]:
			var strip: Array[Rect2] = []
			for i in FRAMES:
				var r: Array = map["flame_%s_%d" % [kind, i]]
				strip.append(Rect2(r[0], r[1], r[2], r[3]))
			_strips[kind] = strip
	if glow_pic.has_area():
		draw_texture_rect_region(ART, Rect2(glow_at, glow_pic.size), glow_pic, Color(1, 1, 1, 0.8 + 0.2 * sin(_t * 9.0)))
	for i in flames.size(): # each at its own moment, so they don't flicker in step
		var r: Rect2 = _strips[flame][posmod(_frame + i * 3, FRAMES)]
		var tall := r.size.y if _burning > 0.95 else roundf(r.size.y * lerpf(0.5, 1.0, _burning))
		var at := (flames[i] - Vector2(floorf(r.size.x / 2.0), tall)).round()
		draw_texture_rect_region(ART, Rect2(at, Vector2(r.size.x, tall)), r)


## With what cooks over it.
func save_state() -> Dictionary:
	var out := super()
	if cooker:
		out["cook"] = cooker.save_state()
	return out


func load_state(state: Dictionary) -> void:
	super(state)
	if cooker:
		cooker.load_state(state.get("cook", {}))


func night_light() -> Vector2:
	return Vector2(radius * 1.5 * _burning, minf(_dark * 1.6, 1.0)) if is_lit() else Vector2.ZERO
