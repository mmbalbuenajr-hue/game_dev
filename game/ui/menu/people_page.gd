class_name PeoplePage
extends MenuPage
## The people of the town and what lies between them and the player (Relations; docs/relationships.md): on the left everybody
## with his place on the scale, on the right the chosen one: his face, his nature, what he likes and can't abide, what
## happened lately and what he asks. What the player hasn't found out yet shows as a "?".

const HAND := preload("res://assets/fonts/grenze_gotisch.woff2")
const ROW_H := 19.0
const LIST_W := 138.0
const SCALE := {&"hostile": Color("9c2f2a"), &"disliked": Color("c0643f"), &"neutral": Color("9a917f"), &"acquaintance": Color("b7a765"),
	&"friendly": Color("8fae5c"), &"trusted": Color("5f9f86"), &"close": Color("d9b566")}
const TASTES := [["loved", "heart"], ["liked", "smile"], ["disliked", "frown"], ["hated", "cross"]]
## What happened -> its picture: an item's id, or a sign of SIGNS.
const SIGNS := {
	"mouth": ["CCCCCCCC", "CKKCKKCC", "CCCCCCCC", "CCCCCCCC", ".CC.....", ".C......"], "heart": [".RR.RR.", "RRRRRRR", "RRRRRRR", ".RRRRR.", "..RRR..", "...R..."],
	"smile": [".YYYYY.", "YYYYYYY", "YKYYYKY", "YYYYYYY", "YKYYYKY", "YYKKKYY", ".YYYYY."], "frown": [".OOOOO.", "OOOOOOO", "OKOOOKO", "OOOOOOO", "OOKKKOO", "OKOOOKO", ".OOOOO."],
	"cross": ["R.....R", "RR...RR", ".RRRRR.", "..RRR..", ".RRRRR.", "RR...RR", "R.....R"], "sword": ["......SS", ".....SSS", "....SSS.", "D..SSS..", ".DSSS...", "..DD....", ".B.D....", "B......."],
	"hand": ["..C.C.C.", "..C.C.C.", "C.CCCCC.", "CCCCCCC.", ".CCCCCC.", "..CCCC..", "..CCCC.."], "house": ["...C...", "..CCC..", ".CCCCC.", "CCCCCCC", ".CDDDC.", ".CDKDC.", ".CDKDC."],
	"star": ["...Y...", "...Y...", "YYYYYYY", ".YYYYY.", "..YYY..", ".YY.YY.", ".Y...Y."], "shield": ["BBBBBBB", "BWWBWWB", "BBBBBBB", "BWWBWWB", ".BWBWB.", "..BBB..", "...B..."],
	"gift": [".R...R.", "..R.R..", "YYYRYYY", "YYYRYYY", "RRRRRRR", "YYYRYYY", "YYYRYYY"], "book": ["BBBBBBB", "BWWBWWB", "BWWBWWB", "BWWBWWB", "BWWBWWB", "BBBBBBB", "...B..."],
	"wave": [".C.C.C.", ".C.C.C.", ".CCCCC.", "CCCCCC.", "CCCCCC.", ".CCCC..", "..CC..."],
	"crown": ["Y..Y..Y", "Y..Y..Y", "YY.Y.YY", "YYYYYYY", "YYRYRYY", "YYYYYYY"], "coin_stack": ["..DDD..", ".DOOOD.", "..DOD..", ".DOOOD.", ".DOOOD.", "DDDDDDD"],
	"note": ["..CCCC.", "..C..C.", "..C..C.", ".CC.CC.", "CCC.CCC", ".C...C."]}
const TINT := {"C": Color("e4cfa4"), "K": Color("1c1410"), "R": Color("c8483a"), "Y": Color("e8b341"), "O": Color("b5764a"), "S": Color("cfd4d6"), "D": Color("8a6a44"), "B": Color("5a86a8"), "W": Color("e8efef")}
const EVENTS := {&"talk": ["mouth", "TALKED"], &"trade": ["coin", "TRADED"], &"drink": ["ale", "A DRINK TOGETHER"], &"company": ["note", "KEPT COMPANY"], &"feast": ["star", "FEASTED TOGETHER"],
	&"gift_loved": ["", "A GIFT, MUCH LOVED"], &"gift_liked": ["", "A GIFT, WELL LIKED"], &"gift_neutral": ["", "A GIFT"], &"gift_disliked": ["", "A GIFT, NOT LIKED"], &"gift_hated": ["", "A GIFT, HATED"],
	&"relief": ["", "HELP IN NEED"], &"request": ["", "BROUGHT WHAT WAS ASKED"], &"quest": ["", "DID A FAVOUR"], &"housing": ["house", "PUT THE HOUSE RIGHT"], &"protect": ["shield", "KEPT SAFE FROM BEASTS"],
	&"supply": ["barley", "FILLED THE STORES"], &"hunt": ["sword", "HUNTED THE BEASTS"], &"great_hunt": ["sword", "FELLED A GREAT BEAST"], &"struck": ["cross", "A BLOW"], &"theft": ["cross", "A THEFT"], &"crop_theft": ["cross", "STOLE FROM THE FIELD"], &"saw_theft": ["cross", "SEEN STEALING"],
	&"broken_promise": ["hand", "BROKE A PROMISE"], &"neglect": ["cross", "LEFT IN NEED"], &"level": ["star", ""], &"match": ["crown", "PLAYED CROWN & CONQUEST"], &"match_won": ["crown", "A GOOD MATCH"], &"match_first": ["crown", "THE FIRST VICTORY"], &"match_first_master": ["crown", "BEAT A MASTER"],
	&"swap": ["coin", "TRADED FIGURINES"]}

const LINE_H := 11
const SHOWN := 12 ## how many of them fit; the list moves with the one chosen

static var selected: int = 0
var _top: int = 0
var _town: Settlement
var _rel: Relations
var _mouse := Vector2(-1, -1)
var _over: String = ""


func title() -> String:
	return "FOLK"


func icon() -> String:
	return "folk"


func hint() -> String:
	return "Talk, help and small gifts make friends. Ask, listen, and they will tell you what they like."


func keys() -> Array:
	return [["W", ""], ["S", "CHOOSE"]]


func opened() -> void:
	_town = get_tree().get_first_node_in_group(&"settlement") as Settlement
	_rel = Relations.of(get_tree())


func act(what: StringName) -> bool:
	if _town == null or (what != &"up" and what != &"down"):
		return false
	selected = posmod(selected + (1 if what == &"down" else -1), _town.men().size())
	return true


func click_row(row: int, _at: Vector2) -> void:
	selected = row + _top


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse = (event as InputEventMouseMotion).position
		queue_redraw()
	super(event)


func _draw() -> void:
	_rows.clear()
	_over = ""
	if _town == null or _rel == null:
		text_mid("NO TOWN HERE", size / 2.0, DIM)
		return
	_top = clampi(_top, selected - SHOWN + 1, selected)
	var last := mini(_top + SHOWN, _town.men().size())
	for i in range(_top, last):
		_draw_row(_town.men()[i], i, Rect2(10, 10 + (i - _top) * (ROW_H + 1), LIST_W, ROW_H))
	more_marks(Vector2(10 + LIST_W / 2.0, 6), _top > 0, last < _town.men().size(), 10 + SHOWN * (ROW_H + 1) + 3)
	_draw_one(_town.men()[selected], Rect2(LIST_W + 20, 10, size.x - LIST_W - 32, size.y - 18))
	if _over != "":
		var w := UiFrame.width(_over)
		var at := Vector2(clampf(_mouse.x - w / 2.0, 4, size.x - w - 6), maxf(_mouse.y - 9.0, 12.0)).floor()
		draw_rect(Rect2(at + Vector2(-3, -8), Vector2(w + 6, 11)), Color("0a0908"))
		text(_over, at, LIT)


func _draw_row(m: Townsman, i: int, r: Rect2) -> void:
	add_row(r)
	if i == selected:
		lit_bar(r)
	else:
		dashes(Vector2(r.position.x, r.end.y), r.size.x)
	_face(m, Rect2(r.position + Vector2(2, 0.5), Vector2(18, 18)))
	draw_string(HAND, r.position + Vector2(25, 11), m.data.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, LIT if i == selected else CREAM)
	_bar(Rect2(r.position + Vector2(25, 14), Vector2(LIST_W - 36, 3)), m.data.id)
	if not _rel.quest(m.data.id).is_empty() or not m.person.wish.is_empty():
		sign_at("star", r.position + Vector2(LIST_W - 11, 3), 1.0 if _rel.card(m.data.id)["on_quest"] or _rel.has_promised(m.data.id) else 0.55)


## His head and shoulders out of his figure.
func _face(m: Townsman, r: Rect2) -> void:
	draw_rect(r, Color("0e0c0b"))
	if m.data.portrait and r.size.x > 40.0:
		draw_rect(r.grow(-1), Color("4a4a38"))
		draw_texture_rect(m.data.portrait, r.grow(-1), false)
	elif m.data.figure:
		var picture := m.data.figure.get_frame_texture(&"idle_south", 0) as AtlasTexture
		var side := 18.0
		draw_texture_rect_region(picture.atlas, r.grow(-1), Rect2(picture.region.position + Vector2(15, 8), Vector2(side, side)))
	draw_rect(r, LINE, false, 1.0)


## The scale from -100 to 100, filled from the middle, a tick at each level.
func _bar(r: Rect2, npc: StringName) -> void:
	var at := _rel.score(npc)
	draw_rect(r, Color("0a0908"))
	var mid := r.position.x + r.size.x / 2.0
	var x := roundf(r.size.x / 2.0 * at / 100.0)
	draw_rect(Rect2(mid, r.position.y, x, r.size.y).abs(), SCALE[_rel.level_id(npc)])
	for l: Array in _rel.rules.levels.slice(1):
		draw_rect(Rect2(floorf(mid + r.size.x / 2.0 * int(l[0]) / 100.0), r.position.y, 1, r.size.y), Color(0, 0, 0, 0.7))
	draw_rect(Rect2(floorf(mid), r.position.y - 1, 1, r.size.y + 2), CREAM)


func _draw_one(m: Townsman, page: Rect2) -> void:
	plate(page)
	var npc := m.data.id
	var p := m.person
	var card := _rel.card(npc)
	var who := _rel.profile(npc)
	var x := page.position.x + 8
	var w := page.size.x - 16
	var y := page.position.y + 8
	_face(m, Rect2(x, y, 46, 46))
	draw_string(HAND, Vector2(x + 54, y + 13), m.data.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, LIT)
	var after := x + 54 + HAND.get_string_size(m.data.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 8
	var line := m.data.trade.to_upper() + (", %d" % m.data.age if m.data.age > 0 else "") + (" - %s" % m.data.epithet.to_upper() if m.data.epithet != "" else "")
	text(line if after + UiFrame.width(line) < page.end.x - 4 else line.replace("- THE ", "- "), Vector2(after, y + 12), DIM)
	draw_string(HAND, Vector2(x + 54, y + 28), _rel.level_name(npc), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, SCALE[_rel.level_id(npc)])
	var bar := Rect2(x + 54, y + 34, w - 56, 6)
	_bar(bar, npc)
	if bar.grow(3).has_point(_mouse):
		_over = "%d" % roundi(_rel.score(npc))
	# how he is, his heart for the work, and what the town thinks of the hunter: three things apart
	for k in 3:
		var share: float = [p.happy / 100.0, p.morale / 100.0, _rel.repute() / 200.0 + 0.5][k]
		var r := Rect2(x + w - 116 + k * 40, y + 19, 34, 11)
		sign_at(["smile", "hand", "house"][k], r.position + Vector2(0, 1))
		draw_rect(Rect2(r.position + Vector2(10, 4), Vector2(24, 3)), Color("0a0908"))
		draw_rect(Rect2(r.position + Vector2(10, 4), Vector2(roundf(24 * share), 3)), [Color("8fbf6a"), Color("d6b14a"), Color("7fb0c8")][k])
		if r.grow(2).has_point(_mouse):
			_over = ["HAPPINESS", "MORALE", "YOUR NAME IN THE TOWN"][k]
	y += 52
	var friend := _rel.level(npc) >= 3
	var knows: Array = card["knows"]
	var tells: Array = [] # hints at gifts, till he has found them all out
	for row: Array in [["gift", who.wants, who.loved, CREAM], ["cross", who.avoids, who.hated, DIM]]:
		if row[1] != "" and not (row[2] as Array).all(func(id: StringName) -> bool: return id in card["tastes"]):
			tells.append([row[0], fold(row[1], w - 13), row[3]])
	var asks := asked(_town, _rel, npc)
	# who he is, when what he asks for leaves room for it
	var about := fold(who.about, w)
	var rest := 18 + (21 if friend else 0) + (24 if &"hobby" in knows or &"fear" in knows else 0) + 38
	for t: Array in tells:
		rest += (t[1] as PackedStringArray).size() * LINE_H + 2
	if not asks.is_empty():
		rest += 11 + asks.size() * 21
	while not tells.is_empty() and y + rest > page.end.y + 3: # (much is known of him already, and he asks for much)
		rest -= ((tells.pop_back() as Array)[1] as PackedStringArray).size() * LINE_H + 2
	if y + about.size() * LINE_H + 3 + rest <= page.end.y + 3:
		y = _lines(about, Vector2(x, y), CREAM) + 3
	# his nature
	var nature_y := y
	var cx := x
	for t in who.traits:
		var known: bool = t in card["traits"]
		var called: String = _rel.rules.traits[t]["name"] if known else "?"
		var wide := HAND.get_string_size(called, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 12.0
		draw_rect(Rect2(cx, y, wide, 14), Color("2c241c") if known else Color("171412"))
		draw_rect(Rect2(cx, y, wide, 14), LINE, false, 1.0)
		draw_string(HAND, Vector2(cx + 6, y + 10), called, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, CREAM if known else FAINT)
		cx += wide + 4
	y += 18
	# whom he has most to do with (known once they are no strangers): their faces, and what they are to him
	cx = x
	var ties := _town.minds.ties(npc)
	for tie: Array in ties if friend else []:
		var other := _town.man(tie[0])
		if other == null:
			continue
		var r := Rect2(cx, y - 2, 20, 20)
		_face(other, r)
		var called := other.data.display_name
		var wide := 20.0
		if ties.size() <= 3: # (more, and their faces must do: point at one)
			draw_string(HAND, Vector2(cx + 24, y + 11), called, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, CREAM)
			wide = 30.0 + HAND.get_string_size(called, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		if Rect2(cx, y - 2, wide, 20).has_point(_mouse):
			_over = "%s: %s" % [called.to_upper(), String(tie[1]).to_upper()]
		cx += wide + 4
	if cx > x:
		y += 21
	var both := &"hobby" in knows or &"fear" in knows
	var ay := y if both else nature_y + 3.0 # (nothing known yet: small, at the end of his nature's row)
	cx = x if both else x + w - 50.0
	for row: Array in [["hobby", "note", who.hobby], ["fear", "frown", who.fear]]:
		sign_at(row[1], Vector2(cx, ay))
		var known: bool = StringName(row[0]) in knows
		draw_string(HAND, Vector2(cx + 12, ay + 8), _capital(row[2]) if known else "?", HORIZONTAL_ALIGNMENT_LEFT, w - 14, 12, CREAM if known else FAINT)
		if Rect2(cx, ay, w if both else 24.0, 10).has_point(_mouse):
			_over = String(row[0]).to_upper()
		if both:
			y += 12
			ay = y
		else:
			cx += 28
	# hints at what he would like to be given
	for t: Array in tells:
		sign_at(t[0], Vector2(x, y + 1))
		y = _lines(t[1], Vector2(x + 13, y), t[2]) + 2
	# what he likes, and what he doesn't
	for i in TASTES.size():
		var at := Vector2(x + (i % 2) * (w / 2.0), y + (i / 2) * 19)
		sign_at(TASTES[i][1], at + Vector2(0, 6))
		var ids: Array = (who.get(TASTES[i][0]) as Array).duplicate()
		if i == 0 and who.food != &"" and not who.food in ids:
			ids.push_front(who.food)
		for k in ids.size():
			_thing(ids[k], Rect2(at + Vector2(11 + k * 20, 0), Vector2(18, 18)), ids[k] in card["tastes"] or (ids[k] == who.food and &"food" in card["knows"]))
	y += 38
	# what he asks
	if not asks.is_empty():
		heading("ASKS", Vector2(x, y + 6), w)
		y += 11
		for ask: Dictionary in asks:
			_thing(ask["item"], Rect2(x, y, 18, 18), true, int(ask["n"]))
			draw_string(HAND, Vector2(x + 24, y + 12), ask["short"], HORIZONTAL_ALIGNMENT_LEFT, w - 90, 12, CREAM)
			text_right(ask["state"], Vector2(x + w, y + 11), GOLD if ask["given"] else DIM)
			y += 21
	# what happened lately
	if y + 30.0 > page.end.y:
		return
	heading("LATELY", Vector2(x, y + 6), w)
	y += 11
	cx = x
	for n: Dictionary in card["log"]:
		if cx > x + w - 20:
			break
		var points := float(n["points"])
		var r := Rect2(cx, y, 20, 18)
		var e: Array = EVENTS.get(n["what"], ["note", ""])
		draw_rect(r, Color("14110f"))
		draw_rect(r, Color("8fae5c") if points > 0.0 else (Color("b0503c") if points < 0.0 else GOLD), false, 1.0)
		var it := Settlement.item(n["item"]) if StringName(n["item"]) != &"" else (Settlement.item(StringName(e[0])) if not SIGNS.has(e[0]) and e[0] != "" else null)
		if it:
			draw_texture_rect(it.icon, Rect2(r.get_center() - Vector2(7, 7), Vector2(14, 14)), false)
		else:
			sign_at(e[0] if SIGNS.has(e[0]) else "note", r.get_center() - Vector2(4, 4))
		if r.has_point(_mouse):
			_over = "%s   DAY %d%s" % [e[1] if e[1] != "" else (_rel.rules.levels[int(n["level"])][2] as String).to_upper(), int(n["day"]), "   %+.0f" % points if absf(points) >= 0.5 else ""]
		cx += 23


## What he asks of the player: his wish of the town's hunters, and his favour for a friend.
static func asked(town: Settlement, rel: Relations, npc: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var p: Settlement.Person = town.folk[npc]
	var bag := (town.get_tree().get_first_node_in_group(&"player") as Player).inventory
	if not p.wish.is_empty():
		var word: Dictionary = rel.card(npc)["promise"]
		out.append({"item": p.wish["item"], "n": p.wish["n"], "short": town.minds.fill("{Goods}", p.wish), "given": not word.is_empty(),
			"state": "%s%s" % [_count(bag, p.wish), "   %d DAYS LEFT" % maxi(int(word["until"]) - rel.day(), 0) if not word.is_empty() else ""]})
	var q := rel.quest(npc)
	if not q.is_empty():
		out.append({"item": q["item"], "n": q["n"], "short": town.minds.fill("{Goods}", q) if rel.card(npc)["on_quest"] else town.folk[npc].data.say("Talk to him. He needs help."), "given": rel.card(npc)["on_quest"],
			"state": _count(bag, q) if rel.card(npc)["on_quest"] else "NOT YET ACCEPTED"})
	return out


static func _count(bag: Inventory, ask: Dictionary) -> String:
	return "%d OF %d" % [mini(bag.count_of(Settlement.item(ask["item"])), int(ask["n"])), int(ask["n"])]


## Words of the medieval hand broken into lines.
static func fold(words: String, wide: float) -> PackedStringArray:
	var out := PackedStringArray()
	var line := ""
	for word in words.split(" ", false):
		var longer := word if line == "" else line + " " + word
		if line != "" and HAND.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x > wide:
			out.append(line)
			line = word
		else:
			line = longer
	if line != "":
		out.append(line)
	return out


## Draws them from the top left `at`; returns where they end.
func _lines(rows: PackedStringArray, at: Vector2, c: Color) -> float:
	for i in rows.size():
		draw_string(HAND, at + Vector2(0, 9 + i * LINE_H), rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, c)
	return at.y + rows.size() * LINE_H


func _capital(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)


func _thing(id: StringName, r: Rect2, known: bool, n: int = 1) -> void:
	draw_rect(r, Color("1a1613"))
	draw_rect(r, LINE, false, 1.0)
	if not known:
		text_mid("?", r.get_center() + Vector2(0, 3), FAINT)
		if r.has_point(_mouse):
			_over = "GIVE ONE, OR KEEP TALKING, TO FIND OUT"
		return
	var it := Settlement.item(id)
	draw_texture_rect(it.icon, Rect2(r.get_center() - Vector2(8, 8), Vector2(16, 16)), false)
	if n > 1:
		text_right(str(n), r.end - Vector2(0, 1), LIT)
	if r.has_point(_mouse):
		_over = it.display_name.to_upper()


func sign_at(which: String, at: Vector2, a: float = 1.0) -> void:
	draw_sign(self, which, at, a)


static func draw_sign(ci: CanvasItem, which: String, at: Vector2, a: float = 1.0) -> void:
	var rows: Array = SIGNS[which]
	for y in rows.size():
		for x in String(rows[y]).length():
			var c: String = rows[y][x]
			if TINT.has(c):
				ci.draw_rect(Rect2(at.floor() + Vector2(x, y), Vector2.ONE), Color(TINT[c], a))
