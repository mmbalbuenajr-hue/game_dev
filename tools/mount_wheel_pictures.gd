extends SceneTree
## The pictures of MountWheel, one row in its order. Needs a screen: godot --path . --script res://tools/mount_wheel_pictures.gd (run it after a beast's looks change).


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ids := MountWheel.all()
	var size := int(MountWheel.PIC)
	var foot := Vector2i(size / 2, size - 12)
	var out := Image.create(size * ids.size(), size, false, Image.FORMAT_RGBA8)
	for i in ids.size():
		var kind := Stable.kind(ids[i])
		var im: Image
		var at: Vector2i
		if kind.beast or kind.flies:
			var rig := GriffinRig.new() if kind.flies else BeastRig.new(ids[i])
			root.add_child(rig)
			rig.gait.hold(1.0, 0.1, 0.0, kind.trot_speed, kind.gallop_speed, &"", 0.0)
			rig.show_now(&"south_east")
			for n in 4:
				await process_frame
			im = rig.picture().get_image()
			at = Vector2i(rig.feet_at)
			im = im.get_region(Rect2i(Vector2i.ZERO, rig.cell))
			rig.queue_free()
		else:
			var sheet: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(kind.sheet))
			var cell := int(sheet["cell"])
			im = Image.load_from_file(ProjectSettings.globalize_path("%s/idle.png" % kind.art)).get_region(Rect2i(0, cell, cell, cell))
			at = Vector2i(int(sheet["foot"][0]), int(sheet["foot"][1]))
		im.convert(Image.FORMAT_RGBA8)
		out.blend_rect(im, Rect2i(at - foot, Vector2i(size, size)), Vector2i(i * size, 0))
	out.save_png("res://assets/art/mounts/wheel.png")
	quit()
