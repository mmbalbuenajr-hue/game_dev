class_name ConquestLore
extends RefCounted
## What figurines are good for, read from their abilities' tags: who goes well with whom, what helps against whom. The book tells it, and
## those who know the game choose their armies by it (ConquestRecruiter). New figurines only need tags.

## tag -> [good at, look out for, tags that go well with it, tags that help against it]
const TAGS := {
	&"blow": ["Hits one enemy very hard.", "One enemy at a time.", [&"mark", &"armor", &"ice", &"hold"], [&"guard", &"taunt"]],
	&"crowd": ["Hits many at once.", "Much weaker against few enemies who stand apart.", [&"hold", &"taunt", &"push"], [&"leap", &"heal", &"purge"]],
	&"push": ["Throws enemies out of their places.", "Whoever was pushed stands firm for some seconds.", [&"crowd", &"ground", &"shots"], [&"steady", &"leap"]],
	&"hold": ["Keeps enemies where they are.", "Nobody can be held twice in a row.", [&"crowd", &"shots", &"fire", &"execute"], [&"clean", &"leap", &"steady"]],
	&"mark": ["Shows everybody whom to hit.", "It does little alone.", [&"shots", &"blow", &"purge", &"gang", &"execute"], [&"guard", &"clean"]],
	&"guard": ["Keeps friends alive.", "Does little damage. Broken shields and pushes hurt it.", [&"shots", &"heal", &"cheer", &"last"], [&"purge", &"push", &"armor"]],
	&"taunt": ["Draws enemies away from the weak ones.", "It takes all the hits.", [&"heal", &"crowd", &"guard"], [&"shots", &"armor", &"venom"]],
	&"heal": ["Brings health back.", "Poison and sickness make it weak.", [&"guard", &"taunt", &"last", &"duel"], [&"venom", &"execute", &"hush"]],
	&"clean": ["Takes away what is bad.", "Useless if nothing is bad.", [&"taunt", &"duel"], [&"leap", &"hush"]],
	&"charge": ["Is on them before they are ready.", "Spears stop it.", [&"mark", &"crowd", &"cheer"], [&"stop", &"hold"]],
	&"leap": ["Gets behind the front at once.", "A Watchman or good guardians stop it.", [&"mark", &"weaken", &"cheer"], [&"watch", &"taunt", &"hold"]],
	&"stop": ["Stops who comes too near.", "Archers do not come near it.", [&"shots", &"guard"], [&"shots", &"leap"]],
	&"watch": ["Protects the weak ones at the back.", "Nothing to do if nobody comes.", [&"shots", &"heal"], [&"crowd", &"armor"]],
	&"call": ["Brings more fighters.", "Attacks that hit many are bad for them.", [&"cheer", &"guard", &"taunt"], [&"crowd", &"unsummon"]],
	&"raise": ["Brings back who has fallen.", "A Grave Digger stops it.", [&"last", &"taunt", &"blow"], [&"laid", &"hush"]],
	&"cheer": ["Makes everybody near better.", "Nothing without friends beside it.", [&"gang", &"shots", &"duel", &"call"], [&"purge", &"hush", &"push"]],
	&"shots": ["Hits from far away.", "Weak when somebody stands next to it.", [&"hold", &"guard", &"mark", &"stop"], [&"leap", &"charge", &"weaken"]],
	&"armor": ["Armor does not help against it.", "Wasted on those who have none.", [&"blow", &"shots", &"gang"], [&"leap", &"weaken"]],
	&"fire": ["Burns the ground. Very good on cold enemies.", "Fast enemies run through it.", [&"hold", &"ice", &"push", &"venom"], [&"leap", &"antimagic"]],
	&"ice": ["Makes enemies cold, slow and brittle.", "Fire warms them up again.", [&"blow", &"fire", &"crowd", &"shots"], [&"clean", &"fire", &"antimagic"]],
	&"venom": ["Eats at them, and healing gets weak.", "It takes time.", [&"hold", &"taunt", &"guard"], [&"clean", &"charge"]],
	&"laid": ["Who falls stays down.", "Only useful if they want to get up.", [&"blow", &"execute"], [&"guard", &"shots"]],
	&"purge": ["Breaks shields and good magic.", "Useless against armies without shields.", [&"mark", &"blow", &"crowd"], [&"leap", &"gang"]],
	&"hush": ["Stops abilities.", "Useless against those who need no energy.", [&"hold", &"crowd"], [&"gang", &"antimagic", &"leap"]],
	&"execute": ["Finishes who is badly hurt.", "Weak at the start.", [&"mark", &"crowd", &"venom"], [&"heal", &"guard"]],
	&"ground": ["Changes a piece of the board.", "Enemies can walk away from it.", [&"hold", &"taunt"], [&"push", &"leap"]],
	&"weaken": ["Makes strong enemies harmless for a while.", "It does not kill by itself.", [&"taunt", &"duel", &"crowd"], [&"clean", &"steady"]],
	&"duel": ["Gets better the longer it fights.", "Weak against many at once.", [&"heal", &"cheer"], [&"gang", &"hold", &"weaken"]],
	&"gang": ["Deadly together with others.", "Weak alone.", [&"mark", &"cheer", &"hold"], [&"crowd", &"push"]],
	&"last": ["Most dangerous when it is nearly dead.", "One hit too many, and it is over.", [&"heal", &"guard"], [&"execute", &"laid", &"crowd"]],
	&"behind": ["Hits over the shoulder of a friend.", "It needs somebody in front.", [&"guard", &"taunt"], [&"leap", &"shots"]],
	&"decoy": ["Makes enemies fight a doll.", "Attacks that hit many break the doll.", [&"shots", &"crowd"], [&"crowd", &"shots"]],
	&"barrier": ["Closes a way. Enemies must walk around.", "It does not stop arrows, and an axe cuts it down.", [&"shots", &"venom", &"heal", &"ground"], [&"shots", &"leap", &"armor"]],
	&"antimagic": ["Makes enemy magic weak.", "It does nothing against steel.", [&"guard", &"taunt", &"duel", &"cheer"], [&"blow", &"gang", &"shots"]],
	&"unsummon": ["Very bad for called helpers.", "Little use if nobody calls.", [&"crowd", &"guard"], [&"blow", &"gang"]],
	&"steady": ["Friends can hardly be held or scared.", "Little use if nobody tries.", [&"charge", &"duel", &"blow", &"gang"], [&"purge", &"shots"]],
	&"bones": ["Uses the fallen of both sides.", "Weak while nobody has fallen.", [&"last", &"taunt", &"crowd"], [&"laid", &"execute"]],
}
enum { GOOD, BAD, WITH, AGAINST }

const KINDS: Array[String] = ["one enemy", "a place", "all around him", "a friend", "friends near him", "a charge", "a jump", "himself", "from one to the next", "calls helpers", "with every hit", "waits for riders", "once, when he falls", "when he is hit",
	"when he falls", "a line", "right through them", "a way out", "the fallen", "the ground", "a hit meant for a friend", "turns a hit away", "once, when badly hurt", "after a kill", "watches over friends", "who walks past", "once, near the end", "once, when he should fall", "beside a friend", "hit by hit",
	"who comes near", "a very hard hit", "when friends fall", "the ground behind it", "friends who run to help", "the fallen near him", "walls", "a friend in danger", "the middle of the enemies"]

static var _worth: Dictionary = {} # "a b" -> how well they go together


static func tags(d: FigurineData) -> Array[StringName]:
	if d.ability:
		return d.ability.tags
	var none: Array[StringName] = []
	return none


## How well two of them work together, 0 to about 4.
static func together(a: FigurineData, b: FigurineData) -> int:
	if a == b:
		return 0
	var key := "%s %s" % ([a.id, b.id] if String(a.id) < String(b.id) else [b.id, a.id])
	if _worth.has(key):
		return _worth[key]
	var n := 0
	for t in tags(a):
		for o in tags(b):
			n += 1 if o in TAGS[t][WITH] else 0
			n += 1 if t in TAGS[o][WITH] else 0
	if a.ability and b.ability and (a.ability.friends_are != &"" and _is(b, a.ability.friends_are) or b.ability.friends_are != &"" and _is(a, b.ability.friends_are)):
		n += 2
	_worth[key] = n
	return n


static func _is(d: FigurineData, what: StringName) -> bool:
	match what:
		&"common":
			return d.rarity == FigurineData.Rarity.COMMON
		&"beast":
			return d.role == FigurineData.Role.MONSTER
		&"dark":
			return d.factions().any(func(p: StringName) -> bool: return p in ConquestAbilities.DARK)
		&"front":
			return d.role in [FigurineData.Role.GUARDIAN, FigurineData.Role.WARRIOR, FigurineData.Role.SPEARMAN]
	return what in d.factions()


## How much `b` helps against `a`.
static func against(a: FigurineData, b: FigurineData) -> int:
	var n := 0
	for t in tags(a):
		for o in tags(b):
			n += 2 if o in TAGS[t][AGAINST] else 0
	n += 2 if a.role in b.strong_against else 0
	n += 2 if b.damage_kind in a.weak_to else 0
	return n


static func _best(d: FigurineData, how: Callable, n: int) -> Array[FigurineData]:
	var rows: Array = []
	for o in ConquestBook.units():
		if o != d:
			var x: int = how.call(d, o)
			if x > 0:
				rows.append([-x * 10 + absi(o.rarity - d.rarity), String(o.id)])
	rows.sort()
	var out: Array[FigurineData] = []
	for r: Array in rows.slice(0, n):
		out.append(ConquestBook.unit(StringName(r[1])))
	return out


static func partners(d: FigurineData, n: int = 4) -> Array[FigurineData]:
	return _best(d, func(a: FigurineData, b: FigurineData) -> int: return together(a, b) * 2 + ConquestPairs.shared(a, b).size(), n)


static func counters(d: FigurineData, n: int = 4) -> Array[FigurineData]:
	return _best(d, against, n)


static func good(d: FigurineData) -> String:
	return " ".join(tags(d).slice(0, 2).map(func(t: StringName) -> String: return TAGS[t][GOOD]))


static func bad(d: FigurineData) -> String:
	return " ".join(tags(d).slice(0, 2).map(func(t: StringName) -> String: return TAGS[t][BAD]))


## Whom or what the ability is for, in a few words.
static func reaches(a: FigurineAbility) -> String:
	return KINDS[a.aim]


## How it comes about: by itself all the time, at its moment, once, or with energy.
static func kind(a: FigurineAbility) -> String:
	if a.aim in FigurineAbility.ONCE:
		return "Once in a fight"
	if a.aim in [FigurineAbility.Aim.ON_HIT, FigurineAbility.Aim.BESIDE, FigurineAbility.Aim.MOMENTUM, FigurineAbility.Aim.WHEN_HIT, FigurineAbility.Aim.BRACE, FigurineAbility.Aim.TRAIL]:
		return "Always on"
	return "Waits for its moment" if a.always_on() else "Needs energy"


## The longest any state or ground of it lasts, s.
static func lasts(a: FigurineAbility) -> float:
	var most := a.lasts
	for list: Array[FigurineEffect] in [a.effects, a.self_effects, a.friend_effects, a.foe_effects]:
		for x in list:
			if x.kind in [FigurineEffect.Kind.STATUS, FigurineEffect.Kind.ZONE]:
				most = maxf(most, x.seconds)
	return most
