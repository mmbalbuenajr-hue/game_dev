class_name GoblinBlood
extends Node2D
## A goblin falls: some twenty drops fly the way the blow went, come down and stay as small dark spots for a few seconds. Kept small on purpose (Manny:
## "minimal"). Whole px of the world; one node, drawn anew only while something flies or fades.

const STAYS := 6.0
const FADES := 2.5
const TONES: Array[Color] = [Color("8f1a17"), Color("6e1210"), Color("b02a22"), Color("4c0c0c")]
## What others have in them instead: bones have splinters, spiders something pale green, trees sap, ghosts nothing but light.
const KINDS := {&"blood": TONES, &"bone": [Color("e2d6b4"), Color("c2b48e"), Color("8f8262"), Color("5a5040")], &"rot": [Color("5a5a34"), Color("40452a"), Color("6a4a40"), Color("2c2a20")],
	&"ichor": [Color("b8c85a"), Color("8a9a3c"), Color("d8e08a"), Color("4c5a24")], &"sap": [Color("c88a30"), Color("8a5a24"), Color("6a7a34"), Color("3c2a18")],
	&"light": [Color("d8f0ff"), Color("9cd0f0"), Color("6aa0d0"), Color("a8e0ff")], &"troll": [Color("5a7a34"), Color("3c5a28"), Color("7a9a44"), Color("243818")], &"murk": [Color("3a5a50"), Color("274038"), Color("5a7a5c"), Color("8f2a22")]}
const MOST := 14 ## spots of so many goblins at a time

static var _all: Array[GoblinBlood] = []

var _drops: Array[Array] = [] # [where, speed, height, its speed, size, color, landed]
var _t: float = 0.0
var _flying: bool = true


static func spill(world: Node, at: Vector2, way: Vector2, much: float = 1.0, kind: StringName = &"blood") -> void:
	if world == null or not world.is_inside_tree():
		return
	var b := GoblinBlood.new()
	b.position = at + Vector2(0, -1) # (under the feet of whoever stands there)
	b.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var dice := RandomNumberGenerator.new() # (its own: looks must not touch the game's dice)
	dice.randomize()
	var tones: Array = KINDS.get(kind, TONES)
	for i in int(20 * much):
		var to := way.rotated(dice.randfn(0.0, 0.55)) * dice.randf_range(14.0, 74.0) if i % 4 else Vector2.from_angle(dice.randf() * TAU) * dice.randf_range(8.0, 34.0)
		b._drops.append([Vector2(dice.randf_range(-3, 3), dice.randf_range(-1, 1)), to * Vector2(1.0, 0.65), dice.randf_range(8.0, 15.0) * much, dice.randf_range(12.0, 62.0),
			2 if dice.randf() < 0.4 * much else 1, tones[dice.randi() % tones.size()], false])
	world.add_child(b)
	_all = _all.filter(func(o: Variant) -> bool: return is_instance_valid(o))
	_all.append(b)
	if _all.size() > MOST:
		(_all.pop_front() as GoblinBlood).queue_free()


func _process(delta: float) -> void:
	_t += delta
	if _flying:
		_flying = false
		for d in _drops:
			if d[6]:
				continue
			_flying = true
			d[3] = float(d[3]) - 260.0 * delta
			d[2] = float(d[2]) + float(d[3]) * delta
			d[0] = (d[0] as Vector2) + (d[1] as Vector2) * delta
			if float(d[2]) <= 0.0:
				d[2] = 0.0
				d[6] = true
		queue_redraw()
	elif _t > STAYS:
		modulate.a = 1.0 - (_t - STAYS) / FADES
		if modulate.a <= 0.0:
			queue_free()


func _draw() -> void:
	for d in _drops:
		var at := d[0] as Vector2
		var big := float(d[4])
		var c := d[5] as Color
		if d[6]: # flat on the ground
			draw_rect(Rect2(at.round(), Vector2(big + 1.0, 1.0)), Color(c.darkened(0.25), 0.8))
			if big > 1.0:
				draw_rect(Rect2(at.round() + Vector2(0, 1), Vector2(big, 1.0)), Color(c.darkened(0.35), 0.7))
		else:
			var p := (at - Vector2(0, float(d[2]))).round()
			draw_rect(Rect2(p, Vector2(big, big)), c)
			var tail := ((at - (d[1] as Vector2) * 0.025) - Vector2(0, float(d[2]) - float(d[3]) * 0.025)).round()
			if tail != p:
				draw_rect(Rect2(tail, Vector2.ONE), Color(c, 0.7))
