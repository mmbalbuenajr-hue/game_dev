class_name MonsterData
extends Resource
## One kind of monster (designer-editable .tres in data/monsters/): how tough it is, how it hunts,
## what hurts it (per-element damage multipliers) and what it drops.
## Damage rule: effective_hit = base_damage x multipliers[element] (missing element: 1.0).

@export var id: StringName
@export var display_name: String = ""

@export_group("Toughness")
@export var max_health: float = 20.0
## element (&"blunt", &"slash", &"pierce", &"fire"...) -> multiplier. 2.0 = weak to it, 0.5 = resists it.
@export var multipliers: Dictionary = {}
## How far it is pushed back when hit (pixels per second of knockback; 0 = immovable).
@export var knockback: float = 120.0

@export_group("Hunting")
@export var damage: float = 5.0
@export var wander_speed: float = 20.0
@export var chase_speed: float = 40.0
## Notices the player within this many pixels (and gives up past leash_radius from home).
@export var aggro_radius: float = 80.0
@export var leash_radius: float = 220.0
## Starts an attack within this many pixels; the hit lands if the player is still within hit_reach.
@export var attack_range: float = 16.0
@export var hit_reach: float = 22.0
## Seconds between attacks, and from the start of an attack to the moment it hits (the tell).
@export var attack_cooldown: float = 1.5
@export var attack_windup: float = 0.35
## Lunges toward the player when it attacks (pixels per second, 0 = stays put).
@export var lunge_speed: float = 0.0

@export_group("Drops")
## Each entry is rolled on death: drop_chances[i] (0..1) for drop_items[i], drop_min[i]..drop_max[i] of it.
@export var drop_items: Array[ItemData] = []
@export var drop_chances: PackedFloat32Array = PackedFloat32Array()
@export var drop_min: PackedInt32Array = PackedInt32Array()
@export var drop_max: PackedInt32Array = PackedInt32Array()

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
