extends Node2D
## Bonfire: animated flames, a flickering warm light that matters most at night, rising sparks.
## A rest point (group rest_point): standing within rest_radius refills the player's potions.

@export var day_energy: float = 0.35
@export var night_energy: float = 1.15
## Standing this close (pixels) to the fire refills the player's potions.
@export var rest_radius: float = 40.0

var _t: float = 0.0
var _base_scale: float = 1.0

@onready var light: PointLight2D = $Light


func _ready() -> void:
	add_to_group(&"rest_point")
	_base_scale = light.texture_scale


func _process(delta: float) -> void:
	_t += delta
	var flicker := 1.0 + 0.08 * sin(_t * 9.3) + 0.05 * sin(_t * 23.1 + 1.7) + 0.04 * sin(_t * 4.1)
	var dark := GameClock.darkness()
	light.energy = lerpf(day_energy, night_energy, dark) * flicker
	light.texture_scale = _base_scale * (1.0 + 0.03 * sin(_t * 6.7))
