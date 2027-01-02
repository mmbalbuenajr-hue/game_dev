class_name MonsterData
extends Resource
## One kind of monster (designer-editable .tres in data/monsters/): how tough it is, how it hunts,
## what hurts it (per-element damage multipliers) and what it drops.
## Damage rule: effective_hit = base_damage x multipliers[element] (missing element: 1.0), then armor,
## status modifiers and the mitigation cap (DamageCalc, docs/combat.md). Poise, stagger and crowd
## control resistances below.

@export var id: StringName
@export var display_name: String = ""

@export_group("Book of monsters")
## Its page in the Book of Monsters (MonsterPage): place in the book, what kind of creature, where it
## lives, its story and a hunter's advice. Shown once he has met one (Bestiary).
@export var book_order: int = 0
@export var kind: String = ""
@export var habitat: String = ""
@export_multiline var lore: String = ""
@export_multiline var advice: String = ""

@export_group("Toughness")
@export var max_health: float = 20.0
## element (&"blunt", &"slash", &"pierce", &"fire"...) -> multiplier. 2.0 = weak to it, 0.5 = resists it.
@export var multipliers: Dictionary = {}
## How far it is pushed back when hit (pixels per second of knockback; 0 = immovable).
@export var knockback: float = 120.0

## Reduces physical damage (slash, blunt, pierce): damage x 20 / (20 + armor). See DamageCalc.
@export var armor: float = 0.0

@export_group("Poise")
## Poise: the stagger meter. Every hit takes poise damage; at 0 the monster is poise-broken: its action
## is interrupted and it is vulnerable (takes vulnerable_damage_bonus more damage) for vulnerable_time,
## then its poise refills. Poise regenerates poise_regen per second after poise_regen_delay without hits.
@export var max_poise: float = 30.0
## Fraction (0..1) of poise damage ignored.
@export_range(0.0, 1.0) var poise_resistance: float = 0.0
@export var poise_regen: float = 8.0
@export var poise_regen_delay: float = 2.0
@export var vulnerable_time: float = 2.5
@export var vulnerable_damage_bonus: float = 0.3
## A hit interrupts it (a short stagger) only if the attack's stagger_power is at least this; a hit
## during its attack needs interrupt_resistance instead (tougher once committed). Poise break always
## interrupts.
@export var stagger_resistance: float = 0.0
@export var interrupt_resistance: float = 1.0
## Seconds a normal (non-break) stagger lasts at full strength (diminishing returns apply).
@export var stagger_time: float = 0.22
## Fraction (0..1) cut from every crowd control on it (stun, root, slow, knockback...). Bosses: high.
@export_range(0.0, 1.0) var cc_resistance: float = 0.0
## On top of that against one kind: {&"stun": 0.5, &"stagger", &"knockback", &"throw", &"pull", &"launch", &"slow", &"root", &"freeze"} (shares, 1 = can't be done to it).
@export var control_resists: Dictionary = {}


## The share of crowd control of `category` that it takes no harm from.
func resists(category: StringName) -> float:
	return 1.0 - (1.0 - clampf(cc_resistance, 0.0, 1.0)) * (1.0 - clampf(float(control_resists.get(category, 0.0)), 0.0, 1.0))
## Effect id -> resistance (0..1, 1 = immune), e.g. {&"bleeding": 0.5}.
@export var status_resistances: Dictionary = {}
## Bosses ignore normal staggers (only a poise break interrupts them).
@export var is_boss: bool = false

@export_group("Hit area")
## Where his attacks hit it: a box over its drawn body, relative to the feet, seen from the side (facing
## east; mirrored for west) and from the front / back. Left empty: a small box round body_radius.
## F3 in the game draws them.
@export var hurt_side: Rect2 = Rect2()
@export var hurt_front: Rect2 = Rect2()
## The ground its body takes up, as an ellipse's half width and half depth round its feet: seen from the
## side, and from the front / back. It keeps this off the player and off other monsters. Empty: a small
## circle (body_radius).
@export var ground_side: Vector2 = Vector2.ZERO
@export var ground_front: Vector2 = Vector2.ZERO

@export_group("Hunting")
@export var damage: float = 5.0
@export var wander_speed: float = 20.0
@export var chase_speed: float = 40.0
## Notices the player within this many pixels (and gives up past leash_radius from home).
@export var aggro_radius: float = 80.0
@export var leash_radius: float = 220.0
## Starts an attack within this many pixels; the hit lands if the player is still within hit_reach and
## in front of it (it commits to a direction, so sidestepping works).
@export var attack_range: float = 16.0
@export var hit_reach: float = 22.0
## Seconds between attacks, and from the start of an attack to the moment it hits (the tell).
@export var attack_cooldown: float = 1.5
@export var attack_windup: float = 0.35
## Lunges toward the player when it attacks (pixels per second, 0 = stays put).
@export var lunge_speed: float = 0.0

## What its blow leaves on him unless he blocks it: seconds he is chilled (slower), and poison (health a second,
## for so many seconds).
@export var hit_chill: float = 0.0
@export var hit_poison: float = 0.0
@export var hit_poison_time: float = 0.0

## Corrupted (The Long Dusk): hits harder where no light reaches, and takes more harm in the light.
@export var corrupted: bool = false
## Its own script (a boss), extending Monster; empty: the usual one.
@export var brain: Script

@export_group("Moves")
## A monster on a skeleton of pieces (Goblin): which body it has (data/monsters/goblins/<body>.json), and what it knows to do. Empty: one plain attack, as above.
@export var body: String = ""
@export var moves: Array[MonsterMove] = []
## Whose people it belongs to (docs/factions.md): goblins, dead, spiders, nature, beasts, orcs, mire. Different peoples fight each other.
@export var faction: StringName = &"goblins"
## How it holds itself and which clips it knows (data/monsters/<family>/moves.json); empty: the body's own.
@export var stance: String = ""
## What it has in its hand (a column of arms.json; "-": nothing; empty: the body's own), and how far its end is from the hand, px.
@export var carries: String = ""
@export var carries_long: float = 0.0
## Which shields it may have (arms.json), and how many out of a hundred do.
@export var shields: String = ""
@export_range(0, 100) var shield_chance: int = 100
## Which of the body's painted individuals it can be (empty: any), how small and how big they get, and how far their skin's hue goes either way.
@export var rows: PackedInt32Array = PackedInt32Array()
## Which of the column it may have (empty: any).
@export var arms: PackedInt32Array = PackedInt32Array()
@export var sizes: Vector2 = Vector2(0.93, 1.10)
@export var skins: Vector2 = Vector2(-0.02, 0.02)
## 0: a small one, 1: a big one (counts for two in a fight), 2: a giant, taller than the trees (a stage of its own).
@export_range(0, 2) var bulk: int = 0
## Whoever leads: when it falls the small ones around it lose heart for a moment.
@export var leads: bool = false
@export var follows: bool = false
## A dead one can be woken again (Kind.RAISE).
@export var wakes_again: bool = false
## Its voice: "<sounds>_snarl", "_roar", "_die" (Sfx), and how high. What flies when it falls (GoblinBlood.KINDS).
@export var sounds: String = "goblin"
@export var pitch: float = 1.0
@export var bleeds: StringName = &"blood"
## It floats: no footsteps, half see-through, and what it passes over doesn't matter to it.
@export var ghost: bool = false
## It comes out of the ground (clip "rise") when it appears near a hunter.
@export var rises: bool = false
## This share of its health comes back every second (fire stops that for some seconds).
@export var regrows: float = 0.0
## Water is nothing to it: it goes through ponds and rivers, faster than on land, and hides in them (docs/factions.md "In the water").
@export var swims: bool = false
## Bursts when it falls: poison all round for a moment, this far (px).
@export var bursts: float = 0.0
## Where it likes to stand from him between two attacks (nearest, farthest); 0: right by him.
@export var keeps_off: Vector2 = Vector2.ZERO
## Its shield stops this share of a blow from the front while it is up (a blunt blow opens it).
@export_range(0.0, 1.0) var guard: float = 0.0
## Nobody of its kind is at home in the forest any more: it isn't in the book until somebody meets one.
@export var gone: bool = false

@export_group("Drops")
## Each entry is rolled on death: drop_chances[i] (0..1) for drop_items[i], drop_min[i]..drop_max[i] of it.
@export var drop_items: Array[ItemData] = []
@export var drop_chances: PackedFloat32Array = PackedFloat32Array()
@export var drop_min: PackedInt32Array = PackedInt32Array()
@export var drop_max: PackedInt32Array = PackedInt32Array()

## At home on the ice: it doesn't slide on a frozen pond as the others do.
@export var sure_on_ice: bool = false

@export_group("Look")
## Animations "<anim>_<facing>" (walk, attack, death; facing south / east / north / west), or for a
## one-view monster just "walk", "attack", "death" (it is drawn the same from every side).
@export var frames: SpriteFrames
## Sprite offset from the feet (the node's position).
@export var sprite_offset: Vector2 = Vector2(0, -12)
## Faces west by mirroring the east animations.
@export var mirror_west: bool = true
## Squashes and stretches as it moves (slimes).
@export var bouncy: bool = false
## Body circle radius (collides with the world) and the shadow's width.
@export var body_radius: float = 5.0
@export var shadow_width: float = 14.0
## Height of the health bar above the feet.
@export var bar_height: float = 26.0
## Frame of the attack animation on which the hit lands (overrides attack_windup if >= 0).
@export var attack_hit_frame: int = -1


## The hit area (relative to the feet) while it faces `facing`.
func hurt_box(facing: StringName) -> Rect2:
	var side := facing in [&"east", &"west"]
	var box := hurt_side if side else hurt_front
	if not box.has_area():
		return Rect2(-body_radius, -6.0 - body_radius, body_radius * 2.0, body_radius * 2.0)
	if facing == &"west":
		box.position.x = -box.end.x
	return box


## Half width and half depth of the ground it takes up while it faces `facing`.
func ground(facing: StringName) -> Vector2:
	var half := ground_side if facing in [&"east", &"west"] else ground_front
	return half if half.x > 0.0 and half.y > 0.0 else Vector2(body_radius, body_radius * 0.7)


## How much an element hurts it (1.0 if not listed).
func multiplier(element: StringName) -> float:
	return float(multipliers.get(element, 1.0))


## Rolls the drop table once: [[ItemData, count], ...].
func roll_drops(rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for i in drop_items.size():
		var chance := drop_chances[i] if i < drop_chances.size() else 1.0
		if rng.randf() <= chance:
			var lo := drop_min[i] if i < drop_min.size() else 1
			var hi := drop_max[i] if i < drop_max.size() else lo
			out.append([drop_items[i], rng.randi_range(lo, maxi(lo, hi))])
	return out
