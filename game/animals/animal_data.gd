class_name AnimalData
extends Resource
## A kind of farm animal (data/animals/<id>.tres, designer-editable; docs/animals.md): what it eats, what it gives,
## how it multiplies. Days are game days. Livestock runs it, FarmAnimal walks about.

@export var id: StringName
@export var display_name: String = ""
@export var young_name: String = "" ## "Calf"
@export var looks: PackedStringArray = PackedStringArray() ## its colours: sheets in assets/art/animals/
@export var house: StringName ## the Furnishing it lives in
@export var room: int = 5 ## how many one house holds
@export var live: ItemData ## one of them in the bag (put into a house from there)
@export_group("Feed")
## What it eats: item id -> how much one is worth.
@export var eats: Dictionary = {}
@export var appetite: float = 1.0 ## of that a day; a young one half
@export var grazes: bool = true ## lives on the grass from spring to autumn
@export_group("Gives")
## By the day, from a grown one that is well: {"item": id, "count": n, "days": every so many, "seasons": [] (always)}.
@export var gives: Array[Dictionary] = []
@export var butcher: Dictionary = {} ## item id -> how many, once
@export var fleece: float = 0.0 ## days a shorn one needs to grow its wool again (0: has none)
@export_group("Young")
@export var breed_days: float = 8.0 ## days two that are well take for a young one
@export var grow_days: float = 6.0
@export var breed_seasons: Array[StringName] = [&"spring", &"summer", &"autumn"]
@export_group("On its feet")
@export var speed: float = 14.0
@export var call_sound: StringName = &""
@export var height: float = 20.0 ## px, for what floats over it
