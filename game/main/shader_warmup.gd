class_name ShaderWarmup
extends Node2D
## A shader is made ready by the graphics card the first time something is drawn with it, and that can hold the game up for a moment, in a browser most of
## all: at the first slash, the first goblin, the first rain. So right after the start each of them is drawn once, as a dot nobody sees, in the light of a
## lamp and without one. Then this goes. A new shader that isn't on the screen from the start: put it on the list.

const SHADERS: Array[Shader] = [
	preload("res://game/combat/bits.gdshader"), preload("res://game/combat/spell_arc.gdshader"), preload("res://game/combat/spell_ground.gdshader"),
	preload("res://game/combat/storm_ground.gdshader"), preload("res://game/combat/smoke_puff.gdshader"), preload("res://game/combat/light_fx.gdshader"),
	preload("res://game/monsters/goblins/goblin_skin.gdshader"), preload("res://game/monsters/goblins/goblin_stage.gdshader"),
	preload("res://game/items/living_metal.gdshader"), preload("res://game/items/storm_cape.gdshader"), preload("res://game/character/rig_stage.gdshader"),
	preload("res://game/character/rig_cape.gdshader"), preload("res://game/weather/puddle.gdshader"), preload("res://game/weather/weather_overlay.gdshader"),
	preload("res://game/water/wet.gdshader"), preload("res://game/water/river_wake.gdshader"), preload("res://game/world/sway.gdshader"),
	preload("res://game/world/tall_grass.gdshader"), preload("res://game/world/water_reflection.gdshader"), preload("res://game/ui/map_land.gdshader"),
	preload("res://game/mounts/ride.gdshader"), preload("res://game/home/roof_clip.gdshader"), preload("res://game/town/crops.gdshader"),
]
const START := 6 ## frames before the first
const STAYS := 3 ## frames each is drawn

var _frame: int = 0
var _next: int = 0
var _dots: Array = [] ## [node, node, frame it goes]
var _plain: CanvasLayer
var _white: ImageTexture


func _ready() -> void:
	name = "ShaderWarmup"
	if DisplayServer.get_name() == "headless":
		queue_free()
		return
	var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	_white = ImageTexture.create_from_image(img)
	_plain = CanvasLayer.new()
	_plain.layer = -90
	add_child(_plain)
	var lamp := PointLight2D.new()
	lamp.texture = _white
	lamp.texture_scale = 8.0
	lamp.energy = 0.01
	add_child(lamp)


func _process(_delta: float) -> void:
	_frame += 1
	var player := get_tree().get_first_node_in_group(&"player") as Node2D
	if player:
		global_position = player.global_position
	while not _dots.is_empty() and _dots[0][2] <= _frame:
		var old: Array = _dots.pop_front()
		(old[0] as Node).queue_free()
		(old[1] as Node).queue_free()
	if _frame < START:
		return
	if _next >= SHADERS.size():
		if _dots.is_empty():
			queue_free()
		return
	var stuff := ShaderMaterial.new()
	stuff.shader = SHADERS[_next]
	_next += 1
	var one: Array = []
	for holder: Node in [self, _plain]:
		var dot := Sprite2D.new()
		dot.texture = _white
		dot.scale = Vector2(0.3, 0.3)
		dot.modulate.a = 0.02 # (what can't be seen at all isn't drawn)
		dot.material = stuff
		holder.add_child(dot)
		one.append(dot)
	one.append(_frame + STAYS)
	_dots.append(one)
