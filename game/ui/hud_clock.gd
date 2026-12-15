extends PanelContainer
## Top-left clock: day number, time, and a sun/moon/horizon icon for the phase.

@export var sun: Texture2D
@export var moon: Texture2D
@export var horizon: Texture2D

@onready var icon: TextureRect = $Row/Icon
@onready var day_label: Label = $Row/Day
@onready var time_label: Label = $Row/Time


func _ready() -> void:
	GameClock.minute_passed.connect(func(_m: int) -> void: _refresh())
	GameClock.day_passed.connect(func(_d: int) -> void: _refresh())
	_refresh()


func _refresh() -> void:
	day_label.text = "DAY %d" % GameClock.day
	time_label.text = GameClock.clock_text()
	match GameClock.phase():
		&"day":
			icon.texture = sun
		&"night":
			icon.texture = moon
		_:
			icon.texture = horizon
