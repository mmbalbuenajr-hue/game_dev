class_name FishData
extends Resource
## One kind of fish (data/fishing/fish/, designer-editable): what it is, how rare, how it fights
## (behavior) and what the angler gets (item). Fish tables (FishTable) say where it bites.

enum Rarity { COMMON, UNCOMMON, RARE, EPIC, LEGENDARY }
const RARITY_NAMES := ["Common", "Uncommon", "Rare", "Epic", "Legendary"]
## UI colours (from the forest palette, brightened for the HUD).
const RARITY_COLORS := [Color("b0abb3"), Color("8fb07a"), Color("6f9ccf"), Color("b07ad0"), Color("e0a848")]

@export var id: StringName
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var rarity: Rarity = Rarity.COMMON
@export var behavior: FishBehavior
## What lands in the bag (a FOOD item: for cooking and alchemy later).
@export var item: ItemData
## Its shadow under the water: fish_s / fish_m / fish_l / fish_xl / eel (assets/art/fishing/).
@export var silhouette: StringName = &"fish_m"
## Tint of that shadow (dark, see-through; a little of its colour shows).
@export var shadow_tint: Color = Color(0.13, 0.15, 0.13, 0.55)
## Weight range in kg (shown when caught).
@export var weight_range: Vector2 = Vector2(0.3, 1.2)
## Times of day it bites (empty = any): day, dusk, night.
@export var active_phases: Array[StringName] = []


func rarity_name() -> String:
	return RARITY_NAMES[rarity]


func rarity_color() -> Color:
	return RARITY_COLORS[rarity]
