class_name WaterReflections
extends Node2D
## Reflections in the ponds and the lake (node "WaterReflections" in test_map.tscn, right over the
## Water layer and under the fish, lily pads and everything standing; group water_reflections).
## The water is cut into 256 px blocks; each block is a Sprite2D whose texture is a mask of its water
## pixels (taken from the water tiles' own pixels, so it follows the bank exactly) and which clips its
## children to it. Inside go mirrored copies (water_reflection.gdshader: tinted, see-through,
## shimmering) of what stands near the water: trees, reeds, stones and the like (made once, kept in
## step when one is cut down), and the player, monsters and critters in view (every frame).
## Mirroring is about each thing's feet, so something on the north bank reflects down into the water.

const BLOCK := 256
const SHADER := preload("res://game/world/water_reflection.gdshader")

## Colour and opacity of a reflection.
@export var tint: Color = Color(0.62, 0.72, 0.8, 0.5)
## How far (px) above the water things still reflect in it (tall trees on the north bank).
@export var reach_above: float = 170.0
## Moving things (him, monsters, critters) are reflected within this many px of the camera.
@export var mover_radius: float = 420.0
## Blocks further than this from the camera aren't drawn.
@export var view_margin: float = 420.0

var _water: TileMapLayer
var _by_block: Dictionary = {} ## blocks still to be made -> their water tiles
var _atlas: Image
var _blocks: Dictionary = {} ## Vector2i -> Sprite2D (mask holder)
var _static: Array[Dictionary] = [] ## {source: Sprite2D, copy: Sprite2D, base: float}
var _movers: Dictionary = {} ## Node2D -> {Vector2i block: Node2D holder}
var _mat: ShaderMaterial
var _check_left: float = 0.0


var _seasons: Seasons


func _ready() -> void:
	add_to_group(&"water_reflections")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter(&"tint", tint)
	_build.call_deferred()


func block_count() -> int:
	return _blocks.size()


func static_count() -> int:
	return _static.size()


## Reflections being drawn of moving things (him, monsters, critters).
func mover_count() -> int:
	return _movers.size()


func _build() -> void:
	_water = get_tree().get_first_node_in_group(&"world_water") as TileMapLayer
	if _water == null:
		return
	_build_masks()
	_build_static()
	var wilds := Wilds.of(get_tree())
	if wilds:
		wilds.chunk_loaded.connect(_on_chunk_loaded)


func _on_chunk_loaded(key: Vector2i, chunk: Node2D) -> void:
	var r := Wilds.chunk_rect(key).grow(BLOCK)
	for b: Vector2i in _by_block.keys():
		if r.intersects(Rect2(Vector2(b * BLOCK), Vector2(BLOCK, BLOCK))):
			_make_block(b)
	if _blocks_over(Wilds.chunk_rect(key).grow(120.0)).is_empty():
		return
	for p in chunk.get_children():
		if not p is Sprite2D:
			_reflect(p as Node2D)


## One mask per 256 px block that holds water: alpha 1 on each water pixel of the tiles there.
func _build_masks() -> void:
	var src := _water.tile_set.get_source(0) as TileSetAtlasSource
	var atlas := src.texture.get_image() if src and src.texture else null
	if atlas and atlas.is_compressed():
		atlas.decompress()
	var cells := _water.get_used_cells()
	var by_block: Dictionary = {}
	for cell in cells:
		var b := Vector2i(floori(cell.x * 16.0 / BLOCK), floori(cell.y * 16.0 / BLOCK))
		if not by_block.has(b):
			by_block[b] = []
		(by_block[b] as Array).append(cell)
	_by_block = by_block
	_atlas = atlas
	for b: Vector2i in by_block.keys(): # (_make_block takes them out)
		if not Wilds.is_wild(Vector2(b * BLOCK) + Vector2(BLOCK, BLOCK) / 2.0):
			_make_block(b) # (those of the wilds when he comes near)


func _make_block(b: Vector2i) -> void:
	var atlas := _atlas
	var by_block := _by_block
	var img := Image.create(BLOCK, BLOCK, false, Image.FORMAT_LA8)
	var any := false
	var rivers := Rivers.of(get_tree())
	for cell: Vector2i in by_block[b]:
		var data := _water.get_cell_tile_data(cell)
		if data == null or float(data.get_custom_data("water")) <= 0.0:
			continue
		var origin := Vector2i(cell.x * 16 - b.x * BLOCK, cell.y * 16 - b.y * BLOCK)
		var full := float(data.get_custom_data("water")) >= 1.0
		var at := _water.get_cell_atlas_coords(cell) * 16
		if rivers and not full: # the edge is a curve
			for y in range(0, 16, 2):
				for x in range(0, 16, 2):
					if rivers.bank_at(Vector2(cell * 16) + Vector2(x + 1, y + 1)) < -0.12:
						img.fill_rect(Rect2i(origin + Vector2i(x, y), Vector2i(2, 2)), Color.WHITE)
						any = true
			continue
		if full:
			img.fill_rect(Rect2i(origin, Vector2i(16, 16)), Color.WHITE)
			any = true
			continue
		for y in 16:
			for x in 16:
				var wet := full
				if not full and atlas:
					var c := atlas.get_pixel(at.x + x, at.y + y)
					wet = c.b > c.r + 0.015 and c.r < c.g + 0.04
				if wet:
					img.set_pixel(origin.x + x, origin.y + y, Color(1, 1, 1, 1))
					any = true
	by_block.erase(b)
	if not any:
		return
	var holder := Sprite2D.new()
	holder.name = "Block_%d_%d" % [b.x, b.y]
	holder.centered = false
	holder.texture = ImageTexture.create_from_image(img)
	holder.position = Vector2(b * BLOCK) + _water.global_position - global_position
	holder.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	add_child(holder)
	_blocks[b] = holder


## Copies of the props standing near the water (once; kept in step by _check_static).
func _build_static() -> void:
	var entities := get_tree().get_first_node_in_group(&"player").get_parent() if get_tree().get_first_node_in_group(&"player") else null
	if entities == null:
		return
	var props: Array[Node2D] = []
	for n in entities.get_children():
		if n.is_in_group(&"map_chunk"):
			for p in n.get_children():
				if p is Node2D:
					props.append(p as Node2D)
		elif n is Node2D:
			props.append(n as Node2D)
	for p in props:
		_reflect(p)


func _reflect(p: Node2D) -> void:
	var sprite := p.get_node_or_null(^"Sprite") as Sprite2D
	if sprite == null or sprite.texture == null:
		return
	var base := p.global_position.y
	var rect := _mirrored_rect(sprite, base)
	for b: Vector2i in _blocks_over(rect):
		var copy := Sprite2D.new()
		copy.material = _mat
		(_blocks[b] as Node2D).add_child(copy)
		_static.append({"source": sprite, "copy": copy, "base": base})
		_sync(copy, sprite, base)


## The picture's rect after mirroring about the feet line `base`.
func _mirrored_rect(sprite: Sprite2D, base: float) -> Rect2:
	var r := sprite.get_rect()
	var gt := sprite.get_global_transform()
	var top := (gt * r.position).y
	var bottom := (gt * r.end).y
	var left := minf((gt * r.position).x, (gt * r.end).x)
	var right := maxf((gt * r.position).x, (gt * r.end).x)
	return Rect2(left, 2.0 * base - bottom, right - left, bottom - top)


func _blocks_over(rect: Rect2) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if rect.size.y <= 0.0:
		return out
	var local := rect
	local.position -= _water.global_position
	for by in range(floori(local.position.y / BLOCK), floori(local.end.y / BLOCK) + 1):
		for bx in range(floori(local.position.x / BLOCK), floori(local.end.x / BLOCK) + 1):
			if _blocks.has(Vector2i(bx, by)):
				out.append(Vector2i(bx, by))
	return out


## A copy mirrored about `base` (the thing's feet): same picture, flipped upside down below them.
func _sync(copy: Sprite2D, s: CanvasItem, base: float, shift: Vector2 = Vector2.ZERO) -> void:
	var mirror := Transform2D(0.0, Vector2(1, -1), 0.0, Vector2(0, 2.0 * (base + shift.y))) * Transform2D(0.0, shift)
	copy.global_transform = mirror * s.get_global_transform()
	if s is AnimatedSprite2D:
		var a := s as AnimatedSprite2D
		copy.texture = a.sprite_frames.get_frame_texture(a.animation, a.frame) if a.sprite_frames else null
		copy.centered = a.centered
		copy.offset = a.offset
		copy.flip_h = a.flip_h
		copy.flip_v = a.flip_v
		copy.hframes = 1
		copy.vframes = 1
		copy.frame = 0
		copy.region_enabled = false
	else:
		var sp := s as Sprite2D
		copy.texture = sp.texture
		copy.centered = sp.centered
		copy.offset = sp.offset
		copy.flip_h = sp.flip_h
		copy.flip_v = sp.flip_v
		copy.hframes = sp.hframes
		copy.vframes = sp.vframes
		copy.frame = sp.frame
		copy.region_enabled = sp.region_enabled
		copy.region_rect = sp.region_rect
	copy.self_modulate = Color(1, 1, 1, s.self_modulate.a * s.modulate.a)


func _process(delta: float) -> void:
	if _water == null:
		return
	_seasons = Seasons.of(get_tree())
	var view := _view_rect()
	var any := false
	for b: Vector2i in _blocks:
		var holder := _blocks[b] as Sprite2D
		var r := Rect2(holder.global_position, Vector2(BLOCK, BLOCK))
		holder.visible = r.intersects(view.grow(view_margin - 200.0))
		if not holder.visible:
			continue
		any = true
		if _seasons and _seasons.ice > 0.0 or _iced:
			var frozen := 0.0 if _seasons == null or _near_lake(r) else _seasons.ice
			for c in holder.get_children():
				(c as CanvasItem).modulate.a = 1.0 - 0.72 * frozen
	_iced = _seasons != null and _seasons.ice > 0.0
	if not any and _movers.is_empty(): # no water in view: nothing to mirror
		return
	_check_static(ceili(_static.size() * clampf(delta / 2.0, 0.0, 1.0)))
	_update_movers(view)


## The lake doesn't freeze: its blocks keep their reflections.
func _near_lake(r: Rect2) -> bool:
	for p in get_tree().get_nodes_in_group(&"pond"):
		if p.name == &"Lake":
			var half := Vector2(float(p.get_meta(&"rx", 200.0)), float(p.get_meta(&"ry", 160.0))) * 1.15
			return r.intersects(Rect2((p as Node2D).global_position - half, half * 2.0))
	return false


func _view_rect() -> Rect2:
	var vp := get_viewport()
	var xf := vp.get_canvas_transform().affine_inverse()
	var size := vp.get_visible_rect().size
	return Rect2(xf * Vector2.ZERO, xf.basis_xform(size))


## Props cut down or changed (a felled tree leaves a stump picture): their reflections follow.
## `many` of them, on from where it was the last time (all in half a second).
func _check_static(many: int = 1 << 30) -> void:
	for n in mini(many, _static.size()):
		if _static.is_empty():
			return
		_turn = _turn % _static.size()
		var i := _turn
		var e := _static[i]
		var copy := e["copy"] as Sprite2D
		if not is_instance_valid(e["source"]):
			copy.queue_free()
			_static.remove_at(i)
			continue
		var s := e["source"] as Sprite2D
		if (copy.get_parent() as CanvasItem).visible:
			copy.visible = s.visible and (s.get_parent() as CanvasItem).visible
			if copy.visible:
				_sync(copy, s, float(e["base"]))
		_turn += 1


var _turn: int = 0
var _iced: bool = false


## Him, monsters and critters near the camera: reflected wherever their mirror image meets water.
func _update_movers(view: Rect2) -> void:
	var near := view.get_center()
	var live: Dictionary = {}
	var far := mover_radius * CameraZoom.wide()
	var candidates: Array[Node] = []
	candidates.append_array(get_tree().get_nodes_in_group(&"player"))
	candidates.append_array(get_tree().get_nodes_in_group(&"remote_player"))
	candidates.append_array(get_tree().get_nodes_in_group(&"townsfolk"))
	for a in Monster.awake():
		if is_instance_valid(a):
			candidates.append(a)
	candidates.append_array(get_tree().get_nodes_in_group(&"critter"))
	candidates.append_array(get_tree().get_nodes_in_group(&"boat"))
	for n in candidates:
		var m := n as Node2D
		if m == null or m.global_position.distance_to(near) > far or not m.is_visible_in_tree():
			continue
		if m.is_in_group(&"critter") and m.get_parent() and m.get_parent().is_in_group(&"pond_life"):
			continue # fish swim under the surface: no reflection
		if m.has_method(&"in_boat") and bool(m.call(&"in_boat")):
			continue # standing in the boat: its hull reflects instead
		if m.has_method(&"is_riding") and bool(m.call(&"is_riding")):
			continue
		var shift := Vector2.ZERO
		if m.has_method(&"drawn_ground"):
			shift = (m.call(&"drawn_ground") as Vector2) - m.global_position
		var base := m.global_position.y
		var rect := Rect2(m.global_position.x + shift.x - 24.0, base + shift.y, 48.0, 56.0)
		var blocks := _blocks_over(rect)
		if blocks.is_empty():
			continue
		live[m] = true
		var holders: Dictionary = _movers.get(m, {})
		for b: Vector2i in blocks:
			if not holders.has(b):
				var h := Node2D.new()
				(_blocks[b] as Node2D).add_child(h)
				holders[b] = h
			_mirror(holders[b] as Node2D, m, base, shift)
		for b: Vector2i in holders.keys():
			if not blocks.has(b):
				(holders[b] as Node2D).queue_free()
				holders.erase(b)
		_movers[m] = holders
	for m: Variant in _movers.keys():
		if not live.has(m):
			for h: Variant in (_movers[m] as Dictionary).values():
				if is_instance_valid(h):
					(h as Node).queue_free()
			_movers.erase(m)


func _mirror(holder: Node2D, source: Node2D, base: float, shift: Vector2) -> void:
	var sprites: Array[CanvasItem] = []
	_collect(source, sprites)
	while holder.get_child_count() < sprites.size():
		var copy := Sprite2D.new()
		copy.material = _mat
		holder.add_child(copy)
	for k in holder.get_child_count():
		var copy := holder.get_child(k) as Sprite2D
		if k >= sprites.size():
			copy.visible = false
			continue
		copy.visible = true
		_sync(copy, sprites[k], base, shift)


func _collect(node: Node, out: Array[CanvasItem]) -> void:
	for c in node.get_children():
		if not c is CanvasItem or not (c as CanvasItem).visible or c is CPUParticles2D or c.has_meta(&"no_reflection"):
			continue
		if c is Sprite2D or c is AnimatedSprite2D:
			out.append(c)
		_collect(c, out)
