extends Node2D
## Temporary test environment. Placeholder tiles; replace with real tilesets later.

@onready var ground: TileMapLayer = $Ground
@onready var player: Player = $Entities/Player


func _ready() -> void:
	ground.add_to_group(&"world_ground") # the minimap reads it
	var cells := ground.get_used_rect()
	var tile := Vector2(ground.tile_set.tile_size)
	player.set_camera_limits(Rect2(Vector2(cells.position) * tile, Vector2(cells.size) * tile))
