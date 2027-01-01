class_name Mount
extends CharacterBody2D
## An animal to ride (MountData; docs/mounts.md). Every player has one of his own; it lives by the town's stable
## (Stable) and stays where he leaves it. Group `mount` is this player's, `mounts` everyone's.
##
## F beside it: up. WASD rides, Shift gallops on the animal's own stamina (the stamina orb shows it meanwhile). F: down
## again (at a gate F opens the gate). Drawing his weapons he jumps off. A hard blow throws him, and the horse shies.
## It won't go into houses, up stairs or into water. H (`whistle`): it comes running from wherever it is.
##
## Drawing: the animal on a holder sorted just behind the rider, its head and neck (`_front`) just before him. He sits
## at the saddle's place in each frame (data/mounts/horse_sheet.json) through Player.sit_at.
## One that flies (MountData.flies; the griffin): Space takes off and lands. `air` 0 on the ground .. 1 up there; `flying` is
## where it is heading. Up there nothing is in its way and nothing reaches him (Player.is_flying), the view goes far
## out (CameraZoom.aloft) while he and the beast stay as large on the screen as before, their shadow runs over the land
## below, and shreds of cloud go by (FlightSky). It comes down on the nearest open ground.
##
## In co-op each player's own PC moves his mount and tells the others (`tell_state`, `follow`).

signal mounted
signal dismounted

enum Mind { STAND, STROLL, COME, SHY }

const VIEW := {&"south": 0, &"south_east": 1, &"east": 2, &"north_east": 3, &"north": 4, &"north_west": 3, &"west": 2, &"south_west": 1}
const LEFT: Array[StringName] = [&"north_west", &"west", &"south_west"]
const CLIPS: Array[StringName] = [&"idle", &"walk", &"gallop"]
const ALOFT := 60 ## z of whatever flies: over every treetop
const LAND_REACH := 150.0 ## px round him it looks for open ground
const SPLAY := {&"south": 3.0, &"north": 3.0}
## The frames in which hooves come down.
const BEATS: Array[StringName] = [&"fly", &"hover"]
const LEVEL: Array[int] = [4, 5] ## frames of a beat on which the wings pass the glide's
const HANGS := 85.0 ## px/s: slower than this it hangs in the air, reared
const FALLS := {&"walk": [1, 3, 5, 7], &"gallop": [2, 4, 5]}
const HOP := 0.3 ## s from the ground into the saddle of one he called
const HIP := 8.0 ## from his feet up to his seat

var data: MountData
var owner_knight: Player
var rider: Player
var remote: bool = false
var facing: StringName = &"east"
var clip: StringName = &"idle"
var frame: int = 0
var stamina: float = 100.0
var spent: bool = false
var mind: Mind = Mind.STAND
var home := Vector2.INF ## its place at the stable
var air: float = 0.0
var flying: bool = false

var _clips: Array[StringName] = [] ## those its sheet has
var _spot := Vector2.INF ## where it is coming down
var _coast: float = 0.0
var _come_down: float = 0.0 ## s: he wants to land, the land isn't up yet
var _size: float = 1.0 ## how much larger than the land below it is drawn
var _shadow: Node2D
var _sky: FlightSky
var _told_space: float = 0.0
var _phase: float = 0.0
var _sheet: Dictionary
var _art: Dictionary = {}
var _back: Sprite2D
var _front: Sprite2D
var _hint: Node2D
var _near: bool = false
var _space: bool = false
var _mind_left: float = 2.0
var _to := Vector2.ZERO
var _stuck: float = 0.0
var _whistled: float = 0.0
var _goal := Vector2.INF
var _home_node: Home
var formed: float = 1.0 ## how much of it is there (form.gdshader)
var _forming: float = 0.0 ## a second: > 0 it comes, < 0 it goes
var _goes_home: bool = false
var _mounting: float = 0.0 ## s he is still on his way up into the saddle
var _mounting_from := Vector2.ZERO
var _grass: TallGrass
var _prints: Footprints


static func make(kind: MountData, knight: Player, at: Vector2) -> Mount:
	var m: Mount = Beast.new() if kind.beast else Mount.new()
	m.data = kind
	m.owner_knight = knight
	m.remote = knight.remote
	m.home = at
	m.position = at
	m.stamina = kind.max_stamina
	m.name = String(kind.id).capitalize() + (str(knight.remote_peer) if knight.remote else "")
	return m


func _ready() -> void:
	add_to_group(&"mounts")
	if not remote:
		add_to_group(&"mount")
		add_to_group(StringName("mount_%s" % data.id))
		if not data.flies:
			add_to_group(&"mount_ground") # the one he chose at the stable
		add_to_group(&"map_icon")
		set_meta(&"map_icon", "griffin" if data.flies else "horse")
	collision_layer = 0
	collision_mask = WaterRules.SOLID
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var foot := CollisionShape2D.new()
	var round_ := CircleShape2D.new()
	round_.radius = 5.0
	foot.shape = round_
	add_child(foot)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF if remote else Node.PHYSICS_INTERPOLATION_MODE_ON
	_load_looks()
	y_sort_enabled = true
	_back = _layer("Back", -1.0)
	_front = _layer("Front", 1.0)
	_front.visible = false
	_hint = WorldHint.attach(self, _draw_hint)
	_home_node = get_tree().get_first_node_in_group(&"home") as Home
	_grass = get_tree().get_first_node_in_group(&"tall_grass") as TallGrass
	_prints = get_tree().get_first_node_in_group(&"footprints") as Footprints
	_show()


func _load_looks() -> void:
	_sheet = JSON.parse_string(FileAccess.get_file_as_string(data.sheet))
	for c: String in _sheet["clips"]:
		_clips.append(StringName(c))
		_art[StringName(c)] = [load("%s/%s.png" % [data.art, c]), load("%s/%s_front.png" % [data.art, c])]
		if data.flies:
			_art[StringName(c)].append(load("%s/%s_shadow.png" % [data.art, c]))


func _layer(called: String, sort: float) -> Sprite2D:
	var holder := Node2D.new()
	holder.name = called
	holder.position.y = sort
	add_child(holder)
	if sort < 0.0:
		var shadow := Node2D.new()
		shadow.name = "Shadow"
		shadow.position.y = -sort
		shadow.draw.connect(func() -> void:
			if data.flies:
				_draw_shadow(shadow)
				return
			var wide := _shadow_wide()
			shadow.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.36))
			shadow.draw_circle(Vector2.ZERO, wide, Color(0, 0, 0, 0.28)))
		holder.add_child(shadow)
		_shadow = shadow
	var s := Sprite2D.new()
	s.centered = false
	s.region_enabled = true
	s.position.y = -sort
	holder.add_child(s)
	return s


func _shadow_wide() -> float:
	return 11.0 if facing in [&"south", &"north"] else 18.0


# ---------------------------------------------------------------- up and down

func is_near(p: Player) -> bool:
	return p.global_position.distance_to(global_position) <= data.reach


func why_not(p: Player) -> String:
	if _forming < 0.0 or rider != null or p.mount != null or p.in_boat() or p.on_boards or p.is_resting() or p.is_knocked_out() or p.fishing_lock or p.is_using():
		return "BUSY"
	return ""


## `on_the_run`: from the back of another one (nothing jumps).
func take_up(p: Player, on_the_run: bool = false) -> bool:
	if why_not(p) != "":
		return false
	p.set_combat_stance(false, false)
	rider = p
	p.mount = self
	flying = false
	air = 0.0
	_told_space = 6.0 if data.flies else 0.0
	mind = Mind.STAND
	velocity = Vector2.ZERO
	p.velocity = Vector2.ZERO
	p.global_position = global_position
	p.facing = facing
	if on_the_run:
		_told_space = 0.0
	else:
		p.reset_physics_interpolation()
		p.snap_camera()
	_seat_him()
	p.refresh_held()
	p.play_sound(&"grass_rustle")
	mounted.emit()
	_look()
	return true


## Down on the ground beside it.
func set_down() -> bool:
	if rider == null or is_airborne():
		return false
	var p := rider
	_let_go()
	p.global_position = _beside(p)
	p.reset_physics_interpolation()
	p.snap_camera()
	p.play_sound(&"grass_rustle")
	return true


func _let_go() -> void:
	var p := rider
	rider = null
	if p:
		p.mount = null
		p.velocity = Vector2.ZERO
		p.sit_at(Vector2.INF)
		p.refresh_held()
		p.reset_idle_timer()
	velocity = Vector2.ZERO
	_ground(p)
	_mind(Mind.STAND, 4.0)
	_front.visible = false
	dismounted.emit()
	_look()


## A hard blow: he lands beside it and the horse shies away from whatever struck.
func throw_off(from: Vector2) -> void:
	set_down()
	owner_knight.play_sound(data.call_sound)
	_to = global_position + (global_position - from).normalized() * 130.0
	_mind(Mind.SHY, 1.1)


## He was knocked out in the saddle: it makes its own way home.
func lose_rider() -> void:
	if rider:
		_let_go()
	_ground(null)
	global_position = home
	facing = &"east"
	reset_physics_interpolation()


## A free spot beside it, rather to its left.
func _beside(p: Player) -> Vector2:
	var ahead := Player.facing_vector(facing)
	var query := PhysicsPointQueryParameters2D.new()
	query.collision_mask = WaterRules.SOLID
	for turn: float in [-90.0, 90.0, -135.0, 135.0, 180.0, 0.0]:
		var to := ahead.rotated(deg_to_rad(turn))
		var at := (p.global_position + Vector2(to.x * 17.0, to.y * 11.0)).round()
		var free := true
		for o: Vector2 in [Vector2.ZERO, Vector2(-5, 0), Vector2(5, 0), Vector2(0, -4), Vector2(0, 3)]:
			query.position = at + o
			free = free and get_world_2d().direct_space_state.intersect_point(query, 1).is_empty()
		if free:
			return at
	return p.global_position


# ---------------------------------------------------------------- ridden

## One physics step with him in the saddle: how fast they go. Player moves himself by it and then calls `keep_up`.
func ride(input: Vector2, hurry: bool, delta: float) -> Vector2:
	if is_airborne():
		return _fly(input, hurry, delta)
	_told_space -= delta
	var going := input != Vector2.ZERO
	if spent and stamina >= data.fresh_again:
		spent = false
	var gallop := going and hurry and not spent and stamina > 0.0
	if gallop:
		stamina = maxf(stamina - data.gallop_cost * delta, 0.0)
		if stamina <= 0.0:
			spent = true
			rider.play_sound(data.rest_sound)
	else:
		_rest(delta)
	var grip := 0.3 if Seasons.slippery(get_tree(), rider.global_position) else 1.0 # hooves on ice
	if going:
		var top := (data.gallop_speed if gallop else data.trot_speed) * _footing()
		velocity = velocity.move_toward(input.normalized() * top, (data.acceleration if velocity.length() <= top + 4.0 else data.braking) * grip * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, data.braking * grip * delta)
	_keep_out(delta)
	if velocity.length() > 14.0:
		facing = Player.facing_from(velocity)
	return velocity


func _keep_out(delta: float) -> void:
	if _forbidden(rider.global_position + Vector2(velocity.x * delta + signf(velocity.x) * 7.0, 0)):
		velocity.x = 0.0
	if _forbidden(rider.global_position + Vector2(0, velocity.y * delta + signf(velocity.y) * 6.0)):
		velocity.y = 0.0


## Not into houses.
func _forbidden(at: Vector2) -> bool:
	if _home_node == null:
		return false
	var t := Home.tile_at(at)
	return _home_node.wall_at(t) == &"door" or _home_node.is_indoor(t)


func _footing() -> float:
	return 1.0 if _grass == null or not _grass.is_grass(global_position) else data.in_grass


func _rest(delta: float) -> void:
	stamina = minf(stamina + data.recovery * delta, data.max_stamina)


## The rider has moved: under him again.
func keep_up(went: Vector2, delta: float) -> void:
	velocity = went # (what a wall left of it)
	_mounting = maxf(_mounting - delta, 0.0)
	global_position = rider.global_position
	_step_on(delta)
	_rise(rider)
	_seat_him()


func _seat_him() -> void:
	rider.facing = facing
	var at := seat() + Vector2(0, HIP - height())
	var k := 1.0 - _mounting / HOP
	if _mounting > 0.0:
		at = _mounting_from.lerp(at, smoothstep(0.0, 1.0, k)) + Vector2(0, -11.0 * sin(k * PI))
	rider.sit_at(at, float(SPLAY.get(facing, 0.0)) * clampf(k * 1.5 - 0.5, 0.0, 1.0))
	_front.visible = true


## The saddle from the middle of its hooves, in the frame it is in.
func seat() -> Vector2:
	var s: Array = _sheet["clips"][String(clip)]["seat"][_sheet["views"][VIEW[facing]]][frame]
	return Vector2(-float(s[0]) if facing in LEFT else float(s[0]), float(s[1]))


## The share of a blow that reaches him in the saddle.
func shelters() -> float:
	return data.harm


# ---------------------------------------------------------------- in the air

func is_airborne() -> bool:
	return flying or air > 0.0


## How far over its shadow it hangs now, in its own px.
func height() -> float:
	return roundf(data.altitude * smoothstep(0.0, 1.0, air)) if data.flies else 0.0


## Space: up, or down on the nearest open ground. False when it can't.
func leap() -> bool:
	if not data.flies or rider == null:
		return false
	if not is_airborne():
		flying = true
		_told_space = 0.0
		rider.play_sound(data.call_sound)
		return true
	if not flying:
		flying = true # up again
		_spot = Vector2.INF
		return true
	var wilds := Wilds.of(get_tree())
	if wilds and not rider.remote and not wilds.ready_for(rider.global_position):
		_come_down = 3.0 # as soon as the land is there (a moment)
		return true
	_come_down = 0.0
	var at := landing_near(rider.global_position)
	if at == Vector2.INF:
		SpeechBubble.say(rider, "No place to land.", 60.0, 1.4)
		return false
	_spot = at
	flying = false
	return true


## The nearest open ground to a place, INF if there is none within reach: nothing solid, no water, not in a house or on
## a wall.
func landing_near(at: Vector2) -> Vector2:
	if _lands(at):
		return at
	var r := 10.0
	while r <= LAND_REACH:
		var n := maxi(8, int(r / 6.0))
		for k in n:
			var spot := (at + Vector2.RIGHT.rotated(k * TAU / n) * r).round()
			if _lands(spot):
				return spot
		r += 10.0
	return Vector2.INF


func _lands(at: Vector2) -> bool:
	var wilds := Wilds.of(get_tree())
	var fort := get_tree().get_first_node_in_group(&"fort") as Fort
	var tile := Home.tile_at(at)
	if (wilds and not wilds.is_loaded(at)) or not Wilds.land(get_tree()).grow(-3).has_point(tile) or _forbidden(at) or (fort and fort.is_taken(tile)):
		return false
	var waters := get_tree().get_first_node_in_group(&"fishing_waters") as FishingWaters
	if waters and waters.can_float(at):
		return false
	var shape := PhysicsShapeQueryParameters2D.new()
	var round_ := CircleShape2D.new()
	round_.radius = 7.0
	shape.shape = round_
	shape.collision_mask = WaterRules.SOLID
	shape.transform = Transform2D(0.0, at)
	return get_world_2d().direct_space_state.intersect_shape(shape, 1).is_empty()


func _fly(input: Vector2, hurry: bool, delta: float) -> Vector2:
	if spent and stamina >= data.fresh_again:
		spent = false
	var fast := hurry and input != Vector2.ZERO and not spent and stamina > 0.0 and flying
	if fast:
		stamina = maxf(stamina - data.gallop_cost * delta, 0.0)
		spent = stamina <= 0.0
	else:
		_rest(delta)
	if _come_down > 0.0 and flying:
		_come_down -= delta
		input = Vector2.ZERO
		if Wilds.of(get_tree()).ready_for(rider.global_position):
			leap()
	if flying:
		air = minf(air + delta / data.rise_time, 1.0)
		velocity = velocity.move_toward(input.normalized() * (data.dive_speed if fast else data.flight_speed) * air if input != Vector2.ZERO else Vector2.ZERO,
			data.flight_turn * (1.0 if input != Vector2.ZERO else 0.8) * delta)
	else:
		_sink(delta, rider.global_position)
	if velocity.length() > 14.0:
		facing = Player.facing_from(velocity)
	return velocity


## Down toward `_spot`, there just as its feet touch the ground.
func _sink(delta: float, from: Vector2) -> void:
	var left := maxf(air * data.rise_time, delta)
	velocity = (_spot - from) / left if _spot != Vector2.INF else Vector2.ZERO
	air = maxf(air - delta / data.rise_time, 0.0)
	if air <= 0.0:
		_spot = Vector2.INF
		if rider:
			rider._kick_dust(8, 0.6)
			rider.play_sound(&"grass_rustle")


## How large it and he are drawn, how far out the view is, and over what they are.
func _rise(who: Player) -> void:
	if not data.flies:
		return
	var up := air > 0.02
	if who and not who.remote:
		CameraZoom.aloft = flying
		_size = _as_large(1.0 if up and CameraZoom.goal >= 1.0 else smoothstep(0.0, 1.0, air))
	else: # someone else's (or riderless): as large as this player's own when he is up there too
		_size = _as_large(air if CameraZoom.aloft else 0.0)
	scale = Vector2(_size, _size)
	z_index = ALOFT if up else 0
	_shadow.z_as_relative = not up
	_shadow.z_index = ALOFT - 8 if up else 0
	if who:
		who.scale = scale
		who.z_index = z_index
		who.collision_layer = 0 if up or who.remote else who._ground_layer
	if who and not who.remote and up and _sky == null:
		_sky = FlightSky.new()
		_sky.mount = self
		get_parent().add_child(_sky)


## Up there it stays as large on the screen as at the usual view.
static func _as_large(by: float) -> float:
	return lerpf(1.0, maxf(1.0 / CameraZoom.now, 1.0), by)


## Feet on the ground, at once.
func _ground(who: Player) -> void:
	air = 0.0
	flying = false
	_spot = Vector2.INF
	_rise(who)
	if not remote:
		CameraZoom.aloft = false


func _beat(speed: float) -> float:
	if clip == &"glide":
		return 5.0
	return 25.0 if air < 1.0 and flying else (21.0 if clip == &"hover" else (23.0 if speed > data.flight_speed + 30.0 else 17.0))


func _draw_shadow(on: Node2D) -> void:
	var cell := float(_sheet["cell"])
	var flip := facing in LEFT
	var less := 1.0 - 0.35 * air
	on.draw_set_transform(Vector2.ZERO, 0.0, Vector2(-less if flip else less, less))
	on.draw_texture_rect_region(_art[clip][2], Rect2(-float(_sheet["foot"][0]), -float(_sheet["foot"][1]), cell, cell),
		Rect2(frame * cell, int(VIEW[facing]) * cell, cell, cell), Color(1, 1, 1, 0.28 - 0.06 * air))


## Riderless: it comes flying and settles beside him.
func _fly_alone(delta: float) -> void:
	var him := owner_knight.global_position
	if flying:
		air = minf(air + delta / data.rise_time, 1.0)
		var away := him - global_position
		velocity = velocity.move_toward(away.normalized() * data.dive_speed * 0.8 * air, data.flight_turn * 2.0 * delta)
		if away.length() < 130.0 and air >= 1.0:
			var side := him + Vector2(-22.0 if away.x > 0.0 else 22.0, 2.0)
			_spot = landing_near(side)
			if _spot != Vector2.INF:
				flying = false
	else:
		_sink(delta, global_position)
		if air <= 0.0:
			velocity = Vector2.ZERO
			_mind(Mind.STAND, 14.0)
	global_position += velocity * delta
	if velocity.length() > 14.0:
		facing = Player.facing_from(velocity)
	_step_on(delta)
	_rise(null)


# ---------------------------------------------------------------- on its own

func _mind(what: Mind, seconds: float) -> void:
	mind = what
	_mind_left = seconds
	_stuck = 0.0


func _physics_process(delta: float) -> void:
	if remote or rider:
		return
	_rest(delta)
	_whistled = maxf(_whistled - delta, 0.0)
	_mind_left -= delta
	var want := Vector2.ZERO
	if data.flies and (mind == Mind.COME or air > 0.0):
		_fly_alone(delta)
		return
	match mind:
		Mind.STAND:
			if _mind_left <= 0.0:
				_mind(Mind.STROLL, randf_range(0.7, 1.6))
				var spot := home if global_position.distance_to(home) < 90.0 else global_position
				_to = spot + Vector2(randf_range(-26, 26), randf_range(-4, 12))
				if randf() < (0.25 if not data.flies else 0.05):
					owner_knight.play_sound(data.rest_sound) if is_near(owner_knight) else null
		Mind.STROLL:
			want = (_to - global_position).limit_length(1.0) * 34.0
			if _mind_left <= 0.0 or global_position.distance_to(_to) < 4.0:
				_mind(Mind.STAND, randf_range(5.0, 14.0))
		Mind.SHY:
			want = (_to - global_position).limit_length(1.0) * data.gallop_speed * 0.8
			if _mind_left <= 0.0 or global_position.distance_to(_to) < 8.0:
				_mind(Mind.STAND, 8.0)
		Mind.COME:
			var away := owner_knight.global_position - global_position
			if away.length() < 24.0 or owner_knight.is_knocked_out():
				_mind(Mind.STAND, 12.0)
			else:
				want = away.normalized() * (data.gallop_speed if away.length() > 90.0 else data.trot_speed)
				if velocity.length() < 25.0:
					_stuck += delta
					if _stuck > 0.9: # something is in the way: round it, out of sight
						_come_in()
				else:
					_stuck = 0.0
	velocity = velocity.move_toward(want, (data.acceleration if want != Vector2.ZERO else data.braking) * 1.4 * delta)
	if mind != Mind.COME and _forbidden(global_position + velocity * delta * 4.0):
		velocity = Vector2.ZERO
	if velocity != Vector2.ZERO:
		move_and_slide()
	if velocity.length() > 8.0:
		facing = Player.facing_from(velocity)
	_step_on(delta)


## He whistles. False when it can't come to him.
func whistle() -> bool:
	if rider or owner_knight.is_riding() or _whistled > 0.0 or owner_knight.in_boat() or owner_knight.is_knocked_out():
		return false
	_whistled = 1.2
	owner_knight.play_sound(&"whistle")
	if owner_knight.on_boards or _forbidden(owner_knight.global_position):
		SpeechBubble.say(owner_knight, "Not in here.", 40.0, 1.4)
		return false
	if is_near(owner_knight):
		return true
	_mind(Mind.COME, 60.0)
	flying = data.flies
	if global_position.distance_to(owner_knight.global_position) > data.hears or not _open(global_position, owner_knight.global_position):
		_come_in()
	Sfx.play(self, data.call_sound, global_position, 0.0, 1.0, 900.0)
	return true


## To a spot he has a clear line to: just out of his sight if there is one, else as far off as may be.
func _come_in() -> void:
	_stuck = 0.0
	var him := owner_knight.global_position
	var out := get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
	var far := out.size.length() / 2.0 + 30.0
	for share: float in [1.0, 0.75, 0.5, 0.3, 0.18, 0.1]:
		var start := randf() * TAU
		for k in 16:
			var to := Vector2.RIGHT.rotated(start + k * TAU / 16.0)
			var at := him + Vector2(to.x, to.y * (0.7 if share == 1.0 else 1.0)) * far * share
			if data.flies or (_open(at, him) and not _forbidden(at)):
				air = 1.0 if data.flies else 0.0
				global_position = at
				velocity = Vector2.ZERO
				facing = Player.facing_from(him - at)
				reset_physics_interpolation()
				return
	global_position = _beside(owner_knight)
	reset_physics_interpolation()


## Nothing solid there, and nothing between there and him.
func _open(at: Vector2, him: Vector2) -> bool:
	var space := get_world_2d().direct_space_state
	var shape := PhysicsShapeQueryParameters2D.new()
	var round_ := CircleShape2D.new()
	round_.radius = 6.0
	shape.shape = round_
	shape.collision_mask = WaterRules.SOLID
	shape.transform = Transform2D(0.0, at)
	if not space.intersect_shape(shape, 1).is_empty():
		return false
	shape.motion = him - at
	return space.cast_motion(shape)[0] >= 1.0


# ---------------------------------------------------------------- its steps

func _step_on(delta: float) -> void:
	var speed := velocity.length()
	var now: StringName = &"idle" if speed < 8.0 else (&"gallop" if _clips.has(&"gallop") and speed > (data.trot_speed + data.gallop_speed) / 2.0 else &"walk")
	if air > 0.02:
		_coast = _coast + delta if speed > 150.0 and air >= 1.0 and speed < data.flight_speed + 30.0 else 0.0
		now = &"hover" if speed < (HANGS if clip == &"hover" else HANGS - 30.0) or air < 0.6 else &"fly"
		if clip == &"glide":
			if _coast > 0.0 and _coast < 5.4:
				now = &"glide"
			else:
				_coast = 0.0
		elif now == &"fly" and _coast > 2.8 and frame in LEVEL: # some beats, then it lets the air carry it: from where the wings lie level
			now = &"glide"
	if now != clip:
		var was := clip
		clip = now
		if now == &"glide":
			_phase = 0.0
		elif was == &"glide":
			_phase = LEVEL[0] # and beats on downward from there
		elif not (now in BEATS and was in BEATS): # (hovering and flying go over into each other in mid beat)
			_phase = 0.0
	var count := int(_sheet["clips"][String(clip)]["frames"])
	_phase = fposmod(_phase + delta * (4.5 if clip == &"idle" else (3.0 + speed / 11.0 if clip == &"walk" else speed / 14.5)) if air <= 0.02 else delta * _beat(speed), count)
	if int(_phase) != frame:
		frame = int(_phase)
		_on_frame()
	_show()


func _on_frame() -> void:
	if clip in BEATS and frame == 3 and (is_near(owner_knight) or rider):
		owner_knight.play_sound(&"wing_beat")
	if remote or not frame in FALLS.get(clip, []):
		return
	if _prints and data.hooves:
		var side := Vector2(-velocity.y, velocity.x).normalized() * (3.0 if frame % 4 == 1 else -3.0)
		_prints.stamp(global_position + side, posmod(roundi(velocity.angle() / (PI / 4.0)), 8), 2)
	var him := rider if rider else owner_knight
	if rider or is_near(owner_knight) or global_position.distance_to(owner_knight.global_position) < 200.0:
		him.play_sound(data.hoof_sound)
	if clip == &"gallop" and rider and frame == 4:
		rider._kick_dust(5, 0.5)


func _show() -> void:
	var cell := int(_sheet["cell"])
	var foot := Vector2(_sheet["foot"][0], _sheet["foot"][1])
	var flip := facing in LEFT
	var region := Rect2(frame * cell, int(VIEW[facing]) * cell, cell, cell)
	for i in 2:
		var s := _back if i == 0 else _front
		s.texture = _art[clip][i]
		s.region_rect = region
		s.flip_h = flip
		s.offset = Vector2(-(cell - 1 - foot.x + (1.0 if data.flies else 0.0)) if flip else -foot.x, -foot.y - height())
	(_back.get_parent().get_child(0) as Node2D).queue_redraw()


# ---------------------------------------------------------------- called and sent away

## It rises out of the light under him, and he, `from` where his figure is, goes up with it (MountCall).
func appear(from: Vector2 = Vector2.INF) -> void:
	formed = 0.0
	_forming = 1.0 / 0.42
	if from != Vector2.INF:
		_mounting = HOP
		_mounting_from = from
		if rider:
			_seat_him()
	_form(0.0)


## Back into the light where it stands: for good, or `to_home` to its place at the stable.
func vanish(to_home: bool = false) -> void:
	_forming = -1.0 / 0.34
	_goes_home = to_home
	velocity = Vector2.ZERO
	_mind(Mind.STAND, 6.0)
	_near = false
	_hint.queue_redraw()
	if to_home:
		return
	rider = null
	_front.visible = false
	leave_groups()
	set_physics_process(false)


func leave_groups() -> void:
	for g in get_groups():
		if not String(g).begins_with("_"):
			remove_from_group(g)


func _form(delta: float) -> void:
	if _forming == 0.0:
		return
	formed = clampf(formed + _forming * delta, 0.0, 1.0)
	if _forming < 0.0 and formed <= 0.0:
		if not _goes_home:
			queue_free()
			_forming = 0.0
			visible = false
			return
		global_position = home
		facing = &"east"
		reset_physics_interpolation()
		_forming = 1.0 / 0.42
	for s: Sprite2D in [_back, _front]:
		var m := s.material as ShaderMaterial
		if m == null:
			m = ShaderMaterial.new()
			m.shader = preload("res://game/mounts/form.gdshader")
			m.set_shader_parameter(&"glow", data.glow)
			s.material = m
		m.set_shader_parameter(&"formed", formed)
		m.set_shader_parameter(&"ground", s.region_rect.position.y - s.offset.y)
	_shadow.modulate.a = formed
	if _forming > 0.0 and formed >= 1.0:
		_forming = 0.0
		_back.material = null
		_front.material = null


func _process(delta: float) -> void:
	_form(delta)
	if remote:
		if not is_instance_valid(owner_knight):
			queue_free()
			return
		if rider:
			global_position = rider.global_position
			_mounting = maxf(_mounting - delta, 0.0)
			_seat_him()
		elif _goal != Vector2.INF:
			global_position = global_position.lerp(_goal, 1.0 - exp(-14.0 * delta)) if global_position.distance_to(_goal) < 90.0 else _goal
		_show()
		return
	_look()


func _look() -> void:
	var near := _forming >= 0.0 and rider == null and owner_knight.mount == null and is_near(owner_knight) and why_not(owner_knight) == "" and not owner_knight.combat_stance
	if near != _near or _space_shown() != _space:
		_near = near
		_space = _space_shown()
		_hint.queue_redraw()


## In the saddle of something with wings he is told the key, for a moment.
func _space_shown() -> bool:
	return rider != null and not remote and data.flies and _told_space > 0.0 and air <= 0.0


func _draw_hint() -> void:
	if _near:
		WorldHint.draw_key(_hint, Vector2(0, -52))
	elif rider and _space_shown():
		WorldHint.draw_word(_hint, Vector2(0, -66), "SPACE")


# ---------------------------------------------------------------- co-op and saving

func tell_state() -> Array:
	return [global_position.round(), facing, _clips.find(clip), frame, rider != null, air]


func follow(state: Array) -> void:
	facing = state[1]
	if clip != _clips[state[2]] or frame != int(state[3]):
		clip = _clips[state[2]]
		frame = state[3]
		_on_frame()
	air = state[5]
	_rise(rider)
	if bool(state[4]) != (rider != null):
		if state[4]:
			rider = owner_knight
			rider.mount = self
		else:
			_ground(rider)
			if rider.mount == self: # (else he sits on another already)
				rider.mount = null
				rider.sit_at(Vector2.INF)
			rider = null
			_front.visible = false
		owner_knight.refresh_held()
	if _goal == Vector2.INF:
		global_position = state[0]
	_goal = state[0]


func save_state() -> Dictionary:
	return {"position": global_position, "stamina": stamina, "facing": facing}


func load_state(state: Dictionary) -> void:
	if rider:
		_let_go()
	_ground(null)
	global_position = state.get("position", home)
	stamina = float(state.get("stamina", data.max_stamina))
	facing = state.get("facing", &"east")
	reset_physics_interpolation()
