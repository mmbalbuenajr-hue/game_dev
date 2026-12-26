extends SceneTree
## Makes the river birds' SpriteFrames and CritterData once (docs/rivers.md, "Alive"); what is there already is kept.
## godot --headless --path . --script res://tools/river_life_builder.gd

const FPS := {"idle": 3.0, "move": 5.0, "move_n": 5.0, "move_s": 5.0, "dip": 3.0, "flee": 10.0, "strike": 6.0, "miss": 6.0, "fish": 4.0, "dive": 1.0}
const ALL: Array[StringName] = [&"day", &"dusk", &"night"]
const LIGHT: Array[StringName] = [&"day", &"dusk"]
const BIRDS := [ # id, name, kind, max near, chance, speed, flee speed, flee radius, idle, active, idle sound, flee sound
	["duck", "Duck", &"duck", 2, 0.12, 15.0, 95.0, 70.0, Vector2(3, 8), ALL, &"duck_quack", &"duck_quack"],
	["duck_hen", "Duck", &"duck", 0, 1.0, 15.0, 95.0, 70.0, Vector2(3, 8), ALL, &"duck_quack", &""],
	["duckling", "Duckling", &"duck", 0, 1.0, 14.0, 60.0, 70.0, Vector2(3, 8), ALL, &"", &""],
	["heron", "Grey Heron", &"heron", 1, 0.03, 7.0, 90.0, 105.0, Vector2(4, 9), LIGHT, &"", &"heron_call"],
	["kingfisher", "Kingfisher", &"kingfisher", 1, 0.04, 90.0, 150.0, 62.0, Vector2(3, 7), LIGHT, &"kingfisher_call", &"kingfisher_call"],
]


func _initialize() -> void:
	for b: Array in BIRDS:
		var id: String = b[0]
		var dir := "res://assets/art/critters/%s/" % id
		var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "frames.json"))
		var cell: float = info["cell"][0]
		var frames := SpriteFrames.new()
		frames.remove_animation(&"default")
		for clip: String in info["anims"]:
			frames.add_animation(clip)
			frames.set_animation_speed(clip, FPS[clip])
			frames.set_animation_loop(clip, clip not in ["strike", "miss"])
			for i in int(info["anims"][clip]):
				var a := AtlasTexture.new()
				a.atlas = load(dir + clip + ".png")
				a.region = Rect2(i * cell, 0, cell, cell)
				frames.add_frame(clip, a)
		var at := dir + id + "_frames.tres"
		ResourceSaver.save(frames, at)
		frames.take_over_path(at)
		var path := "res://data/critters/%s.tres" % id
		if ResourceLoader.exists(path):
			continue
		var d := CritterData.new()
		d.id = StringName(id)
		d.display_name = b[1]
		d.kind = b[2]
		d.frames = frames
		d.sprite_offset = Vector2(0, cell / 2.0 - float(info["base"]))
		d.habitat = &"water"
		d.max_near = b[3]
		d.chance = b[4]
		d.move_speed = b[5]
		d.flee_speed = b[6]
		d.flee_radius = b[7]
		d.idle_time = b[8]
		d.active.assign(b[9])
		d.wander_radius = 90.0
		d.idle_sound = b[10]
		d.flee_sound = b[11]
		print(id, " ", error_string(ResourceSaver.save(d, path)))
	_frog()
	quit()


## The frog's own new, small pictures.
func _frog() -> void:
	var dir := "res://assets/art/critters/frog/"
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "frames.json"))
	var cell: float = info["cell"][0]
	var frames := load(dir + "frog_frames.tres") as SpriteFrames
	for clip: String in info["anims"]:
		frames.clear(clip)
		frames.set_animation_speed(clip, 4.0 if clip == "idle" else 9.0)
		for i in int(info["anims"][clip]):
			var a := AtlasTexture.new()
			a.atlas = load(dir + clip + ".png")
			a.region = Rect2(i * cell, 0, cell, cell)
			frames.add_frame(clip, a)
	ResourceSaver.save(frames, dir + "frog_frames.tres")
	var d := load("res://data/critters/frog.tres") as CritterData
	d.sprite_offset = Vector2(0, cell / 2.0 - float(info["base"]))
	ResourceSaver.save(d, "res://data/critters/frog.tres")
