class_name Furnishing
extends Resource
## Something of a house (data/home/<id>.tres, designer-editable): a wall, a floor, a rug, a piece of
## furniture or something hung on a wall. The bag's item (ItemData.furnishing) puts it down; Home keeps it.

## FLOOR and RUG lie flat, WALL keeps people and rain out, THING stands on the ground, HUNG hangs on a
## wall's face (a house wall or a fort's log wall). Every layer can hold one thing per tile.
enum Layer { FLOOR, RUG, WALL, THING, HUNG }

@export var id: StringName
@export var layer: Layer = Layer.THING
## Tiles (16 px) it takes.
@export var size: Vector2i = Vector2i.ONE
## Its pictures in data/home/art.json, one per way it can be turned (right click). "name:flip" mirrors one.
@export var pics: PackedStringArray = PackedStringArray()
## Walls only: &"wall", &"window" or &"door".
@export var wall: StringName = &""
@export var solid: bool = true
## Slots it stores things in (0: none), and how it looks open.
@export var slots: int = 0
@export var open_pic: String = ""
@export_group("Light")
@export var light: float = 0.0 ## px it lights at night
@export var light_at: Vector2 = Vector2.ZERO ## its flame, from the middle of the picture's foot
@export var fire: bool = false ## a real fire: sparks; outdoors the rain beats it down
@export var rest: bool = false ## resting by it refills the potions, like the bonfire
