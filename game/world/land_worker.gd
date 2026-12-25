class_name LandWorker
extends RefCounted
## Works out pieces of the great forest away from the game's own thread (Wilds hands it one job at a time): what grows
## in a chunk (WildsGen), and for a picture of it (FarLand) everything that is seen in it, back to front. Where there
## are no threads (the web) Wilds calls step() a little each frame instead. It touches nothing of the scene: what it
## has to know comes with the job and isn't changed while it works.

const KEEP := 220 ## chunks it remembers

var gen: WildsGen
var grass: Dictionary = {} ## TallGrass.meadow_rules()
var wet: Dictionary = {} ## cells of the Water layer
var pics: Dictionary = {} ## prop -> {"size", "offset"} (FarLand)
var _known: Dictionary = {}


## job: {"key", "picture": bool, "gone": {place: prop that stands there now, or ""}, "bare": {cell: true} (built on), "cut": {cell: true}}.
## Done, it holds "data" {chunk: what WildsGen says} and for a picture "ground" [[cell, tile]] and "things" [[prop, position, flipped]].
func start(job: Dictionary) -> void:
	job["data"] = {}
	job["todo"] = []
	var key: Vector2i = job["key"]
	for y in range(-1, 2) if job["picture"] else [0]:
		for x in range(-1, 2) if job["picture"] else [0]:
			var k := key + Vector2i(x, y)
			if Wilds._has_wild(k):
				job["todo"].append(k)


func run(job: Dictionary) -> void:
	while not step(job):
		pass


func step(job: Dictionary) -> bool:
	var todo: Array = job["todo"]
	if job.has("work"):
		if gen.step(job["work"]):
			var out: Dictionary = job["work"]["out"]
			out["grass"] = TallGrass.meadow(job["work"]["key"], out, grass, wet)
			if _known.size() > KEEP:
				for old: Vector2i in _known.keys().slice(0, KEEP / 4):
					_known.erase(old)
			_known[job["work"]["key"]] = out
			job.erase("work")
		return false
	if not todo.is_empty():
		var key: Vector2i = todo[-1]
		if _known.has(key):
			job["data"][key] = _known[key]
			todo.pop_back()
		else:
			job["work"] = gen.begin(key)
		return false
	if job["picture"]:
		_list(job)
	return true


func _list(job: Dictionary) -> void:
	var key: Vector2i = job["key"]
	var rect := Wilds.chunk_rect(key)
	var gone: Dictionary = job["gone"]
	var bare: Dictionary = job["bare"]
	var cut: Dictionary = job["cut"]
	var ground: Array = []
	if job["data"].has(key):
		for t: Array in job["data"][key]["tiles"]:
			if not wet.has(t[0]) and not bare.has(t[0]):
				ground.append(t)
	var low: Array = [] # lilies, flat on the water
	var all: Array = []
	var order := PackedInt64Array()
	for k: Vector2i in job["data"]:
		var data: Dictionary = job["data"][k]
		for p: Array in data["lilies"]:
			if _seen(p, rect):
				low.append(p)
		for p: Array in data["props"]:
			var thing := p
			if not gone.is_empty() and gone.has(Vector2i((p[1] as Vector2).round())):
				thing = [gone[Vector2i((p[1] as Vector2).round())], p[1], p[2]]
			if _seen(thing, rect) and not bare.has(Vector2i(((p[1] as Vector2) / 16.0).floor())):
				order.append((int((p[1] as Vector2).y) + (1 << 20) << 24) + all.size())
				all.append(thing)
		for g: Array in data["grass"]:
			var clump := ["tall_grass_%d" % (g[3] + 1) if not cut.has(g[0]) else "stubble_1", g[1], g[2]]
			if _seen(clump, rect) and not bare.has(g[0]):
				order.append((int((g[1] as Vector2).y) + (1 << 20) << 24) + all.size())
				all.append(clump)
	order.sort()
	var things := low
	for o in order:
		things.append(all[o & 0xffffff])
	job["ground"] = ground
	job["things"] = things


func _seen(p: Array, rect: Rect2) -> bool:
	var pic: Variant = pics.get(p[0])
	if pic == null:
		return false
	var size: Vector2 = pic["size"]
	var offset: Vector2 = pic["offset"]
	if p[2]:
		offset.x = -(size.x + offset.x)
	return rect.intersects(Rect2((p[1] as Vector2) + offset, size))
