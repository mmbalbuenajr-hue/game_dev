extends SceneTree
## Looks at a monster's clips without the game: every clip a row, moments of it side by side, another facing each row -> /tmp/strip.png
## xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/clip_strip.gd -- <monster file> [facing] [clip ...]

const N := 9


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var args := OS.get_cmdline_user_args()
	var d := load("res://data/monsters/%s.tres" % args[0]) as MonsterData
	var facings: Array = [args[1]] if args.size() > 1 and args[1] != "all" else ["south", "south_east", "east", "north_east", "north", "west"]
	var stage := GoblinStage.fitting(self, d.bulk)
	while not GoblinMoves.fetch(d):
		pass
	var rig := stage.claim(d.bulk != 0 or true if d.bulk < 2 else false, d.body)
	rig.wear(GoblinLook.of(d.body, int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 3, d))
	var clips: Array = args.slice(2) if args.size() > 2 else GoblinMoves._clips[rig.look.stance].keys()
	var side := int(rig.square.size.x)
	var cut := Rect2i(0, 0, side, side) if d.bulk < 2 else Rect2i(int(OS.get_environment("X0")) if OS.has_environment("X0") else 60, 60, 280, 260)
	if d.bulk < 2:
		cut = Rect2i(40, 46, 80, 80) if d.shadow_width < 40.0 else Rect2i(10, 10, 140, 130)
	var sheet := Image.create(cut.size.x * N, cut.size.y * clips.size(), false, Image.FORMAT_RGBA8)
	sheet.fill(Color("4a5a48"))
	for y in clips.size():
		var c := GoblinMoves.clip(rig.look.stance, clips[y])
		for x in N:
			rig.clip = clips[y]
			rig.time = c.long * x / float(N if c.loop else N - 1)
			rig.facing = facings[y % facings.size()]
			rig._blend = 0.0
			rig._clip = rig.clip
			rig.pose_now(0.0)
			stage.touch()
			await process_frame
			await process_frame
			await process_frame
			var im := stage.picture(rig).atlas.get_image()
			im.convert(Image.FORMAT_RGBA8)
			sheet.blend_rect(im, Rect2i(Vector2i(rig.square.position) + cut.position, cut.size), Vector2i(x * cut.size.x, y * cut.size.y))
	var k := int(OS.get_environment("K")) if OS.has_environment("K") else 2
	sheet.resize(sheet.get_width() * k, sheet.get_height() * k, Image.INTERPOLATE_NEAREST)
	sheet.save_png("/tmp/strip.png")
	print("> ", clips)
	quit()
