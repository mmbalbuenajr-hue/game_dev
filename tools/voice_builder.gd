extends SceneTree
## Packs what tools/make_voices.py made (/tmp/voices) into assets/audio/voices/<id>.res.


func _initialize() -> void:
	for id: String in DirAccess.get_directories_at("/tmp/voices"):
		var about: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/tmp/voices/%s.json" % id))
		var b := VoiceBank.new()
		for s: String in about:
			b.sounds[s] = [float(about[s]["s"]), String(about[s]["end"]), FileAccess.get_file_as_bytes("/tmp/voices/%s/%s.ogg" % [id, s])]
		ResourceSaver.save(b, "res://assets/audio/voices/%s.res" % id, ResourceSaver.FLAG_COMPRESS)
	print("voices packed")
	quit()
