class_name Elites
extends RefCounted
## Now and then one of a band is more than the others (docs/factions.md "Elites"): one of these, seen by the ring of its color at his feet and the bits that
## rise from him, and by the name over his bar. `ALL[i]`: 0 is nobody special; the number travels in co-op. Which ones a zone knows: `any(rng, zone)`.

## name, color (GoblinFx.TONES), how it changes him: health x, damage x, speed x, armor +, how fast he strikes x; from which zone on
const ALL: Array[Dictionary] = [{},
	{"name": "Armored", "tone": &"bone", "health": 1.6, "armor": 12.0, "poise": 2.2, "zone": 1},
	{"name": "Frenzied", "tone": &"ember", "health": 1.5, "speed": 1.22, "pace": 1.3, "zone": 1},
	{"name": "Venomous", "tone": &"venom", "health": 1.6, "poison": 3.0, "zone": 1},
	{"name": "Frozen", "tone": &"grave", "health": 1.7, "chill": 3.0, "zone": 1},
	{"name": "Burning", "tone": &"ember", "health": 1.6, "damage": 1.1, "zone": 2},
	{"name": "Regenerating", "tone": &"witch", "health": 1.5, "zone": 2},
	{"name": "Commander", "tone": &"earth", "health": 1.9, "damage": 1.1, "zone": 2},
	{"name": "Explosive", "tone": &"ember", "health": 1.4, "zone": 2},
	{"name": "Vampiric", "tone": &"blood", "health": 1.6, "damage": 1.15, "zone": 2},
	{"name": "Electrified", "tone": &"storm", "health": 1.6, "zone": 3},
	{"name": "Shielded", "tone": &"water", "health": 1.4, "zone": 3},
	{"name": "Bloodbound", "tone": &"blood", "health": 1.9, "zone": 3},
	{"name": "Summoner", "tone": &"violet", "health": 1.7, "zone": 3},
	{"name": "Corrupted", "tone": &"violet", "health": 2.1, "damage": 1.25, "speed": 1.08, "zone": 4},
]

static var _lifted: Dictionary = {} # [data, i] -> his own numbers


static func any(rng: RandomNumberGenerator, zone: int = 2) -> int:
	var fits := PackedInt32Array()
	for i in range(1, ALL.size()):
		if int(ALL[i]["zone"]) <= zone:
			fits.append(i)
	return fits[rng.randi() % fits.size()] if not fits.is_empty() else 0


## Both in one number, as it travels (Goblin's meta "elite", co-op).
static func code(i: int, deep: int) -> int:
	return i | (deep << 5)


static func named(name_: String) -> int:
	for i in range(1, ALL.size()):
		if ALL[i]["name"] == name_:
			return i
	return 0


## The kind's data with what being this elite changes (made once each).
## `deep` 0..3: how deep in a giant's land he lives (Lairland.depth): harder and stronger, whoever he is.
static func lift(d: MonsterData, i: int, deep: int = 0) -> MonsterData:
	if deep > 0:
		var own := [d, -deep]
		if not _lifted.has(own):
			var h := d.duplicate() as MonsterData
			h.max_health = d.max_health * (1.0 + 0.3 * deep)
			h.damage = d.damage * (1.0 + 0.14 * deep)
			h.max_poise = d.max_poise * (1.0 + 0.12 * deep)
			h.sizes = d.sizes * (1.0 + 0.03 * deep)
			if deep >= 2:
				h.display_name = "%s %s" % [["Hardened", "Dread"][deep - 2], d.display_name]
			_lifted[own] = h
		d = _lifted[own]
	if i <= 0 or i >= ALL.size():
		return d
	var key := [d, i]
	if not _lifted.has(key):
		var q := ALL[i]
		var e := d.duplicate() as MonsterData
		e.max_health = d.max_health * float(q.get("health", 1.5))
		e.damage = d.damage * float(q.get("damage", 1.0))
		e.armor = d.armor + float(q.get("armor", 0.0))
		e.max_poise = d.max_poise * float(q.get("poise", 1.4))
		e.chase_speed = d.chase_speed * float(q.get("speed", 1.0))
		e.sizes = d.sizes * 1.1
		e.stagger_resistance = d.stagger_resistance + 0.8
		e.knockback = d.knockback * 0.5
		e.follows = false
		e.display_name = "%s %s" % [q["name"], d.display_name]
		if q["name"] == "Regenerating":
			e.regrows = maxf(d.regrows, 0.03)
		_lifted[key] = e
	return _lifted[key]
