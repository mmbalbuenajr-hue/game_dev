class_name KnightFoe
extends Monster
## The other hunter in a duel (KnightDuels), as this PC's blows see him: it stands where his knight stands, unseen, is found by every attack like a monster
## (AttackResolver.foes) and passes what it gets on to his own PC, which decides what comes of it (he may have dodged or raised his shield).
## Not in group `monster`: nobody else minds it.

const BOX := Rect2(-8, -31, 16, 33)

var body: RemotePlayer
var _was: Vector2 = Vector2.INF
var _goes: Vector2 = Vector2.ZERO


static func make(of: RemotePlayer) -> KnightFoe:
	var f := KnightFoe.new()
	f.name = "KnightFoe"
	f.body = of
	f.data = MonsterData.new()
	f.data.id = &"hunter"
	f.data.max_health = 1000.0
	f.data.max_poise = 1000.0
	f.data.armor = 0.0
	f.data.bar_height = 34.0
	f.data.stagger_resistance = 99.0
	return f


func _ready() -> void:
	add_to_group(AttackResolver.KNIGHTS)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	collision_layer = 0
	collision_mask = 0
	health = data.max_health
	poise = data.max_poise
	_cc = CrowdControlRules.Tracker.new(CrowdControlRules.new())
	statuses = StatusEffects.new()
	statuses.name = "Statuses"
	statuses.owner_target = self
	add_child(statuses)
	statuses.effect_added.connect(_on_status)
	statuses.effect_refreshed.connect(_on_status)
	global_position = body.knight.global_position


func _physics_process(delta: float) -> void:
	if is_instance_valid(body):
		if _was != Vector2.INF:
			_goes = _goes.lerp((body.knight.global_position - _was) / maxf(delta, 0.001), 0.25)
		_was = body.knight.global_position
		global_position = body.knight.global_position


func _process(_delta: float) -> void:
	pass


func _draw() -> void:
	pass


func hurt_box() -> Rect2:
	return Rect2(global_position + BOX.position - Vector2(0, body.knight.lift if is_instance_valid(body) else 0.0), BOX.size)


func looks() -> Vector2:
	return Player.facing_vector(body.knight.facing) if is_instance_valid(body) else Vector2.DOWN


func going() -> Vector2:
	return _goes


func defense() -> DamageCalc.Defense:
	var d := DamageCalc.Defense.new()
	d.damage_taken = statuses.modifier(&"damage_taken")
	return d


func receive_hit(hit: DamageCalc.Hit, from: Vector2) -> float:
	var a := hit.attack
	if hit.again:
		KnightDuels.now.strike(hit.health_damage, from, {"crit": hit.crit, "again": true})
		return hit.health_damage
	KnightDuels.now.strike(hit.health_damage, from, {"crit": hit.crit, "stun": a != null and a.crowd_control in [&"stun", &"freeze"], "slow": a != null and a.crowd_control in [&"slow", &"root"],
		"push": a.knockback if a else 0.0, "draw": a.draws if a else 0.0, "much": a.hunters_control if a else 1.0})
	if a and not hit.again:
		var dominant := _dominant_type(hit.by_type)
		for i in a.status_effects.size():
			statuses.apply(a.status_effects[i], a.status_amount(i), hit.source, dominant, hit.health_damage)
	return hit.health_damage


func apply_crowd_control(category: StringName, duration: float, _source: Node = null) -> float:
	KnightDuels.now.strike(0.0, global_position, {"stun": category in [&"stun", &"freeze"], "slow": category in [&"slow", &"root"]})
	return duration


func receive_status_tick(effect: StatusEffectData, by_type: Dictionary, _source: Node) -> void:
	KnightDuels.now.strike(DamageCalc.resolve_tick(by_type, defense(), effect.dot_uses_armor).health_damage, global_position, {"tick": true})


func _on_status(effect: StatusEffectData) -> void:
	super(effect)
	if effect.stat in [&"slow", &"speed"]:
		KnightDuels.now.strike(0.0, global_position, {"slow": true})


func be_marked(effect: StatusEffectData, _push: float, _from: Vector2) -> void:
	if effect:
		statuses.apply(effect)


func hitstop(_seconds: float) -> void:
	pass


func take_poise(_amount: float) -> void:
	pass


## The harm he says it did him, over his head.
func show_harm(amount: float, crit: bool) -> void:
	_spawn_number(amount, crit)
	body.flash = 1.0


func _die() -> void:
	pass
