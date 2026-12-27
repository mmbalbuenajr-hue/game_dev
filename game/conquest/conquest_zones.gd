class_name ConquestZones
extends RefCounted
## The changed ground of one fight: where it lies, whose it is, how long it stays.
## Events: ["zone", index, kind, side, tile, radius, ticks]  ["gone", index]

const EVERY := 10 ## ticks between two times it works
const MOST := 14 ## at once: the oldest goes first

class Zone:
	var index: int
	var data: FigurineZone
	var side: int
	var by: int ## the unit that made it
	var tile: Vector2i
	var radius: int
	var left: int ## ticks
	var grow_at: int = -1
	var power: int = 100
	var done: Dictionary = {} ## unit id -> true

var list: Array[Zone] = []
var _made: int = 0


func lay(f: ConquestFight, kind: StringName, by: ConquestUnit, tile: Vector2i, radius: int, ticks: int, power: int = 100) -> void:
	var d := ConquestBook.zone(kind)
	if d == null:
		return
	if d.blocks:
		radius = 0
		if not f.nav.is_free(tile):
			return
	_meet_fire(f, d, by, tile, radius)
	for z in list: # the same again on the same spot only lasts longer
		if z.data == d and z.side == by.side and z.tile == tile and z.radius >= radius:
			z.left = maxi(z.left, ticks)
			f.happened(["zone", z.index, String(kind), z.side, tile, z.radius, z.left])
			return
	if list.size() >= MOST:
		_remove(f, 0)
	var z := Zone.new()
	z.index = _made
	_made += 1
	z.data = d
	z.side = by.side
	z.by = by.id
	z.tile = tile
	z.radius = radius
	z.left = ticks
	z.power = power
	if d.grows:
		z.grow_at = ticks / 2
	list.append(z)
	if d.blocks:
		f.nav.shut(tile, 1 - by.side, 1)
	f.happened(["zone", z.index, String(kind), z.side, tile, radius, ticks])


func pass_tick(f: ConquestFight) -> void:
	for i in range(list.size() - 1, -1, -1):
		var z := list[i]
		z.left -= 1
		if z.left == z.grow_at:
			z.radius += 1
			f.happened(["zone", z.index, String(z.data.id), z.side, z.tile, z.radius, z.left])
		if (z.left + z.index) % EVERY == 0:
			_work(f, z)
		if z.left <= 0:
			_remove(f, i)
			_fall_down(f, z)
		elif z.data.follows and z.left % 20 == 0:
			_follow(f, z)


func _remove(f: ConquestFight, i: int) -> void:
	var z := list[i]
	f.happened(["gone", z.index])
	list.remove_at(i)
	if z.data.blocks:
		f.nav.shut(z.tile, 1 - z.side, -1)


## A pillar falls on whoever stands beside it.
func _fall_down(f: ConquestFight, z: Zone) -> void:
	if z.data.at_end.is_empty():
		return
	f.happened(["fell_down", z.index, String(z.data.id), z.side, z.tile])
	for u in f.foes_near(z.side, z.tile, z.radius + 1):
		_give(f, z, f.units[z.by], u, z.data.at_end)


## One tile nearer to the friend who needs it most.
func _follow(f: ConquestFight, z: Zone) -> void:
	var to: ConquestUnit = null
	for u in f.units:
		if u.alive and u.side == z.side and not u.called and u.hurt_share() > 100 and (to == null or u.hurt_share() > to.hurt_share()):
			to = u
	if to and to.cell != z.tile:
		z.tile = f.nav.ways(z.tile, to.cell, z.side)[0]
		f.happened(["zone", z.index, String(z.data.id), z.side, z.tile, z.radius, z.left])


## An axe goes through the walls and traps of the other side.
func cut_down(f: ConquestFight, side: int, tile: Vector2i, round_: int) -> int:
	var n := 0
	for i in range(list.size() - 1, -1, -1):
		var z := list[i]
		if z.side != side and (z.data.blocks or z.data.ends_when_used) and f.nav.gap(z.tile, tile) <= round_:
			_remove(f, i)
			n += 1
	return n


## Fire and poison: a short, hot cloud. It hurts the enemies of whoever brought the fire.
func _meet_fire(f: ConquestFight, d: FigurineZone, by: ConquestUnit, tile: Vector2i, radius: int) -> void:
	if d.lights:
		lit(f, by, tile, radius)
	elif d.burns:
		for z in list:
			if z.data.lights and f.nav.gap(z.tile, tile) <= z.radius + radius and (z.side != by.side or not d.foes.is_empty()):
				_cloud(f, f.units[z.by], tile)
				return


func lit(f: ConquestFight, by: ConquestUnit, tile: Vector2i, radius: int) -> void:
	for i in range(list.size() - 1, -1, -1):
		var z := list[i]
		if z.data.burns and f.nav.gap(z.tile, tile) <= z.radius + radius and (z.side != by.side or not z.data.foes.is_empty()):
			_remove(f, i)
			_cloud(f, by, z.tile)
			return


func _cloud(f: ConquestFight, by: ConquestUnit, tile: Vector2i) -> void:
	f.happened(["react", "cloud", by.id, 1, tile])
	lay(f, &"cloud", by, tile, 1, f.ticks(2.0))


func _work(f: ConquestFight, z: Zone) -> void:
	var by := f.units[z.by]
	for u in f.units:
		if not u.alive or u.has(&"under") or f.nav.gap(u.cell, z.tile) > z.radius + z.data.wide:
			continue
		if u.side == z.side:
			if not z.data.friends.is_empty() and ConquestAbilities.fits(f, by, u, z.data.friends_are):
				_give(f, z, by, u, z.data.friends)
		elif not z.data.foes.is_empty() and not (z.data.once and z.done.has(u.id)):
			z.done[u.id] = true
			if z.data.bursts > 0:
				f.happened(["fell_down", z.index, String(z.data.id), z.side, z.tile])
				for o in f.foes_near(z.side, z.tile, z.data.bursts):
					_give(f, z, by, o, z.data.foes)
				z.left = 0
				return
			_give(f, z, by, u, z.data.foes)
			if z.data.ends_when_used:
				z.left = 0
				return


func _give(f: ConquestFight, z: Zone, by: ConquestUnit, u: ConquestUnit, effects: Array[FigurineEffect]) -> void:
	var quick := u.side != z.side and u.data.is_quick() # (they are through before it closes)
	if quick:
		if u.charging: # at full gallop
			return
		ConquestStatus.give(f, u, &"swift", 1.5, 0.4, u) # out of here, and at whoever did this!
		ConquestStatus.give(f, u, &"haste", 2.0, 0.35, u)
		ConquestStatus.give(f, u, &"might", 2.0, 0.25, u)
	for x in effects:
		if x.only != &"" and not ConquestAbilities.fits(f, by, u, x.only):
			continue
		if x.kind == FigurineEffect.Kind.DAMAGE:
			f.hurt(by, u, by.damage * roundi(x.power * z.power * (0.5 if quick else 1.0)) / 100, by.data.damage_kind)
		elif quick and x.kind == FigurineEffect.Kind.STATUS:
			ConquestStatus.give(f, u, x.status, x.seconds * 0.4, x.power, by)
		elif x.kind == FigurineEffect.Kind.HEAL:
			f.heal(by, u, by.damage * roundi(x.power * z.power) / 100)
		else:
			ConquestAbilities._do(f, by, u, x, z.tile)


## Is there ground of the other side that harms whoever of `side` stands on `tile`?
func harms(f: ConquestFight, side: int, tile: Vector2i) -> bool:
	for z in list:
		if z.side != side and not z.data.foes.is_empty() and not z.data.ends_when_used and f.nav.gap(tile, z.tile) <= z.radius + z.data.wide:
			return true
	return false


## Does ground of his own side lie there (a kind, or any)?
func helps(f: ConquestFight, side: int, tile: Vector2i) -> bool:
	for z in list:
		if z.side == side and f.nav.gap(tile, z.tile) <= z.radius:
			return true
	return false
