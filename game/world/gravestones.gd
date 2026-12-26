class_name Gravestones
extends Node
## A gravestone stands where he fell (and where other players fell, in co-op): his name and the day show
## when he comes near. The last `keep` are kept, and saved. Group: gravestones. Made by Main.

const ART := "res://assets/art/environment/graves/grave_%d.png"
const KINDS := 4
const FONT := preload("res://assets/fonts/grenze_gotisch.woff2")

@export var keep: int = 8

var graves: Array[Dictionary] = [] # {"at", "name", "day", "kind", "node"}

var _player: Player


func _ready() -> void:
	add_to_group(&"gravestones")
	_bind.call_deferred()


func _bind() -> void:
	_player = get_tree().get_first_node_in_group(&"player") as Player
	if _player:
		_player.knocked_out.connect(_on_knocked_out)


func _on_knocked_out() -> void:
	var at := _dry_spot(_player.global_position)
	var day := int(get_node(^"/root/GameClock").get(&"day"))
	var who := Coop.me.my_name if Coop.me else "HUNTER"
	raise(at, who, day)
	Coop.tell(&"grave", [at, who, day])


## Fell from the boat: the nearest bank.
func _dry_spot(at: Vector2) -> Vector2:
	var spawner := get_tree().get_first_node_in_group(&"critter_spawner") as CritterSpawner
	if spawner == null or not spawner.is_water(at):
		return at
	for r in range(16, 400, 16):
		for k in 16:
			var spot := at + Vector2.RIGHT.rotated(TAU * k / 16.0) * r
			if not spawner.is_water(spot) and spawner.is_free(spot):
				return spot
	return at


## A gravestone rises there.
func raise(at: Vector2, who: String, day: int, kind: int = -1, animate: bool = true) -> void:
	if kind < 0:
		kind = absi(hash(at.round())) % KINDS
	var node := Node2D.new()
	node.name = "Gravestone"
	node.position = at.round()
	var s := Sprite2D.new()
	s.texture = load(ART % (kind % KINDS))
	s.centered = false
	s.offset = Vector2(-roundf(s.texture.get_width() / 2.0), -s.texture.get_height() + 2)
	node.add_child(s)
	_player.get_parent().add_child(node)
	var grave := {"at": at, "name": who, "day": day, "kind": kind, "node": node}
	graves.append(grave)
	var pen: Array = [null]
	pen[0] = WorldHint.attach(node, func() -> void: _draw_epitaph(pen[0], grave))
	if animate: # after he has faded away
		s.scale = Vector2(1.0, 0.0)
		var t := s.create_tween()
		t.tween_interval(0.9)
		t.tween_property(s, ^"scale", Vector2(1.0, 1.1), 0.35).set_ease(Tween.EASE_OUT)
		t.tween_property(s, ^"scale", Vector2.ONE, 0.1)
	while graves.size() > keep:
		(graves.pop_front()["node"] as Node2D).queue_free()


func _process(_delta: float) -> void:
	if _player == null:
		return
	for g in graves:
		var node := g["node"] as Node2D
		var near := node.global_position.distance_to(_player.global_position) < 26.0 and not _player.is_knocked_out()
		if near != bool(g.get("near", false)):
			g["near"] = near
			(node.get_node(^"HintLayer/Hint") as Node2D).queue_redraw()


func _draw_epitaph(pen: Node2D, grave: Dictionary) -> void:
	if not bool(grave.get("near", false)):
		return
	var y := -42.0
	for line: String in [String(grave["name"]), "Day %d" % int(grave["day"])]:
		var w := FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		var at := Vector2(-w / 2.0, y).round()
		pen.draw_string_outline(FONT, at, line, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color(0, 0, 0, 0.8))
		pen.draw_string(FONT, at, line, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("caa982") if y > -42.0 else Color("efdcb6"))
		y += 9.0


# ---------------------------------------------------------------- saving (SaveGame)

func save_state() -> Dictionary:
	return {"graves": graves.map(func(g: Dictionary) -> Array: return [g["at"], g["name"], g["day"], g["kind"]])}


func load_state(state: Dictionary) -> void:
	for g in graves:
		(g["node"] as Node2D).queue_free()
	graves.clear()
	for g: Array in state.get("graves", []):
		raise(g[0], String(g[1]), int(g[2]), int(g[3]), false)
