class_name SpeechBubble
extends Node2D
## A pixel-art chat bubble over a character's head (a special skill's name: "SHIELD SLAM!"). Pops in
## with a little overshoot, holds, then rises and fades. Drawn in world pixels (Grenze Gotisch, a readable
## medieval hand, in capitals and small letters). SpeechBubble.say(parent, text) makes one; a new one replaces the old.
## Nobody disappears behind one: while a hunter stands behind it, it slides to the side he isn't on (`_slip`), and as long as it still
## covers him the paper is clear and the writing light (`see_through`).

const FONT := preload("res://assets/fonts/grenze_gotisch.woff2")
const FONT_SIZE := 12
const LEADING := 11
const PAPER := Color("f4e7c6")
const PAPER_SHADE := Color("d9c69a")
const INK := Color("2a1a12")
const TEXT := Color("8a2a14")
const GOLD := Color("e8b341")

const LINE := 150.0 ## px; longer goes on more lines
## Little pictures, a letter a pixel (COLORS).
const EMOTES := {
	"p_danger": ["...RRRRR...", "..RRRRRRR..", ".RRRRRRRRR.", ".RKKRRRKKR.", ".RKKRRRKKR.", ".RRRRKRRRR.", "..RRRRRRR..", "...RRRRR...", "...R.R.R...", "...R.R.R...", "..........."],
	"p_attack": ["C.........C", "CC.......CC", ".CC.....CC.", "..CC...CC..", "...CC.CC...", "....CCC....", "...CC.CC...", "FFCC...CCFF", ".FF.....FF.", "FFFF...FFFF", "F..F...F..F"],
	"p_onway": ["..UUUU.....", "..UUUU.....", "..UUUU.....", "..UUUU.....", "..UUUUU....", "..UUUUUUU..", "..UUUUUUUUU", "..UUUUUUUUU", "...........", "..UU.UUUUUU", "..........."],
	"p_gather": ["CC.........", "CCGGGGGGGG.", "CCGGGGGGG..", "CCGGGGGG...", "CCGGGGGGG..", "CCGGGGGGGG.", "CC.........", "CC.........", "CC.........", "CC.........", "CC........."],
	"p_help": ["....FFF....", "...FFFFF...", "..FFFFFFF..", "..FFFFFFF..", "..FFFFFFF..", "..FFFFFFF..", ".FFFFFFFFF.", "FFFFFFFFFFF", "...........", "....FFF....", ".....F....."],
	"p_retreat": ["...........", "...V.......", "..VV.......", ".VVVVVVVV..", "VVVVVVVVVV.", ".VVVVVVVVVV", "..VV.....VV", "...V.....VV", ".........VV", "....VVVVVV.", "....VVVVV.."],
	"p_question": ["...YYYYY...", "..YYYYYYY..", "..YY...YY..", ".......YY..", "......YYY..", ".....YYY...", "....YYY....", "....YY.....", "...........", "....YY.....", "....YY....."],
	"p_look": ["...........", "...CCCCC...", ".CCC...CCC.", "CC..CCC..CC", "C..CCKCC..C", "CC..CCC..CC", ".CCC...CCC.", "...CCCCC...", "...........", "...........", "..........."],
	"laugh": ["..YYYYY..", ".YYYYYYY.", "YYKYYYKYY", "YKYKYKYKY", "YYYYYYYYY", "YKKKKKKKY", "YYKRRRKYY", ".YYKKKYY.", "..YYYYY.."],
	"anger": ["..R...R..", "..R...R..", "RRR...RRR", ".........", ".........", "RRR...RRR", "..R...R..", "..R...R.."],
	"dots": [".........", ".........", ".........", "KK.KK.KK.", "KK.KK.KK.", "........."],
	"zzz": ["BBBBB....", "...B.....", "..B......", ".B...BBBB", "BBBBB..B.", "......B..", ".....BBBB"],
	"sweat": ["...B.....", "...B.....", "..BBB....", ".BBBBB...", ".BWBBB...", ".BBBBB...", "..BBB...."],
	"note": ["...KKKKK.", "...K...K.", "...K...K.", "...K...K.", ".KKK.KKK.", "KKKKKKKK.", ".KK..KK.."],
	"mug": ["..WWWWW..", ".WWWWWWW.", ".OYYYYOOO", ".OYOYYO.O", ".OYOYYO.O", ".OYYYYOOO", ".OOOOOO.."],
	"heart": [".RR...RR.", "RWRR.RRRR", "RRRRRRRRR", "RRRRRRRRR", ".RRRRRRR.", "..RRRRR..", "...RRR...", "....R...."],
	"broken": [".KK...KK.", "KKKK..KKK", "KKKK.KKKK", "KKKKK.KKK", ".KKK.KKK.", "..KKK.K..", "...K.K...", "....K...."],
	"hello": [".S.S.S...", ".S.S.S.S.", ".S.S.S.S.", ".SSSSSSS.", "SSSSSSSS.", "SSSSSSSS.", ".SSSSSS..", "..RRRR...", "..RRRR..."],
	"sad": ["..YYYYY..", ".YYYYYYY.", "YYKYYYKYY", "YYKYYYKYY", "YYBYYYYYY", "YYBKKKYYY", "YYKYYYKYY", ".YYYYYYY.", "..YYYYY.."],
	"question": ["..BBBBB..", ".BB...BB.", "......BB.", "....BBB..", "....BB...", ".........", "....BB...", "....BB..."],
	"help": ["...RRR...", "...RRR...", "...RRR...", "...RRR...", "....R....", ".........", "...RRR...", "...RRR..."],
	"coin": ["..OOOOO..", ".OYYYYYO.", "OYYOOYYYO", "OYYOYYYYO", "OYYOOYYYO", ".OYYYYYO.", "..OOOOO.."],
}
const COLORS := {"Y": Color("f2c14a"), "K": Color("2a1a12"), "R": Color("c23a28"), "B": Color("4a7fa8"), "W": Color("fffaf0"), "O": Color("a8641e"), "S": Color("c98a55"),
	"C": Color("e8d8b0"), "F": Color("f0913c"), "G": Color("6fbf5a"), "U": Color("5fb4e8"), "V": Color("b79ae0")}

var text: String = ""
var emote: String = ""
var _lines: PackedStringArray = PackedStringArray()
var hold: float = 1.1
var lean: float = 0.0 ## -1: it hangs over to the left of its tail, 1: to the right (two who talk face to face)
var see_through: float = 0.0 ## 0 paper .. 1 clear
var _slip: float = 0.0 # as `lean`, to let somebody behind it be seen
var _t: float = 0.0
var _size: Vector2i


## Shows `text` over `parent` (a character), `height` px above its feet.
static func say(parent: Node2D, text: String, height: float = 38.0, hold_seconds: float = 1.1, emote_: String = "") -> SpeechBubble:
	for c in parent.get_children():
		if c is SpeechBubble:
			c.name = "Said"
			c.queue_free()
	var b := SpeechBubble.new()
	b.text = text
	b.emote = emote_
	b.hold = hold_seconds
	b.position = Vector2(0, -height)
	b.z_index = 50
	b.z_as_relative = false
	b.name = "SpeechBubble"
	parent.add_child(b)
	if parent.has_meta(&"figure"): # one of the townsfolk: aloud
		Gibberish.speak(parent, text, hold_seconds + 0.5, emote_)
	return b


func _ready() -> void:
	_lines = fold(text)
	var w := 0
	for l in _lines:
		w = maxi(w, ceili(_width(l)))
	if EMOTES.has(emote):
		w += 9 + (4 if text != "" else 0)
	_size = Vector2i(w + 10, 15 + LEADING * maxi(_lines.size() - 1, 0))
	scale = Vector2.ZERO
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	_t += delta
	var home := get_tree().get_first_node_in_group(&"home") as Home
	visible = home == null or not home.is_hidden((get_parent() as Node2D).global_position) # (not through a roof)
	var pop := 0.14
	if _t < pop: # pop in with a small overshoot
		var k := _t / pop
		var s := 1.0 + 0.25 * sin(k * PI)
		scale = Vector2.ONE * minf(k * 1.25, 1.0) * s
	elif _t < pop + 0.08:
		scale = Vector2.ONE
	var out_start := pop + hold
	if _t > out_start: # drift up and fade
		var k := (_t - out_start) / 0.35
		modulate.a = 1.0 - k
		position.y -= delta * 14.0
		if k >= 1.0:
			queue_free()
	var behind := _behind(0.0) if lean == 0.0 else null
	var aside := 0.0
	if behind:
		aside = signf(_slip) if _slip != 0.0 else (-1.0 if behind.body_position().x > global_position.x else 1.0)
	_slip = move_toward(_slip, aside, delta * 7.0)
	see_through = move_toward(see_through, 1.0 if _behind(_slip) else 0.0, delta * 6.0)
	queue_redraw()


## The hunter it would cover if it hung so far over, null: nobody.
func _behind(slip: float) -> Player:
	var r := Rect2(global_position + Vector2(_left(slip), -_size.y), _size)
	for p: Player in Coop.players(get_tree()):
		if p != get_parent() and p.is_visible_in_tree() and r.intersects(Rect2(p.body_position() + Vector2(-8, -28), Vector2(16, 30))):
			return p
	return null


func _left(slip: float) -> int:
	return -_size.x / 2 + roundi((lean + slip) * (_size.x / 2 - 7))


func _draw() -> void:
	var w := _size.x
	var h := _size.y
	var x0 := _left(_slip)
	var y0 := -h
	var ink := Color(INK, 1.0 - see_through * 0.6)
	var paper := Color(PAPER.lerp(INK, see_through), 1.0 - see_through * 0.8)
	# Body: a rounded box (1 px corners cut), dark ink outline, paper fill with a shaded bottom row.
	var r := Rect2i(x0, y0, w, h)
	_frame(r, ink)
	_box(r.grow(-1), paper)
	if see_through < 0.5:
		draw_rect(Rect2(x0 + 1, y0 + h - 2, w - 2, 1), PAPER_SHADE)
	# Tail, pointing down to the speaker.
	for i in 3:
		draw_rect(Rect2(-2 + i, y0 + h - 1 + i, 4 - 2 * i, 1), paper if i < 2 else ink)
		draw_rect(Rect2(-3 + i, y0 + h - 1 + i, 1, 1), ink)
		draw_rect(Rect2(2 - i, y0 + h - 1 + i, 1, 1), ink)
	# Gold sparks at the corners on the pop.
	if _t < 0.45:
		var a := 1.0 - _t / 0.45
		for p: Vector2 in [Vector2(x0 - 2, y0 - 2), Vector2(x0 + w + 1, y0 - 2), Vector2(x0 + w + 1, y0 + h - 1)]:
			draw_rect(Rect2(p, Vector2(1, 1)), Color(GOLD, a))
			draw_rect(Rect2(p + Vector2(-1, 0), Vector2(3, 1)), Color(GOLD, a * 0.5))
			draw_rect(Rect2(p + Vector2(0, -1), Vector2(1, 3)), Color(GOLD, a * 0.5))
	# The text, with a one-pixel drop shadow.
	for i in _lines.size():
		var base := Vector2(x0 + 5, y0 + 11 + LEADING * i)
		if see_through > 0.0: # (light, with a dark edge, so that it can be read on whatever is behind)
			for o: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
				draw_string(FONT, base + o * 0.7, _lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color(INK, see_through * 0.75))
		draw_string(FONT, base, _lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, TEXT.lerp(Color("fff0cc"), see_through))
	if EMOTES.has(emote):
		var bob := roundf(sin(_t * 9.0)) if text == "" and _t < 1.6 else 0.0 # alone it hops a little
		picture(self, emote, Vector2(x0 + w - 14, y0 + (h - (EMOTES[emote] as Array).size()) / 2 + bob))


## Draws one of the little pictures on `ci`, its corner at `at`.
static func picture(ci: CanvasItem, which: String, at: Vector2, faint: float = 1.0) -> void:
	var rows: Array = EMOTES[which]
	for y in rows.size():
		for x in String(rows[y]).length():
			var c: String = rows[y][x]
			if COLORS.has(c):
				ci.draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), Color(COLORS[c], faint))


func _width(line: String) -> float:
	return FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x


## As few lines as it takes, of about the same length.
static func fold(words: String, most: float = LINE) -> PackedStringArray:
	if words == "":
		return PackedStringArray()
	var whole := FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	var wide := whole / ceilf(whole / most) + 14.0
	var out := PackedStringArray()
	var line := ""
	for word in words.split(" "):
		var longer := word if line == "" else line + " " + word
		if line != "" and FONT.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x > minf(wide, most + 6.0):
			out.append(line)
			line = word
		else:
			line = longer
	out.append(line)
	return out


## Only the outline, so that the paper inside can be clear.
func _frame(r: Rect2i, c: Color) -> void:
	draw_rect(Rect2(r.position.x + 1, r.position.y, r.size.x - 2, 1), c)
	draw_rect(Rect2(r.position.x + 1, r.end.y - 1, r.size.x - 2, 1), c)
	draw_rect(Rect2(r.position.x, r.position.y + 1, 1, r.size.y - 2), c)
	draw_rect(Rect2(r.end.x - 1, r.position.y + 1, 1, r.size.y - 2), c)
	for x: int in [r.position.x + 1, r.end.x - 2]: # the cut corners
		for y: int in [r.position.y + 1, r.end.y - 2]:
			draw_rect(Rect2(x, y, 1, 1), c)


func _box(r: Rect2i, c: Color) -> void:
	draw_rect(Rect2(r.position.x + 1, r.position.y, r.size.x - 2, r.size.y), c)
	draw_rect(Rect2(r.position.x, r.position.y + 1, r.size.x, r.size.y - 2), c)
