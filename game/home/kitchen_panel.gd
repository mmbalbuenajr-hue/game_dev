class_name KitchenPanel
extends StationPanel
## Preparing food at the kitchen counter (Home, Furnishing.use = &"prepare"): the dishes on top, lit when he
## carries what they take; below, what the chosen one takes, a knife that fills while he works, and the dish.
## A click chooses a dish, a click on the knife or the dish (or a second click) prepares one, holding the
## button keeps going. Recipes: data/recipes with station &"kitchen". Nothing is cooked here: that needs a fire.

const COLUMNS := 4
const WORK := 0.9 ## seconds a dish takes
const HEALTH := Color("d0544a")
const STAMINA := Color("7fb356")

var recipes: Array[Recipe] = []
var chosen: int = 0
var progress: float = -1.0 ## 0..1 while he works, -1 when not
var _knock: float = 0.0


func _ready() -> void:
	super()
	add_to_group(&"kitchen_panel")
	title = "KITCHEN"
	lift = 30.0
	leave_distance = 60.0
	for file in ResourceLoader.list_directory("res://data/recipes/"):
		if file.begins_with("food_"):
			var r := load("res://data/recipes/" + file) as Recipe
			if r and r.enabled and r.station == &"kitchen":
				recipes.append(r)
	recipes.sort_custom(func(a: Recipe, b: Recipe) -> bool: return a.category < b.category if a.category != b.category else a.id < b.id)
	body = Vector2(148, 20 + ceili(recipes.size() / float(COLUMNS)) * (SLOT + GAP) + 42)


func open_at(at: Node2D) -> void:
	progress = -1.0
	super(at)


func dish_rect(i: int) -> Rect2:
	return row_rect(i % COLUMNS, COLUMNS, 9.0 + (i / COLUMNS) * (SLOT + GAP))


func _work_y() -> float:
	return body.y - SLOT - 10.0


func need_rect(i: int) -> Rect2:
	return Rect2(Vector2(9.0 + i * (SLOT + GAP), TAB_H + _work_y()), Vector2(SLOT, SLOT))


func result_rect() -> Rect2:
	return Rect2(Vector2(body.x - SLOT - 9.0, TAB_H + _work_y()), Vector2(SLOT, SLOT))


## Starts on one of the chosen dish. False if he lacks something.
func prepare() -> bool:
	if progress >= 0.0 or recipes.is_empty() or not recipes[chosen].can_craft(_player.inventory):
		return false
	progress = 0.0
	_knock = 0.0
	return true


func _clicked(at: Vector2, right: bool) -> void:
	if right:
		return
	for i in recipes.size():
		if dish_rect(i).has_point(at):
			if i == chosen or progress >= 0.0:
				prepare()
			chosen = i if progress < 0.0 else chosen
			return
	if at.y > TAB_H + _work_y() and at.x > need_rect(3).position.x - 2.0:
		prepare()


func _process(delta: float) -> void:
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
	for i in recipes.size():
		var r := dish_rect(i)
		draw_slot(r, i == chosen)
		draw_item(r, recipes[i].result, recipes[i].result_count, not recipes[i].can_craft(_player.inventory))
		if r.has_point(_mouse):
			over = recipes[i].result
	var recipe := recipes[chosen]
	draw_rect(Rect2(10, TAB_H + _work_y() - 6.0, body.x - 20, 1), Color(0, 0, 0, 0.5))
	for i in recipe.ingredients.size():
		var r := need_rect(i)
		var have := Recipe.have(_player.inventory, recipe.ingredients[i])
		draw_slot(r)
		draw_item(r, recipe.ingredients[i], recipe.amount(i), have < recipe.amount(i))
		if r.has_point(_mouse):
			over = recipe.ingredients[i]
	var out := result_rect()
	draw_slot(out, recipe.can_craft(_player.inventory))
	draw_item(out, recipe.result, recipe.result_count, not recipe.can_craft(_player.inventory))
	if out.has_point(_mouse):
		over = recipe.result
	_draw_knife(Vector2(out.position.x - 19.0, out.position.y + 4.0))
	if over:
		_draw_name(over)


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
	var w := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var full := w
	for g: Array in gives:
		full += FONT.get_string_size(g[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var at := Vector2(clampf(_mouse.x - full / 2.0, 4, maxf(size.x - full - 6, 4)), maxf(_mouse.y - 12.0, 12.0)).round()
	draw_rect(Rect2(at + Vector2(-3, -8), Vector2(full + 6, 11)), SHADOW)
	draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, TITLE)
	at.x += w
	for g: Array in gives:
		draw_string(FONT, at, g[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, g[1])
		at.x += FONT.get_string_size(g[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
