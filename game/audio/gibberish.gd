class_name Gibberish
extends Node2D
## The townsfolk talk out loud, in an old tongue that nobody ever spoke (docs/town.md "Gibberish"): for every sentence of what stands in the bubble a spoken one
## out of his own VoiceBank, about as long, and ending the same way (a question is asked, "!" is called out). The same words are always answered by the same sounds.
## SpeechBubble.say speaks whatever a townsman says over his head; Conversation has him speak close by. At most MANY at once; from inside a house one hears a
## murmur. Bus Voices, with a slider of its own. Sounds only: every PC speaks for itself.

const FILE := "res://data/town/voices.json"
const BANKS := "res://assets/audio/voices/%s.res"
const MANY := 3
const HEARD := 250.0 ## px
const QUIET := -3.5 ## dB, of a voice in the street
const VOWELS := "aeiouy"

static var _all: Dictionary = {}
static var _banks: Dictionary = {}
static var _speaking: Array[Gibberish] = []

var who: Node2D
var id: StringName
var voice: Dictionary
var bank: VoiceBank
var close_by: bool = false
var lines: Array[Dictionary] = [] ## what is still to come: {"s": sentence of the bank, "wait": s before it, "pitch", "db"}
var _t: float = 0.0
var _left: float = 0.0 ## s he may still talk
var _mouth: AudioStreamPlayer2D
var _silent: float = 0.0 ## s till he goes on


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
	g.lines = lines_of(words, npc, emote, b, seconds if not near else 60.0)
	if g.lines.is_empty():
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


# ---------------------------------------------------------------- from words to sentences

## How many syllables, more or less: groups of vowels.
static func syllables(words: String) -> int:
	var n := 0
	var before := false
	for c in words.to_lower():
		var now := VOWELS.contains(c)
		if now and not before:
			n += 1
		before = now
	return n


## The sentences in it: [words, how it ends]. Very short ones are taken together ("Stone. Stone. Gold!").
static func sentences(words: String) -> Array[Array]:
	var out: Array[Array] = []
	var now := ""
	var text := words.replace("...", ",").strip_edges()
	for i in text.length():
		var c := text[i]
		now += c
		if c in [".", "!", "?"] and (i + 1 == text.length() or text[i + 1] == " "):
			out.append([now.strip_edges(), c])
			now = ""
	if syllables(now) > 0 or now.to_lower().contains("zz"):
		out.append([now.strip_edges(), "."])
	var few: Array[Array] = []
	for s in out:
		if not few.is_empty() and syllables(few[-1][0]) + syllables(s[0]) <= 7 and not String(s[0]).to_lower().begins_with("zz") and not String(few[-1][0]).to_lower().begins_with("zz"):
			few[-1] = [few[-1][0] + " " + s[0], s[1]]
		elif syllables(s[0]) > 0 or String(s[0]).to_lower().begins_with("zz"):
			few.append(s)
	return few


## All he will say, one sentence after another, in `seconds` or a little more.
static func lines_of(words: String, npc: StringName, emote: String, bank: VoiceBank, seconds: float = 60.0) -> Array[Dictionary]:
	var v := voice_of(npc)
	var out: Array[Dictionary] = []
	var used: Array[String] = []
	var t := 0.0
	for s in sentences(words):
		var said: String = s[0]
		if out.size() > 0 and t > seconds - 0.4:
			break
		if said.to_lower().begins_with("zz"):
			if bank.sounds.has("snore"):
				out.append({"s": "snore", "wait": 0.25 if not out.is_empty() else 0.0, "pitch": 1.0, "db": 0.0})
				t += bank.long("snore")
			continue
		var want := syllables(said) / float(v["speed"]) + 0.25
		var fits: Array[String] = []
		for id: String in bank.sounds:
			if bank.end(id) == s[1] and not id in used:
				fits.append(id)
		if fits.is_empty():
			continue
		var miss := func(id: String) -> float: return absf(bank.long(id) - want) + maxf(t + bank.long(id) - seconds - 0.8, 0.0) * 3.0
		fits.sort_custom(func(a: String, b: String) -> bool: return miss.call(a) < miss.call(b))
		var near_ := fits.filter(func(id: String) -> bool: return miss.call(id) < miss.call(fits[0]) + 0.45)
		var h := absi(hash(said))
		var pick: String = near_[h % mini(near_.size(), 4)]
		used.append(pick)
		var loud := Array(said.split(" ")).any(func(w: String) -> bool: return syllables(w) > 0 and w.length() > 2 and w == w.to_upper())
		out.append({"s": pick, "wait": 0.0 if out.is_empty() else 0.22 * float(v["pause"]), "pitch": 1.0 + (h % 7 - 3) * 0.008 + (0.03 if loud else 0.0), "db": 2.0 if loud else 0.0})
		t += out[-1]["wait"] + bank.long(pick)
	if emote == "laugh" and t < seconds:
		for id: String in bank.sounds:
			if bank.end(id) == "laugh":
				out.append({"s": id, "wait": 0.12, "pitch": 1.0, "db": 0.0})
	elif emote == "zzz" and out.is_empty() and bank.sounds.has("snore"):
		out.append({"s": "snore", "wait": 0.0, "pitch": randf_range(0.95, 1.05), "db": 0.0})
	return out


# ---------------------------------------------------------------- saying it

func _ready() -> void:
	_speaking.append(self)
	position = Vector2(0, -20)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mouth = AudioStreamPlayer2D.new()
	_mouth.bus = &"Voices"
	_mouth.max_distance = HEARD * 1.5
	_mouth.attenuation = 1.4 if not close_by else 0.4
	add_child(_mouth)
	_silent = lines[0]["wait"]


func _process(delta: float) -> void:
	_left -= delta
	if _mouth.playing:
		if not close_by and _left < -1.2: # (his bubble is long gone: his voice dies away)
			_mouth.volume_db -= 60.0 * delta
			if _left < -1.8:
				_over()
		return
	if lines.is_empty() or not close_by and _left <= 0.3:
		_over()
		return
	_silent -= delta
	if _silent > 0.0:
		return
	var b: Dictionary = lines.pop_front()
	_silent = float(lines[0]["wait"]) if not lines.is_empty() else 0.0
	_mouth.stream = bank.sound(b["s"])
	_mouth.pitch_scale = b["pitch"]
	_mouth.volume_db = float(voice["loud"]) + float(b["db"]) + (0.0 if close_by else QUIET) - (11.0 if _behind_walls() else 0.0)
	_mouth.play()


func _behind_walls() -> bool:
	var home := get_tree().get_first_node_in_group(&"home") as Home
	return home != null and home.is_hidden(who.global_position)


func _over() -> void:
	_speaking.erase(self)
	set_process(false)
	queue_free()


func _exit_tree() -> void:
	_speaking.erase(self)
