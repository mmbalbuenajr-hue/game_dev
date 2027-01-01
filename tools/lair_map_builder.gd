extends SceneTree
## Works out once how far each spot of the land has turned into a giant's (Lairland, docs/factions.md "Lairlands") -> data/world/lairlands.res, an Image of one
## pixel for 2 x 2 tiles: R which land, G how much of it, B in what clumps things turn, A how deep in the old forest (Lairland.wild). Run it again whenever the lairs' places or the rivers change (factions_test says so):
##   godot --headless --path . --script res://tools/lair_map_builder.gd        (a picture to look at: /tmp/lairlands.png)

const C := Lairland.CELL


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	change_scene_to_file("res://game/main/main.tscn")
	for i in 30:
		await process_frame
	var gen := Wilds.of(self).gen
	var land := WildsGen.RECT
	var size := land.size / C
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var n := FastNoiseLite.new()
	n.seed = WildsGen.SEED + 31
	n.frequency = 1.0
	var keys := Lairland.LANDS.keys()
	for l: Array in Lairland._lairs:
		print("> ", l)
	for y in size.y:
		for x in size.x:
			var p := Vector2(land.position) + (Vector2(x, y) + Vector2(0.5, 0.5)) * C
			# the border bulges and draws in: great bays, smaller ones, a ragged hem
			var bent := p + Vector2(n.get_noise_2dv(p * 0.011), n.get_noise_2dv(p * 0.011 + Vector2(700, 0))) * 34.0 \
				+ Vector2(n.get_noise_2dv(p * 0.04 + Vector2(0, 300)), n.get_noise_2dv(p * 0.04 + Vector2(90, 900))) * 11.0 \
				+ Vector2(n.get_noise_2dv(p * 0.13), n.get_noise_2dv(p * 0.13 + Vector2(40, 40))) * 3.5
			var best := -INF
			var who := -1
			for l: Array in Lairland._lairs:
				var far: float = l[2]
				var d := bent.distance_to(l[0]) * (1.0 + 0.16 * n.get_noise_2dv(Vector2.from_angle((p - (l[0] as Vector2)).angle()) * 1.6 + (l[0] as Vector2)))
				var r := 1.0 - (d - float(l[3])) / (far - float(l[3]))
				var close := smoothstep(float(l[3]) * 0.9, float(l[3]) * 0.45, p.distance_to(l[0])) # all of it is his by the lair, however the border runs
				r = lerpf(r, 1.2, close)
				if r > best:
					best = r
					who = keys.find(l[1])
			var s := 0.0
			if best > -0.45:
				s = pow(clampf(best, 0.0, 1.0), 1.12)
				var id: StringName = keys[who]
				# it comes along the water first: the drowned and the mossy land far more than the others; roads hold it off a little
				var wet := exp(-maxf(gen.shore(p), 0.0) / 7.0)
				var near := smoothstep(-0.4, 0.15, best) * (1.0 - smoothstep(0.75, 1.0, best))
				s += wet * near * (0.30 if id in [&"drowned_king", &"ancient_shellback"] else 0.08)
				s -= exp(-gen.road(p) / 5.0) * near * 0.16
				# patches that have run ahead of the rest
				var spot := n.get_noise_2dv(p * 0.034 + Vector2(5000, 0)) + 0.35 * n.get_noise_2dv(p * 0.1)
				s = maxf(s, (spot - 0.42) * 1.3 * smoothstep(-0.42, 0.1, best))
			# the old forest round the town stays as it is
			var core := Rect2(WildsGen.CORE)
			var off := maxf(maxf(core.position.x - p.x, p.x - core.end.x), maxf(core.position.y - p.y, p.y - core.end.y))
			s *= smoothstep(0.0, 26.0, off)
			s = clampf(s, 0.0, 1.0)
			var clump := clampf(0.5 + 0.62 * n.get_noise_2dv(p * 0.075 + Vector2(0, 7000)) + 0.38 * n.get_noise_2dv(p * 0.21), 0.0, 1.0)
			# how deep in the old forest (Lairland.wild): by distance from the town, its border wanders; the roads keep a strip of it open
			var out := ((p - Rect2(TownPlan.TOWN).get_center()) * Vector2(1.0, 1.2)).length() + 90.0 * n.get_noise_2dv(p * 0.012 + Vector2(300, 2000)) + 30.0 * n.get_noise_2dv(p * 0.05 + Vector2(900, 0))
			var wild := smoothstep(125.0, 470.0, out) * (1.0 - 0.75 * exp(-maxf(gen.road(p), 0.0) / 6.0)) * smoothstep(0.0, 30.0, off)
			image.set_pixel(x, y, Color8((who + 1) * 30 if s > 0.0 else 0, roundi(s * 255.0), roundi(clump * 255.0), roundi(clampf(wild, 0.0, 1.0) * 255.0)))
	# (a pixel beside a land has none of it: the nearest one's number, so that nothing is cut off at the edge)
	ResourceSaver.save(image, Lairland.MAP)
	var look := Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
	for y in size.y:
		for x in size.x:
			var c := image.get_pixel(x, y)
			var who := roundi(c.r * 255.0) / 30 - 1
			var base := Color(0.16, 0.22, 0.13)
			if WildsGen.CORE.has_point(land.position + Vector2i(x, y) * C):
				base = Color(0.4, 0.4, 0.3)
			look.set_pixel(x, y, base if who < 0 else base.lerp(Color.from_hsv(who / 7.0, 0.7, 0.95), c.g))
	look.save_png("/tmp/lairlands.png")
	print("> built ", size)
	quit()
