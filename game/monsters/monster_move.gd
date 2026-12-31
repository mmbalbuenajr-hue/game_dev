class_name MonsterMove
extends Resource
## One thing a goblin (or any monster with moves) can do: an attack, a spell, a call. MonsterData.moves lists what a kind knows; Goblin picks one that fits
## (how far his man is, how he is doing, what he did last) and plays its clip: the clip's own hit times (tools/make_goblin_moves.py) say when it lands.
## Weak goblins have one or two plain ones with a long tell; strong ones have more, linked into rows (`next`), and some only when hurt (`below`). docs/goblins.md

enum Kind {
	STRIKE, ## everybody in an arc before him: `reach`, `width` degrees
	LINE, ## a thrust, or a crack running through the ground: `reach` long, `width` px either side
	RING, ## a blow on the ground: a circle of `width` px round a point `reach` px before him
	LEAP, ## he jumps at where his man stands and comes down on it: a circle of `width` px
	SHOT, ## `count` arrows or fires, `spread` degrees apart
	GROUND, ## a circle of `width` px under his man (`count` of them, one after the other): `late` s to walk out of it
	MEND, ## heals the worst hurt of his band within `reach` by `damage`
	RAISE, ## up to `count` grunts who fell within `reach` get up again
	CHARGE, ## he runs `reach` px straight on over whoever is there; a tree or a wall stops him, and stuns him
	SPIN, ## round and round for `late` s, coming nearer
	CALL, ## a roar: `count` of `calls` come running
	HOP, ## a jump back
	CLOUD, ## something foul stays on the ground `reach` px before him: a circle of `width` px for `late` s, `damage` a second
	GLIDE, ## he is suddenly beside his man (a ghost's leap: nothing is in its way), then strikes a circle of `width` px
	RIFT, ## the ground opens along `count` lines, `spread` degrees apart, one after the other, `reach` long
}

@export var id: StringName
@export var kind: Kind = Kind.STRIKE
@export var clip: String = "chop"
## How fast the clip is played (1.2 = a shorter tell).
@export var speed: float = 1.0
@export var damage: float = 5.0
@export var reach: float = 26.0
@export var width: float = 80.0
## He does it when his man is this near / far (px between their feet).
@export var from_range: float = 0.0
@export var to_range: float = 30.0
## Seconds until he can do it again; how readily he picks it; seconds he stands open afterwards.
@export var cooldown: float = 1.5
@export var weight: float = 1.0
@export var rest: float = 0.5
## He goes on with one of these at once (ids), with this chance.
@export var next: Array[StringName] = []
@export_range(0.0, 1.0) var next_chance: float = 0.0
## Only as part of a row, never by itself.
@export var only_next: bool = false
## Only while his health is below (above) this share.
@export_range(0.0, 1.0) var below: float = 1.0
@export_range(0.0, 1.0) var above: float = 0.0
@export var count: int = 1
@export var spread: float = 14.0
@export var shot: StringName = &"arrow"
@export var shot_speed: float = 190.0
@export var late: float = 1.0
## What the blow leaves on him unless he blocks it: s of cold (slower), s of poison (`damage` / 4 a second).
@export var chill: float = 0.0
@export var poison: float = 0.0
## The colors of what it does (GoblinFx.TONES): ember, witch, grave, venom, thorn, water, blood.
@export var tone: StringName = &""
@export var calls: MonsterData
## Px a second he goes forward as it lands; how hard it throws his man back; how much the ground shakes.
@export var lunge: float = 0.0
@export var push: float = 0.0
@export var shake: float = 0.0
## The ground shows where it will land.
@export var sign: bool = false
## Degrees a second he still turns after his man while he winds up.
@export var turns: float = 140.0
