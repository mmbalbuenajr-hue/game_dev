class_name SkillEffect
extends Sprite2D
## A skill's flash on the hit (the wide slash's crescent, the thrust's streak): plays the frames of
## SkillData.effect once, turned toward where he aimed, glowing (additive), then frees itself.

var _seconds: float = 0.3
var _time: float = 0.0


## Adds the effect of `skill` to `parent` at `at` (world), pointing along `direction`.
static func spawn(skill: SkillData, parent: Node, at: Vector2, direction: Vector2) -> SkillEffect:
	if skill.effect == null or parent == null:
		return null
	var fx := SkillEffect.new()
	fx.texture = skill.effect
	fx.hframes = maxi(skill.effect_frames, 1)
	fx.centered = false
	fx.offset = -skill.effect_origin
	fx.position = at
	fx.rotation = direction.angle()
	fx.z_index = 2 # over him and what he hits
	fx._seconds = maxf(skill.effect_seconds, 0.05)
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
