class_name SpellGround
extends Sprite2D
## What a spell leaves on the ground, under everybody (spell_ground.gdshader): creeping embers, rime, broken plates, a pit, a pool, moss, whirling air,
## running water; a round field or a line that runs ahead. Moves for as long as it lasts, then goes in small holes. Whoever makes one tells it `grown`,
## `left` and `wave` with set_instance_shader_parameter, or `tell`.

const LOOK := preload("res://game/combat/spell_ground.gdshader")

static var _stuff: ShaderMaterial

var _age: float = 0.0


## `long` > 0: a line that far along `aim`; else a field `reach` px wide each way.
static func lay(by: Node2D, element: StringName, at: Vector2, reach: float, aim: Vector2 = Vector2.ZERO, long: float = 0.0) -> SpellGround:
	if _stuff == null:
		_stuff = ShaderMaterial.new()
		_stuff.shader = LOOK
	var g := SpellGround.new()
	g.texture = SpellArc.white()
	g.material = _stuff
	g.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var size := Vector2(1.0, 0.6) * (maxf(reach, long) + 14.0)
	size = size.ceil()
	g.scale = size * 2.0 / 4.0
	var clock := by.get_node_or_null(^"/root/GameClock")
	g.tell(&"dim", lerpf(1.0, 0.5, float(clock.call(&"darkness")) if clock else 0.0))
	g.tell(&"kind", float(maxi(SpellArc.ORDER.find(element), 0)))
	g.tell(&"reach", reach)
	g.tell(&"size", size)
	g.tell(&"long", long)
	g.tell(&"toward", Vector2(aim.x, aim.y / 0.6).angle() if aim != Vector2.ZERO else 0.0)
	g.tell(&"grown", 0.0)
	g.tell(&"seed", randf() * 30.0)
	var low := by.get_tree().get_first_node_in_group(&"farm_land") as Node
	var under := low.get_parent() if low and low.get_parent() else by.get_parent()
	under.add_child(g)
	if low and low.get_parent():
		under.move_child(g, low.get_index() + 1)
	g.global_position = at.round()
	return g


func tell(what: StringName, value: Variant) -> void:
	set_instance_shader_parameter(what, value)


func _process(delta: float) -> void:
	_age += delta
	tell(&"age", _age)
