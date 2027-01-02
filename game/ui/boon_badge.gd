class_name BoonBadge
extends Control
## What is on him for a while (Player.boons: Iron Bulwark, Rallying Blade, Vengeance, Phantom Step): top left, under the clock and its buttons. A row for each: the skill's picture
## for the element it was made with, its name, the seconds left and a line that runs out. A new one swells for a moment, in its last seconds it blinks.
## Under them "Soaked", when his clothes are wet (Soaking): how wet, and how much slower he is for it.

const SKILL := {&"bulwark": "bulwark", &"rallied": "rally", &"vengeance": "guard", &"swift": "step",
	&"unyielding": "unyielding_stance", &"might": "focused_might", &"focus": "hunters_focus", &"trailwise": "trailwise", &"ward": "arcane_ward", &"spellweaver": "spellweavers_focus",
	&"iron_body": "iron_body", &"rhythm": "fighting_rhythm", &"elusive": "elusive_guard", &"assassin": "assassins_focus", &"braced": "brace_position", &"reach": "reach_discipline",
	&"berserk": "berserkers_resolve", &"temper": "battle_temper"}
const ROW := 29.0
const PIC := 26.0
const LINE := 62.0

var _player: Player
var _since: Dictionary = {} ## id -> s it has been there
var _wet: float = 0.0 ## 0 .. 1: "Soaked" is shown


func _ready() -> void:
	name = "BoonBadge"
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(9, 62)
	size = Vector2(PIC + LINE + 10.0, ROW * 5.0)


func shown() -> Array[StatusEffectData]:
	var out: Array[StatusEffectData] = []
	if _player and _player.boons:
		for b in _player.boons.active():
			if SKILL.has(b.id):
				out.append(b)
	return out


func _process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Player
	var list := shown()
	var there := {}
	for b in list:
		there[b.id] = float(_since.get(b.id, 0.0)) + delta
	var was := _wet
	_wet = move_toward(_wet, 1.0 if soaked() > (0.12 if _wet > 0.0 else 0.2) else 0.0, delta * 4.0)
	if there.is_empty() and _since.is_empty() and _wet <= 0.0 and was <= 0.0:
		return
	_since = there
	var under := get_parent().get_node_or_null(^"SeasonButtons") as Control
	if under:
		position = Vector2(9, under.position.y + under.size.y + 6.0).round()
	if Coop.active(): # under the other hunters' names
		position.y = maxf(position.y, 78.0 + 20.0 * Coop.me.others().size())
	queue_redraw()


## How wet he is, 0 .. 1.
func soaked() -> float:
	return _player.wading.soaking.amount if _player and _player.wading and not _player.is_knocked_out() else 0.0


func _draw_soaked(at: Vector2) -> void:
	var c := Color(1, 1, 1, _wet)
	for j in 12:
		draw_rect(Rect2(at + Vector2(PIC - 6.0 + j * (LINE + 6.0) / 12.0, 3.0), Vector2((LINE + 6.0) / 12.0, PIC - 6.0)), Color(0.035, 0.03, 0.026, 0.8 * (1.0 - j / 13.0) * _wet))
	draw_texture_rect(HudArt.tex("slot_skill"), Rect2(at, Vector2(26, 26)), false, c)
	for d: Array in [[Vector2(13, 14.5), 4.6], [Vector2(7.8, 10.5), 2.4], [Vector2(18.2, 9.5), 2.0]]: # three drops
		var mid: Vector2 = at + d[0]
		var r: float = d[1]
		for ink: Array in [[r + 0.9, Color(0.03, 0.05, 0.09, _wet)], [r, Color(0.36, 0.60, 0.80, _wet)]]:
			var w: float = ink[0]
			draw_circle(mid, w, ink[1])
			draw_colored_polygon(PackedVector2Array([mid + Vector2(-w * 0.86, -w * 0.5), mid + Vector2(0, -w * 2.15), mid + Vector2(w * 0.86, -w * 0.5)]), ink[1])
		draw_circle(mid + Vector2(-r * 0.32, r * 0.1), r * 0.30, Color(0.84, 0.95, 1.0, _wet))
	HudArt.words(self, at + Vector2(PIC + 2.0, 13.0), "Soaked", 10, Color("ecd9ae") * c)
	draw_rect(Rect2(at + Vector2(PIC + 2.0, 17.0), Vector2(LINE - 25.0, 3.0)), Color(0.0, 0.0, 0.0, 0.75 * _wet))
	draw_rect(Rect2(at + Vector2(PIC + 2.5, 17.5), Vector2((LINE - 26.0) * soaked(), 2.0)), Color(0.45, 0.70, 0.88, _wet))
	var slow := roundi((1.0 - _player.wading.soaking.speed_scale()) * 100.0) if _player and _player.wading else 0
	if slow > 0: # that much slower on foot
		HudArt.words(self, at + Vector2(PIC + LINE - 19.0, 21.5), "-%d%%" % slow, 10, Color(0.70, 0.86, 0.96, _wet))


func _draw() -> void:
	var list := shown()
	if _wet > 0.0:
		_draw_soaked(Vector2(0, ROW * list.size()))
	for i in list.size():
		var b := list[i]
		var left := _player.boons.time_left(b.id)
		var share := clampf(left / maxf(b.duration, 0.01), 0.0, 1.0)
		var at := Vector2(0, ROW * i)
		var swell := 1.0 + 0.28 * maxf(1.0 - float(_since.get(b.id, 1.0)) / 0.22, 0.0)
		var bright := 1.0 if left > 1.2 or fmod(left, 0.3) > 0.14 else 0.62
		var tone := BoonAura.COLORS.get(b.id if b.shows == &"" else b.shows, Color("ffcf6a")) as Color if b.look == &"" else (Elements.color(b.look) as Color).lightened(0.3)
		# its plate: dark, thinner toward the right
		for j in 12:
			draw_rect(Rect2(at + Vector2(PIC - 6.0 + j * (LINE + 6.0) / 12.0, 3.0), Vector2((LINE + 6.0) / 12.0, PIC - 6.0)), Color(0.035, 0.03, 0.026, 0.8 * (1.0 - j / 13.0)))
		var mid := at + Vector2(PIC, PIC) / 2.0
		draw_set_transform(mid, 0.0, Vector2.ONE * swell)
		draw_texture_rect(HudArt.tex("slot_skill"), Rect2(-13, -13, 26, 26), false)
		draw_texture_rect_region(Hotbar.sheet_of(SKILL[b.id]), Rect2(-10.2, -10.2, 20.4, 20.4), Hotbar.picture_of(SKILL[b.id], b.look), Color(1.15 * bright, 1.15 * bright, 1.15 * bright))
		draw_set_transform(Vector2.ZERO)
		HudArt.words(self, at + Vector2(PIC + 2.0, 13.0), b.display_name, 10, Color("ecd9ae") * Color(bright, bright, bright))
		var secs := str(ceili(left))
		draw_rect(Rect2(at + Vector2(PIC + 2.0, 17.0), Vector2(LINE - 14.0, 3.0)), Color(0.0, 0.0, 0.0, 0.75))
		draw_rect(Rect2(at + Vector2(PIC + 2.5, 17.5), Vector2((LINE - 15.0) * share, 2.0)), tone * Color(bright, bright, bright))
		HudArt.words(self, at + Vector2(PIC + LINE - 9.0, 21.5), secs, 10, tone.lightened(0.3))
