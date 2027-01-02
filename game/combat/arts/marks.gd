class_name Marks
extends Node2D
## The marks a hunter's blows leave on his foes (WeaponClass.marks: so many at most): thin cuts that glow over a foe's head until something sets them off (Last Breath) or
## they close. Each hunter has his own, counted and drawn on his own PC only; nobody else needs them.

const LASTS := 9.0

var knight: Player
var _on: Dictionary = {} ## Monster -> [how many, s left, s since the last one came]


static func of(who: Player) -> Marks:
	if who.marks == null or not is_instance_valid(who.marks):
		who.marks = Marks.new()
		who.marks.knight = who
		who.marks.name = "Marks"
		who.get_parent().add_child(who.marks)
	return who.marks


static func leave(who: Player, m: Monster, attack: AttackData) -> void:
	var wc := who.weapon_class()
	if wc and wc.marks > 0 and attack.leaves > 0:
		of(who).add(m, attack.leaves)


func _ready() -> void:
	z_index = 3
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func most() -> int:
	var wc := knight.weapon_class()
	return wc.marks if wc else 0


func add(m: Monster, many: int = 1) -> void:
	if m.state == Monster.State.DEAD:
		return
	var had: int = _on[m][0] if _on.has(m) else 0
	_on[m] = [mini(had + many, most()), LASTS, 0.0]


func count(m: Monster) -> int:
	return int(_on[m][0]) if _on.has(m) else 0


func take(m: Monster) -> int:
	var n := count(m)
	_on.erase(m)
	return n


## Everybody that carries one, within `far` px of `at`.
func all(at: Vector2, far: float) -> Array[Monster]:
	var out: Array[Monster] = []
	for m: Variant in _on:
		if is_instance_valid(m) and (m as Monster).state != Monster.State.DEAD and (m as Monster).global_position.distance_to(at) <= far:
			out.append(m)
	return out


func _process(delta: float) -> void:
	if _on.is_empty():
		return
	for m: Variant in _on.keys():
		if not is_instance_valid(m) or (m as Monster).state == Monster.State.DEAD:
			_on.erase(m)
			continue
		_on[m][1] = float(_on[m][1]) - delta
		_on[m][2] = float(_on[m][2]) + delta
		if float(_on[m][1]) <= 0.0:
			_on.erase(m)
	queue_redraw()


func _draw() -> void:
	var tone := Elements.color(knight.sword_element()) if knight.sword_element() != &"" else Color("e8edf6")
	var full := most()
	for m: Variant in _on:
		if not is_instance_valid(m) or not (m as Monster).visible:
			continue
		var n: int = _on[m][0]
		var left: float = _on[m][1]
		var fresh: float = _on[m][2]
		var box := (m as Monster).hurt_box()
		var at := Vector2(box.get_center().x, box.position.y - 9.0) - global_position
		var a := minf(left / 1.2, 1.0)
		if n >= full: # full: they tremble
			a *= 0.8 + 0.2 * sin(fresh * 22.0)
		for i in n: # a short slanting cut each
			var x := (i - (n - 1) / 2.0) * 3.0
			var new := i == n - 1 and fresh < 0.12
			for y in range(-2, 3):
				var p := (at + Vector2(x - y * 0.5, y)).round()
				draw_rect(Rect2(p + Vector2(1, 1), Vector2.ONE), Color(0.05, 0.02, 0.04, 0.6 * a))
				draw_rect(Rect2(p, Vector2.ONE), Color(Color.WHITE if new or absi(y) < 1 or n >= full else tone, a))
