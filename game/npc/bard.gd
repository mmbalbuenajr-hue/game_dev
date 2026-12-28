class_name Bard
extends Townsman
## Lucan, the bard (docs/town.md "Songs", group bard): writes by day, and every evening he stands on the rug in the tavern (at a feast
## by the fire on the square) and plays; whoever is there has a better evening for it (Settlement._leisure). For a hunter he plays one
## of his songs a day (Songs, Conversation). His lute is heard near him; notes rise from it while it sounds.

const TUNES := {"merry": preload("res://assets/audio/music/lute_merry.ogg"), "slow": preload("res://assets/audio/music/lute_slow.ogg")}
const STAGE := Vector2(8.5, 10.6) ## tiles from the tavern's corner: the rug

var _lute: ItemData = Settlement.item(&"lute")
var _sound := AudioStreamPlayer2D.new()
var _notes: Array[Vector3] = [] ## x, y, age
var _paper := Node2D.new()
var _next_note: float = 0.0
var _for_hunter: float = 0.0 ## s he still plays for him


func _ready() -> void:
	super()
	add_to_group(&"bard")
	for t: AudioStreamOggVorbis in TUNES.values():
		t.loop = true
	_sound.bus = &"SFX"
	_sound.max_distance = 420.0
	_sound.volume_db = -7.0
	knight.add_child(_sound)
	_paper.name = "Notes"
	_paper.draw.connect(_draw_notes)
	knight.add_child(_paper)


## Does he play just now? (The lute in his hands says so, on every PC.)
func is_playing() -> bool:
	return knight.inventory.slots[0].item == _lute


func _think() -> void:
	if table_game or not errand.is_empty():
		super()
		return
	match role:
		&"tavern" when randf() < 0.75:
			_play_at(Vector2(TownPlan.rect_of(&"tavern").position) + STAGE)
		&"feast" when randf() < 0.7:
			_play_at(TownPlan.SQUARE + Vector2(3.4, 1.2))
		_:
			super()


func _play_at(tile: Vector2) -> void:
	carry(null)
	if knight.position.distance_to(tile * 16.0) > 20.0:
		go(tile * 16.0, 16.0, Do.REST)
		return
	doing = Do.REST
	knight.facing = &"south"
	stand()
	_wait = randf_range(24.0, 46.0)
	_sound.stream = TUNES["merry" if randf() < 0.7 else "slow"]
	hold(_lute)


## A song for the hunter: here, now.
func perform(id: StringName) -> void:
	_sound.stop()
	_sound.stream = TUNES["slow" if id in [&"road_home", &"spider_lace", &"last_light"] else "merry"]
	_for_hunter = 14.0
	hold(_lute)


func _process(delta: float) -> void:
	super(delta)
	if _for_hunter > 0.0:
		_for_hunter -= delta
		if _for_hunter <= 0.0:
			hold(null)
	var on := is_playing() and knight.visible
	if on != _sound.playing:
		if on:
			_sound.stream = _sound.stream if _sound.stream else TUNES["merry"]
			_sound.play()
		else:
			_sound.stop()
	if on:
		_next_note -= delta
		if _next_note <= 0.0:
			_next_note = randf_range(0.35, 0.8)
			_notes.append(Vector3(randf_range(2, 9) * (1 if randf() < 0.7 else -1), -18, 0))
	if not _notes.is_empty():
		for i in _notes.size():
			_notes[i] += Vector3(sin(_notes[i].z * 4.0 + i) * 6.0 * delta, -9.0 * delta, delta)
		_notes = _notes.filter(func(n: Vector3) -> bool: return n.z < 2.0)
		_paper.queue_redraw()


func _draw_notes() -> void:
	for n in _notes:
		var at := Vector2(n.x, n.y).round()
		var c := Color("f2d489", clampf((2.0 - n.z) * 1.4, 0.0, 1.0))
		_paper.draw_rect(Rect2(at, Vector2(2, 2)), c)
		_paper.draw_rect(Rect2(at + Vector2(2, -4), Vector2(1, 5)), c)
		_paper.draw_rect(Rect2(at + Vector2(3, -4), Vector2(1, 2)), c)
