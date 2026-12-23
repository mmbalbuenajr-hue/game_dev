class_name FishingHookData
extends Resource
## A hook (data/fishing/hooks/): the time to strike once the float goes under, and how well it holds
## a fish that fights or lies slack on the line.

@export var id: StringName
@export var display_name: String = ""
## Seconds after the bite to press LMB and set the hook.
@export_range(0.15, 2.0) var reaction_window: float = 0.65
## Hold: cuts catch progress lost to the fish pulling away (0.3 = 30% less) and gives that much
## longer before a slack line lets it throw the hook.
@export_range(0.0, 0.9) var hold: float = 0.0
