class_name ComboPage
extends MenuPage
## Skills: the moves of the weapon he carries (its WeaponClass). Left, the plain attacks with their clicks, then its skills with
## their keys (the action bar in combat stance); right, the chosen one: what it does, and its numbers. A / D: the other side of the page, all the rows of four
## clicks (WeaponClass.blows), what each click of them does and how it ends.

const LIST_W := 158.0
const ROW_H := 17.0
## What a boon changes, in few words (StatusEffectData.stats)
const BOONS := {&"damage_taken": "LESS HARM", &"stagger": "STEADIER", &"damage_dealt": "MORE HARM", &"poise_dealt": "MORE STAGGER", &"armor_pierce": "PAST ARMOR", &"speed": "FASTER",
	&"stamina_regen": "STAMINA", &"heal": "HEALS", &"heal_hit": "PER HIT", &"heal_struck": "WHEN HIT", &"next_blow": "NEXT BLOW", &"revenge_heal": "HEALS"}
const EFFECTS := {&"pinned": "SLOW", &"bleeding": "BLEED", &"armor_break": "ARMOR BREAK", &"stun": "STUN", &"slowed": "SLOW", &"vulnerable": "EXPOSE"}

var selected: int = 0
## [sequence of letters, its last attack, is it a skill]
var _moves: Array = []
var _class: WeaponClass
var rows_of_four: bool = false ## the other side


func title() -> String:
	return "SKILLS"


func icon() -> String:
	return "combos"


func hint() -> String:
	if _class == null:
		return "Equip a sword to see its moves."
	return "Click four times, one after another. What each blow does depends on the ones before it." if rows_of_four else "Press R to draw your weapons, then the key of a skill."


func keys() -> Array:
	return [["W", ""], ["S", "CHOOSE"], ["A", ""], ["D", "SKILLS" if rows_of_four else "COMBOS"]]


func opened() -> void:
	rows_of_four = false
	_list()


func _list() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	_class = player.weapon_class() if player else null
	_moves.clear()
	selected = 0
	if _class == null:
		return
	if rows_of_four:
		for n in 1 << _class.combo_length:
			var row := ""
			for i in _class.combo_length:
				row += "H" if n & (1 << (_class.combo_length - 1 - i)) else "L"
			_moves.append([row, _class.blow_for(row), false])
		return
	for input: StringName in [&"light", &"heavy"]:
		for i in 2:
			_moves.append([_class.letter(input).repeat(i + 1), _class.blow_for(_class.letter(input).repeat(i + 1)), false])
	for sequence in _class.skills:
		_moves.append([sequence, ComboTracker.finisher(_class, player.equipment.get_item(ItemData.Slot.PRIMARY), sequence), true])


func act(what: StringName) -> bool:
	if what in [&"left", &"right", &"accept"] and _class:
		rows_of_four = not rows_of_four
		_list()
		return true
	if _moves.is_empty() or (what != &"up" and what != &"down"):
		return false
	selected = posmod(selected + (1 if what == &"down" else -1), _moves.size())
	return true


func hover_row(i: int) -> void:
	selected = i


func moves() -> Array:
	return _moves


func _draw() -> void:
	_rows.clear()
	if _class == null:
		text_mid("NO WEAPON WITH COMBOS IN HAND", size / 2.0, DIM)
		return
	var y := 20.0
	var row := minf(ROW_H, floorf((size.y - 20.0 - 6.0 - (0.0 if rows_of_four else 22.0) - 8.0) / maxf(_moves.size(), 1.0))) # (ten skills have to fit)
	heading("FOUR BLOWS IN A ROW" if rows_of_four else "ATTACKS", Vector2(14, y), LIST_W)
	y += 6
	for i in _moves.size():
		if i == 4 and not rows_of_four:
			y += 16
			heading("SKILLS", Vector2(14, y), LIST_W)
			y += 6
		var r := Rect2(14, y, LIST_W, row)
		add_row(r)
		var on := i == selected
		if on:
			lit_bar(r)
		var attack := _moves[i][1] as AttackData
		if _moves[i][2]:
			RoundButton.badge(self, get_theme_default_font(), r.position + Vector2(8, 4), str((i - 3) % 10))
			_picture(_moves[i][0], Rect2(r.position + Vector2(24, 1), Vector2(row - 2, row - 2)))
		else:
			_clicks(_moves[i][0], r.position + Vector2(5, 3 if row > 15.0 else 1), attack != null)
		var x := r.position.x + (62 if rows_of_four else 46)
		if attack:
			text(attack.display_name.to_upper(), Vector2(x, y + row / 2.0 + 3.0), LIT if on else (GOLD if _moves[i][2] else CREAM))
		else:
			draw_texture(art("icon_lock"), Vector2(x, y + 4))
			text("LOCKED", Vector2(x + 11, y + 11), DIM if on else FAINT)
		y += row
	_draw_move(_moves[selected], Rect2(LIST_W + 30, 12, size.x - LIST_W - 44, size.y - 24))


## A sequence as mouse buttons.
func _clicks(sequence: String, at: Vector2, known: bool = true) -> void:
	for i in sequence.length():
		draw_texture(art("icon_lmb" if sequence[i] == "L" else "icon_rmb"), at + Vector2(i * 12, 0),
			Color.WHITE if known else Color(0.55, 0.55, 0.55))


## A skill's picture, for the element in his sword.
func _picture(sequence: String, r: Rect2) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	draw_texture_rect_region(Hotbar.sheet_of(sequence), r, Hotbar.picture_of(sequence, Elements.of_item(player.equipment.get_item(ItemData.Slot.PRIMARY))))


func _draw_move(move: Array, r: Rect2) -> void:
	plate(r)
	var sequence: String = move[0]
	var last := move[1] as AttackData
	var x := r.position.x + 12
	var w := r.size.x - 24
	var y := r.position.y + 18
	text((last.display_name if last else "NOT LEARNED YET").to_upper(), Vector2(x, y), LIT if last else DIM)
	text_right("SKILL" if move[2] else "ATTACK", Vector2(x + w, y), GOLD if last and move[2] else DIM)
	draw_rect(Rect2(x, y + 5, w, 1), LINE)
	# the clicks, one after another, with the weapon each uses
	y += 14
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var step_w := w / 4.0
	if move[2]:
		draw_rect(Rect2(x - 1, y - 1, 42, 42), GOLD)
		_picture(sequence, Rect2(x, y, 40, 40))
		text("KEY", Vector2(x + 52, y + 14), DIM)
		RoundButton.badge(self, get_theme_default_font(), Vector2(x + 90, y + 6), KeyMap.label(StringName("skill_%d" % (_class.skills.find(sequence) + 1))))
		text("RESTS", Vector2(x + 52, y + 31), DIM)
		text("%s SECONDS" % _number(float(_class.skill_rests.get(sequence, 6.0))), Vector2(x + 90, y + 31), LIT)
	for i in (0 if move[2] else sequence.length()):
		var input: StringName = &"light" if sequence[i] == "L" else &"heavy"
		var attack := last if i == sequence.length() - 1 and last else _class.blow_for(sequence.left(i + 1))
		var at := Vector2(x + step_w * i, y)
		var final := i == sequence.length() - 1 and bool(move[2])
		plate(Rect2(at, Vector2(step_w - 6, 38)), Color(0.12, 0.1, 0.08, 0.8), GOLD if final and last else LINE)
		draw_texture(art("icon_lmb" if sequence[i] == "L" else "icon_rmb"), at + Vector2(6, 7))
		var weapon := player.equipment.get_item(ItemData.Slot.SECONDARY if input == &"heavy" else ItemData.Slot.PRIMARY)
		if final and last == null:
			draw_texture(art("icon_lock"), at + Vector2(27, 9))
		elif weapon and weapon.icon:
			draw_texture(weapon.icon, at + Vector2(21, 5))
		if i > 0:
			text(">", at + Vector2(-6, 16), DIM)
		text(_short(attack.display_name) if not (final and last == null) else "?",
			at + Vector2(6, 32), CREAM if not final else GOLD)
	y += 56
	if last == null:
		paragraph("The third blow of this combo has no skill of its own yet. For now it lands as %s." \
			% _class.attack_for(&"light" if sequence.ends_with("L") else &"heavy", 2).display_name, Vector2(x, y), w, DIM)
		return
	y = paragraph(last.description, Vector2(x, y), w) + 8
	heading("STRENGTH", Vector2(x, y), w)
	y += 15
	var blow := last
	var boon := last.gives if last.gives else last.counter.gives if last.counter else null # (the Vengeful Guard gives it once a blow has met the shield)
	var item := player.equipment.get_item(ItemData.Slot.SECONDARY if blow.source == AttackData.Source.SECONDARY else ItemData.Slot.PRIMARY)
	var hits := maxi(blow.hit_frames.size(), 1) if blow.sweep.is_empty() else 1 # (a sweep goes by each of them once)
	var power := (item.base_damage if item else 0.0) * blow.damage_scale
	var element: StringName = item.element if item else &"blunt"
	if not blow.damage_split.is_empty():
		element = blow.damage_split.keys()[0]
	var facts: Array = [["DAMAGE", "%s%s" % [_number(power), " X%d" % hits if hits > 1 else ""]],
		["STAGGER", _number(blow.poise_damage * hits)], ["STAMINA", "NONE" if move[2] else _number(last.stamina_cost)], ["REACH", _number(blow.reach)]]
	if last.broken_scale > 0.0:
		facts.append(["GUARD BROKEN", _number((item.base_damage if item else 0.0) * last.broken_scale)])
	if last.damage_scale <= 0.0:
		facts = [["STAMINA", "NONE"]]
		if last.move_distance > 12.0:
			facts.append(["DISTANCE", "%s TILES" % _number(last.move_distance / 16.0)])
		if last.front_guard > 0.0:
			facts.append(["IN FRONT", "-%d%%" % roundi(last.front_guard * 100.0)])
	if boon:
		facts.append(["LASTS", "%s SECONDS" % _number(boon.duration)])
		for stat: StringName in BOONS:
			var much := float(boon.stats.get(stat, 0.0))
			if much != 0.0:
				facts.append([BOONS[stat], ("%d%%" % roundi(absf(much) * 100.0)) if absf(much) < 1.0 else _number(much)])
	var effects := PackedStringArray()
	for effect in blow.status_effects:
		effects.append(EFFECTS.get(effect.id, String(effect.id).to_upper()))
	if last.crowd_control != &"":
		effects.append(EFFECTS.get(last.crowd_control, String(last.crowd_control).to_upper()))
	for i in facts.size():
		var at := Vector2(x + (i % 2) * (w / 2.0), y + floorf(i / 2.0) * 15.0)
		text(facts[i][0], at, DIM)
		text_right(facts[i][1], at + Vector2(w / 2.0 - 14, 0), LIT)
		if i == 0 and last.damage_scale > 0.0 and ResourceLoader.exists(ART + "icon_%s.png" % element):
			draw_texture(art("icon_" + String(element)), at + Vector2(48, -9))
	y += 4.0 + 15.0 * ceilf(facts.size() / 2.0)
	if boon:
		return
	text("EFFECT", Vector2(x, y), DIM)
	text(", ".join(effects) if not effects.is_empty() else "NONE", Vector2(x + 48, y), GOLD if not effects.is_empty() else FAINT)


## The word of a blow's name that tells it from the others.
static func _short(blow: String) -> String:
	return blow.get_slice(" ", 0 if blow.get_slice(" ", 1) in ["Cut", "Thrust", "Lunge"] and not blow.begins_with("Heavy") else 1).to_upper()


static func _number(v: float) -> String:
	return str(roundi(v)) if absf(v - roundf(v)) < 0.05 else "%.1f" % v
