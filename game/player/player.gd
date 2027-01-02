class_name Player
extends CharacterBody2D
## Top-down player: 8-way movement with acceleration/friction and 8-direction animations.
## Carries an Inventory (hotbar = first 10 slots) and Equipment (5 armour slots + 2 weapons);
## the SkeletonRig puts held items in his hands. Mobility from gear makes him faster.
## Left click (attack) uses the item in hand: tools play their use animation (ItemData.use_animation)
## toward the mouse, and hold the button to keep working. While a tool is out, the weapons are put away.
## Seeds and the bucket are used on the tile in front of him (the neighbour tile toward the mouse):
## every node in group "item_use_handler" (FarmLand) is asked to handle_item_use(slot, at); F
## (interact) asks them to interact(at) (harvesting a grown crop). Q and E drink the potions
## (potions), refilled at the bonfire.
## R switches stance (weapon_draw plays, reversed to sheathe). Normal stance: relaxed idle and walk,
## sword in its scabbard at the hip, shield on his back; Shift sprints. Combat stance (docs/combat.md):
## he faces the mouse and walks forward / backward / sideways on guard; left click (&"light") and right
## click (&"heavy") attack with his weapon class (Sword & Shield: the sword, the shield), three-hit
## combos whose third hit is a finisher picked by the sequence (ComboTracker, WeaponClass), inputs
## buffered and cancel windows per attack (AttackData); Shift holds the shield up (block: 30% speed,
## blocked hits wear the shield; worn out it breaks for 5 s); Space dashes. Hits go through AttackResolver and
## DamageCalc (poise, armor, statuses), with hitstop and camera shake. Picking a work tool or seeds
## puts the weapons away.

## Emitted on the frame a tool hits (chop lands, spade goes in): the item and the centre of the
## tile in front of him.
signal tool_used(item: ItemData, at: Vector2)
## A swing went through the air in front of him (tall grass cuts on it): the item, his middle, the
## aim, reach and arc in degrees (360: all round), and the damage kind (&"slash", &"blunt"...).
signal swept(item: ItemData, origin: Vector2, aim: Vector2, reach: float, arc_degrees: float, kind: StringName)
## Emitted after seeds / a bucket were used: what happened (&"planted", &"watered", &"filled"...).
signal item_used(item: ItemData, result: StringName)
## Health, mana or stamina changed (the HUD).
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
## An attack of his weapon class started: the attack and the combo sequence so far ("LH").
signal attack_started(attack: AttackData, sequence: String)
## A named animation event of the current attack reached its frame (AttackData.events).
signal skill_used(slot: int, attack: AttackData)
signal skill_refused(slot: int) ## it still rests, or his shield is broken
signal attack_event(event: StringName, attack: AttackData)
## The combo reached its finisher slot with `sequence` (e.g. "LLH"); `finisher` is the finisher made
## for it, or null while it isn't made yet (the standard attack plays instead).
signal finisher_started(sequence: String, finisher: AttackData)
## The combo sequence changed (an attack started, or the combo ended: "").
signal combo_changed(sequence: String)
## The shield went up (true) or down.
signal block_changed(on: bool)
## A hit was blocked (its damage before the shield).
signal blocked(amount: float)
## The shield gave way under a blocked hit: he staggers and can't use it for a while.
signal guard_broken
## The broken shield is whole again.
signal shield_restored
## A potion (index in `potions`) was drunk.
signal potion_drunk(index: int)
## Weapons drawn (combat stance) or put away (normal stance).
signal stance_changed(combat: bool)
## Potion charges changed (drunk, or refilled at the bonfire: refilled = true).
signal potions_changed(refilled: bool)

## Tile size, for aiming at the tile in front.
const TILE := 16
## The kneel when his shield breaks: the Shield Slam clip held on its lowest frame, then played on to its end.
const KNEEL_CLIP := "shield_slam"
const KNEEL_FRAME := 6
## The body sprite of a hunter made of pieces (CharacterRig): nothing, only his clips and their timing.
const NOBODY := "res://data/player/paperdoll/nobody_frames.tres"
const DUST_TEXTURE := preload("res://assets/art/environment/forest/fx_dust.png")

## Animation suffixes, indexed by direction: 0 = east, then clockwise in 45° steps (Godot's +y is down).
const FACINGS: Array[StringName] = [
	&"east", &"south_east", &"south", &"south_west",
	&"west", &"north_west", &"north", &"north_east",
]

@export var max_speed: float = 90.0
@export var acceleration: float = 900.0
@export var friction: float = 1100.0
## The same on a frozen pond: slow to get going, slow to turn, and he slides on a good way.
@export var ice_acceleration: float = 150.0
@export var ice_friction: float = 75.0
@export_group("Sprint and dash")
## Holding sprint (Shift) while moving: speed x this, the sprint_* run cycle. Running (on foot or in the saddle) is all that takes stamina.
@export var sprint_multiplier: float = 1.6
@export var sprint_stamina_per_second: float = 9.0
## Out of stamina, he can't sprint again until it is back above this.
@export var sprint_recover_stamina: float = 20.0
## Dash (Space): a burst toward the move direction (or where he faces), dodging hits on the way.
@export var dash_speed: float = 300.0
@export var dash_time: float = 0.22
## Seconds after a dash before the next (the skill wheel shows it counting down).
@export var dash_cooldown: float = 4.0
## Seconds between afterimages left behind during a dash.
@export var dash_ghost_interval: float = 0.035
@export_group("Potions")
## Flasks beside the orbs: the health potion (Q) and the mana potion (E). Refilled at the bonfire.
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
@export var max_stamina: float = 100.0
@export var stamina_regen: float = 6.0 # per second
## Mana: what his skills take (WeaponClass.skill_mana). It comes back all the time.
@export var max_mana: float = 220.0 # enough for all eight skills of a weapon once, one after the other
@export var mana_regen: float = 6.0 # per second
@export_group("Combat")
## On guard he turns to face the mouse (the aim). Tests switch it off to set his facing themselves.
@export var face_mouse_on_guard: bool = true
## Frame of weapon_draw on which the sword and shield move from scabbard and back into his hands (and
## back again when it plays reversed to sheathe).
@export var draw_grip_frame: int = 4
## How far a swing reaches (pixels from his middle) and how wide its arc is (degrees each side).
@export var weapon_reach: float = 26.0
@export var tool_reach: float = 20.0
@export var swing_arc: float = 75.0
## Gear stats: Offense and Precision work through DamageCalc (+5% damage, +2% crit chance a point);
## each Defense point blocks this much of a monster's hit (capped at max_resist), each Endurance
## point adds this much max stamina.
@export var resist_per_defense: float = 0.02
@export var max_resist: float = 0.75
@export var stamina_per_endurance: float = 5.0
## After a hit he can't be hurt again for this long (seconds), and is pushed back this hard.
@export var invulnerable_time: float = 0.7
## Walking speed while chilled by a frost monster (1 = as usual).
@export var chill_speed: float = 0.6
@export var hit_knockback: float = 160.0
## When his shield breaks he is thrown back this many times as hard, and while he kneels hits hurt this
## many times as much.
@export var guard_break_knockback: float = 2.1
@export var kneeling_damage: float = 1.3
## A torch in hand burns this many times as fast in the heaviest rain.
@export var rain_torch_drain: float = 4.0
## A blocked hit at least this strong (before the shield's reduction) rocks him back (block_hit_heavy:
## a bigger recoil, sparks and dust, more push and shake); lighter ones only jolt the guard.
@export var block_heavy_threshold: float = 8.0
## Shows the shield's strength as a bar over his head. Off: the colour of the blows on it tells
## (ShieldImpact.STAGES: blue, gold, orange, red).
@export var show_shield_bar: bool = false
## Seconds knocked out before waking at the camp.
@export var knockout_time: float = 2.5
@export_group("")

var health: float = 100.0
var stamina: float = 100.0
var mana: float = 100.0
## Where he wakes after being knocked out (his start position: the camp).
var respawn_point: Vector2
var led := Vector2.INF ## he walks there by himself (lead_to)
var _led_left: float = 0.0
var _stuck: float = 0.0 # s he has pushed against walls on every side
var _base_max_health: float = 100.0
var _base_max_stamina: float = 100.0
var _health_regen: float = 0.0
var _stamina_regen_bonus: float = 0.0
var _base_max_mana: float = 100.0
var _mana_regen_bonus: float = 0.0
var _invulnerable: float = 0.0
var meal: ItemData # the good meal in him, and how long it lasts yet
var meal_left: float = 0.0
var song: StringName = &"" ## the bard's song still in his ears (Songs), and for how long
var song_left: float = 0.0
var whet_left: float = 0.0 ## s his blades stay sharp from a grindstone
var _chill: float = 0.0 # s of cold left in his limbs
var _poison: float = 0.0 # s of venom left
var _poison_rate: float = 0.0
var _dread: bool = false
var _dread_look: float = 0.0
var _knock: Vector2 = Vector2.ZERO
var _flash: float = 0.0
var _knocked_out: float = 0.0
var _rng := RandomNumberGenerator.new()

## Armour slot -> the paperdoll layer sprite that draws it over the body.
const LAYER_NODES := {
	ItemData.Slot.LEGS: ^"LegsLayer", ItemData.Slot.CHEST: ^"ChestLayer", ItemData.Slot.HEAD: ^"HeadLayer",
}

## Another player's knight (co-op, RemotePlayer): no input, camera or simulation here, his own PC tells.
var remote: bool = false
var _remote_last: int = -1 # the last frame of his attack whose events were played here
var _remote_seen: bool = false
var remote_peer: int = 0
var remote_boat: bool = false
var talking: bool = false ## with one of the townsfolk (Conversation)
var view_shift := Vector2.ZERO ## px the camera looks past him (Conversation)
var figurines := FigurineBox.fresh() ## his figurines and armies for Crown & Conquest, his for good (docs/conquest.md)
var wading: Wading ## him in the water: how deep, how fast, what is seen of him
var mount: Mount ## the horse under him
var saddlebags: Inventory ## on the bear (bags())
var _saddle := Vector2.ZERO ## how far his figure is moved onto it
var _astride: ShaderMaterial
var facing: StringName = &"south"
var _idle_time: float = 0.0
var _next_fidget: float = 0.0
var _fidgeting: bool = false
var _base_speed: float = 0.0
var _using: ItemData = null
var _sprinting: bool = false
## Speed of the ground underfoot (tall grass slows him; 1 elsewhere), and where it is looked up.
var _on_ice: bool = false
var _skidding: bool = false
var _skid_left: float = 0.0
var _ground_scale: float = 1.0
var _grass: Node
var _winded: bool = false # ran out of stamina sprinting
var _dash_left: float = 0.0
var _dash_dir: Vector2 = Vector2.ZERO
var _dash_cooldown_left: float = 0.0
var _ghost_left: float = 0.0
var _dust_step: float = 0.0
var combo := ComboTracker.new()
var _attack: AttackData = null # the weapon-class attack playing
var _attack_weapon: ItemData = null
var _attack_aim: Vector2 = Vector2.RIGHT
var _attack_frames_done: Dictionary = {}
var _attack_hits: int = 0
var _attack_fallback: bool = false
var _buffered: StringName = &"" # next combat input, remembered during an attack
var _buffered_toward: Vector2 = Vector2.INF
var _lunge_left: float = 0.0
var _lunge_speed: float = 0.0
var _move_way := Vector2.RIGHT ## where the attack's step goes
var _attack_at: float = 0.0 ## how far from him it was pointed, px (spells that are placed)
var _pace: float = 1.0 ## x the attack's own speed (a boon that hastens him)
var _struck_by: Dictionary = {} ## whom the attack in hand has struck, and how often
var _barrier: float = 0.0
var _uses: Dictionary = {} ## boon id -> attacks left
var _swept: Array[Monster] = [] # whom the sweep that is under way has struck already
var _hitstop_left: float = 0.0
var _shake: float = 0.0
var _blocking: bool = false
var _guard_broken: float = 0.0 # the stagger when the shield breaks
## What the shield can still take (WeaponClass.shield_strength when whole; shown by ShieldBar).
var shield: float = 40.0
var _shield_broken: float = 0.0 # seconds until a broken shield is whole again
var _shield_rest: float = 0.0 # seconds until it starts to recover
var _shield_flash: float = 0.0
var _reacting: float = 0.0
var _use_clip: StringName = &"" # the clip of the tool he swings
## What is on him for a while (Iron Bulwark, Rallying Blade): a StatusEffects like the monsters', one of each kind; it only counts, BoonAura shows it.
var boons: StatusEffects
## What was done to him lately in a duel: the same rules as for monsters, whoever does it and with what (CrowdControlRules).
var control := CrowdControlRules.Tracker.new(load("res://data/combat/crowd_control.tres") as CrowdControlRules)
const LEAST_THROUGH := 0.25 ## armor and boons together never take more than 75% of a blow, as with monsters (DamageCalc)
const MOST_MORE := 0.75 ## boons together never give a blow more than this on top
const LEAST_BLOCKED := 0.08 ## and behind the shield this much always gets through
var _skill_rest: Dictionary = {} # finisher name -> s till it can be used again
var _kneel: int = 0 # 1 down on one knee (his shield broke), 2 getting up
## Put together out of pieces on the shared skeleton (CharacterRig). The townsfolk aren't: they have figures of their own.
var modular: bool = true
var _exhausted: bool = false # out of stamina, panting until it is back above sprint_recover_stamina
## Monsters the last swing or attack hit (Harvesting: a blow that met one doesn't ring off the tree behind).
var last_swing_hits: int = 0
var _clock: Node
var _weather: Weather
var _drawing: int = 0 # 1 drawing the weapons (weapon_draw), -1 sheathing (it reversed), 0 neither
var aim_indicator: Node2D
var _potion_charges: Dictionary = {} # potion index -> drinks left
var _potion_cooldowns: Dictionary = {} # potion index -> seconds left
var _restoring: Array[Dictionary] = [] # {stat, per_second, left}: potions still working
var _rest_check: float = 0.0
## Combat stance (R): weapons in hand, guarded idle and walk. See set_combat_stance().
var combat_stance: bool = false
## Set by the fishing (Fishing node, game/fishing/fishing_controller.gd) while a cast is out: he stays
## planted, ignores walking, dashing and interacting, and leaves his body animation to it.
var fishing_lock: bool = false
var beckoning: bool = false ## he whistles for a mount: planted (MountCall)
## The boat he is standing in (Boat, game/fishing/boat.gd), or null. Aboard, WASD rows it (Boat.row
## moves the hull and he stands on its seat): no walking, sprint, dash, combat stance or tool use;
## he may fish (deep water only from it). F takes him ashore.
var boat: Boat = null

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var camera: Camera2D = $Camera2D
var _cam_follow: Vector2 # where the camera's smooth follow has got to (world)
var _cam_offset: Vector2 = Vector2.ZERO # whole-pixel trail of the camera behind him
var _rim_was := Vector2.INF # where the blade's point (the rim) was in the last frame of its trail
var _looks := RandomNumberGenerator.new() # (dice for looks only)
var _trail: WeaponTrail # the weapon's smear while an attack's trail window is open
var _block_held: bool = false # Shift was down last step (a fresh press cancels an attack)
## On a fort's walkway or stairs (Fort): how high he stands. His position stays the ground below him; only
## his picture is raised.
var lift: float = 0.0
var on_boards: bool = false
var _raised: float = 0.0 # px his child nodes are raised by now
var _ground_mask: int = 0
var _ground_layer: int = 0
const EAT_SECONDS := 3.0
var _eating: float = 0.0
var rest: RestPose # sitting and lying down
var zoom: CameraZoom # the mouse wheel (not on other players' knights)
var _phys_prev: Vector2 # his position at the start of the current physics step (for _place_camera)
@onready var inventory: Inventory = $Inventory
@onready var equipment: Equipment = $Equipment
@onready var rig: SkeletonRig = $Skeleton


func _ready() -> void:
	add_to_group(&"remote_player" if remote else &"player")
	_ground_mask = collision_mask
	_ground_layer = collision_layer
	rest = RestPose.new()
	add_child(rest)
	boons = StatusEffects.new()
	boons.name = "Boons"
	boons.owner_target = self
	add_child(boons)
	add_child(BoonAura.new())
	child_entered_tree.connect(func(node: Node) -> void:
		if node is Node2D and _raised != 0.0 and not node is Camera2D:
			(node as Node2D).position.y -= _raised)
	if remote:
		_ready_remote()
		return
	_base_speed = max_speed
	_cam_follow = global_position
	camera.top_level = true # placed by _place_camera at his drawn position (see there)
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.global_position = global_position
	zoom = CameraZoom.new()
	zoom.name = "Zoom"
	zoom.camera = camera
	add_child(zoom)
	_phys_prev = global_position
	_base_max_health = max_health
	_base_max_stamina = max_stamina
	_base_max_mana = max_mana
	mana = max_mana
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
	_put_together()
	for i in potions.size():
		_potion_charges[i] = potions[i].max_charges if potions[i] else 0
	combo.weapon_class = weapon_class()
	combo.weapon = equipment.get_item(ItemData.Slot.PRIMARY)
	aim_indicator = Node2D.new()
	aim_indicator.name = "AimIndicator"
	aim_indicator.set_script(load("res://game/player/aim_indicator.gd"))
	add_child(aim_indicator)
	add_child(Exhaustion.new())
	_clock = get_node_or_null(^"/root/GameClock")
	shield = shield_max()
	if show_shield_bar:
		add_child(ShieldBar.new())
	move_child(aim_indicator, 0) # under the body
	wading = Wading.make(self)
	_refresh_held()
	reset_idle_timer()


## Another player's knight: only what drawing him needs.
func _ready_remote() -> void:
	_base_speed = max_speed
	_base_max_health = max_health
	_base_max_stamina = max_stamina
	health = max_health
	_phys_prev = global_position
	camera = null
	equipment.changed.connect(_on_equipment_changed)
	set_physics_process(false)
	set_process_unhandled_input(false)
	_put_together()
	_refresh_held()


## Plays another player's attack: the trail, sounds and effects, from his clip's frames. The hits are his.
func remote_attack(attack: AttackData, weapon: ItemData, aim: Vector2, at: float = 0.0) -> void:
	_attack = attack
	_attack_weapon = weapon
	_attack_aim = aim
	_attack_at = at
	_attack_frames_done.clear()
	_remote_last = -1
	_remote_seen = false
	_attack_fallback = not can_play(StringName("%s_%s" % [attack.animation, facing]))
	if attack.swing_sound != &"":
		_play_sound(attack.swing_sound)
	if attack.callout != "":
		SpeechBubble.say(self, attack.callout)


func remote_frame() -> void:
	if _attack == null:
		return
	var anim := String(sprite.animation)
	if anim.begins_with(String(_attack.animation)) or anim.begins_with("attack_strike"):
		_remote_seen = true
		for f in range(_remote_last + 1, sprite.frame + 1): # (none left out, however few pictures a second this PC makes)
			_attack_frame(f)
		_remote_last = maxi(_remote_last, sprite.frame)
	elif _remote_seen:
		_attack = null


## Is a key held for him? (Not while a screen is open over a co-op game.)
func _held(action: StringName) -> bool:
	return not is_deaf() and Input.is_action_pressed(action)


func _unhandled_input(event: InputEvent) -> void:
	if is_deaf():
		return
	if is_resting():
		for action: StringName in [&"attack", &"attack_heavy", &"interact", &"stance"]:
			if event.is_action_pressed(action):
				rest.get_up()
				get_viewport().set_input_as_handled()
				return
	var on_skills := combat_stance and not skills().is_empty()
	if on_skills and KeyMap.skill_of(event) >= 0: # (the keys he chose himself)
		use_skill(KeyMap.skill_of(event))
		get_viewport().set_input_as_handled()
		return
	for i in Inventory.HOTBAR_SIZE:
		if event.is_action_pressed(StringName("hotbar_%d" % (i + 1))):
			if not on_skills: # (on guard the bar holds his skills: the other numbers do nothing)
				inventory.select(i)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed(&"zoom_in", true):
		zoom.step(1)
	elif event.is_action_pressed(&"zoom_out", true):
		zoom.step(-1)
	elif event.is_action_pressed(&"debug_skeleton"):
		rig.show_skeleton = not rig.show_skeleton
		Monster.show_hit_areas = rig.show_skeleton
	elif event.is_action_pressed(&"stance"):
		set_combat_stance(not combat_stance)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"attack"):
		if event is InputEventMouseButton and click_world(get_global_mouse_position()):
			get_viewport().set_input_as_handled() # clicked the bonfire / kiln: no swing
		elif (combat_input(&"light") if combat_stance and weapon_class() else use_held_item()):
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"attack_heavy"):
		if combat_input(&"heavy"):
			get_viewport().set_input_as_handled()
	elif _potion_index_for(event) >= 0:
		if drink_potion(_potion_index_for(event)):
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"whistle"):
		MountWheel.of(get_tree()).press()
	elif event.is_action_pressed(&"saddlebags"):
		SaddlebagPanel.toggle(self)
	elif event.is_action_pressed(&"whistle_griffin"):
		_whistle_for(&"mount_griffin")
	elif event.is_action_pressed(&"interact"):
		if not _using and not fishing_lock and not beckoning and interact_ahead():
			get_viewport().set_input_as_handled()


func _whistle_for(who: StringName) -> void:
	var beast := get_tree().get_first_node_in_group(who) as Mount
	if beast:
		beast.whistle()


## A left click on something in the world that answers clicks (group clickable, `click_at(world)`:
## the bonfire opens its fuel panel, the kiln does what F does). True when one took the click.
func click_world(at: Vector2) -> bool:
	if _knocked_out > 0.0 or fishing_lock or beckoning or _using or _attack or is_flying():
		return false
	for node: Node in get_tree().get_nodes_in_group(&"clickable"):
		if node.has_method(&"click_at") and bool(node.call(&"click_at", at)):
			return true
	return false


## Uses the selected item, facing `toward` (a world position; default the mouse): a tool plays its
## use animation; seeds / a bucket act on the tile in front; anything else harvests a grown crop
## there. False when nothing happened or he is already busy using something.
func use_held_item(toward: Vector2 = Vector2.INF) -> bool:
	if _using or _attack or _knocked_out > 0.0 or is_dashing() or _reacting > 0.0 or _guard_broken > 0.0 or boat or mount or is_resting() or is_swimming():
		return false
	_kneel = 0
	var target := get_global_mouse_position() if toward == Vector2.INF else toward
	if target.distance_to(body_position()) > 1.0:
		facing = facing_from(target - body_position())
	var selected := inventory.selected_item()
	if selected and selected.is_used_on_ground():
		return _use_on_ground(selected)
	if selected and selected.is_food():
		return interact_ahead() or eat(selected)
	var item := main_hand_item()
	if item and item.fishing_rod:
		return false # a fishing rod casts (the Fishing node handles left click)
	if item == null or item.use_animation == &"":
		return interact_ahead()
	if item == equipment.get_item(ItemData.Slot.PRIMARY) and weapon_class():
		return combat_input(&"light", toward) # the sword in hand: draw it and fight with its weapon class
	if not combat_stance and item == equipment.get_item(ItemData.Slot.PRIMARY):
		set_combat_stance(true, false) # swinging a primary weapon draws it
	var anim := StringName("%s_%s" % [item.use_animation, facing])
	if not sprite.sprite_frames.has_animation(anim):
		return false
	_using = item
	_use_clip = anim
	_drawing = 0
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
	if index < 0 or index >= potions.size() or potions[index] == null or _knocked_out > 0.0 or KnightDuels.fights(self):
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


## Eats one of `item` from the bag: health and stamina back over EAT_SECONDS. Not when he needs neither.
func eat(item: ItemData) -> bool:
	if item == null or not item.is_food() or _eating > 0.0 or _knocked_out > 0.0 or KnightDuels.fights(self):
		return false
	var hungry := (item.eat_health > 0.0 and not _vital_full(&"health")) or (item.eat_stamina > 0.0 and not _vital_full(&"stamina"))
	if not hungry and item.meal.is_empty():
		return false
	if inventory.take(item, 1) < 1:
		return false
	_eating = EAT_SECONDS
	if not item.meal.is_empty():
		set_meal(item, item.meal_seconds)
	for part: Array in [[&"health", item.eat_health], [&"stamina", item.eat_stamina]]:
		if float(part[1]) > 0.0:
			_restoring.append({"stat": part[0], "per_second": float(part[1]) / EAT_SECONDS, "left": EAT_SECONDS})
	_sparkle(Color("d8b36a"))
	_play_sound(&"pluck")
	return true


## A song of Lucan's goes with him for a while (Songs); &"": none.
func hear_song(id: StringName, seconds: float) -> void:
	song = id if seconds > 0.0 else &""
	song_left = maxf(seconds, 0.0)
	equipment.song = Songs.gives(song)
	_on_equipment_changed(ItemData.Slot.NONE, null)


## A grindstone puts an edge on his blades: more Offense for `seconds`.
func whet(seconds: float) -> void:
	whet_left = maxf(seconds, 0.0)
	equipment.whet = {&"offense": 2} if whet_left > 0.0 else {}
	_on_equipment_changed(ItemData.Slot.NONE, null)


## A good meal in him (ItemData.meal) for `seconds`; the last one eaten counts. Null: none.
func set_meal(item: ItemData, seconds: float) -> void:
	meal = item if seconds > 0.0 else null
	meal_left = seconds if meal else 0.0
	equipment.meal = meal.meal if meal else {}
	_apply_gear_vitals()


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
	return health >= max_health if stat == &"health" else mana >= max_mana if stat == &"mana" else stamina >= max_stamina


func _restore(stat: StringName, amount: float) -> void:
	if stat == &"health":
		heal(amount)
	elif stat == &"mana":
		mana = minf(mana + amount, max_mana)
		vitals_changed.emit()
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
			if fire and fire.has_method(&"is_lit") and not bool(fire.call(&"is_lit")):
				continue # a fire gone out is no rest point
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


func dash_cooldown_left() -> float:
	return _dash_cooldown_left


# ---------------------------------------------------------------- combat (weapon classes)

## The weapon class of the primary weapon (its combo chains, finishers, block); null for a weapon
## without one (the club swings its plain strike).
func weapon_class() -> WeaponClass:
	var primary := equipment.get_item(ItemData.Slot.PRIMARY) if equipment else null
	return primary.weapon_class if primary else null


## Does he hold a weapon that takes both hands?
func is_two_handed() -> bool:
	var wc := weapon_class()
	return wc != null and wc.two_handed


## The clip his weapon has for `what` on guard (WeaponClass.STANCE), with his facing.
func stance_clip(what: StringName) -> StringName:
	var wc := weapon_class()
	return StringName("%s_%s" % [wc.clip(what) if wc else String(WeaponClass.STANCE[what]), facing])


func _plays(what: StringName) -> bool:
	return String(sprite.animation) == String(stance_clip(what))


## A combat input (&"light" on left click: the sword, &"heavy" on right click: the shield): starts the
## next attack of the combo, or is remembered (buffered) if an attack is playing and past its
## buffer_from_frame; from its cancel_from_frame the remembered attack starts at once. Out of combat
## stance it draws the weapons first (no draw animation: straight into the swing). Aimed at `toward`
## (a world position; default the mouse). True if handled.
func combat_input(input: StringName, toward: Vector2 = Vector2.INF) -> bool:
	if _knocked_out > 0.0 or _reacting > 0.0 or _guard_broken > 0.0 or is_swimming():
		return false
	var wc := weapon_class()
	if wc == null or _using:
		return false
	if not combat_stance:
		set_combat_stance(true, false)
	if _attack:
		if String(_buffered).begins_with("skill:"):
			return true # (a skill he has asked for comes first, however he clicks on)
		if sprite.frame >= _attack.buffer_from_frame:
			_buffered = input
			_buffered_toward = toward
			if _attack.cancel_from_frame >= 0 and sprite.frame >= _attack.cancel_from_frame:
				_finish_attack()
		return true
	if is_dashing():
		return false
	_set_blocking(false)
	return _start_attack(input, toward)


## His weapon's skills in the order of the action bar's slots, as they are with the element in his sword.
func skills() -> Array[AttackData]:
	var wc := weapon_class()
	var item := equipment.get_item(ItemData.Slot.PRIMARY)
	if wc == _skills_of[0] and item == _skills_of[1] and (wc == null or wc.skills == _skills_of[2]): # (asked many times a frame)
		return _skills if _chains.is_empty() else _with_chains()
	_chains.clear()
	_skills_of = [wc, item, wc.skills if wc else PackedStringArray()]
	_skills = []
	if wc:
		for sequence in wc.skills:
			_skills.append(ComboTracker.finisher(wc, item, sequence))
	return _skills


## Skills that go on when their key is pressed again: slot -> [what it does then, seconds left].
var _chains: Dictionary = {}
## What he has learnt about a skill (the skill tree, later): {skill id: {name of a number: how much more}}. Asked by WeaponArt.n.
var skill_mods: Dictionary = {}
var unseen: float = 0.0 ## s the monsters can't find him (smoke)
var marks: Marks
var _art_begun: bool = false


func _with_chains() -> Array[AttackData]:
	var out := _skills.duplicate()
	for slot: int in _chains:
		if slot < out.size():
			out[slot] = _chains[slot][0]
	return out


## Is the skill in this slot one that goes on now, and for how long still?
func chain_left(slot: int) -> float:
	return float(_chains[slot][1]) if _chains.has(slot) else 0.0


func chain_long(slot: int) -> float:
	return float(_chains[slot][2]) if _chains.has(slot) else 0.0


func end_chain(next: AttackData) -> void:
	for slot: int in _chains.keys():
		if (_chains[slot][0] as AttackData).id == next.id:
			_chains.erase(slot)


func _tick_arts(delta: float) -> void:
	unseen = maxf(unseen - delta, 0.0)
	for slot: int in _chains.keys():
		_chains[slot][1] = float(_chains[slot][1]) - delta
		if float(_chains[slot][1]) <= 0.0:
			_chains.erase(slot)


## A weapon for quick feet: he runs on guard, weapons in hand.
func is_light() -> bool:
	var wc := weapon_class()
	return wc != null and not wc.can_block


func dash_rest() -> float:
	var wc := weapon_class()
	return wc.dash_rest if wc and combat_stance and wc.dash_rest >= 0.0 else dash_cooldown


var _skills: Array[AttackData] = []
var _skills_of: Array = [null, null, PackedStringArray()]


## (seconds till skill `slot` can be used again, seconds it rests in all)
func skill_rest(slot: int) -> Vector2:
	var wc := weapon_class()
	if wc == null or slot >= wc.skills.size():
		return Vector2.ZERO
	if _chains.has(slot):
		return Vector2(0.0, 1.0)
	return Vector2(float(_skill_rest.get(wc.skills[slot], 0.0)), float(wc.skill_rests.get(wc.skills[slot], 6.0)))


## The mana skill `slot` takes.
func skill_mana(slot: int) -> float:
	var wc := weapon_class()
	if _chains.has(slot):
		return 0.0
	return float(wc.skill_mana.get(wc.skills[slot], 0.0)) if wc and slot < wc.skills.size() else 0.0


func can_use_skill(slot: int) -> bool:
	var all := skills()
	if slot < 0 or slot >= all.size() or all[slot] == null or skill_rest(slot).x > 0.0 or mana < skill_mana(slot):
		return false
	return all[slot].source != AttackData.Source.SECONDARY or (equipment.get_item(ItemData.Slot.SECONDARY) != null and not is_shield_broken())


## Uses the skill in slot `slot` (0 = key 1) toward the mouse. During a plain blow it waits until that has landed; during another skill till that lets go.
func use_skill(slot: int, toward: Vector2 = Vector2.INF) -> bool:
	if not combat_stance or slot >= skills().size():
		return false
	if not can_use_skill(slot):
		skill_refused.emit(slot)
		return false
	var input := StringName("skill:%d" % slot)
	if _attack:
		_buffered = input
		_buffered_toward = toward
		_skill_waits()
		return true
	return combat_input(input, toward)


## A skill that waits for the blow in hand: a plain blow is let go as soon as it has landed.
func _skill_waits() -> void:
	if _attack == null or not String(_buffered).begins_with("skill:") or _hitstop_left > 0.0:
		return
	var free := _attack.cancel_from_frame
	if _attack.finisher_sequence == "":
		var hits := _attack_hit_frames()
		free = (hits[hits.size() - 1] if not hits.is_empty() else 0) + 1
	if free >= 0 and sprite.frame >= free:
		_finish_attack()


func _start_attack(input: StringName, toward: Vector2 = Vector2.INF) -> bool:
	if combo.weapon_class != weapon_class() or combo.weapon != equipment.get_item(ItemData.Slot.PRIMARY):
		combo.weapon_class = weapon_class()
		combo.weapon = equipment.get_item(ItemData.Slot.PRIMARY)
		combo.reset()
	var before := combo.sequence
	var slot := int(String(input).trim_prefix("skill:")) if String(input).begins_with("skill:") else -1
	var step := combo.advance(input) if slot < 0 else {"attack": skills()[slot] if can_use_skill(slot) else null, "sequence": "", "finisher": ""}
	var attack := step["attack"] as AttackData
	if attack == null:
		combo.sequence = before # nothing happened: the combo stays where it was
		return false
	var weapon := equipment.get_item(ItemData.Slot.SECONDARY if attack.source == AttackData.Source.SECONDARY \
		else ItemData.Slot.PRIMARY)
	if weapon == null or (attack.source == AttackData.Source.SECONDARY and is_shield_broken()):
		combo.sequence = before # nothing in that hand, or a broken shield
		return false
	if slot >= 0:
		mana = maxf(mana - skill_mana(slot), 0.0)
		vitals_changed.emit()
		combo.reset()
		if _chains.has(slot):
			_chains.erase(slot)
		else:
			_skill_rest[weapon_class().skills[slot]] = skill_rest(slot).y
		if attack.next_skill:
			_chains[slot] = [WeaponForms.of(attack.next_skill, attack.look), attack.next_for, attack.next_for]
		skill_used.emit(slot, attack)
	var target := get_global_mouse_position() if toward == Vector2.INF else toward
	var to := target - (body_position() + Vector2(0, -6))
	_attack_at = clampf(to.length(), 0.0, attack.place_range)
	_begin_attack(attack, weapon, to.normalized() if to.length() > 2.0 else facing_vector(facing), String(step["sequence"]))
	combo_changed.emit(combo.sequence)
	if String(step["finisher"]) != "":
		# The finisher slot: its own attack once made; until then the standard attack plays here.
		finisher_started.emit(String(step["finisher"]), ComboTracker.finisher(combo.weapon_class, combo.weapon, String(step["finisher"])))
	_refresh_held()
	return true


## The attack itself begins: by a key, or by itself (a counter-attack).
func _begin_attack(attack: AttackData, weapon: ItemData, toward: Vector2, sequence: String) -> void:
	_attack_aim = toward
	facing = facing_from(_attack_aim)
	_lunge_left = 0.0
	_hitstop_left = 0.0
	_attack = attack
	_attack_weapon = weapon
	_kneel = 0
	_drawing = 0
	_attack_frames_done.clear()
	_art_begun = false
	_attack_hits = 0
	_revenge = null
	_revenge_had.clear()
	_swept.clear()
	_struck_by = {}
	_buffered = &""
	_fidgeting = false
	_move_way = attack_way(attack)
	reset_idle_timer()
	var anim := StringName("%s_%s" % [attack.animation, facing])
	_attack_fallback = not can_play(anim)
	if _attack_fallback:
		anim = StringName("attack_strike_" + facing) # clip not imported yet: the old strike
	sprite.play(anim)
	_pace = _hastened(attack)
	sprite.speed_scale = attack.speed_scale * _pace
	if attack.move_distance > 0.0 and not attack.blink and attack.move_frames.x <= 0:
		_start_lunge()
	if attack.swing_sound != &"":
		_play_sound(attack.swing_sound)
	if attack.callout != "":
		SpeechBubble.say(self, attack.callout)
	attack_started.emit(attack, sequence)


## Frames on which the current attack hits (the old strike clip hits on its impact frame).
func _attack_hit_frames() -> PackedInt32Array:
	if _attack_fallback:
		return PackedInt32Array([int(use_impact_frames.get(&"attack_strike", 3))])
	return _attack.hit_frames


func _attack_frame(f: int) -> void:
	if f in _attack_hit_frames() and not _attack_frames_done.has(f):
		_attack_frames_done[f] = true
		_deliver_attack(_attack_frames_done.size() == 1)
	for event: StringName in _attack.events.get(f, []):
		match event:
			&"dust": # a stamped step: a small dust burst at his feet
				_kick_dust(9, 0.55)
			&"impact_burst": # concentrated shards where the shield meets the target
				_impact_burst(body_position() + Vector2(0, -7) + _attack_aim * 15.0, _attack_aim)
			&"shockwave": # the ground slam's ring, cracks, dust, debris and sparks, out to the hit radius
				ShockwaveEffect.spawn(get_parent(), body_position() + _attack_aim * maxf(6.0, _attack.ahead), _attack.reach)
			&"storm_charge": # the Storm Slam: the raised shield draws lightning out of the ground
				StormSlam.charge(self, _attack)
			&"storm_strike": # and the sky answers: the bolt, the quake and the field it leaves
				StormSlam.strike(self, _attack, body_position() + _attack_aim * maxf(6.0, _attack.ahead))
			&"element_slash": # the Crushing Slash with an element in the blade
				ElementSlash.strike(self, _attack, body_position() + _attack_aim * 3.0, _attack_aim)
			&"element_charge": # the Shield Slam with an element in the sword: the raised shield draws it in
				ElementSlam.charge(self, _attack)
			&"element_slam": # and it breaks loose all round him
				ElementSlam.strike(self, _attack, body_position() + _attack_aim * maxf(6.0, _attack.ahead))
			&"shield_sweep": # the shield's great flat stroke, with whatever element is in the sword
				ShieldSweep.start(self, _attack)
			&"crescent_slash": # the sword's great flat cut, with whatever element is in it
				CrescentSlash.start(self, _attack)
			&"shield_charge":
				ShieldCharge.start(self, _attack)
			&"pin_thrust":
				PinningThrust.start(self, _attack)
			&"iron_bulwark":
				IronBulwark.start(self, _attack)
			&"execution":
				Execution.start(self, _attack)
			&"phantom_step":
				PhantomStep.start(self, _attack)
			&"mark": # whoever stands about him gets its status, no harm
				_mark_near(_attack)
			&"vengeful_ready":
				VengefulReady.start(self, _attack)
			&"vengeful_guard":
				VengefulGuard.start(self, _attack)
			&"counter_slash":
				CounterSlash.start(self, _attack)
			&"rally_blade":
				RallyingBlade.start(self, _attack)
			&"weapon": # the later weapon classes: what is seen of it
				WeaponFx.start(self, _attack)
			&"art": # a skill with a mind of its own
				if not _art_begun: # (it may turn him round, and his clip with him)
					_art_begun = true
					WeaponArt.begin_art(self, _attack)
			&"blink": # there at once
				_blink(_attack.move_distance)
			&"give": # what the skill gives him, and whoever is near
				_give(_attack)
			&"shield_glint": # the raised shield catches the light
				_shield_glint()
			&"whoosh":
				_play_sound(&"dash_whoosh")
		attack_event.emit(event, _attack)
	if _attack and _attack.move_distance > 0.0 and not _attack.blink and f == _attack.move_frames.x and f > 0:
		_start_lunge()


## The element that shows on the sword he wears (&"": plain steel). His shield's blows carry it too.
func sword_element() -> StringName:
	var blade := equipment.get_item(ItemData.Slot.PRIMARY)
	return Elements.of_item(blade) if blade and blade.aura != &"" else &""


## The blow's flash before him, in the color of his sword's element.
func _flash_of(attack: AttackData, center: Vector2) -> void:
	var fx := AttackEffect.spawn(attack.effect, get_parent(), center + _attack_aim * 4.0, _attack_aim, _attack_aim.x < 0.0)
	if fx and sword_element() != &"":
		fx.modulate = Color(Elements.color(sword_element()).lerp(Color.WHITE, 0.1), 0.85)


## The hit area of the current attack is active: deals its hits (or launches its projectile / places
## its zone), shows its effect, and gives the hit its weight (hitstop, shake). Returns targets hit.
func _deliver_attack(first: bool) -> int:
	var attack := _attack
	var center := body_position() + Vector2(0, -6)
	if remote: # another player's swing: only its look and sound
		if first and attack.damage_scale > 0.0 and attack.finisher_sequence != "counter":
			boons.remove(&"vengeance") # (his own PC knows whether it hit)
		if attack.delivery != AttackData.Delivery.MELEE and attack.show != &"":
			_let_fly(attack, center, 0, 0) # (the same flight, without harm)
		if first:
			_flash_of(attack, center)
			if attack.sound != &"":
				_play_sound(attack.sound)
		return 0
	var offense := equipment.total(&"offense")
	var precision := equipment.total(&"precision")
	var hits := 0
	match attack.delivery:
		_ when attack.delivery != AttackData.Delivery.MELEE and attack.show != &"":
			_let_fly(attack, center, offense, precision)
		AttackData.Delivery.PROJECTILE:
			for i in attack.projectile_count:
				var spread := deg_to_rad(attack.projectile_spread * (i - (attack.projectile_count - 1) / 2.0))
				Projectile.launch(get_parent(), center, _attack_aim.rotated(spread), attack, _attack_weapon, self,
					offense, precision)
		AttackData.Delivery.AREA, AttackData.Delivery.ZONE:
			hits = DamageZone.place(get_parent(), center, attack, _attack_weapon, self, offense).hit_count
		_:
			var nth := -1
			for m: Monster in ([] if on_boards else _in_reach(attack, center)):
				nth += 1
				if not attack.sweep.is_empty():
					var stage := mini(_attack_frames_done.size(), attack.sweep.size()) - 1
					if m in _swept or not AttackResolver.passed(m, center, _attack_aim, attack.sweep[stage], attack.sweep[0] < attack.sweep[-1]):
						continue
					_swept.append(m)
				var h := AttackResolver.hit(m, attack, _attack_weapon, self, global_position, offense, precision, _rng, {"had": _struck_by, "nth": nth, "more": attack.last_scale - 1.0 if _attack_frames_done.size() == attack.hit_frames.size() else 0.0})
				hits += 1
				if not attack.sweep.is_empty(): # iron on each of them, flung the way the shield goes
					var out := (m.hurt_box().get_center() - center).normalized()
					if attack.source == AttackData.Source.PRIMARY: # a blade: a cut along its way, a flash, a few sparks
						ImpactFx.spawn(get_parent(), _contact_point_of(m, center), out.orthogonal(), &"slash", 1.7)
						ImpactFx.spawn(get_parent(), _contact_point_of(m, center), out.rotated(PI + 0.6), &"metal", 1.2 if m.data.armor > 0.0 else 0.3)
						if attack.look != &"":
							ImpactFx.spawn(get_parent(), _contact_point_of(m, center), out, attack.look, 1.1)
						heal(attack.gives_health)
						continue
					ImpactFx.spawn(get_parent(), _contact_point_of(m, center), out.rotated(-0.5), &"metal", 2.0)
					if attack.look != &"":
						ImpactFx.spawn(get_parent(), _contact_point_of(m, center), out, attack.look, 1.2)
					heal(attack.gives_health)
					continue
				if attack.shape == AttackData.Shape.CIRCLE: # (a slam shows its own: no rings and stars on each of them)
					continue
				# The hit on the target, as big as the hit: cut sparks for health damage, a shock ring
				# for blunt (poise) hits.
				var split := attack.split_for(_attack_weapon)
				var kind: StringName = split.keys()[0] if not split.is_empty() else &"blunt"
				var mark := ImpactFx.spawn(get_parent(), _contact_point(m, center), _attack_aim, kind, h.health_damage / 6.0 + h.poise_damage / 20.0)
				if sword_element() != &"":
					mark.tint = Elements.color(sword_element())
				for type in Elements.ALL:
					if type != kind and float(h.by_type.get(type, 0.0)) > 0.0:
						ImpactFx.spawn(get_parent(), _contact_point(m, center), _attack_aim, type, float(h.by_type[type]) / 4.0)
				if attack.source == AttackData.Source.SECONDARY: # the shield carries what is in the sword
					if sword_element() != &"":
						ImpactFx.spawn(get_parent(), _contact_point(m, center), _attack_aim, sword_element(), 0.8)
				if attack.armor_sparks and m.data.armor > 0.0:
					ImpactFx.spawn(get_parent(), _contact_point(m, center), _attack_aim, &"metal", h.poise_damage / 20.0)
	last_swing_hits = hits
	if first:
		_flash_of(attack, center)
		if attack.sound != &"":
			_play_sound(attack.sound)
		tool_used.emit(_attack_weapon, front_point()) # sweeps through shrubs and grass like any swing
		var swept_split := attack.split_for(_attack_weapon)
		swept.emit(_attack_weapon, center, _attack_aim, attack.reach,
			360.0 if attack.shape == AttackData.Shape.CIRCLE else attack.arc_degrees,
			swept_split.keys()[0] if not swept_split.is_empty() else &"blunt")
	if hits > 0:
		_tempered(attack)
		if not attack.sweep.is_empty():
			_play_sound(&"shield_block" if attack.source == AttackData.Source.SECONDARY else &"blade_cut")
		hitstop(attack.hitstop if _attack_hits == 0 or attack.sweep.is_empty() else attack.hitstop * 0.3) # (a sweep stops for the first of them)
		_attack_hits += hits
		shake_camera(attack.camera_shake)
		struck.emit(hits)
	return hits


## Where a swing from `center` meets a monster's body (for the hit's sparks).
func _contact_point(m: Monster, center: Vector2) -> Vector2:
	var body := m.hurt_box().grow(-3.0)
	return (center + _attack_aim * minf(_attack.reach * 0.7, m.global_position.distance_to(global_position))) \
		.clamp(body.position, body.end)


# ---------------------------------------------------------------- what the skills 5 to 10 need (docs/combat.md "Skills 5 to 10")

## The charge: whoever comes before the shield is rammed, once; one too heavy to be thrown stops him, and so does a wall.
func _ram() -> void:
	if remote or _attack == null or _attack.ram_frames.x < 0 or sprite.frame < _attack.ram_frames.x or sprite.frame > _attack.ram_frames.y or _hitstop_left > 0.0:
		return
	var center := body_position() + Vector2(0, -6)
	var stopped := false
	for m in ([] as Array[Monster]) if on_boards else AttackResolver.targets(get_tree(), _attack, center, _attack_aim):
		if m in _swept:
			continue
		_swept.append(m)
		stopped = stopped or m.data.is_boss or m.data.stagger_resistance > _attack.stagger_power
		if _attack.damage_scale <= 0.0: # out of his way: a push, and what the element does to them, no harm
			_push_aside(m, center)
			continue
		var h := AttackResolver.hit(m, _attack, _attack_weapon, self, global_position - _attack_aim * 16.0, equipment.total(&"offense"), equipment.total(&"precision"), _rng)
		var at := _contact_point_of(m, center)
		ImpactFx.spawn(get_parent(), at, _attack_aim, &"blunt", h.health_damage / 6.0 + h.poise_damage / 20.0)
		ImpactFx.spawn(get_parent(), at, _attack_aim, &"metal", 1.4)
		if _attack.look != &"":
			ImpactFx.spawn(get_parent(), at, _attack_aim, _attack.look, 1.2)
		heal(_attack.gives_health)
		hitstop(_attack.hitstop if _attack_hits == 0 else _attack.hitstop * 0.4)
		_attack_hits += 1
		if _attack_hits <= 3:
			_play_sound(&"charge_hit")
	if _attack_hits > 0 and last_swing_hits != _attack_hits:
		last_swing_hits = _attack_hits
		shake_camera(_attack.camera_shake)
		if _attack.damage_scale > 0.0:
			struck.emit(_attack_hits)
	if get_slide_collision_count() > 0 and get_last_slide_collision().get_normal().dot(_attack_aim) < -0.7:
		stopped = true
		_play_sound(&"trunk_knock")
	if stopped and sprite.frame < _attack.ram_frames.y: # straight into the blow: he has run far enough
		_lunge_left = 0.0
		sprite.set_frame_and_progress(_attack.ram_frames.y, 0.0)
		_kick_dust(12, 0.6)


func _push_aside(m: Monster, center: Vector2) -> void:
	m.be_marked(null, _attack.knockback, global_position - _attack_aim * 9.0)
	for s in _attack.status_effects:
		m.be_marked(s, 0.0, global_position)
	heal(_attack.gives_health)
	_attack_hits += 1
	hitstop(_attack.hitstop if _attack_hits == 1 else 0.0)
	_impact_burst(_contact_point_of(m, center), _attack_aim)
	if _attack_hits <= 2:
		_play_sound(&"shield_block")


## Everybody within the attack's reach gets its status effects, no harm (Phantom Step leaves its element where he stood).
func _mark_near(a: AttackData) -> void:
	if remote or on_boards or a.status_effects.is_empty():
		return
	for m in AttackResolver.targets(get_tree(), a, body_position() + Vector2(0, -6), _attack_aim):
		for s in a.status_effects:
			m.be_marked(s, 0.0, global_position)


## Vengeance (StatusEffectData.stats next_blow): the next blow or skill of his that hits somebody uses it up; that one blow is harder on each foe once,
## not on every one of its hits, nor in what an element does afterwards.
var _revenge: StatusEffectData
var _revenge_had: Array[Monster] = []
var _revenge_now: bool = false
var _revenge_told: StatusEffectData


func harm_more(a: AttackData, m: Monster) -> float:
	_revenge_now = false
	var more := boons.modifier(&"damage_dealt")
	if not remote and a == _attack and a.damage_scale > 0.0 and (not a.hit_frames.is_empty() or a.art != &""):
		if _revenge == null:
			for b in boons.active():
				if b.stats.has(&"next_blow"):
					_revenge = b
			if _revenge:
				boons.remove(_revenge.id)
		if _revenge and not m in _revenge_had:
			_revenge_had.append(m)
			_revenge_now = true
			more += float(_revenge.stats[&"next_blow"])
	elif remote and _revenge_told and m not in _revenge_had: # (a guest's blow, worked out here: he has said so)
		_revenge = _revenge_told
		_revenge_now = true
		more += float(_revenge.stats.get(&"next_blow", 0.0))
	return minf(more, MOST_MORE)


## How the charge's step is spread over its time: he bursts away, runs, and slides to a stop. (Its mean is 1.)
static func _charge_pace(k: float) -> float:
	return 1.24 * smoothstep(-0.05, 0.14, k) * (1.0 - 0.82 * smoothstep(0.7, 1.0, k))


func _give(a: AttackData) -> void:
	if a.gives == null:
		return
	receive_boon(a.gives, self)
	if a.gives_radius <= 0.0:
		return
	for p in Coop.players(get_tree()): # (each PC works it out for all the hunters it sees)
		if KnightDuels.now and KnightDuels.now.against(self, p): # (not the one he fights)
			continue
		if p != self and p.boons and p.global_position.distance_to(global_position) <= a.gives_radius:
			p.receive_boon(a.gives, self)


## A boon on him for its time. The same again (another element's too, or a friend's) begins anew, it never piles up.
func receive_boon(boon: StatusEffectData, by: Node = null) -> void:
	if is_knocked_out():
		return
	if boons.has(boon.id) and not boon in boons.active():
		boons.remove(boon.id)
	boons.apply(boon, 1.0, by)
	if boon.uses > 0:
		_uses[boon.id] = boon.uses
	if boon.stats.has(&"barrier"):
		_barrier = float(boon.stats[&"barrier"])
	if boon.washes:
		_chill = 0.0
		_poison = 0.0


## One of his blows has struck `m`: what his boons do then.
signal struck_foe(m: Monster, attack: AttackData, harm: float) ## one of his own blows has met somebody


func boon_struck(m: Monster) -> void:
	for b in boons.active():
		if b.brings and not b.stats.has(&"next_blow") and not m.puppet and m.state != Monster.State.DEAD:
			m.statuses.apply(b.brings, 1.0, self)
	if _revenge_now:
		_revenge_now = false
		if _revenge.brings and not m.puppet and m.state != Monster.State.DEAD:
			m.statuses.apply(_revenge.brings, 1.0, self)
		if not remote:
			heal(float(_revenge.stats.get(&"revenge_heal", 0.0)))
		VengefulReady.paid(self, m, _revenge.look)
	if not remote and boons.modifier(&"heal_hit") > 0.0:
		heal(boons.modifier(&"heal_hit"))


## Somebody has struck him: what his boons do to that one.
func _boons_answer(attacker: Node, from: Vector2) -> void:
	if boons.active().is_empty():
		return
	heal(boons.modifier(&"heal_struck"))
	for b in boons.active():
		if attacker is Monster and (b.answers or b.answer_push > 0.0):
			(attacker as Monster).be_marked(b.answers, b.answer_push, global_position)
	BoonAura.struck(self, from)


## What is left of a blow of `amount` after his armor and his boons.
func _softened(amount: float) -> float:
	return amount * maxf((1.0 - resistance()) * maxf(1.0 + boons.modifier(&"damage_taken"), 0.0), LEAST_THROUGH)


## Does the shield of the skill he is in the middle of stand between him and this blow? Only a foe's own blow from the front counts: not fire on the
## ground under him, nor anything without somebody behind it.
func _guards_from(from: Vector2, attacker: Node) -> bool:
	if _attack == null or _attack.front_guard <= 0.0 or sprite.frame < _attack.guard_frames.x or sprite.frame > _attack.guard_frames.y or not attacker is Monster:
		return false
	var to := from - global_position
	var wc := weapon_class()
	return to.length() > 6.0 and rad_to_deg(absf(_attack_aim.angle_to(to))) <= (wc.block_arc if wc else 70.0)


## A blow into the skill's guard: part of it gets through, he isn't thrown out of what he does; a Vengeful Guard gives him Vengeance.
func _take_guarded(amount: float, from: Vector2, attacker: Monster) -> float:
	var dealt := maxf(amount * (1.0 - _attack.front_guard) * _softened(1.0), amount * LEAST_BLOCKED)
	var toward := (from - global_position).normalized()
	var hand := rig.get_node_or_null(^"HandL") as Node2D
	var at := hand.global_position if hand else global_position + Vector2(0, -10)
	var answer := _attack.counter
	_shield_flash = 1.0
	_impact_burst(at, toward, answer != null)
	_boons_answer(attacker, from)
	attacker.take_poise(weapon_class().block_poise_damage if weapon_class() else 6.0)
	hurt.emit(dealt)
	take_damage(dealt)
	if answer and _knocked_out <= 0.0 and equipment.get_item(ItemData.Slot.PRIMARY):
		_play_sound(&"guard_clash")
		_begin_attack(answer, equipment.get_item(ItemData.Slot.PRIMARY), _attack_aim, "")
		_refresh_held()
		hitstop(0.10)
		attacker.hitstop(0.16)
		shake_camera(2.4)
	elif answer == null:
		_play_sound(&"shield_block")
	return dealt


## A light blow doesn't throw him out of what he does while something steadies him.
func _shrugs_off(dealt: float, from: Vector2 = Vector2.INF) -> bool:
	var firm := boons.modifier(&"stagger")
	if from != Vector2.INF and rad_to_deg(absf(facing_vector(facing).angle_to(from - global_position))) < 75.0:
		firm = maxf(firm, boons.modifier(&"stagger_front"))
	return dealt < max_health * 0.4 * firm or (KnightDuels.fights(self) and not KnightDuels.now.flinches())


# ---------------------------------------------------------------- what the later weapon classes need (docs/weapons.md)

const TEMPER := "res://data/status/tempered.tres" ## what each attack that hits adds while Battle Temper is on him

## Where an attack's step takes him: where his keys point, or by its own angle from the aim.
func attack_way(a: AttackData) -> Vector2:
	if a.move_by_keys and not remote:
		var keys := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down") if not is_deaf() else Vector2.ZERO
		if keys.length() > 0.2:
			return keys.normalized()
	return _attack_aim.rotated(deg_to_rad(a.move_angle))


## x its speed by his boons; one that is good for so many attacks is a step nearer its end.
func _hastened(a: AttackData) -> float:
	var more := boons.modifier(&"blow_haste") if a.finisher_sequence == "" and a.damage_scale > 0.0 else 0.0
	if a.can_haste:
		more += boons.modifier(&"haste")
		_use_up(&"haste")
	return 1.0 + minf(more, 0.5)


func _use_up(stat: StringName) -> void:
	for b in boons.active():
		if b.stats.has(stat) and _uses.has(b.id):
			_uses[b.id] = int(_uses[b.id]) - 1
			if int(_uses[b.id]) <= 0:
				_uses.erase(b.id)
				boons.remove(b.id)


## Who is in the attack's reach (a thrust's is longer under Reach Discipline), those nearest first if it weakens from one to the next.
func _in_reach(a: AttackData, center: Vector2) -> Array[Monster]:
	var far := a.reach * (1.0 + boons.modifier(&"reach")) if a.shape == AttackData.Shape.LINE else -1.0
	var found := AttackResolver.targets(get_tree(), a, center + _attack_aim * a.ahead, _attack_aim, far)
	if a.through_share != 1.0:
		found.sort_custom(func(m: Monster, n: Monster) -> bool: return m.global_position.distance_squared_to(center) < n.global_position.distance_squared_to(center))
	return found


## Arrows, bolts and spells leave him (on every PC; only his own deals harm).
func _let_fly(a: AttackData, center: Vector2, offense: int, precision: int) -> void:
	if a.place_range > 0.0 or a.delivery in [AttackData.Delivery.AREA, AttackData.Delivery.ZONE]:
		SpellSpot.place(self, a, _attack_weapon, global_position + _attack_aim * (_attack_at if a.place_range > 0.0 else a.ahead))
		return
	var had := {}
	var more := 0.0
	if not remote:
		for b in boons.active(): # the next shot is the one that counts
			if b.stats.has(&"next_blow"):
				more += float(b.stats[&"next_blow"])
				boons.remove(b.id)
	for i in a.projectile_count:
		var spread := deg_to_rad(a.projectile_spread * (i - (a.projectile_count - 1) / 2.0))
		var p := Projectile.launch(get_parent(), center + _attack_aim * 9.0, _attack_aim.rotated(spread), a, _attack_weapon, self, offense, precision)
		p.had = had
		p.more = more
		p.mute = remote
		p.pace = 1.0 + boons.modifier(&"shot_speed")


## An arrow or bolt of his has hit somebody (his swing is long over by then).
func shot_hit(a: AttackData, _m: Monster) -> void:
	_tempered(a)
	shake_camera(a.camera_shake)
	struck.emit(1)


## Battle Temper: one step for an attack that has hit, however many it hit and how often.
func _tempered(a: AttackData) -> void:
	if remote or not boons.has(&"temper") or _attack_hits > 0 or a.damage_scale <= 0.0:
		return
	boons.apply(load(TEMPER) as StatusEffectData, 1.0, self)


## What a barrier or a light foot takes off a blow.
func _taken_off(dealt: float, from: Vector2) -> float:
	var soft := boons.modifier(&"soften_next")
	if soft > 0.0:
		dealt *= 1.0 - minf(soft, 0.75)
		for b in boons.active():
			if b.stats.has(&"soften_next"):
				boons.remove(b.id)
				_play_sound(&"dash_whoosh")
				_leave_ghost()
				break
	if _barrier > 0.0 and boons.modifier(&"barrier") > 0.0:
		var took := minf(_barrier, dealt)
		_barrier -= took
		dealt -= took
		BoonAura.struck(self, from)
		if _barrier <= 0.0:
			for b in boons.active():
				if b.stats.has(&"barrier"):
					boons.remove(b.id)
	return dealt


## To the farthest spot on his way that is free, and that he could have walked to in a straight line.
func _blink(far: float) -> void:
	if remote:
		return
	var at := global_position
	var step := _move_way * 4.0
	for i in int(far / 4.0):
		if test_move(Transform2D(0.0, at), step):
			break
		at += step
		if has_room(at):
			global_position = at
	reset_physics_interpolation()


## A push from outside (a duel's hard blow).
func shove(way: Vector2) -> void:
	_knock = way * (1.0 - clampf(boons.modifier(&"push_resist"), 0.0, 0.8))


## Down on one knee for `seconds`.
func fall_to_knee(seconds: float) -> void:
	_guard_broken = seconds
	_fall_to_knee()


func chill(seconds: float) -> void:
	_chill = maxf(_chill, seconds * (1.0 - clampf(boons.modifier(&"slow_resist"), 0.0, 0.8)))


## All his skills can be used again.
func rest_skills() -> void:
	_skill_rest.clear()


## The side of a monster that is turned to him, wherever it stands (a sweep).
func _contact_point_of(m: Monster, center: Vector2) -> Vector2:
	var body := m.hurt_box().grow(-3.0)
	return center.clamp(body.position, body.end)


## The attack's step forward: move_distance over its move_frames, in time with the drawn lunge.
func _start_lunge() -> void:
	var seconds := _frames_seconds(sprite.animation, _attack.move_frames.x, _attack.move_frames.y) \
		/ maxf(_attack.speed_scale * _pace, 0.01)
	_lunge_left = maxf(seconds, 0.05)
	_lunge_speed = _attack.move_distance / _lunge_left


## Seconds frames `from`..`to` of `anim` take at speed 1 (per-frame durations included).
func _frames_seconds(anim: StringName, from: int, to: int) -> float:
	var frames := sprite.sprite_frames
	if not frames.has_animation(anim):
		return 0.0
	var fps := frames.get_animation_speed(anim)
	var total := 0.0
	for i in range(maxi(from, 0), mini(to, frames.get_frame_count(anim) - 1) + 1):
		total += frames.get_frame_duration(anim, i) / maxf(fps, 0.01)
	return total


## The current attack ended (its clip finished, or was cancelled into the buffered one).
func _finish_attack() -> void:
	if _attack == null:
		return
	_attack = null
	_attack_weapon = null
	_lunge_left = 0.0
	_hitstop_left = 0.0
	sprite.speed_scale = 1.0
	combo.attack_finished()
	combo_changed.emit(combo.sequence)
	var next := _buffered
	_buffered = &""
	if next != &"" and _start_attack(next, _buffered_toward):
		return
	if _held(&"block") and combat_stance:
		_set_blocking(true)
		return
	sprite.play(idle_animation())


## Breaks off the attack without continuing the combo (hurt, knocked out).
func cancel_attack() -> void:
	if _attack:
		_buffered = &""
		_attack = null
		_attack_weapon = null
		_lunge_left = 0.0
		_hitstop_left = 0.0
		sprite.speed_scale = 1.0
		combo.reset()
		combo_changed.emit(combo.sequence)


## The swing of a tool is over, done or not. (A blow in the middle of it once left him holding it for ever: he stood there and could not move.)
func _stop_using() -> void:
	if _using:
		_using = null
		sprite.speed_scale = 1.0


## Whatever holds him in his place has an end: nothing he does takes this long, so something went wrong and he is let go.
const HELD_AT_MOST := 5.0
var _held_for: float = 0.0


func _let_go_of(delta: float) -> void:
	_held_for = _held_for + delta if _using or _attack else 0.0
	if _using and not _attack and _use_clip != &"" and sprite.animation != _use_clip:
		_stop_using() # something else is played by now: the swing never came to its end
	if _held_for > HELD_AT_MOST:
		push_warning("held in his place by %s" % (_attack.id if _attack else _using.id))
		_held_for = 0.0
		_stop_using()
		cancel_attack()
		sprite.play(idle_animation())
		_refresh_held()


func is_attacking() -> bool:
	return _attack != null


func current_attack() -> AttackData:
	return _attack


## Letters of the combo so far ("LH"), for the HUD.
func combo_sequence() -> String:
	return combo.sequence


## Freezes his swing for `seconds` (a hit's weight).
func hitstop(seconds: float) -> void:
	if seconds > 0.0:
		_hitstop_left = maxf(_hitstop_left, seconds)
		sprite.speed_scale = 0.0


## Shakes the camera by up to `strength` pixels, easing off.
func shake_camera(strength: float) -> void:
	_shake = maxf(_shake, strength)


func is_blocking() -> bool:
	return _blocking


func is_guard_broken() -> bool:
	return _guard_broken > 0.0


## Broken: no blocking and no shield attacks until it is whole again (shield_broken_left).
func is_shield_broken() -> bool:
	return _shield_broken > 0.0


func shield_broken_left() -> float:
	return _shield_broken


func shield_max() -> float:
	var wc := weapon_class()
	return wc.shield_strength if wc else 40.0


## How much of the shield is left, 0..1.
func shield_share() -> float:
	return clampf(shield / maxf(shield_max(), 1.0), 0.0, 1.0)


## Makes the shield whole at once.
func restore_shield() -> void:
	var was_broken := is_shield_broken()
	_shield_broken = 0.0
	_shield_rest = 0.0
	shield = shield_max()
	if was_broken:
		shield_restored.emit()


func _update_shield(delta: float) -> void:
	_shield_flash = maxf(_shield_flash - delta * 6.0, 0.0)
	if _shield_broken > 0.0:
		_shield_broken -= delta
		if _shield_broken <= 0.0:
			restore_shield()
			if combat_stance and _knocked_out <= 0.0:
				_shield_flash = 1.0
				rig.off_hand.add_child(GlintFx.new())
				_play_sound(&"shield_ready")
	elif shield < shield_max():
		_shield_rest -= delta
		if _shield_rest <= 0.0:
			shield = minf(shield + weapon_class().shield_regen * (0.5 if _blocking else 1.0) * delta, shield_max()) \
				if weapon_class() else shield_max()
	# the shield in his hand: a white flash when struck, dull and dark while broken
	var look := Color(0.42, 0.38, 0.36) if _shield_broken > 0.0 else Color.WHITE
	rig.off_hand.self_modulate = look.lerp(ShieldImpact.color_for(shield_share()) * 1.4 + Color(0.8, 0.8, 0.8), _shield_flash)


## Raises or lowers the shield (block held in combat stance; needs a weapon class that can block and
## something in the off hand).
func _set_blocking(on: bool) -> void:
	if on:
		var wc := weapon_class()
		if not combat_stance or wc == null or not wc.can_block or _attack or is_dashing() or _using \
				or _guard_broken > 0.0 or is_shield_broken() or _reacting > 0.0 or _knocked_out > 0.0 \
				or (equipment.get_item(ItemData.Slot.SECONDARY) == null and not wc.weapon_guard):
			on = false
	if on == _blocking:
		return
	_blocking = on
	_fidgeting = false
	if on:
		_drawing = 0
		var raise := stance_clip(&"raise")
		sprite.play(raise if can_play(raise) else idle_animation())
	elif not _attack and not is_dashing() and _knocked_out <= 0.0:
		sprite.play(idle_animation())
	block_changed.emit(on)
	_refresh_held()


## Whether a hit from `from` meets the raised shield (inside the block arc in front of him).
func _blocks_from(from: Vector2) -> bool:
	if not _blocking:
		return false
	var wc := weapon_class()
	var to := from - global_position
	return wc != null and (to.length() < 1.0 or rad_to_deg(absf(facing_vector(facing).angle_to(to))) <= wc.block_arc)


## A blocked hit: the shield stops block_reduction of it and is worn by the whole blow (worn out: it
## breaks, he staggers and can't use it for shield_break_seconds); the attacker's poise takes a knock.
## Returns the damage that got through.
func _take_blocked(amount: float, from: Vector2, attacker: Node) -> float:
	var wc := weapon_class()
	var hand := rig.get_node_or_null(^"HandL") as Node2D
	var at := hand.global_position if hand else global_position + Vector2(0, -10)
	var toward := (from - global_position).normalized()
	shield = maxf(shield - amount, 0.0)
	_shield_rest = wc.shield_regen_delay
	_shield_flash = 1.0
	if attacker and attacker.has_method(&"take_poise"):
		attacker.call(&"take_poise", wc.block_poise_damage)
	if shield <= 0.0:
		_shield_broken = wc.shield_break_seconds
		ShieldImpact.spawn(self, at, toward, 2.0, 0.0, true)
		Coop.tell(&"blocked", [toward, 2.0, 0.0, true])
		_play_sound(&"shield_break")
		SpeechBubble.say(self, "Shield broken!")
		_guard_broken = wc.guard_break_time
		_set_blocking(false)
		guard_broken.emit()
		_fall_to_knee()
		var through := amount * (1.0 - wc.block_reduction) * _softened(1.0)
		_flash = 1.0
		_thrown(attacker, from)
		_kick_dust(16, 0.7)
		hurt.emit(through)
		take_damage(through)
		shake_camera(4.0)
		return through
	var dealt := maxf(amount * (1.0 - wc.block_reduction) * _softened(1.0), amount * minf(LEAST_BLOCKED, 1.0 - wc.block_reduction))
	_boons_answer(attacker, from)
	var heavy := amount >= block_heavy_threshold
	_invulnerable = 0.25
	_thrown(attacker, from, 0.4)
	blocked.emit(amount)
	_play_sound(&"shield_block")
	if heavy:
		_play_sound(&"trunk_knock")
	shake_camera(2.8 if heavy else 1.4)
	hitstop(0.09 if heavy else 0.05)
	if attacker is Monster:
		(attacker as Monster).hitstop(0.09 if heavy else 0.05) # both stop dead for a beat
	# The guard takes it: a light hit jolts the shield, a heavy one rocks him back on his heels.
	var react := stance_clip(&"hit_heavy" if heavy else &"hit_light")
	if can_play(react):
		sprite.play(react)
	ShieldImpact.spawn(self, at, toward, 1.5 if heavy else 0.8, shield_share())
	Coop.tell(&"blocked", [toward, 1.5 if heavy else 0.8, shield_share(), false])
	_impact_burst(at, toward, heavy) # sparks fly back toward the attacker
	if heavy:
		_kick_dust(10, 0.6)
	if dealt > 0.0:
		take_damage(dealt)
	return dealt


## Shield up: the raise plays out, then he holds it (block_hold) or shuffles with it up (block_walk)
## while moving, always in the facing he has now (on guard he turns to the mouse, so the shield turns
## with it). Turning keeps the clip's frame, so the guard doesn't restart.
func _update_block_animation(moving: bool) -> void:
	var current := String(sprite.animation)
	for what: StringName in [&"raise", &"hit_light", &"hit_heavy"]:
		var one_shot := String(stance_clip(what)).trim_suffix(facing)
		if current.begins_with(one_shot) and sprite.is_playing():
			if current != one_shot + String(facing):
				var f := sprite.frame
				sprite.play(StringName(one_shot + facing)) # turned mid-clip: same frame, new facing
				sprite.frame = f
			return
	var want := stance_clip(&"hold_walk" if moving else &"hold")
	if not can_play(want):
		want = stance_clip(&"hold")
	if not can_play(want):
		want = idle_animation()
	if sprite.animation == want:
		return
	var same_clip := current.get_slice("_", 0) + "_" + current.get_slice("_", 1) \
		== String(want).get_slice("_", 0) + "_" + String(want).get_slice("_", 1)
	var frame := sprite.frame
	var progress := sprite.frame_progress
	sprite.play(want)
	if same_clip:
		sprite.set_frame_and_progress(frame, progress)


## A flinch: breaks off what he was doing and plays hit_react (if drawn for what he wears).
func _react() -> void:
	_stop_using()
	cancel_attack()
	_set_blocking(false)
	_drawing = 0
	var anim := StringName("hit_react_" + facing)
	_reacting = 0.3
	if can_play(anim):
		sprite.play(anim)
		_reacting = maxf(_frames_seconds(anim, 0, 99), 0.2)
	_refresh_held()


## His shield broke: thrown back, down on one knee behind it (the low frames of the ground slam, drawn for
## all he wears), open to every blow until _guard_broken runs out; then he gets up.
func _fall_to_knee() -> void:
	_stop_using()
	cancel_attack()
	_set_blocking(false)
	_drawing = 0
	_reacting = 0.0
	var anim := StringName("%s_%s" % [KNEEL_CLIP, facing])
	if not can_play(anim):
		_react()
		return
	_kneel = 1
	sprite.play(anim)
	sprite.frame = KNEEL_FRAME
	sprite.speed_scale = 0.0
	_refresh_held()


func is_kneeling() -> bool:
	return _kneel == 1


## What he struck was too hard for what he struck it with: his arms jolt and the blow is lost. `clank`: with
## its own ring (a thing that makes no sound of its own).
func bounce_off(item: ItemData, clank: bool = false) -> void:
	shake_camera(1.3)
	hitstop(0.08)
	if item and item.is_tool():
		_knock = -facing_vector(facing) * 40.0
	if clank:
		_play_sound(&"tool_clink")
		_impact_burst(body_position() + Vector2(0, -8) + facing_vector(facing) * 12.0, -facing_vector(facing))


## He ran till he had no breath left: no running until it is back above sprint_recover_stamina.
func is_winded() -> bool:
	return _winded


## Out of stamina, panting.
func is_exhausted() -> bool:
	return _exhausted


func _update_exhaustion() -> void:
	if stamina <= 0.5:
		_exhausted = true
	elif stamina >= minf(sprint_recover_stamina, max_stamina):
		_exhausted = false


## The torch in his hand burns down on game time (T too), faster in the rain; spent, the next of the
## stack is lit.
func _burn_torch(delta: float) -> void:
	var light := rig.held_light()
	var stack := inventory.get_stack(inventory.selected)
	if light == null or stack.is_empty() or stack.item.light_seconds <= 0.0 or main_hand_item() != stack.item:
		return
	var speed: float = float(_clock.get(&"time_scale")) if _clock else 1.0
	if _clock and not Coop.guest() and _held(&"time_fast"):
		speed *= float(_clock.get(&"fast_forward"))
	if _weather == null or not is_instance_valid(_weather):
		_weather = get_tree().get_first_node_in_group(&"weather") as Weather
	var rain := _weather.rain if _weather and not Home.sheltered(get_tree(), global_position) else 0.0
	stack.wear += delta * speed * lerpf(1.0, rain_torch_drain, rain)
	light.left = stack.left()
	if stack.wear >= stack.item.light_seconds:
		stack.wear = 0.0
		_play_sound(&"wings_flap")
		_kick_smoke(light.global_position)
		inventory.remove(inventory.selected, 1)


## A wisp of smoke from a spent torch.
func _kick_smoke(at: Vector2) -> void:
	var p := CPUParticles2D.new()
	p.texture = DUST_TEXTURE
	p.one_shot = true
	p.explosiveness = 0.6
	p.amount = 8
	p.lifetime = 1.0
	p.direction = Vector2.UP
	p.spread = 20.0
	p.initial_velocity_min = 8.0
	p.initial_velocity_max = 20.0
	p.gravity = Vector2(0, -10)
	p.color = Color(0.45, 0.43, 0.42, 0.6)
	p.finished.connect(p.queue_free)
	get_parent().add_child(p)
	p.global_position = at
	p.emitting = true


## In combat stance he faces the mouse while moving, and walks forward, backward or sideways
## relative to it: the clip and a speed factor for moving along `input`.
func _combat_move(input: Vector2) -> Dictionary:
	var wc := weapon_class()
	var ahead := facing_vector(facing)
	var angle := rad_to_deg(ahead.angle_to(input))
	var base := &"walk"
	var speed := wc.combat_speed_forward if wc else 1.0
	if absf(angle) > 125.0:
		base = &"back"
		speed = wc.combat_speed_back if wc else 1.0
	elif absf(angle) > 55.0:
		base = &"right" if angle > 0.0 else &"left"
		speed = wc.combat_speed_strafe if wc else 1.0
	var anim := stance_clip(base)
	if not can_play(anim):
		anim = stance_clip(&"walk")
		if not can_play(anim):
			anim = StringName("walk_" + facing)
	return {"anim": anim, "speed": speed}


func _update_combat_timers(delta: float) -> void:
	combo.tick(delta, _attack != null)
	for sequence: String in _skill_rest:
		_skill_rest[sequence] = maxf(float(_skill_rest[sequence]) - delta, 0.0)
	_skill_waits()
	if _reacting > 0.0:
		_reacting = maxf(_reacting - delta, 0.0)
		if _reacting <= 0.0 and not _attack and not is_dashing():
			sprite.play(idle_animation())
	if _guard_broken > 0.0:
		_guard_broken = maxf(_guard_broken - delta, 0.0)
		if _guard_broken <= 0.0 and _kneel == 1:
			_kneel = 2 # gets up: the rest of the clip
			sprite.speed_scale = 1.4
	_update_shield(delta)
	if _hitstop_left > 0.0:
		_hitstop_left -= delta
		if _hitstop_left <= 0.0:
			sprite.speed_scale = _attack.speed_scale * _pace if _attack else (0.0 if _kneel == 1 else 1.0)
	var want_block := combat_stance and not is_light() and _held(&"block")
	if want_block and not _block_held and _attack:
		cancel_attack() # pressing Shift cuts an attack short, like a dash (clicking while holding it still attacks)
	_block_held = want_block
	if want_block != _blocking:
		_set_blocking(want_block)


## A swing of a weapon without a weapon class (the club, the torch) or a work tool: one hit in an arc
## in front of him, through DamageCalc like every attack.
func _basic_attack(item: ItemData) -> AttackData:
	var a := AttackData.new()
	a.reach = tool_reach if item.is_tool() else weapon_reach
	a.arc_degrees = swing_arc
	a.poise_damage = 4.0 if item.is_tool() else 8.0
	a.hitstop = 0.0 if item.is_tool() else 0.04
	a.knockback = 120.0
	return a


## Spends stamina if there is enough (or always, with force: it just bottoms out). False if too tired.
func spend_stamina(amount: float, force: bool = false) -> bool:
	if stamina < amount and not force:
		return false
	stamina = maxf(stamina - amount, 0.0)
	vitals_changed.emit()
	return true


## Takes damage straight (no armor, no knockback). Health doesn't go below 0.
func take_damage(amount: float) -> void:
	if health - amount < 1.0 and KnightDuels.fights(self): # nobody dies in a duel
		health = 1.0
		vitals_changed.emit()
		KnightDuels.now.yield_up("down")
		return
	health = clampf(health - amount, 0.0, max_health)
	vitals_changed.emit()
	if health <= 0.0 and _knocked_out <= 0.0:
		_knock_out()


## A monster's hit from `from` (by `attacker`): a raised shield facing it blocks most of it (see
## _take_blocked); otherwise armor (Defense) blocks part of it, he flinches (hit_react, breaking off an
## attack), flashes, is pushed back and can't be hurt again for a moment. Returns the damage taken (0
## while invulnerable, dashing or down).
func take_hit(amount: float, from: Vector2, attacker: Node = null) -> float:
	if remote: # his own PC decides (he may have dashed or raised his shield)
		if Coop.active():
			Coop.me.strike_player(remote_peer, amount, from, attacker as Monster)
		return 0.0
	amount *= Frenzy.harm(attacker)
	if is_flying() or _invulnerable > 0.0 or _knocked_out > 0.0 or health <= 0.0 or is_dashing():
		return 0.0 # a dash goes through hits
	rest.get_up()
	if _guards_from(from, attacker):
		return _take_guarded(amount, from, attacker as Monster)
	if _blocks_from(from):
		return _take_blocked(amount, from, attacker)
	if attacker is Monster and (attacker as Monster).data.corrupted:
		amount *= 1.0 - clampf(equipment.charm(&"dark"), 0.0, 0.6)
	var dealt := _softened(amount) * (kneeling_damage if _guard_broken > 0.0 else 1.0) * (mount.shelters() if mount else 1.0)
	dealt = _taken_off(dealt, from)
	_invulnerable = invulnerable_time
	_flash = 1.0
	_thrown(attacker, from)
	_boons_answer(attacker, from)
	hurt.emit(dealt)
	take_damage(dealt)
	if mount and _knocked_out <= 0.0 and dealt >= max_health * mount.data.thrown_by:
		mount.throw_off(from)
	if attacker is Monster:
		_suffer((attacker as Monster).data, (attacker as Goblin).leaves() if attacker is Goblin else Vector3.ZERO)
	if _knocked_out <= 0.0 and _guard_broken <= 0.0 and not _shrugs_off(dealt, from): # (on his knee he just takes it)
		_react()
	return dealt


## Something foul he stands in: poison for so many seconds, and cold.
func taint(poison: float, rate: float, cold: float = 0.0) -> void:
	if _knocked_out > 0.0:
		return
	_chill = maxf(_chill, cold)
	if poison > 0.0:
		_poison = maxf(_poison, poison * (1.0 - clampf(equipment.charm(&"venom"), 0.0, 0.9)))
		_poison_rate = maxf(_poison_rate if _poison > 0.0 else 0.0, rate)


## Only a boss's skill throws him off his feet's place (Goblin.throws); every other blow leaves him where he stands (Manny).
func _thrown(attacker: Node, from: Vector2, share: float = 1.0) -> void:
	var hard := (attacker as Goblin).throws() if attacker is Goblin else 0.0
	if hard > 0.0:
		_knock = (global_position - from).normalized() * (hit_knockback + hard) * share * (1.0 - clampf(maxf(boons.modifier(&"stagger"), boons.modifier(&"push_resist")), 0.0, 0.8))


## What a blow leaves behind: the cold in his limbs, or venom.
func _suffer(from: MonsterData, more: Vector3 = Vector3.ZERO) -> void:
	if _knocked_out > 0.0 or from == null:
		return
	if not equipment.meal.has(&"warm") and not equipment.is_warm() and not (mount and mount.data.warm):
		_chill = maxf(_chill, maxf(from.hit_chill, more.x))
	if from.hit_poison > 0.0 or more.y > 0.0:
		_poison = maxf(_poison, maxf(from.hit_poison_time, more.y) * (1.0 - clampf(equipment.charm(&"venom"), 0.0, 0.9)))
		_poison_rate = maxf(from.hit_poison, more.z)


## The dark of The Long Dusk weighs on him where no light reaches (looked up now and then).
func _in_dread(delta: float) -> bool:
	_dread_look -= delta
	if _dread_look <= 0.0:
		_dread_look = 0.4
		var seasons := Seasons.of(get_tree())
		_dread = seasons != null and seasons.in_dread(global_position)
	return _dread


func is_chilled() -> bool:
	return _chill > 0.0


func is_poisoned() -> bool:
	return _poison > 0.0


func _wear_off(delta: float) -> void:
	_chill = maxf(_chill - delta, 0.0)
	if meal:
		meal_left -= delta
		if meal_left <= 0.0:
			set_meal(null, 0.0)
	if whet_left > 0.0:
		whet_left -= delta
		if whet_left <= 0.0:
			whet(0.0)
	if song_left > 0.0:
		song_left -= delta
		if song_left <= 0.0:
			hear_song(&"", 0.0)
	if _poison > 0.0:
		var before := ceili(_poison)
		_poison = maxf(_poison - delta, 0.0)
		if ceili(_poison) < before and health > 1.0: # once a second; it never takes his last breath
			health = maxf(health - _poison_rate, 1.0)
			vitals_changed.emit()


## His colour while cold or venom is in him.
func _ail_color() -> Color:
	if _poison > 0.0:
		return Color(0.80, 1.05, 0.62)
	return Color(0.70, 0.86, 1.18) if _chill > 0.0 else Color.WHITE


## Share of a monster's hit his armor blocks (Defense, capped).
func resistance() -> float:
	return clampf(equipment.total(&"defense") * resist_per_defense, 0.0, max_resist)


## He hears no keys: a screen is open over a co-op game, he is talking to somebody, or writing in the chat.
func is_deaf() -> bool:
	return Coop.busy or talking or ChatBox.typing


## Out of his depth: he swims (no fighting, no tools).
func is_swimming() -> bool:
	return wading != null and wading.state == Wading.SWIMMING


## The water carries him: he lets go of what he was at.
func stop_for_water() -> void:
	set_combat_stance(false, false)
	cancel_attack()
	_set_blocking(false)
	_using = null
	_fidgeting = false
	_dash_left = 0.0


func in_boat() -> bool:
	return boat != null or remote_boat


## What the bear carries for him (MountData.bags), made when first asked for.
func bags() -> Inventory:
	if saddlebags == null:
		saddlebags = Inventory.new()
		saddlebags.name = "Saddlebags"
		saddlebags.size = 20
		saddlebags.slots.resize(20)
		add_child(saddlebags)
	return saddlebags


func is_riding() -> bool:
	return mount != null


## High over the land on something with wings: nothing down there touches him.
func is_flying() -> bool:
	return mount != null and mount.air > 0.3


## How far over his place on the ground he is drawn while he flies, in px of the land.
func flight_height() -> float:
	return mount.height() * mount.scale.y if mount else 0.0


## Puts his figure (not his place on the ground, nor the camera) at `at` from his feet, legs astride (Mount).
## Vector2.INF: back on his feet.
func sit_at(at: Vector2, splay: float = 0.0) -> void:
	var up := at != Vector2.INF
	var to := at.round() if up else Vector2.ZERO
	if to != _saddle:
		for node in get_children():
			if node is Node2D and not node is Camera2D and not node is CollisionShape2D:
				(node as Node2D).position += to - _saddle
		_saddle = to
	(get_node(^"Shadow") as CanvasItem).visible = not up
	if up:
		if _astride == null:
			_astride = ShaderMaterial.new()
			_astride.shader = preload("res://game/mounts/ride.gdshader")
		_astride.set_shader_parameter(&"splay", splay)
	for n: String in ["Sprite", "LegsLayer", "ChestLayer", "HeadLayer"]:
		(get_node(n) as CanvasItem).material = _astride if up else null


## What Home draws of him in bed: his body with its hair (no helm), and his shirt.
func asleep_pictures() -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	if has_meta(&"abed"): # one of the townsfolk, his hat on the peg
		return [get_meta(&"abed") as Texture2D]
	if modular:
		return [preload("res://assets/art/rig/asleep.png")]
	var body := sprite.sprite_frames
	if has_meta(&"hair"): # one of the townsfolk: his own hair (hair.gdshader, once, into a picture)
		if not has_meta(&"asleep"):
			var hair := get_meta(&"hair") as ShaderMaterial
			var picture := body.get_frame_texture(&"idle_south", 0).get_image()
			picture.convert(Image.FORMAT_RGBA8)
			var dark: Vector3 = hair.get_shader_parameter(&"dark")
			var light: Vector3 = hair.get_shader_parameter(&"light")
			for y in picture.get_height():
				for x in picture.get_width():
					var c := picture.get_pixel(x, y)
					if c.a > 0.0 and c.b < c.r * 0.52 and c.g > c.r * 0.55 and c.r > 0.2:
						var h := dark.lerp(light, smoothstep(0.35, 0.9, c.r))
						picture.set_pixel(x, y, Color(h.x, h.y, h.z, c.a))
			set_meta(&"asleep", ImageTexture.create_from_image(picture))
		out.append(get_meta(&"asleep"))
	else:
		out.append(body.get_frame_texture(&"idle_south", 0))
	var shirt := get_node(^"ChestLayer") as AnimatedSprite2D
	if shirt.visible and shirt.sprite_frames and shirt.sprite_frames.has_animation(&"idle_south"):
		out.append(shirt.sprite_frames.get_frame_texture(&"idle_south", 0))
	return out


## Sitting or lying down (RestPose).
func is_resting() -> bool:
	return rest != null and rest.kind != RestPose.Kind.NONE


func is_knocked_out() -> bool:
	return _knocked_out > 0.0


func _knock_out() -> void:
	_knocked_out = knockout_time
	_chill = 0.0
	_poison = 0.0
	_kneel = 0
	_guard_broken = 0.0
	_using = null
	cancel_attack()
	_set_blocking(false)
	_reacting = 0.0
	sprite.speed_scale = 1.0
	velocity = Vector2.ZERO
	boons.clear()
	knocked_out.emit()
	var t := create_tween()
	t.tween_property(self, ^"modulate:a", 0.0, 0.8)


func _wake_at_camp() -> void:
	if boat:
		boat.cast_adrift() # knocked out aboard: it drifts back to its mooring
	if mount:
		mount.lose_rider()
	leave_boards()
	if wading:
		wading.state = Wading.DRY
		refresh_held()
	global_position = respawn_point
	reset_physics_interpolation() # a jump, not a move: don't slide there
	health = max_health
	stamina = max_stamina
	mana = max_mana
	_skill_rest.clear()
	boons.clear()
	restore_shield()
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
	if item == null or item.base_damage <= 0.0 or on_boards:
		return 0
	var attack := _basic_attack(item)
	var center := global_position + Vector2(0, -6)
	var hits := 0
	for m in AttackResolver.targets(get_tree(), attack, center, facing_vector(facing)):
		AttackResolver.hit(m, attack, item, self, global_position, equipment.total(&"offense"),
			equipment.total(&"precision"), _rng)
		hits += 1
	if hits > 0:
		hitstop(attack.hitstop)
		struck.emit(hits)
	return hits


func heal(amount: float) -> void:
	health = clampf(health + amount, 0.0, max_health)
	vitals_changed.emit()


## True while a use animation or an attack is playing.
func is_using() -> bool:
	return _using != null or _attack != null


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
	var to_mouse := get_global_mouse_position() - body_position()
	return current_cell() + facing_step(facing_from(to_mouse) if to_mouse.length() > 1.0 else facing)


## Asks the use handlers (FarmLand) to interact with the tile in front (harvest a grown crop).
func interact_ahead() -> bool:
	if on_boards:
		return false
	if is_swimming(): # only a boat to climb into
		for b: Node in get_tree().get_nodes_in_group(&"boat"):
			if (b as Boat).interact(front_point()):
				return true
		return false
	if mount and mount.is_airborne():
		return mount.leap()
	if mount: # a gate he rides up to, else down from the saddle
		var walls := get_tree().get_first_node_in_group(&"fort") as Fort
		return walls.interact(front_point()) if walls and walls._gate_by(self, front_point()) != Vector2i.MAX else mount.set_down()
	var hunters := HunterTalk.of(get_tree())
	if hunters and HunterTalk.is_faced(self) and hunters.interact(self): # (he walked up to him: rather him than the bench behind)
		_play_idle()
		return true
	var town := get_tree().get_first_node_in_group(&"settlement") as Settlement
	var man := town.faced(self) if town and not talking else null
	if man: # (the one before him, rather than the bench he sits on)
		man.talk_with()
		_play_idle()
		return true
	for handler: Node in get_tree().get_nodes_in_group(&"item_use_handler"):
		if handler.has_method(&"interact") and handler.interact(front_point()):
			_play_idle()
			return true
	if hunters and hunters.interact(self):
		_play_idle()
		return true
	var beast: Mount = null
	for m: Mount in get_tree().get_nodes_in_group(&"mount"):
		if m.is_near(self) and not m.is_airborne() and (beast == null or m.global_position.distance_to(global_position) < beast.global_position.distance_to(global_position)):
			beast = m
	return beast != null and beast.take_up(self)


func _use_on_ground(item: ItemData) -> bool:
	if on_boards:
		return false
	var result := &""
	for handler: Node in get_tree().get_nodes_in_group(&"item_use_handler"):
		if handler.has_method(&"handle_item_use"):
			result = handler.handle_item_use(inventory.selected, front_point())
			if result != &"":
				break
	_play_idle()
	if result == &"":
		return false
	_using = item
	_use_clip = &""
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
		fit_layer(layer)
		if rig:
			_put_together()
		LivingArmor.dress(self)
		SuitFx.dress(self)
		if rig:
			rig.refresh()
	_refresh_held()


## Swaps the body's pictures for the ones without the hair a helm covers (or back), in mid-clip.
## Some gear is drawn finer than he is (SpriteFrames meta &"fine": px of the picture for one of the world): its layer is
## shown that much smaller, and the shaders are told.
static func fit_layer(layer: AnimatedSprite2D) -> void:
	var fine := float(layer.sprite_frames.get_meta(&"fine", 1.0)) if layer.sprite_frames else 1.0
	layer.scale = Vector2.ONE / fine
	layer.offset = Vector2(0, -12) * fine
	layer.set_instance_shader_parameter(&"fine", fine)


## A hunter's body is made of pieces (CharacterRig): his sprite only keeps the clips and their timing.
func _put_together() -> void:
	if not modular:
		return
	WeaponMoves.teach(load(NOBODY) as SpriteFrames)
	CharacterRig.dress(self)
	var want := load(NOBODY) as SpriteFrames
	if sprite.sprite_frames == want:
		return
	var anim := sprite.animation
	var at := sprite.frame
	var progress := sprite.frame_progress
	var speed := sprite.speed_scale
	var playing := sprite.is_playing()
	sprite.sprite_frames = want
	if want.has_animation(anim):
		sprite.play(anim)
		sprite.set_frame_and_progress(at, progress)
		sprite.speed_scale = speed
		if not playing:
			sprite.pause()


func refresh_held() -> void:
	_refresh_held()


func play_sound(set_name: StringName) -> void:
	_play_sound(set_name)


func _refresh_held() -> void:
	if rig == null:
		return
	if is_swimming():
		rig.hold(rig.main_hand, null)
		rig.hold(rig.off_hand, null)
		rig.stow(null, null)
		return
	if is_resting() or mount: # hands and back free; a rider keeps his torch
		var light := inventory.selected_item() if mount else null
		rig.hold(rig.main_hand, light if light and light.light_radius > 0.0 else null)
		rig.hold(rig.off_hand, null)
		rig.stow(null, null)
		return
	var main := main_hand_item() if not has_meta(&"laden") else null # (Townsman.carry: his hands are full)
	var selected := inventory.selected_item()
	var primary := equipment.get_item(ItemData.Slot.PRIMARY)
	var secondary := equipment.get_item(ItemData.Slot.SECONDARY)
	var drawn := weapons_drawn()
	# Out of combat stance the sword stays in its scabbard: the hand holds only a selected tool.
	var shown := main if drawn or main != primary else null
	# A fishing rod is drawn by the fishing itself (it bends and carries the line): not as a held sprite.
	if primary and primary.on_fists and main == primary: # (he wears them)
		shown = primary
	rig.hold(rig.main_hand, shown if not (shown and (shown.fishing_rod or shown.bow)) else null)
	# Work tools (and seeds) take both hands: the weapons are put away meanwhile.
	var farming := (shown and shown.is_tool()) or (selected and selected.kind == ItemData.Kind.SEED)
	var shield := secondary if drawn and not farming and not is_two_handed() else null
	rig.hold(rig.off_hand, primary if shown and shown == primary and (primary.pair or primary.bow) else shield)
	# What isn't in hand is carried: the sword at the hip, the shield on the back.
	var sword_away := primary if primary and shown != primary and primary.stow in [&"hip", &"back"] else null
	var shield_away := secondary if secondary and not (drawn and is_two_handed()) and shield == null and secondary.stow == &"back" and not (sword_away and sword_away.stow == &"back") else null
	rig.stow(sword_away, shield_away)


## Weapons out: combat stance, except while sprinting (he runs with them put away). While drawing or
## sheathing they are in his hands from draw_grip_frame of weapon_draw on.
func weapons_drawn() -> bool:
	if _drawing != 0:
		return sprite.frame >= draw_grip_frame
	return combat_stance and (not _sprinting or is_light())


## Switches between combat stance (weapons drawn, guarded idle and walk) and normal stance. With
## `animate`, standing still, he plays weapon_draw (reversed to sheathe); walking cancels it.
func set_combat_stance(on: bool, animate: bool = true) -> void:
	if _guard_broken > 0.0:
		return # on his knee
	if on and (boat or is_swimming()):
		return # no fighting stance in a rowboat
	if on == combat_stance:
		return
	if on and equipment.get_item(ItemData.Slot.PRIMARY) == null:
		return # nothing to draw
	if on and mount and mount.is_airborne():
		return
	if on and mount:
		mount.set_down() # he fights on foot
	combat_stance = on
	_fidgeting = false
	reset_idle_timer()
	if not on:
		_set_blocking(false)
		cancel_attack()
		combo.reset()
	_drawing = 0
	if not _using and not _attack and not is_dashing():
		var moving := velocity.length() > 5.0
		var draw := stance_clip(&"draw")
		if animate and not moving and can_play(draw):
			_drawing = 1 if on else -1
			if on:
				sprite.play(draw)
			else:
				sprite.play_backwards(draw)
		else:
			sprite.play(StringName(_gait(moving) + "_" + facing))
	_refresh_held()
	stance_changed.emit(on)


## The idle animation for the stance: combat_idle on guard, idle when relaxed.
func idle_animation() -> StringName:
	return StringName(_gait(false) + "_" + facing)


## Animation base name for standing (moving false) or walking in the current stance.
func _gait(moving: bool) -> String:
	var base := "walk" if moving else "idle"
	if combat_stance and (not _sprinting or is_light()) and can_play(stance_clip(StringName(base))):
		return String(stance_clip(StringName(base))).trim_suffix("_" + facing)
	return base


func _on_selected_changed(_index: int) -> void:
	# Taking out a work tool or seeds puts the weapons away.
	var selected := inventory.selected_item()
	if combat_stance and selected and (selected.is_tool() or selected.kind == ItemData.Kind.SEED):
		set_combat_stance(false, false) # straight to the tool: no sheathing clip
	_refresh_held()


## Max health / stamina and regeneration from gear (Endurance, set bonuses).
func _apply_gear_vitals() -> void:
	var bonus := equipment.set_bonus_stats()
	max_health = _base_max_health + float(bonus.get(&"max_health", 0.0))
	max_stamina = _base_max_stamina + float(bonus.get(&"max_stamina", 0.0)) \
		+ stamina_per_endurance * equipment.total(&"endurance")
	max_mana = _base_max_mana + float(bonus.get(&"max_mana", 0.0))
	_mana_regen_bonus = float(bonus.get(&"mana_regen", 0.0))
	mana = minf(mana, max_mana)
	_health_regen = float(bonus.get(&"health_regen", 0.0))
	_stamina_regen_bonus = float(bonus.get(&"stamina_regen", 0.0))
	health = minf(health, max_health)
	stamina = minf(stamina, max_stamina)
	vitals_changed.emit()


func _physics_process(delta: float) -> void:
	_phys_prev = global_position
	var push := wading.update(delta) if wading else Vector2.ZERO
	_on_ice = not on_boards and mount == null and boat == null and Seasons.slippery(get_tree(), global_position)
	if _knocked_out > 0.0:
		_knocked_out -= delta
		if _knocked_out <= 0.0:
			_wake_at_camp()
		return
	_invulnerable = maxf(_invulnerable - delta, 0.0)
	_wear_off(delta)
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 5.0, 0.0)
		modulate = Color.WHITE.lerp(Color(2.0, 0.7, 0.7), _flash) # the whole figure: body, clothes, held items
	elif _invulnerable > 0.0:
		modulate = Color(1, 1, 1, 0.55 if int(_invulnerable * 12.0) % 2 == 0 else 1.0) # blink while protected
	elif modulate != _ail_color():
		modulate = _ail_color()
	if mana < max_mana:
		mana = minf(mana + (mana_regen + _mana_regen_bonus + boons.modifier(&"mana_regen")) * (0.5 if _in_dread(delta) else 1.0) * delta, max_mana)
		vitals_changed.emit()
	if not _sprinting and not (is_swimming() and Rivers.rules.swim_stamina > 0.0) and stamina < max_stamina:
		stamina = minf(stamina + (stamina_regen + _stamina_regen_bonus + boons.modifier(&"stamina_regen")) * (0.5 if _in_dread(delta) else 1.0) * delta, max_stamina)
		vitals_changed.emit()
	var mends := _health_regen + boons.modifier(&"heal")
	if mends > 0.0 and health < max_health and health > 0.0:
		health = minf(health + mends * delta, max_health)
		vitals_changed.emit()
	var input := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if is_deaf():
		input = Vector2.ZERO
	if led != Vector2.INF:
		input = _go_where_led(delta)
	_update_combat_timers(delta)
	_tick_arts(delta)
	_let_go_of(delta)
	var stray := input if _attack and _reacting <= 0.0 and weapon_class() and not _using else Vector2.ZERO # (quick weapons: he keeps his feet moving while he strikes)
	if stray != Vector2.ZERO:
		stray *= weapon_class().strike_move if _attack.art == &"" else 0.0
	if _using or _attack or (_reacting > 0.0 and mount == null) or _guard_broken > 0.0 or fishing_lock or beckoning: # (his mount runs on)
		input = Vector2.ZERO # planted while swinging, staggered or fishing
	if _blocking and weapon_class() and weapon_class().block_move_scale <= 0.0:
		input = Vector2.ZERO # a weapon class that roots its block
	var moving := input != Vector2.ZERO
	if moving and _drawing != 0:
		_drawing = 0 # walking off cancels drawing / sheathing: straight into the stance's walk
		_refresh_held()
	_update_exhaustion()
	_burn_torch(delta)
	_dash_cooldown_left = maxf(_dash_cooldown_left - delta, 0.0)
	_update_potions(delta)
	_eating = maxf(_eating - delta, 0.0)
	if is_resting():
		if input != Vector2.ZERO or (Input.is_action_just_pressed(&"dash") and not is_deaf()):
			rest.get_up()
		else:
			_sprinting = false
			_knock = Vector2.ZERO
			velocity = Vector2.ZERO
			reset_idle_timer() # no fidgets
			if rest.kind == RestPose.Kind.LIE:
				modulate.a = 0.0 # the bed draws him (Home)
			_follow_camera(delta)
			return
	if boat:
		_sprinting = false
		_knock = Vector2.ZERO
		global_position = boat.row(input, delta)
		velocity = Vector2.ZERO
		if input != Vector2.ZERO:
			facing = facing_from(input)
		_follow_camera(delta)
		_update_animation(false, delta)
		return
	if mount:
		_sprinting = false
		if Input.is_action_just_pressed(&"dash") and not is_deaf():
			mount.leap()
		var own := mount.ride(input, _held(&"sprint"), delta)
		var shove := _knock * mount.data.shoved # a blow hardly moves so heavy an animal
		velocity = own + shove
		_knock = _knock.move_toward(Vector2.ZERO, 900.0 * delta)
		if mount.is_airborne(): # nothing in the way, only the ends of the land
			var land := Wilds.land(get_tree()).grow(-6)
			global_position = (global_position + velocity * delta).clamp(Vector2(land.position * 16), Vector2(land.end * 16))
		else:
			if wading:
				velocity = wading.hold_back(velocity, delta)
			move_and_slide()
		# the push is never the mount's own speed: kept, it was added again every step and the horse bolted
		mount.keep_up(velocity if shove == Vector2.ZERO else own.limit_length(velocity.length()), delta)
		reset_idle_timer() # no fidgets
		_follow_camera(delta)
		_update_animation(false, delta)
		return
	if Input.is_action_just_pressed(&"dash") and not fishing_lock and not beckoning and not is_deaf():
		dash(Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down"))
	if combat_stance and not _sprinting and face_mouse_on_guard and not is_deaf() and not _attack and not is_dashing() and _reacting <= 0.0:
		var to_mouse := get_global_mouse_position() - body_position()
		if to_mouse.length() > 4.0:
			facing = facing_from(to_mouse) # on guard he faces his aim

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
		moving = is_dashing() or moving # the burst counts as moving; once over, only input does (the dodge lands)
	elif _hitstop_left > 0.0:
		if not _on_ice:
			velocity = Vector2.ZERO # frozen for the hit's weight
	elif _lunge_left > 0.0:
		_lunge_left -= delta
		velocity = _move_way * _lunge_speed + stray * max_speed * 0.5 # the attack's step, in time with the clip
		if _attack and _attack.ram_frames.x >= 0:
			velocity *= _charge_pace(1.0 - maxf(_lunge_left, 0.0) / maxf(_attack.move_distance / _lunge_speed, 0.01))
		elif _lunge_left <= 0.0:
			velocity = velocity.limit_length(max_speed * 0.35) # (the step ends where it was drawn: quick blows must not slide him past his foe)
	else:
		_update_sprint(moving, delta)
		_ground_scale = _ground_speed_scale()
		var speed := max_speed * (sprint_multiplier if _sprinting else 1.0) * _ground_scale
		if moving and _blocking:
			speed *= weapon_class().block_move_scale # shield up: a slow shuffle (the guard holds)
		elif moving and combat_stance:
			speed *= float(_combat_move(input)["speed"])
		if moving:
			velocity = velocity.move_toward(input * speed, (ice_acceleration if _on_ice else acceleration) * (1.5 if _sprinting else 1.0) * delta)
			if not combat_stance or _sprinting:
				facing = facing_from(input)
		elif stray != Vector2.ZERO:
			velocity = velocity.move_toward(stray * speed * weapon_class().combat_speed_forward, acceleration * delta)
		else:
			velocity = velocity.move_toward(Vector2.ZERO, (ice_friction if _on_ice else friction) * delta)
	_skid(input, delta)

	velocity += _knock + push
	if wading and not on_boards:
		var held := wading.hold_back(velocity, delta)
		if held != velocity:
			_knock = Vector2.ZERO
			push = Vector2.ZERO
			velocity = held
	_knock = _knock.move_toward(Vector2.ZERO, (260.0 if _on_ice else 900.0) * delta)
	var fort := get_tree().get_first_node_in_group(&"fort") as Fort
	if fort == null or not fort.carry(self, delta):
		move_and_slide()
		if fort:
			fort.step_on(self)
	_ram()
	_get_unstuck(moving, delta)
	velocity -= push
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
	var jolt := Vector2.ZERO
	if _shake > 0.05: # a hit's shake: random whole-pixel jolts, easing off
		jolt = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake))
		_shake = move_toward(_shake, 0.0, delta * 18.0)
	_cam_offset = (_cam_follow - global_position + jolt).round()
	_place_camera()


## The camera is top-level and placed every drawn frame at his *drawn* (interpolated) position plus the
## whole-pixel trail, so he sits on exactly the same screen pixel frame after frame. (As a child of
## the interpolated body it was interpolated separately and he wobbled half a pixel on screen; at slow
## speeds, like walking with the shield up, that read as the whole screen shaking.)
func _place_camera() -> void:
	if camera:
		camera.global_position = drawn_position() + _cam_offset + view_shift + CameraZoom.toward_giant(drawn_position(), get_process_delta_time())


## His drawn position between the last two physics steps (what physics interpolation draws).
func drawn_position() -> Vector2:
	return drawn_ground() - Vector2(0, _raised)


## Where his body is on screen: over his ground position when he stands on a wall.
func body_position() -> Vector2:
	return global_position - Vector2(0, _raised)


## Onto a fort's stairs or walkway: from here Fort.carry moves him.
func enter_boards(height: float) -> void:
	on_boards = true
	collision_mask = 0
	set_lift(height)
	_tell_fort()


## Back on the ground.
func leave_boards() -> void:
	on_boards = false
	collision_mask = _ground_mask
	set_lift(0.0)
	_tell_fort()


func _tell_fort() -> void:
	var fort := get_tree().get_first_node_in_group(&"fort") as Fort
	if fort and not remote:
		fort.climbed()


func set_lift(height: float) -> void:
	lift = height
	var px := roundf(height)
	if px == _raised:
		return
	for node in get_children():
		if node is Node2D and not node is Camera2D and not node is CollisionShape2D:
			(node as Node2D).position.y -= px - _raised
	_raised = px


## How much higher than usual his head is over his place on the ground: on a wall, in the saddle, less in the water.
func head_over() -> float:
	return _raised - _saddle.y


## His ground position between the last two physics steps.
func drawn_ground() -> Vector2:
	if is_physics_interpolated_and_enabled():
		return _phys_prev.lerp(global_position, Engine.get_physics_interpolation_fraction())
	return global_position


func _process(_delta: float) -> void:
	if not remote:
		_place_camera()
	_feed_trail()


## Feeds the weapon trail the swung weapon's two ends while the attack's trail window is open:
## the sword from a third of the way up the blade to its tip, the shield across its face.
func _feed_trail() -> void:
	if _trail == null:
		if not is_inside_tree() or get_parent() == null:
			return
		_trail = WeaponTrail.new()
		get_parent().add_child.call_deferred(_trail)
		return
	if _attack == null or _attack.trail_frames.x < 0 or sprite.frame < _attack.trail_frames.x \
			or sprite.frame > _attack.trail_frames.y:
		_rim_was = Vector2.INF
		return
	var shield := _attack.source == AttackData.Source.SECONDARY
	var held := rig.off_hand if shield else rig.main_hand
	if held == null or held.texture == null:
		return
	var size := held.texture.get_size()
	var inner: Vector2
	var outer: Vector2
	if shield:
		var c := held.global_transform * (held.offset + size / 2.0)
		inner = c - _attack_aim * 2.0
		outer = c + _attack_aim * (size.x * 0.5)
	else:
		# The grip is the sprite's origin (its offset is set from the grip); the blade's tip is the
		# texture's top far corner (icons are drawn handle bottom-left, blade up-right; mirrored when flipped).
		var tip_local := held.offset + (Vector2(1, 1) if held.flip_h else Vector2(size.x - 1, 1))
		inner = held.global_transform * (tip_local * _attack.trail_inner)
		outer = held.global_transform * tip_local
	var item := rig.item_in(held)
	# the element of his sword, on the blade and on the shield's rim as well: its color, and small things of it that fly off as it goes by
	var blade := equipment.get_item(ItemData.Slot.PRIMARY)
	var element := sword_element()
	_trail.feed(inner, outer, WeaponAura.trail(blade) if element != &"" else _attack.trail_color if item == null or item.aura == &"" else WeaponAura.trail(item),
		_attack.trail_seconds * (1.5 if boons.has(&"rallied") else 1.0), held.global_transform.origin if _attack.trail_arc else Vector2.INF)
	if element != &"" and _attack.look == &"":
		var moved := outer - _rim_was if _rim_was != Vector2.INF else Vector2.ZERO
		if moved.length() < 60.0:
			var many := clampf(moved.length() / 4.5, 0.35, 5.0) * minf(get_process_delta_time() * 60.0, 2.0)
			var at := outer - moved * _looks.randf()
			Bits.of(self).puff(element, Vector2(at.x, global_position.y + 3.5), global_position.y + 3.5 - at.y, moved.normalized() if moved.length() > 0.5 else _attack_aim, 0.55, many)
		_rim_was = outer


## Puts the camera straight on him (after a jump such as waking at camp), with no catching up.
func snap_camera() -> void:
	if camera == null: # before _ready: _ready places it
		return
	_cam_follow = global_position
	_cam_offset = Vector2.ZERO
	_phys_prev = global_position
	camera.global_position = global_position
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
	if fishing_lock or beckoning:
		return # the fishing poses him
	if _kneel == 1 or (_kneel == 2 and not moving):
		return # on his knee, or getting up from it (moving on cuts that short)
	_kneel = 0
	if _blocking and not _using and not _attack and _reacting <= 0.0:
		_update_block_animation(moving)
		return
	if _using or _attack or _reacting > 0.0 or _blocking:
		return # the use / attack / flinch clip plays out; _on_animation_finished takes over
	if _drawing != 0 and not moving:
		return # drawing or sheathing the weapons
	if moving:
		_fidgeting = false
		reset_idle_timer()
	else:
		if _fidgeting:
			return # let the fidget finish; _on_animation_finished returns to idle
		_idle_time += delta
		if _idle_time >= _next_fidget and not _exhausted and _start_fidget():
			return
	if is_dashing():
		return # the dash clip plays out
	if not moving and _dodge_recovering():
		return # landing from the dodge (moving on cuts it short)
	var gait := _gait(true)
	sprite.speed_scale = 1.0
	if moving and _sprinting and not (combat_stance and is_light()):
		if can_play(StringName("sprint_" + facing)):
			gait = "sprint"
		else:
			sprite.speed_scale = sprint_multiplier # worn gear without a run cycle: a faster walk
	if not moving and _exhausted:
		sprite.speed_scale = 2.6 # his chest heaves
	if moving:
		sprite.speed_scale *= _ground_scale # wading through tall grass: shorter, slower steps
	var anim := StringName(gait + "_" + facing) if moving else idle_animation()
	if moving and combat_stance and (not _sprinting or is_light()):
		sprite.speed_scale *= 1.0 + 0.45 * clampf((float(_combat_move(velocity if velocity.length() > 1.0 else facing_vector(facing))["speed"]) - 0.6) / 0.4, 0.0, 1.0) # (his feet keep up)
		anim = _combat_move(velocity if velocity.length() > 1.0 else facing_vector(facing))["anim"]
		gait = String(anim).trim_suffix("_" + String(facing))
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
	# No sprinting on guard: in combat stance Shift raises the shield instead.
	var want := moving and not _using and not _winded and (not combat_stance or is_light()) and _held(&"sprint") and (wading == null or wading.state == Wading.DRY or (Rivers.rules.wade_sprint and not is_swimming()))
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


## A quick burst toward `direction` (zero: where he faces). Not while swinging, knocked
## out or cooling down. True if he dashed.
func dash(direction: Vector2 = Vector2.ZERO) -> bool:
	if boat or mount or is_swimming():
		return false
	if _using or _knocked_out > 0.0 or is_dashing() or _dash_cooldown_left > 0.0 or _guard_broken > 0.0:
		return false
	if _attack: # a dash cuts any attack short, wind-up included (its hits that haven't landed are lost)
		cancel_attack()
	_set_blocking(false) # a dash drops the guard
	_drawing = 0
	_reacting = 0.0
	_dash_dir = direction.normalized() if direction != Vector2.ZERO else facing_vector(facing)
	facing = facing_from(_dash_dir)
	_dash_left = dash_time
	_kneel = 0
	_ghost_left = 0.0
	_fidgeting = false
	reset_idle_timer()
	var anim := StringName("dash_" + facing)
	var dodge := stance_clip(&"dodge")
	sprite.speed_scale = 1.0
	if can_play(dodge) and (combat_stance or not can_play(anim)):
		# The knight's dodge: weapons kept ready; frame 0 is the crouch, so start on the push-off.
		# Its last frames (landing, recovery) play on after the burst unless he moves on.
		sprite.play(dodge)
		sprite.frame = 1
	elif can_play(anim):
		# The clip's first frames are the crouch before the burst: start on the push-off.
		sprite.play(anim)
		sprite.frame = 1
	_kick_dust(8, 0.6)
	_play_sound(&"dash_whoosh")
	dashed.emit(_dash_dir)
	return true


func _end_dash() -> void:
	_dash_left = 0.0
	_dash_cooldown_left = dash_rest()
	velocity = _dash_dir * max_speed * (1.7 if _on_ice else 1.0) # (on ice it carries him on)
	if not _dodge_recovering(): # the dodge lands and recovers on its own frames
		sprite.play(idle_animation())
	_kick_dust(6, 0.5)
	_refresh_held()


## The combat dodge's landing and recovery frames still playing (after the burst).
func _dodge_recovering() -> bool:
	return String(sprite.animation).begins_with(String(stance_clip(&"dodge")).trim_suffix(facing)) and sprite.is_playing()


## An afterimage: the body and worn layers as they are drawn right now, fading where he was.
func _leave_ghost(tint: Color = Color(0.75, 0.85, 1.0, 0.45), seconds: float = 0.25) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var ghost := Node2D.new()
	ghost.name = "Afterimage"
	ghost.position = position
	ghost.modulate = tint
	var pieces := CharacterRig.of(self)
	if pieces:
		var body := pieces.ghost()
		body.position += sprite.position
		ghost.add_child(body)
	LivingArmor.haunt(self, ghost)
	parent.add_child(ghost, true)
	parent.move_child(ghost, get_index()) # behind him when level
	var t := ghost.create_tween()
	t.tween_property(ghost, ^"modulate:a", 0.0, seconds)
	t.tween_callback(ghost.queue_free)


## The sprites of what he wears, over the body, in the order they are drawn.
func worn_layers() -> Array[AnimatedSprite2D]:
	return _layer_sprites()


func _layer_sprites() -> Array[AnimatedSprite2D]:
	var out: Array[AnimatedSprite2D] = []
	for node_path: NodePath in LAYER_NODES.values():
		out.append(get_node(node_path) as AnimatedSprite2D)
	return out


## A puff of dust at his feet (sprint steps, dash take-off).
## A twinkling star and a swirl of golden motes on the shield in his off hand (a special's wind-up).
func _shield_glint() -> void:
	var hand := rig.get_node_or_null(^"HandL") as Node2D
	if hand == null:
		return
	var glint := GlintFx.new()
	hand.add_child(glint)
	glint.position = Vector2(0, -3)
	var p := CPUParticles2D.new()
	p.amount = 14
	p.lifetime = 0.45
	p.one_shot = true
	p.explosiveness = 0.6
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 6.0
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 18.0
	p.gravity = Vector2(0, -20)
	p.color = Color(1.0, 0.86, 0.42)
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.95, 0.7))
	fade.set_color(1, Color(1.0, 0.7, 0.2, 0.0))
	p.color_ramp = fade
	p.z_index = 5
	p.finished.connect(p.queue_free)
	hand.add_child(p)
	p.emitting = true


## A tight, fast spray of bright chips and sparks along `dir` (a heavy shield impact).
func _impact_burst(at: Vector2, dir: Vector2, big: bool = false) -> void:
	var parent := get_parent()
	if parent == null:
		return
	for i in 2: # warm sparks, then pale wood / steel chips
		var p := CPUParticles2D.new()
		p.z_index = 2
		p.one_shot = true
		p.explosiveness = 1.0
		p.amount = (10 if i == 0 else 7) * (2 if big else 1)
		p.lifetime = 0.28 if i == 0 else 0.4
		p.direction = dir
		p.spread = 28.0 if i == 0 else 45.0
		p.initial_velocity_min = 70.0 if i == 0 else 40.0
		p.initial_velocity_max = 130.0 if i == 0 else 80.0
		p.damping_min = 220.0
		p.damping_max = 320.0
		p.gravity = Vector2(0, 160.0 if i == 1 else 0.0)
		p.scale_amount_min = 1.0
		p.scale_amount_max = 2.0 if i == 1 else 1.0
		p.color = Color(1.0, 0.86, 0.5) if i == 0 else Color(0.82, 0.78, 0.7)
		var fade := Gradient.new()
		fade.set_color(0, p.color)
		fade.set_color(1, Color(p.color, 0.0))
		p.color_ramp = fade
		p.finished.connect(p.queue_free)
		parent.add_child(p)
		p.global_position = at
		p.emitting = true


## Sliding on the ice against his will, or without one: scraped ice flies, and it can be heard.
func _skid(input: Vector2, delta: float) -> void:
	_skid_left -= delta
	if not _on_ice or is_dashing() or velocity.length() < 45.0 or (input != Vector2.ZERO and velocity.normalized().dot(input) > 0.5):
		_skidding = false
		return
	reset_idle_timer() # no scratching his head on the way
	if _skid_left <= 0.0:
		if not _skidding:
			_play_sound(&"ice_skid")
		_skidding = true
		_skid_left = 0.11
		_kick_dust(3, 0.35)


func _kick_dust(amount: int, lifetime: float) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var p := CPUParticles2D.new()
	p.position = position + Vector2(0, -1 - _raised)
	p.z_index = 1 if _raised > 0.0 else 0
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
	p.color = Color(0.86, 0.93, 1.0, 0.8) if _on_ice else Color(0.62, 0.53, 0.40, 0.55)
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	p.finished.connect(p.queue_free)
	parent.add_child(p)
	p.emitting = true


func _play_sound(set_name: StringName) -> void:
	Sfx.play(self, set_name, global_position, 0.0, 1.0, 700.0)


## He scratches his head, if he stands about with nothing in his way.
func wonder() -> void:
	_idle_time = maxf(_idle_time, 0.5)
	_next_fidget = 0.0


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
	if _kneel == 2: # up again
		_kneel = 0
		sprite.speed_scale = 1.0
		sprite.play(idle_animation())
		return
	if _attack:
		_finish_attack()
		return
	if _drawing != 0:
		_drawing = 0
		_refresh_held()
		sprite.play(idle_animation())
		return
	if _blocking:
		if _plays(&"raise") or _plays(&"hit_light") or _plays(&"hit_heavy"):
			sprite.play(stance_clip(&"hold")) # _update_block_animation keeps it after this
		return
	if _plays(&"dodge"):
		sprite.play(idle_animation())
		return
	if _reacting > 0.0:
		_reacting = 0.0
		sprite.play(idle_animation())
		return
	if _using:
		_using = null
		sprite.speed_scale = 1.0
		# Holding the button keeps working (re-aimed at the mouse each swing).
		if _held(&"attack") and use_held_item():
			return
		sprite.play(idle_animation())
	elif _fidgeting:
		_fidgeting = false
		sprite.play(idle_animation())


func _on_frame_changed() -> void:
	if _drawing != 0:
		_refresh_held() # the sword changes hands at draw_grip_frame
	if _attack:
		_attack_frame(sprite.frame)
		return
	if _using == null:
		return
	var anim := String(sprite.animation)
	var use_anim := anim.trim_suffix("_" + String(facing))
	if sprite.frame == int(use_impact_frames.get(StringName(use_anim), -1)):
		last_swing_hits = strike(_using)
		if on_boards: # nothing down there is in reach, only the boards he stands on
			var fort := get_tree().get_first_node_in_group(&"fort") as Fort
			if fort and _using.tool == &"axe":
				fort.strike(global_position + facing_vector(facing) * Fort.CELL)
			return
		tool_used.emit(_using, front_point())
		swept.emit(_using, global_position + Vector2(0, -4), (front_point() - global_position).normalized(),
			_using.sweep_reach, _using.sweep_arc, _using.element)


## How fast the ground here lets him walk: tall grass (group tall_grass) slows him; 1 elsewhere.
func _ground_speed_scale() -> float:
	return _footing() * (wading.soaking.speed_scale() if wading else 1.0) * (chill_speed if _chill > 0.0 else 1.0) * (1.0 + boons.modifier(&"speed"))


func _footing() -> float:
	if on_boards:
		return 1.0
	if wading and wading.state != Wading.DRY:
		return wading.speed_scale()
	if TownField.now and TownField.now.speed_scale_at(global_position) < 1.0:
		return TownField.WADE
	if _grass == null or not is_instance_valid(_grass):
		_grass = get_tree().get_first_node_in_group(&"tall_grass")
		if _grass == null:
			return 1.0
	return float(_grass.call(&"speed_scale_at", global_position))


## One tile step in a facing (&"south_east" -> (1, 1)).
static func facing_step(f: StringName) -> Vector2i:
	var v := facing_vector(f)
	return Vector2i(roundi(v.x), roundi(v.y))


## Unit vector of a facing (&"south_east" -> (0.71, 0.71)).
static func facing_vector(f: StringName) -> Vector2:
	return Vector2.RIGHT.rotated(FACINGS.find(f) * PI / 4.0)


## A wall or furniture stands where he was saved (the town was laid out anew).
func _in_something() -> bool:
	var home := get_tree().get_first_node_in_group(&"home") as Home
	return home != null and home.is_solid(current_cell())


## He walks to a place near by himself, whatever the keys say; if something is in his way he stands there after a moment.
func lead_to(at: Vector2) -> void:
	led = at
	_led_left = 1.6


func _go_where_led(delta: float) -> Vector2:
	_led_left -= delta
	var to := led - global_position
	if to.length() < 1.5 or _led_left <= 0.0 or _knocked_out > 0.0:
		if _knocked_out <= 0.0:
			global_position = led
			velocity = Vector2.ZERO
			if to.length() >= 6.0:
				reset_physics_interpolation()
				snap_camera()
		led = Vector2.INF
		return Vector2.ZERO
	return to.normalized() * clampf(to.length() / 14.0, 0.3, 1.0)


## Shut in on every side by something solid (a loaded place where a house, a tree or a bench stands by now)?
func is_stuck() -> bool:
	if on_boards or boat or mount or is_resting() or is_knocked_out():
		return false
	for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		if not test_move(global_transform, way * 4.0):
			return false
	return true


## Room for his feet at `at`: nothing solid there, on dry land, and he could walk off to at least two sides.
func has_room(at: Vector2) -> bool:
	var tile := Home.tile_at(at)
	var home := get_tree().get_first_node_in_group(&"home") as Home
	var fort := get_tree().get_first_node_in_group(&"fort") as Fort
	if (home and home.is_solid(tile)) or (fort and fort.is_taken(Fort.cell_at(at))) or (wading and wading.depth_at(at) != Wading.DRY):
		return false
	var there := Transform2D(0.0, at)
	var ways := 0
	for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		ways += 0 if test_move(there, way * 12.0) else 1
	return ways >= 2


## Puts him on the free ground nearest to `near` (`near` itself, if there is room).
func step_free(near: Vector2) -> void:
	for ring in 24:
		var n := maxi(ring * 6, 1)
		for i in n:
			var at := (near + Vector2.DOWN.rotated(TAU * i / n) * ring * 8.0).round()
			if has_room(at):
				global_position = at
				velocity = Vector2.ZERO
				reset_physics_interpolation()
				snap_camera()
				return


## He pushes against what he is shut in by: after a moment he gets out.
func _get_unstuck(pushing: bool, delta: float) -> void:
	_stuck = _stuck + delta if pushing and get_slide_collision_count() > 0 and get_position_delta().length() < 0.3 and is_stuck() else 0.0
	if _stuck > 0.6:
		_stuck = 0.0
		step_free(global_position)


# ---------------------------------------------------------------- saving (SaveGame)


func save_state() -> Dictionary:
	var charges: Array[int] = []
	for i in potions.size():
		charges.append(potion_charges(i))
	return {"figurines": figurines.save_state(), "position": rest._from if is_resting() else global_position, "on_boards": on_boards, "facing": facing, "health": health, "stamina": stamina, "mana": mana, "shield": shield,
		"soaked": [wading.soaking.amount, wading.soaking.line] if wading else [0.0, 0.0], "meal": [meal.resource_path if meal else "", meal_left], "song": [song, song_left], "potions": charges, "inventory": inventory.save_state(), "equipment": equipment.save_state(), "saddlebags": saddlebags.save_state() if saddlebags else {}}


func load_state(state: Dictionary) -> void:
	if mount:
		mount._ground(self)
		mount.set_down()
	set_combat_stance(false, false)
	figurines.load_state(state.get("figurines", {}))
	inventory.load_state(state.get("inventory", {}))
	if not (state.get("saddlebags", {}) as Dictionary).is_empty():
		bags().load_state(state["saddlebags"])
	equipment.load_state(state.get("equipment", {}))
	var heard: Array = state.get("song", [&"", 0.0])
	hear_song(heard[0], float(heard[1]))
	var ate: Array = state.get("meal", ["", 0.0])
	set_meal(SaveGame.resource(String(ate[0])) as ItemData if ate[0] != "" else null, float(ate[1]) if ate[0] != "" else 0.0)
	var charges: Array = state.get("potions", [])
	for i in mini(charges.size(), potions.size()):
		_potion_charges[i] = clampi(int(charges[i]), 0, potions[i].max_charges)
	health = clampf(float(state.get("health", max_health)), 1.0, max_health)
	stamina = clampf(float(state.get("stamina", max_stamina)), 0.0, max_stamina)
	mana = clampf(float(state.get("mana", max_mana)), 0.0, max_mana)
	restore_shield()
	shield = clampf(float(state.get("shield", shield_max())), 1.0, shield_max())
	facing = state.get("facing", &"south")
	leave_boards()
	global_position = state.get("position", global_position)
	var fort := get_tree().get_first_node_in_group(&"fort") as Fort
	if fort and bool(state.get("on_boards", false)) and fort.height_at(global_position) >= 0.0:
		enter_boards(maxf(fort.height_at(global_position), 0.5))
	elif _in_something():
		global_position = respawn_point
	elif fort and fort.is_taken(current_cell()) and fort.kind_at(Fort.cell_at(global_position)) != &"gate":
		global_position = respawn_point # a wall stands there now
	if wading:
		wading.soaking.amount = float(state.get("soaked", [0.0, 0.0])[0])
		wading.soaking.line = float(state.get("soaked", [0.0, 0.0])[1])
	velocity = Vector2.ZERO
	reset_physics_interpolation()
	snap_camera()
	_invulnerable = 2.0 # a moment to look round
	sprite.play(idle_animation())
	_refresh_held()
	vitals_changed.emit()
	potions_changed.emit(false)
