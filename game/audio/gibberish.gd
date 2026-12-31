class_name Gibberish
extends Node2D
## The townsfolk talk out loud, in no language (docs/town.md "Gibberish"): for every syllable of what stands in the bubble a small spoken sound out of his own
## VoiceBank, high or low, quick or slow, as he is (data/town/voices.json). Questions go up at the end, "!" is louder, CAPITALS louder still, commas and dots are
## pauses, a shy man stops before a word. The same words always start with the same sounds: it follows the letters.
## SpeechBubble.say speaks whatever a townsman says over his head; Conversation has him speak close by. At most MANY at once; from inside a house one hears a
## murmur. Bus Voices, with a slider of its own. Looks and sounds only: every PC speaks for itself.

const FILE := "res://data/town/voices.json"
const BANKS := "res://assets/audio/voices/%s.res"
const MANY := 3
const HEARD := 250.0 ## px
const QUIET := -3.5 ## dB, of a voice in the street
const ONSETS := {"m": "m", "n": "m", "b": "b", "p": "b", "v": "b", "f": "b", "d": "d", "t": "d", "j": "d", "g": "g", "k": "g", "c": "g", "q": "g", "x": "g", "l": "l", "r": "l", "w": "l", "y": "l",
	"s": "s", "z": "s", "h": "h"}
const VOWELS := {"a": "a", "e": "e", "i": "i", "y": "i", "o": "o", "u": "o"}
const TUNE: Array[float] = [0.0, 4.0, 7.0, 5.0, 9.0, 7.0, 4.0, 2.0] ## half tones, of one who sings when he talks

static var _all: Dictionary = {}
static var _banks: Dictionary = {}
static var _speaking: Array[Gibberish] = []

var who: Node2D
var id: StringName
var voice: Dictionary
var bank: VoiceBank
var close_by: bool = false
var beats: Array[Dictionary] = [] ## what is still to come: {"s": sound, "wait": s before it, "pitch", "db"}
var _t: float = 0.0
var _left: float = 0.0 ## s he may still talk
var _next: float = 0.0
var _mouths: Array[AudioStreamPlayer2D] = []
var _turn: int = 0


static func voice_of(npc: StringName) -> Dictionary:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _all.get(String(npc), {})


static func _bank_of(npc: StringName) -> VoiceBank:
	if not _banks.has(npc):
		var path := BANKS % npc
		_banks[npc] = load(path) as VoiceBank if ResourceLoader.exists(path) else null
	return _banks[npc]


## Which of the townsfolk that figure is, &"": none.
static func npc_of(figure: Node2D) -> StringName:
	var f := String(figure.get_meta(&"figure", "")) if figure else ""
	return StringName(f.trim_prefix("town_")) if f.begins_with("town_") else &""


## `figure` says it, within `seconds`. `near`: on the talk screen. Null when he is too far off, or enough others are talking.
static func speak(figure: Node2D, words: String, seconds: float, emote: String = "", near: bool = false) -> Gibberish:
	var npc := npc_of(figure)
	if npc == &"" or not figure.is_inside_tree() or AudioServer.get_bus_index(&"Voices") < 0:
		return null
	hush(figure)
	var v := voice_of(npc)
	if v.is_empty():
		return null
	var ear := figure.get_viewport().get_canvas_transform().affine_inverse() * (figure.get_viewport_rect().size / 2.0)
	var far := ear.distance_to(figure.global_position)
	if not near and (far > HEARD or _speaking.size() >= MANY):
		return null
	var b := _bank_of(npc)
	if b == null:
		return null
	var g := Gibberish.new()
	g.name = "Voice"
	g.who = figure
	g.id = npc
	g.voice = v
	g.bank = b
	g.close_by = near
	g._left = seconds
	g.beats = beats_of(words, v, npc, emote, b.sounds)
	if g.beats.is_empty():
		g.free()
		return null
	figure.add_child(g)
	return g


## He falls silent.
static func hush(figure: Node2D) -> void:
	for g: Gibberish in _speaking.duplicate():
		if g.who == figure:
			g._over()


static func is_speaking(figure: Node2D) -> bool:
	return _speaking.any(func(g: Gibberish) -> bool: return g.who == figure)


# ---------------------------------------------------------------- from letters to sounds

## The syllables of a word: ["ba", "li"].
static func syllables(word: String) -> PackedStringArray:
	var out := PackedStringArray()
	var w := word.to_lower()
	if w.length() > 3 and w.ends_with("e") and not VOWELS.has(w[-2]): # (a silent one)
		w = w.left(-1)
	var onset := ""
	var i := 0
	while i < w.length():
		var c := w[i]
		if VOWELS.has(c) and not (c == "y" and i == 0):
			out.append((onset if onset != "" else "h") + String(VOWELS[c]))
			onset = ""
			while i + 1 < w.length() and VOWELS.has(w[i + 1]):
				i += 1
		elif ONSETS.has(c) and onset == "":
			onset = ONSETS[c]
		i += 1
	if out.is_empty() and onset != "":
		out.append(onset + "e")
	return out


## All he will say, one sound after another.
static func beats_of(words: String, v: Dictionary, npc: StringName, emote: String, has: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var dice := RandomNumberGenerator.new()
	dice.randomize()
	var step := 1.0 / float(v["speed"])
	var lilt := float(v["lilt"])
	var way: String = v["way"]
	var rest := 0.0
	if has.has("yawn") and words.length() > 12 and dice.randf() < 0.3:
		out.append({"s": "yawn", "wait": 0.0, "pitch": dice.randf_range(0.92, 1.06), "db": 1.0})
		rest = 1.75
	var sentence: Array[Dictionary] = []
	var word_n := 0
	var beat_n := 0
	for token in words.split(" ", false):
		var bare := ""
		for c in token:
			if (c >= "a" and c <= "z") or (c >= "A" and c <= "Z"):
				bare += c
		if bare.to_lower().begins_with("zz") and has.has("snore"):
			out.append({"s": "snore", "wait": rest, "pitch": dice.randf_range(0.95, 1.05), "db": 0.0})
			rest = 2.2
			continue
		if token.begins_with("..."):
			rest += 0.38 * float(v["pause"])
		if dice.randf() < float(v["unsure"]) and word_n > 0:
			rest += dice.randf_range(0.14, 0.34)
		var loud := bare.length() > 1 and bare == bare.to_upper()
		var parts := syllables(bare)
		for i in parts.size():
			var up := 0.0
			match way:
				"flat":
					up = dice.randf_range(-0.5, 0.5) * lilt
				"bouncy":
					up = (0.75 if beat_n % 2 == 0 else -0.45) * lilt + dice.randf_range(-0.35, 0.35) * lilt
				"sing":
					up = pow(2.0, TUNE[beat_n % TUNE.size()] / 12.0 * lilt * 2.2) - 1.0
				"drawl":
					up = lilt * (0.6 - 1.2 * i / maxf(parts.size(), 1.0)) - lilt * 0.12 * word_n
				"mutter":
					up = dice.randf_range(-0.8, 0.8) * lilt
				"dear":
					up = sin(beat_n * 0.85) * lilt * 0.8
				_:
					up = (0.55 if i == 0 and bare.length() > 3 else -0.15) * lilt + dice.randf_range(-0.25, 0.25) * lilt
			var b := {"s": parts[i], "wait": rest + (0.0 if out.is_empty() and sentence.is_empty() else step * (1.22 if i == 0 and bare.length() > 4 else 0.94)),
				"pitch": 1.0 + up + (0.10 if loud else 0.0), "db": (3.0 if loud else 0.0) + (-2.5 if way == "mutter" and i > 0 else 0.0)}
			rest = 0.0
			beat_n += 1
			sentence.append(b)
		word_n += 1
		var last := token[-1]
		if last in [".", "!", "?"] or token.ends_with("...") :
			_shape(sentence, last, float(v["last"]), way)
			out.append_array(sentence)
			sentence = []
			word_n = 0
			rest = (0.30 if last != "!" else 0.22) * float(v["pause"]) + (0.22 if token.ends_with("...") else 0.0)
		elif last in [",", ":", ";"]:
			rest = 0.15 * float(v["pause"])
	_shape(sentence, ".", float(v["last"]), way)
	out.append_array(sentence)
	if emote == "laugh": # his own laugh
		var many := dice.randi_range(3, 5)
		for i in many:
			out.append({"s": "ha" if npc != &"isolde" else "he", "wait": (0.28 if i == 0 else minf(step * 0.8, 0.17)), "pitch": 1.20 - 0.07 * i + (0.05 if i % 2 == 0 else 0.0), "db": 1.0 - 1.2 * i})
	elif emote == "zzz" and has.has("snore") and out.is_empty():
		out.append({"s": "snore", "wait": 0.0, "pitch": dice.randf_range(0.94, 1.06), "db": 0.0})
	return out


## How a sentence goes: down to its end, a question up, "!" higher and louder.
static func _shape(s: Array[Dictionary], end: String, last: float, way: String) -> void:
	var n := s.size()
	for i in n:
		var k := (i + 1.0) / n
		var up := 0.05 - 0.08 * k
		if i >= n - 2:
			up += (0.12 if i == n - 2 else 0.26) if end == "?" else last * (0.45 if i == n - 2 else 1.0)
		if end == "!":
			up += 0.07
			s[i]["db"] += 2.0
		if way == "drawl" and i == n - 1:
			s[i]["wait"] *= 1.2
		s[i]["pitch"] = clampf(float(s[i]["pitch"]) + up, 0.55, 1.9)


# ---------------------------------------------------------------- saying it

func _ready() -> void:
	_speaking.append(self)
	position = Vector2(0, -20)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i in 2: # one sound may still ring while the next begins
		var p := AudioStreamPlayer2D.new()
		p.bus = &"Voices"
		p.max_distance = HEARD * 1.5
		p.attenuation = 1.4 if not close_by else 0.4
		add_child(p)
		_mouths.append(p)
	_next = float(beats[0]["wait"])


func _process(delta: float) -> void:
	_t += delta
	_left -= delta
	if beats.is_empty() or (_left <= 0.0 and not close_by):
		if beats.is_empty() and _mouths.any(func(p: AudioStreamPlayer2D) -> bool: return p.playing) and _left > -2.5:
			return
		_over()
		return
	if _t < _next:
		return
	var b: Dictionary = beats.pop_front()
	var s := bank.sound(b["s"])
	if s:
		var p := _mouths[_turn]
		_turn = 1 - _turn
		p.stream = s
		p.pitch_scale = b["pitch"]
		p.volume_db = float(voice["loud"]) + float(b["db"]) + (0.0 if close_by else QUIET) - (11.0 if _behind_walls() else 0.0)
		p.play()
	if not beats.is_empty():
		_next = maxf(_next, _t - 0.03) + float(beats[0]["wait"])


func _behind_walls() -> bool:
	var home := get_tree().get_first_node_in_group(&"home") as Home
	return home != null and home.is_hidden(who.global_position)


func _over() -> void:
	_speaking.erase(self)
	set_process(false)
	queue_free()


func _exit_tree() -> void:
	_speaking.erase(self)
