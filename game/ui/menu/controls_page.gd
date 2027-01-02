class_name ControlsPage
extends MenuPage
## The key list: what each key does. The keys are read from the input map, so it stays right when they
## change. Scrolls with W / S or the wheel.

## Headings, and [input actions, name, use].
const LIST: Array = [
	"Moving",
	[[&"move_up", &"move_left", &"move_down", &"move_right"], "Walk", "Move around."],
	[[&"sprint"], "Sprint", "Hold while walking. Uses stamina."],
	[[&"dash"], "Dash", "A quick burst that goes through attacks."],
	"Riding",
	[[&"interact"], "Mount", "Beside your mount or griffin: up, and down again."],
	[[&"sprint"], "Gallop", "Hold in the saddle, or in flight. Uses its stamina."],
	[[&"whistle"], "Call your mount", "Tap: it appears under you, or goes home. Hold: choose any mount, also while you ride."],
	[[&"whistle_griffin"], "Call the griffin", "It comes flying."],
	[[&"dash"], "Mount skill", "In the saddle: what your mount can do. On the griffin: fly, land."],
	[[&"saddlebags"], "Saddlebags", "On the bear, or beside it: its bags."],
	"Fighting",
	[[&"stance"], "Combat stance", "Draw or put away sword and shield."],
	[[&"attack"], "Sword attack", "In combat stance: cut toward the mouse. Four blows make a combo."],
	[[&"attack_heavy"], "Shield attack", "In combat stance: strike with the shield."],
	[[&"block"], "Block", "In combat stance: hold the shield up."],
	[[&"skill_1", &"skill_4"], "Skills 1 to 4", "Your attacks, in combat stance. Change them on the Keys page."],
	[[&"skill_5", &"skill_8"], "Skills 5 to 8", "Two to move, two to make you stronger, in combat stance. Change them on the Keys page."],
	[[&"potion_health"], "Health potion", "Heals you. Refills at the bonfire."],
	[[&"potion_mana"], "Mana potion", "Gives mana for your skills. Refills at the bonfire."],
	"Tools and items",
	[[&"attack"], "Use item", "Chop, dig, plant, water, cast, build or eat."],
	[[&"interact"], "Interact", "Pick up, open, sit, sleep, feed a fire, talk."],
	[[&"hotbar_1", &"hotbar_10"], "Pick a slot", "Or scroll with the mouse over the bottom bar."],
	[[&"attack_heavy"], "Turn a piece", "While placing furniture: turn it."],
	[[&"attack_heavy"], "Equip", "On an item in the bar or bag: put it on."],
	"Talking to other hunters",
	[[&"chat"], "Chat", "Write, then Enter again to say it."],
	[[&"emotes"], "Emotes", "Show a feeling: press its number or click it."],
	[[&"ping"], "Ping", "Click the wheel: look here. Hold and pull: choose from eight."],
	"Screens",
	[[&"zoom_in"], "Zoom", "Scroll up to look closer, down to see more."],
	[[&"inventory"], "Inventory", "Gear, bag and things made by hand. Drag to move."],
	[[&"armoury"], "Armoury", "Every armor in the game, to try on."],
	[[&"map"], "World map", "All the ground you have explored."],
	[[&"full_screen"], "Full screen", "Full screen, and back to the window."],
	[[&"pause"], "Menu", "This screen. Closes open panels first."],
	"Testing",
	[[&"time_fast"], "Fast forward", "Hold: time runs 30 times faster."],
	[[&"debug_skeleton"], "Hit areas", "Show hit areas and your skeleton."],
	[[&"debug_rig"], "Fitting bench", "See your armor move and fit its pieces."],
	[[&"debug_conquest"], "Crown & Conquest", "Open the test board."],
]
const ROW_H := 17.0
const TOP := 12.0
const KEYS_W := 78.0
const NAME_W := 92.0

var selected: int = 1
var _scroll: int = 0


func title() -> String:
	return "Controls"


func icon() -> String:
	return "controls"


func hint() -> String:
	return LIST[selected][2] if LIST[selected] is Array else ""


func keys() -> Array:
	return [["W", ""], ["S", "Scroll"]]


func opened() -> void:
	selected = 1
	_scroll = 0


func act(what: StringName) -> bool:
	if what != &"up" and what != &"down":
		return false
	var step := 1 if what == &"down" else -1
	var next := selected + step
	while next >= 0 and next < LIST.size() and LIST[next] is String:
		next += step
	if next < 0:
		_scroll = 0
	elif next < LIST.size():
		selected = next
	var shown := _visible_rows()
	if selected - 1 < _scroll:
		_scroll = maxi(selected - 1, 0)
	elif selected >= _scroll + shown:
		_scroll = selected - shown + 1
	return true


func hover_row(i: int) -> void:
	if LIST[_scroll + i] is Array:
		selected = _scroll + i


func _visible_rows() -> int:
	return int((size.y - TOP - 6.0) / ROW_H)


func _draw() -> void:
	_rows.clear()
	var shown := _visible_rows()
	for n in mini(shown, LIST.size() - _scroll):
		var i := _scroll + n
		var r := Rect2(16, TOP + n * ROW_H, size.x - 40, ROW_H)
		add_row(r)
		if LIST[i] is String:
			heading(LIST[i], r.position + Vector2(0, 13), r.size.x)
			continue
		var on := i == selected
		if on:
			lit_bar(r)
		var x := r.position.x + 6
		var actions: Array = LIST[i][0]
		for a in actions.size():
			var names := keys_of(actions[a])
			if names.is_empty():
				continue
			if a > 0 and actions.size() == 2: # a range: 1 - 0
				text("to", Vector2(x + 1, r.position.y + 12), DIM)
				x += 13
			x += cap(names[0], Vector2(x, r.position.y + 2.5)) + 2
		text(LIST[i][1], r.position + Vector2(KEYS_W, 12), LIT if on else CREAM)
		text(cut(LIST[i][2], r.size.x - KEYS_W - NAME_W - 4), r.position + Vector2(KEYS_W + NAME_W, 12),
			CREAM if on else DIM)
	scroll_bar(Rect2(size.x - 15, TOP + 2, 3, shown * ROW_H - 4), float(_scroll) / LIST.size(), float(shown) / LIST.size())
