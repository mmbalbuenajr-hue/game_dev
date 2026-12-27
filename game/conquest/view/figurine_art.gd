class_name FigurineArt
extends RefCounted
## The figurines' pictures and colours for every screen of Crown & Conquest, loaded once.

const ART := "res://assets/art/conquest/"
const FRAME := Vector2(60, 40)
const HAND := preload("res://assets/fonts/grenze_gotisch.woff2")
const RARITY: Array[Color] = [Color("c08d58"), Color("e6d6b6"), Color("cf8f5c"), Color("b9cbe0"), Color("f2c65a"), Color("74dfb6")]
const INK := Color("2c1a10")
const INK_SOFT := Color("6a4e36")
const INK_RED := Color("8c2a22")
const INK_GREEN := Color("41602c")
const STAT_WORDS := {&"magic": "magic armor", &"speed": "hit speed", &"move": "walking speed", &"crit": "lucky hits", &"steady": "less stun and poison", &"regen": "health a second", &"craft": "stronger poison, roots and ice",
	&"focus": "damage together with a friend", &"surround": "damage for each friend beside the enemy", &"leech": "of the damage comes back as health", &"energy": "energy at the start"}

## The columns of emblems.png (tools/make_conquest_art.py ARMS).
const EMBLEMS: Array[StringName] = [&"kingdom", &"wildfolk", &"goblinkin", &"undead", &"woodland", &"forsaken", &"elemental", &"ancient", &"guardian", &"warrior", &"archer", &"assassin", &"cavalry", &"spearman", &"support", &"healer",
	&"controller", &"summoner", &"commander", &"monster", &"shield_wall", &"bow_line", &"bodyguard", &"wedge", &"free_company", &"alliance"]
const EMBLEM := Vector2(13, 14)
const METAL: Array[Color] = [Color("8d8478"), Color("8d8478"), Color("d08a50"), Color("d4e0ee"), Color("fbd060")] ## the rims' colours
enum Rim { NONE, IRON, BRONZE, SILVER, GOLD }

static var _art: Dictionary = {}


static func tex(file: String) -> Texture2D:
	if not _art.has(file):
		_art[file] = load(ART + file + ".png")
	return _art[file]


## The figurine as it stands in the box, in a frame of 60 x 40 (times `big`) at `at`. `dark`: not owned.
static func carved(ci: CanvasItem, id: StringName, at: Vector2, big: float = 1.0, c: Color = Color.WHITE) -> void:
	ci.draw_texture_rect_region(tex(String(id) + "_carved"), Rect2(at, FRAME * big), Rect2(Vector2.ZERO, FRAME), c)


## A bonus's coat of arms.
static func emblem(ci: CanvasItem, s: FigurineSynergy, at: Vector2, rim: Rim = Rim.NONE, c: Color = Color.WHITE) -> void:
	ci.draw_texture_rect_region(tex("emblems"), Rect2(at, EMBLEM), Rect2(Vector2(EMBLEMS.find(s.id) * EMBLEM.x, rim * EMBLEM.y), EMBLEM), c)


## Its rim for the step reached: iron none, then bronze, silver, gold; the last step is always gold.
static func rim_of(s: FigurineSynergy, step: int) -> Rim:
	if step < 0:
		return Rim.IRON
	return Rim.GOLD if step >= s.steps.size() - 1 else (Rim.BRONZE + step) as Rim


## One mark for each figurine it takes, a gap where a step is full: how far it is, without reading. Ends at `right`. `more`: marks that
## what he holds would add.
static func pips(ci: CanvasItem, s: FigurineSynergy, n: int, more: int, right: Vector2, on: Color, off: Color, blink: float = 1.0) -> void:
	var most := s.steps[-1]
	var x := right.x - most * 6.0 - (s.steps.size() - 1) * 3.0 + 1.0
	for i in most:
		var r := Rect2(x, right.y, 5, 8)
		ci.draw_rect(r, Color(0, 0, 0, 0.6))
		ci.draw_rect(r.grow(-1), on if i < n else (Color(on.lightened(0.4), blink) if i < n + more else off))
		x += 6.0
		if i + 1 in s.steps:
			x += 3.0


## Alive: `clip` &"idle", &"walk", &"strike", &"work"; `t` s.
static func alive(ci: CanvasItem, id: StringName, at: Vector2, big: float, clip: StringName, t: float, c: Color = Color.WHITE) -> void:
	var k: Array = ConquestBoardView.CLIPS[clip]
	ci.draw_texture_rect_region(tex(String(id)), Rect2(at, FRAME * big), Rect2((int(k[0]) + int(t * float(k[2])) % int(k[1])) * FRAME.x, 0, FRAME.x, FRAME.y), c)


## Words written by hand (Grenze Gotisch).
static func write(ci: CanvasItem, t: String, at: Vector2, tall: int, c: Color) -> void:
	ci.draw_string(HAND, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, c)


## The same with a dark line round it, for small numbers over a picture.
static func lined(ci: CanvasItem, t: String, at: Vector2, tall: int, c: Color) -> void:
	for o: Vector2 in [Vector2(0.8, 0), Vector2(-0.8, 0), Vector2(0, 0.8), Vector2(0, -0.8)]:
		write(ci, t, at + o, tall, Color(0.08, 0.05, 0.03, 0.85))
	write(ci, t, at, tall, c)


static func wide(t: String, tall: int) -> float:
	return HAND.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x


static func write_mid(ci: CanvasItem, t: String, at: Vector2, tall: int, c: Color) -> void:
	write(ci, t, at - Vector2(wide(t, tall) / 2.0, 0), tall, c)


## Wrapped; returns the baseline under it.
static func passage(ci: CanvasItem, t: String, at: Vector2, width: float, tall: int, c: Color, step: float = 0.0) -> float:
	var line := ""
	var y := at.y
	var down := step if step > 0.0 else tall * 0.95
	for word in t.split(" ", false):
		var longer := word if line == "" else line + " " + word
		if wide(longer, tall) > width and line != "":
			write(ci, line, Vector2(at.x, y), tall, c)
			y += down
			line = word
		else:
			line = longer
	if line != "":
		write(ci, line, Vector2(at.x, y), tall, c)
		y += down
	return y


## A small gem in the rarity's colour.
static func gem(ci: CanvasItem, at: Vector2, rarity: int, on: bool = true) -> void:
	var c := RARITY[rarity] if on else Color(0.35, 0.28, 0.22, 0.6)
	ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -4), at + Vector2(4, 0), at + Vector2(0, 4), at + Vector2(-4, 0)]), Color("1c110b"))
	ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -3), at + Vector2(3, 0), at + Vector2(0, 3), at + Vector2(-3, 0)]), c)
	ci.draw_rect(Rect2(at + Vector2(-1, -2), Vector2(1, 1)), c.lightened(0.5))


## The same in few words, for the small card beside the board.
const SHORT := {&"damage": "damage", &"health": "health", &"magic": "magic armor", &"speed": "hit speed", &"move": "walk", &"crit": "luck", &"steady": "less stun", &"regen": "health/s", &"craft": "poison, ice", &"focus": "team damage",
	&"surround": "gang damage", &"leech": "blows heal", &"energy": "energy"}


static func bonus_words(b: Dictionary, short: bool = false) -> String:
	var parts: Array[String] = []
	for k: Variant in b:
		var v := float(b[k])
		parts.append("%s%s%s %s" % ["+" if v > 0 else "", str(snappedf(v, 0.1)).trim_suffix(".0"), "" if String(k) in ["armor", "magic", "energy"] else "%", (SHORT if short else STAT_WORDS).get(StringName(k), String(k))])
	return ", ".join(parts)


## Whom a bonus is about: Kingdom, Archers. Its own name (FigurineSynergy.display_name) is what they do together.
static func kin(s: FigurineSynergy) -> String:
	match s.kind:
		FigurineSynergy.Kind.FACTION:
			return FigurineData.FACTIONS.get(s.key, s.display_name)
		FigurineSynergy.Kind.ROLE:
			var name_ := String(s.key).capitalize()
			return name_ if s.key == &"cavalry" else ("Spearmen" if s.key == &"spearman" else name_ + "s")
	return s.display_name


## What a step of a bonus does.
static func step_words(s: FigurineSynergy, i: int) -> String:
	return s.step_words[i] if i < s.step_words.size() else bonus_words(s.bonuses[i])


## His numbers, for a card: [[name, value], ...].
static func facts(d: FigurineData) -> Array:
	var n := func(x: float) -> String: return str(snappedf(x, 0.1)).trim_suffix(".0")
	return [["Health", n.call(d.health)], ["Damage", n.call(d.damage)], ["Armor", n.call(d.armor)], ["Hits a second", n.call(d.attack_speed)], ["Magic armor", n.call(d.magic_resist)], ["Lucky hits", "%d%%" % roundi(d.crit_chance * 100)],
		["Walks", n.call(d.move_speed)], ["Reach", str(d.attack_range)], ["Energy", str(roundi(d.energy_max)) if d.uses_energy() else "-"]]


const GOES_FOR: Array[String] = ["", "whoever is near", "the weak ones he can reach", "the strongest", "the weak ones at the back", "where many stand", "riders and monsters", "leaders", "whoever attacks his weak friends"]


static func goes_for(d: FigurineData) -> String:
	var u := ConquestUnit.new()
	u.data = d
	return GOES_FOR[ConquestBrain.rule_of(u)]
