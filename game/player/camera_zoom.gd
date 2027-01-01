class_name CameraZoom
extends Node
## Zooming the view with the mouse wheel (or = and -). Child of the local Player, made by him.
## The steps are whole screen pixels per art pixel (1080p: 2, 3, 4, 5, 6), so the art stays crisp at
## every step; between two steps it glides. The chosen step is kept between sessions (GameSettings).
## Anything that counts on how much of the world is on screen asks wide() (1 at the usual view, 2 when
## twice as much shows each way) or the canvas transform, never 640x360.

const FARTHEST := 0.5
const NEAREST := 2.0
const SKY := 0.64
const SOAR := 3.2 ## the same, on the way up into the air and down
const GLIDE := 14.0 ## how fast the view reaches the chosen step
const NOTCH := 0.05 ## seconds between two steps (touchpads send a flood of wheel events)

static var now: float = 1.0 ## the zoom drawn at this moment
static var goal: float = 1.0 ## the step it is heading for
static var spread: float = 1.0 ## how much more than 640 x 360 the window shows (its shape: the longer side)
static var close: bool = false ## he talks to somebody: the view goes in (Conversation)
static var aloft: bool = false ## he flies: the land lies far below (Mount), whatever step he chose

static var giant: Node2D ## something as high as a tree is after him: the view goes a step or two out, and up toward it (`toward_giant`)
static var _lean := Vector2.ZERO

var camera: Camera2D
var _wait: float = 0.0
var _save_left: float = 0.0
var _soaring: bool = false


## How much further than usual the view reaches (1 .. 1 / FARTHEST).
static func wide() -> float:
	return maxf(1.0, 1.0 / minf(now, goal)) * spread


## The view from up there, always the same one (Manny: one height, one view): a step further out than usual, in whole screen pixels. Drawn in few
## pixels for a slow PC (Graphics) it stays as it is on the ground: a step out would be four times the land.
static func sky(pixels: float) -> float:
	var whole := maxi(roundi(pixels), 1)
	if whole <= 2 and Graphics.level() == Graphics.Level.LOW:
		return 1.0
	return maxf(roundf(whole * SKY), 1.0) / whole if whole > 1 else SKY


## The zooms on offer when one art pixel is `pixels` screen pixels at the usual view.
static func steps(pixels: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var whole := maxi(roundi(pixels), 1)
	if whole == 1:
		return PackedFloat32Array([FARTHEST, 1.0, NEAREST])
	var stride := maxi(roundi(whole / 3.5), 1)
	var n := whole
	while n - stride >= whole * FARTHEST:
		n -= stride
	while n <= whole * NEAREST:
		out.append(float(n) / whole)
		n += stride
	return out


## Emitters that fill the view: `amount` of them at the usual view, more when more of the world shows.
static func fill(p: CPUParticles2D, amount: int, shrink: bool = false) -> void:
	var area := spread / (goal * goal)
	var want := maxi(roundi(amount * clampf(area, 0.25 if shrink else 1.0, 2.5) * Graphics.share(&"effects")), 1)
	if p.amount != want:
		var on := p.emitting
		p.amount = want
		p.restart()
		p.emitting = on


static func faces_giant() -> bool:
	return is_instance_valid(giant) and giant.is_inside_tree()


## The view while a giant is after him: one step out, where a step is a small one and the PC can do it (on a small window it would be four times the land).
func _before_giant() -> float:
	return _nearest(0.72) if roundi(Graphics.pixels(get_viewport())) > 2 and Graphics.level() != Graphics.Level.LOW else goal


## How far the view is moved so that he and the giant's head are both in it (whole px, gliding).
static func toward_giant(from: Vector2, delta: float) -> Vector2:
	var to := Vector2.ZERO
	if faces_giant():
		to = ((giant.global_position + Vector2(0, -115) - from) * 0.5).limit_length(125.0)
	if _lean == to:
		return to
	_lean = _lean.lerp(to, 1.0 - exp(-2.6 * delta))
	if _lean.distance_to(to) < 0.6:
		_lean = to
	return _lean.round()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	aloft = false
	close = false
	giant = null
	_lean = Vector2.ZERO
	goal = _nearest(GameSettings.zoom())
	now = goal
	_apply()
	get_viewport().size_changed.connect(func() -> void: goal = _nearest(goal))


## One step closer (+1) or further away (-1). False at the end of the range.
func step(by: int) -> bool:
	if _wait > 0.0 or aloft or close:
		return false
	var all := _steps_now()
	var i := all.find(_nearest(goal)) + by
	if i < 0 or i >= all.size():
		return false
	set_zoom(all[i])
	_wait = NOTCH
	return true


func set_zoom(to: float, at_once: bool = false) -> void:
	goal = _nearest(to)
	_save_left = 1.0
	if at_once:
		now = goal
		_apply()


func _process(delta: float) -> void:
	var shown := get_viewport().get_visible_rect().size
	spread = maxf(maxf(shown.x / 640.0, shown.y / 360.0), 1.0)
	_wait = maxf(_wait - delta, 0.0)
	if _save_left > 0.0:
		_save_left -= delta
		if _save_left <= 0.0:
			GameSettings.set_zoom(goal)
	var to := sky(Graphics.pixels(get_viewport())) if aloft else (_nearest(NEAREST) if close else (minf(goal, _before_giant()) if faces_giant() else goal))
	if now == to:
		_soaring = aloft or close
		return
	_soaring = _soaring or aloft or close
	now = lerpf(now, to, 1.0 - exp(-(SOAR if _soaring else GLIDE) * delta))
	if absf(now - to) < 0.004:
		now = to
	_apply()


func _apply() -> void:
	if camera:
		camera.zoom = Vector2(now, now)


func _steps_now() -> PackedFloat32Array:
	return steps(Graphics.pixels(get_viewport()))


func _nearest(to: float) -> float:
	var best := 1.0
	for z in _steps_now():
		if absf(z - to) < absf(best - to):
			best = z
	return best
