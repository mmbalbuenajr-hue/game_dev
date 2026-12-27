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
	for z in list: # the same again on the same spot only lasts longer
		if z.data == d and z.side == by.side and z.tile == tile and z.radius >= radius:
			z.left = maxi(z.left, ticks)
			f.happened(["zone", z.index, String(kind), z.side, tile, z.radius, z.left])
			return
	if list.size() >= MOST:
		f.happened(["gone", list[0].index])
		list.remove_at(0)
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
			f.happened(["gone", z.index])
			list.remove_at(i)


func _work(f: ConquestFight, z: Zone) -> void:
	var by := f.units[z.by]
	for u in f.units:
		if not u.alive or f.nav.gap(u.cell, z.tile) > z.radius:
			continue
		if u.side == z.side:
			if not z.data.friends.is_empty() and ConquestAbilities.fits(f, by, u, z.data.friends_are):
				_give(f, z, by, u, z.data.friends)
		elif not z.data.foes.is_empty() and not (z.data.once and z.done.has(u.id)):
			z.done[u.id] = true
			_give(f, z, by, u, z.data.foes)
			if z.data.ends_when_used:
				z.left = 0
				return


func _give(f: ConquestFight, z: Zone, by: ConquestUnit, u: ConquestUnit, effects: Array[FigurineEffect]) -> void:
	for x in effects:
		if x.kind == FigurineEffect.Kind.DAMAGE:
			f.hurt(by, u, by.damage * roundi(x.power * z.power) / 100, by.data.damage_kind)
		elif x.kind == FigurineEffect.Kind.HEAL:
			f.heal(by, u, by.damage * roundi(x.power * z.power) / 100)
		else:
			ConquestAbilities._do(f, by, u, x, z.tile)


## Is there ground of the other side that harms whoever of `side` stands on `tile`?
func harms(f: ConquestFight, side: int, tile: Vector2i) -> bool:
	for z in list:
		if z.side != side and not z.data.foes.is_empty() and not z.data.ends_when_used and f.nav.gap(tile, z.tile) <= z.radius:
			return true
	return false


## Does ground of his own side lie there (a kind, or any)?
func helps(f: ConquestFight, side: int, tile: Vector2i) -> bool:
	for z in list:
		if z.side == side and f.nav.gap(tile, z.tile) <= z.radius:
			return true
	return false
