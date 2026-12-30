class_name Sfx
extends Node2D
## Every short sound in the world goes through here: `Sfx.play(node, &"axe_chop", at)`. The sets (assets/audio/sfx/<id>.tres, AudioStreamRandomizer) are
## loaded once, at the start, and stay; a fixed row of players is used again and again; the same sound twice in a moment, too many at once or one out of
## earshot isn't started at all.
## It picks one of a set's recordings by itself, with the set's own chance pitch and loudness: a browser can play a plain recording on its own, beside the
## game (so it never stutters with it), but not an AudioStreamRandomizer, which the game would have to mix between two frames.
## A player that stays with a thing (rustling plants): `Sfx.again(player, set)`.

const FOLDER := "res://assets/audio/sfx/"
## The long ones too: a browser unpacks a recording the first time it is heard, and for these that takes long enough to be felt.
const LONG: Array[String] = ["music/forest_night.ogg", "weather/rain_light.ogg", "weather/rain_heavy.ogg", "weather/wind.ogg", "water/river.ogg", "water/rapids.ogg",
	"weather/thunder_1.ogg", "weather/thunder_2.ogg", "weather/thunder_3.ogg", "weather/thunder_4.ogg", "music/lute_merry.ogg", "music/lute_slow.ogg"]
const VOICES := 22
const OF_ONE := 4 ## of one sound at a time
const APART := 30 ## ms between two starts of the same sound

static var _sets: Dictionary = {} ## id -> its set (null: there is none)
static var _room: Sfx
static var _last: Dictionary = {} ## id -> when it was started, ms
static var _dice := RandomNumberGenerator.new() # (its own: sounds must not touch the game's dice)

var _voices: Array[AudioStreamPlayer2D] = []
var _what: Array[StringName] = []
var _since := PackedInt32Array()
var _to_tell: Array[AudioStream] = [] ## recordings the browser hasn't been given yet


## Loads all sets and makes the players (Main, at the start).
static func prepare(tree: SceneTree) -> void:
	for file in ResourceLoader.list_directory(FOLDER):
		if file.ends_with(".tres"):
			of(StringName(file.get_basename()))
	_ready_room(tree)


## The set of that name, or null.
static func of(id: StringName) -> AudioStream:
	if not _sets.has(id):
		var path := FOLDER + String(id) + ".tres"
		_sets[id] = load(path) as AudioStream if ResourceLoader.exists(path) else null
	return _sets[id]


static func _ready_room(tree: SceneTree) -> bool:
	if is_instance_valid(_room):
		return _room.is_inside_tree()
	_room = Sfx.new()
	tree.root.add_child.call_deferred(_room)
	return false


func _ready() -> void:
	name = "Sfx"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i in VOICES:
		var p := AudioStreamPlayer2D.new()
		p.bus = &"SFX"
		add_child(p)
		_voices.append(p)
		_what.append(&"")
		_since.append(0)
	if OS.has_feature("web"):
		for id: StringName in _sets:
			var from := _sets[id] as AudioStreamRandomizer
			if from:
				for i in from.streams_count:
					_to_tell.append(from.get_stream(i))
		for path in LONG: # (last in, first told: while the game is still starting)
			_to_tell.append(load(FOLDER.get_base_dir().get_base_dir().path_join(path)))
	set_process(not _to_tell.is_empty())


## The browser gets the recordings a few at a time, before they are needed.
func _process(_delta: float) -> void:
	for i in 2:
		if _to_tell.is_empty():
			set_process(false)
			return
		var s := _to_tell.pop_back() as AudioStream
		if s and s.can_be_sampled() and not AudioServer.is_stream_registered_as_sample(s):
			AudioServer.register_stream_as_sample(s)


## Starts a sound at a place in the world. Returns the player it is on, or null if it wasn't started.
static func play(by: Node, id: StringName, at: Vector2, db: float = 0.0, pitch: float = 1.0, far: float = 520.0) -> AudioStreamPlayer2D:
	var from := of(id)
	if from == null or by == null or not by.is_inside_tree() or not _ready_room(by.get_tree()):
		return null
	var now := Time.get_ticks_msec()
	if now - int(_last.get(id, -1000)) < APART:
		return null
	var seen := by.get_viewport()
	if seen == by.get_tree().root and (seen.get_canvas_transform().affine_inverse() * (seen.get_visible_rect().size / 2.0)).distance_to(at) > far + 60.0:
		return null
	_last[id] = now
	var i := _room._free(id, now)
	var p := _room._voices[i]
	_room._what[i] = id
	_room._since[i] = now
	p.stop()
	p.global_position = at
	p.max_distance = far
	again(p, from, db, pitch)
	return p


## Which player: one that is done, else the oldest (of the same sound, if there are enough of that already).
func _free(id: StringName, now: int) -> int:
	var same := 0
	var oldest_same := -1
	var oldest := 0
	var done := -1
	for i in VOICES:
		if not _voices[i].playing or now - _since[i] > 12000:
			done = i
			continue
		if _what[i] == id:
			same += 1
			if oldest_same < 0 or _since[i] < _since[oldest_same]:
				oldest_same = i
		if _since[i] < _since[oldest]:
			oldest = i
	if same >= OF_ONE:
		return oldest_same
	return done if done >= 0 else oldest


## Starts `player` with one recording out of a set.
static func again(player: Node, from: AudioStream, db: float = 0.0, pitch: float = 1.0) -> void:
	if player == null or from == null or not player.is_inside_tree():
		return
	var dice := from as AudioStreamRandomizer
	if dice and dice.streams_count > 0:
		player.set(&"stream", dice.get_stream(_dice.randi() % dice.streams_count))
		pitch *= pow(maxf(dice.random_pitch, 1.0), _dice.randf_range(-1.0, 1.0))
		db += _dice.randf_range(-dice.random_volume_offset_db, dice.random_volume_offset_db)
	else:
		player.set(&"stream", from)
	player.set(&"pitch_scale", maxf(pitch, 0.05))
	player.set(&"volume_db", db)
	player.call(&"play")
