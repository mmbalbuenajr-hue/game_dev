class_name Furnishing
extends Resource
## Something of a house (data/home/<id>.tres, designer-editable): a wall, a floor, a rug, a piece of
## furniture or something hung on a wall. The bag's item (ItemData.furnishing) puts it down; Home keeps it.

## FLOOR and RUG lie flat, WALL keeps people and rain out, THING stands on the ground, HUNG hangs on a
## wall's face (a house wall or a fort's log wall), COVER is a roof or a cloth on posts to stand under. Every layer can hold one thing per tile.
enum Layer { FLOOR, RUG, WALL, THING, HUNG, COVER }

@export var id: StringName
@export var layer: Layer = Layer.THING
## Tiles (16 px) it takes.
@export var size: Vector2i = Vector2i.ONE
## Its pictures in data/home/art.json, one per way it can be turned (right click). "name:flip" mirrors one.
@export var pics: PackedStringArray = PackedStringArray()
## Walls only: &"wall", &"window" or &"door".
@export var wall: StringName = &""
## Walls: what they are built of: &"log", &"stone", &"daub" (plaster between timbers), &"ochre" (the same in yellow), &"white" (lime
## over stone), &"board", &"raised" (boards on staddle stones) or &"ashlar".
@export var look: StringName = &"log"
@export var solid: bool = true
## Slots it stores things in (0: none), and how it looks open.
@export var slots: int = 0
@export var open_pic: String = ""
## Shelves: the only items it takes (ItemData.shelf: &"book", &"ware"), and where each slot's stands in the
## picture (its top left corner). What is in it is what you see on it.
@export var shelf: StringName = &""
@export var shelf_at: PackedVector2Array = PackedVector2Array()
@export_group("Use")
## What F does at it: &"sleep", &"sit" &"prepare" (food cut up on a counter) or &"cook" (the whole
## kitchen: table, pot, oven and spit, KitchenPanel), &"loft" (a store, and the house gets an upper floor), or one of Deeds.USES.
@export var use: StringName = &""
## &"pick": what it gives once a day, item id -> how many. &"read": what is written there.
@export var gives: Dictionary = {}
@export var words: PackedStringArray = PackedStringArray()
## Beds: where a head rests, from the picture's top left corner. Seats: where someone sits, from the middle of
## its foot.
@export var places: PackedVector2Array = PackedVector2Array()
@export var seat_height: int = 2 ## px a sitter's feet are off the ground
## Beds: the picture's rows from here down are the blanket, drawn over the sleeper.
@export var blanket: int = 0
@export_group("Light")
@export var light: float = 0.0 ## px it lights at night
@export var light_at: Vector2 = Vector2.ZERO ## the glow, if the picture has no flame (art.json "fires")
@export var flame: StringName = &"" ## its moving flames: &"candle", &"torch" or &"hearth"
@export var fuel_slots: int = 0 ## pieces of charcoal or logs it holds
@export var thrift: float = 1.0 ## how many times longer than in the bonfire a piece lasts
@export var fire: bool = false ## a real fire: sparks; outdoors the rain beats it down
@export var rest: bool = false ## resting by it refills the potions, like the bonfire
