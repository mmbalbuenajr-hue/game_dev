class_name FishingController
extends Node2D
## Fishing for one angler (node "Fishing" on the Player; one per player, so co-op players each fish
## on their own). With a fishing rod in hand in normal stance:
##   aim with the mouse (a mark shows where the float would land: valid water, depth, in range and
##   in sight) -> hold LMB to charge the cast (the mark sweeps out and back) -> release to cast ->
##   the float drifts, a fish comes, nibbles, then pulls it under -> LMB within the hook's reaction
##   window sets the hook -> the reeling minigame (FishingEncounter): a needle runs round a ring by
##   the float; LMB when it is in the marked zone (Perfect in its gold middle) reels the fish in ->
##   landed (into the bag), or the line snaps, or it gets away. LMB before a bite reels in;
##   Esc cancels (the HUD is in group esc_closes); being hurt, changing stance or putting the rod
##   away interrupts it.
## While a cast is out he is planted (Player.fishing_lock): no walking, dashing or other actions.
## It draws the rod and line (FishingRodView, front and behind his body), the float, fish shadows,
## ripples, wakes and splashes (FishingView on the water), the aim mark, the timing ring and notices
## (FishingOverlay), and a small hint panel on the HUD (FishingHud). Sounds: assets/audio/sfx/.
## Data: FishingRules (rules), the rod item's FishingRodData (line, hook), bait items' BaitData, the
## water's WaterAreaData and FishTable (FishingWaters). Debug: the exports below and FishingDebugPanel.

enum Phase { IDLE, AIMING, CHARGING, CASTING, WAITING, APPROACH, NIBBLING, BITE, HOOKING, FIGHTING, LANDING,
	SHOWING, SNAPPED, ESCAPED }
const PHASE_NAMES := ["Idle", "Aiming", "Charging", "Casting", "Waiting", "Approach", "Nibbling", "Bite",
	"Hooking", "Fighting", "Landing", "Showing", "Snapped", "Escaped"]
const SHADOW_ART := "res://assets/art/fishing/%s.png"

signal phase_changed(phase: int)
## A short message by the float or over his head (the overlay shows it).
signal notice(text: String, color: Color, at: Vector2)
signal fish_hooked(fish: FishData)
signal fish_caught(fish: FishData, weight: float)
## caught, line_broke, escaped, missed, reeled_in, cancelled or interrupted.
signal fishing_ended(result: StringName)
## A reel during the minigame: FishingEncounter.Reel (perfect / good / miss) and the perfect streak.
signal reeled(outcome: int, streak: int)

@export var rules: FishingRules
## Seconds a landed fish is held up and shown.
@export var show_time: float = 1.8
## Seconds the rod's float spends in the air per 100 px of cast (plus 0.3 s).
@export var flight_per_100px: float = 0.25

@export_group("Debug")
## Always this fish (empty: the water's tables decide).
@export var debug_force_fish: FishData
## Only fish of this rarity (−1: any). 0 common .. 4 legendary.
@export_range(-1, 4) var debug_force_rarity: int = -1
## Treat the water as this depth (−1: as it is). 0 shallow, 1 medium, 2 deep.
@export_range(-1, 2) var debug_force_depth: int = -1
## x the needle's speed, x the success zones' width, x the perfect zones' width.
@export var debug_speed: float = 1.0
@export var debug_zone: float = 1.0
@export var debug_perfect: float = 1.0
## Let a pretend angler play the fight (FishingAutoPlayer.Skill: 0 perfect .. 4 idle; −1 off: you play).
@export_range(-1, 4) var debug_auto_play: int = -1
## A fish comes at once (no waiting).
@export var debug_quick_bite: bool = false
## Bait is never used up.
@export var debug_keep_bait: bool = false

var phase: Phase = Phase.IDLE
var player: Player
var waters: FishingWaters
var encounter: FishingEncounter
var rod_item: ItemData
var bait_item: ItemData ## the bait on the hook this cast (null: none)
var fish: FishData ## the fish coming / hooked
var aim_dir: Vector2 = Vector2.RIGHT
var charge: float = 0.0 ## 0..1 of the way from min to max cast
var cast_target: Vector2 = Vector2.INF
var cast_problem: String = "" ## why the aimed spot won't do ("" = fine)
var bobber_pos: Vector2 = Vector2.INF
var bobber_dip: float = 0.0 ## > 0: the float is pulled half under (a nibble)
var bobber_under: bool = false
var cast_from: Vector2
var flight: float = 0.0 ## 0..1 through the cast's flight
var shadow_pos: Vector2 = Vector2.INF ## the fish under the water (approach / fight / after)
var shadow_heading: float = 0.0
var shadow_alpha: float = 0.0
var body: int = -1 ## water body of the cast
var depth: int = 0 ## its depth band (WaterAreaData.Depth)
var area: WaterAreaData
var landed_weight: float = 0.0
var line_slack: float = 1.0 ## drawing: 1 hanging slack .. 0 taut
var rod_pose: Vector2 = Vector2(0.0, 55.0) ## drawing: (yaw degrees, elevation degrees), eased
var rod_extend: float = 0.0 ## 0..1: the rod drawn out to its length when taken in hand
var rod_kick: float = 0.0 ## drawing: the rod snapped up by a good reel (1) easing back (0)
var fish_pos: Vector2 = Vector2.INF ## the hooked fish under the water
## Aim at this world point instead of the mouse (tests, a co-op peer's aim); INF: the mouse.
var aim_point: Vector2 = Vector2.INF

var _charge_time: float = 0.0
var _wait_left: float = 0.0
var _timer: float = 0.0
var _nibbles_left: int = 0
var _flight_time: float = 0.5
var _rng := RandomNumberGenerator.new()
var _bot: FishingAutoPlayer
var _view: FishingView
var _overlay: FishingOverlay
var _rod_front: FishingRodView
var _rod_back: FishingRodView
var _strain_sound: float = 0.0
var _land_from: Vector2
var _quiet: bool = false ## nothing left to bite where the float is
var _hook_point: Vector2
var _land_point: Vector2
var _pose_back: float = 0.0 ## seconds until he settles back into his fighting stance
var _step_usec: int = 0 ## when the encounter last stepped (to judge a click where the needle was seen)
var _swim_t: float = 0.0


func _ready() -> void:
	player = get_parent() as Player
	if rules == null:
		rules = load("res://data/fishing/rules.tres") as FishingRules
	if rules == null:
		rules = FishingRules.new()
	_rng.randomize()
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_rod_back = FishingRodView.new()
	_rod_back.name = "FishingRodBack"
	_rod_back.controller = self
	_rod_back.front = false
	_rod_front = FishingRodView.new()
	_rod_front.name = "FishingRodFront"
	_rod_front.controller = self
	_rod_front.front = true
	if player:
		player.get_node(^"BehindBody").add_child.call_deferred(_rod_back)
		player.add_child.call_deferred(_rod_front)
		player.hurt.connect(_on_hurt)
		player.knocked_out.connect(interrupt)
		player.stance_changed.connect(_on_stance_changed)
	_setup_world.call_deferred()


func _on_hurt(_amount: float) -> void:
	interrupt()


func _on_stance_changed(combat: bool) -> void:
	if combat:
		interrupt()


func _on_selected_changed(_index: int) -> void:
	if is_active() and rod_in_hand() != rod_item:
		interrupt()


## Finds the waters and makes the views on the map (deferred: the map is complete by then).
func _setup_world() -> void:
	if player and player.inventory and not player.inventory.selected_changed.is_connected(_on_selected_changed):
		player.inventory.selected_changed.connect(_on_selected_changed)
	waters = get_tree().get_first_node_in_group(&"fishing_waters") as FishingWaters
	var water := get_tree().get_first_node_in_group(&"world_water") as Node2D
	var map := water.get_parent() if water else null
	if map == null:
		return
	_view = FishingView.new()
	_view.name = "FishingSurface_%s" % player.name
	_view.controller = self
	var decor := map.get_node_or_null(^"PondDecor")
	map.add_child(_view)
	map.move_child(_view, (decor.get_index() if decor else water.get_index()) + 1)
	var life := get_tree().get_first_node_in_group(&"pond_life") as Node2D
	_view.setup(life if life else _view)
	_overlay = FishingOverlay.new()
	_overlay.name = "FishingOverlay_%s" % player.name
	_overlay.controller = self
	map.add_child(_overlay)


## The fishing rod in his hand (normal stance only), or null.
func rod_in_hand() -> ItemData:
	if player == null or player.combat_stance or player.is_riding():
		return null
	var item := player.inventory.selected_item() if player.inventory else null
	return item if item and item.fishing_rod else null


func rod() -> FishingRodData:
	var item := rod_item if rod_item else rod_in_hand()
	return item.fishing_rod if item else null


func line() -> FishingLineData:
	var r := rod()
	return r.line if r and r.line else null


func hook() -> FishingHookData:
	var r := rod()
	return r.hook if r and r.hook else null


## A cast is out (or being made): he is planted and the HUD shows.
func is_active() -> bool:
	return phase >= Phase.CHARGING


func is_fighting() -> bool:
	return phase == Phase.FIGHTING


func phase_name() -> String:
	return PHASE_NAMES[phase]


func _set_phase(p: Phase) -> void:
	if p == phase:
		return
	phase = p
	if player:
		player.fishing_lock = is_active()
	phase_changed.emit(p)


# ------------------------------------------------------------------ input

func _unhandled_input(event: InputEvent) -> void:
	if player == null:
		return
	if event.is_action_pressed(&"attack"):
		if _on_click():
			get_viewport().set_input_as_handled()
	elif event.is_action_released(&"attack"):
		if phase == Phase.CHARGING:
			_release_cast()
			get_viewport().set_input_as_handled()
	elif is_active() and (event.is_action_pressed(&"attack_heavy") or event.is_action_pressed(&"interact")
			or event.is_action_pressed(&"dash")):
		get_viewport().set_input_as_handled() # nothing else while the line is out


## LMB pressed: start charging, set the hook, or reel in. True when fishing used the click.
func _on_click() -> bool:
	match phase:
		Phase.IDLE, Phase.AIMING:
			if rod_in_hand() == null or player.is_resting() or player.is_riding() or player.is_knocked_out() or player.is_dashing() or player.is_using():
				return false
			if player.click_world(player.get_global_mouse_position()):
				return true # clicked the bonfire / kiln, not the water
			start_charging()
			return true
		Phase.FIGHTING:
			reel_now()
			return true
		Phase.CHARGING, Phase.CASTING, Phase.HOOKING, Phase.LANDING, Phase.SHOWING, Phase.SNAPPED, Phase.ESCAPED:
			return true
		Phase.BITE:
			set_hook()
			return true
		Phase.WAITING, Phase.APPROACH, Phase.NIBBLING:
			reel_in()
			return true
	return false


# ------------------------------------------------------------------ casting

func start_charging() -> void:
	rod_item = rod_in_hand()
	if rod_item == null:
		return
	_charge_time = 0.0
	charge = 0.0
	_set_phase(Phase.CHARGING)
	_pose(&"tool_chop", 2, false, 0.0) # the rod drawn back over his shoulder


## Where the float would land for this aim and charge, and whether it may (cast_problem).
func _update_aim(use_charge: bool) -> void:
	var r := rod()
	if r == null or player == null:
		return
	var mouse := get_global_mouse_position() if aim_point == Vector2.INF else aim_point
	var to := mouse - player.global_position
	if to.length() > 2.0:
		aim_dir = to.normalized()
	var distance: float
	if use_charge:
		distance = lerpf(r.min_cast, r.max_cast, charge)
	else:
		distance = clampf(to.length(), r.min_cast, r.max_cast)
	cast_target = player.global_position + aim_dir * distance
	cast_problem = check_cast(cast_target)


## "" if a float may land there, else why not.
func check_cast(at: Vector2) -> String:
	var r := rod()
	if r == null:
		return "NO ROD"
	var d := at.distance_to(player.global_position)
	if d > r.max_cast + 0.5:
		return "OUT OF REACH"
	if d < r.min_cast - 0.5:
		return "TOO CLOSE"
	if waters == null or not waters.can_float(at):
		return "NOT WATER"
	var seasons := Seasons.of(get_tree())
	if seasons and seasons.frozen_at(at):
		return "FROZEN OVER"
	if not player.in_boat() and waters.depth_at(at) == WaterAreaData.Depth.DEEP:
		return "NEED A BOAT"
	if not _clear_line(player.global_position + Vector2(0, -12), at):
		return "BLOCKED"
	return ""


## Nothing solid (trees, rocks, the camp) between his rod and the spot. The water itself doesn't count.
func _clear_line(from: Vector2, to: Vector2) -> bool:
	var space := get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(from + (to - from).normalized() * 6.0, to, 1)
	query.collide_with_areas = false
	var exclude: Array[RID] = [player.get_rid()]
	for i in 6:
		query.exclude = exclude
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			return true
		var collider: Object = hit.get("collider")
		if collider is TileMapLayer and ((collider as Node).is_in_group(&"world_water") or (collider as Node).is_in_group(&"water_wall")):
			exclude.append(hit.get("rid"))
			continue
		return false
	return true


func _release_cast() -> void:
	_update_aim(true)
	if cast_problem != "":
		notice.emit(_problem_text(cast_problem), Color("c38b80"), cast_target)
		_set_phase(Phase.AIMING)
		_pose(&"idle")
		return
	cast_from = rod_tip_world()
	bobber_pos = cast_target
	flight = 0.0
	_flight_time = 0.3 + flight_per_100px * player.global_position.distance_to(cast_target) / 100.0
	_set_phase(Phase.CASTING)
	player.facing = Player.facing_from(aim_dir)
	_pose(&"tool_chop", 2, false, 1.6) # the swing forward from the wind-up
	_sound(&"fishing_cast", player.global_position)


func _problem_text(problem: String) -> String:
	match problem:
		"NOT WATER":
			return "CAST INTO WATER"
		"BLOCKED":
			return "SOMETHING'S IN THE WAY"
		"NEED A BOAT":
			return "TOO DEEP - TAKE THE BOAT"
	return problem


func _landed() -> void:
	bobber_under = false
	body = waters.body_at(bobber_pos) if waters else -1
	area = waters.area_at(bobber_pos) if waters else null
	depth = int(waters.depth_at(bobber_pos)) if waters else 0
	if debug_force_depth >= 0:
		depth = debug_force_depth
	bait_item = _best_bait()
	_view.ripple(bobber_pos)
	_sound(&"bobber_plop", bobber_pos)
	_set_phase(Phase.WAITING)
	_pose(&"idle")
	_start_wait()


func _start_wait(scale_by: float = 1.0) -> void:
	var span := area.bite_wait if area else Vector2(4.0, 9.0)
	var w := _rng.randf_range(span.x, span.y) * scale_by
	if bait_item and bait_item.bait:
		w *= bait_item.bait.wait_multiplier
	_wait_left = 0.6 if debug_quick_bite else w


## The bait to use: a bait item in the bag (the one with the shortest wait).
func _best_bait() -> ItemData:
	var best: ItemData = null
	for i in player.inventory.size:
		var stack := player.inventory.get_stack(i)
		if stack.is_empty() or stack.item.bait == null:
			continue
		if best == null or stack.item.bait.wait_multiplier < best.bait.wait_multiplier:
			best = stack.item
	return best


## What comes to the float: debug choice, else the water's table for this depth (bait, time of day).
func _choose_fish() -> FishData:
	if debug_force_fish:
		return debug_force_fish
	if area == null:
		return null
	if waters and body >= 0 and debug_force_rarity < 0 and waters.stock(body, depth) == 0:
		return null
	var table := area.table(depth as WaterAreaData.Depth)
	if table == null:
		return null
	var clock := get_node_or_null(^"/root/GameClock")
	var day_phase: StringName = clock.call(&"phase") if clock else &""
	var bonus := area.rarity_multipliers.duplicate()
	if bait_item == null:
		for i in range(2, bonus.size()):
			bonus[i] *= 0.5 # rare fish ignore a bare hook
	var season := Seasons.now(get_tree())
	return table.pick(_rng, bait_item.bait if bait_item else null, bonus, day_phase, debug_force_rarity, season.fish if season else {})


# ------------------------------------------------------------------ bites

func _fish_arrives() -> void:
	fish = _choose_fish()
	if fish == null:
		if not _quiet:
			notice.emit("NOTHING'S BITING HERE", Color("988056"), bobber_pos)
		_quiet = true
		_start_wait(1.5)
		return
	_quiet = false
	shadow_pos = _approach_start()
	shadow_heading = (bobber_pos - shadow_pos).angle()
	shadow_alpha = 0.0
	_view.show_shadow(fish)
	_set_phase(Phase.APPROACH)
	_sound(&"fish_approach", bobber_pos, -6.0)


func _approach_start() -> Vector2:
	for i in 24:
		var at := bobber_pos + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(34.0, 60.0)
		if waters and waters.is_water(at) and waters.body_at(at) == body:
			return at
	return bobber_pos + Vector2(12, 4)


func _nibble() -> void:
	bobber_dip = 0.18
	_view.ripple(bobber_pos, 0.6)
	_sound(&"fish_nibble", bobber_pos)
	shadow_pos += Vector2.from_angle(shadow_heading) * 2.0


func _bite() -> void:
	bobber_under = true
	bobber_dip = 0.0
	_timer = hook().reaction_window if hook() else 0.65
	_set_phase(Phase.BITE)
	notice.emit("!", Color("e0c070"), bobber_pos + Vector2(0, -10)) # the bite: click now
	_view.splash(bobber_pos, 0.7)
	_view.ripple(bobber_pos)
	_sound(&"fish_bite", bobber_pos)
	player.shake_camera(0.6)
	if debug_auto_play >= 0:
		set_hook()


## LMB in time: the fish is on (the fight starts) and the bait is used up.
func set_hook() -> void:
	if phase != Phase.BITE:
		return
	var r := rod()
	encounter = FishingEncounter.new()
	encounter.start(fish, rules, r, 0, line(), hook())
	encounter.debug_speed = debug_speed
	encounter.debug_zone = debug_zone
	encounter.debug_perfect = debug_perfect
	_step_usec = Time.get_ticks_usec()
	_bot = null
	_use_bait()
	shadow_pos = bobber_pos
	fish_pos = bobber_pos
	_hook_point = bobber_pos
	_land_point = bobber_pos
	if waters:
		var shore := waters.first_water(player.global_position, bobber_pos)
		if shore != Vector2.INF:
			_land_point = shore + (bobber_pos - shore).normalized() * 6.0
	_timer = 0.22
	_set_phase(Phase.HOOKING)
	player.facing = Player.facing_from(bobber_pos - player.global_position)
	_pose(&"tool_chop", 4, true, 2.0) # a sharp yank upward
	_view.splash(bobber_pos, 1.0)
	player.shake_camera(1.0)
	fish_hooked.emit(fish)
	if fish.rarity >= FishData.Rarity.RARE:
		notice.emit("SOMETHING BIG!" if fish.rarity >= FishData.Rarity.EPIC else "A STRONG ONE!",
			fish.rarity_color(), bobber_pos + Vector2(0, -66))


func _use_bait() -> void:
	if bait_item == null or debug_keep_bait:
		return
	for i in player.inventory.size:
		var stack := player.inventory.get_stack(i)
		if not stack.is_empty() and stack.item == bait_item:
			player.inventory.remove(i, 1)
			return


func _missed() -> void:
	notice.emit("TOO SLOW...", Color("988056"), bobber_pos)
	_view.flee_shadow(shadow_pos, shadow_heading)
	shadow_pos = Vector2.INF
	fish = null
	bobber_under = false
	_set_phase(Phase.WAITING)
	_start_wait()
	fishing_ended.emit(&"missed")


# ------------------------------------------------------------------ the fight

func _fight(delta: float) -> void:
	encounter.debug_speed = debug_speed
	encounter.debug_zone = debug_zone
	encounter.debug_perfect = debug_perfect
	encounter.step(delta)
	_step_usec = Time.get_ticks_usec()
	for e in encounter.events:
		_on_event(e)
	if debug_auto_play >= 0 and (_bot == null or _bot.skill != debug_auto_play):
		_bot = FishingAutoPlayer.new(debug_auto_play as FishingAutoPlayer.Skill)
	elif debug_auto_play < 0:
		_bot = null
	if _bot and not encounter.is_over() and _bot.decide(encounter, delta):
		reel_now()
		if phase != Phase.FIGHTING:
			return # that reel landed it
	_swim(delta)
	var want_facing := Player.facing_from(fish_pos - player.global_position)
	if want_facing != player.facing:
		player.facing = want_facing
		_pose(_fight_anim())
	_pose_back -= delta
	if _pose_back <= 0.0 and _pose_back > -delta - 0.001:
		_pose(_fight_anim())
	_sounds_while_fighting(delta)
	if encounter.is_over():
		_finish_fight()


## LMB in the minigame: reel. Judged where the needle was drawn (the time since the last step).
func reel_now() -> int:
	if encounter == null or phase != Phase.FIGHTING:
		return -1
	var since := float(Time.get_ticks_usec() - _step_usec) / 1000000.0
	var outcome := encounter.reel(since)
	if outcome < 0:
		return outcome
	_on_reel(outcome)
	for e in encounter.events:
		_on_event(e)
	if encounter.is_over():
		_finish_fight()
	return outcome


## Feedback for one reel: his pull (or a stagger on a miss), the rod, sound, water.
func _on_reel(outcome: int) -> void:
	reeled.emit(outcome, encounter.streak)
	match outcome:
		FishingEncounter.Reel.PERFECT:
			rod_kick = 1.0
			_pose(&"tool_chop", 4, true, 2.6) # a strong pull back
			_pose_back = 0.3
			_sound(&"reel_perfect", player.global_position, -4.0, 1.0 + 0.06 * mini(encounter.streak - 1, 4))
			_view.ripple(fish_pos, 0.8)
		FishingEncounter.Reel.GOOD:
			rod_kick = 0.7
			_pose(&"tool_chop", 4, true, 2.2)
			_pose_back = 0.3
			_sound(&"reel_good", player.global_position, -6.0)
		_:
			rod_kick = 0.0
			_pose(&"block_hit_light" if player.can_play(StringName("block_hit_light_" + String(player.facing))) else &"hit_react")
			_pose_back = 0.45
			_sound(&"reel_miss", player.global_position, -3.0)
			_view.splash(fish_pos, 0.9)
			player.shake_camera(0.8)


## The hooked fish under the water: it circles out where it was hooked and comes in toward the bank
## as the catch progresses; a struggling fish darts about. Kept in the water.
func _swim(delta: float) -> void:
	_swim_t += delta * (2.4 if encounter.is_struggling() else 1.0)
	var target := _hook_point.lerp(_land_point, encounter.progress)
	var wobble := 10.0 + (8.0 if encounter.is_struggling() else 0.0)
	target += Vector2(cos(_swim_t * 1.3), sin(_swim_t * 1.7) * 0.6) * wobble
	var speed := 30.0 if encounter.is_struggling() else 16.0
	var next := fish_pos.move_toward(target, speed * delta)
	if waters == null or waters.is_water(next):
		if next.distance_to(fish_pos) > 0.05:
			shadow_heading = (next - fish_pos).angle()
		fish_pos = next
	shadow_pos = fish_pos
	bobber_pos = fish_pos


func _fight_anim() -> StringName:
	return &"combat_idle" if player.can_play(StringName("combat_idle_" + String(player.facing))) else &"idle"


func _on_event(e: StringName) -> void:
	match e:
		&"splash":
			_view.splash(fish_pos, 0.6)
			_sound(&"fish_splash", fish_pos, -6.0)
		&"leap":
			_view.jump(fish, fish_pos, shadow_heading)
			_sound(&"fish_splash", fish_pos)
		&"phase":
			if encounter.phase.callout != "":
				notice.emit(encounter.phase.callout, fish.rarity_color(), fish_pos + Vector2(0, -50))
			_view.splash(fish_pos, 1.0)
			player.shake_camera(1.0)
		&"max_tension":
			_sound(&"line_warning", player.global_position)
		&"zone_cleared":
			_view.ripple(fish_pos, 0.7)


func _sounds_while_fighting(delta: float) -> void:
	_strain_sound -= delta
	if encounter.tension >= rules.high_tension and _strain_sound <= 0.0:
		_strain_sound = 0.7 if encounter.tension < 1.0 else 0.45
		_sound(&"line_strain" if encounter.tension < 1.0 else &"line_warning", player.global_position, -8.0 if encounter.tension < 1.0 else -3.0)


func _finish_fight() -> void:
	match encounter.result:
		FishingEncounter.Result.CAUGHT:
			_land()
		FishingEncounter.Result.LINE_BROKE:
			_set_phase(Phase.SNAPPED)
			_timer = 1.1
			_sound(&"line_snap", player.global_position)
			player.shake_camera(1.5)
			_pose(&"hit_react")
			notice.emit("THE LINE SNAPPED!", Color("c38b80"), player.global_position + Vector2(0, -34))
			_view.flee_shadow(shadow_pos, shadow_heading)
			_view.splash(shadow_pos, 0.8)
			fishing_ended.emit(&"line_broke")
		_:
			_set_phase(Phase.ESCAPED)
			_timer = 0.9
			_pose(&"idle")
			notice.emit("IT GOT AWAY...", Color("988056"), shadow_pos)
			_view.flee_shadow(shadow_pos, shadow_heading)
			_view.splash(shadow_pos, 0.6)
			fishing_ended.emit(&"escaped")
	shadow_pos = Vector2.INF


func _land() -> void:
	_land_from = fish_pos
	_timer = 0.0
	_set_phase(Phase.LANDING)
	_pose(&"tool_chop", 6, true, 1.4) # lifting it out
	_view.splash(_land_from, 1.0)
	_sound(&"fish_splash", _land_from)
	landed_weight = snappedf(_rng.randf_range(fish.weight_range.x, fish.weight_range.y), 0.1)


func _caught() -> void:
	_set_phase(Phase.SHOWING)
	_timer = show_time
	_pose(&"idle")
	_sound(&"fish_catch", player.global_position)
	if fish.item:
		var left := player.inventory.add(fish.item, 1)
		if left > 0:
			_drop(fish.item)
	if waters and body >= 0 and debug_force_fish == null:
		waters.take_fish(body, depth)
	fish_caught.emit(fish, landed_weight)
	fishing_ended.emit(&"caught")


func _drop(item: ItemData) -> void:
	var pickup := Node2D.new()
	pickup.set_script(load("res://game/items/item_pickup.gd"))
	pickup.set(&"item", item)
	pickup.position = player.global_position + Vector2(0, 6)
	player.get_parent().add_child(pickup)


# ------------------------------------------------------------------ ending

## LMB before a bite: winds the float back in.
func reel_in() -> void:
	if not is_active():
		return
	if shadow_pos != Vector2.INF:
		_view.flee_shadow(shadow_pos, shadow_heading)
	_sound(&"reel_click", player.global_position, -6.0)
	_end(&"reeled_in")


## Esc: gives up (any phase).
func cancel() -> void:
	if not is_active():
		return
	if shadow_pos != Vector2.INF:
		_view.flee_shadow(shadow_pos, shadow_heading)
	_end(&"cancelled")


## Hurt, knocked out, combat stance, rod put away: stops at once.
func interrupt() -> void:
	if not is_active():
		return
	if shadow_pos != Vector2.INF and _view:
		_view.flee_shadow(shadow_pos, shadow_heading)
	if phase == Phase.FIGHTING:
		notice.emit("IT GOT AWAY...", Color("988056"), shadow_pos)
	_end(&"interrupted")


func _end(how: StringName) -> void:
	encounter = null
	fish = null
	shadow_pos = Vector2.INF
	bobber_pos = Vector2.INF
	bobber_under = false
	_bot = null
	rod_kick = 0.0
	fish_pos = Vector2.INF
	if _view:
		_view.hide_shadow()
	_set_phase(Phase.AIMING if rod_in_hand() else Phase.IDLE)
	if player:
		player.sprite.speed_scale = 1.0
		player.sprite.play(player.idle_animation())
	if how == &"reeled_in" or how == &"cancelled" or how == &"interrupted":
		fishing_ended.emit(how)


# ------------------------------------------------------------------ step

func _physics_process(delta: float) -> void:
	if player == null:
		return
	rod_extend = move_toward(rod_extend, 1.0 if rod_in_hand() or is_active() else 0.0, delta * 5.0)
	match phase:
		Phase.IDLE:
			if rod_in_hand():
				_set_phase(Phase.AIMING)
		Phase.AIMING:
			if rod_in_hand() == null:
				_set_phase(Phase.IDLE)
			else:
				_update_aim(false)
		Phase.CHARGING:
			_charge_time += delta
			var r := rod()
			var t := _charge_time / maxf(r.charge_time if r else 1.0, 0.1)
			charge = 1.0 - absf(1.0 - fmod(t, 2.0)) # sweeps out and back
			_update_aim(true)
			player.facing = Player.facing_from(aim_dir)
			_pose(&"tool_chop", 2, false, 0.0)
		Phase.CASTING:
			flight += delta / _flight_time
			if flight >= 1.0:
				flight = 1.0
				_landed()
		Phase.WAITING:
			_wait_left -= delta
			if _wait_left <= 0.0:
				_fish_arrives()
		Phase.APPROACH:
			_approach(delta)
		Phase.NIBBLING:
			_timer -= delta
			if _timer <= 0.0:
				if _nibbles_left > 0:
					_nibbles_left -= 1
					_nibble()
					_timer = _rng.randf_range(rules.nibble_gap.x, rules.nibble_gap.y)
				else:
					_bite()
		Phase.BITE:
			_timer -= delta
			if _timer <= 0.0:
				_missed()
		Phase.HOOKING:
			_timer -= delta
			if _timer <= 0.0:
				_set_phase(Phase.FIGHTING)
				_pose(_fight_anim())
		Phase.FIGHTING:
			_fight(delta)
		Phase.LANDING:
			_timer += delta / 0.55
			if _timer >= 1.0:
				_caught()
		Phase.SHOWING, Phase.SNAPPED, Phase.ESCAPED:
			_timer -= delta
			if _timer <= 0.0:
				_end(&"done")
	bobber_dip = maxf(bobber_dip - delta, 0.0)
	rod_kick = move_toward(rod_kick, 0.0, delta * 3.5)
	_ease_drawing(delta)


func _approach(delta: float) -> void:
	var to := bobber_pos - shadow_pos
	shadow_alpha = minf(shadow_alpha + delta * 1.5, 1.0)
	var want := to.angle()
	shadow_heading = rotate_toward(shadow_heading, want, delta * 3.0)
	var speed := 9.0 if fish.rarity <= FishData.Rarity.UNCOMMON else 12.0 # a slow, wary approach
	shadow_pos += Vector2.from_angle(shadow_heading) * minf(speed * delta, to.length())
	if to.length() < 5.0:
		_nibbles_left = _rng.randi_range(rules.nibbles.x, rules.nibbles.y)
		_timer = _rng.randf_range(0.3, 0.9)
		_set_phase(Phase.NIBBLING)


## Rod and line drawing state, eased toward what each phase wants.
func _ease_drawing(delta: float) -> void:
	var target_dir := aim_dir
	if bobber_pos != Vector2.INF and phase >= Phase.WAITING:
		target_dir = (bobber_pos - player.global_position).normalized()
	var yaw := rad_to_deg(target_dir.angle())
	var elev := 55.0
	var slack := 1.0
	match phase:
		Phase.AIMING:
			elev = 40.0
		Phase.CHARGING:
			elev = 75.0 + 45.0 * charge # drawn back over the shoulder
		Phase.CASTING:
			elev = lerpf(110.0, 22.0, minf(flight * 2.5, 1.0))
			slack = 0.2
		Phase.WAITING, Phase.APPROACH:
			elev = 28.0
			slack = 0.85
		Phase.NIBBLING:
			elev = 28.0 - bobber_dip * 20.0
			slack = 0.6
		Phase.BITE:
			elev = 18.0
			slack = 0.1
		Phase.HOOKING:
			elev = 80.0
			slack = 0.0
		Phase.FIGHTING:
			if encounter:
				# Raised more as the line tightens; a good reel snaps it up (rod_kick), a miss lets it dip.
				elev = 42.0 + 16.0 * encounter.tension + 28.0 * rod_kick - (10.0 if encounter.is_struggling() else 0.0)
				slack = clampf(0.45 - encounter.tension * 1.2, 0.0, 1.0)
		Phase.LANDING:
			elev = lerpf(50.0, 85.0, _timer)
			slack = 0.0
		Phase.SHOWING:
			# rod held off to his side (not across his face) while he shows the fish
			var hand := player.rig.joint(&"hand_r") if player.rig else Vector2(-4, 0)
			yaw = 0.0 if hand.x >= 0.0 else 180.0
			elev = 45.0
		Phase.SNAPPED:
			elev = 75.0
			slack = 1.0
	var k := clampf(delta * (14.0 if phase == Phase.CASTING or phase == Phase.HOOKING else 7.0), 0.0, 1.0)
	rod_pose.x = rad_to_deg(lerp_angle(deg_to_rad(rod_pose.x), deg_to_rad(yaw), k))
	rod_pose.y = lerpf(rod_pose.y, elev, k)
	line_slack = lerpf(line_slack, slack, clampf(delta * 6.0, 0.0, 1.0))


# ------------------------------------------------------------------ helpers for the views

## The rod's tip (local to the player): hand + rod vector, bowed by the line's pull.
func rod_points() -> PackedVector2Array:
	var r := rod()
	var hand := player.rig.joint(&"hand_r") if player and player.rig else Vector2(0, -8)
	var length := (r.length if r else 21.0) * rod_extend
	var yaw := deg_to_rad(rod_pose.x)
	var elev := deg_to_rad(rod_pose.y)
	var v := Vector2(cos(elev) * cos(yaw), cos(elev) * sin(yaw) * 0.8 - sin(elev))
	var tip := hand + v * length
	var bend := 0.0
	if encounter and phase == Phase.FIGHTING:
		bend = (0.25 + encounter.tension + (0.4 if encounter.is_struggling() else 0.0)) * (r.flexibility if r else 1.0) * 5.0
	elif phase == Phase.LANDING:
		bend = 3.0
	elif phase == Phase.NIBBLING or phase == Phase.BITE:
		bend = 1.0 + bobber_dip * 8.0
	var toward := Vector2.ZERO
	var end := line_end_world()
	if end != Vector2.INF:
		toward = (end - player.to_global(tip)).normalized()
	var bent_tip := tip + toward * bend + Vector2(0, bend * 0.4)
	var mid := hand + v * length * 0.55
	return PackedVector2Array([hand - v.normalized() * 3.0, hand, mid, bent_tip])


func rod_tip_world() -> Vector2:
	var pts := rod_points()
	return player.to_global(pts[3]) if pts.size() == 4 else player.global_position


## Where the line ends (world): the float, the hooked fish, the fish being landed; INF when no line is out.
func line_end_world() -> Vector2:
	match phase:
		Phase.CASTING:
			return flight_position()
		Phase.WAITING, Phase.APPROACH, Phase.NIBBLING, Phase.BITE, Phase.HOOKING:
			return bobber_pos
		Phase.FIGHTING:
			return fish_pos if fish_pos != Vector2.INF else bobber_pos
		Phase.LANDING:
			return landing_position()
	return Vector2.INF


## The float in the air: an arc from the rod tip to the target.
func flight_position() -> Vector2:
	var p := cast_from.lerp(bobber_pos, flight)
	var height := 16.0 + cast_from.distance_to(bobber_pos) * 0.18
	return p + Vector2(0, -height * 4.0 * flight * (1.0 - flight))


## A landed fish swinging out of the water to him.
func landing_position() -> Vector2:
	var t := clampf(_timer, 0.0, 1.0)
	var to := player.global_position + Vector2(0, -14)
	var p := _land_from.lerp(to, t)
	return p + Vector2(0, -26.0 * 4.0 * t * (1.0 - t))


func show_progress() -> float:
	return 1.0 - clampf(_timer / show_time, 0.0, 1.0) if phase == Phase.SHOWING else 0.0


## Plays one of his clips for the fishing (on his facing): `from_frame` to start at (−1: from the
## start), `backwards`, `speed` (0: hold that frame).
func _pose(anim: StringName, from_frame: int = -1, backwards: bool = false, speed: float = 1.0) -> void:
	if player == null:
		return
	var name_dir := StringName("%s_%s" % [anim, player.facing])
	if not player.can_play(name_dir):
		name_dir = player.idle_animation()
		from_frame = -1
		backwards = false
		speed = 1.0
	var sprite := player.sprite
	if sprite.animation != name_dir or from_frame >= 0:
		if backwards:
			sprite.play_backwards(name_dir)
		else:
			sprite.play(name_dir)
		if from_frame >= 0:
			sprite.frame = mini(from_frame, sprite.sprite_frames.get_frame_count(name_dir) - 1)
	sprite.speed_scale = speed
	if speed == 0.0:
		sprite.pause()


func _sound(set_name: StringName, at: Vector2, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var path := "res://assets/audio/sfx/%s.tres" % set_name
	if not ResourceLoader.exists(path) or _view == null:
		return
	var p := AudioStreamPlayer2D.new()
	p.stream = load(path)
	p.bus = &"SFX"
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.position = at
	p.finished.connect(p.queue_free)
	_view.add_child(p)
	p.play()


# ------------------------------------------------------------------ debug

## Debug: a fish bites the float now (skips the wait and the nibbles).
func debug_bite_now() -> void:
	if phase == Phase.WAITING or phase == Phase.APPROACH or phase == Phase.NIBBLING:
		if fish == null:
			fish = _choose_fish()
			if fish == null:
				fish = debug_force_fish
		if fish:
			_view.show_shadow(fish)
			shadow_pos = bobber_pos
			_bite()


## Debug: casts at once to the nearest open water within the rod's reach (or anywhere near).
func debug_cast_nearest() -> bool:
	if rod_in_hand() == null or waters == null or is_active():
		return false
	var best := Vector2.INF
	for b in waters.body_count():
		var at := waters.water_spot(b, debug_force_depth, player.global_position)
		if at != Vector2.INF and (best == Vector2.INF or at.distance_to(player.global_position) < best.distance_to(player.global_position)):
			best = at
	if best == Vector2.INF:
		return false
	rod_item = rod_in_hand()
	aim_dir = (best - player.global_position).normalized()
	cast_from = rod_tip_world()
	bobber_pos = best
	flight = 0.0
	_flight_time = 0.4
	_set_phase(Phase.CASTING)
	return true


## Debug: line tension straight to `value` (1.0 = full: the warning runs, then it snaps).
func debug_set_tension(value: float) -> void:
	if encounter:
		encounter.tension = value


## Debug: score the next reel as Perfect / Good / Miss (FishingEncounter.Reel) without timing it.
func debug_reel(outcome: int) -> void:
	if encounter and phase == Phase.FIGHTING:
		encounter.force_reel(outcome as FishingEncounter.Reel)
		_on_reel(outcome)
		for e in encounter.events:
			_on_event(e)
		if encounter.is_over():
			_finish_fight()


## Debug: this surprise next (FishingEncounter.Surprise: 1 speed-up, 2 slow-down, 3 reverse, 4 pause).
func debug_surprise(kind: int) -> void:
	if encounter:
		encounter.force_surprise(kind as FishingEncounter.Surprise)


## Debug: let the fish sit unreeled until it is about to slip away.
func debug_idle_escape() -> void:
	if encounter:
		encounter.idle = maxf(encounter.idle, encounter.rules.idle_escape * (1.0 + encounter.hook.escape_resistance) - 1.5)


## Debug: plays a fishing pose on its own (cast, hook, fight, land, snap, idle).
func debug_preview(which: StringName) -> void:
	match which:
		&"cast":
			_pose(&"tool_chop", 2, false, 1.6)
		&"charge":
			_pose(&"tool_chop", 2, false, 0.0)
		&"hook":
			_pose(&"tool_chop", 4, true, 2.0)
		&"fight":
			_pose(_fight_anim())
		&"land":
			_pose(&"tool_chop", 6, true, 1.4)
		&"snap":
			_pose(&"hit_react")
		_:
			_pose(&"idle")
