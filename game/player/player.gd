class_name Player
extends CharacterBody2D
## Top-down player: 8-way movement with acceleration/friction and 8-direction animations.
## Carries an Inventory (hotbar = first 10 slots) and Equipment (5 armour slots + 2 weapons);
## the SkeletonRig puts held items in his hands. Mobility from gear makes him faster.
## Left click (attack) uses the item in hand: tools play their use animation (ItemData.use_animation)
## toward the mouse, and hold the button to keep working. While a tool is out, the weapons are put away.
## Seeds and the bucket are used on the tile in front of him (the neighbour tile toward the mouse):
## every node in group "item_use_handler" (FarmLand) is asked to handle_item_use(slot, at); F
## (interact) asks them to interact(at) (harvesting a grown crop). Right click and R use the skills
## (skills); Q and E drink the potions (potions), refilled at the bonfire.
## Y switches stance: in combat stance the sword and shield are in his hands and he stands and walks on
## guard (combat_idle / combat_walk); in normal stance he stands relaxed with the sword in its scabbard
## at the hip and the shield on his back. Attacking with the sword (or a skill) draws it; picking a
## work tool or seeds puts the weapons away. Sprinting puts them away while he runs.

## Emitted on the frame a tool hits (chop lands, spade goes in): the item and the centre of the
## tile in front of him.
signal tool_used(item: ItemData, at: Vector2)
## Emitted after seeds / a bucket were used: what happened (&"planted", &"watered", &"filled"...).
signal item_used(item: ItemData, result: StringName)
## Health or stamina changed (the HUD orbs).
signal vitals_changed
## A monster hit him (after armor): how much.
signal hurt(amount: float)
## Health reached 0: he is knocked out and wakes at camp a moment later.
signal knocked_out
## An item was picked up from the ground (monster drops).
signal item_picked_up(item: ItemData)
## A swing landed on monsters: how many were hit.
signal struck(hits: int)
## A dash started (toward `direction`).
signal dashed(direction: Vector2)
## A skill (index in `skills`) was used.
signal skill_used(index: int)
## A potion (index in `potions`) was drunk.
signal potion_drunk(index: int)
## Weapons drawn (combat stance) or put away (normal stance).
signal stance_changed(combat: bool)
## Potion charges changed (drunk, or refilled at the bonfire: refilled = true).
signal potions_changed(refilled: bool)

## Tile size, for aiming at the tile in front.
const TILE := 16
const DUST_TEXTURE := preload("res://assets/art/environment/forest/fx_dust.png")

## Animation suffixes, indexed by direction: 0 = east, then clockwise in 45° steps (Godot's +y is down).
const FACINGS: Array[StringName] = [
	&"east", &"south_east", &"south", &"south_west",
	&"west", &"north_west", &"north", &"north_east",
]

@export var max_speed: float = 90.0
@export var acceleration: float = 900.0
@export var friction: float = 1100.0
@export_group("Sprint and dash")
## Holding sprint (Shift) while moving: speed x this, the sprint_* run cycle, stamina drains.
@export var sprint_multiplier: float = 1.6
@export var sprint_stamina_per_second: float = 9.0
## Out of stamina, he can't sprint again until it is back above this.
@export var sprint_recover_stamina: float = 20.0
## Dash (Space): a burst toward the move direction (or where he faces), dodging hits on the way.
@export var dash_speed: float = 300.0
@export var dash_time: float = 0.22
@export var dash_stamina_cost: float = 15.0
## Seconds after a dash before the next (the skill wheel shows it counting down).
@export var dash_cooldown: float = 1.5
## Seconds between afterimages left behind during a dash.
@export var dash_ghost_interval: float = 0.035
@export_group("Skills")
## Combat skills on the skill wheel, each used with its action (Wide Slash on E, Piercing Thrust on R).
@export var skills: Array[SkillData] = []
@export_group("Potions")
## Flasks beside the orbs: the health potion (Q) and the stamina potion (E). Refilled at the bonfire.
@export var potions: Array[PotionData] = []
@export_group("Camera")
## How quickly the camera catches up with him (higher = tighter).
@export var camera_follow_speed: float = 8.0
@export_group("")
## Seconds of standing still before an idle fidget (random within this range).
@export var fidget_interval: Vector2 = Vector2(6.0, 12.0)
## Idle fidget animations; each needs "<name>_<facing>" in the SpriteFrames.
@export var fidgets: Array[StringName] = [&"fidget_scratch"]
## Gear and items he starts with.
@export var start_kit: StartKit
## Speed bonus per point of Mobility (0.03 = +3% each).
@export var speed_per_mobility: float = 0.03
## Use animation -> the frame (from 0) the tool hits on (tool_used is emitted then).
@export var use_impact_frames: Dictionary = {&"tool_chop": 3, &"tool_dig": 3, &"attack_strike": 3}
## Seconds he is busy after using seeds or the bucket.
@export var ground_use_time: float = 0.45

@export_group("Vitals")
@export var max_health: float = 100.0
## Stamina: swinging a tool or using seeds / the bucket spends it; it comes back while not working.
## A tool can't be used without enough stamina for it.
@export var max_stamina: float = 100.0
@export var stamina_regen: float = 6.0 # per second
@export var tool_stamina_cost: float = 4.0 # each swing (axe, hoe, pickaxe, shovel)
@export var ground_use_stamina_cost: float = 1.0 # planting, watering, filling the bucket
@export_group("Combat")
## How far a swing reaches (pixels from his middle) and how wide its arc is (degrees each side).
@export var weapon_reach: float = 26.0
@export var tool_reach: float = 20.0
@export var swing_arc: float = 75.0
## Gear stats: each Offense point adds this much damage (0.05 = +5%), each Precision point this
## much critical chance (a critical hit does crit_multiplier), each Defense point blocks this much
## of a monster's hit (capped at max_resist), each Endurance point adds this much max stamina.
@export var damage_per_offense: float = 0.05
@export var crit_per_precision: float = 0.02
@export var crit_multiplier: float = 1.5
@export var resist_per_defense: float = 0.02
@export var max_resist: float = 0.75
@export var stamina_per_endurance: float = 5.0
## After a hit he can't be hurt again for this long (seconds), and is pushed back this hard.
@export var invulnerable_time: float = 0.7
@export var hit_knockback: float = 160.0
## Seconds knocked out before waking at the camp.
@export var knockout_time: float = 2.5
@export_group("")

var health: float = 100.0
var stamina: float = 100.0
## Where he wakes after being knocked out (his start position: the camp).
var respawn_point: Vector2
var _base_max_health: float = 100.0
var _base_max_stamina: float = 100.0
var _health_regen: float = 0.0
var _stamina_regen_bonus: float = 0.0
var _invulnerable: float = 0.0
var _knock: Vector2 = Vector2.ZERO
var _flash: float = 0.0
var _knocked_out: float = 0.0
var _rng := RandomNumberGenerator.new()

## Armour slot -> the paperdoll layer sprite that draws it over the body.
const LAYER_NODES := {
	ItemData.Slot.LEGS: ^"LegsLayer", ItemData.Slot.CHEST: ^"ChestLayer", ItemData.Slot.HEAD: ^"HeadLayer",
}

var facing: StringName = &"south"
var _idle_time: float = 0.0
var _next_fidget: float = 0.0
var _fidgeting: bool = false
var _base_speed: float = 0.0
var _using: ItemData = null
var _sprinting: bool = false
var _winded: bool = false # ran out of stamina sprinting
var _dash_left: float = 0.0
var _dash_dir: Vector2 = Vector2.ZERO
var _dash_cooldown_left: float = 0.0
var _ghost_left: float = 0.0
var _dust_step: float = 0.0
var _skill: SkillData = null # the skill being swung (with _using)
var _skill_aim: Vector2 = Vector2.RIGHT
var _skill_cooldowns: Dictionary = {} # skill index -> seconds left
var _potion_charges: Dictionary = {} # potion index -> drinks left
var _potion_cooldowns: Dictionary = {} # potion index -> seconds left
var _restoring: Array[Dictionary] = [] # {stat, per_second, left}: potions still working
var _rest_check: float = 0.0
## Combat stance (Y): weapons in hand, guarded idle and walk. See set_combat_stance().
var combat_stance: bool = false

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var camera: Camera2D = $Camera2D
var _cam_follow: Vector2 # where the camera's smooth follow has got to (world)
@onready var inventory: Inventory = $Inventory
@onready var equipment: Equipment = $Equipment
@onready var rig: SkeletonRig = $Skeleton


func _ready() -> void:
	add_to_group(&"player")
	_base_speed = max_speed
	_cam_follow = global_position
	_base_max_health = max_health
	_base_max_stamina = max_stamina
	health = max_health
	stamina = max_stamina
	respawn_point = global_position
	_rng.randomize()
	sprite.animation_finished.connect(_on_animation_finished)
	sprite.frame_changed.connect(_on_frame_changed)
	equipment.changed.connect(_on_equipment_changed)
	inventory.selected_changed.connect(_on_selected_changed)
	inventory.slot_changed.connect(func(_i: int) -> void: _refresh_held())
	if start_kit:
		for item in start_kit.equipped:
			equipment.equip(item)
		for i in start_kit.items.size():
			var n := start_kit.counts[i] if i < start_kit.counts.size() else 1
			var at := start_kit.slots[i] if i < start_kit.slots.size() else -1
			if at >= 0 and at < inventory.size and inventory.get_stack(at).is_empty():
				inventory.put(at, start_kit.items[i], n)
			else:
				inventory.add(start_kit.items[i], n)
	for i in potions.size():
		_potion_charges[i] = potions[i].max_charges if potions[i] else 0
	_refresh_held()
	reset_idle_timer()


func _unhandled_input(event: InputEvent) -> void:
	for i in Inventory.HOTBAR_SIZE:
		if event.is_action_pressed(StringName("hotbar_%d" % (i + 1))):
			inventory.select(i)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed(&"hotbar_next"):
		inventory.select_next(1)
	elif event.is_action_pressed(&"hotbar_prev"):
		inventory.select_next(-1)
	elif event.is_action_pressed(&"debug_skeleton"):
		rig.show_skeleton = not rig.show_skeleton
	elif event.is_action_pressed(&"stance"):
		set_combat_stance(not combat_stance)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"attack"):
		if use_held_item():
			get_viewport().set_input_as_handled()
	elif _potion_index_for(event) >= 0:
		if drink_potion(_potion_index_for(event)):
			get_viewport().set_input_as_handled()
	elif _skill_index_for(event) >= 0:
		if use_skill(_skill_index_for(event)):
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"interact"):
		if not _using and interact_ahead():
			get_viewport().set_input_as_handled()


## Uses the selected item, facing `toward` (a world position; default the mouse): a tool plays its
## use animation; seeds / a bucket act on the tile in front; anything else harvests a grown crop
## there. False when nothing happened or he is already busy using something.
func use_held_item(toward: Vector2 = Vector2.INF) -> bool:
	if _using or _knocked_out > 0.0 or is_dashing():
		return false
	var target := get_global_mouse_position() if toward == Vector2.INF else toward
	if target.distance_to(global_position) > 1.0:
		facing = facing_from(target - global_position)
	var selected := inventory.selected_item()
	if selected and selected.is_used_on_ground():
		return _use_on_ground(selected)
	var item := main_hand_item()
	if item == null or item.use_animation == &"":
		return interact_ahead()
	if not combat_stance and item == equipment.get_item(ItemData.Slot.PRIMARY):
		set_combat_stance(true) # swinging the sword draws it
	var anim := StringName("%s_%s" % [item.use_animation, facing])
	if not sprite.sprite_frames.has_animation(anim) or not spend_stamina(tool_stamina_cost):
		return false
	_using = item
	_fidgeting = false
	reset_idle_timer()
	sprite.play(anim)
	return true


func _potion_index_for(event: InputEvent) -> int:
	for i in potions.size():
		if potions[i] and potions[i].action != &"" and event.is_action_pressed(potions[i].action):
			return i
	return -1


## Drinks potion `index`: one charge, then it restores its vital over its seconds (sparkles, a gulp).
## Not with no charges left, on its cooldown, knocked out, or when that vital is already full.
func drink_potion(index: int) -> bool:
	if index < 0 or index >= potions.size() or potions[index] == null or _knocked_out > 0.0:
		return false
	var potion := potions[index]
	if potion_charges(index) <= 0 or potion_cooldown_left(index) > 0.0 or _vital_full(potion.stat):
		return false
	_potion_charges[index] = potion_charges(index) - 1
	_potion_cooldowns[index] = potion.cooldown
	if potion.seconds <= 0.0:
		_restore(potion.stat, potion.amount)
	else:
		_restoring.append({"stat": potion.stat, "per_second": potion.amount / potion.seconds, "left": potion.seconds})
	_sparkle(potion.color)
	if potion.sound != &"":
		_play_sound(potion.sound)
	potion_drunk.emit(index)
	potions_changed.emit(false)
	return true


func potion_charges(index: int) -> int:
	return int(_potion_charges.get(index, 0))


func potion_cooldown_left(index: int) -> float:
	return float(_potion_cooldowns.get(index, 0.0))


## Fills every flask back up (resting at the bonfire, waking at camp).
func refill_potions() -> void:
	var changed := false
	for i in potions.size():
		if potions[i] and potion_charges(i) < potions[i].max_charges:
			_potion_charges[i] = potions[i].max_charges
			changed = true
	if changed:
		potions_changed.emit(true)


func _vital_full(stat: StringName) -> bool:
	return health >= max_health if stat == &"health" else stamina >= max_stamina


func _restore(stat: StringName, amount: float) -> void:
	if stat == &"health":
		heal(amount)
	else:
		stamina = minf(stamina + amount, max_stamina)
		vitals_changed.emit()


## Potions still working, potion cooldowns, and refilling by the bonfire.
func _update_potions(delta: float) -> void:
	for i: int in _potion_cooldowns.keys():
		_potion_cooldowns[i] = maxf(float(_potion_cooldowns[i]) - delta, 0.0)
	for r in _restoring:
		var step := minf(delta, float(r["left"]))
		_restore(r["stat"], float(r["per_second"]) * step)
		r["left"] = float(r["left"]) - step
	_restoring = _restoring.filter(func(r: Dictionary) -> bool: return float(r["left"]) > 0.0)
	_rest_check -= delta
	if _rest_check <= 0.0:
		_rest_check = 0.5
		for node: Node in get_tree().get_nodes_in_group(&"rest_point"):
			var fire := node as Node2D
			if fire and fire.global_position.distance_to(global_position) <= float(fire.get(&"rest_radius")):
				refill_potions()
				break


## Coloured motes rising around him (a potion working).
func _sparkle(color: Color) -> void:
	var p := CPUParticles2D.new()
	p.position = Vector2(0, -10)
	p.one_shot = true
	p.explosiveness = 0.2
	p.amount = 14
	p.lifetime = 0.9
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(7, 8)
	p.direction = Vector2.UP
	p.spread = 15.0
	p.initial_velocity_min = 10.0
	p.initial_velocity_max = 22.0
	p.gravity = Vector2.ZERO
	p.color = color
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	p.z_index = 1
	p.finished.connect(p.queue_free)
	add_child(p)
	p.emitting = true


func _skill_index_for(event: InputEvent) -> int:
	for i in skills.size():
		if skills[i] and skills[i].action != &"" and event.is_action_pressed(skills[i].action):
			return i
	return -1


## Uses skill `index` toward `toward` (a world position; default the mouse): swings the item in hand
## with the skill's animation; it hits on the impact frame (_skill_hit). Needs something that does
## damage in hand, the stamina, and the skill off cooldown. True if he started it.
func use_skill(index: int, toward: Vector2 = Vector2.INF) -> bool:
	if index < 0 or index >= skills.size() or skills[index] == null:
		return false
	var skill := skills[index]
	if _using or _knocked_out > 0.0 or is_dashing() or skill_cooldown_left(index) > 0.0:
		return false
	var item := skill_item()
	if item == null or stamina < skill.stamina_cost:
		return false
	if not combat_stance and item == equipment.get_item(ItemData.Slot.PRIMARY):
		set_combat_stance(true)
	var target := get_global_mouse_position() if toward == Vector2.INF else toward
	var to := target - (global_position + Vector2(0, -6))
	_skill_aim = to.normalized() if to.length() > 1.0 else facing_vector(facing)
	facing = facing_from(_skill_aim)
	var anim := StringName("%s_%s" % [skill.animation, facing])
	if not sprite.sprite_frames.has_animation(anim):
		return false
	spend_stamina(skill.stamina_cost)
	_skill_cooldowns[index] = skill.cooldown
	_using = item
	_skill = skill
	_fidgeting = false
	reset_idle_timer()
	sprite.play(anim)
	sprite.speed_scale = skill.speed_scale
	skill_used.emit(index)
	return true


## What a skill swings: the item in hand if it does damage, else the primary weapon.
func skill_item() -> ItemData:
	var item := main_hand_item()
	if item and item.base_damage > 0.0:
		return item
	var primary := equipment.get_item(ItemData.Slot.PRIMARY)
	return primary if primary and primary.base_damage > 0.0 else null


func skill_cooldown_left(index: int) -> float:
	return float(_skill_cooldowns.get(index, 0.0))


func dash_cooldown_left() -> float:
	return _dash_cooldown_left


## True when skill `index` could be used right now as far as gear and stamina go (the wheel dims it
## otherwise; the cooldown is shown separately).
func can_afford_skill(index: int) -> bool:
	return index >= 0 and index < skills.size() and skills[index] != null \
		and skill_item() != null and stamina >= skills[index].stamina_cost


## The skill lands: every monster in its shape (a wide arc, or a line ahead) is hit with the item's
## base damage x the skill's multiplier, in the skill's element. Steps forward (lunge), flashes its
## effect, plays its sound. Returns how many were hit.
func _skill_hit(skill: SkillData, item: ItemData) -> int:
	var center := global_position + Vector2(0, -6)
	var element := skill.element if skill.element != &"" else item.element
	var base := item.base_damage * skill.damage_multiplier
	var hits := 0
	for node: Node in get_tree().get_nodes_in_group(&"monster"):
		var m := node as Monster
		if m == null:
			continue
		var to := m.global_position + Vector2(0, -6) - center
		var r := m.data.body_radius
		if skill.shape == SkillData.Shape.LINE:
			var along := to.dot(_skill_aim)
			if along < -r or along > skill.reach + r or absf(_skill_aim.cross(to)) > skill.width + r:
				continue
		else:
			if to.length() > skill.reach + r:
				continue
			if to.length() > 8.0 and rad_to_deg(absf(_skill_aim.angle_to(to))) > skill.arc:
				continue
		_hit_monster(m, base, element)
		hits += 1
	if skill.lunge > 0.0:
		velocity += _skill_aim * sqrt(2.0 * friction * skill.lunge) # friction stops him after `lunge` px
	SkillEffect.spawn(skill, get_parent(), position + Vector2(0, -6), _skill_aim)
	if skill.sound != &"":
		_play_sound(skill.sound)
	if hits > 0:
		struck.emit(hits)
	return hits


func _hit_monster(m: Monster, base_damage: float, element: StringName) -> void:
	var dmg := m.damage_from(base_damage, element) * (1.0 + damage_per_offense * equipment.total(&"offense"))
	if _rng.randf() < crit_per_precision * equipment.total(&"precision"):
		dmg *= crit_multiplier
	m.take_hit(dmg, global_position)


## Spends stamina if there is enough (or always, with force: it just bottoms out). False if too tired.
func spend_stamina(amount: float, force: bool = false) -> bool:
	if stamina < amount and not force:
		return false
	stamina = maxf(stamina - amount, 0.0)
	vitals_changed.emit()
	return true


## Takes damage straight (no armor, no knockback). Health doesn't go below 0.
func take_damage(amount: float) -> void:
	health = clampf(health - amount, 0.0, max_health)
	vitals_changed.emit()
	if health <= 0.0 and _knocked_out <= 0.0:
		_knock_out()


## A monster's hit from `from`: armor (Defense) blocks part of it, he flashes, is pushed back and
## can't be hurt again for a moment. Returns the damage taken (0 while invulnerable or down).
func take_hit(amount: float, from: Vector2) -> float:
	if _invulnerable > 0.0 or _knocked_out > 0.0 or health <= 0.0 or is_dashing():
		return 0.0 # a dash goes through hits
	var dealt := amount * (1.0 - resistance())
	_invulnerable = invulnerable_time
	_flash = 1.0
	_knock = (global_position - from).normalized() * hit_knockback
	hurt.emit(dealt)
	take_damage(dealt)
	return dealt


## Share of a monster's hit his armor blocks (Defense, capped).
func resistance() -> float:
	return clampf(equipment.total(&"defense") * resist_per_defense, 0.0, max_resist)


func is_knocked_out() -> bool:
	return _knocked_out > 0.0


func _knock_out() -> void:
	_knocked_out = knockout_time
	_using = null
	_skill = null
	sprite.speed_scale = 1.0
	velocity = Vector2.ZERO
	knocked_out.emit()
	var t := create_tween()
	t.tween_property(self, ^"modulate:a", 0.0, 0.8)


func _wake_at_camp() -> void:
	global_position = respawn_point
	reset_physics_interpolation() # a jump, not a move: don't slide there
	health = max_health
	stamina = max_stamina
	_invulnerable = 2.0
	_restoring.clear()
	refill_potions()
	snap_camera()
	modulate = Color.WHITE
	sprite.play(idle_animation())
	vitals_changed.emit()


## A swing with `item` lands: every monster in reach in front of him is hit (base damage x the
## monster's multiplier for the item's element, more with Offense, sometimes critical with
## Precision). Returns how many were hit.
func strike(item: ItemData) -> int:
	if item == null or item.base_damage <= 0.0:
		return 0
	var reach := tool_reach if item.is_tool() else weapon_reach
	var center := global_position + Vector2(0, -6)
	var ahead := facing_vector(facing)
	var hits := 0
	for node: Node in get_tree().get_nodes_in_group(&"monster"):
		var m := node as Monster
		if m == null:
			continue
		var to := m.global_position + Vector2(0, -6) - center
		if to.length() > reach + m.data.body_radius:
			continue
		if to.length() > 8.0 and rad_to_deg(absf(ahead.angle_to(to))) > swing_arc:
			continue
		_hit_monster(m, item.base_damage, item.element)
		hits += 1
	if hits > 0:
		struck.emit(hits)
	return hits


func heal(amount: float) -> void:
	health = clampf(health + amount, 0.0, max_health)
	vitals_changed.emit()


## True while a use animation is playing.
func is_using() -> bool:
	return _using != null


## The tile he stands on (his feet).
func current_cell() -> Vector2i:
	return Vector2i((global_position / TILE).floor())


## The tile in front of him: his tile plus one step in his facing (diagonals included).
func front_cell() -> Vector2i:
	return current_cell() + facing_step(facing)


## Centre of the tile in front of him (where tools, seeds and the bucket act).
func front_point() -> Vector2:
	return Vector2(front_cell() * TILE) + Vector2(TILE, TILE) / 2.0


## The tile he would act on if he used something now (toward the mouse), without turning him.
func aim_cell() -> Vector2i:
	var to_mouse := get_global_mouse_position() - global_position
	return current_cell() + facing_step(facing_from(to_mouse) if to_mouse.length() > 1.0 else facing)


## Asks the use handlers (FarmLand) to interact with the tile in front (harvest a grown crop).
func interact_ahead() -> bool:
	for handler: Node in get_tree().get_nodes_in_group(&"item_use_handler"):
		if handler.has_method(&"interact") and handler.interact(front_point()):
			_play_idle()
			return true
	return false


func _use_on_ground(item: ItemData) -> bool:
	var result := &""
	for handler: Node in get_tree().get_nodes_in_group(&"item_use_handler"):
		if handler.has_method(&"handle_item_use"):
			result = handler.handle_item_use(inventory.selected, front_point())
			if result != &"":
				break
	_play_idle()
	if result == &"":
		return false
	if result != &"harvested":
		spend_stamina(ground_use_stamina_cost, true)
	_using = item
	if result == &"watered" or result == &"poured":
		rig.pour_once()
	get_tree().create_timer(ground_use_time).timeout.connect(func() -> void: _using = null)
	item_used.emit(item, result)
	return true


func _play_idle() -> void:
	_fidgeting = false
	reset_idle_timer()
	sprite.play(idle_animation())


## Moves the item in an inventory slot into its equipment slot; what was worn goes back to the inventory.
func equip_from_inventory(index: int) -> bool:
	var stack := inventory.get_stack(index)
	if stack.is_empty() or not stack.item.is_equippable():
		return false
	var item := inventory.remove(index, 1)
	var previous := equipment.equip(item)
	if previous and inventory.put(index, previous) > 0:
		inventory.add(previous)
	return true


## Takes off a piece of gear into the inventory (stays on if there is no room).
func unequip_to_inventory(slot: ItemData.Slot) -> bool:
	var item := equipment.get_item(slot)
	if item == null:
		return false
	if inventory.add(item) > 0:
		return false
	equipment.unequip(slot)
	return true


## The item in the main hand: the selected hotbar tool/weapon, otherwise the primary weapon
## (none while seeds are selected: farming puts the weapons away).
func main_hand_item() -> ItemData:
	var selected := inventory.selected_item()
	if combat_stance:
		var primary := equipment.get_item(ItemData.Slot.PRIMARY)
		if primary:
			return primary # combat stance: the sword, whatever the hotbar holds
	if selected and selected.is_holdable() and selected.slot != ItemData.Slot.SECONDARY:
		return selected
	if selected and selected.kind == ItemData.Kind.SEED:
		return null
	return equipment.get_item(ItemData.Slot.PRIMARY)


func _on_equipment_changed(slot: ItemData.Slot, item: ItemData) -> void:
	if slot == ItemData.Slot.PRIMARY and item == null and combat_stance:
		set_combat_stance(false) # nothing left to fight with
	max_speed = _base_speed * (1.0 + speed_per_mobility * equipment.total(&"mobility"))
	_apply_gear_vitals()
	if LAYER_NODES.has(slot):
		var layer := get_node(LAYER_NODES[slot]) as AnimatedSprite2D
		layer.sprite_frames = item.layer_frames if item else null
		layer.visible = item != null and item.layer_frames != null
		if rig:
			rig.refresh()
	_refresh_held()


func _refresh_held() -> void:
	if rig == null:
		return
	var main := main_hand_item()
	var selected := inventory.selected_item()
	var primary := equipment.get_item(ItemData.Slot.PRIMARY)
	var secondary := equipment.get_item(ItemData.Slot.SECONDARY)
	var drawn := weapons_drawn()
	# Out of combat stance the sword stays in its scabbard: the hand holds only a selected tool.
	var shown := main if drawn or main != primary else null
	rig.hold(rig.main_hand, shown)
	# Work tools (and seeds) take both hands: the weapons are put away meanwhile.
	var farming := (shown and shown.is_tool()) or (selected and selected.kind == ItemData.Kind.SEED)
	var shield := secondary if drawn and not farming else null
	rig.hold(rig.off_hand, shield)
	# What isn't in hand is carried: the sword at the hip, the shield on the back.
	var sword_away := primary if primary and shown != primary and primary.stow == &"hip" else null
	var shield_away := secondary if secondary and shield == null and secondary.stow == &"back" else null
	rig.stow(sword_away, shield_away)


## Weapons out: combat stance, except while sprinting (he runs with them put away).
func weapons_drawn() -> bool:
	return combat_stance and not _sprinting


## Switches between combat stance (weapons drawn, guarded idle and walk) and normal stance.
func set_combat_stance(on: bool) -> void:
	if on == combat_stance:
		return
	if on and equipment.get_item(ItemData.Slot.PRIMARY) == null:
		return # nothing to draw
	combat_stance = on
	_fidgeting = false
	reset_idle_timer()
	_refresh_held()
	if not _using and not is_dashing():
		var moving := velocity.length() > 5.0
		sprite.play(StringName(_gait(moving) + "_" + facing))
	stance_changed.emit(on)


## The idle animation for the stance: combat_idle on guard, idle when relaxed.
func idle_animation() -> StringName:
	return StringName(_gait(false) + "_" + facing)


## Animation base name for standing (moving false) or walking in the current stance.
func _gait(moving: bool) -> String:
	var base := "walk" if moving else "idle"
	if weapons_drawn() and can_play(StringName("combat_%s_%s" % [base, facing])):
		return "combat_" + base
	return base


func _on_selected_changed(_index: int) -> void:
	# Taking out a work tool or seeds puts the weapons away.
	var selected := inventory.selected_item()
	if combat_stance and selected and (selected.is_tool() or selected.kind == ItemData.Kind.SEED):
		set_combat_stance(false)
	_refresh_held()


## Max health / stamina and regeneration from gear (Endurance, set bonuses).
func _apply_gear_vitals() -> void:
	var bonus := equipment.set_bonus_stats()
	max_health = _base_max_health + float(bonus.get(&"max_health", 0.0))
	max_stamina = _base_max_stamina + float(bonus.get(&"max_stamina", 0.0)) \
		+ stamina_per_endurance * equipment.total(&"endurance")
	_health_regen = float(bonus.get(&"health_regen", 0.0))
	_stamina_regen_bonus = float(bonus.get(&"stamina_regen", 0.0))
	health = minf(health, max_health)
	stamina = minf(stamina, max_stamina)
	vitals_changed.emit()


func _physics_process(delta: float) -> void:
	if _knocked_out > 0.0:
		_knocked_out -= delta
		if _knocked_out <= 0.0:
			_wake_at_camp()
		return
	_invulnerable = maxf(_invulnerable - delta, 0.0)
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 5.0, 0.0)
		modulate = Color.WHITE.lerp(Color(2.0, 0.7, 0.7), _flash) # the whole figure: body, clothes, held items
	elif _invulnerable > 0.0:
		modulate = Color(1, 1, 1, 0.55 if int(_invulnerable * 12.0) % 2 == 0 else 1.0) # blink while protected
	elif modulate != Color.WHITE:
		modulate = Color.WHITE
	if not _using and not _sprinting and not is_dashing() and stamina < max_stamina:
		stamina = minf(stamina + (stamina_regen + _stamina_regen_bonus) * delta, max_stamina)
		vitals_changed.emit()
	if _health_regen > 0.0 and health < max_health and health > 0.0:
		health = minf(health + _health_regen * delta, max_health)
		vitals_changed.emit()
	var input := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if _using:
		input = Vector2.ZERO # planted while swinging
	var moving := input != Vector2.ZERO
	_dash_cooldown_left = maxf(_dash_cooldown_left - delta, 0.0)
	for i: int in _skill_cooldowns.keys():
		_skill_cooldowns[i] = maxf(float(_skill_cooldowns[i]) - delta, 0.0)
	_update_potions(delta)
	if Input.is_action_just_pressed(&"dash"):
		dash(input)

	if is_dashing():
		_dash_left -= delta
		# Full speed, then easing off over the last third so it doesn't stop dead.
		var t := clampf(_dash_left / (dash_time * 0.35), 0.0, 1.0)
		velocity = _dash_dir * lerpf(max_speed, dash_speed, t)
		_ghost_left -= delta
		if _ghost_left <= 0.0:
			_ghost_left = dash_ghost_interval
			_leave_ghost()
		if _dash_left <= 0.0:
			_end_dash()
		moving = true
	else:
		_update_sprint(moving, delta)
		var speed := max_speed * (sprint_multiplier if _sprinting else 1.0)
		if moving:
			velocity = velocity.move_toward(input * speed, acceleration * (1.5 if _sprinting else 1.0) * delta)
			facing = facing_from(input)
		else:
			velocity = velocity.move_toward(Vector2.ZERO, friction * delta)

	velocity += _knock
	_knock = _knock.move_toward(Vector2.ZERO, 900.0 * delta)
	move_and_slide()
	velocity -= _knock # the push isn't kept as his own speed
	_follow_camera(delta)
	_update_animation(moving, delta)


func set_camera_limits(world_rect: Rect2) -> void:
	camera.limit_left = int(world_rect.position.x)
	camera.limit_top = int(world_rect.position.y)
	camera.limit_right = int(world_rect.end.x)
	camera.limit_bottom = int(world_rect.end.y)
	snap_camera()


## The camera trails him smoothly, but always a whole number of pixels away from him. With pixel snap
## on, a camera at a fractional offset rounds differently from his own position every frame, so he
## jittered a pixel back and forth on screen while running (it read as blur). Physics interpolation
## moves both by the same amount between physics steps, so he stays put on screen and the world scrolls.
func _follow_camera(delta: float) -> void:
	_cam_follow = _cam_follow.lerp(global_position, 1.0 - exp(-camera_follow_speed * delta))
	camera.position = (_cam_follow - global_position).round()


## Puts the camera straight on him (after a jump such as waking at camp), with no catching up.
func snap_camera() -> void:
	_cam_follow = global_position
	camera.position = Vector2.ZERO
	camera.reset_smoothing()
	camera.reset_physics_interpolation()


static func facing_from(dir: Vector2) -> StringName:
	var index := wrapi(roundi(dir.angle() / (PI / 4.0)), 0, 8)
	return FACINGS[index]


## Restart the countdown to the next idle fidget.
func reset_idle_timer() -> void:
	_idle_time = 0.0
	_next_fidget = randf_range(fidget_interval.x, fidget_interval.y)


func _update_animation(moving: bool, delta: float) -> void:
	if _using:
		return # the use animation plays out; _on_animation_finished takes over
	if moving:
		_fidgeting = false
		reset_idle_timer()
	else:
		if _fidgeting:
			return # let the fidget finish; _on_animation_finished returns to idle
		_idle_time += delta
		if _idle_time >= _next_fidget and _start_fidget():
			return
	if is_dashing():
		return # the dash clip plays out
	var gait := _gait(true)
	sprite.speed_scale = 1.0
	if moving and _sprinting:
		if can_play(StringName("sprint_" + facing)):
			gait = "sprint"
		else:
			sprite.speed_scale = sprint_multiplier # worn gear without a run cycle: a faster walk
	var anim := StringName(gait + "_" + facing) if moving else idle_animation()
	if sprite.animation == anim:
		return
	# Keep the cycle in step when only the direction changes.
	var keep_phase := moving and String(sprite.animation).begins_with(gait + "_")
	var frame := sprite.frame
	var progress := sprite.frame_progress
	sprite.play(anim)
	if keep_phase:
		sprite.set_frame_and_progress(frame, progress)


## True if the body and every worn layer have `anim` (worn gear is only drawn for some clips).
func can_play(anim: StringName) -> bool:
	if not sprite.sprite_frames.has_animation(anim):
		return false
	for node_path: NodePath in LAYER_NODES.values():
		var layer := get_node(node_path) as AnimatedSprite2D
		if layer.visible and layer.sprite_frames and not layer.sprite_frames.has_animation(anim):
			return false
	return true


func is_sprinting() -> bool:
	return _sprinting


func is_dashing() -> bool:
	return _dash_left > 0.0


## Sprint while the button is held, he is moving and has stamina; out of stamina he is winded
## until it is back above sprint_recover_stamina.
func _update_sprint(moving: bool, delta: float) -> void:
	var was_sprinting := _sprinting
	_update_sprint_state(moving, delta)
	if _sprinting != was_sprinting and combat_stance:
		_refresh_held() # weapons away while running, back in hand after


func _update_sprint_state(moving: bool, delta: float) -> void:
	if _winded and stamina >= sprint_recover_stamina:
		_winded = false
	var want := moving and not _using and not _winded and Input.is_action_pressed(&"sprint")
	if want and stamina > 0.0:
		_sprinting = true
		stamina = maxf(stamina - sprint_stamina_per_second * delta, 0.0)
		vitals_changed.emit()
		if stamina <= 0.0:
			_winded = true
			_sprinting = false
		_dust_step -= delta
		if _dust_step <= 0.0:
			_dust_step = 0.2
			_kick_dust(4, 0.4)
	else:
		_sprinting = false


## A quick burst toward `direction` (zero: where he faces). Costs stamina; not while swinging, knocked
## out or cooling down. True if he dashed.
func dash(direction: Vector2 = Vector2.ZERO) -> bool:
	if _using or _knocked_out > 0.0 or is_dashing() or _dash_cooldown_left > 0.0 or stamina < dash_stamina_cost:
		return false
	_dash_dir = direction.normalized() if direction != Vector2.ZERO else facing_vector(facing)
	facing = facing_from(_dash_dir)
	stamina -= dash_stamina_cost
	vitals_changed.emit()
	_dash_left = dash_time
	_ghost_left = 0.0
	_fidgeting = false
	reset_idle_timer()
	var anim := StringName("dash_" + facing)
	sprite.speed_scale = 1.0
	if can_play(anim):
		# The clip's first frames are the crouch before the burst: start on the push-off.
		sprite.play(anim)
		sprite.frame = 1
	_kick_dust(8, 0.6)
	_play_sound(&"dash_whoosh")
	dashed.emit(_dash_dir)
	return true


func _end_dash() -> void:
	_dash_left = 0.0
	_dash_cooldown_left = dash_cooldown
	velocity = _dash_dir * max_speed
	sprite.play(idle_animation())


## An afterimage: the body and worn layers as they are drawn right now, fading where he was.
func _leave_ghost() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var ghost := Node2D.new()
	ghost.position = position
	ghost.modulate = Color(0.75, 0.85, 1.0, 0.45)
	for node: AnimatedSprite2D in [sprite] + _layer_sprites():
		if not node.visible or node.sprite_frames == null or not node.sprite_frames.has_animation(node.animation):
			continue
		var copy := Sprite2D.new()
		copy.texture = node.sprite_frames.get_frame_texture(node.animation, node.frame)
		copy.centered = node.centered
		copy.offset = node.offset
		copy.position = node.position
		copy.flip_h = node.flip_h
		ghost.add_child(copy)
	parent.add_child(ghost)
	parent.move_child(ghost, get_index()) # behind him when level
	var t := ghost.create_tween()
	t.tween_property(ghost, ^"modulate:a", 0.0, 0.25)
	t.tween_callback(ghost.queue_free)


func _layer_sprites() -> Array[AnimatedSprite2D]:
	var out: Array[AnimatedSprite2D] = []
	for node_path: NodePath in LAYER_NODES.values():
		out.append(get_node(node_path) as AnimatedSprite2D)
	return out


## A puff of dust at his feet (sprint steps, dash take-off).
func _kick_dust(amount: int, lifetime: float) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var p := CPUParticles2D.new()
	p.position = position + Vector2(0, -1)
	p.texture = DUST_TEXTURE
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = amount
	p.lifetime = lifetime
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(4, 1)
	p.direction = Vector2(-velocity.normalized().x, -0.6) if velocity.length() > 1.0 else Vector2(0, -1)
	p.spread = 50.0
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 18.0
	p.gravity = Vector2(0, -4)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.0
	p.color = Color(0.62, 0.53, 0.40, 0.55)
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	p.finished.connect(p.queue_free)
	parent.add_child(p)
	p.emitting = true


func _play_sound(set_name: StringName) -> void:
	var path := "res://assets/audio/sfx/%s.tres" % set_name
	if not ResourceLoader.exists(path):
		return
	var player := AudioStreamPlayer2D.new()
	player.stream = load(path)
	player.bus = &"SFX"
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()


func _start_fidget() -> bool:
	reset_idle_timer()
	if fidgets.is_empty() or weapons_drawn():
		return false # no fidgeting on guard
	var anim := StringName("%s_%s" % [fidgets.pick_random(), facing])
	if not sprite.sprite_frames.has_animation(anim):
		return false
	# Worn gear is only drawn for some animations (the monster sets have no fidget): skip the fidget
	# rather than show him without it.
	for node_path: NodePath in LAYER_NODES.values():
		var layer := get_node(node_path) as AnimatedSprite2D
		if layer.visible and layer.sprite_frames and not layer.sprite_frames.has_animation(anim):
			return false
	_fidgeting = true
	sprite.play(anim)
	return true


func _on_animation_finished() -> void:
	if _using:
		_using = null
		_skill = null
		sprite.speed_scale = 1.0
		# Holding the button keeps working (re-aimed at the mouse each swing).
		if Input.is_action_pressed(&"attack") and use_held_item():
			return
		sprite.play(idle_animation())
	elif _fidgeting:
		_fidgeting = false
		sprite.play(idle_animation())


func _on_frame_changed() -> void:
	if _using == null:
		return
	var anim := String(sprite.animation)
	var use_anim := anim.trim_suffix("_" + String(facing))
	if sprite.frame == int(use_impact_frames.get(StringName(use_anim), -1)):
		if _skill:
			_skill_hit(_skill, _using)
			return
		strike(_using)
		tool_used.emit(_using, front_point())


## One tile step in a facing (&"south_east" -> (1, 1)).
static func facing_step(f: StringName) -> Vector2i:
	var v := facing_vector(f)
	return Vector2i(roundi(v.x), roundi(v.y))


## Unit vector of a facing (&"south_east" -> (0.71, 0.71)).
static func facing_vector(f: StringName) -> Vector2:
	return Vector2.RIGHT.rotated(FACINGS.find(f) * PI / 4.0)
