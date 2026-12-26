class_name Woodcutter
extends Townsman
## Wat, the town's lumberjack (docs/town.md, group woodcutter). His work is real: he fells trees in the wood
## outside the walls (they grow back, TreeRegrowth), burns the logs to charcoal in the kiln, and brings what the kiln
## has made, and the logs it has no room for, to the stockpile, where the Lamplighter and the others find them. In
## spring he sets a sapling by each stump; a blizzard keeps him at home. The rest of his day is a Townsman's.

const LOGS_CARRIED := 12
const COAL_CARRIED := 10
enum Job { NONE, CHOP, KILN, STORE }

var logs: int = 0
var coal: int = 0
var felled: int = 0
var _job: int = Job.NONE
var _tree: Node2D
var _avoid: Dictionary = {} # instance id of what he can't reach -> until when
var _fast: float = 0.0


func _ready() -> void:
	super()
	add_to_group(&"woodcutter")


func _kiln() -> CharcoalKiln:
	return get_tree().get_first_node_in_group(&"charcoal_kiln") as CharcoalKiln


func _shunned(n: Node) -> bool:
	return float(_avoid.get(n.get_instance_id(), 0.0)) > Time.get_ticks_msec() / 1000.0


func _to_work() -> void:
	var kiln := _kiln()
	if kiln == null:
		super()
		return
	_job = Job.NONE
	if (logs > 0 and kiln.logs <= kiln.log_capacity - 2) or (coal == 0 and kiln.charcoal >= 4):
		_load_up()
		if go(kiln.global_position, 30.0, Do.WORK):
			_job = Job.KILN
			return
	if coal > 0 or logs > 0:
		var at := town.store_place(&"stockpile")
		_load_up()
		if at != Vector2.INF and go(at, 30.0, Do.WORK):
			_job = Job.STORE
			return
	var tree := _find_tree()
	if tree:
		if go(tree.global_position, 26.0, Do.WORK, true):
			_job = Job.CHOP
			_tree = tree
			hold(data.tool)
			carry(null)
			return
		_avoid[tree.get_instance_id()] = Time.get_ticks_msec() / 1000.0 + 90.0
		return
	super()


func _load_up() -> void:
	carry(Settlement.item(&"logs") if logs > 0 else (Settlement.item(&"charcoal") if coal > 0 else null))


func _work() -> void:
	if role == &"together": # he lends a hand with the others
		super()
		return
	match _job:
		Job.CHOP:
			_chop()
		Job.KILN:
			var kiln := _kiln()
			logs -= kiln.load_logs(logs)
			var take := clampi(COAL_CARRIED - coal, 0, kiln.charcoal)
			kiln.charcoal -= take
			coal += take
			if knight.visible:
				knight.play_sound(&"wood_break")
			_load_up()
			_wait = 0.9
			doing = Do.THINK
		Job.STORE:
			coal = town.store(&"charcoal", coal)
			logs = town.store(&"logs", logs)
			_load_up()
			if knight.visible:
				knight.play_sound(&"wood_break")
			_wait = 1.2 if coal + logs == 0 else 8.0
			coal = mini(coal, COAL_CARRIED)
			if coal + logs > 0: # no room for it there: his neighbours will be glad of it
				coal = 0
				logs = 0
			doing = Do.THINK
		_:
			super()


## One stroke of the axe at a time; the blow lands on the clip's impact frame.
func _chop() -> void:
	var tree: Harvestable = _tree as Harvestable if is_instance_valid(_tree) else null # (it may be gone: felled by the hunter, or its land taken down)
	var s := knight.sprite
	if tree == null or tree.is_breaking() or tree.is_queued_for_deletion():
		stand()
		doing = Do.THINK
		return
	hold(data.tool)
	var clip := StringName("tool_chop_" + knight.facing)
	if s.animation != clip:
		s.play(clip)
		_struck = false
	elif not _struck and s.frame >= int(knight.use_impact_frames[&"tool_chop"]):
		_struck = true
		var got := (get_tree().get_first_node_in_group(&"harvesting") as Harvesting).townsman_hit(tree, knight.position)
		if got > 0:
			logs = mini(logs + got, LOGS_CARRIED)
			if town.season() == &"spring":
				_replant(tree.global_position)
			felled += 1
			_wait = 1.9 # it comes down
			doing = Do.THINK
	elif not s.is_playing():
		stand()
		_struck = false
		_wait = 0.25


func _find_tree() -> Harvestable:
	var best: Harvestable = null
	var near := INF
	var walls := Rect2(TownPlan.TOWN.grow(1).position * 16, TownPlan.TOWN.grow(1).size * 16)
	var now := Seasons.now(get_tree())
	var stay := now.stay_near if now else 0
	var land := town.grid.region.grow(-2)
	if stay > 0:
		land = TownPlan.TOWN.grow(mini(stay, TownGrid.ROUND - 2))
	var wood := Rect2(land.position * 16, land.size * 16)
	for node in knight.get_parent().get_children():
		var chunk := node.is_in_group(&"map_chunk")
		if not chunk or not (node.get_meta(&"chunk_rect") as Rect2).intersects(wood):
			continue
		for thing: Node in node.get_children():
			var h := thing as Harvestable
			if h == null or h.tool != &"axe" or not h.falls or h.is_breaking() or h.is_queued_for_deletion() or _shunned(h):
				continue
			var at := h.global_position
			if walls.has_point(at) or not wood.has_point(at) or not &"logs" in h.drop_items:
				continue
			var d := at.distance_to(knight.position)
			if d < near:
				near = d
				best = h
	return best


## In spring he sets a sapling by each stump: that tree is back sooner.
func _replant(at: Vector2) -> void:
	var regrowth := (get_tree().get_first_node_in_group(&"harvesting") as Harvesting).regrowth
	var key := Vector2i(at.round())
	get_tree().create_timer(2.6, false).timeout.connect(func() -> void:
		if regrowth.trees.has(key) and int(regrowth.trees[key]["stage"]) == TreeRegrowth.Stage.STUMP:
			regrowth.step(key, TreeRegrowth.Stage.SAPLING)
			Coop.tell(&"grow", [key, TreeRegrowth.Stage.SAPLING])
			SpeechBubble.say(knight, "One tree down, one new tree!", 36.0, 1.8))


## Time runs faster than he walks (T held, or the night slept through): his work gets done all the same.
func _process(delta: float) -> void:
	super(delta)
	if Coop.guest() or not Settlement.at_work or not Input.is_action_pressed(&"time_fast"):
		return
	_fast += delta * float(get_node(^"/root/GameClock").get(&"fast_forward"))
	while _fast > 40.0:
		_fast -= 40.0
		night_shift()


## About 40 s of his work, all at once: two logs cut, the kiln seen to, its charcoal in the stockpile.
func night_shift() -> void:
	var kiln := _kiln()
	if kiln == null or Coop.guest() or not Settlement.at_work:
		return
	kiln.load_logs(2)
	if kiln.charcoal > 0:
		kiln.charcoal = town.store(&"charcoal", kiln.charcoal)


func words() -> String:
	if doing == Do.WORK and _job == Job.CHOP:
		return "Watch your head!"
	var weather := get_tree().get_first_node_in_group(&"weather") as Weather
	if weather and weather.current and weather.current.id == &"blizzard":
		return "I'll not stir out in that"
	var now := Seasons.now(get_tree())
	if now and not now.wat_lines.is_empty() and randf() < 0.5:
		return now.wat_lines[randi() % now.wat_lines.size()]
	return super()


func save_state() -> Dictionary:
	var s := super()
	s.merge({"logs": logs, "coal": coal, "felled": felled})
	return s


func load_state(state: Dictionary) -> void:
	super(state)
	logs = int(state.get("logs", 0))
	coal = int(state.get("coal", 0))
	felled = int(state.get("felled", 0))
