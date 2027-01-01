class_name WildMoves
extends RefCounted
## What whoever goes on four, eight or no legs can do (docs/factions.md "Animals", "Spiders"): how long each thing takes, when it strikes, when it is off the
## ground. The poses themselves are worked out by WildRig, BugRig and BloomRig. GoblinMoves.prepare() takes them in as clips, by the body's name.

## body -> [which gait, px from its hips to the ground, how it is drawn]
const BODIES := {
	"wildwolf": [&"wolf", 12.0], "direwolf": [&"wolf", 19.0], "wildboar": [&"boar", 8.6], "warboar": [&"boar", 12.8], "grizzly": [&"bear", 12.0], "ancientbear": [&"bear", 41.0], "stalker": [&"lizard", 10.0],
	"stag": [&"stag", 12.9], "hind": [&"stag", 11.7], "fox": [&"wolf", 5.7],
	"shellback": [&"hedgehog", 40.0], "spore": [&"hedgehog", 7.0], "hopper": [&"frog", 8.0], "toad": [&"frog", 12.0],
	"woodland": [&"bug", 10.0], "venom": [&"bug", 12.0], "webspinner": [&"bug", 13.0], "armored": [&"bug", 13.0], "brood": [&"bug", 74.0], "bloom": [&"plant", 1.0], "leech": [&"worm", 1.0], "egg": [&"egg", 1.0]}
## how far one round of its steps carries it, in legs: walking, running (as BeastGait reaches)
const PACES := {&"wolf": [0.79, 4.1], &"stag": [0.80, 4.4], &"boar": [0.81, 4.2], &"bear": [0.81, 4.2], &"lizard": [0.96, 2.2], &"hedgehog": [1.07, 5.5], &"frog": [3.0, 5.0], &"bug": [1.5, 2.1], &"plant": [1.0, 1.0], &"worm": [9.0, 12.0], &"egg": [1.0, 1.0]}
const COMMON := {"idle": [2.4, true], "walk": [1.0, true], "run": [0.5, true], "hurt": [0.32, false], "death": [1.2, false], "sit": [3.4, true], "dazed": [1.6, true]}
## clip -> [s, does it go round, [strikes at], [off the ground, down again]]
const CLIPS := {
	&"stag": {"graze": [5.0, true], "alert": [3.0, true]},
	&"wolf": {"bite": [0.95, false, [0.46]], "pounce": [1.35, false, [0.86], [0.48, 0.86]], "howl": [2.4, false, [0.8]], "maul": [1.5, false, [0.44, 0.92]], "circle": [0.7, false, [0.1], [0.1, 0.5]], "ready": [0.8, false, [0.75]]},
	&"boar": {"gore": [1.05, false, [0.52]], "ready": [1.0, false, [0.95]], "howl": [1.4, false, [0.5]]},
	&"bear": {"swipe": [1.25, false, [0.60]], "maul": [1.75, false, [0.58, 1.12]], "rear": [2.2, false, [1.22]], "howl": [2.0, false, [0.6]], "ready": [1.0, false, [0.95]], "vigil": [4.0, true], "wake": [4.2, false, [2.6]], "quake": [2.6, false, [1.0, 1.7]]},
	&"lizard": {"bite": [1.1, false, [0.55]], "tail": [1.35, false, [0.72]], "pounce": [1.5, false, [0.95], [0.55, 0.95]], "ready": [0.8, false, [0.75]], "howl": [1.6, false, [0.5]]},
	&"hedgehog": {"bite": [1.2, false, [0.62]], "stamp": [2.0, false, [1.1]], "spit": [1.7, false, [0.9]], "howl": [2.0, false, [0.7]], "ready": [1.2, false, [1.1]], "vigil": [4.0, true], "wake": [4.2, false, [2.4]], "hide": [1.4, false, [1.2]], "spin": [0.5, true], "crash": [2.6, false, [1.35], [0.75, 1.32]]},
	&"frog": {"tongue": [1.0, false, [0.52]], "pounce": [1.35, false, [0.94], [0.44, 0.92]], "spit": [1.4, false, [0.75]], "howl": [1.5, false, [0.5]], "hop": [0.6, false, [0.12], [0.12, 0.44]]},
	&"bug": {"bite": [0.85, false, [0.42]], "stab": [1.25, false, [0.52, 0.80]], "pounce": [1.3, false, [0.84], [0.46, 0.84]], "spit": [1.25, false, [0.68]], "web": [1.4, false, [0.75]], "howl": [1.6, false, [0.55]], "ready": [0.8, false, [0.75]], "rise": [0.9, false],
		"vigil": [4.0, true], "wake": [4.0, false, [2.5]], "spear": [2.0, false, [0.95]], "rake": [2.4, false, [0.9, 1.35]], "crush": [4.1, false, [2.62], [0.8, 2.6]], "lay": [2.6, false, [1.2, 1.6, 2.0]], "rain": [2.8, false, [1.0, 1.5, 2.0]], "shriek": [2.4, false, [0.9]]},
	&"plant": {"lash": [1.15, false, [0.58]], "spit": [1.5, false, [0.80]], "burst": [1.9, false, [1.05]]},
	&"egg": {},
	&"worm": {"bite": [0.8, false, [0.42]], "pounce": [1.0, false, [0.62], [0.30, 0.62]]},
}


static func clips(body: String) -> Dictionary:
	var sort: StringName = BODIES[body][0]
	var leg: float = BODIES[body][1]
	var out := {}
	for table: Dictionary in [COMMON, CLIPS[sort]]:
		for id: String in table:
			var q: Array = table[id]
			var c := GoblinMoves.Clip.new()
			c.long = q[0]
			c.loop = q[1]
			c.hits = q[2] if q.size() > 2 else []
			c.air = q[3] if q.size() > 3 else []
			if id == "walk":
				c.carries = leg * float(PACES[sort][0])
			elif id == "run":
				c.carries = leg * float(PACES[sort][1])
			out[id] = c
	return out


static func rig_of(body: String) -> GoblinRig:
	if not BODIES.has(body):
		return GoblinRig.new()
	match BODIES[body][0]:
		&"bug":
			return BugRig.new()
		&"plant":
			return BloomRig.new()
		&"worm":
			return LeechRig.new()
		&"egg":
			return EggRig.new()
	return WildRig.new()
