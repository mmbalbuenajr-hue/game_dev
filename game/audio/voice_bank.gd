class_name VoiceBank
extends Resource
## The small spoken sounds of one of the townsfolk (assets/audio/voices/<id>.res, made by tools/make_voices.py and tools/voice_builder.gd). Gibberish speaks with them.

@export var rate: int = 16000
@export var sounds: Dictionary = {} ## "ba" -> Vector2i(first sample, how many)
@export var data: PackedByteArray = PackedByteArray() ## 16 bit, one after another

var _cut: Dictionary = {}


## One of them, ready to be played (cut out the first time it is asked for).
func sound(id: String) -> AudioStreamWAV:
	if not _cut.has(id):
		var at: Vector2i = sounds.get(id, Vector2i.ZERO)
		if at.y == 0:
			return null
		var s := AudioStreamWAV.new()
		s.format = AudioStreamWAV.FORMAT_16_BITS
		s.mix_rate = rate
		s.data = data.slice(at.x * 2, (at.x + at.y) * 2)
		if OS.has_feature("web") and s.can_be_sampled():
			AudioServer.register_stream_as_sample(s)
		_cut[id] = s
	return _cut[id]
