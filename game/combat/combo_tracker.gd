class_name ComboTracker
extends RefCounted
## The input sequence of the current combo for any weapon class (no fixed length or inputs): each
## attack adds its input's letter; the combo ends after combo_length attacks, or when combo_grace runs
## out after an attack finishes. The Player asks it which attack comes next.

var weapon_class: WeaponClass
var weapon: ItemData ## the primary weapon in hand: it may change finishers (ItemData.finishers)
## Letters so far, e.g. "LH".
var sequence: String = ""
var _grace: float = 0.0


func _init(wc: WeaponClass = null) -> void:
	weapon_class = wc


## The position (0-based) the next attack would take.
func next_position() -> int:
	return sequence.length()


## Records `input` and returns the attack to perform: the chain's attack at this position, or at the
## last position the finisher for the full sequence when one is made. `finisher` (out) is the full
## sequence when this is a finisher position, else "".
func advance(input: StringName) -> Dictionary:
	if weapon_class == null:
		return {"attack": null, "sequence": "", "finisher": ""}
	if sequence.length() >= weapon_class.combo_length:
		sequence = ""
	var pos := sequence.length()
	sequence += weapon_class.letter(input)
	var attack := weapon_class.blow_for(sequence)
	var last := ""
	if pos == weapon_class.combo_length - 1 and weapon_class.finish_by_clicks:
		last = sequence
		var made := finisher(weapon_class, weapon, sequence)
		if made:
			attack = made
	return {"attack": attack, "sequence": sequence, "finisher": last}


## The finisher for `sequence` with `item` in hand, or null (not made yet).
static func finisher(wc: WeaponClass, item: ItemData, sequence_: String) -> AttackData:
	var own := item.finishers.get(sequence_) as AttackData if item else null
	if own == null and item:
		own = wc.element_finishers.get("%s/%s" % [Elements.of_item(item), sequence_]) as AttackData
	return own if own else WeaponForms.of(wc.finisher_for(sequence_), Elements.of_item(item))


## The attack finished: the next input continues the combo for combo_grace seconds (or the combo is
## complete and the next starts fresh).
func attack_finished() -> void:
	_grace = weapon_class.combo_grace if weapon_class else 0.0
	if weapon_class and sequence.length() >= weapon_class.combo_length:
		sequence = ""


func tick(delta: float, attacking: bool) -> void:
	if attacking or sequence.is_empty():
		return
	_grace -= delta
	if _grace <= 0.0:
		sequence = ""


func reset() -> void:
	sequence = ""
	_grace = 0.0
