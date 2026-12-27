class_name FigurineSort
extends RefCounted
## In which order a box of figurines is shown: the same choice on the board's screen and in the book, kept while the game runs.

enum By { POINTS, PEOPLE, CLASS, FITS } ## FITS: first those who bring a bonus to this army now, then those who add to one

const NAMES: Array[String] = ["Points", "People", "Class", "Fits"]
const WORDS: Array[String] = ["The cheap ones first. Click again: the dear ones first.", "People by people.", "Class by class.", "Who brings a bonus to your army now stands first."]

static var by: By = By.POINTS
static var turned: bool = false ## the other way round


## Another order; the same once more turns it round.
static func choose(what: By) -> void:
	turned = what == by and not turned
	by = what


static func sorted(list: Array[FigurineData], pairs: ConquestPairs) -> Array[FigurineData]:
	var rows: Array = []
	var peoples := FigurineData.FACTIONS.keys()
	for d in list:
		var key := 0
		match by:
			By.POINTS:
				key = d.cost
			By.PEOPLE:
				key = peoples.find(d.faction)
			By.CLASS:
				key = d.role
			By.FITS:
				if pairs:
					for s in ConquestPairs.of_unit(d):
						key -= [0, 0, 1, 10][pairs.gain(d, s)]
		rows.append([-key if turned else key, d.cost, peoples.find(d.faction), String(d.id)])
	rows.sort()
	var out: Array[FigurineData] = []
	for r: Array in rows:
		out.append(ConquestBook.unit(StringName(r[3])))
	return out
