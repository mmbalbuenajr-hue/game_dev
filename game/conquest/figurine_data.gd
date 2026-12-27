class_name FigurineData
extends Resource
## One kind of figurine (data/conquest/units/, designer-editable): what it costs, how it fights, how it looks. Its role says whom
## it goes for and how it moves (ConquestBrain).

enum Rarity { COMMON, UNCOMMON, RARE, EPIC, LEGENDARY, MYTHIC }
enum Role { GUARDIAN, WARRIOR, ARCHER, ASSASSIN, CAVALRY, SPEARMAN, SUPPORT, HEALER, CONTROLLER, SUMMONER, COMMANDER, MONSTER }
## Whom it goes for. BY_ROLE: as its role does. LEADER: commanders first. THREATS: who is at a weak friend's throat.
enum Target { BY_ROLE, NEAREST, WEAKEST, STRONGEST, BACKLINE, CROWD, RIDERS, LEADER, THREATS }

const ROLE_NAMES: Array[String] = ["Guardian", "Warrior", "Archer", "Assassin", "Cavalry", "Spearman", "Support", "Healer", "Controller", "Summoner", "Commander", "Monster"]
const RARITY_NAMES: Array[String] = ["Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic"]
const FACTIONS := {&"kingdom": "Kingdom", &"wildfolk": "Wildfolk", &"goblinkin": "Goblinkin", &"undead": "Undead", &"woodland": "Woodland", &"forsaken": "Forsaken",
	&"elemental": "Elemental", &"ancient": "Ancient"}
## What each role is good and bad at, in easy words (the book).
const ROLE_GOOD := ["Takes many blows and keeps enemies off his friends.", "Good at almost everything, with nothing special needed.", "Hits from far away.", "Jumps on the weak ones at the back.", "Breaks lines and hits crowds hard.", "Stops riders. Hits from the second row.", "Makes all friends near him better.", "Keeps the others alive.", "Holds enemies where they are.", "Brings more fighters while the fight goes on.", "Gives orders. An army with him hits harder.", "Strong and fast, needs no help."]
const ROLE_BAD := ["Does little damage.", "No big trick up his sleeve.", "Weak when somebody stands next to him.", "Falls quickly if he is caught.", "Runs onto pikes.", "Slow. Bad against archers.", "Weak alone.", "Can not fight well himself.", "Falls quickly when reached.", "Needs time and protection.", "Worth little without an army.", "Pikes and long weapons hurt it."]
const MAGIC: Array[StringName] = [&"fire", &"frost", &"holy", &"dark", &"shock"] ## magic resistance stops these, armor the others

@export var id: StringName
@export var display_name: String = ""
@export_multiline var words: String = ""
@export var role: Role = Role.WARRIOR
@export var faction: StringName = &"kingdom"
@export var second_faction: StringName ## counts for this one too ("": none)
@export var rarity: Rarity = Rarity.COMMON
@export var own_cost: int = 0 ## recruitment points, if not what its rarity costs (ConquestRules.rarity_cost)
@export var most_in_army: int = 0 ## how many may stand in one army (0: as many as he owns)
@export_multiline var lore: String = ""
@export var called_only: bool = false ## nobody owns it: it is called during a fight
@export_group("Attack")
@export var damage: float = 8.0
@export var damage_kind: StringName = &"slash" ## blunt, slash, pierce, or one of MAGIC
@export var attack_speed: float = 0.9 ## blows a second
@export var attack_range: int = 1 ## tiles
@export var crit_chance: float = 0.05
@export var crit_damage: float = 1.6
@export var strong_against: Array[Role] = [] ## roles that take ConquestRules.strong_worth more from it
@export_group("Defence")
@export var health: float = 60.0
@export var armor: float = 0.0
@export var magic_resist: float = 0.0
@export var weak_to: Array[StringName] = [] ## damage kinds that hurt it more by the same share
@export var status_resist: float = 0.0 ## share by which bad states are shorter
@export_group("Moving")
@export var move_speed: float = 1.6 ## tiles a second
@export var targeting: Target = Target.BY_ROLE
@export_group("Ability")
@export var ability: FigurineAbility
@export var energy_max: float = 60.0 ## the ability needs this much
@export var energy_start: float = 0.0
@export var energy_per_attack: float = 10.0


var cost: int:
	get:
		return own_cost if own_cost > 0 else ConquestBook.rules().rarity_cost[rarity]


func factions() -> Array[StringName]:
	var out: Array[StringName] = [faction]
	if second_faction != &"":
		out.append(second_faction)
	return out


func rarity_name() -> String:
	return RARITY_NAMES[rarity]


func strengths() -> String:
	var out: String = ROLE_GOOD[role]
	if not strong_against.is_empty():
		out += " Strong against %s." % " and ".join(strong_against.map(func(r: int) -> String: return ROLE_NAMES[r].to_lower() + ("s" if r != Role.CAVALRY else "")))
	return out


func weaknesses() -> String:
	var out: String = ROLE_BAD[role]
	if not weak_to.is_empty():
		out += " Weak to %s." % " and ".join(weak_to.map(func(k: StringName) -> String: return {&"holy": "holy light", &"dark": "dark magic", &"slash": "blades", &"blunt": "hammers", &"pierce": "spears and arrows", &"shock": "lightning"}.get(k, String(k))))
	return out


func role_name() -> String:
	return ROLE_NAMES[role]


func faction_name() -> String:
	return FACTIONS.get(faction, String(faction).capitalize())


## (A long pike is no shot.)
func shoots() -> bool:
	return attack_range > 2 and role != Role.SPEARMAN


## Riders, assassins, wolves: bad ground hardly holds them.
func is_quick() -> bool:
	return move_speed >= 1.9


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
