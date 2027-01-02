class_name Projectile
extends Node2D
## A projectile attack in flight (bows, thrown weapons, spells later): flies along `direction` at the
## attack's projectile_speed up to projectile_range, hits monsters it touches through AttackResolver /
## DamageCalc (each target once), passes through projectile_pierce more of them, then is gone. Solid
## world geometry stops it (a ray each step on the world layer).

const WORLD_MASK := 1

var attack: AttackData
var weapon: ItemData
var source: Node
var direction: Vector2 = Vector2.RIGHT
var offense: int = 0
var precision: int = 0
## Signal-free report for tests and owners: every target hit, in order.
var hits: Array[Monster] = []
var had: Dictionary = {} ## who was struck by any arrow of the same volley (shared)
var more: float = 0.0 ## a share more harm (a boon that was used up on it)
var mute: bool = false ## another player's: only its flight
var pace: float = 1.0
var _shot: ShotFx
var _travelled: float = 0.0
var _pierced: int = 0
var _sprite: Sprite2D


static func launch(parent: Node, at: Vector2, dir: Vector2, attack_data: AttackData, weapon_item: ItemData,
		by: Node, offense_points: int = 0, precision_points: int = 0) -> Projectile:
	var p := Projectile.new()
	p.attack = attack_data
	p.weapon = weapon_item
	p.source = by
	p.direction = dir.normalized()
	p.offense = offense_points
	p.precision = precision_points
	p.position = at
	p.rotation = p.direction.angle()
	parent.add_child(p)
	return p


func _ready() -> void:
	if attack and attack.projectile_texture:
		_sprite = Sprite2D.new()
		_sprite.texture = attack.projectile_texture
		add_child(_sprite)
	if attack and attack.show != &"":
		_shot = ShotFx.put(self)


func _physics_process(delta: float) -> void:
	step(delta)


## Moves it on by `delta` seconds (tests call this directly).
func step(delta: float) -> void:
	if attack == null:
		queue_free()
		return
	var move := attack.projectile_speed * pace * delta
	var next := global_position + direction * move
	if is_inside_tree() and get_world_2d():
		var q := PhysicsRayQueryParameters2D.create(global_position, next, WORLD_MASK)
		if not get_world_2d().direct_space_state.intersect_ray(q).is_empty():
			if _shot:
				_shot.stuck(global_position)
			queue_free()
			return
	global_position = next
	_travelled += move
	for m in AttackResolver.targets(get_tree(), attack, global_position, direction, 4.0):
		if m in hits:
			continue
		hits.append(m)
		if not mute:
			AttackResolver.hit(m, attack, weapon, source, global_position - direction * 8.0, offense, precision, null, {"had": had, "nth": _pierced, "more": more})
			if source is Player:
				(source as Player).shot_hit(attack, m)
		if _shot:
			_shot.struck(m)
		if _pierced >= attack.projectile_pierce:
			queue_free()
			return
		_pierced += 1
	if _travelled >= attack.projectile_range:
		if _shot:
			_shot.spent()
		queue_free()
