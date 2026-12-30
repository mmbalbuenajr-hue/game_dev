class_name RigCape
extends Node
## The cape a chest piece brings (data/rig/<set>.json "cape": its picture, five sides in a row; docs/character.md): cloth moved row by row
## (storm_cape.gdshader), late behind him, and by the wind. It hangs from his neck on the shared skeleton: behind him, or over his
## back under arms, shoulders and helm. RigCape.dress(player, rig) puts it on or off; of(player) = it, or null.

const SIDES := {"south": 0, "south_east": 1, "east": 2, "north_east": 3, "north": 4, "north_west": 3, "west": 2, "south_west": 1}

var player: Player
var cloth := ShaderMaterial.new()
var from: String = "" ## the set it is from
var _back: Sprite2D
var _front: Sprite2D
var _pull := Vector2.ZERO
var _was := Vector2.INF
var _data: Dictionary


static func of(who: Player) -> RigCape:
	return who.get_node_or_null(^"RigCape") as RigCape


static func dress(who: Player, rig: CharacterRig) -> void:
	var set_: String = rig.worn[ItemData.Slot.CHEST]
	var data: Dictionary = rig._book(set_).get("cape", {})
	var on := of(who)
	if on and on.from != set_:
		on.name = "OldCape"
		on._back.queue_free()
		on._front.queue_free()
		on.queue_free()
		on = null
	if on == null and not data.is_empty():
		on = RigCape.new()
		on.name = "RigCape"
		on.player = who
		on.from = set_
		on._data = data
		who.add_child(on)


func _ready() -> void:
	process_priority = 2 # after the pieces have moved (CharacterRig)
	cloth.shader = preload("res://game/items/storm_cape.gdshader")
	cloth.set_shader_parameter(&"shift", randf() * 50.0)
	cloth.set_shader_parameter(&"cell", Vector2(_data["cell"][0], _data["cell"][1]))
	cloth.set_shader_parameter(&"top", float(_data["top"]))
	cloth.set_shader_parameter(&"drop", float(_data["long"]))
	cloth.set_shader_parameter(&"storm", float(_data["storm"]))
	cloth.set_shader_parameter(&"soft", 0.0 if _data.get("stiff", false) else 1.0)
	_back = _hang(player.get_node(^"BehindBody"), 0)
	_front = _hang(player, player.get_node(^"HeadLayer").get_index())


func _hang(parent: Node, at: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.name = "Cape"
	s.texture = load(_data["picture"])
	s.hframes = 5
	s.centered = false
	s.offset = -Vector2(_data["at"][0], _data["at"][1])
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.material = cloth
	s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	s.visible = false
	parent.add_child(s)
	s.set_instance_shader_parameter(&"fine", 1.0)
	parent.move_child(s, at)
	return s


func _process(delta: float) -> void:
	var at := player.global_position
	var speed := (at - _was) / maxf(delta, 0.001) if _was != Vector2.INF else Vector2.ZERO
	_was = at
	if speed.length() > 900.0:
		speed = Vector2.ZERO
	var on := player.is_visible_in_tree() and not player.is_swimming() and player.rest.kind != RestPose.Kind.LIE
	var away := String(player.facing).begins_with("north")
	_back.visible = on and not away
	_front.visible = on and away
	if not on:
		return
	var wind := 0.0
	var weather := get_tree().get_first_node_in_group(&"weather") as Weather
	if weather and not Home.sheltered(get_tree(), at):
		wind = weather.wind
	var to := Vector2(-speed.x * 0.085 + wind * 5.0, minf(-absf(speed.x) * 0.045 - speed.y * 0.05, 3.0))
	if _data.get("stiff", false): # (a shell, iron: it doesn't wave)
		to = Vector2.ZERO
	_pull = _pull.lerp(to.clampf(-14.0, 14.0), 1.0 - exp(-delta * 6.0))
	var flip := String(player.facing).ends_with("west")
	cloth.set_shader_parameter(&"stir", 0.0 if _data.get("stiff", false) else clampf(speed.length() / 130.0 + wind * 0.35, 0.12, 1.0))
	cloth.set_shader_parameter(&"pull", _pull * Vector2(-1.0 if flip else 1.0, 1.0))
	var cape := _front if away else _back
	cape.frame = SIDES.get(String(player.facing), 0)
	cape.flip_h = flip
	var neck := (player.rig.joint(&"shoulder_r") + player.rig.joint(&"shoulder_l")) / 2.0
	var base := (player.get_node(^"Sprite") as Node2D).position if away else Vector2.ZERO
	cape.position = (base + neck + Vector2(0, 1.4 if player.rest.kind == RestPose.Kind.SIT else -0.6)).round()


## In the bag's picture of him, behind his body.
func portrait(on: CanvasItem, neck: Vector2, size: float) -> void:
	var cell := Vector2(_data["cell"][0], _data["cell"][1])
	on.draw_texture_rect_region(_back.texture, Rect2(neck - Vector2(_data["at"][0], _data["at"][1]) * size, cell * size), Rect2(Vector2.ZERO, cell))


## Soaking's water and wet.
func soak(wet: ShaderMaterial, on: bool) -> void:
	for what: StringName in [&"water", &"through", &"half_wide", &"wet", &"line"]:
		cloth.set_shader_parameter(what, wet.get_shader_parameter(what) if on else 0.0)
