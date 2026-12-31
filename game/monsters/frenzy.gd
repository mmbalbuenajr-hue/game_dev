class_name Frenzy
extends Node
## When night falls the monsters go into a frenzy until dawn (docs/factions.md "Frenzy"): tougher, faster, they strike harder and more often and notice him from
## further away, and their eyes glare red (FrenzyEyes). One after the other turns within some seconds. Every PC works it out by itself from the clock, which is
## the same for all. Giants a little less: they are hard enough. Group: frenzy; made by Main.

const HEALTH := 1.3
const HARM := 1.25
const SPEED := 1.12
const PACE := 1.15 ## how fast they strike, and strike again
const SIGHT := 1.35
const POISE := 1.2
const BOSS := 0.5 ## share of all that for giants and other bosses
const SPREAD := 7.0 ## s after nightfall until the last has turned
const RED := Color(1.0, 0.16, 0.08)

static var _lifted: Dictionary = {} # data -> what it is by night

var _was: bool = true # (who loads a game at night is not told)


func _init() -> void:
	name = "Frenzy"
	add_to_group(&"frenzy")


func _ready() -> void:
	(_night_layer() if _night_layer() else get_parent()).add_child(FrenzyEyes.new())


func _night_layer() -> Node:
	var map := get_tree().get_first_node_in_group(&"world_ground")
	return map.get_parent().get_node_or_null(^"NightFX") if map else null


func _process(_delta: float) -> void:
	var on := is_on(get_tree())
	if on and not _was and Engine.get_process_frames() > 60:
		var me := get_tree().get_first_node_in_group(&"player") as Player
		if me:
			SeasonCard.announce(get_tree(), "Night falls", "Their eyes burn red. Monsters are stronger until dawn.", Color("e0503a"), null, true)
			Sfx.play(self, &"wolf_howl", me.global_position + Vector2(-260, -160), -6.0, 0.85, 460.0)
	_was = on


static func is_on(tree: SceneTree) -> bool:
	var clock := tree.root.get_node_or_null(^"GameClock")
	return clock != null and clock.call(&"is_night")


## Does he turn at all? Not an egg, nor another hunter in a duel.
static func takes(m: Monster) -> bool:
	return not m is KnightFoe and m.data.body != "egg"


## Looks whether it is time for him to turn, or to calm down (Monster, now and then).
static func mind(m: Monster) -> void:
	var on := is_on(m.get_tree()) and takes(m)
	if on and not m.frenzied:
		var clock := m.get_tree().root.get_node(^"GameClock")
		on = float(clock.get(&"elapsed")) - float(clock.call(&"phase_start", &"night")) >= absf(sin(m.global_position.x * 0.37 + m.get_index())) * SPREAD
	if on == m.frenzied or m.state == Monster.State.DEAD:
		return
	turn(m, on)


static func turn(m: Monster, on: bool) -> void:
	m.frenzied = on
	var share := m.health / maxf(m.data.max_health, 0.1)
	var firm := m.poise / maxf(m.data.max_poise, 0.1)
	if on:
		m.calm = m.data
		m.data = lift(m.data)
	elif m.calm:
		m.data = m.calm
	m.health = share * m.data.max_health
	m.poise = firm * m.data.max_poise
	if on and m is Goblin and m.visible and m._on_screen(20.0):
		(m as Goblin).say(&"goblin_snarl")


## The kind's data by night (made once each).
static func lift(d: MonsterData) -> MonsterData:
	if not _lifted.has(d):
		var k := BOSS if d.is_boss or d.bulk == 2 else 1.0
		var e := d.duplicate() as MonsterData
		e.max_health = d.max_health * lerpf(1.0, HEALTH, k)
		e.chase_speed = d.chase_speed * lerpf(1.0, SPEED, k)
		e.aggro_radius = d.aggro_radius * (SIGHT if k == 1.0 else 1.0)
		e.leash_radius = d.leash_radius * (1.2 if k == 1.0 else 1.0)
		e.max_poise = d.max_poise * lerpf(1.0, POISE, k)
		e.attack_cooldown = d.attack_cooldown / lerpf(1.0, PACE, k)
		_lifted[d] = e
	return _lifted[d]


## What a blow from `who` is worth now, times.
static func harm(who: Node) -> float:
	var m := who as Monster
	return 1.0 if m == null or not m.frenzied else lerpf(1.0, HARM, BOSS if m.data.is_boss or m.data.bulk == 2 else 1.0)


static func pace(m: Monster) -> float:
	return 1.0 if not m.frenzied else lerpf(1.0, PACE, BOSS if m.data.is_boss or m.data.bulk == 2 else 1.0)
