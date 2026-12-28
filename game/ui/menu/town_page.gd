class_name TownPage
extends MenuPage
## The town at a glance (Settlement): everyone with his mood, his purse and which of his needs are met; the chosen
## one's day; and what lies in the granary and the stockpile.

const ROW_H := 15.0
const LIST_W := 268.0
const ROLES := {&"sleep": "ASLEEP", &"home": "AT HOME", &"work": "AT WORK", &"market": "AT THE MARKET", &"tavern": "AT THE TAVERN", &"social": "BY THE FIRE WITH THE OTHERS", &"shop": "AT THE MERCHANT'S", &"stroll": "OUT FOR A WALK", &"lend_hand": "HELPING ON THE FARM", &"crops": "CHECKING THE CROPS", &"meal": "AT HIS NOON MEAL", &"feast": "AT THE FEAST", &"watch": "ON THE LAST ROUND"}
const SHOWN := 10 ## how many of them fit; the list moves with the one chosen
## The town's year.
const YEAR := {&"spring": "Spring: seeds go into the ground and the stores fill again.", &"summer": "Summer: the fields and the lake give plenty.",
	&"autumn": "Autumn: the harvest. Fill the granary before the snow.", &"winter": "Winter: the fields sleep. The town lives on its stores.",
	&"long_dusk": "The Long Dusk: little grows and the wood is dangerous. Keep the fires fed."}

var selected: int = 0
var _top: int = 0
var _town: Settlement
var _marks: Dictionary = {}


func title() -> String:
	return "THE TOWN"


func icon() -> String:
	return "town"


func hint() -> String:
	if _town == null:
		return ""
	var r := Routine.of(_town.season())
	var today := int(get_node(^"/root/GameClock").get(&"day_in_season"))
	if r.has("feast") and int(r["feast"]["day"]) >= today:
		var left := int(r["feast"]["day"]) - today
		return "%s  %s %s." % [YEAR.get(_town.season(), ""), (r["feast"]["name"] as String).capitalize(), "is today" if left == 0 else ("is tomorrow" if left == 1 else "in %d days" % left)]
	return YEAR.get(_town.season(), "")


func keys() -> Array:
	return [["W", ""], ["S", "CHOOSE"]]


func opened() -> void:
	_town = get_tree().get_first_node_in_group(&"settlement") as Settlement
	if _marks.is_empty():
		for need in Settlement.NEEDS:
			_marks[need] = load(TownsmanPanel.UI + "need_%s.png" % need)
		for face: String in ["happy", "fair", "sad"]:
			_marks[face] = load(TownsmanPanel.UI + "face_%s.png" % face)
	if _town and not Coop.guest():
		_town.survey()


func act(what: StringName) -> bool:
	if _town == null or (what != &"up" and what != &"down"):
		return false
	selected = posmod(selected + (1 if what == &"down" else -1), _town.men().size())
	return true


func hover_row(row: int) -> void:
	selected = row + _top


func _draw() -> void:
	_rows.clear()
	if _town == null:
		text_mid("NO TOWN HERE", size / 2.0, DIM)
		return
	var x := 14.0
	heading("TOWNSFOLK", Vector2(x, 20), LIST_W)
	_top = clampi(_top, selected - SHOWN + 1, selected)
	var last := mini(_top + SHOWN, _town.men().size())
	more_marks(Vector2(x + LIST_W - 5, 20), _top > 0, last < _town.men().size())
	for i in range(_top, last):
		var m := _town.men()[i]
		var p := m.person
		var r := Rect2(x, 27 + (i - _top) * ROW_H, LIST_W, ROW_H - 1)
		add_row(r)
		if i == selected:
			lit_bar(r)
		else:
			dashes(Vector2(r.position.x, r.end.y), r.size.x)
		draw_texture(_marks["happy" if p.happy >= 65.0 else ("fair" if p.happy >= 40.0 else "sad")], r.position + Vector2(3, 1))
		text(m.data.display_name, r.position + Vector2(18, 10), LIT if i == selected else CREAM)
		text(m.data.trade.to_upper(), r.position + Vector2(66, 10), DIM if i != selected else GOLD)
		for k in Settlement.NEEDS.size():
			var need := Settlement.NEEDS[k]
			draw_texture(_marks[need], r.position + Vector2(140 + k * 13, 1), Color.WHITE if p.needs[need] else Color(0.32, 0.29, 0.27, 0.6))
		text_right(str(p.gold), r.position + Vector2(LIST_W - 3, 10), GOLD)
	_draw_one(_town.men()[selected], Vector2(x, 31 + SHOWN * ROW_H + 9))
	_draw_store(&"granary", "GRANARY", Vector2(x + LIST_W + 14, 20), 4)
	_draw_store(&"stockpile", "STOCKPILE", Vector2(x + LIST_W + 14, 140), 4)


func _draw_one(m: Townsman, at: Vector2) -> void:
	var p := m.person
	heading("%s, %s" % [m.data.display_name, _doing(m)], at, LIST_W)
	var wide := LIST_W
	if m.data.figure: # the man himself
		wide -= 48.0
		var picture := m.data.figure.get_frame_texture(&"idle_south", 0) as AtlasTexture
		var h := minf(size.y - at.y - 8.0, 68.0)
		draw_texture_rect_region(picture.atlas, Rect2(at.x + LIST_W - 46.0, at.y + 5.0, 48, h), Rect2(picture.region.position + Vector2(12, 5), Vector2(24, h / 2.0)))
	var trouble := _town.complaint(p)
	var y := paragraph("\"%s\"" % trouble if trouble != "" else m.data.say("He makes") + " %s." % ", ".join(_makes(m.data).slice(0, 6)) if not m.data.makes.is_empty() else ("He watches over the town, day and night." if m.data.id == &"garrick" else m.data.say("He buys what the others make, and sells it on.")), at + Vector2(0, 13), wide, RED if trouble != "" else CREAM)
	var missing: Array[String] = []
	for need in Settlement.NEEDS:
		if not p.needs[need]:
			missing.append(m.data.say(Settlement.NEED_NAMES[need]).to_lower())
	if not missing.is_empty() and y < size.y - 12:
		paragraph(m.data.say("He would like ") + ", ".join(missing.slice(0, 3)) + ".", Vector2(at.x, y), wide, DIM)


## What he is about: his job by its name, else the hour's.
func _doing(m: Townsman) -> String:
	var now := _town.role(m.person)
	if now in [&"work", &"together"]:
		return Routine.job(m.data, _town.season(), now == &"together")["label"] if m.role != now or m.job.is_empty() else m.job["label"]
	return ROLES.get(now, "")


func _makes(d: TownsmanData) -> PackedStringArray:
	var out := PackedStringArray()
	for line in d.makes:
		var called := Settlement.item(line["item"]).display_name.to_lower()
		if not called in out:
			out.append(called)
	return out


func _draw_store(use: StringName, called: String, at: Vector2, columns: int) -> void:
	var w := size.x - at.x - 12
	heading(called, at, w)
	var all := _town.contents(use)
	var ids := all.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return int(all[a]) > int(all[b]))
	if ids.is_empty():
		text("EMPTY", at + Vector2(0, 16), RED)
	for i in mini(ids.size(), columns * 4):
		var c := at + Vector2((i % columns) * (w / columns), 6 + (i / columns) * 24)
		var picture := Settlement.item(ids[i]).icon
		draw_texture(picture, c + Vector2(0, (18 - picture.get_height()) / 2.0).floor())
		var n := int(all[ids[i]])
		text(str(n) if n < 1000 else "%dK" % (n / 1000), c + Vector2(18, 14), LIT if n > 5 else RED)
