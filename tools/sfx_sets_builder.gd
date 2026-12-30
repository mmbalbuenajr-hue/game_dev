extends SceneTree
## An AudioStreamRandomizer (assets/audio/sfx/<set>.tres) for every set of make_sfx.py that has none yet. After the import of new sounds:
## godot --headless --path . --script res://tools/sfx_sets_builder.gd

func _initialize() -> void:
	var dir := "res://assets/audio/sfx/"
	var found := {}
	for f in ResourceLoader.list_directory(dir):
		if f.ends_with("_1.wav"):
			found[f.trim_suffix("_1.wav")] = true
	for id: String in found:
		if ResourceLoader.exists(dir + id + ".tres"):
			continue
		var r := AudioStreamRandomizer.new()
		r.random_pitch = 1.08
		var i := 1
		while ResourceLoader.exists(dir + "%s_%d.wav" % [id, i]):
			r.add_stream(-1, load(dir + "%s_%d.wav" % [id, i]))
			i += 1
		print(id, " ", i - 1, " ", error_string(ResourceSaver.save(r, dir + id + ".tres")))
	quit()
