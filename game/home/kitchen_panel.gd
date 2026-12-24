class_name KitchenPanel
extends StationPanel
## Making food (group kitchen_panel). One panel for the whole kitchen (Home, Furnishing.use = &"cook"): the table, the
## pot, the oven and the spit are marks along the top, each with a bar for what cooks in it, and the fire at
## the end (a click opens its fuel). The pot over the bonfire has only the pot, with the basic dishes; the plain
## counter (use &"prepare") only the table.
##
## Under them the dishes, lit when he carries what they take; below, what the chosen one takes, the work, and
## the dish. A click chooses a dish; a click on the work, the dish or the chosen one again starts it. On the
## table it is made at once (holding the button keeps going); over the fire it cooks by itself (Cooker), he may
## walk off, and a click takes it out when it is done.

const COLUMNS := 4
const WORK := 0.9 ## seconds a dish takes on the table
const HEALTH := Color("d0544a")
const STAMINA := Color("7fb356")
const BONUS := Color("e8b341")
const TABLE := &"prepare"
const TITLES := {&"prepare": "KITCHEN", &"pot": "POT", &"oven": "OVEN", &"spit": "SPIT"}

var recipes: Array[Recipe] = [] ## the dishes of the mark that is open
var chosen: int = 0
var progress: float = -1.0 ## 0..1 while he works at the table, -1 when not
var tabs: Array[StringName] = [TABLE]
var tab: int = 0
var cooker: Cooker
var _knock: float = 0.0
var _marks: Dictionary = {}
var _rows: int = 2


func _ready() -> void:
	super()
	add_to_group(&"kitchen_panel")
	for id: String in ["prepare", "pot", "oven", "spit", "fire"]:
		_marks[StringName(id)] = load("res://assets/art/ui/hud/cook_%s.png" % id) as Texture2D


## `with`: the fire's Cooker, null for a table with no fire. `table`: food is cut up here too.
func open_kitchen(at: Node2D, with: Cooker, table: bool) -> void:
	cooker = with
	tabs = []
	if table:
		tabs.append(TABLE)
	if with:
		tabs.append_array(with.kinds)
	tab = 0
	for i in tabs.size(): # something is done: that first
		if with and with.is_ready_to_eat(tabs[i]):
			tab = i
	_rows = 1
	for kind in tabs:
		_rows = maxi(_rows, ceili(_dishes(kind).size() / float(COLUMNS)))
	body = Vector2(148, 9 + (32 if with else 0) + _rows * (SLOT + GAP) + 47)
	lift = 50.0 if with and not table else (-30.0 if with else 30.0)
	aside = 128.0 if with and table else 0.0 # beside the kitchen: what cooks stays in view
	leave_distance = 96.0 if with else 60.0
	show_tab(tab)
	open_at(at)


func _dishes(kind: StringName) -> Array[Recipe]:
	return Cooker.recipes_at(&"kitchen") if kind == TABLE else cooker.dishes(kind)


func kind() -> StringName:
	return tabs[tab]


func show_tab(i: int) -> void:
	tab = clampi(i, 0, tabs.size() - 1)
	progress = -1.0
	recipes = _dishes(kind())
	chosen = 0
	if cooker and cooker.jobs.has(kind()):
		chosen = maxi(recipes.find(cooker.jobs[kind()]["recipe"]), 0)
	else:
		for j in recipes.size():
			if _player and recipes[j].can_craft(_player.inventory):
				chosen = j
				break
	title = "COOKING POT" if tabs == [&"pot"] else String(TITLES[kind()])


func open_at(at: Node2D) -> void:
	progress = -1.0
	super(at)
	show_tab(tab)


func _top() -> float:
	return 9.0 + (32.0 if cooker else 0.0)


func tab_rect(i: int) -> Rect2:
	return Rect2(Vector2(9.0 + i * (SLOT + GAP), TAB_H + 9.0), Vector2(SLOT, SLOT))


func fire_rect() -> Rect2:
	return Rect2(Vector2(body.x - SLOT - 9.0, TAB_H + 9.0), Vector2(SLOT, SLOT))


func dish_rect(i: int) -> Rect2:
	return row_rect(i % COLUMNS, COLUMNS, _top() + (i / COLUMNS) * (SLOT + GAP))


func _work_y() -> float:
	return body.y - SLOT - 12.0


func need_rect(i: int) -> Rect2:
	return Rect2(Vector2(9.0 + i * (SLOT + GAP), TAB_H + _work_y()), Vector2(SLOT, SLOT))


func result_rect() -> Rect2:
	return Rect2(Vector2(body.x - SLOT - 9.0, TAB_H + _work_y()), Vector2(SLOT, SLOT))


## Starts on the chosen dish, or takes out the one that is done. False if he lacks something.
func prepare() -> bool:
	if recipes.is_empty() or _player == null:
		return false
	if kind() != TABLE:
		if cooker.is_ready_to_eat(kind()):
			if not cooker.collect(kind(), _player.inventory):
				return false
			_player.play_sound(&"pluck")
			return true
		if not cooker.fire.is_lit():
			_open_fire()
			return false
		if cooker.start(kind(), recipes[chosen], _player.inventory):
			_player.play_sound(&"water_plop" if kind() == &"pot" else &"trunk_knock")
			return true
		return false
	if progress >= 0.0 or not recipes[chosen].can_craft(_player.inventory):
		return false
	progress = 0.0
	_knock = 0.0
	return true


func _open_fire() -> void:
	var panel := get_tree().get_first_node_in_group(&"fire_panel") as StationPanel
	if panel:
		panel.open_at(cooker.fire)


func _clicked(at: Vector2, right: bool) -> void:
	if right:
		return
	if cooker:
		if fire_rect().has_point(at):
			_open_fire()
			return
		for i in tabs.size():
			if tab_rect(i).has_point(at):
				show_tab(i)
				return
	var busy := progress >= 0.0 or (kind() != TABLE and cooker.jobs.has(kind()))
	for i in recipes.size():
		if dish_rect(i).has_point(at):
			if i == chosen or busy:
				prepare()
			chosen = i if not busy else chosen
			return
	if at.y > TAB_H + _work_y() and at.x > need_rect(3).position.x - 2.0:
		prepare()


func _process(delta: float) -> void:
	if visible and cooker and not is_instance_valid(cooker):
		close()
		return
	super(delta)
	if not visible:
		progress = -1.0
	if progress < 0.0:
		return
	progress += delta / WORK
	_knock -= delta
	if _knock <= 0.0: # the knife on the board
		_knock = 0.22
		_player.play_sound(&"trunk_knock")
	if progress >= 1.0:
		progress = -1.0
		recipes[chosen].craft(_player.inventory)
		_player.play_sound(&"pluck")
		if Input.is_action_pressed(&"attack") and result_rect().grow(20.0).has_point(_mouse):
			prepare()


func _draw_body() -> void:
	if _player == null or recipes.is_empty():
		return
	var over: ItemData = null
	if cooker:
		_draw_marks()
	var job: Dictionary = cooker.jobs.get(kind(), {}) if cooker and kind() != TABLE else {}
	for i in recipes.size():
		var r := dish_rect(i)
		draw_slot(r, i == chosen)
		draw_item(r, recipes[i].result, recipes[i].result_count, not recipes[i].can_craft(_player.inventory) and not (job and i == chosen))
		if r.has_point(_mouse):
			over = recipes[i].result
	var recipe := recipes[chosen]
	draw_rect(Rect2(10, TAB_H + _work_y() - 6.0, body.x - 20, 1), Color(0, 0, 0, 0.5))
	if not job.is_empty():
		_draw_cooking()
	else:
		for i in recipe.ingredients.size():
			var r := need_rect(i)
			var have := Recipe.have(_player.inventory, recipe.ingredients[i])
			draw_slot(r)
			draw_item(r, recipe.ingredients[i], recipe.amount(i), have < recipe.amount(i))
			if r.has_point(_mouse):
				over = recipe.ingredients[i]
	var out := result_rect()
	var done := not job.is_empty() and cooker.is_ready_to_eat(kind())
	var can := recipe.can_craft(_player.inventory) if job.is_empty() else done
	draw_slot(out, can)
	draw_item(out, recipe.result, recipe.result_count, not can)
	if done:
		draw_brackets(out)
	if out.has_point(_mouse):
		over = recipe.result
	var tool_at := Vector2(out.position.x - 19.0, out.position.y + 4.0)
	if kind() == TABLE:
		_draw_knife(tool_at)
	elif job.is_empty():
		draw_texture(_marks[&"fire"], tool_at + Vector2(0, 0), Color.WHITE if cooker.fire.is_lit() else Color(0.35, 0.35, 0.38))
	if over:
		_draw_name(over)


## The table, pot, oven and spit, and the fire: which is open, and how far what cooks in each has come.
func _draw_marks() -> void:
	for i in tabs.size():
		var r := tab_rect(i)
		draw_slot(r, i == tab)
		draw_texture(_marks[tabs[i]], r.position + Vector2(4, 4), Color.WHITE if i == tab or r.has_point(_mouse) else Color(0.72, 0.72, 0.72))
		if cooker.jobs.has(tabs[i]):
			_bar(Rect2(r.position + Vector2(4, SLOT - 5), Vector2(SLOT - 8, 2)), cooker.progress(tabs[i]))
			if cooker.is_ready_to_eat(tabs[i]):
				draw_brackets(r)
	var f := fire_rect()
	draw_slot(f, cooker.fire.is_lit())
	draw_texture(_marks[&"fire"], f.position + Vector2(4, 4), Color.WHITE if cooker.fire.is_lit() else Color(0.35, 0.35, 0.38))
	draw_rect(Rect2(10, TAB_H + 36, body.x - 20, 1), Color(0, 0, 0, 0.5))


## What cooks, in place of the ingredients: its mark over a long bar.
func _draw_cooking() -> void:
	var y := TAB_H + _work_y()
	draw_texture(_marks[kind()], Vector2(12, y + 2))
	_bar(Rect2(Vector2(34, y + 11), Vector2(result_rect().position.x - 44, 4)), cooker.progress(kind()))
	if not cooker.fire.is_lit():
		draw_texture(_marks[&"fire"], Vector2(66, y + 1), Color(0.35, 0.35, 0.38))


func _bar(r: Rect2, share: float) -> void:
	draw_rect(r.grow(1), SHADOW)
	draw_rect(r, Color("3a2a1c"))
	draw_rect(Rect2(r.position, Vector2(roundf(r.size.x * share), r.size.y)), BONUS if share >= 1.0 else Color("e8792a"))


## The knife that chops while he works: its board fills from the left.
func _draw_knife(at: Vector2) -> void:
	var lift_ := absf(sin(progress * WORK * 14.0)) * 3.0 if progress >= 0.0 else 0.0
	var k := at - Vector2(0, roundf(lift_))
	draw_rect(Rect2(k + Vector2(4, 3), Vector2(11, 5)), SHADOW)
	draw_rect(Rect2(k + Vector2(5, 4), Vector2(9, 2)), Color("a9adab"))
	draw_rect(Rect2(k + Vector2(5, 6), Vector2(9, 1)), Color("dfe3de"))
	draw_rect(Rect2(k + Vector2(0, 3), Vector2(5, 3)), SHADOW)
	draw_rect(Rect2(k + Vector2(0, 4), Vector2(4, 1)), Color("7d5636"))
	var board := Rect2(at + Vector2(0, 11), Vector2(15, 4))
	draw_rect(board, SHADOW)
	draw_rect(board.grow(-1), Color("543621"))
	if progress >= 0.0:
		draw_rect(Rect2(board.position + Vector2(1, 1), Vector2(roundf(13.0 * progress), 2)), Color("e8b341"))


func _draw_name(item: ItemData) -> void:
	var text := item.display_name.to_upper()
	var gives: Array = []
	if item.eat_health > 0.0:
		gives.append([" +%d" % int(item.eat_health), HEALTH])
	if item.eat_stamina > 0.0:
		gives.append([" +%d" % int(item.eat_stamina), STAMINA])
	if not item.meal.is_empty():
		gives.append(["  " + item.meal_text(), BONUS])
	var w := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var full := w
	for g: Array in gives:
		full += FONT.get_string_size(g[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var at := Vector2(_mouse.x - full / 2.0, maxf(_mouse.y - 12.0, 12.0)).round() # may reach past the plate
	at.x = clampf(at.x + position.x, 6.0, maxf(get_viewport_rect().size.x - full - 6.0, 6.0)) - position.x
	draw_rect(Rect2(at + Vector2(-3, -8), Vector2(full + 6, 11)), SHADOW)
	draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, TITLE)
	at.x += w
	for g: Array in gives:
		draw_string(FONT, at, g[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, g[1])
		at.x += FONT.get_string_size(g[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
