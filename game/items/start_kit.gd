class_name StartKit
extends Resource
## What a new character starts with (data/player/start_kit.tres).

## Worn from the start.
@export var equipped: Array[ItemData] = []
## Put into the inventory in this order (hotbar first), with counts[i] of hotbar[i].
@export var items: Array[ItemData] = []
@export var counts: Array[int] = []
## Slot of items[i] (0-9 hotbar, 10+ the bag); missing or -1: the first free slot.
@export var slots: Array[int] = []
