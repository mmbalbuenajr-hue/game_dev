class_name FlightSky
extends Node2D
## What is about him up in the air: shreds of cloud below the griffin that pass faster than the land (they hang between),
## a few faint ones over it, and the wind. Made by Mount when it takes off, gone when it is down. Only for the
## player who flies.

const ART := preload("res://assets/art/mounts/griffin/clouds.png")
const CLOUD := Vector2(96, 48)
const UNDER := 11
const OVER := 4

var mount: Mount
var _over: Node2D
var _wind: AudioStreamPlayer
var _seed: float = randf() * 1000.0
var _t: float = 0.0


func _ready() -> void:
	name = "FlightSky"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	z_index = Mount.ALOFT - 4
	_over = Node2D.new()
	_over.z_index = 8
	_over.draw.connect(func() -> void: _clouds(_over, OVER, 1.4, 0.38, 1.5, 50.0))
	add_child(_over)
	_wind = AudioStreamPlayer.new()
	_wind.stream = load("res://assets/audio/sfx/high_wind_1.wav")
	_wind.bus = &"SFX"
	_wind.volume_db = -60.0
	_wind.finished.connect(_wind.play)
	add_child(_wind)
	_wind.play()


func _process(delta: float) -> void:
	if not is_instance_valid(mount) or not mount.is_airborne():
		if is_instance_valid(mount):
			mount._sky = null
		queue_free()
		return
	_t += delta
	_wind.volume_db = linear_to_db(maxf(mount.air * (0.10 + 0.40 * mount.velocity.length() / mount.data.dive_speed), 0.001))
	_wind.pitch_scale = 0.85 + 0.35 * mount.velocity.length() / mount.data.dive_speed
	queue_redraw()
	_over.queue_redraw()


func _draw() -> void:
	_clouds(self, UNDER, 0.45, 0.6, 1.0, 0.0)


## `past`: how much faster than the land they go by. They come round again beyond the edge of the view.
func _clouds(on: Node2D, n: int, past: float, alpha: float, large: float, salt: float) -> void:
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
	var k := 1.0 / CameraZoom.now
	var size := CLOUD * k * large
	var field := view.size + size * 2.0
	var shift := view.get_center() * (1.0 + past) - Vector2(_t * 9.0, _t * 2.0) * k
	for i in n:
		var r := Vector2(fposmod(sin((i + 1) * 12.9898 + _seed + salt) * 43758.5453, 1.0), fposmod(sin((i + 1) * 78.233 + _seed + salt) * 12543.123, 1.0))
		var at := Vector2(fposmod(r.x * field.x - shift.x, field.x), fposmod(r.y * field.y - shift.y, field.y)) + view.position - size
		on.draw_texture_rect_region(ART, Rect2(at.round(), size), Rect2(Vector2(i % 4 * CLOUD.x, 0), CLOUD), Color(1, 1, 1, alpha * mount.air))
