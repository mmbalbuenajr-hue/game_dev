extends Node2D
## Entry scene: the map, the HUD and the music. Adds the book of monsters and the save system.


func _ready() -> void:
	print("Game booted on Godot %s" % Engine.get_version_info().string)
	var bestiary := Bestiary.new()
	bestiary.name = "Bestiary"
	add_child(bestiary)
	var saves := SaveGame.new()
	saves.name = "SaveGame"
	add_child(saves)
