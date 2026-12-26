class_name Footprints
extends Node2D
## The footprint trail: boot prints he leaves on the ground, which show and fade by how soft the soil
## is (Puddles' wetness / dampness) and how hard it rains (Weather.rain). Group: footprints. Node
## `Footprints` in test_map.tscn, just after Puddles (prints sit on mud, puddle water hides none of
## them because none are made in a puddle), before Weather (rain splashes land on them).
##
##   Dry weather   faint: a light dusty print (`dry_strength`) that fades in about `dry_life` s.
##   Light rain    moderately visible: the soil softens as the ground wets.
##   Heavy rain    clearly visible, but the rain washes each print away (`rain_wash` s at full rain).
##   After rain    deep and dark: soaked ground takes the deepest prints and keeps them (`wet_life`);
##                 in rain-soaked mud every print is a full one.
##   Drying soil   gradually less visible: as the ground dries every print pales (`dry_look`) and goes
##                 sooner.
##
## Each print keeps a `strength` (0..1), set when stamped from the ground's softness and the surface
## (bare dirt full, mixed ground `mixed_ground`, grass `grass_ground`; none in tall grass, water or a
## puddle) and worn down each game second by 1 / life (life from dry_life to wet_life by today's
## softness) plus rain / rain_wash. Drawn alpha = strength x max_alpha x the look of the soil now;
## colour from `dust_color` (dry) to `mud_color` (wet). Prints come every `stride` px he walks (the
## feet `foot_offset` px either side of his path), alternating feet, turned to his heading (8 ways);
## none in the boat, while knocked out, or across a teleport. Drawn in one pass, only near the camera,
## refreshed on each new print and every `redraw_interval` s. Runs on game time (T speeds it up).
##
## Art: assets/art/fx/footprints/boot.png (tools/make_footprint_art.py): 8 headings down (east
## first, clockwise), left / right foot across, 11x11 cells.

const SHEET := preload("res://assets/art/fx/footprints/boot.png")
const HOOF := preload("res://assets/art/fx/footprints/hoof.png") ## foot 2: a horse's (Mount)
const CELL := 11
const DIRT_CORNERS := Puddles.DIRT_CORNERS

@export var stride: float = 10.0 ## px between prints
@export var foot_offset: float = 2.0 ## px either side of his path
@export var max_prints: int = 600
@export_group("Visibility")
@export var dry_strength: float = 0.7 ## a print made on dry ground
@export var max_alpha: float = 0.9
@export var dry_look: float = 0.5 ## how visible prints are on dry ground, compared with wet
@export var dust_color: Color = Color(0.1, 0.07, 0.05)
@export var mud_color: Color = Color(0.03, 0.02, 0.015)
@export var mixed_ground: float = 0.75 ## part grass, part dirt
@export var grass_ground: float = 0.45 ## short grass hides much of a print
@export_group("Fading")
@export var dry_life: float = 30.0 ## game s a print lasts on dry ground
@export var wet_life: float = 200.0 ## on soaked ground (no rain)
@export var rain_wash: float = 14.0 ## game s heavy rain (rain 1) takes to wash a print away
@export_group("Snow")
@export var snow_color: Color = Color(0.17, 0.23, 0.35) ## the shadow in a print in snow
@export var snow_life: float = 260.0
@export var snow_wash: float = 45.0 ## game s a blizzard (snow 1) takes to fill a print
@export var redraw_interval: float = 0.25

## Each print: [Vector2 at, int heading, int foot, float strength, float surface]
var _prints: Array[Array] = []
var _player: Node2D
var _puddles: Puddles
var _weather: Node
var _ground: TileMapLayer
var _grass: Node
var _waters: Node
var _clock: Node
var _last := Vector2.INF
var _walked := 0.0
var _foot := 0
var _redraw_left := 0.0


func _ready() -> void:
	add_to_group(&"footprints")
	_clock = get_node_or_null(^"/root/GameClock")


func _find() -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Node2D
	if _puddles == null:
		_puddles = get_tree().get_first_node_in_group(&"puddles") as Puddles
	if _weather == null:
		_weather = get_tree().get_first_node_in_group(&"weather")
	if _ground == null:
		_ground = get_tree().get_first_node_in_group(&"world_ground") as TileMapLayer
	if _grass == null:
		_grass = get_tree().get_first_node_in_group(&"tall_grass")
	if _waters == null:
		_waters = get_tree().get_first_node_in_group(&"fishing_waters")


# ---------------------------------------------------------------- the ground now

## How soft the soil is now, 0 (dry) .. 1 (soaked).
func softness() -> float:
	if _puddles == null:
		return 0.0
	return clampf(maxf(_puddles.wetness, _puddles.dampness), 0.0, 1.0)


func rain() -> float:
	return clampf(float(_weather.get(&"rain")), 0.0, 1.0) if _weather else 0.0


## How much snow lies (0..1, Seasons).
func snow() -> float:
	var seasons := Seasons.of(get_tree())
	return seasons.snow() if seasons else 0.0


## How long a print lasts now (game s), counting the rain washing it away.
func life_now() -> float:
	var wear := 1.0 / lerpf(dry_life, wet_life, softness()) + rain() / maxf(rain_wash, 0.01)
	if snow() > 0.5:
		wear = 1.0 / snow_life + (float(_weather.get(&"snow")) if _weather else 0.0) / maxf(snow_wash, 0.01)
	return 1.0 / wear


## How a print shows on the soil now: pale and dusty when dry, dark mud when wet.
func look() -> float:
	return lerpf(lerpf(dry_look, 1.0, softness()), 0.85, snow())


func print_color() -> Color:
	return dust_color.lerp(mud_color, softness()).lerp(snow_color, snow())


## How much of a print the ground there takes: 0 where none is made (water, a puddle, tall grass).
func surface_at(at: Vector2) -> float:
	for g: StringName in [&"home", &"fort"]: # boards and walkways take no prints
		var builder := get_tree().get_first_node_in_group(g)
		if builder and bool(builder.call(&"is_taken", Vector2i((at / 16.0).floor()))):
			return 0.0
	if _waters and _waters.has_method(&"is_water") and bool(_waters.call(&"is_water", at)):
		return 0.0
	if _puddles and _puddles.is_puddle(at):
		return 0.0
	if _grass and _grass.has_method(&"is_grass") and bool(_grass.call(&"is_grass", at)):
		return 0.0
	if _ground == null:
		return 1.0
	var dirt := int(DIRT_CORNERS.get(_ground.get_cell_atlas_coords(_ground.local_to_map(_ground.to_local(at))), 0))
	if dirt >= 4:
		return 1.0
	if snow() > 0.5:
		return 1.0
	return mixed_ground if dirt >= 2 else grass_ground


# ---------------------------------------------------------------- prints

## Leaves one print (heading 0 east, clockwise; foot 0 left, 1 right). False where the ground takes none.
func stamp(at: Vector2, heading: int, foot: int) -> bool:
	var surface := surface_at(at)
	if surface <= 0.0:
		return false
	var strength := lerpf(lerpf(dry_strength, 1.0, softness()), 1.0, snow())
	if _puddles and _puddles.wetness > 0.0 and _puddles.mud_near(at, 4.0) != Vector2.INF:
		strength = 1.0 # rain-soaked mud: a full, deep print
		surface = 1.0
	_prints.append([at.round(), posmod(heading, 8), foot, strength, surface])
	if _prints.size() > max_prints:
		_prints.pop_front()
	_redraw_left = 0.0
	return true


func _wetness_of_him() -> float:
	var him := get_tree().get_first_node_in_group(&"player") as Player
	return him.wading.soaking.amount if him and him.wading else 0.0


## Wears every print by `seconds` of game time; worn-out prints go.
func advance(seconds: float) -> void:
	if _prints.is_empty():
		return
	var wear := seconds / life_now()
	var keep: Array[Array] = []
	for p: Array in _prints:
		p[3] = float(p[3]) - wear
		if float(p[3]) > 0.0:
			keep.append(p)
	_prints = keep


func clear() -> void:
	_prints.clear()
	queue_redraw()


func print_count() -> int:
	return _prints.size()


func newest() -> Array:
	return _prints.back() if not _prints.is_empty() else []


## How visible print i is now (its drawn alpha).
func alpha_of(i: int) -> float:
	var p: Array = _prints[i]
	return clampf(float(p[3]), 0.0, 1.0) * float(p[4]) * max_alpha * look()


func newest_alpha() -> float:
	return alpha_of(_prints.size() - 1) if not _prints.is_empty() else 0.0


# ---------------------------------------------------------------- running

func _physics_process(_delta: float) -> void:
	_find()
	if _player == null:
		return
	var at := _player.global_position
	var aboard := _player.has_method(&"in_boat") and (bool(_player.call(&"in_boat")) or bool(_player.call(&"is_riding")))
	var out := _player.has_method(&"is_knocked_out") and bool(_player.call(&"is_knocked_out"))
	if _last == Vector2.INF or aboard or out or at.distance_to(_last) > 24.0:
		_last = at # a teleport, the boat, a knock-out: no trail across it
		_walked = 0.0
		return
	var step := at - _last
	_walked += step.length()
	if _walked >= stride and step.length() > 0.01:
		_walked = fmod(_walked, stride)
		var dir := step.normalized()
		var side := dir.orthogonal() * (foot_offset if _foot == 1 else -foot_offset)
		if stamp(at + side, posmod(roundi(dir.angle() / (PI / 4.0)), 8), _foot):
			var soaked := _wetness_of_him()
			if soaked > 0.15: # wet boots leave dark prints on any ground
				_prints[-1][3] = maxf(float(_prints[-1][3]), 0.35 + 0.65 * soaked)
				_prints[-1][4] = maxf(float(_prints[-1][4]), 0.4 + 0.6 * soaked)
		_foot = 1 - _foot
	_last = at


func _process(delta: float) -> void:
	var speed := 1.0
	if _clock:
		speed = float(_clock.get(&"time_scale"))
		if InputMap.has_action(&"time_fast") and Input.is_action_pressed(&"time_fast"):
			speed *= float(_clock.get(&"fast_forward"))
	advance(delta * speed)
	_redraw_left -= delta
	if _redraw_left <= 0.0:
		_redraw_left = redraw_interval
		queue_redraw()


func _draw() -> void:
	if _prints.is_empty():
		return
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
	view = view.grow(16.0)
	var colour := print_color()
	var shown := look() * max_alpha
	for p: Array in _prints:
		var at: Vector2 = p[0]
		if not view.has_point(at):
			continue
		var a := clampf(float(p[3]), 0.0, 1.0) * float(p[4]) * shown
		if a < 0.02:
			continue
		var region := Rect2(int(p[2]) % 2 * CELL, int(p[1]) * CELL, CELL, CELL)
		draw_texture_rect_region(SHEET if int(p[2]) < 2 else HOOF, Rect2(at - Vector2(5, 5), Vector2(CELL, CELL)), region,
			Color(colour, a))
