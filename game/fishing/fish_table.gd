class_name FishTable
extends Resource
## What bites in one depth of a water area: fish and their weights (parallel arrays), plus a
## population that fishing thins out and that comes back each day.

@export var fish: Array[FishData] = []
@export var weights: PackedFloat32Array = PackedFloat32Array()
## Fish there at once; each catch takes one, refilled by regrow_per_day each morning. 0 = endless.
@export var population: int = 12
@export var regrow_per_day: int = 6


## Picks a fish (null if the table is empty). Bait, rarity floors and a forced rarity / species
## (debug) reshape the weights, and so does the `season` (fish id -> factor, SeasonData.fish).
func pick(rng: RandomNumberGenerator, bait: BaitData = null, rarity_bonus: PackedFloat32Array = PackedFloat32Array(),
		phase: StringName = &"", force_rarity: int = -1, season: Dictionary = {}) -> FishData:
	var total := 0.0
	var ws: Array[float] = []
	for i in fish.size():
		var f := fish[i]
		var w := weights[i] if i < weights.size() else 1.0
		if f == null or (force_rarity >= 0 and f.rarity != force_rarity):
			w = 0.0
		elif phase != &"" and not f.active_phases.is_empty() and not f.active_phases.has(phase):
			w = 0.0
		else:
			if bait:
				w *= bait.weight_for(f)
			if f.rarity < rarity_bonus.size():
				w *= rarity_bonus[f.rarity]
			if force_rarity < 0:
				w *= float(season.get(String(f.id), 1.0))
		ws.append(w)
		total += w
	if total <= 0.0:
		return null
	var roll := rng.randf() * total
	for i in ws.size():
		roll -= ws[i]
		if roll <= 0.0 and ws[i] > 0.0:
			return fish[i]
	for i in range(ws.size() - 1, -1, -1):
		if ws[i] > 0.0:
			return fish[i]
	return null
