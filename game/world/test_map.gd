extends Node2D
## Temporary test environment. Placeholder tiles; replace with real tilesets later.
## The scattered props sit in chunks (group map_chunk, meta chunk_rect, made by the build script);
## only the chunks near the camera are visible, which keeps the big map cheap to draw.

## How far past the screen edge chunks stay visible (tall trees reach above their chunk).
const CHUNK_MARGIN := 160.0

@onready var ground: TileMapLayer = $Ground
@onready var player: Player = $Entities/Player

var _chunks: Array[Node2D] = []
var _last_view := Rect2()


func _ready() -> void:
	add_child(Seasons.new()) # the forest has seasons; a dungeon's map makes none
	ground.add_to_group(&"world_ground") # the minimap reads it
	var cells := ground.get_used_rect()
	var tile := Vector2(ground.tile_set.tile_size)
	player.set_camera_limits(Rect2(Vector2(cells.position) * tile, Vector2(cells.size) * tile))
	for node: Node in get_tree().get_nodes_in_group(&"map_chunk"):
		if is_ancestor_of(node):
			_chunks.append(node as Node2D)


func _process(_delta: float) -> void:
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()
	if view.position.distance_to(_last_view.position) < 8.0 and view.size.is_equal_approx(_last_view.size):
		return
	_last_view = view
	var reach := view.grow(CHUNK_MARGIN)
	for chunk in _chunks:
		chunk.visible = reach.intersects(chunk.get_meta(&"chunk_rect"))
