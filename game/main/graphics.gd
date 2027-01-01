class_name Graphics
extends Node
## How much work the picture is for the PC: Low, Medium or High, or each part by itself (the menu's Display page; kept in GameSettings).
## Only what is seen changes, never the game. Whatever is dear to draw asks here: `share` (1 = all of it), `lamps_reach`, `reflects`...
## The one node of it (made by Main) draws the whole picture in fewer pixels when Sharpness says so, keeps the parts that only need switching, and
## watches the first minute: a PC that can't keep up gets a lower level by itself, until the player chooses one.

signal changed

enum Level { LOW, MEDIUM, HIGH, OWN }

const NAMES: Array[String] = ["Low", "Medium", "High", "Own"]
## id -> its words, its choices, and which of them Low, Medium and High take
const PARTS: Dictionary = {
	&"sharp": {"name": "Sharpness", "choices": ["Low", "Medium", "Full"], "sets": [0, 1, 2], "hint": "How many pixels are drawn. The biggest help for a slow PC."},
	&"lights": {"name": "Lights", "choices": ["Few", "Some", "All"], "sets": [0, 1, 2], "hint": "How far away lamps and torches still light the ground."},
	&"effects": {"name": "Rain, leaves and sparks", "choices": ["Few", "Some", "All"], "sets": [0, 1, 2], "hint": "How many drops, leaves and sparks fill the air."},
	&"water": {"name": "Water mirrors the land", "choices": ["Off", "On"], "sets": [0, 1, 1], "hint": "Trees and people show in ponds and rivers."},
	&"plants": {"name": "Small plants", "choices": ["Few", "Some", "All"], "sets": [0, 1, 2], "hint": "Tufts and flowers on the ground. Tall grass always stays."},
	&"life": {"name": "Animals and people", "choices": ["Simple", "Good", "Full"], "sets": [0, 1, 2], "hint": "How many small animals there are, and how smoothly people move."},
}
const PIXELS: Array[int] = [2, 3, 99] ## screen pixels to an art pixel at most (2: 720p, 3: 1080p)
const WATCH := 12.0 ## s it looks at the FPS before it says the PC is too slow
const SETTLE := 10.0
const TUFTS := 1 << 18 ## the visibility layer of the small plants: from high up nobody sees them (thousands at once)

static var _set: Dictionary = {} # part -> choice, read once
static var _level: int = -1
static var _one: Graphics

var _wait: float = SETTLE
var _watched: float = 0.0
var _frames: int = 0
var _scaled: float = 1.0
var _size := Vector2i.ZERO


# ---------------------------------------------------------------- asking

static func level() -> int:
	_read()
	return _level


static func of(part: StringName) -> int:
	_read()
	return _set[part]


## The share of something there is of `part`: a third, two thirds, all.
static func share(part: StringName) -> float:
	return [0.34, 0.67, 1.0][clampi(of(part), 0, 2)]


static func reflects() -> bool:
	return of(&"water") > 0


## How often a second the people of the town take a new pose at most.
static func poses() -> float:
	return [15.0, 24.0, 36.0][of(&"life")]


## Is this small plant one of those shown? (always the same ones)
static func grows(at: Vector2) -> bool:
	var s := share(&"plants")
	return s >= 1.0 or float(absi(hash(Vector2i(at.round()))) % 100) < s * 100.0


static func _read() -> void:
	if _level >= 0:
		return
	_level = clampi(GameSettings.graphics("level", Level.HIGH), 0, Level.OWN)
	for part: StringName in PARTS:
		var usual: int = PARTS[part]["sets"][mini(_level, Level.HIGH)]
		_set[part] = clampi(GameSettings.graphics(String(part), usual), 0, (PARTS[part]["choices"] as Array).size() - 1) if _level == Level.OWN else usual


# ---------------------------------------------------------------- choosing

## Low, Medium or High. `by_player` false: the game itself chose, and may choose again.
static func set_level(to: int, by_player: bool = true) -> void:
	_read()
	if to == Level.OWN: # as it is now, to be changed part by part
		_level = to
	else:
		_level = clampi(to, 0, Level.HIGH)
		for part: StringName in PARTS:
			_set[part] = PARTS[part]["sets"][_level]
	_keep(by_player)


static func set_part(part: StringName, to: int) -> void:
	_read()
	_set[part] = clampi(to, 0, (PARTS[part]["choices"] as Array).size() - 1)
	_level = Level.OWN
	for l in [Level.LOW, Level.MEDIUM, Level.HIGH]: # the same as one of the three?
		if PARTS.keys().all(func(p: StringName) -> bool: return PARTS[p]["sets"][l] == _set[p]):
			_level = l
	_keep(true)


static func _keep(by_player: bool) -> void:
	var all := {"level": _level, "chosen": by_player or GameSettings.graphics("chosen", 0) > 0}
	for part: StringName in PARTS:
		all[String(part)] = _set[part]
	GameSettings.keep_graphics(all)
	if is_instance_valid(_one):
		_one.apply()


# ---------------------------------------------------------------- which graphics chip

static var _chip: String = "?"

## The graphics chip the game is drawn with, as the PC calls it ("" when it won't say).
static func chip() -> String:
	if _chip != "?":
		return _chip
	_chip = RenderingServer.get_video_adapter_name()
	if OS.has_feature("web"):
		_chip = str(JavaScriptBridge.eval("(function(){try{var g=document.getElementById('canvas').getContext('webgl2');var e=g.getExtension('WEBGL_debug_renderer_info');return String(g.getParameter(e?e.UNMASKED_RENDERER_WEBGL:g.RENDERER));}catch(x){return '';}})()"))
	return _chip


## Its name without the rest: "ANGLE (NVIDIA, NVIDIA GeForce RTX 5070 (0x00002F04) Direct3D11 vs_5_0 ps_5_0, D3D11)" -> "NVIDIA GeForce RTX 5070".
static func short_chip(name_: String) -> String:
	var t := name_
	if t.begins_with("ANGLE (") and t.contains(", "):
		t = t.trim_prefix("ANGLE (").split(", ")[1]
	for end: String in [" (0x", " Direct3D", " OpenGL", "/PCIe", ", or similar"]:
		if t.contains(end):
			t = t.left(t.find(end))
	return t.strip_edges()


## The picture is worked out without any graphics chip: very slow.
static func is_software(name_: String) -> bool:
	var t := name_.to_lower()
	return ["swiftshader", "llvmpipe", "softpipe", "basic render", "software"].any(func(s: String) -> bool: return t.contains(s))


## A small one inside the processor.
static func is_small(name_: String) -> bool:
	var t := name_.to_lower()
	return t.contains("radeon(tm) graphics") or t.contains("radeon graphics") or t.contains("vega") or (t.contains("intel") and not t.contains("arc")) or t.contains("adreno") or t.contains("mali")


# ---------------------------------------------------------------- the node

func _init() -> void:
	name = "Graphics"
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_one = self
	if _may_choose() and (is_software(chip()) or is_small(chip())):
		set_level(Level.LOW, false)
	_fill_window()
	get_viewport().size_changed.connect(_fit.call_deferred)
	apply.call_deferred()


func _exit_tree() -> void:
	get_tree().root.canvas_cull_mask |= TUFTS
	if _one == self:
		_one = null


## The game chooses only for somebody who plays, and only until he has chosen himself.
func _may_choose() -> bool:
	return DisplayServer.get_name() != "headless" and get_tree().get_script() == null and GameSettings.graphics("chosen", 0) == 0


func apply() -> void:
	_fit()
	for n in get_tree().get_nodes_in_group(&"water_reflections"):
		(n as CanvasItem).visible = reflects()
		n.set_process(reflects())
	var map := get_tree().get_first_node_in_group(&"world_ground")
	var edges := map.get_parent().get_node_or_null(^"Atmosphere") if map else null
	if edges: # (the dark edges of the screen: a whole screen of it)
		edges.set(&"visible", of(&"effects") > 0)
	for n in get_tree().get_nodes_in_group(&"ground_cover"):
		thin(n as Node2D)
	changed.emit()


## One small plant: seen or not.
static func thin(plant: Node2D) -> void:
	var s := plant.get_node_or_null(^"Sprite") as CanvasItem if plant else null
	if s:
		s.visibility_layer = TUFTS
		s.visible = grows(plant.global_position if plant.is_inside_tree() else plant.position)


var _window: Vector2i

## The whole window is the game's, whatever its shape: an art pixel is as many whole screen pixels as 640 x 360 fit into it, and what is left shows more land.
func _fill_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var root := get_tree().root
	var many := maxi(mini(root.size.x / 640, root.size.y / 360), 1)
	var shows := Vector2i(maxi(root.size.x / many, 640), maxi(root.size.y / many, 360))
	if root.content_scale_size != shows:
		root.content_scale_size = shows


## Draws everything in fewer pixels and lays it large over the window (the window, the mouse and every place in the game stay as they are).
func _fit() -> void:
	var root := get_tree().root
	var large := root.get_stretch_transform().get_scale().x
	var want := minf(float(PIXELS[of(&"sharp")]) / maxf(large, 0.01), 1.0)
	if want >= 1.0 and _scaled >= 1.0:
		return
	_scaled = want
	_size = root.size
	var rid := root.get_viewport_rid()
	var small := Vector2i((Vector2(root.size) * want).round())
	RenderingServer.viewport_set_size(rid, small.x, small.y)
	RenderingServer.viewport_set_global_canvas_transform(rid, root.get_final_transform().scaled(Vector2(small) / Vector2(root.size)))
	RenderingServer.viewport_attach_to_screen(rid, Rect2(Vector2.ZERO, root.size), root.get_window_id())


## How much more than the viewport's own rectangle is seen on each side, in its px: in the browser the picture goes on into the margins of a window
## that isn't a whole number of times 640 x 360.
static func margin(view: Viewport) -> Vector2:
	return ((Vector2(view.get_window().size) / view.get_stretch_transform().get_scale().x - view.get_visible_rect().size) / 2.0).max(Vector2.ZERO).min(Vector2(400, 400))


## All that is seen of the world.
static func whole(view: Viewport) -> Rect2:
	var m := margin(view)
	return view.get_canvas_transform().affine_inverse() * view.get_visible_rect().grow_individual(m.x, m.y, m.x, m.y)


## Screen pixels to an art pixel as it is drawn now.
static func pixels(view: Viewport) -> float:
	return view.get_stretch_transform().get_scale().x * (_one._scaled if is_instance_valid(_one) else 1.0)


func _process(delta: float) -> void:
	var root := get_tree().root
	if root.size != _window: # (looked at, not told: Godot says nothing when only the shape of the window changes)
		_window = root.size
		_fill_window()
		_fit.call_deferred()
	if bool(root.canvas_cull_mask & TUFTS) == CameraZoom.aloft:
		root.canvas_cull_mask ^= TUFTS
	if _level == Level.LOW or not _may_choose_now:
		return
	if get_tree().paused or delta > 0.5 or not DisplayServer.window_is_focused():
		_wait = maxf(_wait, 3.0)
		return
	if _wait > 0.0:
		_wait -= delta
		_watched = 0.0
		_frames = 0
		return
	_watched += delta
	_frames += 1
	if _watched < WATCH:
		return
	var rate := _frames / _watched
	_watched = 0.0
	_frames = 0
	if rate < mini(FrameRate.now(), 60) * 0.72:
		set_level(level() - 1 if level() != Level.OWN else Level.LOW, false)
		_wait = SETTLE
		_tell()


var _may_choose_now: bool:
	get:
		if _checked <= 0:
			_checked = 120
			_may = _may_choose()
		_checked -= 1
		return _may
var _checked: int = 0
var _may: bool = false


func _tell() -> void:
	var him := get_tree().get_first_node_in_group(&"player") as Player
	if him:
		SpeechBubble.say(him, "Graphics set to %s. Change it in Display." % NAMES[level()], 60.0, 4.0)
