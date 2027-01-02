class_name AttackData
extends Resource
## One attack (designer-editable .tres in data/attacks/): what it looks like, when it hits, how much
## health and poise damage it deals, of which damage types, how it is delivered (melee swing,
## projectile, multi-hit, area, persistent zone) and what it applies (crowd control, status effects).
## Every weapon class builds its moves from these; every delivery goes through DamageCalc.
## Timing is in animation frames of `animation` ("<animation>_<facing>" in the player's SpriteFrames).

enum Delivery { MELEE, PROJECTILE, MULTI_HIT, AREA, ZONE }
enum Shape { ARC, LINE, CIRCLE }
## Which equipped weapon supplies the base damage (shield attacks use the shield).
enum Source { PRIMARY, SECONDARY }

@export var id: StringName
@export var display_name: String = ""
## What it does, for the menu's Combo Skills page.
@export_multiline var description: String = ""
## &"light" or &"heavy" (the input that performs it; weapon classes may add others).
@export var input: StringName = &"light"
@export var source: Source = Source.PRIMARY

@export_group("Animation")
@export var animation: StringName = &"attack_strike"
## Playback speed (1 = the clip's own frame rate and per-frame timing).
@export var speed_scale: float = 1.0
## Animation events by frame: {frame: [names]} (e.g. {5: [&"swoosh"]}); the Player emits
## attack_event(name, attack) on that frame. Finishers hook their effects here.
@export var events: Dictionary = {}
@export var effect: StringName = &"" ## SkillEffect strip shown on the first hit (slash, thrust...)
@export var sound: StringName = &"" ## SFX set played on the first hit frame
@export var swing_sound: StringName = &"" ## SFX set played as the swing starts
## Said in a chat bubble over his head as it starts (special skills: "SHIELD SLAM!"); empty = none.
@export var callout: String = ""
## Frames (first, last) during which the weapon leaves a trail (WeaponTrail); x < 0 = none.
@export var trail_frames: Vector2i = Vector2i(-1, -1)
@export var trail_color: Color = Color(0.92, 0.96, 1.0)
## How far up the blade the trail begins (0 = at the grip: a thick band, 0.35 = the outer part only) and
## how long it lingers. `trail_arc` rounds the band between two frames of the clip (big, fast swings).
@export_range(0.0, 0.9) var trail_inner: float = 0.35
@export var trail_seconds: float = 0.13
@export var trail_arc: bool = false

## Throws metal sparks off a target that wears armor.
@export var armor_sparks: bool = false

@export_group("Damage")
@export var delivery: Delivery = Delivery.MELEE
## Health damage = the source weapon's base_damage x damage_scale, split over damage types by
## damage_split ({type: share}); empty split = the weapon's own element.
@export var damage_scale: float = 1.0
@export var damage_split: Dictionary = {}
## Flat extra damage by type, added on top (elemental add-ons: {&"fire": 2.0}).
@export var extra_damage: Dictionary = {}
@export var poise_damage: float = 10.0
## Fraction (0..1) of the target's armor ignored by this hit only.
@export_range(0.0, 1.0) var armor_penetration: float = 0.0
## Compared with the target's stagger / interruption resistance: higher interrupts tougher foes.
@export var stagger_power: float = 1.0
## Push on the target (pixels per second), scaled by its knockback diminishing returns.
@export var knockback: float = 120.0
## Crowd control applied on hit (&"stun", &"root"...; empty = none) and its full duration.
@export var crowd_control: StringName = &""
@export var cc_duration: float = 0.0
## Extra poise damage (a fraction: 0.5 = +50%) against a target caught winding up or attacking, so an
## interrupting attack pays off most against aggressive foes.
@export var interrupt_poise_bonus: float = 0.0
## Status effects applied on hit, with the amount for each (buildup, or stacks for instant ones).
@export var status_effects: Array[StatusEffectData] = []
@export var status_amounts: PackedFloat32Array = PackedFloat32Array()

## x its harm, its poise damage and the time of its crowd control against another hunter, and x its harm against monsters (fine tuning: docs/weapons.md).
@export_range(0.0, 3.0) var hunters_harm: float = 1.0
@export_range(0.0, 3.0) var hunters_control: float = 1.0
@export_range(0.0, 3.0) var monsters_harm: float = 1.0

@export_group("Hit area")
## Frames on which the hit area is active. More than one frame = a multi-hit attack (each target can
## be hit once per listed frame).
@export var hit_frames: PackedInt32Array = PackedInt32Array([3])
@export var shape: Shape = Shape.ARC
## ARC / CIRCLE radius, LINE length (pixels from his chest).
@export var reach: float = 26.0
## ARC: degrees each side of the aim.
@export var arc_degrees: float = 75.0
## How far before him its middle lies, px (a slam that strikes the ground in front of him).
@export var ahead: float = 0.0
## LINE: half width.
@export var width: float = 7.0
## Most targets one hit frame can damage (0 = all in the area).
@export var max_targets: int = 0

## A blow that travels: from his right to his left (the Shield Sweep: falling numbers) or the other way (the Crescent Slash: rising). How far it has come on each of the hit_frames, in degrees from
## the aim (+ = his right). Whoever it passes is hit then, and only once. Empty = the whole area is struck at every hit frame.
@export var sweep: PackedFloat32Array = PackedFloat32Array()
## What its push counts as for CrowdControlRules: &"throw" doesn't grow weaker by the small pushes of the blows before it.
@export var knock_category: StringName = &"knockback"

@export_group("Movement")
## Steps this far toward the aim over move_frames (x = first frame, y = last): the lunge is part of the
## animation, so the body moves with the drawn step.
@export var move_distance: float = 0.0
@export var move_frames: Vector2i = Vector2i(0, 0)
## Which way he steps, in degrees from the aim (0 = toward it, -90 = to his left).
@export var move_angle: float = 0.0

@export_group("Flow")
## Frame from which the next attack input is remembered (buffered), and frame from which the next
## attack may start (the rest of this one is cancelled). -1 = only after it ends.
@export var buffer_from_frame: int = 2
@export var cancel_from_frame: int = -1
## Seconds the game freezes the attacker and the target on a hit (weight), and camera shake strength.
@export var hitstop: float = 0.05
@export var camera_shake: float = 0.0

@export_group("Projectile")
@export var projectile_texture: Texture2D
@export var projectile_speed: float = 220.0
@export var projectile_range: float = 200.0
## How many targets it passes through after the first (0 = stops at the first).
@export var projectile_pierce: int = 0
@export var projectile_count: int = 1
## Degrees between projectiles when projectile_count > 1.
@export var projectile_spread: float = 10.0

@export_group("Zone")
## AREA: one burst of radius `reach` around the impact point. ZONE: stays for zone_duration and hits
## everything inside every zone_tick seconds.
@export var zone_duration: float = 3.0
@export var zone_tick: float = 0.5

## The Elements id whose Crushing Slash this is (ElementSlash; its `field` is the line it runs on through).
@export var look: StringName = &""
## Health the attacker gets back for each foe it hits (ElementSlash).
@export var gives_health: float = 0.0
## How fast a field draws who is in it toward its middle, px a second (ElementSlam).
@export var pull: float = 0.0
## An attack that goes on by itself round the spot where this one hit (the Storm Slam's electric field): it strikes every
## zone_tick seconds for zone_duration, out to its `reach`, and everything inside is under `field_status` meanwhile.
@export var field: AttackData
@export var field_status: StatusEffectData

@export_group("Skill")
## Takes the place of damage_scale against a foe whose poise is broken at the moment it lands (Execution). 0 = no difference.
@export var broken_scale: float = 0.0
## Frames (first, last) in which his shield stands before him: a foe's blow from the front loses `front_guard` of its harm and doesn't break the skill
## off (one from behind does). x < 0 = never.
@export var guard_frames: Vector2i = Vector2i(-1, -1)
@export_range(0.0, 0.9) var front_guard: float = 0.0
## What he goes on with when a blow has met the guard, once (Vengeful Guard: an attack without a blow, which gives him the boon Vengeance).
@export var counter: AttackData
## Frames (first, last) in which he rams whoever is in his hit area, each once, all the way (Shield Charge). hit_frames is empty then. x < 0 = never. With a
## damage_scale of 0 they are only pushed aside and marked with its status_effects.
@export var ram_frames: Vector2i = Vector2i(-1, -1)
## What it gives him (a StatusEffects on him, Player.boons) on the frame of its &"give" event, and every other hunter within `gives_radius` px.
@export var gives: StatusEffectData
@export var gives_radius: float = 0.0

@export_group("Weapon classes")
## What is seen of it (WeaponFx: &"arc", &"slam", &"line", &"rise", &"thrust", &"flurry", &"rush", &"boon" ...; a projectile's own look: ShotFx). Attacks with one
## have a form for every element that is worked out from what the element does (WeaponForms), no file of their own.
@export var show: StringName = &""
## What its blow looks like by size (1 = as large as it reaches).
@export var show_size: float = 1.0
## How much of the extra harm in the weapon (its element) goes along: with many small blows each has its share. < 0 = as much as damage_scale.
@export var extra_share: float = 1.0
## The same foe struck again by the same attack (its next hit frame, the next arrow of a volley): x the harm, and with `first_only` no more poise damage, push,
## crowd control or status.
@export var again_share: float = 1.0
@export var first_only: bool = false
## x the harm on its last hit frame (Hundred Fists: the last one counts).
@export var last_scale: float = 1.0
## x the harm of each one it goes through after the first (a thrust down a line, an arrow that pierces).
@export var through_share: float = 1.0
## Farther from him than tip_from px it does tip_scale x the harm (a spear's point).
@export var tip_from: float = 0.0
@export var tip_scale: float = 1.0
## x the harm from behind, against one that comes at him, and against one that has the status `if_status`.
@export var rear_scale: float = 1.0
@export var coming_scale: float = 1.0
@export var if_status: StringName = &""
@export var status_scale: float = 1.0
## Throws those who can be thrown this high (px), and how hard it drags them toward him, px a second.
@export var launch: float = 0.0
@export var draws: float = 0.0
## It happens where he points, at most this far away (0 = before him), and so long after he let it go.
@export var place_range: float = 0.0
@export var place_delay: float = 0.0
## His step goes where his keys point (else by move_angle); with `blink` he is there at once, never through anything solid.
@export var move_by_keys: bool = false
@export var blink: bool = false
## A boon that hastens (StatusEffectData.stats haste) works on it.
@export var can_haste: bool = false

@export_group("Arts")
## A skill with a mind of its own (docs/arts.md): what it does is a WeaponArt (its script by weapon: DaggerArts ...), which asks for its numbers by name. The skill tree
## changes those numbers, never the script (Player.skill_mods).
@export var art: StringName = &""
@export var numbers: Dictionary = {}
## Pressed again within `next_for` seconds the same key does this instead, free and at once (the knives come home).
@export var next_skill: AttackData
@export var next_for: float = 0.0
## How many marks each blow of it leaves (WeaponClass.marks).
@export var leaves: int = 1

@export_group("Combo")
## Set on finisher attacks (the 3rd hit of a Sword & Shield combo): the input sequence, e.g. "LLH".
@export var finisher_sequence: String = ""


## The damage split for a hit with `weapon` (its element when the attack gives none).
func split_for(weapon: ItemData) -> Dictionary:
	if not damage_split.is_empty():
		return damage_split
	return {weapon.element if weapon else DamageTypes.BLUNT: 1.0}


func status_amount(i: int) -> float:
	return status_amounts[i] if i < status_amounts.size() else 1.0
