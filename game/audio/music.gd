extends Node
## Background music. Two looping tracks ("Day", "Night" AudioStreamPlayers on the Music bus) play
## together; their volumes follow GameClock: the day theme through day and dusk, the night theme
## at night, crossfading over fade_seconds. A missing track is simply skipped.

## Loudness of a fully faded-in track, dB.
@export var volume_db: float = -1.0
@export var fade_seconds: float = 6.0

var night_mix: float = 0.0 ## 0 = day theme only, 1 = night theme only

@onready var _day: AudioStreamPlayer = $Day
@onready var _night: AudioStreamPlayer = $Night


func _ready() -> void:
	night_mix = 1.0 if GameClock.is_night() else 0.0
	for p: AudioStreamPlayer in [_day, _night]:
		if p.stream is AudioStreamOggVorbis:
			(p.stream as AudioStreamOggVorbis).loop = true
		if p.stream:
			p.play()
	_apply()


func _process(delta: float) -> void:
	var target := 1.0 if GameClock.is_night() else 0.0
	night_mix = move_toward(night_mix, target, delta / fade_seconds)
	_apply()


func _apply() -> void:
	_day.volume_db = volume_db + linear_to_db(maxf(1.0 - night_mix, 0.0001))
	_night.volume_db = volume_db + linear_to_db(maxf(night_mix, 0.0001))
	_day.stream_paused = night_mix >= 1.0 # (nobody hears it, and unpacking it costs)
	_night.stream_paused = night_mix <= 0.0
