class_name Woodcutter
extends Node
## Wat, the town's woodcutter (docs/home.md). Group: woodcutter; his figure is in group townsfolk. Made by Main.
##
## He keeps the fires going by himself: he fells trees in the wood outside the walls, burns the logs to charcoal
## in the kiln, takes the charcoal out and goes round every fire in town (the bonfire, the hearth, torches,
## candles, tower lanterns) putting on what is missing, the ones soonest out first. With no charcoal ready he
## feeds a dying fire logs. When all is done, and at night, he stands by the bonfire. F: a word with him.
##
## His figure is a Player scene without input, bag or physics, like another player's (Player.remote). He walks
## on a grid of tiles (AStarGrid2D) kept up to date a few tiles a frame; doors open for him and he opens and
## shuts gates. In co-op only the host's works; the others are told where he is.

const TOWN := Rect2i(136, 86, 36, 36) ## tiles
const FOREST := 26 ## tiles round the town he goes for wood
const SPEED := 58.0
const SCAN := 420 ## tiles looked at a physics frame
const LOGS_CARRIED := 12
const COAL_CARRIED := 8
const NAME := "WAT"

static var at_work: bool = true ## tests may give him the day off

enum Do { THINK, WALK, CHOP, LOAD, FEED, REST }

var knight: Player
var logs: int = 0
var coal: int = 0
var doing: Do = Do.THINK
var fed: int = 0 ## pieces he has put on fires so far
var felled: int = 0

var _then: Do = Do.THINK ## what he does where he is going
var _aim: Node2D ## the tree or fire he is at
var _path: PackedVector2Array = PackedVector2Array()
var _wait: float = 1.0
var _struck: bool = false
var _gate := Vector2i.MAX ## the gate he opened and shuts behind him
var _grid := AStarGrid2D.new()
var _region: Rect2i
var _scan_at: int = 0
var _dirty: bool = true
var _rescan: float = 0.0
var _avoid: Dictionary = {} # instance id of what he can't reach -> until when
var _load_sprite: Sprite2D
var _hint: Node2D
var _near: bool = false
var _tell_left: float = 0.0
var _told: Array = []
var _goal := Vector2.INF
var _fast: float = 0.0


func _ready() -> void:
	name = "Woodcutter"
	add_to_group(&"woodcutter")
	add_to_group(&"item_use_handler")
	var player := get_tree().get_first_node_in_group(&"player") as Player
	knight = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	knight.remote = true
	knight.name = "Wat"
	knight.start_kit = null
	knight.get_node(^"Fishing").free()
	(knight.get_node(^"Camera2D") as Camera2D).enabled = false
	knight.collision_layer = 0
	knight.collision_mask = 0
	knight.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	knight.position = Vector2(162, 114) * 16.0 + Vector2(8, 8)
	player.get_parent().add_child(knight)
	knight.remove_from_group(&"remote_player") # not one of the hunters: nothing hunts him
	knight.add_to_group(&"townsfolk")
	for id: String in ["peasant_hood", "linen_tunic", "patched_trousers"]:
		knight.equipment.equip(load("res://data/items/%s.tres" % id) as ItemData)
	(knight.get_node(^"ChestLayer") as CanvasItem).self_modulate = Color(0.72, 0.86, 0.62) # forester's green
	(knight.get_node(^"HeadLayer") as CanvasItem).self_modulate = Color(0.72, 0.86, 0.62)
	var brown := ShaderMaterial.new()
	brown.shader = preload("res://game/npc/hair.gdshader")
	knight.sprite.material = brown
	_hold(null)
	_load_sprite = Sprite2D.new()
	_load_sprite.name = "Load"
	_load_sprite.position = Vector2(-8, -14)
	_load_sprite.visible = false
	knight.add_child(_load_sprite)
	_hint = WorldHint.attach(knight, _draw_hint)
	_region = TOWN.grow(FOREST)
	_grid.region = _region
	_grid.cell_size = Vector2(16, 16)
	_grid.offset = Vector2(8, 8)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	_look_again.call_deferred()


func _look_again() -> void:
	for group: StringName in [&"home", &"fort"]:
		var n := get_tree().get_first_node_in_group(group)
		if n and n.has_signal(&"changed"):
			n.connect(&"changed", func() -> void: _dirty = true)
	var harvesting := get_tree().get_first_node_in_group(&"harvesting")
	if harvesting:
		harvesting.connect(&"object_broken", func(_at: Vector2, _tree: bool) -> void: _dirty = true)


# ---------------------------------------------------------------- the ground he can walk on

func _physics_process(delta: float) -> void:
	if Coop.guest():
		return
	_rescan -= delta
	if _scan_at == 0:
		if not _dirty and _rescan > 0.0:
			return
		_dirty = false
		_rescan = 20.0
	var total := _region.size.x * _region.size.y
	for n in SCAN:
		var t := _region.position + Vector2i(_scan_at % _region.size.x, _scan_at / _region.size.x)
		_grid.set_point_solid(t, _blocked(t))
		_scan_at += 1
		if _scan_at >= total:
			_scan_at = 0
			return


func _blocked(t: Vector2i) -> bool:
	var fort := get_tree().get_first_node_in_group(&"fort") as Fort
	var home := get_tree().get_first_node_in_group(&"home") as Home
	if fort and fort.kind_at(Fort.cell_at(Vector2(t * 16) + Vector2(8, 8))) == &"gate":
		return false
	if home and home.wall_at(t) == &"door":
		return false
	var shape := RectangleShape2D.new()
	shape.size = Vector2(9, 8)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, Vector2(t * 16) + Vector2(8, 8))
	query.collision_mask = 1
	return not knight.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


func _free(t: Vector2i) -> bool:
	return _region.has_point(t) and not _grid.is_point_solid(t)


## The way to a free tile next to `at` (within `reach` px of it), or empty. `sides`: only east or west of it.
func _way_to(at: Vector2, reach: float, sides: bool = false) -> PackedVector2Array:
	var here := Vector2i((knight.position / 16.0).floor())
	if not _free(here):
		here = _nearest_free(here)
	var middle := Vector2i((at / 16.0).floor())
	var spots: Array = []
	for y in range(-4, 5):
		for x in range(-4, 5):
			var t := middle + Vector2i(x, y)
			var c := Vector2(t * 16) + Vector2(8, 8)
			var d := c.distance_to(at)
			if d <= reach and _free(t) and (not sides or (absf(c.y - at.y) < 12.0 and absf(c.x - at.x) > 9.0)):
				spots.append([d + 0.05 * c.distance_to(knight.position), t])
	spots.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in mini(spots.size(), 5):
		var way := _grid.get_point_path(here, spots[i][1])
		if not way.is_empty():
			return way
	return PackedVector2Array()


func _nearest_free(t: Vector2i) -> Vector2i:
	for r in range(1, 6):
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				if maxi(absi(x), absi(y)) == r and _free(t + Vector2i(x, y)):
					return t + Vector2i(x, y)
	return t


# ---------------------------------------------------------------- what to do next

func _kiln() -> CharcoalKiln:
	return get_tree().get_first_node_in_group(&"charcoal_kiln") as CharcoalKiln


## Every fire of the town's he looks after.
func fires() -> Array[FuelFire]:
	var out: Array[FuelFire] = []
	var land := Rect2(TOWN.grow(3).position * 16, TOWN.grow(3).size * 16)
	for group: StringName in [&"campfire", &"lamp"]:
		for n in get_tree().get_nodes_in_group(group):
			if land.has_point((n as Node2D).global_position):
				out.append(n as FuelFire)
	return out


## Those with room for more, soonest out first.
func hungry() -> Array[FuelFire]:
	var out: Array[FuelFire] = []
	for f in fires():
		if f.room() >= (2 if f.fuel_slots > 3 else 1) and not _shunned(f):
			out.append(f)
	out.sort_custom(func(a: FuelFire, b: FuelFire) -> bool: return a.time_left() < b.time_left())
	return out


func _shunned(n: Node) -> bool:
	return float(_avoid.get(n.get_instance_id(), 0.0)) > Time.get_ticks_msec() / 1000.0


func _shun(n: Node, seconds: float) -> void:
	_avoid[n.get_instance_id()] = Time.get_ticks_msec() / 1000.0 + seconds


## A blizzard keeps him by the fire.
func _storm() -> bool:
	var weather := get_tree().get_first_node_in_group(&"weather") as Weather
	return weather != null and weather.wind > 0.5


func _season() -> StringName:
	var seasons := Seasons.of(get_tree())
	return seasons.season if seasons else &""


func _night() -> bool:
	return bool(get_node(^"/root/GameClock").call(&"is_night"))


func _think() -> void:
	var kiln := _kiln()
	if kiln == null:
		_wait = 5.0
		return
	var want := hungry()
	var dying := not want.is_empty() and want[0].time_left() < 60.0
	if not want.is_empty() and (coal > 0 or (dying and logs > 0)):
		# the nearest of the ones that need it most
		var best := want[0]
		if want[0].time_left() > 60.0:
			for f in want.slice(0, 8):
				if f.global_position.distance_to(knight.position) < best.global_position.distance_to(knight.position):
					best = f
		_go(best, _foot_of(best), 30.0, Do.FEED)
		return
	if (not want.is_empty() and coal == 0 and kiln.charcoal > 0) or (logs > 0 and kiln.logs <= kiln.log_capacity - 2):
		_go(kiln, kiln.global_position, 30.0, Do.LOAD)
		return
	if not _night() and not _storm() and logs < LOGS_CARRIED - 4:
		var tree := _find_tree()
		if tree:
			_go(tree, tree.global_position, 26.0, Do.CHOP, true)
			return
	var fire := get_tree().get_first_node_in_group(&"campfire") as Node2D
	if fire and fire.global_position.distance_to(knight.position) > 44.0:
		_go(fire, fire.global_position + Vector2(20, 6), 26.0, Do.REST)
		return
	_rest(fire)


## In spring he sets a sapling by each stump: that tree is back sooner.
func _replant(at: Vector2) -> void:
	var regrowth := (get_tree().get_first_node_in_group(&"harvesting") as Harvesting).regrowth
	var key := Vector2i(at.round())
	get_tree().create_timer(2.6, false).timeout.connect(func() -> void:
		if regrowth.trees.has(key) and int(regrowth.trees[key]["stage"]) == TreeRegrowth.Stage.STUMP:
			regrowth.step(key, TreeRegrowth.Stage.SAPLING)
			Coop.tell(&"grow", [key, TreeRegrowth.Stage.SAPLING])
			SpeechBubble.say(knight, "ONE DOWN, ONE PLANTED", 36.0, 1.8))


func _rest(fire: Node2D) -> void:
	doing = Do.REST
	_wait = 4.0
	_hold(null)
	if fire:
		_face(fire.global_position)
	_play("idle")


## Where to stand for a fire: a hanging torch or a lantern is fed from the ground under it.
func _foot_of(f: FuelFire) -> Vector2:
	var lamp := f as Lamp
	if lamp == null:
		return f.global_position
	if lamp.stands_at != Vector2.INF:
		return lamp.stands_at + Vector2(0, 8)
	return lamp.global_position + Vector2(0, 46) # a tower: its foot


func _find_tree() -> Harvestable:
	var best: Harvestable = null
	var near := INF
	var town := Rect2(TOWN.grow(1).position * 16, TOWN.grow(1).size * 16)
	var now := Seasons.now(get_tree())
	var stay := now.stay_near if now else 0
	var wood := Rect2(_region.grow(-2).position * 16, _region.grow(-2).size * 16)
	for node in knight.get_parent().get_children():
		var chunk := node.is_in_group(&"map_chunk")
		if chunk and not (node.get_meta(&"chunk_rect") as Rect2).intersects(wood):
			continue
		for thing: Node in (node.get_children() if chunk else [node]):
			var h := thing as Harvestable
			if h == null or h.tool != &"axe" or not h.falls or h.is_breaking() or h.is_queued_for_deletion() or _shunned(h):
				continue
			var at := h.global_position
			if town.has_point(at) or not wood.has_point(at) or not &"logs" in h.drop_items:
				continue
			if stay > 0 and not Rect2(TOWN.grow(stay).position * 16, TOWN.grow(stay).size * 16).has_point(at):
				continue # not one step further in this
			var d := at.distance_to(knight.position)
			if d < near:
				near = d
				best = h
	return best


## Sets off for `to`; when there he does `then`. Out of reach: he leaves it be for a while.
func _go(what: Node2D, to: Vector2, reach: float, then: Do, sides: bool = false) -> void:
	_path = _way_to(to, reach, sides)
	if _path.is_empty() and then == Do.FEED:
		_path = _way_to(to, reach + 22.0)
	if _path.is_empty():
		_shun(what, 90.0)
		_wait = 0.3
		if then == Do.REST:
			_rest(null)
		return
	_aim = what
	_then = then
	doing = Do.WALK
	_hold(load("res://data/items/axe.tres") as ItemData if then == Do.CHOP and logs == 0 else null)


# ---------------------------------------------------------------- doing it

func _process(delta: float) -> void:
	_talk_hint()
	_load_sprite.visible = logs > 0 or coal > 0
	_load_sprite.texture = (load(FuelFire.LOGS if logs > 0 else FuelFire.CHARCOAL) as ItemData).icon
	_load_sprite.position.x = {&"west": 8.0, &"north_west": 8.0, &"south_west": 8.0}.get(knight.facing, -8.0)
	if Coop.guest():
		if _goal != Vector2.INF:
			knight.position = knight.position.lerp(_goal, 1.0 - exp(-12.0 * delta))
		return
	if not at_work:
		return
	_catch_up(delta)
	if _wait > 0.0:
		_wait -= delta
	else:
		match doing:
			Do.THINK, Do.REST:
				_think()
			Do.WALK:
				_walk(delta)
			Do.CHOP:
				_chop()
			Do.LOAD:
				_load()
			Do.FEED:
				_feed()
	_shut_gate()
	_tell_left -= delta
	if Coop.hosting() and _tell_left <= 0.0:
		_tell_left = 0.1
		var now := [knight.position.round(), knight.sprite.animation, logs, coal, doing == Do.CHOP or (doing == Do.WALK and _then == Do.CHOP)]
		if now != _told:
			_told = now
			Coop.tell(&"woodcutter", now)


func _walk(delta: float) -> void:
	if not is_instance_valid(_aim) or _aim.is_queued_for_deletion():
		doing = Do.THINK
		_stand()
		return
	if _path.is_empty():
		doing = _then
		_struck = false
		_face(_aim.global_position if not _aim is Lamp else _foot_of(_aim as FuelFire) - Vector2(0, 8))
		_stand()
		return
	var next := _path[0]
	var fort := get_tree().get_first_node_in_group(&"fort") as Fort
	var cell := Fort.cell_at(next)
	if fort and fort.kind_at(cell) == &"gate" and not bool(fort.pieces[cell]["open"]):
		fort.toggle_gate(cell)
		_gate = cell
		_wait = 0.35
		_stand()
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
	_play("walk")


func _shut_gate() -> void:
	if _gate == Vector2i.MAX:
		return
	var fort := get_tree().get_first_node_in_group(&"fort") as Fort
	if fort == null or fort.kind_at(_gate) != &"gate" or not bool(fort.pieces[_gate]["open"]):
		_gate = Vector2i.MAX
		return
	var at := Fort.cell_center(_gate)
	if at.distance_to(knight.position) < 52.0:
		return
	for who in Coop.players(get_tree()):
		if who.global_position.distance_to(at) < 48.0:
			return # someone else is using it
	fort.toggle_gate(_gate)
	_gate = Vector2i.MAX


## One stroke of the axe at a time; the blow lands on the clip's impact frame.
func _chop() -> void:
	var tree := _aim as Harvestable
	var s := knight.sprite
	if tree == null or not is_instance_valid(tree) or tree.is_breaking() or tree.is_queued_for_deletion():
		_stand()
		doing = Do.THINK
		return
	_hold(load("res://data/items/axe.tres") as ItemData)
	var clip := StringName("tool_chop_" + knight.facing)
	if s.animation != clip:
		s.play(clip)
		_struck = false
	elif not _struck and s.frame >= int(knight.use_impact_frames[&"tool_chop"]):
		_struck = true
		var got := (get_tree().get_first_node_in_group(&"harvesting") as Harvesting).townsman_hit(tree, knight.position)
		if got > 0:
			logs += got
			if _season() == &"spring":
				_replant(tree.global_position)
			felled += 1
			_wait = 1.9 # it comes down
			doing = Do.THINK
			return
	elif not s.is_playing():
		_stand()
		_struck = false
		_wait = 0.25


func _load() -> void:
	var kiln := _aim as CharcoalKiln
	logs -= kiln.load_logs(logs)
	var need := 0
	for f in hungry():
		need += f.room()
	var take := clampi(mini(need, COAL_CARRIED) - coal, 0, kiln.charcoal)
	kiln.charcoal -= take
	coal += take
	knight.play_sound(&"wood_break")
	_wait = 0.9
	doing = Do.THINK


func _feed() -> void:
	var fire := _aim as FuelFire
	if fire and is_instance_valid(fire):
		var with_coal := coal > 0
		var n := fire.add_fuel(load(FuelFire.CHARCOAL if with_coal else FuelFire.LOGS) as ItemData, coal if with_coal else mini(logs, 2))
		if with_coal:
			coal -= n
		else:
			logs -= n
		fed += n
		if n > 0:
			knight.play_sound(&"pluck")
	_wait = 0.7
	doing = Do.THINK


## Time runs faster than he walks (T held, or the night slept through): his work gets done all the same.
func _catch_up(delta: float) -> void:
	var clock := get_node(^"/root/GameClock")
	if Input.is_action_pressed(&"time_fast"):
		_fast += delta * float(clock.get(&"fast_forward"))
	while _fast > 40.0:
		_fast -= 40.0
		night_shift()


## About 40 s of his work, all at once: a log or two cut, the kiln seen to, the lowest fires fed.
func night_shift() -> void:
	var kiln := _kiln()
	if kiln == null or Coop.guest() or not at_work:
		return
	logs += 1
	logs -= kiln.load_logs(logs)
	coal += kiln.take_charcoal() if coal < COAL_CARRIED else 0
	for f in hungry():
		if f.time_left() > 240.0 or (coal <= 0 and logs <= 0):
			break
		if coal > 0:
			coal -= f.add_fuel(load(FuelFire.CHARCOAL) as ItemData, 1)
		else:
			logs -= f.add_fuel(load(FuelFire.LOGS) as ItemData, 1)
		fed += 1


# ---------------------------------------------------------------- his figure

func _stand() -> void:
	_play("idle")


func _play(base: String) -> void:
	var clip := StringName("%s_%s" % [base, knight.facing])
	if knight.sprite.animation != clip or not knight.sprite.is_playing():
		knight.sprite.play(clip)


func _face(at: Vector2) -> void:
	var to := at - knight.position
	if to.length() > 1.0:
		knight.facing = Player.facing_from(Vector2(to.x, 0) if doing == Do.CHOP or _then == Do.CHOP else to)


func _hold(item: ItemData) -> void:
	var slot := knight.inventory.slots[0]
	if slot.item != item:
		slot.item = item
		slot.count = 1 if item else 0
		knight.refresh_held()


# ---------------------------------------------------------------- a word with him

func _talk_hint() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var near := player != null and not player.is_resting() and not player.on_boards \
		and player.global_position.distance_to(knight.position) < 24.0 and doing in [Do.THINK, Do.REST]
	if near != _near:
		_near = near
		_hint.queue_redraw()


func _draw_hint() -> void:
	if _near:
		WorldHint.draw_key(_hint, Vector2(0, -33))


func interact(_at: Vector2) -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.global_position.distance_to(knight.position) > 24.0:
		return false
	SpeechBubble.say(knight, words(), 36.0, 2.2)
	return true


func words() -> String:
	var out := 0
	for f in fires():
		out += 0 if f.is_lit() else 1
	if out > 0:
		return "%d FIRES ARE OUT!" % out if out > 1 else "A FIRE IS OUT!"
	if _night():
		return "THE WOOD'S NO PLACE AT NIGHT"
	if doing == Do.CHOP or _then == Do.CHOP:
		return "MIND YOUR HEAD!"
	var weather := get_tree().get_first_node_in_group(&"weather") as Weather
	if weather and weather.current and weather.current.id == &"blizzard":
		return "I'M NOT GOING OUT IN THAT"
	var now := Seasons.now(get_tree())
	if now and not now.wat_lines.is_empty() and randf() < 0.75:
		return now.wat_lines[randi() % now.wat_lines.size()]
	return "THE FIRES ARE FED, SIR"


func handle_item_use(_slot: int, _at: Vector2) -> StringName:
	return &""


# ---------------------------------------------------------------- co-op and saving

func remote(state: Array) -> void:
	if _goal == Vector2.INF or knight.position.distance_to(state[0]) > 90.0:
		knight.position = state[0]
	_goal = state[0]
	logs = int(state[2])
	coal = int(state[3])
	_hold(load("res://data/items/axe.tres") as ItemData if state[4] else null)
	var clip := StringName(state[1])
	knight.facing = StringName(String(clip).trim_prefix("tool_chop_").trim_prefix("walk_").trim_prefix("idle_"))
	if knight.sprite.sprite_frames.has_animation(clip) and (knight.sprite.animation != clip or not knight.sprite.is_playing()):
		knight.sprite.play(clip)


func save_state() -> Dictionary:
	return {"position": knight.position, "logs": logs, "coal": coal, "fed": fed, "felled": felled}


func load_state(state: Dictionary) -> void:
	knight.position = state.get("position", knight.position)
	logs = int(state.get("logs", 0))
	coal = int(state.get("coal", 0))
	fed = int(state.get("fed", 0))
	felled = int(state.get("felled", 0))
	_path = PackedVector2Array()
	doing = Do.THINK
