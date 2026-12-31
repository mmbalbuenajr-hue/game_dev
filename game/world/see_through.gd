class_name SeeThrough
extends Node2D
## Nobody is lost behind the trees: whoever fights (or stalks) near him behind a crown makes that crown see-through (CanopyFader.show_through), and his
## outline is drawn over the leaves, red while he is after somebody, pale while he isn't. Looked for ten times a second, only among monsters in view.
## Drawn over everything standing. Group: see_through; made by Main; everybody sees his own.

const EVERY := 0.1
const HOLD := 0.35 ## s a crown stays thin after the last look
const MOST := 24
const CANOPY := 1 << 9 ## the physics layer of the crowns
const ANGRY := Color(1.0, 0.36, 0.20)
const CALM := Color(0.95, 0.90, 0.72)
const LOOK := preload("res://game/world/see_through.gdshader")

var lost: Dictionary = {} ## Monster -> how strongly its outline shows, 0..1
var _behind: Dictionary = {} # Monster -> true: behind something at the last look
var _look: float = 0.0


static func of(tree: SceneTree) -> SeeThrough:
	return tree.get_first_node_in_group(&"see_through") as SeeThrough


func _init() -> void:
	name = "SeeThrough"
	add_to_group(&"see_through")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _physics_process(delta: float) -> void:
	_look -= delta
	if _look > 0.0:
		return
	_look = EVERY
	_behind.clear()
	var view := (get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()).grow(24.0)
	var space := get_world_2d().direct_space_state
	var ask := PhysicsPointQueryParameters2D.new()
	ask.collision_mask = CANOPY
	ask.collide_with_areas = true
	ask.collide_with_bodies = false
	for n in get_tree().get_nodes_in_group(&"monster"):
		var m := n as Monster
		if m == null or m.state == Monster.State.DEAD or not view.has_point(m.global_position) or not m.is_visible_in_tree():
			continue
		var box := m.hurt_box()
		for at: Vector2 in [box.get_center(), Vector2(box.get_center().x, box.position.y + box.size.y * 0.2), Vector2(box.position.x, box.get_center().y), Vector2(box.end.x, box.get_center().y)]:
			ask.position = at
			for hit in space.intersect_point(ask, 6):
				var crown := hit["collider"] as CanopyFader
				if crown and crown.global_position.y > m.global_position.y + 1.0:
					crown.show_through(HOLD)
					_behind[m] = true
		if _behind.size() >= MOST:
			break


func _process(delta: float) -> void:
	for m: Variant in lost.keys():
		if not is_instance_valid(m) or (m as Monster).state == Monster.State.DEAD:
			lost.erase(m)
	for m: Variant in _behind:
		if is_instance_valid(m) and not lost.has(m):
			lost[m] = 0.0
	for m: Monster in lost.keys():
		lost[m] = move_toward(float(lost[m]), 1.0 if _behind.has(m) else 0.0, delta * 6.0)
		var mark := m.get_node_or_null(^"SeenThrough") as Sprite2D
		if float(lost[m]) <= 0.0:
			lost.erase(m)
			if mark:
				mark.visible = false
			continue
		if mark == null:
			mark = _make()
			m.add_child(mark) # (it moves as smoothly as he does)
		_place(mark, m, lost[m])


func _make() -> Sprite2D:
	var s := Sprite2D.new()
	var look := ShaderMaterial.new()
	look.shader = LOOK
	s.material = look
	s.name = "SeenThrough"
	s.z_index = 20
	return s


func _place(s: Sprite2D, m: Monster, much: float) -> void:
	var from := m._sprite
	var frames := from.sprite_frames
	s.visible = frames != null and frames.has_animation(from.animation) and from.is_visible_in_tree()
	if not s.visible:
		return
	s.texture = frames.get_frame_texture(from.animation, from.frame)
	s.centered = from.centered
	s.offset = from.offset
	s.flip_h = from.flip_h
	s.transform = from.transform
	var angry := m.state == Monster.State.CHASE or m.state == Monster.State.ATTACK
	(s.material as ShaderMaterial).set_shader_parameter(&"tint", Color(ANGRY if angry else CALM, much))
