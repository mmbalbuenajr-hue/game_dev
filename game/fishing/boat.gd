class_name Boat
extends Node2D
## A rowboat (Boats keeps them all). The first is moored on Duskmere Lake (placed by the build just off a fishing spot; groups boat,
## item_use_handler, map_icon "boat"). Deep water can only be fished from it (FishingController's
## check_cast says "NEED A BOAT" from the bank).
##
## F (interact) beside it boards it: he stands in it, the near gunwale drawn over his feet (the Front
## sprite is sorted just below him). WASD rows it over the water only: each step is tried whole, then
## along each axis, and taken only if every hull point (`HULL`, turned to the heading) is on water
## (FishingWaters.can_float). The oars swap stroke every `stroke_time` while it moves, with a ripple
## at each blade and a soft splash. F again takes him ashore on the nearest free bank within
## `land_reach` (none: "NO PLACE TO LAND"). Knocked out aboard, he wakes at camp and the boat drifts
## back to its mooring (`cast_adrift()`).
##
## Art: assets/art/fishing/boat.png / boat_front.png (tools/make_fishing_art.py): 8 headings down (east
## first, clockwise), 2 oar strokes across, 52x44 cells with the hull's middle at the centre.

signal boarded
signal went_ashore

const CELL := Vector2i(52, 44)
## His feet relative to the hull's middle, and the y of the Front sprite's sorting point (below his feet).
const SEAT := Vector2(0, 3)
const FRONT_SORT := 9.0
## Hull outline points (along the hull, across it) checked against the water before each move.
const HULL: Array[Vector2] = [Vector2(-15, 0), Vector2(-8, 0), Vector2(0, 0), Vector2(8, 0), Vector2(15, 0),
	Vector2(-9, 6.5), Vector2(-9, -6.5), Vector2(0, 7), Vector2(0, -7), Vector2(7, 5), Vector2(7, -5)]
const FORESHORTEN := 0.8

@export var speed: float = 52.0 ## px/s rowing
@export var acceleration: float = 120.0
@export var drag: float = 80.0 ## how fast it glides to a stop
@export var stroke_time: float = 0.34 ## s per oar stroke while moving
@export var board_reach: float = 42.0 ## px from the hull's middle he can board from
@export var land_reach: float = 40.0 ## px from the hull's middle a landing spot may be
@export var heading: int = 0 ## 0 east, clockwise in 45° steps

var id: int = 0 ## 0: the lake's own
var hits: int = 3 ## of an axe till it is taken apart
var home := Vector2.INF ## its mooring (set on the first frame if not given)
var home_heading: int = 0
var velocity := Vector2.ZERO
var rider: Player = null
var taken: bool = false ## another player rows it (co-op)
var oar: int = 0
var strokes: int = 0

var _stroke_left := 0.0
var _hull: Sprite2D
var _front: Sprite2D
var _prompt: Node2D
var _waters: FishingWaters
var _splash: AudioStreamPlayer2D
var _prompt_text := ""
var _prompt_check := 0.0
var _font: Font


func _ready() -> void:
	add_to_group(&"boat")
	add_to_group(&"item_use_handler")
	add_to_group(&"map_icon")
	set_meta(&"map_icon", "boat")
	y_sort_enabled = true # the Front sprite sorts on its own, just below him
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON # moves in step with him
	_hull = Sprite2D.new()
	_hull.name = "Hull"
	_hull.texture = load("res://assets/art/fishing/boat.png") as Texture2D
	_hull.region_enabled = true
	add_child(_hull)
	var holder := Node2D.new()
	holder.name = "FrontSort"
	holder.position = Vector2(0, FRONT_SORT)
	add_child(holder)
	_front = Sprite2D.new()
	_front.name = "Front"
	_front.texture = load("res://assets/art/fishing/boat_front.png") as Texture2D
	_front.region_enabled = true
	_front.position = Vector2(0, -FRONT_SORT)
	holder.add_child(_front)
	_prompt = WorldHint.attach(self, _draw_prompt) # its own layer: not darkened at night
	_font = load("res://assets/fonts/silkscreen.woff2") as Font
	_splash = AudioStreamPlayer2D.new()
	_splash.stream = load("res://assets/audio/sfx/puddle_step.tres") as AudioStream
	_splash.bus = &"SFX"
	_splash.volume_db = -12.0
	_splash.max_distance = 300.0
	add_child(_splash)
	if home == Vector2.INF:
		home = global_position
		home_heading = heading
	_refresh_frame()


func waters() -> FishingWaters:
	if _waters == null or not is_instance_valid(_waters):
		_waters = get_tree().get_first_node_in_group(&"fishing_waters") as FishingWaters
	return _waters


func is_boarded() -> bool:
	return rider != null or taken


## A hull point (along, across) on screen for a heading.
static func hull_offset(p: Vector2, dir: int) -> Vector2:
	var a := dir * PI / 4.0
	var r := p.rotated(a)
	return Vector2(r.x, r.y * FORESHORTEN)


static func heading_for(v: Vector2) -> int:
	return posmod(roundi(v.angle() / (PI / 4.0)), 8)


## True when the whole hull would float here with this heading.
func fits(at: Vector2, dir: int = -1) -> bool:
	var w := waters()
	if w == null:
		return false
	var d := heading if dir < 0 else dir
	return floats(w, at, d)


static func floats(w: FishingWaters, at: Vector2, dir: int) -> bool:
	for p: Vector2 in HULL:
		if not w.can_float(at + hull_offset(p, dir)):
			return false
	return true


## Rows one physics step (called by the rider's _physics_process): returns where his feet go.
func row(input: Vector2, delta: float) -> Vector2:
	var rules := Rivers.rules
	var rivers := Rivers.of(get_tree())
	var drift := rivers.flow_at(global_position) * rules.boat_push if rivers else Vector2.ZERO
	var top := speed * (rules.boat_shallows if waters() and waters().depth_at(global_position) == WaterAreaData.Depth.SHALLOW else 1.0)
	if input != Vector2.ZERO:
		var want := heading_for(input)
		if want != heading and (fits(global_position, want) or not fits(global_position)):
			heading = want
		velocity = velocity.move_toward(input.normalized() * top, acceleration * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, drag * delta)
	var step := (velocity + drift) * delta
	var stuck := not fits(global_position) # never trapped: any move is allowed from a bad spot
	if step != Vector2.ZERO:
		if stuck or fits(global_position + step):
			global_position += step
		elif fits(global_position + Vector2(step.x, 0)):
			global_position.x += step.x
			velocity.y = 0.0
		elif fits(global_position + Vector2(0, step.y)):
			global_position.y += step.y
			velocity.x = 0.0
		else:
			velocity = Vector2.ZERO # bumped the bank
	if velocity.length() > 10.0:
		_stroke_left -= delta
		if _stroke_left <= 0.0:
			_stroke_left = stroke_time
			_stroke()
	elif oar != 0:
		oar = 0
		_stroke_left = 0.0
	if rivers:
		rivers.things.wake(global_position, rivers.flow_at(global_position) - velocity, 11.0)
	_refresh_frame()
	return global_position + SEAT


## Where another player has rowed it (co-op).
func follow(at: Vector2, dir: int, stroke: int) -> void:
	global_position = at if global_position.distance_to(at) > 60.0 else global_position.lerp(at, 0.6)
	heading = dir
	oar = stroke
	_refresh_frame()


## Swaps the oars' stroke; at each pull the blades dip with a ripple and a soft splash.
func _stroke() -> void:
	oar = 1 - oar
	strokes += 1
	if oar == 0:
		var spawner := get_tree().get_first_node_in_group(&"critter_spawner")
		for s: float in [-1.0, 1.0]:
			var blade := global_position + hull_offset(Vector2(-7.0, 17.0 * s), heading)
			if spawner and spawner.has_method(&"ripple"):
				spawner.call(&"ripple", blade)
		if _splash.is_inside_tree():
			_splash.pitch_scale = randf_range(0.65, 0.8)
			_splash.play()


func _refresh_frame() -> void:
	var r := Rect2(Vector2(oar * CELL.x, heading * CELL.y), Vector2(CELL))
	if _hull:
		_hull.region_rect = r
		_front.region_rect = r


## Puts him in the boat (from the bank within board_reach).
func board(p: Player) -> bool:
	if rider != null or taken or p == null or p.boat != null:
		return false
	rider = p
	if id != 0: # where it lies now it is found again, whatever happens to him
		home = global_position
		home_heading = heading
	p.boat = self
	p.velocity = Vector2.ZERO
	p.global_position = global_position + SEAT
	p.facing = Player.facing_from(Vector2.RIGHT.rotated(heading * PI / 4.0))
	p.reset_physics_interpolation()
	p.snap_camera()
	velocity = Vector2.ZERO
	boarded.emit()
	_prompt.queue_redraw()
	return true


## Takes him ashore at the nearest free bank spot. False (and a notice) when there is none.
func go_ashore() -> bool:
	if rider == null:
		return false
	var spot := landing_spot()
	if spot == Vector2.INF:
		var fishing := rider.get_node_or_null(^"Fishing")
		if fishing and fishing.has_signal(&"notice"):
			fishing.emit_signal(&"notice", "NO PLACE TO LAND", Color("c38b80"), global_position + Vector2(0, -26))
		return false
	var p := rider
	rider = null
	p.boat = null
	p.global_position = spot
	p.facing = Player.facing_from(spot - global_position)
	p.velocity = Vector2.ZERO
	p.reset_physics_interpolation()
	p.snap_camera()
	velocity = Vector2.ZERO
	oar = 0
	_refresh_frame()
	went_ashore.emit()
	return true


## The nearest dry, open spot within land_reach (INF if none): no water and nothing solid there.
func landing_spot() -> Vector2:
	var w := waters()
	if w == null:
		return Vector2.INF
	var space := get_world_2d().direct_space_state
	var query := PhysicsPointQueryParameters2D.new()
	query.collision_mask = WaterRules.SOLID
	var ahead := Vector2.RIGHT.rotated(heading * PI / 4.0)
	if rider:
		ahead = Player.facing_vector(rider.facing)
	var best := Vector2.INF
	var best_score := INF
	var r := 14.0
	while r <= land_reach:
		for k in 24:
			var dir := Vector2.RIGHT.rotated(k * TAU / 24.0)
			var at := (global_position + SEAT + Vector2(dir.x, dir.y * FORESHORTEN) * r).round()
			var free := true
			for o: Vector2 in [Vector2.ZERO, Vector2(-4, 0), Vector2(4, 0), Vector2(0, -3), Vector2(0, 2)]:
				query.position = at + o
				if w.can_float(at + o) or not space.intersect_point(query, 1).is_empty():
					free = false
					break
			if free:
				var score := r - dir.dot(ahead) * 8.0 # nearest, and rather where he faces
				if score < best_score:
					best_score = score
					best = at
		if best != Vector2.INF:
			return best
		r += 4.0
	return best


## Sends it back to its mooring (he was knocked out aboard).
func cast_adrift() -> void:
	if rider:
		rider.boat = null
		rider = null
	global_position = home
	heading = home_heading
	velocity = Vector2.ZERO
	oar = 0
	_refresh_frame()
	reset_physics_interpolation()


## item_use_handler: F beside the boat boards it, F aboard goes ashore.
func interact(_at: Vector2) -> bool:
	var p := get_tree().get_first_node_in_group(&"player") as Player
	if p == null:
		return false
	if rider == p:
		return go_ashore()
	if p.boat == null and p.global_position.distance_to(global_position) <= board_reach:
		return board(p)
	return false


func _process(delta: float) -> void:
	_prompt_check -= delta
	if _prompt_check > 0.0:
		return
	_prompt_check = 0.2
	var text := ""
	var p := get_tree().get_first_node_in_group(&"player") as Player
	if p and not p.is_knocked_out():
		if rider == p:
			var fishing := p.get_node_or_null(^"Fishing")
			var busy: bool = fishing != null and bool(fishing.call(&"is_active"))
			if not busy and velocity.length() < 6.0 and landing_spot() != Vector2.INF:
				text = "F  GO ASHORE"
		elif p.boat == null and not taken and p.global_position.distance_to(global_position) <= board_reach:
			text = "F  BOARD"
	if text != _prompt_text:
		_prompt_text = text
		_prompt.queue_redraw()


func _draw_prompt() -> void:
	if _prompt_text == "" or _font == null:
		return
	var size := 8
	var w := _font.get_string_size(_prompt_text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := Vector2(roundf(-w / 2.0), 22.0) # under the hull: never over him
	_prompt.draw_rect(Rect2(at + Vector2(-3, -8), Vector2(w + 6, 11)), Color(0.05, 0.06, 0.07, 0.7))
	_prompt.draw_string(_font, at + Vector2(1, 1), _prompt_text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.8))
	_prompt.draw_string(_font, at, _prompt_text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("e0c070"))
