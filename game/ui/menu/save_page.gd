class_name SavePage
extends MenuPage
## Save data: the slots of SaveGame. Each shows the day, the place, the time played and the gear worn.
## Saving over a game and loading one both ask first (press again).

const ROW_H := 74.0
const TOP := 10.0
const BUTTON := Vector2(56, 17)

var slot: int = 1
var loading: bool = false ## the LOAD button is chosen (else SAVE)
var _ask: bool = false ## the chosen button waits for a second press
var _note: String = ""
var _slots: Array[Dictionary] = []
var _saves: SaveGame


func title() -> String:
	return "SAVE DATA"


func icon() -> String:
	return "save"


func hint() -> String:
	if _note != "":
		return _note
	if _ask:
		return "Load this game? Anything since your last save is lost. Press again." if loading \
			else "Replace this saved game? Press again."
	if not OS.is_userfs_persistent():
		return "This browser forgets saved games when the page is closed."
	return "Continue a saved game." if loading else "Save your game here."


func keys() -> Array:
	return [["W", ""], ["S", "SLOT"], ["A", ""], ["D", "SAVE / LOAD"], ["F", "CONFIRM"]]


func opened() -> void:
	_saves = get_tree().get_first_node_in_group(&"save_game") as SaveGame
	loading = false
	_reset()
	_refresh()


func _reset() -> void:
	_ask = false
	_note = ""


func _refresh() -> void:
	_slots.clear()
	for i in SaveGame.SLOTS:
		_slots.append(SaveGame.summary(i + 1))


func act(what: StringName) -> bool:
	match what:
		&"up", &"down":
			_reset()
			slot = posmod(slot - 1 + (1 if what == &"down" else -1), SaveGame.SLOTS) + 1
		&"left", &"right":
			_reset()
			loading = what == &"right"
		&"accept":
			_confirm()
		_:
			return false
	return true


## Rows: three to a slot: the slot, its SAVE and its LOAD.
func hover_row(i: int) -> void:
	var over := i / 2 + 1
	var load_it := i % 2 == 1
	if over != slot or load_it != loading:
		_reset()
		slot = over
		loading = load_it


func click_row(i: int, _at: Vector2) -> void:
	hover_row(i)
	_confirm()


func _confirm() -> void:
	if _saves == null:
		return
	var used := not _slots[slot - 1].is_empty()
	_note = ""
	if loading and not used:
		_note = "This slot is empty."
		return
	if loading and Coop.active():
		_note = "You can't load a game while playing together."
		return
	if not loading and _saves.blocked() != "":
		_note = "You can't save now: %s." % _saves.blocked().to_lower()
		return
	if used and not _ask:
		_ask = true
		return
	_ask = false
	if loading:
		_note = "Loading..." if _saves.load_slot(slot) else "This saved game can't be read."
	elif _saves.save(slot):
		_note = "Game saved."
		_refresh()
	else:
		_note = "The game could not be saved."


func _draw() -> void:
	_rows.clear()
	for i in SaveGame.SLOTS:
		var r := Rect2(16, TOP + i * ROW_H, size.x - 32, ROW_H - 7)
		var on := i + 1 == slot
		plate(r, Color(0.03, 0.035, 0.045, 0.75), GOLD if on else LINE)
		if on:
			lit_bar(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 16)))
		text("SLOT %d" % (i + 1), r.position + Vector2(9, 12), LIT if on else CREAM)
		var s := _slots[i] if i < _slots.size() else {}
		if s.is_empty():
			text("EMPTY", r.position + Vector2(9, 40), FAINT)
		else:
			text_right(String(s["saved_at"]).left(16), Vector2(r.end.x - 9, r.position.y + 12), CREAM if on else DIM)
			text("DAY %d" % int(s["day"]), r.position + Vector2(9, 31), LIT)
			text("%s, %s" % [String(s["season"]).replace("_", " ").to_upper(), String(s["phase"]).to_upper()], r.position + Vector2(56, 31), CREAM)
			text(String(s["place"]), r.position + Vector2(9, 44), CREAM)
			text("PLAYED %s" % _time(float(s["play_seconds"])), r.position + Vector2(9, 57), DIM)
			var gear: Array = s.get("gear", [])
			for g in gear.size():
				var item := SaveGame.resource(String(gear[g])) as ItemData
				if item and item.icon:
					var at := r.position + Vector2(168 + g * 20, 34)
					plate(Rect2(at - Vector2(1, 1), Vector2(18, 18)))
					draw_texture(item.icon, at)
		for b in 2:
			var box := Rect2(Vector2(r.end.x - BUTTON.x - 9, r.position.y + 21 + b * 21), BUTTON)
			add_row(box)
			_button(box, "LOAD" if b == 1 else "SAVE", on and loading == (b == 1), b == 0 or not s.is_empty())


func _button(r: Rect2, label: String, on: bool, usable: bool) -> void:
	plate(r, Color(0.5, 0.33, 0.16, 0.95) if on else Color(0.09, 0.09, 0.1, 0.9), GOLD if on else LINE)
	text_mid("SURE?" if on and _ask else label, Vector2(r.get_center().x, r.position.y + 11),
		(LIT if on else CREAM) if usable else FAINT)


static func _time(seconds: float) -> String:
	return "%d:%02d" % [int(seconds / 3600.0), int(seconds / 60.0) % 60]
