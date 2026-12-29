extends SceneTree
## The Storm Sovereign's armor as data (docs/combat.md "Storm Sovereign"): the SpriteFrames of its three layers, cut from the sheets of
## tools/make_sovereign_armor.py with the timing of his own clips, an empty body for under a whole suit, and what the
## three pieces are called. Run after that tool and an import:
##   godot --headless --path . --script res://tools/sovereign_builder.gd

const ART := "res://assets/art/characters/peasant/paperdoll/sovereign_%s.png"
const TABLE := "res://assets/art/characters/peasant/paperdoll/source/sovereign/sheets.json"
const OUT := "res://data/player/paperdoll/%s_frames.tres"
const BODY := "res://data/player/paperdoll/headless_frames.tres"
const PIECES := {
	"storm_helm": ["helm", "Sovereign Helm", "A drake's horned helm. The slit never goes dark, and lightning circles behind it."],
	"storm_plate": ["chest", "Sovereign Plate", "Ivory scales round a storm-stone that beats like a heart. Its cape ends in a thundercloud."],
	"storm_greaves": ["legs", "Sovereign Greaves", "Ivory scales over dark cloth. Sparks jump where you step."],
}


func _initialize() -> void:
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TABLE))
	var body := load(BODY) as SpriteFrames
	for id: String in PIECES:
		var part: String = PIECES[id][0]
		var frames := _frames(body, load(ART % part), table["parts"][part], int(table["frame"]))
		frames.set_meta(&"fine", float(table["fine"]))
		_save(frames, OUT % ("sovereign_" + part))
		var item := load("res://data/items/%s.tres" % id) as ItemData
		item.display_name = PIECES[id][1]
		item.description = PIECES[id][2]
		item.layer_frames = load(OUT % ("sovereign_" + part))
		item.living = &"storm"
		item.suit = "sovereign"
		_save(item, item.resource_path)
	var blank := Image.create_empty(48, 48, false, Image.FORMAT_RGBA8)
	var nothing := ImageTexture.create_from_image(blank)
	var none := SpriteFrames.new()
	none.remove_animation(&"default")
	for anim in body.get_animation_names():
		_clip(none, body, anim)
		for i in body.get_frame_count(anim):
			none.add_frame(anim, nothing, body.get_frame_duration(anim, i))
	_save(none, OUT % "nobody")
	var set_ := load("res://data/sets/storm.tres") as ArmorSet
	set_.display_name = "Storm Sovereign"
	_save(set_, set_.resource_path)
	print("storm sovereign built")
	quit()


func _clip(to: SpriteFrames, body: SpriteFrames, anim: StringName) -> void:
	to.add_animation(anim)
	to.set_animation_speed(anim, body.get_animation_speed(anim))
	to.set_animation_loop(anim, body.get_animation_loop(anim))


func _frames(body: SpriteFrames, sheet: Texture2D, table: Dictionary, wide: int) -> SpriteFrames:
	var out := SpriteFrames.new()
	out.remove_animation(&"default")
	var made := {}
	for anim in body.get_animation_names():
		_clip(out, body, anim)
		var cut := String(anim)
		var clip := ""
		var side := ""
		for name: String in table: # "walk_south_east" -> walk, south_east
			if cut.begins_with(name + "_") and (table[name] as Dictionary).has(cut.trim_prefix(name + "_")) and name.length() > clip.length():
				clip = name
				side = cut.trim_prefix(name + "_")
		if clip == "":
			push_error("no pictures for %s" % anim)
			continue
		var boxes: Array = table[clip][side]
		for i in body.get_frame_count(anim):
			var b: Array = boxes[int((body.get_frame_texture(anim, i) as AtlasTexture).region.position.x) / 48]
			if not made.has(str(b)):
				var t := AtlasTexture.new()
				t.atlas = sheet
				t.region = Rect2(b[0], b[1], b[2], b[3])
				t.margin = Rect2(b[4], b[5], wide - int(b[2]), wide - int(b[3]))
				made[str(b)] = t
			out.add_frame(anim, made[str(b)], body.get_frame_duration(anim, i))
	return out


func _save(r: Resource, path: String) -> void:
	var err := ResourceSaver.save(r, path)
	if err != OK:
		push_error("%s: %s" % [path, error_string(err)])
