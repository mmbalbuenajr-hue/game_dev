class_name DamageZone
extends Node2D
## A persistent damaging area (burning ground, a poison cloud, a lingering slash): every zone_tick
## seconds for zone_duration it hits every monster within the attack's reach of its centre, through
## AttackResolver / DamageCalc (poise included, so zones count toward a break; crowd control in them
## still goes through diminishing returns). An AREA attack is the same thing with one tick.

var attack: AttackData
var weapon: ItemData
var source: Node
var offense: int = 0
## Hits dealt so far (for tests and owners).
var hit_count: int = 0
var _left: float = 0.0
var _tick: float = 0.0


static func place(parent: Node, at: Vector2, attack_data: AttackData, weapon_item: ItemData, by: Node,
		offense_points: int = 0) -> DamageZone:
	var z := DamageZone.new()
	z.attack = attack_data
	z.weapon = weapon_item
	z.source = by
	z.offense = offense_points
	z.position = at
	z._left = attack_data.zone_duration if attack_data.delivery == AttackData.Delivery.ZONE else 0.0
	parent.add_child(z)
	z.pulse() # the first hit lands at once
	return z


func _physics_process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		queue_free()
		return
	_tick += delta
	while _tick >= attack.zone_tick:
		_tick -= attack.zone_tick
		pulse()
	queue_redraw()


func pulse() -> void:
	var circle := attack.duplicate() as AttackData
	circle.shape = AttackData.Shape.CIRCLE
	for m in AttackResolver.targets(get_tree(), circle, global_position, Vector2.RIGHT):
		AttackResolver.hit(m, attack, weapon, source, global_position, offense)
		hit_count += 1


func _draw() -> void:
	if attack == null:
		return
	var a := clampf(_left / maxf(attack.zone_duration, 0.01), 0.0, 1.0)
	draw_arc(Vector2.ZERO, attack.reach, 0.0, TAU, 32, Color(1.0, 0.6, 0.3, 0.35 * a), 1.0)
