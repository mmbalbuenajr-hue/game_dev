class_name Townsman
extends Node
## One of the townsfolk on his feet (docs/town.md): through the day he goes where Settlement says (Settlement.role):
## up at dawn, to his work, with his goods to the stores and the market, to the tavern, home to bed. What he makes
## and owns is Settlement's business; this is only the man. Woodcutter and Lamplighter do more of their work for
## real. F: his panel (TownsmanPanel) and a word with him.
##
## His figure is a Player scene without input, bag or physics (Player.remote), group townsfolk. In co-op only the
## host's walk by themselves; the others are told where they are (Settlement).

enum Do { THINK, WALK, WORK, REST, SIT, LIE }

const SPEED := 58.0
const FAR := 760.0 ## px from every player: he isn't drawn

var data: TownsmanData
var person: Settlement.Person
var town: Settlement
var knight: Player
var doing: int = Do.THINK
var role: StringName = &""

var _then: int = Do.THINK ## what he does where he is going
var _aim: Vector2 ## what he is at (he faces it)
var _seat: Array = [] ## [piece, place] he is on his way to
var _path: PackedVector2Array = PackedVector2Array()
var _wait: float = 1.0
var _strokes: int = 0
var _struck: bool = false
var _stops: Array = [] ## places still to go to on this errand
var _gate := Vector2i.MAX ## the gate he opened and shuts behind him
var _lost: int = 0
var _load_sprite: Sprite2D
var _hint: Node2D
var _near: bool = false
var _goal := Vector2.INF
var _from := Vector2.ZERO ## where he stood before he sat or lay down
var _held_id: String = ""
var _heard: float = 0.0 ## a guest is talking to him: he waits (co-op)


func setup(town_: Settlement, person_: Settlement.Person) -> void:
	town = town_
	person = person_
	data = person.data
	name = String(data.id).capitalize()


func _ready() -> void:
	add_to_group(&"item_use_handler")
	var player := get_tree().get_first_node_in_group(&"player") as Player
	knight = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	knight.remote = true
	knight.name = String(data.id).capitalize()
	knight.start_kit = null
	knight.get_node(^"Fishing").free()
	(knight.get_node(^"Camera2D") as Camera2D).enabled = false
	knight.collision_layer = 0
	knight.collision_mask = 0
	knight.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	knight.position = _start_place()
	player.get_parent().add_child(knight)
	knight.remove_from_group(&"remote_player") # not one of the hunters: nothing hunts him
	knight.add_to_group(&"townsfolk")
	for c in data.clothes:
		knight.equipment.equip(c)
	(knight.get_node(^"ChestLayer") as CanvasItem).self_modulate = data.chest_tint
	(knight.get_node(^"LegsLayer") as CanvasItem).self_modulate = data.legs_tint
	(knight.get_node(^"HeadLayer") as CanvasItem).self_modulate = data.hood_tint
	var hair := ShaderMaterial.new()
	hair.shader = preload("res://game/npc/hair.gdshader")
	hair.set_shader_parameter(&"dark", Vector3(data.hair_dark.r, data.hair_dark.g, data.hair_dark.b))
	hair.set_shader_parameter(&"light", Vector3(data.hair_light.r, data.hair_light.g, data.hair_light.b))
	knight.sprite.material = hair
	knight.set_meta(&"hair", hair)
	hold(null)
	_load_sprite = Sprite2D.new()
	_load_sprite.name = "Load"
	_load_sprite.position = Vector2(-8, -14)
	_load_sprite.visible = false
	knight.add_child(_load_sprite)
	_hint = WorldHint.attach(knight, _draw_hint)


func _start_place() -> Vector2:
	var r := TownPlan.rect_of(data.home)
	return Vector2(r.position.x + r.size.x / 2, r.end.y + 1) * 16.0 + Vector2(8, 8)


# ---------------------------------------------------------------- his day

func _process(delta: float) -> void:
	_talk_hint()
	_load_sprite.position.x = {&"west": 8.0, &"north_west": 8.0, &"south_west": 8.0}.get(knight.facing, -8.0)
	knight.visible = Coop.players(get_tree()).any(func(p: Player) -> bool: return p.global_position.distance_to(knight.position) < FAR * CameraZoom.wide())
	if Coop.guest():
		if _goal != Vector2.INF:
			knight.position = knight.position.lerp(_goal, 1.0 - exp(-12.0 * delta))
		return
	if not Settlement.at_work or not town.grid.ready_once:
		return
	var now := town.role(person)
	if now != role:
		role = now
		_stops.clear()
		if doing in [Do.SIT, Do.LIE]:
			_get_up()
		_wait = randf_range(0.0, 3.0) # not everyone at the stroke of the bell
		if doing != Do.WALK or _then in [Do.SIT, Do.LIE]: # (he was on his way to a seat he no longer wants)
			_path = PackedVector2Array()
			stand()
			doing = Do.THINK
		_new_role()
	if town.is_talking(self) or _heard > 0.0: # someone is at his wares
		_heard -= delta
		if knight.rest.kind == RestPose.Kind.NONE:
			stand()
	elif _wait > 0.0:
		_wait -= delta
	else:
		_act(delta)
	_shut_gate()


func _act(delta: float) -> void:
	match doing:
		Do.THINK, Do.REST:
			_think()
		Do.WALK:
			_walk(delta)
		Do.WORK:
			_work()


## A new part of the day begins (for those who do something then).
func _new_role() -> void:
	if role == &"market":
		_stops = town.errands(person)


func _think() -> void:
	match role:
		&"sleep":
			_to_piece(&"sleep", data.home, Do.LIE)
		&"tavern":
			_to_piece(&"sit", &"tavern", Do.SIT)
		&"home":
			_to_piece(&"sit", data.home, Do.SIT)
		&"market":
			if _stops.is_empty():
				_stand_about()
			else:
				var stop: Array = _stops.pop_front()
				carry(stop[1])
				go(stop[0], 30.0, Do.REST)
		_:
			_to_work()


func _to_work() -> void:
	var at := work_place()
	if at == Vector2.INF:
		_stand_about()
		return
	carry(null)
	_strokes = randi_range(4, 9)
	go(at, 27.0 if data.spots.is_empty() else 14.0, Do.WORK, data.work_clip == "tool_chop" and not data.works_at.is_empty())


## Where he works next: one of his pieces, or one of his spots outside.
func work_place() -> Vector2:
	if not data.spots.is_empty():
		return data.spots[randi() % data.spots.size()] * 16.0 + Vector2(8, 8)
	var found := town.pieces_in(data.workplace, data.works_at)
	if found.is_empty():
		return Vector2.INF
	return town.foot_of(found[randi() % found.size()])


## At his work: a few strokes of his tool, or a while bent over it.
func _work() -> void:
	hold(data.tool)
	if data.work_clip == "":
		stand()
		_wait = randf_range(6.0, 14.0)
		doing = Do.THINK
		return
	var s := knight.sprite
	var clip := StringName("%s_%s" % [data.work_clip, knight.facing])
	if s.animation != clip:
		s.play(clip)
		_struck = false
	elif not _struck and s.frame >= int(knight.use_impact_frames.get(StringName(data.work_clip), 3)):
		_struck = true
		if knight.visible:
			knight.play_sound(&"pick_hit" if data.work_clip == "tool_chop" and data.outdoors and data.spots.is_empty() else (&"shield_block" if data.workplace == &"smithy" else &"grass_rustle"))
	elif not s.is_playing():
		_strokes -= 1
		stand()
		_struck = false
		_wait = randf_range(0.25, 0.7)
		if _strokes <= 0:
			doing = Do.THINK
			_wait = randf_range(0.6, 2.5)


## Nothing to do: near the fire on the square, or where he is.
func _stand_about() -> void:
	doing = Do.REST
	hold(null)
	carry(null)
	stand()
	_wait = randf_range(3.0, 7.0)
	if randf() < 0.35:
		go(Vector2(TownPlan.TOWN.position) * 16.0 + Vector2(randf_range(50, 62), randf_range(34, 40)) * 16.0, 60.0, Do.REST)


## To a free bed or seat in that building.
func _to_piece(use: StringName, building: StringName, then: int) -> void:
	carry(null)
	hold(null)
	var seat := town.seat_for(self, use, building)
	if seat.is_empty():
		var r := TownPlan.rect_of(building)
		if TownPlan.building_at(Vector2i((knight.position / 16.0).floor())) != building:
			go(Vector2(r.get_center()) * 16.0, 70.0, Do.REST)
		else:
			doing = Do.REST
			stand()
			_wait = 6.0
		return
	_seat = seat
	go(town.home.place_at(seat[0], seat[1]) + Vector2(0, 6), 40.0, then)


func _sit_down() -> void:
	if _seat.is_empty() or not town.home.pieces.has(_seat[0]) or town.home.sitter(_seat[0], _seat[1]) != null:
		doing = Do.THINK
		_wait = 1.0
		return
	_from = knight.position
	knight.rest.follow([RestPose.Kind.LIE if doing == Do.LIE else RestPose.Kind.SIT, _seat[0], _seat[1]])
	knight.position = town.home.place_at(_seat[0], _seat[1])
	_wait = 1.0


func _get_up() -> void:
	if knight.rest.kind != RestPose.Kind.NONE:
		knight.rest.follow([RestPose.Kind.NONE, Vector3i.MAX, 0])
		knight.sprite.material = knight.get_meta(&"hair")
		if _from != Vector2.ZERO:
			knight.position = _from
	doing = Do.THINK


# ---------------------------------------------------------------- getting there

## Sets off for `to`; when there he does `then`. False when there is no way.
func go(to: Vector2, reach: float, then: int, sides: bool = false) -> bool:
	_path = town.grid.way(knight.position, to, reach, sides)
	if _path.is_empty() and sides:
		_path = town.grid.way(knight.position, to, reach + 8.0)
	if _path.is_empty():
		_lost += 1
		_wait = 1.5
		doing = Do.THINK
		stand()
		if (_lost >= 4 and not knight.visible) or _lost >= 14: # shut in somewhere: he finds his own way, best when nobody looks
			_lost = 0
			knight.position = _start_place()
		return false
	_lost = 0
	_aim = to
	_then = then
	doing = Do.WALK
	if then != Do.WORK:
		hold(null)
	return true


func _walk(delta: float) -> void:
	if _path.is_empty():
		doing = _then
		_struck = false
		if doing in [Do.SIT, Do.LIE]:
			_sit_down()
			return
		face(_aim)
		stand()
		_arrived()
		return
	var next := _path[0]
	var fort := town.fort
	var cell := Fort.cell_at(next)
	if fort and fort.kind_at(cell) == &"gate" and not bool(fort.pieces[cell]["open"]):
		fort.toggle_gate(cell)
		_gate = cell
		_wait = 0.35
		stand()
		return
	var step := next - knight.position
	var far := SPEED * delta
	if step.length() <= far:
		knight.position = next
		_path.remove_at(0)
	else:
		knight.position += step.normalized() * far
	if step.length() > 0.5:
		knight.facing = Player.facing_from(step)
	play("walk")


func _arrived() -> void:
	if role == &"market":
		carry(null)
		_wait = randf_range(1.5, 3.5)


func _shut_gate() -> void:
	if _gate == Vector2i.MAX:
		return
	var fort := town.fort
	if fort == null or fort.kind_at(_gate) != &"gate" or not bool(fort.pieces[_gate]["open"]):
		_gate = Vector2i.MAX
		return
	var at := Fort.cell_center(_gate)
	if at.distance_to(knight.position) < 52.0:
		return
	for who: Player in Coop.players(get_tree()) + town.figures():
		if who.global_position.distance_to(at) < 48.0:
			return # someone else is using it
	fort.toggle_gate(_gate)
	_gate = Vector2i.MAX


# ---------------------------------------------------------------- his figure

func stand() -> void:
	play("idle")


func play(base: String) -> void:
	var clip := StringName("%s_%s" % [base, knight.facing])
	if knight.sprite.animation != clip or not knight.sprite.is_playing():
		knight.sprite.play(clip)


func face(at: Vector2) -> void:
	var to := at - knight.position
	if to.length() > 1.0:
		knight.facing = Player.facing_from(Vector2(to.x, 0) if doing == Do.WORK and data.work_clip == "tool_chop" and not data.works_at.is_empty() and absf(to.x) > 6.0 else to)


func hold(item: ItemData) -> void:
	var slot := knight.inventory.slots[0]
	if slot.item != item:
		slot.item = item
		slot.count = 1 if item else 0
		knight.refresh_held()


## What he carries on his shoulder.
func carry(item: ItemData) -> void:
	_load_sprite.visible = item != null
	_load_sprite.texture = item.icon if item else null
	_held_id = String(item.id) if item else ""


# ---------------------------------------------------------------- a word with him

func _talk_hint() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var near := player != null and not player.is_resting() and not player.on_boards \
		and player.global_position.distance_to(knight.position) < 26.0 and doing != Do.WALK and doing != Do.LIE
	if near != _near:
		_near = near
		_hint.queue_redraw()


func _draw_hint() -> void:
	if _near:
		WorldHint.draw_key(_hint, Vector2(0, -33))


func interact(_at: Vector2) -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.global_position.distance_to(knight.position) > 26.0 or doing == Do.LIE:
		return false
	var nearest := true
	for other in town.men():
		if other != self and other.knight.position.distance_to(player.global_position) < knight.position.distance_to(player.global_position):
			nearest = false
	if not nearest:
		return false
	SpeechBubble.say(knight, words(), 36.0, 2.4)
	town.open_panel(self)
	Coop.ask(&"talk", [data.id])
	return true


func listen() -> void:
	_heard = 12.0


func words() -> String:
	var trouble := town.complaint(person)
	if trouble != "" and randf() < 0.7:
		return trouble
	return data.lines[randi() % data.lines.size()] if not data.lines.is_empty() else "GOOD DAY"


func handle_item_use(_slot: int, _at: Vector2) -> StringName:
	return &""


# ---------------------------------------------------------------- co-op and saving

func tell_state() -> Array:
	var held := knight.inventory.slots[0].item
	return [knight.position.round(), knight.sprite.animation, held.resource_path if held else "", _held_id, knight.rest.state()]


func remote(state: Array) -> void:
	if _goal == Vector2.INF or knight.position.distance_to(state[0]) > 90.0 or state[4][0] != RestPose.Kind.NONE:
		knight.position = state[0]
	_goal = state[0]
	if knight.rest.state() != state[4]:
		knight.rest.follow(state[4])
		if state[4][0] == RestPose.Kind.NONE:
			knight.sprite.material = knight.get_meta(&"hair")
	hold(SaveGame.resource(state[2]) as ItemData if state[2] != "" else null)
	carry(Settlement.item(state[3]) if state[3] != "" else null)
	var clip := StringName(state[1])
	var facing := &""
	for f in Player.FACINGS:
		if String(clip).ends_with("_" + String(f)) and String(f).length() > String(facing).length():
			facing = f
	if facing != &"":
		knight.facing = facing
	if knight.rest.kind == RestPose.Kind.NONE and knight.sprite.sprite_frames.has_animation(clip) and (knight.sprite.animation != clip or not knight.sprite.is_playing()):
		knight.sprite.play(clip)


func save_state() -> Dictionary:
	return {"position": knight.position if knight.rest.kind == RestPose.Kind.NONE else _from}


func load_state(state: Dictionary) -> void:
	_get_up()
	knight.position = state.get("position", knight.position)
	_path = PackedVector2Array()
	role = &""
	doing = Do.THINK
