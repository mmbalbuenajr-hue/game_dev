class_name StatusEffects
extends Node
## The status effects on one combatant (a child of a Monster; any node can carry one). Handles
## buildup, stacking and refresh rules, resistances, damage-over-time ticks and expiry, and answers
## stat queries (modifier("armor"), ...). DOT ticks and crowd control go back to the owner through
## `owner_target`, which must have receive_status_tick(effect, damage_by_type, source) and
## apply_crowd_control(category, duration, source) -> float.
## Guards against runaway effects: stacks are capped, buildup can't trigger an effect that is already
## active with IGNORE, and reapply_cooldown keeps one effect from chaining back to back.

signal effect_added(effect: StatusEffectData)
signal effect_removed(effect: StatusEffectData)
## An effect that was already there was applied again (its time, stacks or length changed).
signal effect_refreshed(effect: StatusEffectData)

## The combatant these effects belong to.
var owner_target: Node
## effect id -> resistance 0..1 (1 = immune), from the owner's data.
var resistances: Dictionary = {}

## effect id -> {"data", "stacks", "left", "tick", "source"}
var _active: Dictionary = {}
## effect id -> buildup meter
var _buildup: Dictionary = {}
## effect id -> seconds before it may be applied again
var _cooldown: Dictionary = {}


## Applies `amount` of `effect` (buildup points, or stacks for effects with no buildup). Returns true
## if the effect is (now) active.
func apply(effect: StatusEffectData, amount: float = 1.0, source: Node = null, damage_type: StringName = &"",
		damage: float = INF) -> bool:
	set_process(true)
	if effect == null:
		return false
	if effect.requires_damage_type != &"" and damage_type != effect.requires_damage_type:
		return false
	if damage < effect.min_damage:
		return false
	var resist := clampf(float(resistances.get(effect.id, 0.0)), 0.0, 1.0)
	if resist >= 1.0 or float(_cooldown.get(effect.id, 0.0)) > 0.0:
		return false
	amount *= 1.0 - resist
	if effect.buildup_threshold > 0.0:
		var meter := float(_buildup.get(effect.id, 0.0)) + amount
		if meter < effect.buildup_threshold:
			_buildup[effect.id] = meter
			return _active.has(effect.id)
		_buildup[effect.id] = 0.0
		amount = 1.0
	var stacks := maxi(1, roundi(amount)) if effect.buildup_threshold <= 0.0 else 1
	if effect.kind == StatusEffectData.Kind.CROWD:
		var got := 0.0
		if owner_target and owner_target.has_method(&"apply_crowd_control"):
			got = float(owner_target.call(&"apply_crowd_control", effect.cc_category, effect.duration, source))
		if got <= 0.0:
			return false
		_add(effect, 1, got, source)
		return true
	if _active.has(effect.id):
		var e: Dictionary = _active[effect.id]
		match effect.refresh:
			StatusEffectData.Refresh.IGNORE:
				return true
			StatusEffectData.Refresh.REFRESH:
				e["left"] = effect.duration
			StatusEffectData.Refresh.ADD_STACK:
				e["stacks"] = mini(int(e["stacks"]) + stacks, effect.max_stacks)
				e["left"] = effect.duration
			StatusEffectData.Refresh.EXTEND:
				e["left"] = minf(float(e["left"]) + effect.duration, effect.max_duration)
		e["source"] = source
		effect_refreshed.emit(effect)
		return true
	_add(effect, mini(stacks, effect.max_stacks), effect.duration, source)
	return true


func _add(effect: StatusEffectData, stacks: int, duration: float, source: Node) -> void:
	_active[effect.id] = {"data": effect, "stacks": stacks, "left": duration, "tick": effect.tick_interval,
		"source": source}
	effect_added.emit(effect)


## The active effects themselves (what they bring or answer).
func active() -> Array[StatusEffectData]:
	var out: Array[StatusEffectData] = []
	for e: Dictionary in _active.values():
		out.append(e["data"])
	return out


func has(id: StringName) -> bool:
	return _active.has(id)


func stacks(id: StringName) -> int:
	return int(_active.get(id, {}).get("stacks", 0))


func time_left(id: StringName) -> float:
	return float(_active.get(id, {}).get("left", 0.0))


func buildup(id: StringName) -> float:
	return float(_buildup.get(id, 0.0))


## Sum of every active MODIFIER effect on `stat` (strength x stacks).
func modifier(stat: StringName) -> float:
	var total := 0.0
	for e: Dictionary in _active.values():
		var d: StatusEffectData = e["data"]
		if d.kind == StatusEffectData.Kind.MODIFIER and d.stat == stat:
			total += d.strength * int(e["stacks"])
		total += float(d.stats.get(stat, 0.0)) * int(e["stacks"])
	return total


func remove(id: StringName) -> void:
	if _active.has(id):
		var d: StatusEffectData = _active[id]["data"]
		_active.erase(id)
		if d.reapply_cooldown > 0.0:
			_cooldown[id] = d.reapply_cooldown
		effect_removed.emit(d)


## Removes everything (death, a full reset): no reapply cooldowns are left behind.
func clear() -> void:
	for id: StringName in _active.keys():
		var d: StatusEffectData = _active[id]["data"]
		_active.erase(id)
		effect_removed.emit(d)
	_buildup.clear()
	_cooldown.clear()


func active_ids() -> Array:
	return _active.keys()


func _process(delta: float) -> void:
	tick(delta)
	if _active.is_empty() and _buildup.is_empty() and _cooldown.is_empty():
		set_process(false) # (until something is put on it)


## Advances every effect by `delta` seconds (called each frame; tests call it directly).
func tick(delta: float) -> void:
	for id: StringName in _cooldown.keys():
		_cooldown[id] = float(_cooldown[id]) - delta
		if float(_cooldown[id]) <= 0.0:
			_cooldown.erase(id)
	for id: StringName in _buildup.keys():
		var d := _buildup_decay(id)
		_buildup[id] = maxf(float(_buildup[id]) - d * delta, 0.0)
	for id: StringName in _active.keys():
		if not _active.has(id):
			continue
		var e: Dictionary = _active[id]
		var d: StatusEffectData = e["data"]
		if d.kind == StatusEffectData.Kind.DOT and d.tick_interval > 0.0:
			e["tick"] = float(e["tick"]) - delta
			while float(e["tick"]) <= 0.0 and float(e["left"]) > 0.0:
				e["tick"] = float(e["tick"]) + d.tick_interval
				if owner_target and owner_target.has_method(&"receive_status_tick"):
					owner_target.call(&"receive_status_tick", d, {d.damage_type: d.strength * int(e["stacks"])},
						e["source"])
				if not _active.has(id):
					break
		if not _active.has(id):
			continue
		e["left"] = float(e["left"]) - delta
		if float(e["left"]) <= 0.0:
			if d.expire == StatusEffectData.Expire.REMOVE_STACK and int(e["stacks"]) > 1:
				e["stacks"] = int(e["stacks"]) - 1
				e["left"] = d.duration
			else:
				remove(id)


func _buildup_decay(id: StringName) -> float:
	if _active.has(id):
		return (_active[id]["data"] as StatusEffectData).buildup_decay
	return 10.0
