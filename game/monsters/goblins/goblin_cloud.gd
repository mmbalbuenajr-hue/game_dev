class_name GoblinCloud
extends Node2D
## Something foul (or cold, or burning) that stays on the ground for a while: whoever stands in it suffers. A faint uneven patch and particles rising from it,
## never so thick that anybody disappears in it. Everybody hurts only his own knight (the host tells the mates that it is there: GoblinFx `cloud`).

const SQUASH := 0.6
const EVERY := 0.5

var wide: float = 30.0
var left: float = 4.0
var harm: float = 3.0 ## a second
var tone: StringName = &"venom"
var by: Monster
var _t: float = 0.0
var _tick: float = 0.35 ## (a moment to step out of it)
var _rim := PackedFloat32Array()


static func lay(world: Node, at: Vector2, r: float, seconds: float, damage: float, tone_: StringName, who: Monster) -> void:
	var c := show_one(world, at, r, seconds, tone_)
	c.harm = damage
	c.by = who
	GoblinFx._tell(&"cloud", [at, r, seconds, tone_])


static func show_one(world: Node, at: Vector2, r: float, seconds: float, tone_: StringName) -> GoblinCloud:
	var c := GoblinCloud.new()
	c.wide = r
	c.left = seconds
	c.tone = tone_
	c.harm = 0.0
	var dice := RandomNumberGenerator.new()
	dice.randomize()
	var a := dice.randf() * TAU
	for i in 40:
		c._rim.append(0.88 + 0.10 * sin(i / 40.0 * TAU * 3.0 + a) + 0.06 * sin(i / 40.0 * TAU * 7.0 + a * 2.0))
	var low := world.get_tree().get_first_node_in_group(&"farm_land") as Node
	var under := low.get_parent() if low and low.get_parent() else world
	under.add_child(c)
	if low and low.get_parent():
		under.move_child(c, low.get_index() + 1)
	c.global_position = at.round()
	Bits.of(world).source(GoblinFx.bits(tone_), at, r * 0.75, seconds * 0.85, 0.55)
	GoblinFx.sound(world, &"goblin_fire", at, 0.7)
	return c


func _process(delta: float) -> void:
	_t += delta
	left -= delta
	if left <= 0.0:
		queue_free()
		return
	queue_redraw()
	if harm <= 0.0:
		return
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = EVERY
	for p in Coop.players(get_tree()):
		var d := p.global_position - global_position
		if Vector2(d.x, d.y / SQUASH).length() < wide * 0.95 and p.lift <= Monster.CLIMB and not p.is_flying() and not p.is_knocked_out():
			p.take_hit(harm * EVERY, p.global_position + Vector2(0, 3), by if is_instance_valid(by) else null)


func _draw() -> void:
	var k := smoothstep(0.0, 0.3, _t) * smoothstep(0.0, 0.7, left)
	var c := GoblinFx.tone(tone)
	for ring: Array in [[1.0, 0.10], [0.8, 0.09], [0.55, 0.08]]:
		var r := wide * float(ring[0]) * (0.96 + 0.04 * sin(_t * 2.1 + float(ring[0]) * 9.0))
		for y in range(-int(r * SQUASH), int(r * SQUASH) + 1):
			var up := y / (r * SQUASH)
			var half := r * sqrt(maxf(1.0 - up * up, 0.0))
			var a := roundf(half * _rim[posmod(int((asin(clampf(up, -1, 1)) / TAU) * 40.0), 40)])
			var b := roundf(half * _rim[posmod(int((0.5 - asin(clampf(up, -1, 1)) / TAU) * 40.0), 40)])
			draw_rect(Rect2(-b, y, a + b, 1), Color(c, float(ring[1]) * k))
