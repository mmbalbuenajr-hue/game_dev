class_name FigurineZone
extends Resource
## Changed ground on the board (data/conquest/zones/, designer-editable): a web, a fire, a grove. Whoever stands there gets its
## effects every half second (ConquestZones).

@export var id: StringName
@export var display_name: String = ""
@export_multiline var words: String = ""
@export var foes: Array[FigurineEffect] = [] ## what enemies of its owner get
@export var friends: Array[FigurineEffect] = [] ## what his own side gets
@export var friends_are: StringName ## only these of them (a people, a class...)
@export var once: bool = false ## each enemy gets it only once
@export var ends_when_used: bool = false ## a trap: gone when somebody has stepped into it
@export var grows: bool = false ## one tile wider after half its time
