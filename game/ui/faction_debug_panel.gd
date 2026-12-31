class_name FactionDebugPanel
extends RelationDebugPanel
## Testing the peoples of the forest (F2, debug_factions; docs/factions.md): go to a giant or to a camp of each people, call a band or an elite, let a camp
## be lived in again, and read whose land this is and how dangerous. The host's or a lone player's.

const BOSSES: Array[StringName] = [&"forgotten_knight", &"spider_broodmother", &"ancient_treant", &"ancient_grizzly", &"ancient_shellback", &"drowned_king", &"orc_overlord"]
const SHORT := ["KNIGHT", "SPIDER", "TREANT", "BEAR", "TURTLE", "KING", "ORC"]

var _seen: Dictionary = {} ## people -> how many of its camps he has been taken to
var _kind: OptionButton
var _sort: OptionButton
var _made: bool = false


func _build() -> void:
	_made = true
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 2)
	add_child(box)
	_label(box, "FOREST DEBUG (F2)")
	_status = _label(box, "")
	_status.custom_minimum_size = Vector2(250, 0)
	_label(box, "GO TO A GIANT")
	for line in 2:
		var row := _row(box)
		for i in range(line * 4, mini(line * 4 + 4, BOSSES.size())):
			_button(row, SHORT[i], func() -> void: _to_site(func(s: Dictionary) -> bool: return s.get("boss", &"") == BOSSES[i], 0))
	_label(box, "GO TO A CAMP OF")
	var peoples: Array = GoblinCamp.PREFIX.keys()
	for line in 2:
		var row := _row(box)
		for i in range(line * 4, mini(line * 4 + 4, peoples.size())):
			var who: StringName = peoples[i]
			_button(row, String(who).to_upper(), func() -> void:
				_seen[who] = int(_seen.get(who, -1)) + 1
				_to_site(func(s: Dictionary) -> bool: return s["of"] == who and not s.has("boss"), _seen[who]))
	var row := _row(box)
	_kind = OptionButton.new()
	for d in _all():
		_kind.add_item(String(d.id))
	row.add_child(_kind)
	_sort = OptionButton.new()
	for q in Elites.ALL:
		_sort.add_item(String(q.get("name", "plain")))
	row.add_child(_sort)
	_button(row, "CALL", _spawn)
	var more := _row(box)
	_button(more, "BAND", _band)
	_button(more, "CAMPS LIVE AGAIN", func() -> void:
		var camps := GoblinCamps.of(get_tree())
		for i: int in camps.fell.keys():
			camps._tell(i, -1))
	_button(more, "HEAL", func() -> void: _me().heal(99999.0))
	_button(more, "TOWN", func() -> void: _go(_me().respawn_point))


func _me() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _all() -> Array[MonsterData]:
	var book := get_tree().get_first_node_in_group(&"bestiary") as Bestiary
	return book.kinds.filter(func(d: MonsterData) -> bool: return d.body != "")


func _to_site(which: Callable, n: int) -> void:
	var fits := GoblinCamp.sites().filter(which)
	if not fits.is_empty():
		_go(GoblinCamp.middle(fits[n % fits.size()]) + Vector2(20, 250))


func _go(at: Vector2) -> void:
	var p := _me()
	if p.is_riding():
		p.mount.set_down()
	p.global_position = at
	p.reset_physics_interpolation()
	p.snap_camera()


func _spawn() -> void:
	var d := _all()[_kind.selected]
	while not GoblinMoves.fetch(d):
		pass
	var spawner := get_tree().get_first_node_in_group(&"monster_spawner") as MonsterSpawner
	(spawner.spawn(d, _me().global_position + Vector2(0, -70), -1, 0 if d.is_boss else _sort.selected) as Goblin).band = 999


func _band() -> void:
	var hordes := GoblinHordes.of(get_tree())
	var fits := hordes.fitting(_me().global_position / 16.0)
	if not fits.is_empty():
		var b := fits[randi() % fits.size()]
		for k in b.kinds:
			while not GoblinMoves.fetch(k):
				pass
		hordes.put(b, _me().global_position + Vector2(130, -60))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_factions") and not Coop.guest():
		if not _made:
			_build()
		visible = not visible
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not visible or not _made:
		return
	var tile := _me().global_position / 16.0
	var camps := GoblinCamps.of(get_tree())
	var site := GoblinCamp.near(tile)
	var near := get_tree().get_nodes_in_group(&"monster").filter(func(m: Node2D) -> bool: return m.global_position.distance_to(_me().global_position) < 700.0).size()
	_status.text = "%s, ZONE %d (%s)\nTILE %d, %d   MONSTERS NEAR %d OF %d\n%s" % [String(Territory.NAMES[Territory.people(tile)]).to_upper(), Territory.zone(tile), String(Territory.ZONES[Territory.zone(tile)]).to_upper(), tile.x, tile.y, near,
		get_tree().get_nodes_in_group(&"monster").size(), "" if site.is_empty() else "%s, TIER %d, %s" % [GoblinCamps.title_of(site).to_upper(), site["tier"], GoblinCamps.State.keys()[camps.state_of(site["i"])]]]
