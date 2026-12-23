class_name FishingHookData
extends Resource
## A hook (data/fishing/hooks/): the time to strike once the float goes under, and how well it holds
## a fish (escape resistance: longer before an idle line lets it go, less progress lost on a miss).

@export var id: StringName
@export var display_name: String = ""
## Seconds after the bite to press LMB and set the hook.
@export_range(0.15, 2.0) var reaction_window: float = 0.65
## 0.3 = the fish takes 30% longer to slip off an idle line and a miss costs 30% less progress.
@export_range(0.0, 0.9) var escape_resistance: float = 0.0
