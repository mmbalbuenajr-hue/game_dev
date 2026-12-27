class_name ConquestBook
extends RefCounted
## All figurines, bonuses and rules there are, read once from data/conquest/.

const ROOT := "res://data/conquest/"

static var _units: Dictionary = {} # id -> FigurineData
static var _order: Array[FigurineData] = []
static var _synergies: Array[FigurineSynergy] = []
static var _zones: Dictionary = {} # id -> FigurineZone
static var _rules: ConquestRules


static func rules() -> ConquestRules:
	if _rules == null:
		_rules = load(ROOT + "rules.tres")
	return _rules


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
