class_name Player
extends CharacterBody2D
## Top-down player: 8-way movement with acceleration/friction and 8-direction animations.
## Carries an Inventory (hotbar = first 10 slots) and Equipment (5 armour slots + 2 weapons);
## the SkeletonRig puts held items in his hands. Mobility from gear makes him faster.
## Left click (attack) uses the item in hand: tools play their use animation (ItemData.use_animation)
## toward the mouse, and hold the button to keep working. While a tool is out, the weapons are put away.
## Seeds and the bucket are used on the tile in front of him (the neighbour tile toward the mouse):
## every node in group "item_use_handler" (FarmLand) is asked to handle_item_use(slot, at); E
## (interact) asks them to interact(at) (harvesting a grown crop).

## Emitted on the frame a tool hits (chop lands, spade goes in): the item and the centre of the
## tile in front of him.
signal tool_used(item: ItemData, at: Vector2)
## Emitted after seeds / a bucket were used: what happened (&"planted", &"watered", &"filled"...).
signal item_used(item: ItemData, result: StringName)
## Health or stamina changed (the HUD orbs).
signal vitals_changed

## Tile size, for aiming at the tile in front.
const TILE := 16

## Animation suffixes, indexed by direction: 0 = east, then clockwise in 45° steps (Godot's +y is down).
const FACINGS: Array[StringName] = [
	&"east", &"south_east", &"south", &"south_west",
	&"west", &"north_west", &"north", &"north_east",
]

@export var max_speed: float = 90.0
@export var acceleration: float = 900.0
@export var friction: float = 1100.0
## Seconds of standing still before an idle fidget (random within this range).
@export var fidget_interval: Vector2 = Vector2(6.0, 12.0)
## Idle fidget animations; each needs "<name>_<facing>" in the SpriteFrames.
@export var fidgets: Array[StringName] = [&"fidget_scratch"]
## Gear and items he starts with.
@export var start_kit: StartKit
## Speed bonus per point of Mobility (0.03 = +3% each).
@export var speed_per_mobility: float = 0.03
## Use animation -> the frame (from 0) the tool hits on (tool_used is emitted then).
@export var use_impact_frames: Dictionary = {&"tool_chop": 3, &"tool_dig": 3}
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
@export_group("")

var health: float = 100.0
var stamina: float = 100.0

## Armour slot -> the paperdoll layer sprite that draws it over the body.
const LAYER_NODES := {
	ItemData.Slot.FEET: ^"FeetLayer", ItemData.Slot.LEGS: ^"LegsLayer", ItemData.Slot.CHEST: ^"ChestLayer",
	ItemData.Slot.HANDS: ^"HandsLayer", ItemData.Slot.HEAD: ^"HeadLayer",
}

var facing: StringName = &"south"
var _idle_time: float = 0.0
var _next_fidget: float = 0.0
var _fidgeting: bool = false
var _base_speed: float = 0.0
var _using: ItemData = null

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var camera: Camera2D = $Camera2D
@onready var inventory: Inventory = $Inventory
@onready var equipment: Equipment = $Equipment
@onready var rig: SkeletonRig = $Skeleton


func _ready() -> void:
	add_to_group(&"player")
	_base_speed = max_speed
	health = max_health
	stamina = max_stamina
	sprite.animation_finished.connect(_on_animation_finished)
	sprite.frame_changed.connect(_on_frame_changed)
	equipment.changed.connect(_on_equipment_changed)
	inventory.selected_changed.connect(func(_i: int) -> void: _refresh_held())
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
	elif event.is_action_pressed(&"attack"):
		if use_held_item():
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"interact"):
		if not _using and interact_ahead():
			get_viewport().set_input_as_handled()


## Uses the selected item, facing `toward` (a world position; default the mouse): a tool plays its
## use animation; seeds / a bucket act on the tile in front; anything else harvests a grown crop
## there. False when nothing happened or he is already busy using something.
func use_held_item(toward: Vector2 = Vector2.INF) -> bool:
	if _using:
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
	var anim := StringName("%s_%s" % [item.use_animation, facing])
	if not sprite.sprite_frames.has_animation(anim) or not spend_stamina(tool_stamina_cost):
		return false
	_using = item
	_fidgeting = false
	reset_idle_timer()
	sprite.play(anim)
	return true


## Spends stamina if there is enough (or always, with force: it just bottoms out). False if too tired.
func spend_stamina(amount: float, force: bool = false) -> bool:
	if stamina < amount and not force:
		return false
	stamina = maxf(stamina - amount, 0.0)
	vitals_changed.emit()
	return true


## Takes damage (resistances come later). Health doesn't go below 0.
func take_damage(amount: float) -> void:
	health = clampf(health - amount, 0.0, max_health)
	vitals_changed.emit()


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
	sprite.play(StringName("idle_" + facing))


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
	if selected and selected.is_holdable() and selected.slot != ItemData.Slot.SECONDARY:
		return selected
	if selected and selected.kind == ItemData.Kind.SEED:
		return null
	return equipment.get_item(ItemData.Slot.PRIMARY)


func _on_equipment_changed(slot: ItemData.Slot, item: ItemData) -> void:
	max_speed = _base_speed * (1.0 + speed_per_mobility * equipment.total(&"mobility"))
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
	rig.hold(rig.main_hand, main)
	# Work tools (and seeds) take both hands: the weapons are put away meanwhile.
	var farming := (main and main.is_tool()) or (selected and selected.kind == ItemData.Kind.SEED)
	rig.hold(rig.off_hand, null if farming else equipment.get_item(ItemData.Slot.SECONDARY))


func _physics_process(delta: float) -> void:
	if not _using and stamina < max_stamina:
		stamina = minf(stamina + stamina_regen * delta, max_stamina)
		vitals_changed.emit()
	var input := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if _using:
		input = Vector2.ZERO # planted while swinging
	var moving := input != Vector2.ZERO

	if moving:
		velocity = velocity.move_toward(input * max_speed, acceleration * delta)
		facing = facing_from(input)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)

	move_and_slide()
	_update_animation(moving, delta)


func set_camera_limits(world_rect: Rect2) -> void:
	camera.limit_left = int(world_rect.position.x)
	camera.limit_top = int(world_rect.position.y)
	camera.limit_right = int(world_rect.end.x)
	camera.limit_bottom = int(world_rect.end.y)
	camera.reset_smoothing()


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
	var anim := StringName(("walk_" if moving else "idle_") + facing)
	if sprite.animation == anim:
		return
	# Keep the walk cycle in step when only the direction changes.
	var keep_phase := moving and String(sprite.animation).begins_with("walk_")
	var frame := sprite.frame
	var progress := sprite.frame_progress
	sprite.play(anim)
	if keep_phase:
		sprite.set_frame_and_progress(frame, progress)


func _start_fidget() -> bool:
	reset_idle_timer()
	if fidgets.is_empty():
		return false
	var anim := StringName("%s_%s" % [fidgets.pick_random(), facing])
	if not sprite.sprite_frames.has_animation(anim):
		return false
	_fidgeting = true
	sprite.play(anim)
	return true


func _on_animation_finished() -> void:
	if _using:
		_using = null
		# Holding the button keeps working (re-aimed at the mouse each swing).
		if Input.is_action_pressed(&"attack") and use_held_item():
			return
		sprite.play(StringName("idle_" + facing))
	elif _fidgeting:
		_fidgeting = false
		sprite.play(StringName("idle_" + facing))


func _on_frame_changed() -> void:
	if _using == null:
		return
	var anim := String(sprite.animation)
	var use_anim := anim.trim_suffix("_" + String(facing))
	if sprite.frame == int(use_impact_frames.get(StringName(use_anim), -1)):
		tool_used.emit(_using, front_point())


## One tile step in a facing (&"south_east" -> (1, 1)).
static func facing_step(f: StringName) -> Vector2i:
	var v := facing_vector(f)
	return Vector2i(roundi(v.x), roundi(v.y))


## Unit vector of a facing (&"south_east" -> (0.71, 0.71)).
static func facing_vector(f: StringName) -> Vector2:
	return Vector2.RIGHT.rotated(FACINGS.find(f) * PI / 4.0)
