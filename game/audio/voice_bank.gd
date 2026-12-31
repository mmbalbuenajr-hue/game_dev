class_name VoiceBank
extends Resource
## What one of the townsfolk can say, sentence by sentence (assets/audio/voices/<id>.res, made by tools/make_voices.py and tools/voice_builder.gd). Gibberish speaks with them.

@export var sounds: Dictionary = {} ## "0" -> [how long it takes (s), how it ends: "." "!" "?" "laugh" "z", the sound as an ogg file]

var _ready: Dictionary = {}


func long(id: String) -> float:
	return float(sounds[id][0])


func end(id: String) -> String:
	return sounds[id][1]


## One of them, ready to be played (unpacked the first time it is asked for).
func sound(id: String) -> AudioStream:
	if not _ready.has(id):
		if not sounds.has(id):
			return null
		var s := AudioStreamOggVorbis.load_from_buffer(sounds[id][2])
		if OS.has_feature("web") and s.can_be_sampled():
			AudioServer.register_stream_as_sample(s)
		_ready[id] = s
	return _ready[id]
