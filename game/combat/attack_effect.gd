class_name AttackEffect
extends Sprite2D
## A hit's flash (the sword's crescent, the shield's shock): plays a frame strip once, turned toward
## the aim, glowing (additive), then frees itself. AttackData.effect names one of EFFECTS.
## Art: tools/make_skill_art.py (assets/art/fx/skills/).

const EFFECTS := {
	&"sword_sweep": {"path": "res://assets/art/fx/skills/sword_sweep.png", "frames": 6, "origin": Vector2(36, 36), "seconds": 0.28},
	&"sword_arc": {"path": "res://assets/art/fx/skills/sword_arc.png", "frames": 6, "origin": Vector2(32, 32), "seconds": 0.26},
	&"shield_impact": {"path": "res://assets/art/fx/skills/shield_impact.png", "frames": 5, "origin": Vector2(8, 20), "seconds": 0.22},
}

var _seconds: float = 0.3
var _time: float = 0.0


## Adds effect `id` to `parent` at `at` (world), pointing along `direction`; flip mirrors it
## (a backhand). Null if there is no such effect.
static func spawn(id: StringName, parent: Node, at: Vector2, direction: Vector2, flip: bool = false) -> AttackEffect:
	if not EFFECTS.has(id) or parent == null:
		return null
	var info: Dictionary = EFFECTS[id]
	var fx := AttackEffect.new()
	fx.texture = load(info["path"])
	fx.hframes = int(info["frames"])
	fx.centered = false
	fx.offset = -info["origin"]
	fx.position = at
	fx.rotation = direction.angle()
	fx.flip_v = flip
	if flip:
		fx.offset.y = -(fx.texture.get_height() - (info["origin"] as Vector2).y)
	fx.z_index = 2
	fx._seconds = float(info["seconds"])
	var glow := CanvasItemMaterial.new()
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	fx.material = glow
	parent.add_child(fx)
	return fx


func _process(delta: float) -> void:
	_time += delta
	var t := _time / _seconds
	if t >= 1.0:
		queue_free()
		return
	frame = mini(int(t * hframes), hframes - 1)
