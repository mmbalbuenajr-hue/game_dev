class_name WeaponClass
extends Resource
## How a weapon class fights (designer-editable .tres in data/weapon_classes/): Sword & Shield now,
## seven more planned (docs/weapons.md). The Player reads it from the primary weapon (ItemData.weapon_class) and maps
## the combat inputs to it, so a new class only needs a new resource (and, where its rules differ, a
## ComboController / attack delivery of its own); nothing assumes three hits or two inputs.
##
## Inputs: action name -> input id. Sword & Shield: attack (LMB) -> light, attack_heavy (RMB) -> heavy;
## block (Shift) defends.
## Chains: `chains[input]` = the attacks for that input at combo positions 0, 1, 2... (the next
## position is taken from the length of the sequence so far, whatever inputs made it).
## Finishers: at position combo_length - 1 the attack is replaced by `finishers[sequence]` (e.g. "LHH"),
## if there is one; a missing entry means "not made yet": the standard attack plays and the Player
## still reports the finisher (finisher_started) so later work can hook it.

@export var id: StringName
@export var display_name: String = ""
## What it is good for, and what not, for the menu (easy English, one line each).
@export var identity: String = ""
@export var strengths: PackedStringArray = PackedStringArray()
@export var weaknesses: PackedStringArray = PackedStringArray()
## What it aims at beside the others, 1 to 5 (docs/weapons.md; words for the menu and a measure for testing, no rule reads them).
@export var aims: Dictionary = {&"damage": 3, &"speed": 3, &"defense": 3, &"mobility": 3, &"reach": 3, &"control": 3}
## Both hands are on it: no shield in the other (it stays on his back and gives him nothing meanwhile).
@export var two_handed: bool = false
## Clips of its own for what every hunter does on guard: {&"idle": &"great_idle", &"walk": .., &"back", &"left", &"right", &"raise", &"hold",
## &"hold_walk", &"hit_light", &"hit_heavy", &"dodge", &"draw"}. What isn't here is the Sword & Shield's (STANCE).
@export var clips: Dictionary = {}
@export var inputs: Dictionary = {&"attack": &"light", &"attack_heavy": &"heavy"}
## Letter used for each input in combo sequences ("L", "H").
@export var input_letters: Dictionary = {&"light": "L", &"heavy": "H"}
@export var chains: Dictionary = {}
## The plain blows by the whole sequence of clicks so far ({"L": .., "LH": .., "LHLL": AttackData}): what a click does depends on those before it.
## What isn't here falls back to the chains.
@export var blows: Dictionary = {}
@export var combo_length: int = 3
@export var finishers: Dictionary = {}
## What a finisher becomes with a sword of an element in hand: {"fire/HHL": AttackData} (Elements; an item's own `finishers` go first).
@export var element_finishers: Dictionary = {}
## His skills (the action bar in combat stance, keys 1, 2, ...): the finishers' names, in the order of the slots. Each takes its `skill_mana` from his
## mana and rests for its `skill_rests` seconds after use. (Plain blows cost nothing.)
@export var skills: PackedStringArray = PackedStringArray()
@export var skill_rests: Dictionary = {}
@export var skill_mana: Dictionary = {}
## Skills made for it that aren't on the bar (names in `finishers`): kept for a later choice.
@export var spare_skills: PackedStringArray = PackedStringArray()
## Do three clicks in the right order do a finisher as well? (Off: skills are on the keys, the third click is a plain blow.)
@export var finish_by_clicks: bool = false
## Every sequence that has (or will have) a finisher; others just restart the chain.
@export var reserved_sequences: PackedStringArray = PackedStringArray()
## Seconds after an attack ends during which the next input still continues the combo.
@export var combo_grace: float = 0.35

@export_group("Balance")
## x the harm of everything it does: to another hunter (KnightFoe), to monsters, to bosses. For fine tuning only; a single attack has its own (AttackData).
@export_range(0.1, 3.0) var against_hunters: float = 1.0
@export_range(0.1, 3.0) var against_monsters: float = 1.0
@export_range(0.1, 3.0) var against_bosses: float = 1.0
## x the harm of its skills, and of its plain blows, whoever they strike (tests/weapon_balance.gd measures what comes out).
@export_range(0.1, 3.0) var skills_harm: float = 1.0
@export_range(0.1, 3.0) var blows_harm: float = 1.0

@export_group("Pace")
## How fast he may walk while he strikes, a share of his pace (0: planted).
@export_range(0.0, 1.0) var strike_move: float = 0.0
## Seconds between two dashes on guard (< 0: as everybody).
@export var dash_rest: float = -1.0
## His blows leave marks on a foe, so many at most, that his skills feed on (Marks); 0: none.
@export var marks: int = 0

@export_group("Defense")
## Without it Shift makes him run on guard, weapons in hand.
@export var can_block: bool = true
## He guards with the weapon itself: no shield needed, and a broken guard leaves him all his skills that need none.
@export var weapon_guard: bool = false
## Fraction of a blocked hit's damage the block stops.
@export_range(0.0, 1.0) var block_reduction: float = 0.8
## Degrees each side of his facing that the shield covers.
@export var block_arc: float = 70.0
## What the shield can take before it breaks: every blocked hit wears it by its damage (before the
## reduction). See Player.shield.
@export var shield_strength: float = 40.0
## Seconds the shield is useless once broken (no block, no shield attacks); then it is whole again.
@export var shield_break_seconds: float = 5.0
## An unbroken shield recovers this much a second, from shield_regen_delay after the last blocked hit
## (half as fast while it is held up).
@export var shield_regen: float = 10.0
@export var shield_regen_delay: float = 2.5
## Poise damage the attacker takes when its hit is blocked (the shield turns the blow).
@export var block_poise_damage: float = 6.0
## Seconds he is down on one knee, open to everything, when his shield breaks.
@export var guard_break_time: float = 1.4
## Move speed while blocking (x the normal speed; 0 = rooted, he only turns to the aim).
@export var block_move_scale: float = 0.3

@export_group("Movement")
## Move speed in combat stance (x the normal speed): forward, sideways and backward.
@export var combat_speed_forward: float = 0.6
@export var combat_speed_strafe: float = 0.6
@export var combat_speed_back: float = 0.6


## The eight skills by what they are for (docs/weapons.md): 1 to 4 strike, 5 and 6 move him and 7 and 8 strengthen him, without harm.
enum Role { STRIKE, MOVE, AID }
const ROLES: Array[Role] = [Role.STRIKE, Role.STRIKE, Role.STRIKE, Role.STRIKE, Role.MOVE, Role.MOVE, Role.AID, Role.AID]
const ROLE_NAMES := {Role.STRIKE: "Attack", Role.MOVE: "Movement", Role.AID: "Strength"}
## What every hunter does on guard, as the Sword & Shield does it.
const STANCE := {&"idle": &"combat_idle", &"walk": &"combat_walk", &"back": &"combat_walk_back", &"left": &"combat_strafe_left", &"right": &"combat_strafe_right",
	&"raise": &"block_raise", &"hold": &"block_hold", &"hold_walk": &"block_walk", &"hit_light": &"block_hit_light", &"hit_heavy": &"block_hit_heavy", &"dodge": &"combat_dodge", &"draw": &"weapon_draw"}


static func role_of(slot: int) -> Role:
	return ROLES[clampi(slot, 0, ROLES.size() - 1)]


## The name of its clip for `what` (STANCE), without the facing.
func clip(what: StringName) -> String:
	return String(clips.get(what, STANCE[what]))


## x the harm of an attack of it against `target`.
func against(target: Node) -> float:
	var m := target as Monster
	return 1.0 if m == null else against_hunters if m is KnightFoe else against_bosses if m.data.is_boss else against_monsters


## x the harm of this attack of it: a skill or a plain blow.
func share_of(attack: AttackData) -> float:
	return skills_harm if attack.finisher_sequence != "" else blows_harm


## The attack for `input` at combo `position` (wraps to the chain's last entry).
func attack_for(input: StringName, position: int) -> AttackData:
	var chain: Array = chains.get(input, [])
	if chain.is_empty():
		return null
	return chain[mini(position, chain.size() - 1)] as AttackData


## The blow at the end of a sequence of letters.
func blow_for(sequence: String) -> AttackData:
	var own := blows.get(sequence) as AttackData
	if own:
		return own
	for input: StringName in input_letters:
		if sequence.ends_with(input_letters[input]):
			return attack_for(input, sequence.length() - 1)
	return null


func letter(input: StringName) -> String:
	return String(input_letters.get(input, String(input).substr(0, 1).to_upper()))


## The finisher made for `sequence`, or null (not made yet / not a finisher sequence).
func finisher_for(sequence: String) -> AttackData:
	return finishers.get(sequence) as AttackData
