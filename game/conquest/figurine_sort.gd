class_name FigurineSort
extends RefCounted
## In which order a box of figurines is shown: the same choice on the board's screen and in the book, kept while the game runs.

enum By { POINTS, PEOPLE, CLASS, NAME, FITS } ## FITS: first those who bring a bonus to this army now, then those who add to one

const NAMES: Array[String] = ["Points", "People", "Class", "Name", "Fits"]
const WORDS: Array[String] = ["The cheap ones first. Click again: the dear ones first.", "People by people.", "Class by class.", "From A to Z.", "Who brings a bonus to your army now stands first."]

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
		if by == By.NAME: # (turned round, the whole list is)
			rows.append([d.display_name, 0, 0, String(d.id)])
			continue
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
	if by == By.NAME and turned:
		rows.reverse()
	var out: Array[FigurineData] = []
	for r: Array in rows:
		out.append(ConquestBook.unit(StringName(r[3])))
	return out


## The heading he stands under in a sorted box; "" for none.
static func heading(d: FigurineData, pairs: ConquestPairs) -> String:
	match by:
		By.POINTS:
			return ["No points", "One point", "Two points", "Three points", "Four points", "Five points", "Six points", "Seven points", "Eight points"][clampi(d.cost, 0, 8)]
		By.PEOPLE:
			return FigurineData.FACTIONS[d.faction]
		By.CLASS:
			return d.role_name()
		By.FITS:
			var best := 0
			if pairs:
				for s in ConquestPairs.of_unit(d):
					best += [0, 0, 1, 10][pairs.gain(d, s)]
			return "Brings a bonus" if best >= 10 else "Adds to a bonus" if best > 0 else "The others"
	return ""
