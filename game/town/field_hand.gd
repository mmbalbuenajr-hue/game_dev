class_name FieldHand
extends RefCounted
## One of the townsfolk while he works in the fields (docs/farm.md "The work"): he gets a list of small acts from FieldWork.plan and does them one after
## the other: go there, so many strokes, take it up, carry it, set it down. How each work looks is STYLES: which frames of his clips, how long each,
## and where his tool points. Guests see the same strokes from the name of the style alone (`show`).

## clip, its frames, s per frame, the tool's angle in each (0 ahead of him, 90 down), which one strikes, its sound.
const STYLES := {
	&"reap": {"clip": "tool_dig", "frames": [4, 1, 2, 3, 3, 1], "beat": 0.13, "angles": [-15, 12, 48, 88, 112, 60], "hit": 3, "sound": &"grass_rustle"},
	&"hoe": {"clip": "tool_dig", "frames": [5, 4, 1, 2, 3, 3], "beat": 0.15, "angles": [4, 20, 44, 60, 84, 100], "hit": 3, "sound": &"puddle_step"},
	&"spade": {"clip": "tool_dig", "frames": [0, 1, 2, 3, 4, 6], "beat": 0.17, "angles": [80, 74, 66, 60, 30, 6], "hit": 2, "sound": &"puddle_step"},
	&"pull": {"clip": "tool_dig", "frames": [4, 1, 2, 3, 2, 4], "beat": 0.17, "angles": [], "hit": 4, "sound": &"pluck"},
	&"tie": {"clip": "tool_dig", "frames": [1, 2, 3, 2], "beat": 0.19, "angles": [], "hit": 2, "sound": &"grass_rustle"},
	&"fork": {"clip": "tool_dig", "frames": [1, 2, 4, 5, 6, 7], "beat": 0.15, "angles": [50, 58, 20, -12, -48, 10], "hit": 4, "sound": &"grass_rustle"},
	&"thresh": {"clip": "tool_chop", "frames": [0, 1, 2, 3, 4, 5], "beat": 0.13, "angles": [-40, -95, -110, -35, 22, 26], "hit": 4, "sound": &"trunk_knock"},
	&"cast": {"clip": "attack_strike", "frames": [0, 1, 3, 4, 6, 7], "beat": 0.085, "angles": [], "hit": 3, "sound": &"grass_rustle"},
	&"reach": {"clip": "tool_chop", "frames": [0, 1, 2, 1, 7], "beat": 0.2, "angles": [], "hit": 2, "sound": &"pluck"},
	&"shock": {"clip": "tool_chop", "frames": [0, 1, 1, 2, 1, 2, 1, 2], "beat": 0.15, "angles": [], "hit": 1, "sound": &"grass_rustle", "hop": [0, -4, -6, -3, 0, 0, 0, 0]}, # both hands to his head, and a jump
	&"rage": {"clip": "attack_strike", "frames": [1, 2, 1, 2, 4, 5], "beat": 0.11, "angles": [], "hit": 4, "sound": &"grass_rustle", "hop": [-1, -3, -1, 0, 0, 0]}, # he shakes his fist and stamps
	&"set": {"clip": "tool_dig", "frames": [4, 1, 3, 1, 4], "beat": 0.15, "angles": [], "hit": 2, "sound": &"grass_rustle"},
	&"pour": {"clip": "idle", "frames": [0, 1, 2, 3, 4, 5], "beat": 0.16, "angles": [], "hit": 2, "sound": &"water_plop"},
}
const CREEP := 46.0

var m: Townsman
var work: FieldWork
var acts: Array = []
var act: Array = []
var style: StringName = &""
var basket: Dictionary = {} ## what he has gathered: {crop, n}
var trip: bool = false ## he is out with a load
var _t: float = 0.0
var _hits: int = 0
var _struck: bool = false
var _going: bool = false


func _init(who: Townsman, work_: FieldWork) -> void:
	m = who
	work = work_


## A piece of his work. False when there is nothing for him to do here.
func tick(delta: float) -> bool:
	if act.is_empty():
		if acts.is_empty():
			work.release(m)
			acts = work.plan(self)
			if acts.is_empty():
				return false
		act = acts.pop_front()
		_t = 0.0
		_hits = 0
		_struck = false
		_going = false
	match act[0]:
		"go":
			_go(act[1], float(act[2]) if act.size() > 2 else 3.0, delta)
		"do":
			_stroke(act[1], act[2], act[3], act[4] if act.size() > 4 else Callable(), delta)
		"face":
			m.knight.facing = act[1]
			m.stand()
			next()
		"load":
			m.carry_load(act[1])
			next()
		"hold":
			m.hold(Settlement.item(act[1]) if act[1] != &"" else null)
			next()
		"wait":
			m.stand()
			_t += delta
			if _t >= float(act[1]):
				next()
		"call":
			var f: Callable = act[1]
			next()
			f.call()
		"run":
			_t += delta
			if (act[1] as Callable).call(delta):
				next()
	return true


func next() -> void:
	act = []
	if style != &"":
		style = &""
		rest(m.knight)


## He stops, whatever he was at.
func stop() -> void:
	acts.clear()
	next()
	_going = false
	trip = false
	var made := CharacterRig.of(m.knight)
	if made and made.grip == &"push" and m._held_id == "": # (he lets go of the plough)
		made.grip = &""


func _go(to: Vector2, reach: float, delta: float) -> void:
	var at := m.knight.position
	var far := at.distance_to(to)
	if far <= maxf(reach, 1.5):
		m.stand()
		next()
		return
	if far < CREEP and work.open_between(at, to) or _going and far < 26.0:
		creep(to, delta, Townsman.SPEED * 0.8)
		return
	if _going and _t < 3.0: # (as near as the way led)
		_t += delta
		if far < maxf(reach, 34.0):
			next()
			return
	if _hits >= 3:
		stop()
		m.rest_a_while(2.0)
		return
	_hits += 1
	_going = true
	m.go(to, maxf(reach, 12.0), Townsman.Do.WORK)


func creep(to: Vector2, delta: float, speed: float) -> void:
	var step := to - m.knight.position
	m.knight.position += step.limit_length(speed * delta)
	if step.length() > 0.8:
		m.knight.facing = Player.facing_from(step)
	m.play("walk")


func _stroke(what: StringName, many: int, tool: StringName, on_hit: Callable, delta: float) -> void:
	if style != what:
		style = what
		m.hold(Settlement.item(tool) if tool != &"" else null)
	var s: Dictionary = STYLES[what]
	_t += delta * (0.92 + 0.05 * (absi(hash(m.data.id)) % 4))
	var at := int(_t / float(s["beat"]))
	show(m.knight, what, _t / float(s["beat"]))
	if at >= int(s["hit"]) and not _struck:
		_struck = true
		if m.knight.visible:
			m.knight.play_sound(s["sound"])
		if on_hit.is_valid():
			on_hit.call()
		if act.is_empty(): # (that was the last of it)
			return
	if at >= (s["frames"] as Array).size():
		_t = 0.0
		_struck = false
		_hits += 1
		if many > 0 and _hits >= many:
			next()


# ---------------------------------------------------------------- how it looks

## A style on somebody's figure, `beats` into it (2.5 = halfway from its third frame to its fourth: he moves smoothly between them).
static func show(knight: Player, what: StringName, beats: float) -> void:
	var s: Dictionary = STYLES[what]
	var n := (s["frames"] as Array).size()
	var i := posmod(int(beats), n)
	var j := (i + 1) % n
	var part := smoothstep(0.0, 1.0, beats - floorf(beats))
	var sprite := knight.sprite
	var clip := StringName("%s_%s" % [s["clip"], knight.facing])
	if sprite.animation != clip:
		sprite.animation = clip
	sprite.pause()
	var angles: Array = s["angles"]
	if knight.rig:
		knight.rig.posed = not angles.is_empty()
		if knight.rig.posed:
			knight.rig.pose = tool_pose(knight.facing, lerpf(float(angles[i]), float(angles[j]), part))
	var frame := int((s["frames"] as Array)[i])
	if sprite.frame != frame:
		sprite.frame = frame
	var hop := lerpf(float((s["hop"] as Array)[i]), float((s["hop"] as Array)[j]), part) if s.has("hop") else 0.0
	var made := CharacterRig.of(knight)
	if made:
		made.posed = [String(s["clip"]), int((s["frames"] as Array)[i]), int((s["frames"] as Array)[j]), part, hop]
	else:
		sprite.position.y = hop
	if knight.rig:
		knight.rig.refresh()


static func rest(knight: Player) -> void:
	knight.sprite.position.y = 0.0
	if CharacterRig.of(knight):
		CharacterRig.of(knight).posed = []
	if knight.rig:
		knight.rig.posed = false
	knight.sprite.play(StringName("idle_%s" % knight.facing))


## A tool that points `angle` degrees below straight ahead, as it looks from here: Vector3(angle on the screen, behind him?, how long).
static func tool_pose(facing: StringName, angle: float) -> Vector3:
	var turn: float = {&"east": 0.0, &"south_east": 45.0, &"south": 90.0, &"south_west": 135.0, &"west": 180.0, &"north_west": 225.0, &"north": 270.0, &"north_east": 315.0}.get(facing, 0.0)
	var ahead := cos(deg_to_rad(angle))
	var v := Vector2(cos(deg_to_rad(turn)) * ahead, sin(deg_to_rad(turn)) * ahead * 0.62 + sin(deg_to_rad(angle)) * 0.88)
	return Vector3(rad_to_deg(v.angle()), 1.0 if String(facing).begins_with("north") else 0.0, clampf(v.length(), 0.45, 1.0))
