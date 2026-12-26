class_name ConquestBook
extends RefCounted
## All figurines, bonuses and rules there are, read once from data/conquest/.

const ROOT := "res://data/conquest/"

static var _units: Dictionary = {} # id -> FigurineData
static var _order: Array[FigurineData] = []
static var _synergies: Array[FigurineSynergy] = []
static var _rules: ConquestRules


static func rules() -> ConquestRules:
	if _rules == null:
		_rules = load(ROOT + "rules.tres")
	return _rules


static func unit(id: StringName) -> FigurineData:
	_read()
	return _units.get(id)


## All that can be owned, by faction and cost.
static func units() -> Array[FigurineData]:
	_read()
	return _order


static func synergies() -> Array[FigurineSynergy]:
	_read()
	return _synergies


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
		if a.faction != b.faction:
			return fs.find(a.faction) < fs.find(b.faction)
		return a.cost < b.cost if a.cost != b.cost else String(a.id) < String(b.id))
	for file in _files("synergies"):
		_synergies.append(load(file) as FigurineSynergy)


static func _files(folder: String) -> Array[String]:
	var out: Array[String] = []
	for f in ResourceLoader.list_directory(ROOT + folder):
		if f.ends_with(".tres"):
			out.append(ROOT + folder + "/" + f)
	out.sort()
	return out
