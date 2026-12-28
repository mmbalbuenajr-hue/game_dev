class_name Songs
extends RefCounted
## The songs of Lucan the bard (data/town/songs.json, designer-editable; docs/town.md "Songs"). He makes one when a hunter has killed
## enough of a kind (`of`, `n`; Bestiary), and one for every boss. He plays the hunter one a day (Conversation "Play me a song"):
## it goes with him for SECONDS and gives what it says (gear stats, regeneration, or a jewel's power: Equipment.song).

const FILE := "res://data/town/songs.json"
const SECONDS := 900.0

static var _all: Dictionary = {}


static func all() -> Dictionary:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _all


static func gives(id: StringName) -> Dictionary:
	return (all().get(String(id), {}) as Dictionary).get("gives", {})


static func title(id: StringName) -> String:
	return String((all().get(String(id), {}) as Dictionary).get("name", ""))


## Those he has made so far.
static func known(tree: SceneTree) -> Array[StringName]:
	var out: Array[StringName] = []
	var book := tree.get_first_node_in_group(&"bestiary") as Bestiary
	for id: String in all():
		var s: Dictionary = all()[id]
		if s["of"] == "" or (book and slain(book, StringName(s["of"])) >= int(s["n"])):
			out.append(StringName(id))
	return out


## How many of a kind, its cousins of the other seasons too (dusk_wolf is a wolf to a bard).
static func slain(book: Bestiary, kind: StringName) -> int:
	return book.slain(kind) + book.slain(StringName("dusk_" + String(kind))) + book.slain(StringName("frostbound_" + String(kind))) + book.slain(StringName("autumn_" + String(kind)))
