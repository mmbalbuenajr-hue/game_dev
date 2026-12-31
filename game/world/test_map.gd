extends Node2D
## The forest: the old map with the town and the lake in the middle, the wilds (Wilds) all round it.
## The scattered props sit in chunks (group map_chunk, meta chunk_rect, made by the build script);
## only the chunks near the camera are visible, which keeps the big map cheap to draw.

## How far past the screen edge chunks stay visible (tall trees reach above their chunk).
const CHUNK_MARGIN := 160.0

const LIT_BLOCK := 8 ## tiles: the ground is drawn in blocks of so many, and a light costs time on every block it touches

@onready var ground: TileMapLayer = $Ground
@onready var player: Player = $Entities/Player

var _chunks: Array[Node2D] = []
var _last_view := Rect2()


func _ready() -> void:
	add_child(Seasons.new()) # the forest has seasons; a dungeon's map makes none
	ground.add_to_group(&"world_ground") # the minimap reads it
	add_child(Breeze.new())
	var wilds := Wilds.new()
	ground.rendering_quadrant_size = LIT_BLOCK
	($Water as TileMapLayer).rendering_quadrant_size = LIT_BLOCK
	wilds.setup(ground, $Entities as Node2D, $PondDecor as Node2D, $Water as TileMapLayer, $Ponds)
	add_child(wilds)
	var rivers := Rivers.new()
	rivers.lay($Water as TileMapLayer, ground, wilds, $Entities as Node2D)
	add_child(rivers)
	move_child(rivers, $WaterReflections.get_index() + 1)
	wilds.note_water($Water as TileMapLayer)
	add_child(GroundPicture.new(ground))
	var land := Rect2(WildsGen.RECT.position * 16, WildsGen.RECT.size * 16)
	player.set_camera_limits(land)
	_move_bounds(land)
	for node: Node in get_tree().get_nodes_in_group(&"map_chunk"):
		if is_ancestor_of(node):
			_chunks.append(node as Node2D)


## The invisible walls stand at the ends of the land.
func _move_bounds(land: Rect2) -> void:
	var bounds := get_node_or_null(^"Bounds")
	if bounds == null:
		return
	var sides := [Rect2(land.position - Vector2(32, 32), Vector2(land.size.x + 64, 32)), Rect2(land.position.x - 32, land.end.y, land.size.x + 64, 32),
		Rect2(land.position.x - 32, land.position.y, 32, land.size.y), Rect2(land.end.x, land.position.y, 32, land.size.y)]
	for i in sides.size():
		var edge := bounds.get_node("Edge%d" % i) as CollisionShape2D
		edge.shape = RectangleShape2D.new()
		(edge.shape as RectangleShape2D).size = (sides[i] as Rect2).size
		edge.position = (sides[i] as Rect2).get_center()


func _process(_delta: float) -> void:
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()
	if view.position.distance_to(_last_view.position) < 8.0 and view.size.is_equal_approx(_last_view.size):
		return
	_last_view = view
	var reach := view.grow(CHUNK_MARGIN)
	for chunk in _chunks:
		chunk.visible = reach.intersects(chunk.get_meta(&"chunk_rect"))
