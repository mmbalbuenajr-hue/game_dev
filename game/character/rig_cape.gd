class_name RigCape
extends Node
## The cape a chest piece brings (data/rig/<set>.json "cape"; docs/character.md): a piece like the others on CharacterRig's fine picture, five sides in a
## row (assets/art/rig/<set>/cape_fine.png), hung from his neck, behind him or over his back under arms, shoulders and helm. The cloth is drawn
## after him by a soft spring (`_pull`), so it lags, swings through a little and comes to rest (rig_cape.gdshader). Its speed is taken from
## where he is *drawn*: his physics position stands still between two steps on a fast screen, which made it shake.
## RigCape.dress(player, rig) puts it on or off; of(player) = it, or null.

const SIDES := {"south": 0, "south_east": 1, "east": 2, "north_east": 3, "north": 4, "north_west": 3, "west": 2, "south_west": 1}
const FINE := 6.0
const STIFF := 46.0 ## the spring: how hard it is drawn to where it wants to be, and how soon it is calm
const CALM := 9.5

var player: Player
var rig: CharacterRig
var cloth := ShaderMaterial.new()
var from: String = "" ## the set it is from
var piece: Sprite2D
var _pull := Vector2.ZERO
var _speed := Vector2.ZERO # of the hem
var _go := Vector2.ZERO # his own, smoothed
var _time: float = randf() * 50.0
var _was := Vector2.INF
var _small: Texture2D # for screens
var _data: Dictionary


static func of(who: Player) -> RigCape:
	return who.get_node_or_null(^"RigCape") as RigCape


static func dress(who: Player, on_rig: CharacterRig) -> void:
	var set_: String = on_rig.worn[ItemData.Slot.CHEST]
	var data: Dictionary = on_rig._book(set_).get("cape", {})
	var on := of(who)
	if on and (on.from != set_ or on.rig != on_rig):
		on.name = "OldCape"
		on.piece.queue_free()
		on.queue_free()
		on = null
	if on == null and not data.is_empty():
		on = RigCape.new()
		on.name = "RigCape"
		on.player = who
		on.rig = on_rig
		on.from = set_
		on._data = data
		who.add_child(on)


func _ready() -> void:
	process_priority = 2 # after the pieces have moved (CharacterRig)
	_small = load(_data["picture"])
	cloth.shader = preload("res://game/character/rig_cape.gdshader")
	cloth.set_shader_parameter(&"storm", float(_data["storm"]))
	cloth.set_shader_parameter(&"top", float(_data["top"]) * FINE)
	cloth.set_shader_parameter(&"drop", float(_data["long"]) * FINE)
	cloth.set_shader_parameter(&"soft", 0.0 if _data.get("stiff", false) else 1.0)
	piece = Sprite2D.new()
	piece.name = "cape"
	piece.texture = load("res://assets/art/rig/%s/cape_fine.png" % from)
	piece.hframes = 5
	piece.centered = false
	piece.offset = -Vector2(20, _data["at"][1]) * FINE
	piece.material = cloth
	rig._inner.add_child(piece)


func _process(delta: float) -> void:
	var on := player.is_visible_in_tree() and not player.is_swimming() and player.rest.kind != RestPose.Kind.LIE
	piece.visible = on
	if not on:
		_was = Vector2.INF
		return
	delta = clampf(delta, 0.001, 0.05)
	var at := player.drawn_ground()
	var speed := (at - _was) / delta if _was != Vector2.INF else Vector2.ZERO
	_was = at
	if speed.length() > 900.0:
		speed = Vector2.ZERO
	_go = _go.lerp(speed, 1.0 - exp(-delta * 14.0))
	var wind := 0.0
	var weather := get_tree().get_first_node_in_group(&"weather") as Weather
	if weather and not Home.sheltered(get_tree(), at):
		wind = weather.wind
	# aside against the way he goes; going up the screen it is drawn down, coming toward us it is lifted
	var to := Vector2(-_go.x * 0.030 + wind * 1.6, minf(-absf(_go.x) * 0.014 - _go.y * 0.012, 0.8)).clamp(Vector2(-4.6, -3.2), Vector2(4.6, 0.8))
	_speed += ((to - _pull) * STIFF - _speed * CALM) * delta
	_pull += _speed * delta
	var stir := clampf(_go.length() / 150.0 + absf(wind) * 0.4, 0.1, 1.0)
	_time += delta * (1.0 + 1.6 * stir)
	var facing := SkeletonRig.facing_of(String(player.sprite.animation))
	var flip := facing.ends_with("west")
	var away := facing.begins_with("north")
	cloth.set_shader_parameter(&"time", _time)
	cloth.set_shader_parameter(&"stir", stir)
	cloth.set_shader_parameter(&"pull", _pull * Vector2(-1.0 if flip else 1.0, 1.0))
	piece.frame = SIDES.get(facing, 0)
	piece.z_index = 16 if away else -45 # over his back (arms and shoulders lie on the helm's half then), or behind all of him
	var neck := rig.neck() + Vector2(0, 1.0 if player.rest.kind == RestPose.Kind.SIT else -1.0)
	piece.transform = Transform2D(0.0, (CharacterRig.ORIGIN + neck) * FINE) * Transform2D().scaled(Vector2(-1.0 if flip else 1.0, 1.0))


## In the bag's picture of him, behind his body.
func portrait(on: CanvasItem, neck: Vector2, size: float) -> void:
	var cell := Vector2(_data["cell"][0], _data["cell"][1])
	on.draw_texture_rect_region(_small, Rect2(neck - Vector2(_data["at"][0], _data["at"][1]) * size, cell * size), Rect2(Vector2.ZERO, cell))
