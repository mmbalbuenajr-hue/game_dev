class_name IronBulwark
extends SkillFx
## Iron Bulwark (key 7, docs/combat.md): what is seen as he takes it on: the stamp throws a ring of dust, rings of steel (or of his element) run out from
## him, and for a moment a great pale shield stands before him. What it does is a boon (AttackData.gives, Player.boons), and how that looks as long as
## it lasts is BoonAura's.

const STAMP := 4


static func start(p: Player, a: AttackData) -> SkillFx:
	return IronBulwark.new().begin(p, a)


func _at_frame(f: int) -> void:
	match f:
		1:
			dust(global_position - aim * 6.0, 3, 6.0, -aim)
		3: # it comes to him out of the air
			for i in 8:
				var a := Vector2.from_angle(TAU * i / 8.0)
				fx().gust(global_position + Vector2(a.x, a.y * SQUASH) * 24.0, 8.0, -a * 75.0, 0.22, 9.0)
				if element != &"":
					fx().puff(element, global_position + Vector2(a.x, a.y * SQUASH) * 20.0, 6.0, -a, 0.5, 1.0)
		STAMP:
			_stamp()


func _stamp() -> void:
	sound(&"bulwark", -1.0)
	element_sound(-11.0)
	knight.shake_camera(1.8)
	dust(global_position + aim * 5.0, 14, 17.0)
	wave(position, 8.0, 34.0, 0.38, 9.0)
	wave(position, 6.0, 44.0, 0.52, 5.0, 9.0, 0.07, &"steel")
	for i in 6:
		fx().puff(&"steel", global_position + spot(60.0 * i, 9.0), 10.0, aim.rotated(TAU * i / 6.0), 0.9, 2.0)
	if element != &"":
		for i in 6:
			fx().source(element, (global_position + spot(60.0 * i + 30.0, 17.0)).round(), 2.0, 0.3, 0.45, 0.03)
	if element == &"earth":
		stones(global_position, 12, 0.6)
	shine(Vector2(0, -10), 1.0)
	_great_shield()


## His own shield, large and pale, growing and gone.
func _great_shield() -> void:
	var held := knight.rig.off_hand
	if held == null or held.texture == null:
		return
	for i in 2:
		var g := Sprite2D.new()
		g.texture = held.texture
		g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		var c := Color(1.5, 1.6, 1.8) if element == &"" else Elements.color(element).lightened(0.5) * 1.35
		g.modulate = Color(c.r, c.g, c.b, 0.0)
		g.material = _light_only()
		g.position = Vector2(0, -12) + aim * 7.0
		g.scale = Vector2.ONE * 0.9
		g.z_index = 1
		add_child(g)
		var tw := g.create_tween()
		tw.tween_interval(0.07 * i)
		tw.tween_property(g, "modulate:a", 0.34 - 0.14 * i, 0.05)
		tw.parallel().tween_property(g, "scale", Vector2.ONE * (2.0 + 0.6 * i), 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(g, "modulate:a", 0.0, 0.26)
		tw.tween_callback(g.queue_free)


static func _light_only() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m
