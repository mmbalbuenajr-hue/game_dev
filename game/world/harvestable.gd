class_name Harvestable
extends Node2D
## A world object the player can break with his tools, Stardew-style:
##   trees   — the axe, a few hits low on the trunk. Each hit shudders the tree and knocks out
##             wood chips; the last one cuts it through: the stump stays and the trunk above the cut
##             topples away from the player (creak, crash, dust, a little camera shake). The stump
##             takes a couple more hits.
##   rocks   — the pickaxe. Shards fly on each hit, then the rock bursts.
##   debris  — twigs, bushes, ferns, brambles, grass tufts ("any"): any tool or weapon swing.
##   pickups — mushrooms, sticks, branches, loose stones ("hand"): a swing, or picked up with F.
## A wrong tool (an axe on a rock) just clinks off. What it gives pops out as ItemPickups.
## Harvesting (game/world/harvesting.gd) sends the player's swings and F presses here.
## Data comes from data/world/forest_props.json via tools/build_prototype_scenes.gd.
##
## Scene layout (origin = where the object meets the ground):
##   Sprite   — the art, base-anchored
##   Body     — StaticBody2D on the "world" layer, the solid footprint (only on solid objects)
##   HitArea  — Area2D on the "interactables" layer, what tools target
##   Reactor  — optional plant_reactor.gd (sway when bumped / hit)
##   Canopy   — optional canopy_fader.gd (trees)

signal hit_taken(remaining: int)
## item id -> count, rolled when it breaks.
signal harvested(drops: Dictionary)

const ITEM_DIR := "res://data/items/"
const PROP_DIR := "res://game/world/props/"
const PICKUP := preload("res://game/items/item_pickup.gd")
const LEAF_TEXTURE := preload("res://assets/art/environment/forest/fx_leaf.png")
const DUST_TEXTURE := preload("res://assets/art/environment/forest/fx_dust.png")

## Particle colours per fx (from the forest palette).
const FX_COLORS := {
	&"wood": [Color("af7f73"), Color("97695a"), Color("824b39"), Color("c38b80")],
	&"stone": [Color("b0abb3"), Color("8b878e"), Color("79747a"), Color("554c38")],
	&"twig": [Color("876e3f"), Color("614030"), Color("92784b")],
	&"leaf": [Color("92784b"), Color("756138"), Color("6c5f42")],
	&"shroom": [Color("c38b80"), Color("8a5c4c"), Color("af7f73")],
}
## Sound set (assets/audio/sfx/<name>.tres) per fx: on a hit, and when it breaks.
const HIT_SOUND := {&"wood": &"axe_chop", &"stone": &"pick_hit", &"twig": &"twig_snap", &"leaf": &"leaves_rustle", &"shroom": &"pluck"}
const BREAK_SOUND := {&"wood": &"wood_break", &"stone": &"rock_break", &"twig": &"twig_snap", &"leaf": &"leaves_rustle", &"shroom": &"pluck"}

## Tool needed: &"axe", &"pickaxe"; &"any" = any tool or weapon swing; &"hand" = that, or picked up
## with F; &"none" = can't be taken apart (camp pieces).
@export var tool: StringName = &"hand"
## Hits with the right tool before it breaks.
@export var hits: int = 1
## What it gives: item ids (data/items/) with a random count between drop_min and drop_max each.
@export var drop_items: Array[StringName] = []
@export var drop_min := PackedInt32Array()
@export var drop_max := PackedInt32Array()
## Particles and sounds: &"wood", &"stone", &"twig", &"leaf", &"shroom".
@export var fx: StringName = &"wood"
## Prop (game/world/props/<name>.tscn) left where it stood: a felled tree's stump.
@export var leaves: StringName = &""
## Trees topple over instead of bursting apart.
@export var falls: bool = false
## Art height above the base, in pixels (how long a felled tree lies).
@export var height: float = 16.0
## Trees: where the axe cuts, in pixels above the base. Only the part above falls; below it the
## stump stays (the stump prop, or the tree's own stub when it leaves none).
@export var cut_height: float = 0.0
## How wide the trunk is there: the pale cut end of the falling tree.
@export var cut_width: float = 0.0

## A falling tree hurts by its height (an oak about 25), within this many px of the trunk's line.
const CRUSH_PER_PX := 0.24
const CRUSH_MAX := 30.0
const CRUSH_HALF := 11.0

static var _dot: ImageTexture # a 1x1 white pixel: chips and shards are plain squares of it

var _breaking: bool = false
## False while another player strikes it (co-op): what it drops is his.
var loot: bool = true
## The trunk hurts whoever is under it as it falls.
var crushes: bool = true

@onready var sprite: Node2D = $Sprite


func _ready() -> void:
	hide_shapes(self)
	var seasons := Seasons.of(get_tree())
	if seasons and seasons.is_node_ready(): # put there later (a stump, a young tree): in the season's colours
		seasons.dress(sprite as Sprite2D)


## What only the physics needs isn't there for the painter: every picture he would go past thousands of shapes that show nothing. (They work all the same.)
static func hide_shapes(of: Node) -> void:
	for c in of.get_children():
		if c is CollisionObject2D or c is CPUParticles2D and not (c as CPUParticles2D).emitting:
			(c as CanvasItem).visible = false
			c.set_process_internal(false) # (or it would wait for ever to be seen)


## True if `used_tool` can break it: &"axe" / &"pickaxe" / &"hoe" / &"shovel" for tools,
## &"weapon" for a weapon swing, &"hand" for bare hands (F).
func can_harvest_with(used_tool: StringName) -> bool:
	match tool:
		&"none", &"":
			return false
		&"hand":
			return true
		&"any":
			return used_tool != &"hand"
	return used_tool == tool


## True while it is falling over / bursting (it can't be hit any more).
func is_breaking() -> bool:
	return _breaking


## A strike with `used_tool` from `from` (the player's position). Returns true when it broke.
func take_hit(used_tool: StringName, from: Vector2 = Vector2.INF) -> bool:
	if _breaking:
		return false
	var away := _away_from(from)
	if not can_harvest_with(used_tool):
		_glance_off(used_tool, away)
		return false
	hits -= 1
	hit_taken.emit(hits)
	_hit_burst(away)
	_play(HIT_SOUND.get(fx, &"axe_chop"))
	if hits > 0:
		_wobble(away)
		return false
	_break(away)
	return true


## Something hard (a trunk, a rock, a camp piece): what can't cut it bounces off.
func is_hard() -> bool:
	return has_node(^"Body")


## The wrong tool or a blade on it: it only shakes; something hard rings and sheds a few sparks or splinters.
func _glance_off(used_tool: StringName, away: float) -> void:
	if not is_hard() or used_tool == &"hand":
		_shake(1.0)
		return
	_shake(1.5)
	var stone := fx == &"stone"
	_play(&"tool_clink" if stone or used_tool in [&"axe", &"pickaxe"] else &"trunk_knock")
	_particles(Vector2(-away * 5.0, -clampf(height * 0.2, 5.0, 11.0)), Vector2(1, 2), null,
		[Color("fde08a"), Color("e8792a")] if stone else FX_COLORS[&"wood"], 6 if stone else 4, 0.35,
		Vector2(-away, -0.8).normalized(), 45.0, Vector2(45, 95), Vector2(0, 180), 1.0, 1.0 if stone else 2.0)


## Rolls the drops: item id -> count (zero counts left out).
const GEM_CHANCE := 0.05
const GEMS: Array[StringName] = [&"garnet", &"garnet", &"moonstone", &"toadstone"]


func roll_drops() -> Dictionary:
	var out := {}
	for i in drop_items.size():
		var lo := drop_min[i] if i < drop_min.size() else 1
		var hi := drop_max[i] if i < drop_max.size() else lo
		var n := randi_range(lo, maxi(lo, hi))
		if n > 0:
			out[drop_items[i]] = int(out.get(drop_items[i], 0)) + n
	return out


func _break(away: float) -> void:
	_breaking = true
	for child_name: String in ["Body", "HitArea"]:
		var child := get_node_or_null(child_name)
		if child:
			child.queue_free()
	var drops := roll_drops() if loot else {}
	if loot and tool == &"pickaxe" and randf() < GEM_CHANCE: # a stone for the jeweler
		drops[GEMS[randi() % GEMS.size()]] = 1
	harvested.emit(drops)
	if leaves != &"":
		_leave_stump()
	if falls:
		_fall(away, drops)
	else:
		_burst_apart(drops)


## The stump (or whatever it leaves) appears under it as it goes.
func _leave_stump() -> Node2D:
	var scene := load(PROP_DIR + String(leaves) + ".tscn") as PackedScene
	if scene == null or get_parent() == null:
		return null
	var stump := scene.instantiate() as Node2D
	stump.position = position
	get_parent().add_child(stump)
	get_parent().move_child(stump, get_index())
	return stump


## Gone at once, with no drops or fuss (a loaded game: it was broken before). Returns the stump it leaves,
## or null.
func vanish() -> Node2D:
	_breaking = true
	var left := _leave_stump() if leaves != &"" else null
	queue_free()
	return left


## Cut through at cut_height: the trunk above the cut topples away from the player, pivoting on
## the stump (slow at first, faster, a small bounce on landing) and sliding off it onto the ground,
## then breaks up into its drops and fades. Below the cut the stump prop stands, or (no stump) the
## tree's own stub, which fades with it.
func _fall(away: float, drops: Dictionary) -> void:
	for child_name: String in ["Canopy", "Reactor"]:
		var child := get_node_or_null(child_name)
		if child:
			child.queue_free()
	var trunk := sprite as Sprite2D
	trunk.skew = 0.0
	trunk.position = Vector2.ZERO
	trunk.self_modulate.a = 1.0
	trunk.material = null # no wind sway while it falls and lies on the ground
	var size := trunk.texture.get_size()
	var base := -trunk.offset # the base point in the picture
	var cut := minf(cut_height, base.y - 4.0)
	if cut > 0.0:
		var stub: Sprite2D = null
		if leaves == &"":
			stub = Sprite2D.new()
			stub.name = "Stub"
			stub.texture = trunk.texture
			stub.centered = false
			stub.region_enabled = true
			stub.region_rect = Rect2(0, base.y - cut, size.x, size.y - (base.y - cut))
			stub.offset = Vector2(-base.x, -cut)
			add_child(stub)
			move_child(stub, 0)
		trunk.region_enabled = true
		trunk.region_rect = Rect2(0, 0, size.x, base.y - cut)
		trunk.offset = Vector2(-base.x, -(base.y - cut))
		trunk.position = Vector2(0, -cut)
		if cut_width > 0.0: # freshly cut wood at its end
			for ring: Array in [[1.0, "5a3f28"], [0.8, "c9a16c"], [0.4, "a67c4a"], [0.22, "c9a16c"]]:
				var end := Polygon2D.new()
				var round_ := PackedVector2Array()
				for i in 12:
					round_.append(Vector2(cos(TAU * i / 12.0) * cut_width * 0.5, sin(TAU * i / 12.0) * cut_width * 0.17) * float(ring[0]) - Vector2(0, 1))
				end.polygon = round_
				end.color = Color(String(ring[1]))
				trunk.add_child(end)
		if stub:
			var fade := create_tween()
			fade.tween_interval(1.9)
			fade.tween_property(stub, ^"modulate:a", 0.0, 0.4)
	_play(&"tree_fall")
	var lie := away * deg_to_rad(86.0)
	var t := create_tween()
	t.tween_property(trunk, ^"rotation", away * deg_to_rad(6.0), 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(trunk, ^"rotation", lie, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# The cut end slides off the stump as it goes over, so the trunk ends up lying on the ground.
	t.parallel().tween_property(trunk, ^"position", Vector2(away * cut * 0.5, -minf(cut, 3.0)), 0.7) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(_land.bind(away, drops))
	t.tween_property(trunk, ^"rotation", lie - away * deg_to_rad(5.0), 0.09).set_ease(Tween.EASE_OUT)
	t.tween_property(trunk, ^"rotation", lie, 0.12).set_ease(Tween.EASE_IN)
	t.tween_interval(0.35)
	t.tween_property(trunk, ^"modulate:a", 0.0, 0.4)
	t.tween_callback(queue_free)


func _land(away: float, drops: Dictionary) -> void:
	_play(&"tree_crash")
	_shake_camera(2.5)
	var start := sprite.position.x # where the cut end came to rest
	var length := (height - cut_height) * 0.9
	_crush(start, away, length)
	var mid := Vector2(start + away * length * 0.5, -3.0)
	_particles(mid, Vector2(length * 0.5, 3.0), DUST_TEXTURE, [Color(0.55, 0.46, 0.33, 0.8)], 14, 0.9,
		Vector2(0, -1), 90.0, Vector2(4, 16), Vector2(0, -2), 1.0, 2.0)
	if fx == &"wood" and not _is_dead_tree():
		_particles(Vector2(start + away * length * 0.8, -6.0), Vector2(length * 0.2, 6.0), LEAF_TEXTURE, FX_COLORS[&"leaf"],
			10, 1.8, Vector2(0, -1), 70.0, Vector2(8, 26), Vector2(4, 22), 1.0, 1.0)
	_particles(mid, Vector2(length * 0.45, 2.0), null, FX_COLORS[&"wood"], 10, 0.6,
		Vector2(0, -1), 60.0, Vector2(20, 45), Vector2(0, 140), 2.0, 3.0)
	# Drops spread evenly along the fallen trunk (a little jitter), not piled on one spot.
	var total := 0
	for id: StringName in drops:
		total += int(drops[id])
	_spawn_drops(drops, func(i: int) -> Vector2:
		var along := (float(i) + 0.5) / float(maxi(total, 1))
		return Vector2(start + away * lerpf(length * 0.15, length * 0.95, along) + randf_range(-2.0, 2.0),
			randf_range(-5.0, 5.0)))


## The trunk comes down on whoever stands under it: him (dashing clear saves him) and monsters.
func _crush(start: float, away: float, length: float) -> void:
	if not crushes:
		return
	var harm := clampf(height * CRUSH_PER_PX, 8.0, CRUSH_MAX)
	var from := global_position
	var under := func(at: Vector2) -> bool:
		var along := (at.x - from.x - start) * away
		return along > 6.0 and along < length and absf(at.y - from.y + 2.0) < CRUSH_HALF
	var him := get_tree().get_first_node_in_group(&"player") as Player
	if him and not him.in_boat() and under.call(him.global_position): # (co-op: the tree falls on each PC)
		him.take_hit(harm, Vector2(him.global_position.x, from.y - 8.0))
	if Coop.guest():
		return
	for node in get_tree().get_nodes_in_group(&"monster"):
		var m := node as Monster
		if m and under.call(m.global_position):
			m.take_hit(harm, from)


## Bursts apart where it stands: a spray of chips / shards / leaves, a squash, gone.
func _burst_apart(drops: Dictionary) -> void:
	_play(BREAK_SOUND.get(fx, &"twig_snap"))
	var colors: Array = FX_COLORS.get(fx, FX_COLORS[&"wood"])
	var big := fx in [&"wood", &"stone"]
	var size := Vector2(maxf(height * 0.4, 4.0), maxf(height * 0.25, 2.0))
	_particles(Vector2(0, -height * 0.35), size, null, colors, 16 if big else 9, 0.7,
		Vector2(0, -1), 75.0, Vector2(25, 60) if big else Vector2(15, 40), Vector2(0, 160), 1.0, 2.0)
	if fx == &"leaf":
		_particles(Vector2(0, -height * 0.4), size, LEAF_TEXTURE, colors, 6, 1.4,
			Vector2(0, -1), 80.0, Vector2(6, 20), Vector2(3, 20), 1.0, 1.0)
	if big:
		_particles(Vector2(0, -2), Vector2(size.x, 2), DUST_TEXTURE, [Color(0.55, 0.5, 0.42, 0.7)], 8, 0.8,
			Vector2(0, -1), 90.0, Vector2(3, 12), Vector2(0, -2), 1.0, 1.5)
	if fx == &"stone" and height > 24.0:
		_shake_camera(1.5)
	var radius := clampf(height * 0.35, 8.0, 16.0)
	var total := 0
	for id: StringName in drops:
		total += int(drops[id])
	var turn := randf() * TAU
	_spawn_drops(drops, func(i: int) -> Vector2:
		var a := turn + TAU * float(i) / float(maxi(total, 1)) + randf_range(-0.3, 0.3)
		return Vector2(cos(a), sin(a) * 0.6) * randf_range(radius * 0.7, radius))
	var t := create_tween().set_parallel()
	t.tween_property(sprite, ^"scale", Vector2(1.15, 0.6), 0.12).set_ease(Tween.EASE_OUT)
	t.tween_property(sprite, ^"modulate:a", 0.0, 0.12)
	t.chain().tween_callback(queue_free)


## Drops as pickups, one per item, each popping out to `where.call(i)` (relative to the base).
func _spawn_drops(drops: Dictionary, where: Callable) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var items: Array[ItemData] = []
	for id: StringName in drops:
		var item := load(ITEM_DIR + String(id) + ".tres") as ItemData
		if item == null:
			push_warning("Harvestable %s: no item %s" % [name, id])
			continue
		for n in int(drops[id]):
			items.append(item)
	items.shuffle() # logs and sticks mixed along the trunk, not in two heaps
	for i in items.size():
		var pickup := Node2D.new()
		pickup.set_script(PICKUP)
		pickup.set(&"item", items[i])
		pickup.position = position + Vector2(0, -2)
		parent.add_child(pickup)
		pickup.call(&"pop", where.call(i))


## Chips / shards / leaves knocked out by a hit, flying back toward the player.
func _hit_burst(away: float) -> void:
	var colors: Array = FX_COLORS.get(fx, FX_COLORS[&"wood"])
	var side := 6.0 if falls else 3.0 # the trunk's edge facing the player
	var low := cut_height if falls and cut_height > 0.0 else clampf(height * 0.1, 3.0, 8.0)
	var at := Vector2(-away * side, -low)
	var count := 8 if fx in [&"wood", &"stone"] else 5
	_particles(at, Vector2(1, 2), null, colors, count, 0.6, Vector2(-away, -1.4).normalized(), 30.0,
		Vector2(35, 70), Vector2(0, 220), 2.0, 3.0)
	if falls and fx == &"wood" and not _is_dead_tree():
		_particles(Vector2(0, -height * 0.7), Vector2(height * 0.25, height * 0.12), LEAF_TEXTURE,
			FX_COLORS[&"leaf"], 3, 2.0, Vector2(0, 1), 40.0, Vector2(2, 8), Vector2(3, 18), 1.0, 1.0)


## A one-shot burst of square pixels (texture null) or textured flakes, freed when done.
## Relative to the base; emitted in a rect of half-size `extents`.
func _particles(at: Vector2, extents: Vector2, texture: Texture2D, colors: Array, amount: int,
		lifetime: float, direction: Vector2, spread: float, speed: Vector2, gravity: Vector2,
		size_min: float, size_max: float) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var p := CPUParticles2D.new()
	p.position = position + at
	p.z_index = 1
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = amount
	p.lifetime = lifetime
	if texture == null:
		if _dot == null:
			var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
			img.fill(Color.WHITE)
			_dot = ImageTexture.create_from_image(img)
		texture = _dot
	p.texture = texture
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = extents
	p.direction = direction
	p.spread = spread
	p.initial_velocity_min = speed.x
	p.initial_velocity_max = speed.y
	p.gravity = gravity
	p.damping_min = 10.0
	p.damping_max = 30.0
	p.scale_amount_min = size_min
	p.scale_amount_max = size_max
	if texture != _dot:
		p.angular_velocity_min = -160.0
		p.angular_velocity_max = 160.0
	var tint := Gradient.new()
	tint.set_color(0, colors[0])
	tint.set_color(1, colors[colors.size() - 1])
	for k in range(1, colors.size() - 1):
		tint.add_point(float(k) / float(colors.size() - 1), colors[k])
	p.color_initial_ramp = tint
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.7, Color.WHITE)
	p.color_ramp = fade
	p.finished.connect(p.queue_free)
	parent.add_child(p)
	p.emitting = true


## A hit that didn't break it: a tree sways (top moves, base stays), anything else jolts sideways.
func _wobble(away: float) -> void:
	var reactor := get_node_or_null("Reactor")
	if reactor and reactor.has_method(&"nudge"):
		reactor.call(&"nudge", away, 3.0 if falls else 1.5)
		_shake(1.0 if falls else 1.5)
	else:
		_shake(1.5)


func _shake(pixels: float) -> void:
	if sprite == null:
		return
	var t := create_tween()
	t.tween_property(sprite, ^"position:x", pixels, 0.04)
	t.tween_property(sprite, ^"position:x", -pixels, 0.07)
	t.tween_property(sprite, ^"position:x", 0.0, 0.05)


func _shake_camera(pixels: float) -> void:
	var camera := get_viewport().get_camera_2d() if get_viewport() else null
	if camera == null:
		return
	var t := camera.create_tween()
	for k in 4:
		var f := pixels * (1.0 - k * 0.25)
		t.tween_property(camera, ^"offset", Vector2(randf_range(-f, f), randf_range(-f, f)), 0.035)
	t.tween_property(camera, ^"offset", Vector2.ZERO, 0.05)


## +1 to fall / fly right (the player is on the left), -1 for left.
func _away_from(from: Vector2) -> float:
	if from == Vector2.INF or absf(global_position.x - from.x) < 1.0:
		return 1.0 if absi(hash(global_position.round())) % 2 == 0 else -1.0 # (the same way on every PC)
	return signf(global_position.x - from.x)


## Leafless trees (no LeafBurst) shed no leaves.
func _is_dead_tree() -> bool:
	return not has_node("LeafBurst")


## One-shot sound at the object, left playing even after it is gone.
func _play(set_name: StringName) -> void:
	var parent := get_parent() as Node2D
	if parent:
		Sfx.play(parent, set_name, parent.to_global(position), 0.0, 1.0, 500.0)
