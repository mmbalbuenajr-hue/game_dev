class_name Breeze
extends Node
## Tells every wild plant (sway.gdshader, tall_grass.gdshader) how the wind blows and who walks near: up to eight people, beasts
## and monsters round the view, except the player himself (he bends plants through PlantReactor and TallGrass). Made by the forest's map.
## Shader globals (project settings): wind_blow, stir_0 .. stir_7.

const MOST := 8
const LOOK := 0.3 ## s between two looks at who is near
const REACH := 420.0
## group -> how wide a swath they cut, px
const WHO := {&"player": 14.0, &"townsfolk": 13.0, &"monster": 14.0, &"farm_animal": 13.0, &"mounts": 20.0, &"critter": 7.0, &"wild_beast": 12.0}

var blow: float = 0.12
var near: Array[Dictionary] = [] # {"node", "wide", "was", "fast"}

var _left: float = 0.0


## The wind now: 0.12 on a still day to 1 in a storm.
static func strength_of(weather: Weather) -> float:
	return 0.12 + (maxf(weather.wind, weather.rain * 0.5) * 0.88 if weather else 0.0)


func _ready() -> void:
	name = "Breeze"


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set(&"wind_blow", 0.12)
	for i in MOST:
		RenderingServer.global_shader_parameter_set(StringName("stir_%d" % i), Vector4.ZERO)


func _process(delta: float) -> void:
	blow = move_toward(blow, strength_of(get_tree().get_first_node_in_group(&"weather") as Weather), delta * 0.4)
	RenderingServer.global_shader_parameter_set(&"wind_blow", blow)
	_left -= delta
	if _left <= 0.0:
		_left = LOOK
		look()
	for i in MOST:
		var v := Vector4.ZERO
		if i < near.size() and is_instance_valid(near[i]["node"]):
			var one := near[i]
			var at := (one["node"] as Node2D).global_position
			var pace := clampf(at.distance_to(one["was"]) / maxf(delta, 0.001) / 90.0, 0.0, 1.0)
			one["fast"] = lerpf(one["fast"], pace, 1.0 - exp(-6.0 * delta))
			one["was"] = at
			v = Vector4(at.x, at.y, one["fast"], one["wide"])
		RenderingServer.global_shader_parameter_set(StringName("stir_%d" % i), v)


## Who is nearest to the middle of the view.
func look() -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return
	var mid := camera.get_screen_center_position()
	var old: Dictionary = {}
	for one in near:
		if is_instance_valid(one["node"]):
			old[one["node"]] = one
	var found: Array[Dictionary] = []
	for group: StringName in WHO:
		for n in get_tree().get_nodes_in_group(group):
			var node := n as Node2D
			if node == null or not node.is_visible_in_tree() or node.global_position.distance_squared_to(mid) > REACH * REACH:
				continue
			var him := node as Player
			if him and (him.is_flying() or him.is_in_group(&"player") and him == get_tree().get_first_node_in_group(&"player")):
				continue
			var one: Dictionary = old.get(node, {"node": node, "wide": WHO[group], "was": node.global_position, "fast": 0.0})
			one["far"] = node.global_position.distance_squared_to(mid)
			found.append(one)
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["far"] < b["far"])
	found.resize(mini(found.size(), MOST))
	near = found
