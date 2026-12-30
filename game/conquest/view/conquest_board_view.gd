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
const SHOTS := {&"falconer": 12, &"crossbow_recruit": 14, &"witch_hunter": 16, &"field_medic": 15, &"peasant_levy": 0, &"bone_archer": 1, &"goblin_archer": 1, &"slinger": 6, &"siege_brute": 6, &"goblin_trickster": 10, &"trapper": 11, &"giant_spider": 11, &"rootling": 8, &"goblin_netter": 11, &"goblin_alchemist": 10, &"goblin_war_engineer": 6, &"stone_scribe": 6, &"called_ballista": 14, &"mushroom_keeper": 8, &"thorn_matriarch": 8}
const SIGNS: Array[StringName] = [&"stun", &"freeze", &"root", &"taunt", &"slow", &"poison", &"bleed", &"burn", &"haste", &"might", &"guard", &"broken", &"thirst", &"silence", &"chill", &"plague", &"brittle", &"mark", &"weak", &"blind", &"swift", &"ward", &"mending", &"fury", &"undying", &"cover", &"laid", &"trail", &"prey", &"ember", &"dull", &"defiant", &"clear", &"runed", &"burden", &"bones", &"rally"] ## states.png
const FIRST: Array[StringName] = [&"mark", &"stun", &"freeze", &"silence", &"undying", &"taunt", &"root", &"weak", &"blind", &"brittle", &"laid", &"ward", &"fury", &"ember", &"trail", &"prey", &"burden", &"bones", &"defiant", &"might", &"haste"] ## shown before the others: there is room for four
const CARVED := 16 ## where in a `cloth` picture the carved one is; the two small ones follow it
const MINE := Color("7fb0dc")
const THEIRS := Color("d4604a")
const THIRD := Color("6fb35c") ## in a battle of more than two (`palette`)
const FOURTH := Color("d9b04a")
const FRIEND := Color("62c4b4")
const BIG := 2.0 / 3.0 ## how large the board of a battle of more than two is drawn
const TRAILS: Array[Color] = [Color("f0e0b0"), Color("9fd860"), Color("c8ecf8"), Color("f8a040"), Color("8ce070"), Color("fff0b0"), Color("a8a49c"), Color("9be07a"), Color("8cb060"), Color("fff4a0"), Color("9fd860"), Color("e0d8c0"), Color("e8dcc0"), Color("f4f0e0"), Color("c8a070"), Color("9be07a"), Color("fff6c8")]
const FONT := preload("res://assets/fonts/grenze_gotisch.woff2") ## all words on the board, never in capitals
const TALL_WORD := 12

var rules: ConquestRules
var mine: int = 0 ## which side (more than two: which seat) looks; he sits at the bottom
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
var _ground: Dictionary = {} # changed ground: its number -> {"kind", "side", "tiles", "left", "age"}
var _spells: Array[Dictionary] = [] # pictures of abilities: {"look", "at", "t", "for", "big", "left"}
var _rays: Array[Dictionary] = [] # souls, guards who jump in: {"kind", "from", "to", "t", "for"}
var _title: Dictionary = {} # the great ones have their names called: {"who", "what", "side", "rank", "t"}
var _news: Array[Dictionary] = [] # bonuses that show: {"synergy", "side", "t"}
var _last_news: Dictionary = {}
var _dark: float = 0.0 # the light goes out (s left)
var shines: Dictionary = {} ## [side, bonus id] -> s its coat of arms still shines
var names: bool = true ## abilities have their names called
var _last_sound: Dictionary = {}
var _shake: float = 0.0
var _nudge := Vector2.ZERO # the tiles shake, the frame does not
var _t: float = 0.0


class Actor:
	var id: int
	var data: FigurineData
	var side: int
	var seat: int ## whose army he came with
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
	var copy := false ## a false copy
	var used := false ## his bones are gone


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


## Only his cloth, in greys, to be painted in his side's colour and laid over his picture: the same 16 frames, then the
## carved one (tools/make_conquest_art.py, TEAM).
func cloth(id: StringName) -> Texture2D:
	return picture(StringName(String(id) + "_team"))


## The colour his cloth is painted in: his side's, stronger than in words.
func paint_of(a: Actor) -> Color:
	return dyed(_ink_of(a))


static func dyed(c: Color) -> Color:
	return Color.from_hsv(c.h, minf(c.s * 1.35 + 0.06, 0.75), 0.95)


## The board of these rules, as large as it is drawn.
func use(by: ConquestRules) -> void:
	if rules == by:
		return
	rules = by
	size = board_size() + Vector2(RIM, RIM) * 2.0
	scale = Vector2.ONE * (BIG if by.is_big() else 1.0)


## Each player's colour: whoever looks is blue himself.
static func palette(by: ConquestRules, seat: int) -> Array[Color]:
	var rest: Array[Color] = [THEIRS, THIRD, FOURTH]
	if by.is_big() and by.sides() == 2:
		rest = [THEIRS, FOURTH]
	var out: Array[Color] = []
	for i in by.teams.size():
		out.append(MINE if i == seat else FRIEND if by.teams[i] == by.teams[seat] else rest.pop_front())
	return out


func _own(side: int) -> bool:
	return rules.teams[mine] == side


## A side's colour, and that of one figurine.
func ink(side: int) -> Color:
	return MINE if _own(side) else palette(rules, mine)[rules.teams.find(side)]


func _ink_of(a: Actor) -> Color:
	if _inks_for != [rules, mine]:
		_inks_for = [rules, mine]
		_inks = palette(rules, mine)
	return _inks[a.seat]


var _inks: Array[Color] = []
var _inks_for: Array = []


## Is the board turned half round for him, so that he sits at the bottom?
func is_turned() -> bool:
	return rules.spots[mine].x in [2, 3, 4] if rules.is_big() else mine != 0


## The tile of the board that is seen at that place, and the other way round.
func turn(c: Vector2i) -> Vector2i:
	return c if not is_turned() else ConquestHex.opposite(c, rules.board)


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
	_ground.clear()
	_spells.clear()
	_rays.clear()
	_news.clear()
	_title = {}
	_dark = 0.0
	awake = 0.0
	cover = 1.0
	hint_cells = []
	tags = []
	gold = []


## An army as it is set up; ids count from `first`.
func show_army(army: ConquestArmy, seat: int, first: int = 0) -> void:
	for id: int in actors.keys():
		if (actors[id] as Actor).seat == seat:
			actors.erase(id)
	for i in army.units.size():
		var a := _stand(first + i, ConquestBook.unit(army.units[i]["id"]), rules.teams[seat], ConquestDeployment.on_board(army.units[i]["cell"], seat, rules), seat)
		a.born = 1.0


func _stand(id: int, d: FigurineData, side: int, cell: Vector2i, seat: int) -> Actor:
	var a := Actor.new()
	a.id = id
	a.data = d
	a.side = side
	a.seat = seat
	a.at = foot(cell)
	a.from = a.at
	a.to = a.at
	a.left = not _own(side) if not rules.is_big() else a.at.x > size.x / 2.0
	a.clip_t = randf()
	actors[id] = a
	return a


## The fight's own figures: same ids as ConquestFight.units.
func take(fight: ConquestFight) -> void:
	actors.clear()
	for u in fight.units:
		var a := _stand(u.id, u.data, u.side, u.cell, u.seat)
		a.shield = float(u.shield) / u.most
		_feel(a, u)
		a.share = maxf(float(u.health) / u.most, 0.0)
		a.shown = a.share
		a.copy = u.illusion
		a.used = u.eaten
		if not u.alive: # (somebody comes to look on in the middle of it)
			a.fallen = 2.0
			a.clip = &"fall"
			a.clip_t = 9.0
		for state: StringName in u.states:
			a.states[state] = float(u.states[state][0]) / fight.rules.ticks_per_second
	for z in fight.zones.list:
		_lay(z.index, z.data.id, z.side, z.tile, z.radius, float(z.left) / fight.rules.ticks_per_second)


func _feel(a: Actor, u: ConquestUnit) -> void:
	a.energy = float(u.energy) / u.energy_max if u.energy_max > 0 else -1.0


# ---------------------------------------------------------------- acting out the fight

func play(fight: ConquestFight, what: Array[Array], pace: float) -> void:
	var tick := 1.0 / fight.rules.ticks_per_second / pace
	for id: int in actors:
		_feel(actors[id], fight.units[id])
	for e in what:
		if String(e[0]) in ["zone", "gone", "power", "react", "end", "fell_down"]:
			_of_the_board(e, tick)
			continue
		var a: Actor = actors.get(e[1]) if e.size() > 1 else null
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
				_shots.append({"from": a, "to": actors[e[2]] if int(e[2]) >= 0 else null, "at": to, "t": -int(e[4]) * tick, "for": maxf(int(e[5]) * tick, 0.06), "kind": SHOTS.get(a.data.id, FLIES.get(a.data.damage_kind, 0)), "big": e[6], "round": a.data.ability.radius if int(e[2]) < 0 else 0, "look": a.data.ability.look if e[6] and a.data.ability else &""})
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
				_word(str(maxi(int(e[2]) / 100, 1)) + ("!" if e[3] else ""), a, Color("ffd873") if e[3] else (Color("f3dfc0") if not _own(a.side) else Color("f0a090")), 0.75 if e[3] else 0.55)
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
			"push":
				_marks.append({"kind": "puff", "at": a.at, "t": 0.0, "for": 0.4, "size": 8.0, "color": Color("a88e66")})
				a.from = a.at
				a.to = foot(e[3])
				a.way = 0.0
				a.takes = 0.2 / pace
				_act(a, &"hurt", 0.0)
			"guarded":
				var weak: Actor = actors[e[2]]
				_rays.append({"kind": "guard", "from": a.at + Vector2(0, -10), "to": weak.at + Vector2(0, -10), "t": 0.0, "for": 0.45})
				_spell(&"shield", weak.at, 0.5, 0.7)
				_word("Guarded!", weak, Color("cfe4f4"), 0.8)
				_sound(&"shield_block", -14.0)
			"parry":
				_word("Turned!", a, Color("f4ecd0"), 0.8)
				_marks.append({"kind": "spark", "at": a.at + Vector2(-5 if a.left else 5, -12), "t": 0.0, "for": 0.25, "size": 7.0, "color": Color("fff0c8")})
				_sound(&"tool_clink", -10.0)
			"miss":
				_word("Miss", actors[e[2]], Color("a8a49c"), 0.6)
			"line":
				_line(a, foot(e[2]), int(e[3]))
			"clean":
				_marks.append({"kind": "ring", "at": a.at, "t": 0.0, "for": 0.5, "size": 14.0, "color": Color("d8f0b0")})
			"purged":
				_marks.append({"kind": "burst", "at": a.at + Vector2(0, -10), "t": 0.0, "for": 0.5, "size": 15.0, "color": Color("fff0b0")})
				_word("Broken!", a, Color("fff0b0"), 0.8)
				_sound(&"shield_break", -14.0)
			"splash":
				_marks.append({"kind": "ring", "at": a.at, "t": 0.0, "for": 0.3, "size": 26.0, "color": Color("f0e0b0")})
			"undying":
				a.states[&"undying"] = 3.0
				_word("Not yet!", a, Color("ff9080"), 1.0)
				_spell(&"soul", a.at)
			"soul":
				_rays.append({"kind": "soul", "from": a.at + Vector2(0, -6), "to": (actors[e[2]] as Actor).at + Vector2(0, -10), "t": 0.0, "for": 0.7})
			"free":
				a.states.erase(StringName(e[2]))
				if e[2] == "freeze":
					_marks.append({"kind": "burst", "at": a.at + Vector2(0, -8), "t": 0.0, "for": 0.4, "size": 14.0, "color": Color("d8f4fc")})
			"rise":
				a.fallen = -1.0
				a.at = foot(fight.units[a.id].cell)
				a.to = a.at
				a.way = 1.0
				a.shown = 0.0
				a.share = float(fight.units[a.id].health) / fight.units[a.id].most
				a.states.clear()
				a.rising = 1.0
				_word("Up again!", a, Color("d8f0b0"), 1.0)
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
				_word("Stopped!", a, Color("ffd873"), 1.0)
				a.charging = false
			"called":
				var u := fight.units[e[1]]
				var n := _stand(u.id, u.data, u.side, u.cell, u.seat)
				n.born = 0.0
				n.copy = u.illusion
				_marks.append({"kind": "puff", "at": n.at, "t": 0.0, "for": 0.5, "size": 8.0, "color": Color("6e7a4a")})
			"bones":
				a.used = true
				_rays.append({"kind": "soul", "from": a.at + Vector2(0, -4), "to": (actors[e[2]] as Actor).at + Vector2(0, -10), "t": 0.0, "for": 0.7})
				_spell(&"bone", a.at, 1.0, 0.8)
			"under":
				a.states[&"under"] = 9.0
				_spell(&"dig", a.at, 1.0, 1.5)
				_marks.append({"kind": "puff", "at": a.at, "t": 0.0, "for": 0.6, "size": 16.0, "color": Color("6a4e36")})
				_sound(&"spell_rumble", -12.0)
				_shake = 0.2
			"up":
				a.states.erase(&"under")
				a.states.erase(&"hidden")
				a.at = foot(e[2])
				a.to = a.at
				a.way = 1.0
				a.born = 0.3
				_act(a, &"work", 0.0)
				_spell(&"wyrm", a.at, 1.0, 1.9)
				_all_round(&"wyrm", a.at, 1, 0.0)
				_marks.append({"kind": "crack", "at": a.at, "t": 0.0, "for": 1.1, "size": 54.0, "color": Color("2a1c14")})
				_shake = 0.6
				_sound(&"tree_crash", -6.0)
			"counter":
				_word("Strong against it!", a, Color("f4cc68"), 1.1)
			"rune":
				_marks.append({"kind": "ring", "at": a.at, "t": 0.0, "for": 0.4, "size": 15.0, "color": Color("7ed4b0")})
			"fall":
				if a.copy:
					_spell(&"mirror", a.at, 0.7)
				a.fallen = 0.0
				a.share = 0.0
				_act(a, &"fall", 0.0)
				_sound(&"trunk_knock", -14.0)


func _use(a: Actor, id: StringName, square: Vector2i, tick: float) -> void:
	var ability := a.data.ability
	if names:
		if a.data.rarity >= FigurineData.Rarity.EPIC and (_title.is_empty() or int(_title["rank"]) <= a.data.rarity or float(_title["t"]) > 0.9):
			_title = {"who": a.data.display_name, "what": ability.display_name, "side": a.side, "rank": a.data.rarity, "t": 0.0}
		elif not ability.always_on() or ability.cooldown > 2.0:
			_word(ability.display_name, a, _ink_of(a).lightened(0.45), 1.0)
	var on := foot(square) if square != Vector2i(-1, -1) else a.at
	_look(a, on)
	if not ability.always_on():
		_act(a, &"work", 0.0)
	var look: Array = ConquestSpells.LOOKS.get(ability.look, [])
	var flies := (a.data.shoots() or ability.reach > 3) and ability.aim in [FigurineAbility.Aim.TARGET, FigurineAbility.Aim.AREA] # (then it is seen when it lands)
	if ability.aim == FigurineAbility.Aim.BURROW or ability.aim == FigurineAbility.Aim.WALLS: # (seen where it comes up)
		look = []
	if not look.is_empty() and not flies:
		var wait := -(ability.cast if ability.cast > 0.0 else 0.25) * tick * 20.0 if ability.aim in [FigurineAbility.Aim.TARGET, FigurineAbility.Aim.AROUND, FigurineAbility.Aim.AREA] else 0.0
		var there := a.at if look[0] == &"self" or ability.aim in [FigurineAbility.Aim.AROUND, FigurineAbility.Aim.ON_DEATH] else on
		_spell(ability.look, there, 1.0, 1.0 if ability.radius < 2 or look[0] != &"place" else 1.6, wait, a.left)
		if ability.radius >= 1 and look[0] == &"place" and ability.aim in [FigurineAbility.Aim.AREA, FigurineAbility.Aim.GROUND, FigurineAbility.Aim.AROUND]:
			_all_round(ability.look, there, ability.radius, wait)
		_sound(look[2], -10.0 if a.data.rarity >= FigurineData.Rarity.EPIC else -15.0)
	var wide := (ability.radius + 0.5) * HEX.x
	match ability.aim:
		FigurineAbility.Aim.AROUND:
			_marks.append({"kind": "ring", "at": a.at, "t": -5.0 * tick, "for": 0.45, "size": wide, "color": Color("e8e4d8")})
			_act(a, &"strike", 0.0)
		FigurineAbility.Aim.CHAIN:
			_marks.append({"kind": "bolt", "at": a.at + Vector2(0, -14), "to": foot(square) + Vector2(0, -10), "t": -5.0 * tick, "for": 0.35, "size": 0.0, "color": Color("fff4b0")})
		FigurineAbility.Aim.FRIENDS, FigurineAbility.Aim.GROUND:
			_marks.append({"kind": "ring", "at": on, "t": 0.0, "for": 0.7, "size": wide, "color": Color("ecd08f")})
		FigurineAbility.Aim.CHARGE:
			a.charging = true
		FigurineAbility.Aim.CALL, FigurineAbility.Aim.RAISE:
			_marks.append({"kind": "ring", "at": a.at, "t": 0.0, "for": 0.8, "size": wide, "color": Color("9060b0")})
	if ability.look in [&"crack", &"rupture"]:
		_shake = 0.45
	if ability.look in [&"night", &"ash"] and a.data.rarity >= FigurineData.Rarity.LEGENDARY:
		_dark = 5.0 if ability.look == &"night" else 3.0


## A picture of an ability: `k` of its time, `big` as large, after `wait` (negative s).
func _spell(look: StringName, at: Vector2, k: float = 1.0, big: float = 1.0, wait: float = 0.0, left: bool = false) -> void:
	if _spells.size() < 40 and ConquestSpells.has(look):
		_spells.append({"look": look, "at": at, "t": wait, "for": float(ConquestSpells.LOOKS[look][1]) * k, "big": big, "left": left})


## And smaller ones on the tiles round it.
func _all_round(look: StringName, at: Vector2, radius: int, wait: float) -> void:
	for i in 6:
		var w := i * TAU / 6.0 + PI / 6.0
		_spell(look, at + Vector2(cos(w) * HEX.x, sin(w) * ROW) * (1.0 if radius < 2 else 1.7), 0.8, 0.6, wait - 0.06 - i * 0.03, i % 2 == 0)


func _line(a: Actor, to: Vector2, reach: int) -> void:
	var from := a.at + Vector2(0, -10)
	var end := from + (to + Vector2(0, -10) - from).normalized() * reach * HEX.x
	if a.data.ability.look == &"dragon":
		_rays.append({"kind": "dragon", "from": from - (end - from) * 0.25, "to": end + (end - from) * 0.15, "t": 0.0, "for": 1.3})
		_shake = 0.2
		_sound(&"griffin_cry", -10.0)
		_sound(&"spell_fire", -10.0)
	else:
		_rays.append({"kind": "thrust", "from": from, "to": end, "t": -0.15, "for": 0.35})
		_sound(&"skill_thrust", -14.0)


# ---------------------------------------------------------------- the ground, and what the bonuses do

func _of_the_board(e: Array, tick: float) -> void:
	match String(e[0]):
		"zone":
			if not _ground.has(e[1]) and ConquestSpells.RISES.has(StringName(e[2])):
				_spell(ConquestSpells.RISES[StringName(e[2])], foot(e[4]))
				_sound(ConquestSpells.LOOKS[ConquestSpells.RISES[StringName(e[2])]][2], -14.0)
				if e[2] == "pillar":
					_shake = 0.3
			_lay(e[1], StringName(e[2]), e[3], e[4], e[5], int(e[6]) * tick)
		"fell_down":
			var at := foot(e[4])
			if e[2] == "charge":
				_marks.append({"kind": "fire", "at": at, "t": 0.0, "for": 0.9, "size": HEX.x * 1.4, "color": Color("f8a040")})
				_spell(&"dig", at, 1.0, 1.7)
				_word_at("Bang!", at + Vector2(0, -26), Color("ffd070"), 0.9)
				_sound(&"shield_slam", -8.0)
			else:
				_marks.append({"kind": "crack", "at": at, "t": 0.0, "for": 0.7, "size": 34.0, "color": Color("3a342e")})
				_marks.append({"kind": "burst", "at": at + Vector2(0, -8), "t": 0.0, "for": 0.6, "size": 26.0, "color": Color("a8a096")})
				_sound(&"rock_break", -10.0)
			_shake = 0.3
		"gone":
			if _ground.has(e[1]):
				_ground[e[1]]["left"] = minf(float(_ground[e[1]]["left"]), 0.25)
		"react":
			var a: Actor = actors[e[2]]
			match String(e[1]):
				"cloud":
					_spell(&"smoke", foot(e[4]), 1.3, 1.6)
					_marks.append({"kind": "fire", "at": foot(e[4]), "t": 0.0, "for": 0.9, "size": HEX.x * 1.3, "color": Color("d8c040")})
					_word_at("Hot cloud!", foot(e[4]) + Vector2(0, -24), Color("f0e070"), 1.0)
					_sound(&"spell_fire", -10.0)
				"ember":
					_spell(&"fire", a.at, 1.0, 1.3)
					_marks.append({"kind": "ring", "at": a.at, "t": 0.0, "for": 0.45, "size": HEX.x * 1.4, "color": Color("fcb050")})
					_word("It bursts!", a, Color("ffc060"), 0.9)
					_sound(&"spell_fire", -10.0)
				"crack":
					_marks.append({"kind": "burst", "at": a.at + Vector2(0, -8), "t": 0.0, "for": 0.45, "size": 18.0, "color": Color("d8f4fc")})
					_word("It cracks!", a, Color("d8f4fc"), 0.9)
					_sound(&"spell_frost", -12.0)
				"steam":
					_spell(&"smoke", a.at, 1.3, 1.3)
					_word("Steam!", a, Color("f0ece0"), 1.0)
					_sound(&"spell_fire", -12.0)
				"spark":
					_spell(&"bolt", a.at)
					_word("It jumps!", a, Color("fff4b0"), 1.0)
					_sound(&"spell_thunder", -12.0)
				"ice":
					_marks.append({"kind": "burst", "at": a.at + Vector2(0, -8), "t": 0.0, "for": 0.4, "size": 14.0, "color": Color("d8f4fc")})
		"power":
			_power(e[1], StringName(e[2]), int(e[3]), e[4])


func _power(side: int, id: StringName, who: int, tile: Vector2i) -> void:
	shines[[side, id]] = 1.4
	var s := ConquestBook.synergy(id)
	var how: Array = ConquestSpells.BONDS.get(id, [])
	if s == null or how.is_empty():
		return
	var at := foot(tile)
	if who >= 0 and actors.has(who):
		at = (actors[who] as Actor).at
	_marks.append({"kind": "ring", "at": at, "t": 0.0, "for": 0.5, "size": 18.0, "color": how[1]})
	_marks.append({"kind": "arms", "at": at + Vector2(0, -34), "t": 0.0, "for": 0.9, "size": 0.0, "color": Color.WHITE, "synergy": s})
	if id in [&"warrior", &"spearman", &"controller"]: # (often: no more than that)
		return
	_spell(how[0], at, 0.9, 0.9)
	var now := Time.get_ticks_msec()
	if names and now - int(_last_news.get([side, id], -99999)) > 6000:
		_last_news[[side, id]] = now
		_news.append({"synergy": s, "side": side, "t": 0.0})
		if _news.size() > 3:
			_news.pop_front()
	_sound(ConquestSpells.LOOKS[how[0]][2], -16.0)


func _lay(index: int, kind: StringName, side: int, tile: Vector2i, radius: int, left: float) -> void:
	var tiles: Array[Vector2i] = []
	for y in rules.board.y:
		for x in rules.board.x:
			if ConquestHex.gap(Vector2i(x, y), tile) <= radius:
				tiles.append(Vector2i(x, y))
	_ground[index] = {"kind": kind, "side": side, "tile": tile, "tiles": tiles, "left": left, "age": float(_ground[index]["age"]) if _ground.has(index) else 0.0}


func _draw_ground() -> void:
	for index: int in _ground:
		var g: Dictionary = _ground[index]
		var fade := minf(minf(float(g["age"]) * 4.0, float(g["left"]) * 3.0), 1.0)
		for i in (g["tiles"] as Array).size():
			var c: Vector2i = g["tiles"][i]
			ConquestSpells.ground(self, g["kind"], corner(c) + _nudge, int(_t * 5.0) + i * 3 + index, Color(1, 1, 1, fade * (0.92 if g["kind"] != &"charge" or _own(g["side"]) else 0.3))) # (what is buried is hard to see)
		if g["kind"] in [&"trap", &"web", &"roots", &"thorns", &"charge", &"mud", &"briar", &"wyrmroots", &"tremor"]:
			continue
		var c := ink(g["side"]) # whose it is
		for t: Vector2i in g["tiles"]:
			_tint(Rect2(corner(t) + _nudge, HEX), Color(c, 0.35 * fade), 0)


func _draw_flags() -> void:
	for index: int in _ground:
		var g: Dictionary = _ground[index]
		if g["kind"] in ConquestSpells.FLAGS:
			var k := 0.35 + 0.3 * fposmod(_t * 0.8, 1.0)
			ConquestSpells.draw(self, &"standard" if g["kind"] == &"defiance" else &"banner", foot(g["tile"]) + Vector2(4, -4), minf(float(g["age"]) * 2.0, k), 0.7 if g["kind"] == &"flag" else 1.0, false, Color(1, 1, 1, minf(float(g["left"]) * 3.0, 1.0)))


func _draw_ray(m: Dictionary) -> void:
	var k := clampf(float(m["t"]) / float(m["for"]), 0.0, 1.0)
	var from: Vector2 = m["from"]
	var to: Vector2 = m["to"]
	match String(m["kind"]):
		"guard":
			for i in 7:
				draw_rect(Rect2(from.lerp(to, i / 6.0).round(), Vector2(3, 3)), Color(0.85, 0.94, 1.0, (1.0 - k) * 0.9))
		"soul":
			for i in 7:
				var q := k * 1.3 - i * 0.05
				if q > 0.0 and q < 1.0:
					var at := from.lerp(to, q) + Vector2(sin(q * 9.0) * 4.0, -sin(q * PI) * 22.0)
					draw_rect(Rect2(at.round(), Vector2.ONE * (4 - i / 2)), Color(Color("d8fff0") if i == 0 else Color("5fc8a4"), 1.0 - i * 0.12))
		"thrust":
			var q := minf(k * 2.2, 1.0)
			var side := (to - from).orthogonal().normalized()
			for o in [-2, -1, 0, 1, 2]:
				draw_line((from + side * o).round(), (from.lerp(to, q) + side * o * 0.3).round(), Color(Color("fcfcf4") if o == 0 else Color("a8bcc8"), (1.0 - k) * (1.0 if absi(o) < 2 else 0.5)), 1.0)
		"dragon":
			var at := from.lerp(to, k)
			var n := int(_t * 9.0) & 3
			for i in 9: # fire falls from it
				var q := k - i * 0.05
				if q > 0.0:
					var p := from.lerp(to, q) + Vector2(sin(i * 5.0) * 12.0, 8.0 + i * 1.5)
					var big := 5.0 - i * 0.45
					draw_rect(Rect2(p.round(), Vector2(big, big).round()), Color("fcdc80") if i < 3 else (Color("f08838") if i < 6 else Color("a83020")))
			draw_set_transform(at.round(), 0.0, Vector2(-1.5 if to.x < from.x else 1.5, 1.5))
			draw_texture_rect_region(FigurineArt.tex("dragon"), Rect2(-48, -44, 96, 64), Rect2(n * 96, 0, 96, 64), Color(1, 1, 1, minf(sin(k * PI) * 2.0, 0.9)))
			draw_set_transform(Vector2.ZERO)


## The names of the great ones across the top of the board; the bonuses at its sides.
func _draw_title() -> void:
	if not _title.is_empty():
		var t := float(_title["t"])
		var a := minf(minf(t * 6.0, (1.7 - t) * 3.0), 1.0)
		var c := ink(_title["side"])
		var big := FigurineArt.wide(_title["what"], 20)
		var who := String(_title["who"])
		var small := FONT.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, TALL_WORD).x
		var half := maxf(big, small) / 2.0 + 26.0
		var mid := size.x / 2.0
		var y := 1.0
		for i in 3:
			var in_ := i * 9.0
			draw_rect(Rect2(mid - half + in_, y, (half - in_) * 2.0, 33), Color(0.05, 0.03, 0.03, 0.36 * a))
		for line: float in [y, y + 32.0]:
			draw_rect(Rect2(mid - half + 8, line, half * 2 - 16, 1), Color(c.lightened(0.2), a))
		draw_string(FONT, Vector2(roundf(mid - small / 2.0), y + 11), who, HORIZONTAL_ALIGNMENT_LEFT, -1, TALL_WORD, Color(c.lightened(0.45), a))
		for o: Vector2 in [Vector2(1, 1), Vector2(-1, 1)]:
			FigurineArt.write_mid(self, _title["what"], Vector2(mid, y + 27) + o, 20, Color(0.06, 0.03, 0.02, a))
		FigurineArt.write_mid(self, _title["what"], Vector2(mid, y + 27), 20, Color(1.0, 0.9, 0.62, a))
	var down := [0, 0]
	for n in _news:
		var t := float(n["t"])
		var a := minf(minf(t * 5.0, (2.4 - t) * 2.5), 1.0)
		var s: FigurineSynergy = n["synergy"]
		var own := _own(n["side"])
		var words := s.display_name
		var w := FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, TALL_WORD).x + 22.0
		var row: int = down[int(own)]
		down[int(own)] += 1
		var at := Vector2(14.0 - (1.0 - minf(t * 5.0, 1.0)) * 12.0, size.y - 30.0 - row * 17.0) if own else Vector2(size.x - 14.0 - w + (1.0 - minf(t * 5.0, 1.0)) * 12.0, 54.0 + row * 17.0)
		at = at.round()
		draw_rect(Rect2(at, Vector2(w, 15)), Color(0.05, 0.03, 0.03, 0.78 * a))
		draw_rect(Rect2(at + Vector2(0, 14), Vector2(w, 1)), Color(ink(n["side"]), a))
		FigurineArt.emblem(self, s, at + Vector2(2, 0), FigurineArt.Rim.GOLD, Color(1, 1, 1, a))
		draw_string(FONT, at + Vector2(18, 10), words, HORIZONTAL_ALIGNMENT_LEFT, -1, TALL_WORD, Color(0.98, 0.9, 0.7, a))


## Nothing flies or rises any more.
func settle() -> void:
	_words.clear()
	_marks.clear()
	_shots.clear()
	_spells.clear()
	_rays.clear()
	_ground.clear()
	_title = {}
	_dark = 0.0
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


func _word_at(text: String, at: Vector2, c: Color, lasts: float) -> void:
	var half := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, TALL_WORD).x / 2.0 + 4.0
	_words.append({"text": text, "at": at.clamp(Vector2(half, 28), Vector2(size.x - half, size.y)), "t": 0.0, "color": c, "for": lasts})


func _word(text: String, a: Actor, c: Color, lasts: float) -> void:
	if text.length() > 4: # not the same word twice at once
		for w in _words:
			if w["text"] == text and float(w["t"]) < 0.5 and (w["at"] as Vector2).distance_to(a.at) < 70.0:
				return
	if _words.size() > 40:
		_words.pop_front()
	var half := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, TALL_WORD).x / 2.0 + 4.0
	var at := (a.at + Vector2(randf_range(-5, 5), -27)).clamp(Vector2(half, 28), Vector2(size.x - half, size.y))
	if text.length() > 4: # names don't lie on one another
		for i in 4:
			if _words.any(func(w: Dictionary) -> bool: return String(w["text"]).length() > 4 and absf((w["at"] as Vector2).y - at.y) < 9.0 and absf((w["at"] as Vector2).x - at.x) < half + 24.0):
				at.y = maxf(at.y - 9.0, 20.0)
	_words.append({"text": text, "at": at, "t": 0.0, "color": c, "for": lasts})


func _sound(id: StringName, db: float) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_last_sound.get(id, -1000)) < 90:
		return
	_last_sound[id] = now
	if _voices.is_empty():
		for i in 8:
			var p := AudioStreamPlayer.new()
			p.bus = &"SFX"
			add_child(p)
			_voices.append(p)
	_voice = (_voice + 1) % _voices.size()
	Sfx.again(_voices[_voice], Sfx.of(id), db)


var _voices: Array[AudioStreamPlayer] = []
var _voice: int = 0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	_dark = maxf(_dark - delta, 0.0)
	for index: int in _ground.keys():
		_ground[index]["age"] += delta
		_ground[index]["left"] -= delta
		if float(_ground[index]["left"]) <= 0.0:
			_ground.erase(index)
	if not _title.is_empty():
		_title["t"] += delta
		if float(_title["t"]) > 1.7:
			_title = {}
	for i in range(_news.size() - 1, -1, -1):
		_news[i]["t"] += delta
		if float(_news[i]["t"]) > 2.4:
			_news.remove_at(i)
	for key: Array in shines.keys():
		shines[key] = float(shines[key]) - delta
		if float(shines[key]) <= 0.0:
			shines.erase(key)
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
	for list: Array[Dictionary] in [_shots, _marks, _words, _spells, _rays]:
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
	var look: StringName = s["look"]
	if ConquestSpells.has(look):
		var place: bool = ConquestSpells.LOOKS[look][0] == &"place"
		_spell(look, (s["to"] as Actor).at if s["to"] else at)
		if place and int(s["round"]) > 0:
			_all_round(look, at, s["round"], 0.0)
			_marks.append({"kind": "ring", "at": at, "t": 0.0, "for": 0.5, "size": wide, "color": Color("e8e4d8")})
		_sound(ConquestSpells.LOOKS[look][2], -14.0)
		return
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
	_draw_ground()
	for m in _marks:
		if m["kind"] in ["ring", "puff", "crack", "fire"] and float(m["t"]) >= 0.0:
			_draw_mark(m)
	for a: Actor in order:
		if cover < 1.0 or a.seat == mine:
			_draw_actor(a)
	_draw_flags()
	for s in _spells:
		if float(s["t"]) >= 0.0:
			ConquestSpells.draw(self, s["look"], s["at"], float(s["t"]) / float(s["for"]), s["big"], s["left"])
	if _dark > 0.0: # night over the board
		draw_rect(Rect2(Vector2(RIM, RIM), board_size()), Color(0.05, 0.02, 0.12, minf(_dark, 1.0) * 0.5))
	_draw_cloth()
	for a: Actor in order:
		if awake >= 1.0 and a.fallen < 0.0 and not a.states.has(&"under"):
			_draw_bar(a)
	_draw_tags()
	for s in _shots:
		if float(s["t"]) >= 0.0:
			_draw_shot(s)
	for m in _marks:
		if not m["kind"] in ["ring", "puff", "crack", "fire"] and float(m["t"]) >= 0.0:
			_draw_mark(m)
	for m in _rays:
		if float(m["t"]) >= 0.0:
			_draw_ray(m)
	for w in _words:
		var k := float(w["t"]) / float(w["for"])
		var wide := FONT.get_string_size(w["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, TALL_WORD).x
		var at := ((w["at"] as Vector2) + Vector2(-wide / 2.0, -9.0 * (1.0 - pow(1.0 - k, 2.0)))).round()
		var c: Color = w["color"]
		c.a = clampf((1.0 - k) * 2.5, 0.0, 1.0)
		for o: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			draw_string(FONT, at + o, w["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, TALL_WORD, Color(0.05, 0.03, 0.03, c.a * 0.9))
		draw_string(FONT, at, w["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, TALL_WORD, c)
	_draw_title()


func _draw_tags() -> void:
	for t: Array in tags:
		var at := foot(t[0])
		for a: Actor in actors.values():
			if a.seat == mine and a.at.distance_to(at) < 2.0:
				var n := (t[1] as Array).size()
				var y := maxf(at.y - _tall(a) - 14.0, 1.0) + roundf(sin(_t * 4.0) * 1.0)
				for i in n:
					FigurineArt.emblem(self, t[1][i], Vector2(roundf(at.x - n * 6.5 + i * 13.0), y))


## A bonus has come together: rings under those who make it up, and its name.
func cheer(cells: Array[Vector2i], words: String, c: Color) -> void:
	for cell in cells:
		_marks.append({"kind": "ring", "at": foot(cell), "t": 0.0, "for": 0.7, "size": 20.0, "color": c})
		_marks.append({"kind": "burst", "at": foot(cell) + Vector2(0, -8), "t": 0.0, "for": 0.6, "size": 13.0, "color": c.lightened(0.3)})
	var half := FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, TALL_WORD).x / 2.0 + 14.0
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
	var seats := {} # tile -> whose place it is
	if rules.is_big() and awake <= 0.0:
		for i in rules.teams.size():
			for y in rules.deploy_rows:
				for x in rules.width():
					seats[ConquestDeployment.on_board(Vector2i(x, y), i, rules)] = i
	var inks := palette(rules, mine)
	draw_style_box(_rim, Rect2(Vector2.ZERO, size))
	for y in rules.board.y:
		for x in rules.board.x:
			var seen := Vector2i(x, y)
			var c := turn(seen)
			var at := Rect2(corner(c) + _nudge, HEX)
			var tone := posmod(x - (y - (y & 1)) / 2 - y, 3) # no two alike side by side
			draw_texture_rect_region(_tiles, at, Rect2(Vector2((x * 3 + y * 5) & 3, tone) * HEX, HEX))
			if rules.is_big():
				if awake <= 0.0:
					_tint(at, Color(inks[seats[c]], 0.2) if seats.has(c) else Color(0, 0, 0, 0.3), 1)
					if seats.get(c, -1) == mine: # (his own: with a bright edge)
						_tint(at, Color(0.35, 0.65, 1.0, 0.18), 1)
						_tint(at, Color(MINE, 0.75), 0)
			elif awake <= 0.0:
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
	if cover <= 0.0 or rules.is_big(): # (more than two: their places lie dark till all are ready)
		return
	var up := _cloth.get_size().y * (1.0 - cover) # it is drawn away over the top edge
	var h := _cloth.get_size().y - up
	draw_texture_rect_region(_cloth, Rect2(RIM, RIM, board_size().x, h), Rect2(0, up, _cloth.get_size().x, h))


func _draw_actor(a: Actor) -> void:
	if a.states.has(&"under"):
		return
	var at := a.at.round()
	if a.leap > 0.0:
		at.y -= roundf(sin(a.way * PI) * 14.0)
	var fade := 1.0 if a.fallen < 1.2 else clampf(1.8 - a.fallen, 0.0 if a.used or a.copy else 0.35, 1.0)
	if awake > 0.0 and a.fallen < 0.0: # whose he is: a ring at his feet
		var c := _ink_of(a)
		draw_set_transform(a.at.round() + Vector2(0, -1), 0.0, Vector2(1.0, 0.5))
		draw_circle(Vector2.ZERO, 11.0, Color(0, 0, 0, 0.35))
		draw_arc(Vector2.ZERO, 11.0, 0, TAU, 20, Color(c, 0.9 * awake), 1.5 if a.id != pointed else 3.0)
	draw_set_transform(at, 0.0, Vector2(-1.0 if a.left else 1.0, 1.0))
	var box := Rect2(-STAND, FRAME)
	if awake < 1.0:
		var there := 1.0 - maxf(awake * 2.0 - 1.0, 0.0)
		draw_texture_rect_region(picture(a.data.id, true), box, Rect2(Vector2(0.0 if _own(a.side) else FRAME.x, 0), FRAME), Color(1, 1, 1, there))
		draw_texture_rect_region(cloth(a.data.id), box, Rect2(Vector2(CARVED * FRAME.x, 0), FRAME), Color(paint_of(a), there))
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
		elif a.states.has(&"undying"):
			tint = Color(1.5 + 0.4 * sin(_t * 12.0), 0.6, 0.55, fade)
		elif a.states.has(&"chill"):
			tint = Color(0.75, 0.95, 1.25, fade)
		elif a.states.has(&"poison") or a.states.has(&"plague"):
			tint = Color(0.85, 1.12, 0.72, fade)
		if a.states.has(&"hidden"):
			tint.a *= 0.22
		if a.copy: # glass
			tint = Color(tint.r * 0.75, tint.g * 1.0, tint.b * 1.5, tint.a * (0.62 + 0.14 * sin(_t * 9.0)))
		if a.states.has(&"fury") or a.states.has(&"haste") and a.states.has(&"might"):
			tint.r *= 1.25
		var h := FRAME.y * minf(awake * 1.6, 1.0) # the life rises from the feet
		var where := Rect2(box.position + Vector2(0, FRAME.y - h), Vector2(FRAME.x, h))
		var from := Rect2((int(clip[0]) + n) * FRAME.x, FRAME.y - h, FRAME.x, h)
		draw_texture_rect_region(picture(a.data.id), where, from, tint)
		draw_texture_rect_region(cloth(a.data.id), where, from, tint * paint_of(a))
	draw_set_transform(Vector2.ZERO)
	if a.fallen >= 0.0:
		return
	if a.states.has(&"freeze"): # ice up to his belt
		for i in 5:
			var x := -10.0 + i * 5.0
			var tall_ := 7.0 + (i * 7) % 5
			draw_colored_polygon(PackedVector2Array([a.at + Vector2(x - 3, 2), a.at + Vector2(x, 2 - tall_), a.at + Vector2(x + 3, 2)]), Color(0.72, 0.93, 1.0, 0.75))
	if a.states.has(&"ward"): # light round him
		draw_set_transform(a.at.round() + Vector2(0, -10), 0.0, Vector2(0.8, 1.0))
		draw_arc(Vector2.ZERO, 15.0, 0, TAU, 24, Color(1.0, 0.88, 0.5, 0.55 + 0.2 * sin(_t * 6.0)), 1.5)
		draw_set_transform(Vector2.ZERO)
	if a.states.has(&"runed"): # old signs go round him
		for k in 4:
			var w := _t * 2.0 + k * TAU / 4.0
			draw_rect(Rect2((a.at + Vector2(cos(w) * 12.0, -9.0 + sin(w) * 4.0)).round(), Vector2(2, 3)), Color("9fe8c4"))
	if a.states.has(&"bones"):
		for k in 3:
			draw_rect(Rect2((a.at + Vector2(-9 + k * 7, -13.0 + (k % 2) * 4)).round(), Vector2(5, 2)), Color("f0e8d0"))
	if a.states.has(&"ember"):
		draw_rect(Rect2((a.at + Vector2(-2, -13)).round(), Vector2(4, 4)), Color("ffd060") if fmod(_t, 0.4) < 0.2 else Color("f07830"))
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
	&"iron_hound": 17.0, &"called_doll": 24.0, &"woodland_spider": 16.0, &"giant_spider": 21.0, &"called_spider": 13.0, &"rootling": 20.0, &"bog_crawler": 14.0, &"grave_hound": 17.0, &"white_stag": 31.0, &"called_ballista": 20.0, &"the_bone_colossus": 31.0, &"the_nameless_colossus": 31.0, &"the_blackwood_wyrm": 32.0, &"royal_standard_bearer": 30.0}


func _tall(a: Actor) -> float:
	return TALL.get(a.data.id, 32.0 if a.data.role == FigurineData.Role.CAVALRY else 25.0)


## Health, the shield over it, ability energy below, and small signs for what he is under.
func _draw_bar(a: Actor) -> void:
	var at := (a.at + Vector2(-10, -_tall(a) - 3.0)).round()
	at.y = maxf(at.y, 9.0 if not a.states.is_empty() else 2.0)
	var energy := a.energy >= 0.0
	draw_rect(Rect2(at, Vector2(20, 6 if energy else 4)), Color("0c0908"))
	draw_rect(Rect2(at + Vector2(1, 1), Vector2(ceilf(18.0 * a.shown), 2)), Color("f3dfc0"))
	draw_rect(Rect2(at + Vector2(1, 1), Vector2(ceilf(18.0 * a.share), 2)), (Color("6fb4e0") if _own(a.side) else Color("d8523c")) if not rules.is_big() else _ink_of(a).lightened(0.08))
	if a.shield > 0.0:
		draw_rect(Rect2(at + Vector2(1, 1), Vector2(ceilf(18.0 * minf(a.shield * 2.0, 1.0)), 1)), Color("f4f0dc"))
	if energy:
		var full := a.energy >= 1.0
		draw_rect(Rect2(at + Vector2(1, 4), Vector2(floorf(18.0 * a.energy), 1)), Color("fff0b0") if full and fmod(_t, 0.4) < 0.2 else Color("e8b341"))
	var signs: Array[int] = []
	for list: Array[StringName] in [FIRST, SIGNS]:
		for state in list:
			if a.states.has(state) and signs.size() < 4 and not SIGNS.find(state) in signs:
				signs.append(SIGNS.find(state))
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
		"arms":
			FigurineArt.emblem(self, m["synergy"], (at - Vector2(6, k * 9.0)).round(), FigurineArt.Rim.GOLD, Color(1, 1, 1, minf((1.0 - k) * 2.5, 1.0)))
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
