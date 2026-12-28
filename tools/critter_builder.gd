extends SceneTree
## Makes the SpriteFrames of the animals of tools/make_critter_art.py (always), and the CritterData of the farm's (once; docs/critters.md).
## godot --headless --path . --script res://tools/critter_builder.gd

const FPS := {"rabbit": {"idle": 1.3, "move": 13.0}, "squirrel": {"idle": 1.7, "move": 13.0}, "crow": {"idle": 2.2, "move": 7.0, "flee": 10.0}, "barn_owl": {"idle": 0.6, "sleep": 1.0, "move": 7.0},
	"sparrow": {"idle": 1.6, "peck": 6.0, "move": 8.0, "flee": 18.0}, "field_mouse": {"idle": 2.0, "move": 14.0}, "snail": {"idle": 1.0, "move": 1.6, "hide": 1.0}, "grasshopper": {"idle": 1.0, "move": 12.0},
	"butterfly": {"idle": 9.0, "move": 11.0}, "white_butterfly": {"idle": 7.0, "move": 9.0}, "bee": {"idle": 1.0, "move": 24.0}, "ladybird": {"idle": 1.0, "move": 5.0, "flee": 1.0}, "earthworm": {"idle": 3.0, "move": 5.0}}
const NEW := { # id: [name, speed, flee speed, flee radius, day phases, idle sound, flee sound]
	"barn_owl": ["Barn Owl", 52.0, 80.0, 34.0, [&"day", &"dusk", &"night"], &"owl_screech", &""],
	"sparrow": ["House Sparrow", 16.0, 105.0, 40.0, [&"day"], &"sparrow_chirp", &"sparrow_chirp"],
	"field_mouse": ["Field Mouse", 46.0, 85.0, 44.0, [&"day", &"dusk", &"night"], &"", &"mouse_squeak"],
	"snail": ["Garden Snail", 0.9, 0.9, 20.0, [&"day", &"dusk", &"night"], &"", &""],
	"grasshopper": ["Grasshopper", 80.0, 80.0, 0.0, [&"day", &"dusk"], &"", &""],
	"white_butterfly": ["Cabbage White", 15.0, 45.0, 24.0, [&"day"], &"", &""],
	"bee": ["Honey Bee", 34.0, 60.0, 0.0, [&"day"], &"bee_buzz", &""],
	"ladybird": ["Ladybird", 2.6, 34.0, 12.0, [&"day"], &"", &""],
}


func _initialize() -> void:
	for id: String in FPS:
		var dir := "res://assets/art/critters/%s/" % id
		var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "frames.json"))
		var cell := Vector2(info["cell"][0], info["cell"][1])
		var frames := SpriteFrames.new()
		frames.remove_animation(&"default")
		for clip: String in info["anims"]:
			frames.add_animation(clip)
			frames.set_animation_speed(clip, FPS[id][clip])
			for i in int(info["anims"][clip]):
				var a := AtlasTexture.new()
				a.atlas = load(dir + clip + ".png")
				a.region = Rect2(i * cell.x, 0, cell.x, cell.y)
				frames.add_frame(clip, a)
		var at := dir + id + "_frames.tres"
		ResourceSaver.save(frames, at)
		frames.take_over_path(at)
		var path := "res://data/critters/%s.tres" % id
		var d: CritterData = load(path) if ResourceLoader.exists(path) else CritterData.new()
		if NEW.has(id) and d.id == &"":
			var row: Array = NEW[id]
			d.id = StringName(id)
			d.kind = &"butterfly" if id == "white_butterfly" else StringName(id)
			d.display_name = row[0]
			d.move_speed = row[1]
			d.flee_speed = row[2]
			d.flee_radius = row[3]
			d.active.assign(row[4])
			d.idle_sound = row[5]
			d.flee_sound = row[6]
			if id == "white_butterfly":
				d.habitat = &"plant"
				d.max_near = 2
				d.wander_radius = 40.0
				d.idle_time = Vector2(1, 2.5)
		if id == "butterfly":
			d.tints = [] as Array[Color] # (it has its own colours now)
			d.max_near = 4
		d.display_name = {"rabbit": "Brown Hare", "squirrel": "Red Squirrel", "crow": "Carrion Crow", "butterfly": "Tortoiseshell"}.get(id, d.display_name)
		d.frames = frames
		d.sprite_offset = Vector2(0, cell.y / 2.0 - float(info["base"]))
		print(id, " ", error_string(ResourceSaver.save(d, path)))
	quit()
