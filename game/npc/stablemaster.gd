class_name Stablemaster
extends Townsman
## Oswin, the stablemaster (docs/town.md, group stablemaster): looks after the horses at the stable, and in dry weather leads his grey mare
## Juniper out through a gate and back again (TownMare walks behind him).

const OUTINGS: Array[Vector2] = [Vector2(153.5, 172.0), Vector2(156.0, 178.0), Vector2(180.0, 113.0), Vector2(128.0, 42.0)] ## tiles: on the roads outside

var mare: TownMare
var leading: bool = false
var _legs: Array[Vector2] = []
var _out: float = randf_range(40.0, 120.0) ## s until the next outing


func _ready() -> void:
	super()
	add_to_group(&"stablemaster")
	mare = TownMare.new()
	mare.master = self
	knight.get_parent().add_child(mare)


func _process(delta: float) -> void:
	super(delta)
	if role == &"work":
		_out -= delta
	if Coop.guest():
		leading = _held_id == "mare"


func _think() -> void:
	if table_game or not errand.is_empty():
		super()
		return
	if leading:
		if _legs.is_empty():
			leading = false
			_held_id = ""
		elif go(_legs[0], 26.0, Do.REST):
			_legs.pop_front()
			_held_id = "mare"
			return
		else:
			_legs.pop_front()
			return
	super()


func _to_work() -> void:
	if _out <= 0.0 and town.season() != &"long_dusk" and not town.talk.is_wet():
		_out = randf_range(150.0, 300.0)
		if go(TownMare.HOME * 16.0 + Vector2(10, 6), 22.0, Do.REST):
			_legs.assign([OUTINGS[randi() % OUTINGS.size()] * 16.0, TownMare.HOME * 16.0 + Vector2(14, 8)])
			leading = true
			return
	super()


func remote(state: Array) -> void:
	super(state)
	_held_id = state[3]
