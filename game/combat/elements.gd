class_name Elements
extends RefCounted
## The twelve elements (docs/elements.md): what an armor set and its weapon are of, what monsters fear or shrug off. As damage types they
## are plain names (DamageTypes): a monster's `multipliers` says how hard each hits it, armor doesn't stop them.
## A new one: a line here, icon_<id>.png (assets/art/ui/settings/, 11 x 11) and numbers for the monsters.

const FIRE := &"fire"
const FROST := &"frost"
const STORM := &"lightning"
const EARTH := &"earth"
const LIGHT := &"holy"
const SHADOW := &"dark"
const BLOOD := &"blood"
const NATURE := &"nature"
const WIND := &"wind"
const BONE := &"bone"
const POISON := &"poison"
const WATER := &"water"
const ALL: Array[StringName] = [FIRE, FROST, STORM, EARTH, LIGHT, SHADOW, BLOOD, NATURE, WIND, BONE, POISON, WATER]
## id -> [name, color, what it is good against]
const BOOK := {
	FIRE: ["Fire", Color("ff8a2c"), "Burns wood, webs and frozen things."],
	FROST: ["Frost", Color("8fd3f5"), "Bites spiders, roots and wet things."],
	STORM: ["Storm", Color("a897ff"), "Runs through slime, ice and iron."],
	EARTH: ["Earth", Color("d9a441"), "Breaks ice, and things that fly."],
	LIGHT: ["Light", Color("ffe58a"), "Hurts everything that comes with the Long Dusk."],
	SHADOW: ["Shadow", Color("9b86e0"), "Eats at living beasts and old roots."],
	BLOOD: ["Blood", Color("e0404a"), "Wounds warm beasts badly. Slime and roots don't bleed."],
	NATURE: ["Nature", Color("7fb04a"), "Vines hold those who walk on two legs. Roots don't mind it."],
	WIND: ["Wind", Color("a8dcd2"), "Tears webs and wisps apart. Heavy beasts stand firm."],
	BONE: ["Bone", Color("dccba4"), "Goes deep into big beasts. Slime just closes again."],
	POISON: ["Poison", Color("a6d62e"), "Bad for all warm blood. Spiders and slime don't feel it."],
	WATER: ["Water", Color("4aa3d8"), "Washes webs away and cracks frozen things. Roots just drink it."],
}


static var _icons: Dictionary = {} # (kept: a picture let go after it was drawn shows white)


static func title(element: StringName) -> String:
	return BOOK[element][0] if BOOK.has(element) else String(element).capitalize()


static func color(element: StringName) -> Color:
	return BOOK[element][1] if BOOK.has(element) else Color("caa982")


static func about(element: StringName) -> String:
	return BOOK[element][2] if BOOK.has(element) else ""


static func icon(element: StringName) -> Texture2D:
	if BOOK.has(element) and not _icons.has(element):
		_icons[element] = load("res://assets/art/ui/settings/icon_%s.png" % element)
	return _icons.get(element)


## The element of a thing: its set's, or what its blade adds. &"" = none.
static func of_item(item: ItemData) -> StringName:
	if item == null:
		return &""
	var set_ := ArmorSet.holding(item)
	if set_ and set_.element != &"":
		return set_.element
	for type: StringName in item.extra_damage:
		if BOOK.has(type):
			return type
	return item.element if BOOK.has(item.element) else &""


## The element he is dressed in: of a set he wears at least two pieces of.
static func of_player(player: Player) -> StringName:
	var worn := player.equipment.set_counts()
	for id: StringName in worn:
		var set_ := ArmorSet.named(id)
		if set_ and set_.element != &"" and int(worn[id]) >= 2:
			return set_.element
	return &""
