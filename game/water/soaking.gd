class_name Soaking
extends Node
## How wet somebody is (docs/rivers.md): made with his Wading, for every player on every PC. Shallow water leaves
## him dry, running through it too; swimming soaks him through; rain does it in half a minute when it pours (WaterRules.rain_soaks), light rain less and slower. It shows: darker clothes
## up to `line`, drops, wet footprints, and "Soaked" at the top left (BoonBadge). Wet clothes are heavy: he is a little slower on his feet (`speed_scale`), the townsfolk too.
## He dries by himself in half a minute, sooner by a lit fire,
## the faster he goes the sooner (running, galloping, flying: `wind`), in summer and under a roof, not at all in the rain.

const BODY: Array[NodePath] = [^"Sprite", ^"LegsLayer", ^"ChestLayer", ^"HeadLayer"]
const KNEES := 10.0 ## px: the last of him to dry
const ALL := 34.0

var player: Player
var amount: float = 0.0 ## 0 dry .. 1 dripping
var line: float = 0.0 ## px over his feet it reaches
var _mat := ShaderMaterial.new()
var _drip: float = 0.0
var _look: float = 0.0
var _dry: float = 1.0
var _by_fire: bool = false
var _rained: float = 0.0
var wind: float = 1.0 ## x drying, from how fast he goes
var _was := Vector2.INF
var _shown: bool = false


func _ready() -> void:
	name = "Soaking"
	_mat.shader = preload("res://game/water/wet.gdshader")


## How wet the water he is in makes him: [most, how high, a second].
static func from_water(state: int, deep: bool) -> Array:
	match state:
		Wading.SWIMMING:
			return [1.0, ALL, 0.9 if deep else 0.55]
	return [0.0, 0.0, 0.0]


## How wet rain can make him: light rain (0.35) about two thirds, pouring rain all through.
static func from_rain(rain: float) -> float:
	return clampf(0.40 + 0.65 * rain, 0.0, 1.0) if rain > 0.02 else 0.0


## x his speed on foot: wet clothes are heavy.
func speed_scale() -> float:
	return 1.0 - (1.0 - Rivers.rules.soaked_speed) * smoothstep(0.1, 1.0, amount)


func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_feel(0.5 - _look)
		_look = randf_range(0.45, 0.55)
	var got := from_water(player.wading.state if player.boat == null and not player.remote_boat else Wading.DRY, player.wading.deep)
	if float(got[2]) > 0.0:
		var high: float = got[1] if player.mount == null else 0.0
		if high > 0.0:
			line = maxf(line, move_toward(line, high, delta * 60.0))
			amount = maxf(amount, minf(amount + float(got[2]) * delta, got[0]))
	elif _rained > 0.0:
		var most := from_rain(_rained)
		if amount < most:
			amount = minf(amount + delta * maxf(_rained, 0.25) / Rivers.rules.rain_soaks, most)
		line = move_toward(line, ALL, delta * ALL * maxf(_rained, 0.25) / Rivers.rules.rain_soaks * 1.4) # (from the shoulders down it all runs together soon)
	elif amount > 0.0:
		amount = maxf(amount - delta * maxf(_dry * wind, 6.0 if _by_fire else 0.0) * Rivers.rules.drying, 0.0)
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
func _feel(seconds: float) -> void:
	var tree := get_tree()
	var at := player.global_position
	# running x2.5, a gallop or the griffin up to x5; standing and walking x1 (from where he is: other players only send that)
	var speed := at.distance_to(_was) / maxf(seconds, 0.05) if _was != Vector2.INF else 0.0
	_was = at
	wind = clampf(1.0 + (speed / player.max_speed - 1.1) * 3.0, 1.0, 5.0) if speed < 1000.0 else 1.0
	var weather := tree.get_first_node_in_group(&"weather") as Weather
	var roof := Home.sheltered(tree, at)
	_rained = weather.rain if weather and not roof and not player.is_flying() else 0.0
	_dry = 1.6 if roof else 1.0
	var seasons := Seasons.of(tree)
	if seasons:
		_dry *= {&"summer": 1.6, &"winter": 0.6, &"long_dusk": 0.7}.get(seasons.season, 1.0)
	_by_fire = false
	for fire: Node in tree.get_nodes_in_group(&"rest_point"):
		if (fire as Node2D).global_position.distance_to(at) < 70.0 and (not fire.has_method(&"is_lit") or bool(fire.call(&"is_lit"))):
			_by_fire = true


func _show() -> void:
	var under := player.wading.waterline()
	var on := amount > 0.03 or under > 0.0
	if not on and not _shown or not player.visible:
		return
	_shown = on
	if on:
		_mat.set_shader_parameter(&"water", under)
		_mat.set_shader_parameter(&"through", 0.0 if player.wading.is_low() else 0.38)
		_mat.set_shader_parameter(&"half_wide", 11.0 if player.wading.is_low() else 9.0)
		_mat.set_shader_parameter(&"wet", minf(amount * 1.15, 1.0))
		_mat.set_shader_parameter(&"line", line)
	var living := LivingArmor.of(player)
	if living:
		living.soak(_mat, on)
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
