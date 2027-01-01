class_name GoblinStage
extends Node
## Where all goblins are put together: one picture for the whole horde (two draw passes, however many there are). Each who is in sight has a square of it
## (claim), his GoblinRig hangs his pieces there FINE times as fine as the world, and a second picture brings it down to the world's px (goblin_stage.gdshader);
## he shows his square of that (`picture`). It grows with the horde and rests when there is nobody. docs/goblins.md

const FINE := 4.0
var UNIT := 80 ## px of the world, a square; the big ones have two by two
var COLS := 5
var MOST := 24 ## rows
const STEP: Array[float] = [0.03, 0.015, 0.0] ## s between two paintings of them all (Graphics: the whole sheet is painted for one who moves)
var fine: float = FINE

var _inner: SubViewport
var _outer: SubViewport
var _down: Sprite2D
var _taken: Array[bool] = []
var _rows: int = 0
var _count: int = 0
var _dirty: bool = false


static func of(tree: SceneTree) -> GoblinStage:
	var s := tree.get_first_node_in_group(&"goblin_stage") as GoblinStage
	if s == null:
		s = GoblinStage.new()
		s.name = "GoblinStage"
		s.add_to_group(&"goblin_stage")
		(tree.current_scene if tree.current_scene else tree.root).add_child(s)
	return s


## The giants' (MonsterData.bulk 2): squares of 400 px, their pieces twice as fine as the world. It is there only while one of them is near.
static func giants(tree: SceneTree) -> GoblinStage:
	var s := tree.get_first_node_in_group(&"giant_stage") as GoblinStage
	if s == null:
		s = GoblinStage.new()
		s.name = "GiantStage"
		s.UNIT = 400
		s.COLS = 1
		s.MOST = 3
		s.fine = 2.0
		s.add_to_group(&"giant_stage")
		(tree.current_scene if tree.current_scene else tree.root).add_child(s)
	return s


static func fitting(tree: SceneTree, bulk: int) -> GoblinStage:
	return giants(tree) if bulk == 2 else of(tree)


func _ready() -> void:
	process_priority = 5 # after everybody has moved
	process_mode = Node.PROCESS_MODE_ALWAYS # (the Book of Monsters is read while the game stands still)
	_taken.resize(COLS * MOST)
	_inner = _stage()
	_outer = _stage()
	_down = Sprite2D.new()
	_down.texture = _inner.get_texture()
	_down.centered = false
	_down.scale = Vector2.ONE / fine
	_down.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var look := ShaderMaterial.new()
	look.shader = preload("res://game/monsters/goblins/goblin_stage.gdshader")
	look.set_shader_parameter("cell_size", fine)
	_down.material = look
	_outer.add_child(_down)
	_grow(1)


func _stage() -> SubViewport:
	var v := SubViewport.new()
	v.transparent_bg = true
	v.disable_3d = true
	v.gui_disable_input = true
	v.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	v.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(v)
	return v


func _grow(rows: int) -> void:
	_rows = mini(rows, MOST)
	_outer.size = Vector2i(COLS, _rows) * UNIT
	_inner.size = _outer.size * int(fine)


## A square for one more; null when even this stage is full.
func claim(big: bool, body: String = "") -> GoblinRig:
	var wide := 2 if big else 1
	for y in MOST - wide + 1:
		for x in COLS - wide + 1:
			var free := true
			for i in wide * wide:
				free = free and not _taken[(y + i / wide) * COLS + x + i % wide]
			if not free:
				continue
			for i in wide * wide:
				_taken[(y + i / wide) * COLS + x + i % wide] = true
			if y + wide > _rows:
				_grow(y + wide)
			var frame := Control.new() # (nobody's axe reaches into the next one's square)
			frame.clip_contents = true
			frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
			frame.position = Vector2(x, y) * UNIT * fine
			frame.size = Vector2.ONE * wide * UNIT * fine
			_inner.add_child(frame)
			var rig := WildMoves.rig_of(body)
			rig.F = fine
			rig.square = Rect2(Vector2(x, y) * UNIT, Vector2.ONE * wide * UNIT)
			rig.position = rig.feet() * fine
			frame.add_child(rig)
			_count += 1
			return rig
	return null


func leave(rig: GoblinRig) -> void:
	var wide := roundi(rig.square.size.x / UNIT)
	var at := Vector2i(rig.square.position / UNIT)
	for i in wide * wide:
		_taken[(at.y + i / wide) * COLS + at.x + i % wide] = false
	rig.get_parent().queue_free()
	_count -= 1
	_dirty = true
	var last := _taken.rfind(true) # it gets smaller again when the horde does
	var needed := last / COLS + 1
	if needed <= _rows - 2:
		_grow(maxi(needed, 1))


func picture(rig: GoblinRig) -> AtlasTexture:
	var part := AtlasTexture.new()
	part.atlas = _outer.get_texture()
	part.region = rig.square
	return part


func touch() -> void:
	_dirty = true


func count() -> int:
	return _count


var _rested: float = 0.0


func _process(delta: float) -> void:
	_rested += delta
	if _dirty and _rested >= STEP[Graphics.of(&"life")]:
		_rested = 0.0
		_dirty = false
		_inner.render_target_update_mode = SubViewport.UPDATE_ONCE
		_outer.render_target_update_mode = SubViewport.UPDATE_ONCE
