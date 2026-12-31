extends SceneTree
## Packs what tools/make_voices.py worked out (/tmp/voices) into assets/audio/voices/<id>.res.


func _initialize() -> void:
	for file in DirAccess.get_files_at("/tmp/voices"):
		if not file.ends_with(".raw"):
			continue
		var id := file.get_basename()
		var about: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/tmp/voices/%s.json" % id))
		var b := VoiceBank.new()
		b.rate = int(about["rate"])
		for s: String in about["sounds"]:
			b.sounds[s] = Vector2i(int(about["sounds"][s][0]), int(about["sounds"][s][1]))
		b.data = FileAccess.get_file_as_bytes("/tmp/voices/" + file)
		ResourceSaver.save(b, "res://assets/audio/voices/%s.res" % id, ResourceSaver.FLAG_COMPRESS)
	print("voices packed")
	quit()
