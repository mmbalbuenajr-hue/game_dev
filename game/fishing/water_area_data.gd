class_name WaterAreaData
extends Resource
## One kind of fishing water (data/fishing/areas/): a pond, a lake, later rivers, swamps, underground
## lakes and the sea. Depth is measured in tiles from the bank; each depth band has its own fish table.

enum Kind { POND, LAKE, RIVER, SWAMP, UNDERGROUND_LAKE, OCEAN }
enum Depth { SHALLOW, MEDIUM, DEEP }
const DEPTH_NAMES := ["Shallow", "Medium", "Deep"]

@export var id: StringName
@export var display_name: String = ""
@export var kind: Kind = Kind.POND
## Water up to this many tiles from the bank is shallow, then medium up to medium_max; deeper is deep.
@export var shallow_max: float = 2.5
@export var medium_max: float = 5.0
@export var shallow: FishTable
@export var medium: FishTable
@export var deep: FishTable
## Seconds before something bites (random in range; bait shortens it).
@export var bite_wait: Vector2 = Vector2(4.0, 9.0)
## Rarity weight multipliers for every table here (Common .. Legendary).
@export var rarity_multipliers: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.0, 1.0, 1.0])


func depth_for(tiles_from_bank: float) -> Depth:
	if tiles_from_bank <= shallow_max:
		return Depth.SHALLOW
	if tiles_from_bank <= medium_max:
		return Depth.MEDIUM
	return Depth.DEEP


func table(depth: Depth) -> FishTable:
	match depth:
		Depth.SHALLOW:
			return shallow
		Depth.MEDIUM:
			return medium if medium else shallow
		_:
			return deep if deep else (medium if medium else shallow)
