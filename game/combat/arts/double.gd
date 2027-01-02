class_name Double
extends Node2D
## Another one of a hunter: his own pieces and weapons, tinted. `live`: it moves as he moves (Three of Me, and himself while he rolls head over heels: `turn`);
## otherwise it stands as he stood when it was made (the shadow he leaves behind).

const MIDDLE := Vector2(0, -12)

var knight: Player
var live: bool = false
var turn: float = 0.0 ## round his middle
var off := Vector2.ZERO ## from him, when live
var _body: Array[Sprite2D] = []
var _held: Array[Sprite2D] = []
var _turner := Node2D.new()


static func make(who: Player, moves: bool, tint: Color) -> Double:
	var d := Double.new()
	d.knight = who
	d.live = moves
	d.modulate = tint
	d.process_priority = 5 # after he and his weapons have moved
	who.get_parent().add_child(d)
	d.global_position = who.drawn_position() if moves else who.global_position
	return d


func _ready() -> void:
	name = "Double"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_turner.position = MIDDLE
	add_child(_turner)
	for i in 2: # the off hand's and the main hand's, each behind or before him
		var h := Sprite2D.new()
		_held.append(h)
	_turner.add_child(_held[1])
	var rig := CharacterRig.of(knight)
	if rig:
		var picture: Texture2D = rig._outer.get_texture()
		if not live:
			var now := picture.get_image()
			picture = ImageTexture.create_from_image(now) if now and not now.is_empty() else null
		if picture:
			for i in 2:
				var s := Sprite2D.new()
				s.texture = picture
				s.region_enabled = true
				s.region_rect = Rect2(0, i * CharacterRig.FRAME * CharacterRig.OUTER, CharacterRig.FRAME * CharacterRig.OUTER, CharacterRig.FRAME * CharacterRig.OUTER)
				s.scale = Vector2.ONE / CharacterRig.OUTER
				s.centered = false
				s.position = -CharacterRig.ORIGIN - MIDDLE
				_turner.add_child(s)
				_body.append(s)
	_turner.add_child(_held[0])
	_copy()


func _copy() -> void:
	var of := [knight.rig.main_hand, knight.rig.off_hand]
	var from := knight.global_transform.affine_inverse()
	for i in 2:
		var h := of[i] as Sprite2D
		var to := _held[i]
		to.texture = h.texture
		to.visible = h.texture != null
		if h.texture == null:
			continue
		to.centered = h.centered
		to.offset = h.offset
		to.flip_h = h.flip_h
		to.flip_v = h.flip_v
		to.transform = from * h.global_transform
		to.position -= MIDDLE


func _process(_delta: float) -> void:
	if live and is_instance_valid(knight):
		global_position = knight.drawn_position() + off
		_copy()
	_turner.rotation = turn


func go(seconds: float) -> void:
	var t := create_tween()
	t.tween_property(self, ^"modulate:a", 0.0, seconds)
	t.tween_callback(queue_free)
