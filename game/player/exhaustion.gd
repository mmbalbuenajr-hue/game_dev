class_name Exhaustion
extends Node2D
## What being out of stamina looks and sounds like (child of the Player, made by him): he pants (breath
## puffs at his mouth, a panting sound; Player plays his idle fast) and, if the setting is on
## (GameSettings.tired_vignette), a soft white closes in round the screen's edges and pulses with his
## breath. It goes when his stamina is back above Player.sprint_recover_stamina.

const BREATH := 0.62 ## s per breath
const EDGE := """shader_type canvas_item;
uniform float amount = 0.0;
void fragment() {
	vec2 p = abs(UV - 0.5) * 2.0;
	float edge = smoothstep(0.62, 1.25, length(p * vec2(0.86, 0.95)));
	COLOR = vec4(0.93, 0.94, 0.96, edge * amount);
}"""

var _player: Player
var _t: float = 0.0
var _level: float = 0.0
var _puffs: CPUParticles2D
var _edge: ColorRect
var _sound: AudioStreamPlayer2D


func _ready() -> void:
	_player = get_parent() as Player
	_puffs = CPUParticles2D.new()
	_puffs.emitting = false
	_puffs.one_shot = true
	_puffs.amount = 4
	_puffs.lifetime = 0.55
	_puffs.explosiveness = 0.7
	_puffs.spread = 18.0
	_puffs.initial_velocity_min = 9.0
	_puffs.initial_velocity_max = 17.0
	_puffs.gravity = Vector2(0, -12)
	_puffs.scale_amount_min = 1.0
	_puffs.scale_amount_max = 2.0
	_puffs.color = Color(0.9, 0.92, 0.95, 0.55)
	_puffs.z_index = 2
	add_child(_puffs)
	_sound = AudioStreamPlayer2D.new()
	_sound.stream = load("res://assets/audio/sfx/pant.tres")
	_sound.bus = &"SFX"
	_sound.volume_db = -7.0
	add_child(_sound)
	if _player.remote:
		return
	var layer := CanvasLayer.new()
	layer.layer = 6 # over the world and its vignette, under the HUD
	add_child(layer)
	_edge = ColorRect.new()
	_edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = EDGE
	_edge.material = mat
	_edge.visible = false
	layer.add_child(_edge)


func _process(delta: float) -> void:
	var on := _player.is_exhausted() and not _player.is_knocked_out()
	_level = move_toward(_level, 1.0 if on else 0.0, delta * (2.5 if on else 0.8))
	if on:
		_t += delta
		if _t >= BREATH:
			_t = 0.0
			_breathe()
	if _edge:
		_edge.visible = _level > 0.01 and GameSettings.tired_vignette()
		(_edge.material as ShaderMaterial).set_shader_parameter(&"amount", _level * (0.3 + 0.1 * cos(_t / BREATH * TAU)))


func _breathe() -> void:
	var ahead := Player.facing_vector(_player.facing)
	_puffs.position = Vector2(ahead.x * 6.0, -17.0 + ahead.y * 2.0)
	_puffs.direction = Vector2(ahead.x, -0.25)
	_puffs.visible = ahead.y > -0.9 # his back is turned
	_puffs.restart()
	_sound.play()


## How strong it shows now (0..1).
func level() -> float:
	return _level
