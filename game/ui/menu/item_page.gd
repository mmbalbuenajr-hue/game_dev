class_name ItemPage
extends MenuPage
## The Book of Items: everything there is to have (ItemBook). Left, shelves of pictures under a tab for each
## group (what he hasn't had yet is a shadow); right, the chosen thing: what it is, what it does, how to get it
## and what it is used for.

const COLUMNS := 6
const ROWS := 7
const CELL := 26.0
const SHELVES := Vector2(16, 40)
const LIST_W := COLUMNS * CELL
## Group (-1: everything) and the item on its tab.
const TABS: Array = [[-1, ""], [ItemGroups.Group.TOOLS, "knight_sword"], [ItemGroups.Group.ARMOR, "knight_helm"], [ItemGroups.Group.FOOD, "carrot"],
	[ItemGroups.Group.FISH, "silver_roach"], [ItemGroups.Group.MATERIALS, "logs"], [ItemGroups.Group.HOUSE, "home_chair"]]
const TAB_W := 22.0
const FOUND := Color(0.1, 0.09, 0.08, 0.85)
const UNFOUND := Color(0.21, 0.185, 0.155, 0.9) ## lighter, so the shadow on it shows

var group: int = 0
var selected: int = 0
var shown: Array[ItemData] = []
var _first: int = 0 ## the topmost shelf shown
var _mouse_group: int = -1
var _book: ItemBook
var _icons: Array[Texture2D] = []


func title() -> String:
	return "BOOK OF ITEMS"


func icon() -> String:
	return "items"


func hint() -> String:
	if _book == null:
		return ""
	return "%s.  Written down once you have carried it.  %d / %d found." % [group_name(), _book.known_count(), _book.items.size()]


func keys() -> Array:
	return [["W", ""], ["A", ""], ["S", ""], ["D", "CHOOSE"], ["F", "NEXT SHELF"]]


func opened() -> void:
	_book = get_tree().get_first_node_in_group(&"item_book") as ItemBook
	if _book == null:
		return
	_book.prepare()
	if _icons.is_empty():
		for t: Array in TABS:
			_icons.append((load("res://data/items/%s.tres" % t[1]) as ItemData).icon if t[1] != "" else null)
	var was := selected
	var first := _first
	show_group(group)
	selected = mini(was, shown.size() - 1)
	_first = first


func group_name() -> String:
	return "All things" if TABS[group][0] < 0 else ItemGroups.NAMES[TABS[group][0]]


func show_group(which: int) -> void:
	group = posmod(which, TABS.size())
	shown.clear()
	for item in _book.items:
		if TABS[group][0] < 0 or ItemGroups.of(item) == TABS[group][0]:
			shown.append(item)
	selected = 0
	_first = 0


func act(what: StringName) -> bool:
	if _book == null or shown.is_empty():
		return false
	if what == &"accept":
		show_group(group + 1)
		return true
	var step: int = {&"up": -COLUMNS, &"down": COLUMNS, &"left": -1, &"right": 1}.get(what, 0)
	if what == &"down" and selected + step >= shown.size() and selected / COLUMNS < (shown.size() - 1) / COLUMNS:
		selected = shown.size() - 1 # onto a last shelf that isn't full
	elif selected + step >= 0 and selected + step < shown.size():
		selected += step
	_first = clampi(_first, maxi(selected / COLUMNS - ROWS + 1, 0), selected / COLUMNS)
	return true


func hover_row(row: int) -> void:
	_mouse_group = row if row < TABS.size() else -1


func click_row(row: int, _at: Vector2) -> void:
	if row < TABS.size():
		show_group(row)
	else:
		selected = _first * COLUMNS + row - TABS.size()


func _draw() -> void:
	_rows.clear()
	if _book == null:
		return
	for i in TABS.size():
		var r := Rect2(SHELVES.x + i * TAB_W, 14, TAB_W - 2, 20)
		add_row(r)
		var on := i == group
		plate(r, Color(0.45, 0.29, 0.14, 0.9) if on else (Color(0.2, 0.17, 0.13, 0.9) if i == _mouse_group else Color(0.03, 0.035, 0.045, 0.75)), GOLD if on else LINE)
		if _icons[i]:
			draw_texture(_icons[i], (r.get_center() - _icons[i].get_size() / 2.0).floor())
		else:
			text_mid("ALL", r.get_center() + Vector2(0, 3), LIT)
	for i in range(_first * COLUMNS, mini((_first + ROWS) * COLUMNS, shown.size())):
		var n := i - _first * COLUMNS
		var r := Rect2(SHELVES + Vector2(n % COLUMNS, n / COLUMNS) * CELL, Vector2(CELL - 2, CELL - 2))
		add_row(r)
		var on := i == selected
		plate(r, Color(0.45, 0.29, 0.14, 0.9) if on else (FOUND if _book.is_known(shown[i].id) else UNFOUND), GOLD if on else LINE)
		_picture(shown[i], r)
	var shelves := ceili(shown.size() / float(COLUMNS))
	if shelves > ROWS: # how far down the shelves are
		var track := Rect2(9, SHELVES.y, 2, ROWS * CELL - 2)
		draw_rect(track, LINE)
		draw_rect(Rect2(9, track.position.y + track.size.y * _first / shelves, 2, track.size.y * ROWS / shelves), GOLD)
	if selected < shown.size():
		_draw_item(shown[selected], Rect2(SHELVES.x + LIST_W + 10, 14, size.x - SHELVES.x - LIST_W - 24, size.y - 26))


## An item's picture in the middle of a box; a shadow if he has never had it.
func _picture(item: ItemData, r: Rect2, scale_: float = 1.0) -> void:
	if item.icon == null:
		return
	var s := item.icon.get_size() * scale_
	draw_texture_rect(item.icon, Rect2((r.position + (r.size - s) / 2.0).floor(), s), false,
		Color.WHITE if _book.is_known(item.id) else Color(0.03, 0.025, 0.02, 0.9))


func _draw_item(item: ItemData, page: Rect2) -> void:
	plate(page)
	var known := _book.is_known(item.id)
	var x := page.position.x + 9
	var w := page.size.x - 18
	var y := page.position.y + 14
	text(item.display_name.to_upper() if known else "? ? ?", Vector2(x, y), LIT)
	draw_rect(Rect2(x, y + 4, w, 1), LINE)
	var box := Rect2(x, y + 9, 54, 54)
	draw_rect(box, Color("2a2419"))
	draw_rect(box, GOLD if known else LINE, false, 1.0)
	_picture(item, box, 3.0)
	var beside := Vector2(x + 62, y + 16)
	text(ItemGroups.NAMES[ItemGroups.of(item)].to_upper(), beside, GOLD)
	var below := paragraph(item.description if known else "Not found yet.", beside + Vector2(0, 13), w - 62, CREAM if known else DIM)
	if known:
		for fact: Array in _facts(item):
			if below > page.end.y - 100:
				break
			below = paragraph(fact[0], Vector2(beside.x, below + 1), w - 62, fact[1]) - 1
	y = maxf(y + 78, below + 6)
	y = _draw_sources(item, Vector2(x, y), w, page.end.y, known)
	if known:
		_draw_uses(item, Vector2(x, y + 5), w, page.end.y)


## What it does, line by line: [text, colour].
func _facts(item: ItemData) -> Array:
	var good := Color("8fbf6a")
	var out: Array = []
	if item.base_damage > 0.0 and ItemGroups.of(item) == ItemGroups.Group.TOOLS:
		out.append([" + ".join(item.damage_lines()) + " damage", good])
	var stats: Array[String] = []
	for s: StringName in ItemData.STATS:
		if item.stat(s) != 0:
			stats.append("%+d %s" % [item.stat(s), String(s)])
	if not stats.is_empty():
		out.append([", ".join(stats), good])
	if Elements.of_item(item) != &"":
		out.append(["Element: " + Elements.title(Elements.of_item(item)), Elements.color(Elements.of_item(item))])
	for power in item.charm_lines():
		out.append([power, Color("e6c878")])
	if item.eat_health > 0.0 or item.eat_stamina > 0.0:
		var eaten: Array[String] = []
		if item.eat_health > 0.0:
			eaten.append("+%d health" % roundi(item.eat_health))
		if item.eat_stamina > 0.0:
			eaten.append("+%d stamina" % roundi(item.eat_stamina))
		out.append([", ".join(eaten), good])
	if not item.meal.is_empty():
		out.append(["%s, %d min" % [item.meal_text(), roundi(item.meal_seconds / 60.0)], good])
	if item.burn_seconds > 0.0:
		out.append(["Burns %s" % ("a whole day" if item.burn_seconds >= 1200.0 else ("half a day" if item.burn_seconds >= 600.0 else "a while")), Color("e8792a")])
	return out


func _draw_sources(item: ItemData, at: Vector2, w: float, bottom: float, known: bool) -> float:
	heading("HOW TO GET IT" if known else "WHERE TO LOOK", at, w)
	var y := at.y + 5
	var recipe := _book.recipe_for(item.id)
	if recipe and known:
		for i in recipe.ingredients.size():
			var r := Rect2(at.x + i * 42, y, 18, 18)
			draw_texture(recipe.ingredients[i].icon, r.position + Vector2(1, 1))
			text("x%d" % recipe.amount(i), r.position + Vector2(20, 12), LIT)
		y += 19
	var bestiary := _book.get_parent() as Bestiary
	var list: Array[String] = []
	var unmet := false
	for s: Array in _book.sources(item.id):
		if s[1] != &"" and bestiary and not bestiary.is_known(s[1]):
			unmet = true
		else:
			list.append(String(s[0]).to_upper())
	if unmet:
		list.append("MONSTERS NOT MET YET")
	var column := 0
	for i in list.size():
		var line := list[i]
		if column == 1 and maxf(UiFrame.width(line), UiFrame.width(list[i - 1])) > w / 2.0 - 12: # too long for two side by side
			column = 0
			y += 11
		if y + 11 > bottom - (52 if known and not _book.uses(item.id).is_empty() else 6):
			break
		var from := Vector2(at.x + column * w / 2.0, y + 10)
		draw_texture(art("bullet"), from + Vector2(0, -5))
		text(line, from + Vector2(9, 0), CREAM)
		column += 1
		if column > 1:
			column = 0
			y += 11
	return y + (18 if column == 1 else 7)


func _draw_uses(item: ItemData, at: Vector2, w: float, bottom: float) -> void:
	var list := _book.uses(item.id)
	if list.is_empty() or at.y + 24 > bottom:
		return
	heading("USED FOR", at, w)
	var across := int(w / 20.0)
	var most := across * maxi(int((bottom - at.y - 7) / 20.0), 1)
	for i in mini(list.size(), most):
		var r := Rect2(at + Vector2((i % across) * 20, 5 + (i / across) * 20), Vector2(19, 19))
		if i == most - 1 and list.size() > most:
			text("+%d" % (list.size() - most + 1), r.position + Vector2(2, 13), LIT)
		else:
			if not _book.is_known(list[i].id):
				draw_rect(r, UNFOUND)
			_picture(list[i], r)
