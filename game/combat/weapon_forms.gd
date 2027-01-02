class_name WeaponForms
extends RefCounted
## What an attack of the later weapon classes (AttackData.show) becomes with an element in the weapon: the same movement, the same use, and the element brings its own
## (docs/weapons.md "Elements"). Worked out once when it is first asked for: no file for each. Its name for co-op is the attack's path, "@" and the element.

## element -> what its blows bring, other numbers, and a line for the words
const KINDS := {
	&"fire": {"brings": "burning", "words": "Foes burn."},
	&"frost": {"brings": "chilled", "words": "Foes are chilled and slow."},
	&"lightning": {"brings": "shocked", "words": "Foes get a shock and can hardly move for a moment."},
	&"earth": {"brings": "off_balance", "poise": 1.2, "words": "Foes lose their balance, and their guard breaks sooner."},
	&"holy": {"health": 2.5, "words": "Each foe you hit gives you a little health."},
	&"dark": {"brings": "cursed", "words": "Foes are cursed: everything hurts them more."},
	&"blood": {"brings": "deep_wound", "health": 1.0, "words": "Foes bleed, and you get a little health."},
	&"nature": {"brings": "held", "words": "Roots hold foes for a moment."},
	&"wind": {"brings": "windswept", "push": 60.0, "words": "Foes are pushed farther, and later blows shake them more."},
	&"bone": {"brings": "splintered", "pierce": 0.2, "words": "It goes through a part of the armor and leaves it weaker."},
	&"poison": {"brings": "poisoned", "words": "Foes are poisoned."},
	&"water": {"brings": "soaked", "words": "Foes are wet and slow."},
}

static var _made: Dictionary = {}


static func of(attack: AttackData, element: StringName) -> AttackData:
	if attack == null or attack.show == &"" or not KINDS.has(element) or attack.look != &"":
		return attack
	var path := "%s@%s" % [attack.resource_path, element]
	if _made.has(path):
		return _made[path]
	var kind: Dictionary = KINDS[element]
	var a := attack.duplicate() as AttackData
	a.look = element
	if a.damage_scale > 0.0:
		a.description += " " + String(kind["words"])
		if kind.has("brings"):
			var all := a.status_effects.duplicate()
			all.append(load("res://data/status/%s.tres" % kind["brings"]) as StatusEffectData)
			a.status_effects = all
			var amounts := PackedFloat32Array()
			for i in all.size():
				amounts.append(attack.status_amount(i) if i < all.size() - 1 else 1.0)
			a.status_amounts = amounts
		a.gives_health += float(kind.get("health", 0.0))
		a.poise_damage *= float(kind.get("poise", 1.0))
		a.knockback += float(kind.get("push", 0.0)) if a.draws <= 0.0 else 0.0
		a.armor_penetration = minf(a.armor_penetration + float(kind.get("pierce", 0.0)), 1.0)
	a.take_over_path(path)
	_made[path] = a
	return a


## The one of that name (another PC told it).
static func named(path: String) -> AttackData:
	if _made.has(path):
		return _made[path]
	var plain := SaveGame.resource(path.get_slice("@", 0)) as AttackData
	return of(plain, StringName(path.get_slice("@", 1)))
