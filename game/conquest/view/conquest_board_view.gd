class_name ConquestBoardView
extends Control
## The board and what stands on it (docs/conquest.md): a field of hexagons; carved figurines while the armies are set up, living miniatures in the fight.
## Knows nothing of the rules: it shows the armies it is given and acts out what ConquestFight.step says has happened. The one
## who looks always sits at the bottom (`mine`).

const ART := "res://assets/art/conquest/"
const HEX := Vector2(30, 32) ## a tile; odd rows stand half a tile to the right, a row is ROW lower than the last
const ROW := 24.0
const RIM := 12.0
const FRAME := Vector2(60, 40)
const STAND := Vector2(27, 35) ## a figurine's middle and feet in its picture
const CLIPS := {&"idle": [0, 2, 2.2], &"walk": [2, 4, 9.0], &"strike": [6, 4, 14.0], &"work": [10, 2, 5.0], &"hurt": [12, 1, 6.0], &"fall": [13, 3, 9.0]} ## first, count, pictures a second
const FLIES := {&"frost": 2, &"fire": 3, &"dark": 4, &"holy": 5, &"shock": 9} ## what a blow of a kind looks like in the air (fx.png)
const SHOTS := {&"bone_archer": 1, &"goblin_archer": 1, &"slinger": 6, &"siege_brute": 6, &"goblin_trickster": 10, &"trapper": 11, &"giant_spider": 11, &"rootling": 8}
const SIGNS: Array[StringName] = [&"stun", &"freeze", &"root", &"taunt", &"slow", &"poison", &"bleed", &"burn", &"haste", &"might", &"guard", &"broken", &"thirst"] ## states.png
const MINE := Color("7fb0dc")
const THEIRS := Color("d4604a")
const TRAILS: Array[Color] = [Color("f0e0b0"), Color("9fd860"), Color("c8ecf8"), Color("f8a040"), Color("8ce070"), Color("fff0b0"), Color("a8a49c"), Color("9be07a"), Color("8cb060"), Color("fff4a0"), Color("9fd860"), Color("e0d8c0")]
const FONT := preload("res://assets/fonts/silkscreen.woff2")

var rules: ConquestRules
var mine: int = 0 ## which side sits at the bottom
var cover: float = 1.0 ## the cloth over the other side: 1 lies there, 0 is gone
var awake: float = 0.0 ## 0 carved wood .. 1 alive
var over: Vector2i = Vector2i(-1, -1) ## the tile under the mouse
var pointed: int = -1 ## the figurine there in the fight
var hint_cells: Array[Vector2i] = [] ## tiles to light up (a formation, a ring of reach)
var tags: Array = [] ## coats of arms over figurines that belong with the one he looks at: [tile, [FigurineSynergy, ...]]
var gold: Array[Vector2i] = [] ## of `fits`: where standing there gives a bonus
var actors: Dictionary = {} # id -> Actor

var fits: Array[Vector2i] = [] ## tiles where what he has in his hand may stand
var _tiles: Texture2D
var _signs: Texture2D
var _rim := StyleBoxTexture.new()
var _cloth: Texture2D
var _fx: Texture2D
var _art: Dictionary = {}
var _shots: Array[Dictionary] = []
var _marks: Array[Dictionary] = [] # rings, crosses, falling arrows: {"kind", "at", "t", "for", "size", "color"}
var _words: Array[Dictionary] = [] # numbers and names that rise: {"text", "at", "t", "color", "for"}
var _last_sound: Dictionary = {}
var _shake: float = 0.0
var _nudge := Vector2.ZERO # the tiles shake, the frame does not
var _t: float = 0.0


class Actor:
	var id: int
	var data: FigurineData
	var side: int
	var at := Vector2.ZERO ## his feet, px on the board
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var way: float = 1.0 # 0..1 of the step he is on
	var takes: float = 0.3
	var left := false ## looks left
	var clip: StringName = &"idle"
	var clip_t: float = 0.0
	var share: float = 1.0
	var shown: float = 1.0
	var shield: float = 0.0
	var energy: float = -1.0 ## of what his ability needs; -1: it needs none
	var flash: float = 0.0
	var fallen: float = -1.0 ## s since he fell
	var states: Dictionary = {} ## name -> s left
	var charging := false
	var leap: float = 0.0
	var born: float = 1.0
	var rising: float = 0.0 ## 1 .. 0 while he gets up again


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if rules == null:
		rules = ConquestBook.rules()
	_tiles = load(ART + "tiles.png")
	_signs = load(ART + "states.png")
	_cloth = load(ART + "cloth.png")
	_fx = load(ART + "fx.png")
	_rim.texture = load(ART + "rim.png")
	_rim.set_texture_margin_all(12.0)
	clip_contents = true # (nothing flies out over the frame)
	size = board_size() + Vector2(RIM, RIM) * 2.0


func board_size() -> Vector2:
	return Vector2((rules.board.x + 0.5) * HEX.x, (rules.board.y - 1) * ROW + HEX.y)


func picture(id: StringName, carved: bool = false) -> Texture2D:
	var file := String(id) + ("_carved" if carved else "")
	if not _art.has(file):
		_art[file] = load(ART + file + ".png")
	return _art[file]


## The tile of the board that is seen at that place, and the other way round.
func turn(c: Vector2i) -> Vector2i:
	return c if mine == 0 else ConquestHex.opposite(c, rules.board)


## Where a tile's box begins, px in this control.
func corner(c: Vector2i) -> Vector2:
	var t := turn(c)
	return Vector2(RIM + (t.x + 0.5 * (t.y & 1)) * HEX.x, RIM + t.y * ROW)


## Where feet stand on it.
func foot(c: Vector2i) -> Vector2:
	return corner(c) + Vector2(HEX.x / 2.0, 21.0)


func square_at(at: Vector2) -> Vector2i:
	var best := Vector2i(-1, -1)
	var least := 17.5
	for y in rules.board.y:
		for x in rules.board.x:
			var d := at - corner(Vector2i(x, y)) - HEX / 2.0
			var far := Vector2(d.x, d.y * 1.0825).length() # (as if the hexagons weren't pressed flat)
			if far < least:
				least = far
				best = Vector2i(x, y)
	return best


func who_at(at: Vector2) -> int:
	var best := -1
	var least := 15.0
	for id: int in actors:
		var a: Actor = actors[id]
		if a.fallen < 0.0 and (a.at + Vector2(0, -9)).distance_to(at) < least:
			least = (a.at + Vector2(0, -9)).distance_to(at)
			best = id
	return best


# ---------------------------------------------------------------- what stands there

func clear() -> void:
	actors.clear()
	_shots.clear()
	_marks.clear()
	_words.clear()
	awake = 0.0
	cover = 1.0
	hint_cells = []
	tags = []
	gold = []


## An army as it is set up; ids count from `first`.
func show_army(army: ConquestArmy, side: int, first: int = 0) -> void:
	for id: int in actors.keys():
		if (actors[id] as Actor).side == side:
			actors.erase(id)
	for i in army.units.size():
		var a := _stand(first + i, ConquestBook.unit(army.units[i]["id"]), side, ConquestDeployment.on_board(army.units[i]["cell"], side, rules))
		a.born = 1.0


func _stand(id: int, d: FigurineData, side: int, cell: Vector2i) -> Actor:
	var a := Actor.new()
	a.id = id
	a.data = d
	a.side = side
	a.at = foot(cell)
	a.from = a.at
	a.to = a.at
	a.left = side != mine
	a.clip_t = randf()
	actors[id] = a
	return a


## The fight's own figures: same ids as ConquestFight.units.
func take(fight: ConquestFight) -> void:
	actors.clear()
	for u in fight.units:
		var a := _stand(u.id, u.data, u.side, u.cell)
		a.shield = float(u.shield) / u.most
		_feel(a, u)
		a.share = maxf(float(u.health) / u.most, 0.0)
		a.shown = a.share
		if not u.alive: # (somebody comes to look on in the middle of it)
			a.fallen = 2.0
			a.clip = &"fall"
			a.clip_t = 9.0
		for state: StringName in u.states:
			a.states[state] = float(u.states[state][0]) / fight.rules.ticks_per_second


func _feel(a: Actor, u: ConquestUnit) -> void:
	a.energy = float(u.energy) / u.energy_max if u.energy_max > 0 else -1.0


# ---------------------------------------------------------------- acting out the fight

func play(fight: ConquestFight, what: Array[Array], pace: float) -> void:
	var tick := 1.0 / fight.rules.ticks_per_second / pace
	for id: int in actors:
		_feel(actors[id], fight.units[id])
	for e in what:
		var a: Actor = actors.get(e[1]) if e.size() > 1 and String(e[0]) != "end" else null
		match String(e[0]):
			"move":
				a.from = a.at
				a.to = foot(e[3])
				a.way = 0.0
				a.takes = maxf(int(e[4]) * tick, 0.05)
				_look(a, a.to)
				_act(a, &"walk")
			"strike":
				var t: Actor = actors[e[2]]
				_look(a, t.at)
				_act(a, &"strike", 0.0)
				if not a.data.shoots():
					_sound(&"skill_slash" if a.data.damage_kind == &"slash" else &"dash_whoosh", -22.0)
			"shot":
				var to: Vector2 = foot(e[3])
				_shots.append({"from": a, "to": actors[e[2]] if int(e[2]) >= 0 else null, "at": to, "t": -int(e[4]) * tick, "for": maxf(int(e[5]) * tick, 0.06), "kind": SHOTS.get(a.data.id, FLIES.get(a.data.damage_kind, 0)), "big": e[6], "round": a.data.ability.radius if int(e[2]) < 0 else 0})
				_sound(&"dash_whoosh", -20.0)
			"hurt":
				var by: Actor = actors.get(e[4])
				a.share = maxf(float(fight.units[a.id].health) / fight.units[a.id].most, 0.0)
				a.shield = float(fight.units[a.id].shield) / fight.units[a.id].most
				var wound := String(e[5]) in ["poison", "bleed"]
				a.flash = 0.0 if wound else 0.16
				if wound:
					_word(str(maxi(int(e[2]) / 100, 1)), a, Color("9fd860") if e[5] == "poison" else Color("e0503c"), 0.5)
					continue
				_word(str(maxi(int(e[2]) / 100, 1)) + ("!" if e[3] else ""), a, Color("ffd873") if e[3] else (Color("f3dfc0") if a.side != mine else Color("f0a090")), 0.75 if e[3] else 0.55)
				_marks.append({"kind": "spark", "at": a.at + Vector2(randf_range(-3, 3), -10), "t": 0.0, "for": 0.2, "size": 5.0 if e[3] else 3.0, "color": Color("fff0c8")})
				if by and a.clip != &"strike" and a.way >= 1.0:
					_act(a, &"hurt")
				_sound(&"axe_chop" if e[3] else &"tool_clink", -20.0)
			"heal":
				a.share = float(fight.units[a.id].health) / fight.units[a.id].most
				_word("+%d" % (int(e[2]) / 100), a, Color("a6dc84"), 0.8)
				_marks.append({"kind": "cross", "at": a.at + Vector2(0, -22), "t": 0.0, "for": 0.7, "size": 0.0, "color": Color.WHITE})
			"shield":
				a.shield = float(e[2]) / fight.units[a.id].most
				_marks.append({"kind": "ring", "at": a.at, "t": 0.0, "for": 0.4, "size": 16.0, "color": Color("cfe4f4")})
			"state":
				a.states[StringName(e[2])] = int(e[3]) * tick
				if e[2] == "freeze":
					_sound(&"tool_clink", -10.0)
			"spark":
				var b: Actor = actors[e[2]]
				_marks.append({"kind": "bolt", "at": a.at + Vector2(0, -10), "to": b.at + Vector2(0, -10), "t": 0.0, "for": 0.3, "size": 0.0, "color": Color("fff4b0")})
			"free":
				a.states.erase(StringName(e[2]))
				if e[2] == "freeze":
					_marks.append({"kind": "burst", "at": a.at + Vector2(0, -8), "t": 0.0, "for": 0.4, "size": 14.0, "color": Color("d8f4fc")})
			"rise":
				a.share = float(fight.units[a.id].health) / fight.units[a.id].most
				a.states.clear()
				a.rising = 1.0
				_word("UP AGAIN!", a, Color("d8f0b0"), 1.0)
				_marks.append({"kind": "puff", "at": a.at, "t": 0.0, "for": 0.6, "size": 9.0, "color": Color("7a8a58")})
				_sound(&"wood_break", -16.0)
			"use":
				_use(a, StringName(e[2]), e[3], tick)
			"leap":
				_marks.append({"kind": "puff", "at": a.at, "t": 0.0, "for": 0.4, "size": 9.0, "color": Color("2a2a34")})
				a.from = a.at
				a.to = foot(e[3])
				a.way = 0.0
				a.takes = 0.22 / pace
				a.leap = 1.0
				_look(a, a.to)
			"turned":
				_word("STOPPED!", a, Color("ffd873"), 1.0)
				a.charging = false
			"called":
				var u := fight.units[e[1]]
				var n := _stand(u.id, u.data, u.side, u.cell)
				n.born = 0.0
				_marks.append({"kind": "puff", "at": n.at, "t": 0.0, "for": 0.5, "size": 8.0, "color": Color("6e7a4a")})
			"fall":
				a.fallen = 0.0
				a.share = 0.0
				_act(a, &"fall", 0.0)
				_sound(&"trunk_knock", -14.0)


func _use(a: Actor, id: StringName, square: Vector2i, tick: float) -> void:
	_word(a.data.ability.display_name.to_upper(), a, MINE.lightened(0.45) if a.side == mine else THEIRS.lightened(0.45), 1.1)
	if square != Vector2i(-1, -1):
		_look(a, foot(square))
	_act(a, &"work", 0.0)
	var gold := Color("ecd08f")
	var ability := a.data.ability
	var wide := (ability.radius + 0.5) * HEX.x
	match ability.aim:
		FigurineAbility.Aim.AROUND:
			var dares := ability.effects.any(func(x: FigurineEffect) -> bool: return x.status == &"taunt")
			_marks.append({"kind": "ring", "at": a.at, "t": -5.0 * tick, "for": 0.45, "size": wide, "color": gold if dares else Color("e8e4d8")})
			if a.data.role == FigurineData.Role.MONSTER:
				_marks.append({"kind": "crack", "at": a.at, "t": -5.0 * tick, "for": 0.9, "size": wide, "color": Color("1c1210")})
				_shake = 0.25
				_sound(&"shield_slam", -12.0)
			else:
				_sound(&"shield_block" if dares else &"skill_slash", -12.0)
			if not dares:
				_act(a, &"strike", 0.0)
		FigurineAbility.Aim.CHAIN:
			_marks.append({"kind": "bolt", "at": a.at + Vector2(0, -14), "to": foot(square) + Vector2(0, -10), "t": -5.0 * tick, "for": 0.35, "size": 0.0, "color": Color("fff4b0")})
			_sound(&"rock_break", -12.0)
		FigurineAbility.Aim.ON_DEATH:
			_marks.append({"kind": "puff", "at": a.at, "t": 0.0, "for": 0.8, "size": 24.0, "color": Color("7aa040")})
		FigurineAbility.Aim.FRIENDS:
			_marks.append({"kind": "ring", "at": a.at, "t": 0.0, "for": 0.7, "size": wide, "color": gold})
			_marks.append({"kind": "ring", "at": a.at, "t": -0.15, "for": 0.7, "size": wide, "color": gold})
			_sound(&"shield_ready", -14.0)
		FigurineAbility.Aim.CHARGE:
			a.charging = true
			_sound(&"hoof_step", -8.0)
		FigurineAbility.Aim.CALL:
			_marks.append({"kind": "ring", "at": a.at, "t": 0.0, "for": 0.8, "size": wide, "color": Color("9060b0")})
			_sound(&"wings_flap", -10.0)
		FigurineAbility.Aim.FRIEND:
			_sound(&"potion_drink", -16.0)


## Nothing flies or rises any more.
func settle() -> void:
	_words.clear()
	_marks.clear()
	_shots.clear()
	for id: int in actors:
		var a: Actor = actors[id]
		a.at = a.to
		a.way = 1.0
		a.shown = a.share
		if a.fallen >= 0.0:
			a.fallen = 2.0


func _look(a: Actor, at: Vector2) -> void:
	if absf(at.x - a.at.x) > 2.0:
		a.left = at.x < a.at.x


func _act(a: Actor, clip: StringName, from: float = -1.0) -> void:
	if a.fallen > 0.0 or (a.clip == clip and from < 0.0):
		return
	a.clip = clip
	a.clip_t = maxf(from, 0.0)


func _word(text: String, a: Actor, c: Color, lasts: float) -> void:
	if _words.size() > 40:
		_words.pop_front()
	var half := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x / 2.0 + 4.0
	var at := (a.at + Vector2(randf_range(-5, 5), -27)).clamp(Vector2(half, 28), Vector2(size.x - half, size.y))
	_words.append({"text": text, "at": at, "t": 0.0, "color": c, "for": lasts})


func _sound(id: StringName, db: float) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_last_sound.get(id, -1000)) < 90:
		return
	_last_sound[id] = now
	var path := "res://assets/audio/sfx/%s.tres" % id
	if not ResourceLoader.exists(path):
		return
	var p := AudioStreamPlayer.new()
	p.stream = load(path)
	p.bus = &"SFX"
	p.volume_db = db
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	_shake = maxf(_shake - delta, 0.0)
	for id: int in actors:
		var a: Actor = actors[id]
		a.clip_t += delta
		a.flash = maxf(a.flash - delta, 0.0)
		a.rising = maxf(a.rising - delta * 1.4, 0.0)
		a.born = minf(a.born + delta * 3.0, 1.0)
		a.shown = move_toward(a.shown, a.share, delta * 0.9)
		if a.fallen >= 0.0:
			a.fallen += delta
		for s: StringName in a.states.keys():
			a.states[s] = float(a.states[s]) - delta
			if float(a.states[s]) <= 0.0:
				a.states.erase(s)
		if a.way < 1.0:
			a.way = minf(a.way + delta / a.takes, 1.0)
			a.at = a.from.lerp(a.to, a.way)
			if a.charging and randf() < delta * 30.0:
				_marks.append({"kind": "puff", "at": a.at, "t": 0.0, "for": 0.35, "size": 5.0, "color": Color("a88e66")})
			if a.way >= 1.0:
				a.leap = 0.0
		var clip: Array = CLIPS[a.clip]
		if a.clip in [&"strike", &"work", &"hurt"] and a.clip_t * float(clip[2]) >= int(clip[1]):
			if a.clip == &"strike":
				a.charging = false
			a.clip = &"walk" if a.way < 1.0 else &"idle"
			a.clip_t = 0.0
		elif a.clip == &"walk" and a.way >= 1.0 and a.clip_t > 0.12:
			a.clip = &"idle"
	for list: Array[Dictionary] in [_shots, _marks, _words]:
		for i in range(list.size() - 1, -1, -1):
			list[i]["t"] = float(list[i]["t"]) + delta
			if float(list[i]["t"]) >= float(list[i]["for"]):
				if list == _shots and _shots[i]["big"]:
					_burst(_shots[i])
				list.remove_at(i)
	queue_redraw()


## An ability's shot is there.
func _burst(s: Dictionary) -> void:
	var at: Vector2 = s["at"]
	var wide := (int(s["round"]) + 0.5) * HEX.x
	match int(s["kind"]):
		2:
			_marks.append({"kind": "ring", "at": at, "t": 0.0, "for": 0.5, "size": wide, "color": Color("c8ecf8")})
			_marks.append({"kind": "burst", "at": at + Vector2(0, -4), "t": 0.0, "for": 0.45, "size": wide, "color": Color("d8f4fc")})
			_sound(&"rock_break", -14.0)
		3:
			_marks.append({"kind": "fire", "at": at, "t": 0.0, "for": 1.0, "size": wide, "color": Color("f8a040")})
			_shake = 0.12
			_sound(&"wood_break", -10.0)
		_:
			_marks.append({"kind": "burst", "at": at + Vector2(0, -8), "t": 0.0, "for": 0.3, "size": 12.0, "color": Color("f0e0b0")})


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	_nudge = Vector2(sin(_t * 70.0), cos(_t * 57.0)).round() * (1.0 if _shake > 0.0 else 0.0)
	_draw_board()
	var order: Array = actors.values()
	order.sort_custom(func(a: Actor, b: Actor) -> bool:
		if (a.fallen >= 0.0) != (b.fallen >= 0.0):
			return a.fallen >= 0.0
		return a.at.y < b.at.y if a.at.y != b.at.y else a.id < b.id)
	for m in _marks:
		if m["kind"] in ["ring", "puff", "crack", "fire"] and float(m["t"]) >= 0.0:
			_draw_mark(m)
	for a: Actor in order:
		if cover < 1.0 or a.side == mine:
			_draw_actor(a)
	_draw_cloth()
	for a: Actor in order:
		if awake >= 1.0 and a.fallen < 0.0:
			_draw_bar(a)
	_draw_tags()
	for s in _shots:
		if float(s["t"]) >= 0.0:
			_draw_shot(s)
	for m in _marks:
		if not m["kind"] in ["ring", "puff", "crack", "fire"] and float(m["t"]) >= 0.0:
			_draw_mark(m)
	for w in _words:
		var k := float(w["t"]) / float(w["for"])
		var wide := FONT.get_string_size(w["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var at := ((w["at"] as Vector2) + Vector2(-wide / 2.0, -9.0 * (1.0 - pow(1.0 - k, 2.0)))).round()
		var c: Color = w["color"]
		c.a = clampf((1.0 - k) * 2.5, 0.0, 1.0)
		for o: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			draw_string(FONT, at + o, w["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.05, 0.03, 0.03, c.a * 0.9))
		draw_string(FONT, at, w["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, c)


func _draw_tags() -> void:
	for t: Array in tags:
		var at := foot(t[0])
		for a: Actor in actors.values():
			if a.side == mine and a.at.distance_to(at) < 2.0:
				var n := (t[1] as Array).size()
				var y := maxf(at.y - _tall(a) - 14.0, 1.0) + roundf(sin(_t * 4.0) * 1.0)
				for i in n:
					FigurineArt.emblem(self, t[1][i], Vector2(roundf(at.x - n * 6.5 + i * 13.0), y))


## A bonus has come together: rings under those who make it up, and its name.
func cheer(cells: Array[Vector2i], words: String, c: Color) -> void:
	for cell in cells:
		_marks.append({"kind": "ring", "at": foot(cell), "t": 0.0, "for": 0.7, "size": 20.0, "color": c})
		_marks.append({"kind": "burst", "at": foot(cell) + Vector2(0, -8), "t": 0.0, "for": 0.6, "size": 13.0, "color": c.lightened(0.3)})
	var half := FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x / 2.0 + 14.0
	var mid := Vector2.ZERO
	for cell in cells:
		mid += foot(cell) / cells.size()
	var at := (mid + Vector2(0, -34)).clamp(Vector2(half, 28), Vector2(size.x - half, size.y))
	for i in 6: # (several at once: one over the other)
		if _words.any(func(w: Dictionary) -> bool: return absf((w["at"] as Vector2).y - at.y) < 10.0):
			at.y -= 11.0
	_words.append({"text": words, "at": at, "t": 0.0, "color": c.lightened(0.2), "for": 1.6})
	_sound(&"shield_ready", -10.0)


func _draw_board() -> void:
	draw_style_box(_rim, Rect2(Vector2.ZERO, size))
	for y in rules.board.y:
		for x in rules.board.x:
			var seen := Vector2i(x, y)
			var c := turn(seen)
			var at := Rect2(corner(c) + _nudge, HEX)
			var tone := posmod(x - (y - (y & 1)) / 2 - y, 3) # no two alike side by side
			draw_texture_rect_region(_tiles, at, Rect2(Vector2((x * 3 + y * 5) & 3, tone) * HEX, HEX))
			if awake <= 0.0:
				if y >= rules.board.y - rules.deploy_rows:
					_tint(at, Color(MINE, 0.16), 1)
				elif y >= rules.deploy_rows:
					_tint(at, Color(0, 0, 0, 0.25), 1)
			if c in fits:
				_tint(at, Color(0.75, 0.9, 0.55, 0.45), 0)
			if c in gold:
				_tint(at, Color(1.0, 0.82, 0.3, 0.34 + 0.12 * sin(_t * 5.0)), 1)
				_tint(at, Color(1.0, 0.86, 0.4, 0.9), 0)
			if c in hint_cells:
				_tint(at, Color(0.95, 0.8, 0.4, 0.30 + 0.08 * sin(_t * 4.0)), 1)
			if c == over:
				_tint(at, Color("ffe9b0"), 0)


## `which`: 0 a tile's edge, 1 all of it.
func _tint(at: Rect2, c: Color, which: int) -> void:
	draw_texture_rect_region(_tiles, at, Rect2(which * HEX.x, HEX.y * 3.0, HEX.x, HEX.y), c)


func _draw_cloth() -> void:
	if cover <= 0.0:
		return
	var up := _cloth.get_size().y * (1.0 - cover) # it is drawn away over the top edge
	var h := _cloth.get_size().y - up
	draw_texture_rect_region(_cloth, Rect2(RIM, RIM, board_size().x, h), Rect2(0, up, _cloth.get_size().x, h))


func _draw_actor(a: Actor) -> void:
	var at := a.at.round()
	if a.leap > 0.0:
		at.y -= roundf(sin(a.way * PI) * 14.0)
	var fade := 1.0 if a.fallen < 1.2 else clampf(1.8 - a.fallen, 0.35, 1.0)
	if awake > 0.0 and a.fallen < 0.0: # whose he is: a ring at his feet
		var c := MINE if a.side == mine else THEIRS
		draw_set_transform(a.at.round() + Vector2(0, -1), 0.0, Vector2(1.0, 0.5))
		draw_circle(Vector2.ZERO, 11.0, Color(0, 0, 0, 0.35))
		draw_arc(Vector2.ZERO, 11.0, 0, TAU, 20, Color(c, 0.9 * awake), 1.5 if a.id != pointed else 3.0)
	draw_set_transform(at, 0.0, Vector2(-1.0 if a.left else 1.0, 1.0))
	var box := Rect2(-STAND, FRAME)
	if awake < 1.0:
		draw_texture_rect_region(picture(a.data.id, true), box, Rect2(Vector2(0.0 if a.side == mine else FRAME.x, 0), FRAME), Color(1, 1, 1, 1.0 - maxf(awake * 2.0 - 1.0, 0.0)))
	if awake > 0.0:
		var clip: Array = CLIPS[a.clip]
		var held := a.states.has(&"freeze")
		var n := int(a.clip_t * float(clip[2]))
		n = mini(n, int(clip[1]) - 1) if a.clip in [&"fall", &"strike", &"work", &"hurt"] else n % int(clip[1])
		if a.rising > 0.0:
			clip = CLIPS[&"fall"]
			n = clampi(int(a.rising * 3.0), 0, 2)
		var tint := Color(1, 1, 1, fade * a.born)
		if a.flash > 0.0:
			tint = Color(2.4, 2.0, 1.8, fade)
		elif held:
			tint = Color(0.62, 0.95, 1.5, fade)
		elif a.states.has(&"poison"):
			tint = Color(0.85, 1.12, 0.72, fade)
		var h := FRAME.y * minf(awake * 1.6, 1.0) # the life rises from the feet
		draw_texture_rect_region(picture(a.data.id), Rect2(box.position + Vector2(0, FRAME.y - h), Vector2(FRAME.x, h)), Rect2((int(clip[0]) + n) * FRAME.x, FRAME.y - h, FRAME.x, h), tint)
	draw_set_transform(Vector2.ZERO)
	if a.fallen >= 0.0:
		return
	if a.states.has(&"freeze"): # ice up to his belt
		for i in 5:
			var x := -10.0 + i * 5.0
			var tall_ := 7.0 + (i * 7) % 5
			draw_colored_polygon(PackedVector2Array([a.at + Vector2(x - 3, 2), a.at + Vector2(x, 2 - tall_), a.at + Vector2(x + 3, 2)]), Color(0.72, 0.93, 1.0, 0.75))
	if a.states.has(&"root"):
		_icon(8, a.at + Vector2(0, -2), Color.WHITE)
	if a.states.has(&"burn"):
		for i in 3:
			var k := fmod(_t * 1.8 + i * 0.37 + a.id * 0.21, 1.0)
			draw_rect(Rect2((a.at + Vector2(-6 + i * 6 + sin(_t * 9.0 + i) * 1.5, -4.0 - k * 14.0)).round(), Vector2(2, 3) if k < 0.6 else Vector2(1, 2)), Color("fcd070") if k < 0.4 else Color("e0682c"))
	if a.states.has(&"stun"):
		for k in 3:
			var w := _t * 5.0 + k * TAU / 3.0
			draw_rect(Rect2((a.at + Vector2(cos(w) * 7.0, -_tall(a) + 4.0 + sin(w) * 2.0)).round(), Vector2(2, 2)), Color("ffdf80"))


const TALL := {&"elder_treant": 36.0, &"ancient_treant": 36.0, &"forest_guardian": 30.0, &"siege_brute": 29.0, &"stone_golem": 28.0, &"abyssal_behemoth": 30.0, &"wolf": 17.0, &"dire_wolf": 17.0, &"war_hound": 17.0, &"wild_boar": 17.0, &"plague_rat": 13.0,
	&"woodland_spider": 16.0, &"giant_spider": 21.0, &"called_spider": 13.0, &"rootling": 20.0}


func _tall(a: Actor) -> float:
	return TALL.get(a.data.id, 32.0 if a.data.role == FigurineData.Role.CAVALRY else 25.0)


## Health, the shield over it, ability energy below, and small signs for what he is under.
func _draw_bar(a: Actor) -> void:
	var at := (a.at + Vector2(-10, -_tall(a) - 3.0)).round()
	at.y = maxf(at.y, 9.0 if not a.states.is_empty() else 2.0)
	var energy := a.energy >= 0.0
	draw_rect(Rect2(at, Vector2(20, 6 if energy else 4)), Color("0c0908"))
	draw_rect(Rect2(at + Vector2(1, 1), Vector2(ceilf(18.0 * a.shown), 2)), Color("f3dfc0"))
	draw_rect(Rect2(at + Vector2(1, 1), Vector2(ceilf(18.0 * a.share), 2)), Color("6fb4e0") if a.side == mine else Color("d8523c"))
	if a.shield > 0.0:
		draw_rect(Rect2(at + Vector2(1, 1), Vector2(ceilf(18.0 * minf(a.shield * 2.0, 1.0)), 1)), Color("f4f0dc"))
	if energy:
		var full := a.energy >= 1.0
		draw_rect(Rect2(at + Vector2(1, 4), Vector2(floorf(18.0 * a.energy), 1)), Color("fff0b0") if full and fmod(_t, 0.4) < 0.2 else Color("e8b341"))
	var signs: Array[int] = []
	for i in SIGNS.size():
		if a.states.has(SIGNS[i]):
			signs.append(i)
	var x := at.x + 10.0 - signs.size() * 3.5
	for i in signs:
		draw_texture_rect_region(_signs, Rect2(x - 1.0, at.y - 8.0, 9, 9), Rect2(i * 9, 0, 9, 9))
		x += 7.0


func _icon(i: int, at: Vector2, c: Color, turn_: float = 0.0) -> void:
	draw_set_transform(at.round(), turn_)
	draw_texture_rect_region(_fx, Rect2(-6, -6, 12, 12), Rect2(i * 12, 0, 12, 12), c)
	draw_set_transform(Vector2.ZERO)


func _draw_shot(s: Dictionary) -> void:
	var k := float(s["t"]) / float(s["for"])
	var from: Vector2 = (s["from"] as Actor).at + Vector2(0, -11)
	var to: Vector2 = (s["to"] as Actor).at + Vector2(0, -9) if s["to"] else s["at"]
	var kind: int = s["kind"]
	var high := from.distance_to(to) * (0.32 if kind == 3 and s["big"] else 0.14)
	var way := func(q: float) -> Vector2: return from.lerp(to, q) - Vector2(0, sin(q * PI) * high)
	var at: Vector2 = way.call(k)
	if kind >= 2 or s["big"]: # a trail
		for i in 4:
			var q := k - 0.05 * (i + 1)
			if q > 0.0:
				var c: Color = TRAILS[mini(kind, TRAILS.size() - 1)]
				draw_rect(Rect2((way.call(q) as Vector2).round(), Vector2(2, 2)), Color(c, 0.7 - i * 0.16))
	_icon(kind, at, Color.WHITE, ((way.call(k + 0.05) as Vector2) - at).angle() if kind < 2 else 0.0)


func _draw_mark(m: Dictionary) -> void:
	var k := clampf(float(m["t"]) / float(m["for"]), 0.0, 1.0)
	var c: Color = m["color"]
	var at: Vector2 = m["at"]
	match String(m["kind"]):
		"ring":
			draw_set_transform(at.round(), 0.0, Vector2(1.0, 0.8))
			draw_arc(Vector2.ZERO, maxf(float(m["size"]) * (1.0 - pow(1.0 - k, 2.0)), 1.0), 0, TAU, 40, Color(c, (1.0 - k) * 0.9), 2.0)
			draw_set_transform(Vector2.ZERO)
		"puff":
			for i in 5:
				var w := i * TAU / 5.0 + at.x
				draw_circle((at + Vector2(cos(w), sin(w) * 0.5 - k * 0.6) * float(m["size"]) * (0.4 + k)).round(), 2.4 * (1.0 - k) + 0.6, Color(c, 0.75 * (1.0 - k)))
		"spark":
			for i in 4:
				var d := Vector2.RIGHT.rotated(i * PI / 2.0 + 0.6)
				draw_line(at + d * (1.0 + k * 3.0), at + d * (2.0 + float(m["size"]) * (0.5 + k)), Color(c, 1.0 - k), 1.0)
		"cross":
			_icon(7, at - Vector2(0, k * 8.0), Color(1, 1, 1, 1.0 - k * k))
		"bolt":
			var from: Vector2 = m["at"]
			var to: Vector2 = m["to"]
			var p := from
			for i in range(1, 6):
				var q := from.lerp(to, i / 5.0) + (Vector2(randf_range(-4, 4), randf_range(-4, 4)) if i < 5 else Vector2.ZERO)
				draw_line(p.round(), q.round(), Color(c, 1.0 - k), 2.0)
				p = q
		"burst":
			for i in 9:
				var d := Vector2.RIGHT.rotated(i * TAU / 9.0 + at.x)
				var p := at + Vector2(d.x, d.y * 0.7) * float(m["size"]) * (1.0 - pow(1.0 - k, 2.0)) + Vector2(0, k * k * 6.0)
				draw_rect(Rect2(p.round(), Vector2(3, 3) if k < 0.4 else Vector2(2, 2)), Color(c, 1.0 - k))
		"crack":
			for i in 7:
				var d := Vector2.RIGHT.rotated(i * TAU / 7.0 + 0.3)
				var p := at
				for j in 3:
					var q := p + Vector2(d.x, d.y * 0.7).rotated(sin(i * 5.0 + j * 9.0) * 0.5) * float(m["size"]) / 3.0 * minf(k * 6.0, 1.0)
					draw_line(p.round(), q.round(), Color(c, (1.0 - k) * 0.9), 2.0 - j * 0.5)
					p = q
		"fire":
			for i in 16:
				var w := i * 2.4
				var p := at + Vector2(cos(w), sin(w) * 0.7) * float(m["size"]) * sqrt((i + 0.5) / 16.0) * minf(k * 5.0, 1.0)
				var up := fmod(k * 3.0 + i * 0.31, 1.0)
				var big := (1.0 - k) * (1.0 - up * 0.6) * 5.0 + 1.0
				draw_rect(Rect2((p + Vector2(-big / 2.0, -up * 9.0 - big)).round(), Vector2(big, big).round()), Color("fcdc80") if up < 0.3 else (Color("f08838") if up < 0.65 else Color("a83020")))
