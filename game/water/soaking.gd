class_name Soaking
extends Node
## How wet somebody is (docs/rivers.md): made with his Wading, for every player on every PC. Wading wets him to the knees and no
## more than half; swimming soaks him through; rain wets him slowly. It shows: darker clothes up to `line`, drops, and wet
## footprints. He dries by himself, sooner by a lit fire, in summer and under a roof, not at all in the rain.

const BODY: Array[NodePath] = [^"Sprite", ^"LegsLayer", ^"ChestLayer", ^"HeadLayer"]
const KNEES := 10.0
const ALL := 34.0

var player: Player
var amount: float = 0.0 ## 0 dry .. 1 dripping
var line: float = 0.0 ## px over his feet it reaches
var _mat := ShaderMaterial.new()
var _drip: float = 0.0
var _look: float = 0.0
var _dry: float = 1.0
var _rained: float = 0.0


func _ready() -> void:
	name = "Soaking"
	_mat.shader = preload("res://game/water/wet.gdshader")


## How wet the water he is in makes him: [most, how high, a second].
static func from_water(state: int, deep: bool) -> Array:
	match state:
		Wading.WADING:
			return [0.5, KNEES, 0.16]
		Wading.SWIMMING:
			return [1.0, ALL, 0.9 if deep else 0.55]
	return [0.0, 0.0, 0.0]


func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.5
		_feel()
	var got := from_water(player.wading.state if player.boat == null and not player.remote_boat else Wading.DRY, player.wading.deep)
	if float(got[2]) > 0.0:
		var high: float = got[1] if player.mount == null else 0.0
		if high > 0.0:
			line = maxf(line, move_toward(line, high, delta * 60.0))
			amount = maxf(amount, minf(amount + float(got[2]) * delta, got[0]))
	elif _rained > 0.0:
		if amount < _rained * 0.6:
			amount = minf(amount + delta * _rained / 40.0, _rained * 0.6)
			line = move_toward(line, ALL, delta * 1.2)
	elif amount > 0.0:
		amount = maxf(amount - delta * _dry * Rivers.rules.drying, 0.0)
		line = minf(line, ALL * minf(amount * 2.2, 1.0)) if line > KNEES else line # (the head first)
		if amount <= 0.0:
			line = 0.0
	_show()
	if amount > 0.22 and player.wading.state == Wading.DRY and player.visible and not player.is_knocked_out():
		_drip -= delta * amount
		if _drip <= 0.0:
			_drip = randf_range(0.12, 0.3)
			_drop()


## The sky, a roof, a fire near him.
func _feel() -> void:
	var tree := get_tree()
	var at := player.global_position
	var weather := tree.get_first_node_in_group(&"weather") as Weather
	var roof := Home.sheltered(tree, at)
	_rained = weather.rain if weather and not roof and not player.is_flying() else 0.0
	_dry = 1.6 if roof else 1.0
	var seasons := Seasons.of(tree)
	if seasons:
		_dry *= {&"summer": 1.6, &"winter": 0.6, &"long_dusk": 0.7}.get(seasons.season, 1.0)
	for fire: Node in tree.get_nodes_in_group(&"rest_point"):
		if (fire as Node2D).global_position.distance_to(at) < 70.0 and (not fire.has_method(&"is_lit") or bool(fire.call(&"is_lit"))):
			_dry = maxf(_dry, 6.0)


func _show() -> void:
	var on := amount > 0.03
	if on:
		_mat.set_shader_parameter(&"wet", minf(amount * 1.15, 1.0))
		_mat.set_shader_parameter(&"line", line)
	for path in BODY: # (sitting and riding have a shader of their own: that goes first)
		var part := player.get_node_or_null(path) as CanvasItem
		if part and on and part.material == null:
			part.material = _mat
		elif part and not on and part.material == _mat:
			part.material = null


## A drop falls off him.
func _drop() -> void:
	var d := CPUParticles2D.new()
	d.one_shot = true
	d.amount = 1
	d.lifetime = 0.32
	d.position = player.position + Vector2(randf_range(-5, 5), -minf(line, 16.0) * randf_range(0.3, 0.8))
	d.gravity = Vector2(0, 160)
	d.initial_velocity_max = 0.0
	d.color = Color(0.68, 0.80, 0.86, 0.85)
	d.finished.connect(d.queue_free)
	player.get_parent().add_child(d)
	d.emitting = true
