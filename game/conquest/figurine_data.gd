class_name FigurineData
extends Resource
## One kind of figurine (data/conquest/units/, designer-editable): what it costs, how it fights, how it looks. Its role says whom
## it goes for and how it moves (ConquestBrain).

enum Role { TANK, WARRIOR, ARCHER, ASSASSIN, CAVALRY, SPEARMAN, SUPPORT, HEALER, CONTROLLER, SUMMONER, COMMANDER, MONSTER }
## Whom it goes for. BY_ROLE: as its role does.
enum Target { BY_ROLE, NEAREST, WEAKEST, STRONGEST, BACKLINE, CROWD, RIDERS }

const ROLE_NAMES: Array[String] = ["Tank", "Warrior", "Archer", "Assassin", "Cavalry", "Spearman", "Support", "Healer", "Controller", "Summoner", "Commander", "Monster"]
const FACTIONS := {&"crown": "Crown", &"cloister": "Cloister", &"wilds": "Wilds", &"grave": "Grave"}
const MAGIC: Array[StringName] = [&"fire", &"frost", &"holy", &"dark"] ## magic resistance stops these, armor the others

@export var id: StringName
@export var display_name: String = ""
@export_multiline var words: String = ""
@export var role: Role = Role.WARRIOR
@export var faction: StringName = &"crown"
@export var cost: int = 1 ## recruitment points
@export var one_only: bool = false ## only one in an army (the king)
@export var called_only: bool = false ## nobody owns it: it is called during a fight
@export_group("Attack")
@export var damage: float = 8.0
@export var damage_kind: StringName = &"slash" ## blunt, slash, pierce, or one of MAGIC
@export var attack_speed: float = 0.9 ## blows a second
@export var attack_range: int = 1 ## tiles
@export var crit_chance: float = 0.05
@export var crit_damage: float = 1.6
@export_group("Defence")
@export var health: float = 60.0
@export var armor: float = 0.0
@export var magic_resist: float = 0.0
@export var status_resist: float = 0.0 ## share by which bad states are shorter
@export_group("Moving")
@export var move_speed: float = 1.6 ## tiles a second
@export var targeting: Target = Target.BY_ROLE
@export_group("Ability")
@export var ability: FigurineAbility
@export var energy_max: float = 60.0 ## the ability needs this much
@export var energy_start: float = 0.0
@export var energy_per_attack: float = 10.0


func role_name() -> String:
	return ROLE_NAMES[role]


func faction_name() -> String:
	return FACTIONS.get(faction, String(faction).capitalize())


func shoots() -> bool:
	return attack_range > 2


func is_magic() -> bool:
	return damage_kind in MAGIC


func uses_energy() -> bool:
	return ability != null and not ability.always_on()


## Fights from behind the others.
func keeps_back() -> bool:
	return role in [Role.SUPPORT, Role.HEALER, Role.SUMMONER, Role.COMMANDER]


## Blows in a hundred seconds: a whole number for the fight.
func attack_speed_points() -> int:
	return maxi(roundi(attack_speed * 100.0), 1)
