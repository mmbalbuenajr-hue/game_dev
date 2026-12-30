class_name ComboPage
extends MenuPage
## Skills: the moves of the weapon he carries (its WeaponClass). Left, the plain attacks with their clicks, then its skills with
## their keys (the action bar in combat stance); right, the chosen one: what it does, and its numbers.

const LIST_W := 158.0
const ROW_H := 17.0
const EFFECTS := {&"bleeding": "BLEED", &"armor_break": "ARMOR BREAK", &"stun": "STUN", &"slowed": "SLOW", &"vulnerable": "EXPOSE"}

var selected: int = 0
## [sequence of letters, its last attack, is it a skill]
var _moves: Array = []
var _class: WeaponClass


func title() -> String:
	return "SKILLS"


func icon() -> String:
	return "combos"


func hint() -> String:
	return "Press R to draw your weapons, then the number of a skill." if _class else "Equip a sword to see its moves."


func keys() -> Array:
	return [["W", ""], ["S", "CHOOSE"]]


func opened() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	_class = player.weapon_class() if player else null
	_moves.clear()
	selected = 0
	if _class == null:
		return
	for input: StringName in [&"light", &"heavy"]:
		for i in 2:
			_moves.append([_class.letter(input).repeat(i + 1), _class.attack_for(input, i), false])
	for sequence in _class.skills:
		_moves.append([sequence, ComboTracker.finisher(_class, player.equipment.get_item(ItemData.Slot.PRIMARY), sequence), true])


func act(what: StringName) -> bool:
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
	heading("ATTACKS", Vector2(14, y), LIST_W)
	y += 6
	for i in _moves.size():
		if i == 4:
			y += 16
			heading("SKILLS", Vector2(14, y), LIST_W)
			y += 6
		var r := Rect2(14, y, LIST_W, ROW_H)
		add_row(r)
		var on := i == selected
		if on:
			lit_bar(r)
		var attack := _moves[i][1] as AttackData
		if _moves[i][2]:
			RoundButton.badge(self, get_theme_default_font(), r.position + Vector2(8, 4), str(i - 3))
			_picture(_moves[i][0], Rect2(r.position + Vector2(24, 1), Vector2(15, 15)))
		else:
			_clicks(_moves[i][0], r.position + Vector2(5, 3), attack != null)
		var x := r.position.x + 46
		if attack:
			text(attack.display_name.to_upper(), Vector2(x, y + 11), LIT if on else (GOLD if _moves[i][2] else CREAM))
		else:
			draw_texture(art("icon_lock"), Vector2(x, y + 4))
			text("LOCKED", Vector2(x + 11, y + 11), DIM if on else FAINT)
		y += ROW_H
	_draw_move(_moves[selected], Rect2(LIST_W + 30, 12, size.x - LIST_W - 44, size.y - 24))


## A sequence as mouse buttons.
func _clicks(sequence: String, at: Vector2, known: bool = true) -> void:
	for i in sequence.length():
		draw_texture(art("icon_lmb" if sequence[i] == "L" else "icon_rmb"), at + Vector2(i * 12, 0),
			Color.WHITE if known else Color(0.55, 0.55, 0.55))


## A skill's picture, for the element in his sword.
func _picture(sequence: String, r: Rect2) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	draw_texture_rect_region(Hotbar.SKILLS, r, Hotbar.picture_of(sequence, Elements.of_item(player.equipment.get_item(ItemData.Slot.PRIMARY))))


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
	var step_w := w / 3.0
	if move[2]:
		draw_rect(Rect2(x - 1, y - 1, 42, 42), GOLD)
		_picture(sequence, Rect2(x, y, 40, 40))
		text("KEY", Vector2(x + 52, y + 14), DIM)
		RoundButton.badge(self, get_theme_default_font(), Vector2(x + 90, y + 6), str(_class.skills.find(sequence) + 1))
		text("RESTS", Vector2(x + 52, y + 31), DIM)
		text("%s SECONDS" % _number(float(_class.skill_rests.get(sequence, 6.0))), Vector2(x + 90, y + 31), LIT)
	for i in (0 if move[2] else sequence.length()):
		var input: StringName = &"light" if sequence[i] == "L" else &"heavy"
		var attack := last if i == sequence.length() - 1 and last else _class.attack_for(input, i)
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
		text(attack.display_name.get_slice(" ", 1).to_upper() if not (final and last == null) else "?",
			at + Vector2(6, 32), CREAM if not final else GOLD)
	y += 56
	if last == null:
		paragraph("The third blow of this combo has no skill of its own yet. For now it lands as %s." \
			% _class.attack_for(&"light" if sequence.ends_with("L") else &"heavy", 2).display_name, Vector2(x, y), w, DIM)
		return
	y = paragraph(last.description, Vector2(x, y), w) + 8
	heading("STRENGTH", Vector2(x, y), w)
	y += 15
	var item := player.equipment.get_item(ItemData.Slot.SECONDARY if last.source == AttackData.Source.SECONDARY else ItemData.Slot.PRIMARY)
	var hits := last.hit_frames.size()
	var power := (item.base_damage if item else 0.0) * last.damage_scale
	var element: StringName = item.element if item else &"blunt"
	if not last.damage_split.is_empty():
		element = last.damage_split.keys()[0]
	var facts: Array = [["DAMAGE", "%s%s" % [_number(power), " X%d" % hits if hits > 1 else ""]],
		["STAGGER", _number(last.poise_damage * hits)], ["STAMINA", "NONE" if move[2] else _number(last.stamina_cost)], ["REACH", _number(last.reach)]]
	var effects := PackedStringArray()
	for effect in last.status_effects:
		effects.append(EFFECTS.get(effect.id, String(effect.id).to_upper()))
	if last.crowd_control != &"":
		effects.append(EFFECTS.get(last.crowd_control, String(last.crowd_control).to_upper()))
	for i in facts.size():
		var at := Vector2(x + (i % 2) * (w / 2.0), y + floorf(i / 2.0) * 15.0)
		text(facts[i][0], at, DIM)
		text_right(facts[i][1], at + Vector2(w / 2.0 - 14, 0), LIT)
		if i == 0 and ResourceLoader.exists(ART + "icon_%s.png" % element):
			draw_texture(art("icon_" + String(element)), at + Vector2(48, -9))
	y += 34
	text("EFFECT", Vector2(x, y), DIM)
	text(", ".join(effects) if not effects.is_empty() else "NONE", Vector2(x + 48, y), GOLD if not effects.is_empty() else FAINT)


static func _number(v: float) -> String:
	return str(roundi(v)) if absf(v - roundf(v)) < 0.05 else "%.1f" % v
