class_name ConquestBook
extends RefCounted
## All figurines, bonuses and rules there are, read once from data/conquest/.

const ROOT := "res://data/conquest/"

static var _units: Dictionary = {} # id -> FigurineData
static var _order: Array[FigurineData] = []
static var _synergies: Array[FigurineSynergy] = []
static var _zones: Dictionary = {} # id -> FigurineZone
static var _rules: ConquestRules
static var _big: Dictionary = {} # Mode -> ConquestRules

## The ways hunters can play against each other.
enum Mode { DUEL, TEAMS, THREE, FOUR }


static func rules() -> ConquestRules:
	if _rules == null:
		_rules = load(ROOT + "rules.tres")
	return _rules


## The rules of a battle of more than two: a larger board, smaller armies, everybody in a place of his own.
static func rules_for(mode: int) -> ConquestRules:
	if mode == Mode.DUEL:
		return rules()
	if not _big.has(mode):
		var r := rules().duplicate() as ConquestRules
		r.board = r.big_board
		r.deploy_columns = r.big_columns
		r.max_units = r.big_units
		r.budget = r.big_budget
		match mode:
			Mode.TEAMS:
				r.teams = [0, 0, 1, 1]
				r.spots = [Vector3i(0, 3, 9), Vector3i(0, 9, 9), Vector3i(3, 3, 2), Vector3i(3, 9, 2)]
			Mode.THREE: # a third of a turn from one to the next: nobody has a better place
				r.teams = [0, 1, 2]
				r.spots = [Vector3i(1, 3, 8), Vector3i(3, 6, 2), Vector3i(5, 9, 8)]
			Mode.FOUR: # in the corners: with a cross those left and right won far more often (tools/conquest_many.gd)
				r.teams = [0, 1, 2, 3]
				r.spots = [Vector3i(1, 3, 8), Vector3i(4, 9, 3), Vector3i(5, 9, 8), Vector3i(2, 3, 3)]
		_big[mode] = r
	return _big[mode]


static func unit(id: StringName) -> FigurineData:
	_read()
	return _units.get(id)


## All that can be owned, by rarity and faction.
static func units() -> Array[FigurineData]:
	_read()
	return _order


## The two peoples that are good against `people`.
static func hunters(people: StringName) -> Array[FigurineSynergy]:
	return synergies().filter(func(s: FigurineSynergy) -> bool: return people in s.beats)


static func synergies() -> Array[FigurineSynergy]:
	_read()
	return _synergies


## Changed ground (null: no such thing).
static func zone(id: StringName) -> FigurineZone:
	_read()
	return _zones.get(id)


static func synergy(id: StringName) -> FigurineSynergy:
	for s in synergies():
		if s.id == id:
			return s
	return null


static func _read() -> void:
	if not _units.is_empty():
		return
	for file in _files("units"):
		var u := load(file) as FigurineData
		_units[u.id] = u
		if not u.called_only:
			_order.append(u)
	var fs := FigurineData.FACTIONS.keys()
	_order.sort_custom(func(a: FigurineData, b: FigurineData) -> bool:
		if a.rarity != b.rarity:
			return a.rarity < b.rarity
		return fs.find(a.faction) < fs.find(b.faction) if a.faction != b.faction else String(a.id) < String(b.id))
	for file in _files("zones"):
		var z := load(file) as FigurineZone
		_zones[z.id] = z
	for file in _files("synergies"):
		_synergies.append(load(file) as FigurineSynergy)


## Files of the first version that may still lie about on a PC where the new one was unpacked over it.
const GONE: Array[String] = ["bone_soldier", "fire_brewer", "frost_scholar", "goblin_knife", "king", "lancer", "man_at_arms", "monk", "necromancer", "ogre", "shield_warden", "standard_bearer", "werewolf",
	"cloister", "crown", "grave", "tank", "wilds"]


static func _files(folder: String) -> Array[String]:
	var out: Array[String] = []
	for f in ResourceLoader.list_directory(ROOT + folder):
		if f.ends_with(".tres") and not f.get_basename() in GONE:
			out.append(ROOT + folder + "/" + f)
	out.sort()
	return out
