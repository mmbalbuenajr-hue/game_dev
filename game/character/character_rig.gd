class_name CharacterRig
extends Node
## The character put together out of pieces on one shared skeleton, while he moves (docs/character.md).
## His body and every gear that is made this way (ItemData.suit) is a set: a folder of pictures, one for each piece and side
## (assets/art/rig/<set>/<view>/<piece>.png), and data/rig/<set>.json: where each hangs on its joint. data/rig/<set>_fit.json (RigBench, F10)
## moves, turns and sizes them after that. A slot's gear takes the place of the body's pieces it covers (SLOTS), so sets mix freely. No piece
## knows any clip: CharacterMoves has the poses, this node turns the pieces to the bones.
## Body and limbs are drawn on a picture six times as fine as the world and brought down to its px with an outline
## (rig_stage.gdshader), so they turn smoothly and still have the townsfolk's pixels; heads and helms are pictures in the world's px, only ever
## moved by whole ones. The ChestLayer and HeadLayer show that picture, so whatever is done to those layers (wet, sitting, riding,
## reflections) goes on working. SkeletonRig reads the joints from here too: hands, sword and sparks go along.
## Every hunter is put together like this, and every one of the townsfolk (meta &"figure" = his set, town_<who>: tools/make_rig_townsfolk.py).
## CharacterRig.dress(player) puts on what he wears; of(player) = it, or null. CharacterRig.picture(player) = another one of him that only stands
## there, for a screen.

const INNER := 6.0 ## px of the inner picture for one of the world
const OUTER := 1.0
const FRAME := 72 ## px of the world, wide and high
const ORIGIN := Vector2(36, 48) ## his feet in it
## Clips that breathe in their own time, not the picture's: seconds for one round.
const SLOW := {"idle": 3.8, "combat_idle": 2.4, "block_hold": 2.6}
const BLEND := 0.09 ## s: from one move into the next
const VIEW := {"south": "south", "south_east": "south_east", "east": "east", "north_east": "north_east", "north": "north",
	"north_west": "north_east", "west": "east", "south_west": "south_east"}
## His own body: what a slot shows with nothing on it, or with gear that has no pieces.
const BODY := "knight_body"
const FAR := {"south_east": "l", "east": "l", "north_east": "l", "north_west": "r", "west": "r", "south_west": "r"}
## Clips in which he turns so far that his upper body is seen from the next side over: his shoulders decide which.
const TURNS := ["crescent_slash"]
const ROUND := ["south", "south_east", "east", "north_east", "north", "north_west", "west", "south_west"] ## each a quarter-half to his left
const M := preload("res://game/character/character_moves.gd")
## What each slot's gear brings.
const SLOTS := {ItemData.Slot.HEAD: ["helm"], ItemData.Slot.CHEST: ["torso", "plate_r", "plate_l", "upper_r", "upper_l", "fore_r", "fore_l"],
	ItemData.Slot.LEGS: ["tabard", "thigh_r", "thigh_l", "shin_r", "shin_l", "boot_r", "boot_l"]}
const LIMBS := {"r": [M.SHOULDER_R, M.ELBOW_R, M.HAND_R, M.HIP_R, M.KNEE_R, M.FOOT_R, M.TOE_R],
	"l": [M.SHOULDER_L, M.ELBOW_L, M.HAND_L, M.HIP_L, M.KNEE_L, M.FOOT_L, M.TOE_L]}
## Where his ears are from his chin (the halo hangs on them), by view.
const EARS := {"south": Vector2(0, -5.6), "south_east": Vector2(-1.6, -6.4), "east": Vector2(-2.1, -5.4), "north_east": Vector2(0.4, -4.8), "north": Vector2(0, -4.8)}

var player: Player
var quiet: bool = false ## only a picture of him: his layers and his rig don't know of it
var worn: Dictionary = {} ## slot -> set
## Somebody poses him (FieldHand): [clip, frame, the next frame, how far on the way to it 0..1, px he is off the ground]. Empty: his own clip.
var posed: Array = []
## How he holds what he has in his hands while he stands, walks or runs (GRIPS; &"": his arms swing). SkeletonRig and Townsman set it.
var grip: StringName = &"":
	set(value):
		if value != grip:
			if value != &"":
				_grip_was = value
			grip = value
var _grip_was: StringName = &""
var _gripped: float = 0.0 ## 0..1: how far his arms have gone there
var folk: bool = false ## one of the townsfolk: drawn less often while he only stands, and not at all out of sight
var _rested: float = 0.0
## The joints as SkeletonRig wants them (data.names), px from his feet; and the tool in his hand (SkeletonFrames.held_pose).
var joints := PackedVector2Array()
## For RigBench: a clip and facing to show instead of his own, and how fast.
var show_clip: String = ""
var show_facing: String = "south"
var show_speed: float = 1.0
var _books: Dictionary = {} # set -> its json
var _fits: Dictionary = {}
var _cuts: Dictionary = {} # view -> piece -> _cut()
static var _other: Dictionary = {} # plate_r -> plate_l and back: what is on the other side of a mirrored picture
var _lowered: Dictionary = {} # pieces drawn on the helm's half
var _of: Dictionary = {} # piece -> the set it is from
var _pieces: Dictionary = {} # piece -> Sprite2D
var _pictures: Dictionary = {} # view/piece -> Texture2D
var _inner: SubViewport
var _outer: SubViewport
var _under: Node2D
var _bones: Array = [] # [from, to, thick] of the cloth
var _frames: Array[SpriteFrames] = [] # body, helm
var _t: float = 0.0
var _clip: String = ""
var _pose := PackedVector3Array()
var _from := PackedVector3Array()
var _blend: float = 0.0
var _at := PackedVector2Array() # the joints on the screen, px from his feet
var _look := ShaderMaterial.new()
var _skirt := Vector2.ZERO
var _was := Vector2.INF


static func of(who: Player) -> CharacterRig:
	return who.get_node_or_null(^"CharacterRig") as CharacterRig


## What he wears, slot by slot: the gear's pieces, or his own.
static func sets_of(who: Player) -> Dictionary:
	var out := {}
	for slot: ItemData.Slot in SLOTS:
		if who.has_meta(&"figure"):
			out[slot] = String(who.get_meta(&"figure"))
			continue
		var item := who.equipment.get_item(slot)
		out[slot] = item.suit if item and item.suit != "" else BODY
	return out


static func dress(who: Player) -> void:
	if not who.modular:
		return
	var on := of(who)
	if on == null:
		on = CharacterRig.new()
		on.name = "CharacterRig"
		on.player = who
		on.worn = sets_of(who)
		on.folk = who.has_meta(&"figure")
		who.add_child(on)
	on.worn = sets_of(who)
	on._choose()
	on._take_layers()
	RigCape.dress(who, on)


## Him standing, for a screen (InventoryScreen): its picture() is his front, breathing. Free it with the screen.
static func still(who: Player) -> CharacterRig:
	var on := CharacterRig.new()
	on.name = "StillRig"
	on.player = who
	on.quiet = true
	on.show_clip = "idle"
	on.show_facing = "south"
	on.worn = sets_of(who)
	return on


## Body, helm: what is shown now.
func pictures() -> Array[Texture2D]:
	return [_frames[0].get_frame_texture(&"idle_south", 0), _frames[1].get_frame_texture(&"idle_south", 0)]


func _ready() -> void:
	process_priority = 1 # after his clip has moved on
	_t = randf() * 4.0
	_inner = _stage(Vector2i(FRAME, FRAME * 2) * int(INNER))
	_outer = _stage(Vector2i(FRAME, FRAME * 2) * int(OUTER))
	_inner.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	_outer.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	_under = Node2D.new()
	_under.draw.connect(_draw_cloth)
	_inner.add_child(_under)
	for slot: ItemData.Slot in SLOTS:
		for piece: String in SLOTS[slot]:
			var s := Sprite2D.new()
			s.name = piece
			s.centered = false
			_inner.add_child(s)
			_pieces[piece] = s
	var down := Sprite2D.new()
	down.texture = _inner.get_texture()
	down.centered = false
	down.scale = Vector2.ONE * OUTER / INNER
	_look.shader = preload("res://game/character/rig_stage.gdshader")
	down.material = _look
	_outer.add_child(down)
	for i in 2:
		var part := AtlasTexture.new()
		part.atlas = _outer.get_texture()
		part.region = Rect2(0, i * FRAME * OUTER, FRAME * OUTER, FRAME * OUTER)
		var f := SpriteFrames.new()
		f.remove_animation(&"default")
		for clip in (load(Player.NOBODY) as SpriteFrames).get_animation_names(): # (the sprite may still have its first frames)
			if folk and WeaponMoves.knows(SkeletonRig.trunk_of(clip)):
				continue # (they have a sword at most)
			f.add_animation(clip)
			f.add_frame(clip, part)
		f.set_meta(&"fine", OUTER)
		f.set_meta(&"live", true)
		_frames.append(f)
	_choose()
	if not quiet:
		pose_now(0.0)


func _stage(size: Vector2i) -> SubViewport:
	var v := SubViewport.new()
	v.size = size
	v.transparent_bg = true
	v.disable_3d = true
	v.gui_disable_input = true
	v.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	return v


func _book(set_: String) -> Dictionary:
	if not _books.has(set_):
		_books[set_] = JSON.parse_string(FileAccess.get_file_as_string("res://data/rig/%s.json" % set_))
		load_fit(set_)
	return _books[set_]


## Where a set's fit is kept (an exported game can't write to its own files: user://, which is looked at first).
static func fit_path(set_: String, to_write: bool = false) -> String:
	var own := "user://rig/%s_fit.json" % set_
	if not OS.has_feature("editor") and (to_write or FileAccess.file_exists(own)):
		return own
	return "res://data/rig/%s_fit.json" % set_


func load_fit(set_: String) -> void:
	var path := fit_path(set_)
	_fits[set_] = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else {}


## Which set every piece is from.
func _choose() -> void:
	_of.clear()
	_cuts.clear()
	if _other.is_empty():
		for slot: ItemData.Slot in SLOTS:
			for piece: String in SLOTS[slot]:
				if piece[-2] == "_":
					_other[piece] = piece.left(-1) + ("l" if piece[-1] == "r" else "r")
	for slot: ItemData.Slot in SLOTS:
		var set_: String = worn[slot]
		for piece: String in SLOTS[slot]:
			if _book(set_)["views"]["south"].has(piece):
				_of[piece] = set_
	for half: Array in [["body", ItemData.Slot.CHEST], ["head", ItemData.Slot.HEAD]]:
		var book := _book(worn[half[1]])
		_look.set_shader_parameter("ink_" + String(half[0]), Color(String(book["ink"])))
		_look.set_shader_parameter("crisp_" + String(half[0]), float(book["crisp"]))


## Body and legs on the ChestLayer, the helm on the HeadLayer (a cape goes between them); the LegsLayer has nothing to show.
func _take_layers() -> void:
	var legs := player.get_node(^"LegsLayer") as AnimatedSprite2D
	legs.visible = false
	var i := 0
	for path: NodePath in [^"ChestLayer", ^"HeadLayer"]:
		var layer := player.get_node(path) as AnimatedSprite2D
		layer.sprite_frames = _frames[i]
		layer.visible = true
		Player.fit_layer(layer)
		i += 1
	player.rig.source = self
	player.rig.refresh()


func _exit_tree() -> void:
	if player and player.rig and player.rig.source == self:
		player.rig.source = null


func _process(delta: float) -> void:
	var on := quiet or player.is_visible_in_tree()
	if on and folk:
		_rested += delta
		var calm := posed.is_empty() and _blend <= 0.0 and String(player.sprite.animation).begins_with("idle")
		on = _in_view() and _rested >= (0.08 if calm else 1.0 / Graphics.poses()) # (breathing is slow, and nobody sees more than 30 steps of a walk a second)
		if on:
			delta = _rested
			_rested = 0.0
			_inner.render_target_update_mode = SubViewport.UPDATE_ONCE
			_outer.render_target_update_mode = SubViewport.UPDATE_ONCE
			pose_now(delta)
		elif _inner.render_target_update_mode == SubViewport.UPDATE_ALWAYS: # (it began so: those out of sight were painted for nobody)
			_inner.render_target_update_mode = SubViewport.UPDATE_DISABLED
			_outer.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	var mode := SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if _inner.render_target_update_mode != mode:
		_inner.render_target_update_mode = mode
		_outer.render_target_update_mode = mode
	if on:
		pose_now(delta)


func _in_view() -> bool:
	var at := player.get_global_transform_with_canvas().origin
	return Rect2(Vector2.ZERO, player.get_viewport_rect().size).grow(90.0).has_point(at)


## How far into his clip he is, in frames.
func _moment(clip: String) -> float:
	if show_clip != "" and not (quiet or ((SLOW.has(clip) or WeaponMoves.stands(clip)) and show_speed == 1.0)):
		return _t * show_speed * 10.0
	if SLOW.has(clip) or WeaponMoves.stands(clip):
		return _t / float(SLOW.get(clip, 2.5)) * M.length(clip)
	return player.sprite.frame + player.sprite.frame_progress


## Clips in which he turns once right round: from which frame to which, and which way (1: to his left, as a cut from the right carries him).
const SPIN := {"whirl_cut": [1.8, 6.2, 1], "shield_whirl": [1.6, 5.2, 1]}
## His clip with the way he is turned in it (SkeletonRig asks).
var shown: StringName:
	get:
		var facing := SkeletonRig.facing_of(String(player.sprite.animation))
		var clip := String(player.sprite.animation).trim_suffix("_" + facing)
		return StringName(clip + "_" + spun(clip, facing, player.sprite.frame + player.sprite.frame_progress)) if SPIN.has(clip) or not WeaponMoves.spin(clip).is_empty() else player.sprite.animation


## The clip's name with the side he shows at this moment of it.
static func spun(clip: String, facing: String, moment: float) -> String:
	var s: Array = SPIN.get(clip, WeaponMoves.spin(clip))
	if s.is_empty():
		return facing
	var step := roundi(clampf((moment - float(s[0])) / (float(s[1]) - float(s[0])), 0.0, 1.0) * 8.0) * int(s[2])
	return Player.FACINGS[posmod(Player.FACINGS.find(StringName(facing)) - step, 8)]


func pose_now(delta: float) -> void:
	_t += delta
	var facing := SkeletonRig.facing_of(String(player.sprite.animation))
	var clip := String(player.sprite.animation).trim_suffix("_" + facing)
	facing = spun(clip, facing, player.sprite.frame + player.sprite.frame_progress)
	if show_clip != "":
		clip = show_clip
		facing = show_facing
	if not posed.is_empty():
		clip = posed[0]
	if clip != _clip:
		_ways_from = _ways.duplicate()
		_from = _pose
		_blend = 1.0 if _pose.size() > 0 else 0.0
		_clip = clip
	_blend = maxf(_blend - delta / BLEND, 0.0)
	if posed.is_empty():
		_pose = M.pose(clip, _moment(clip))
	else: # from one stroke's frame into the next, whichever that is
		_pose = M.pose(clip, float(posed[1]))
		var next := M.pose(clip, float(posed[2]))
		for i in _pose.size():
			_pose[i] = _pose[i].lerp(next[i], float(posed[3]))
	if _blend > 0.0:
		for i in _pose.size():
			_pose[i] = _pose[i].lerp(_from[i], smoothstep(0.0, 1.0, _blend))
	_ways = []
	if M.has_way(clip):
		var at := _moment(clip)
		for side in 2:
			var w := M.way(clip, at, side == 1)
			if _blend > 0.0 and _ways_from.size() == 2:
				var was: Vector3 = _ways_from[side]
				w = w.lerp(was, smoothstep(0.0, 1.0, _blend)).normalized() if was.dot(w) > -0.9 else w
			_ways.append(w)
	var loose := posed.is_empty() and clip in LOOSE
	_gripped = move_toward(_gripped, 1.0 if grip != &"" and loose else 0.0, delta / 0.14) if loose else 0.0
	if _gripped > 0.0:
		_take_hold(GRIPS[_grip_was], smoothstep(0.0, 1.0, _gripped))
	_hang(facing, delta)
	_tell(facing)


# ------------------------------------------------------------------ his hands

## Clips in which his arms are free to hold something.
const LOOSE := ["idle", "walk", "sprint", "fidget_scratch"]
## Where his hands are for it: [right, left], from the middle of his hips (x to his right, y ahead, z up; 1 = 30 px), null: that arm swings on.
const GRIPS := {
	&"trail": [Vector3(0.2, 0.05, 0.05), null], # a long tool carried at his side, held in the middle
	&"raise": [Vector3(0.2, 0.13, 0.15), null], # a torch, a lantern
	&"cup": [Vector3(0.1, 0.16, 0.13), null], # a mug
	&"arms": [Vector3(0.15, 0.14, 0.09), Vector3(-0.15, 0.14, 0.09)], # before his belly
	&"push": [Vector3(0.12, 0.16, 0.06), Vector3(-0.12, 0.16, 0.06)], # the handles of a cart
}


## Both bones of an arm to where the hand should be, the elbow down and out.
func _take_hold(hands: Array, much: float) -> void:
	for side in 2:
		if hands[side] == null:
			continue
		var s: int = M.SHOULDER_R if side == 0 else M.SHOULDER_L
		var upper := _pose[s].distance_to(_pose[s + 1])
		var fore := _pose[s + 1].distance_to(_pose[s + 2])
		var to := _pose[s + 2].lerp(_pose[M.PELVIS] + (hands[side] as Vector3), much) - _pose[s]
		var far := clampf(to.length(), 0.05, (upper + fore) * 0.995)
		var way := to.normalized()
		var out := Vector3(0.45 if side == 0 else -0.45, -0.5, -0.8)
		out = (out - way * out.dot(way)).normalized()
		var along := (upper * upper - fore * fore + far * far) / (2.0 * far)
		_pose[s + 1] = _pose[s] + way * along + out * sqrt(maxf(upper * upper - along * along, 0.0))
		_pose[s + 2] = _pose[s] + way * far


var _ways: Array = [] # where his weapons point now (right, left), or []
var _ways_from: Array = []


func has_way() -> bool:
	return not _ways.is_empty()


## Where the weapon in his right (or left) hand points now: x to his right, y ahead, z up.
func weapon_way(left: bool = false) -> Vector3:
	return _ways[1 if left else 0]


## Him with a weapon `long` px from the hand to its point, seen from `facing`: Vector3(angle on the screen, 1 if it is beyond him, how long it looks).
func wielded(facing: String, left: bool, long: float) -> Vector3:
	var w := weapon_way(left)
	var look: Vector2 = M.FACINGS[facing]
	var v := M.seen(w, look) - M.FEET
	var hand := _pose[M.HAND_L if left else M.HAND_R]
	var deep := M.near(hand + w * long / M.ACROSS * 0.45, look) - M.near(_pose[M.PELVIS].lerp(_pose[M.NECK], 0.5), look)
	return Vector3(rad_to_deg(v.angle()), 1.0 if deep < -0.8 else 0.0, clampf(v.length() / 28.5, 0.3, 1.08))


## The same for what sits on his fist: it points where the forearm does.
func fist(facing: String, left: bool) -> Vector3:
	var look: Vector2 = M.FACINGS[facing]
	var hand := _pose[M.HAND_L if left else M.HAND_R]
	var w := (hand - _pose[M.ELBOW_L if left else M.ELBOW_R]).normalized()
	var v := M.seen(w, look) - M.FEET
	var deep := M.near(hand, look) - M.near(_pose[M.PELVIS].lerp(_pose[M.NECK], 0.5), look)
	return Vector3(rad_to_deg(v.angle()), 1.0 if deep < -0.8 else 0.0, clampf(v.length() / 28.5, 0.55, 1.0))


## A bow in his left hand: its picture's x (where it aims) and y (down) on the screen, how deep it is, and whether he has the string (0..1).
func bow_way(facing: String) -> Array:
	var look: Vector2 = M.FACINGS[facing]
	var w := weapon_way(true)
	var flat := Vector3(w.x, w.y, 0.0).normalized()
	var up := Vector3(0, 0, 1).cross(flat).normalized() * -0.42 # leaning a little to his right
	up = (Vector3(0, 0, 1) * Vector2(w.x, w.y).length() - flat * w.z + up).normalized()
	var x := (M.seen(w, look) - M.FEET) / M.ACROSS
	var y := (M.seen(up, look) - M.FEET) / -28.0
	if absf(x.cross(y)) < 0.6: # from before and behind one would only see its edge
		x.x += (0.6 - absf(x.cross(y))) * (1.0 if not look.y < 0.0 else -1.0)
	var deep := M.near(_pose[M.HAND_L] + w * 0.08, look) - M.near(_pose[M.PELVIS].lerp(_pose[M.NECK], 0.5), look)
	return [x, y, deep < -0.8, smoothstep(0.3, 0.85, weapon_way().z)]


## Something long in his hand that points `way` (x to his right, y ahead, z up): Vector3(angle on the screen, 1 if it is beyond him, how long it looks).
func points(facing: String, way: Vector3) -> Vector3:
	var v := M.seen(way, M.FACINGS[facing]) - M.FEET
	v /= M.ACROSS
	return Vector3(rad_to_deg(v.angle()), 1.0 if beyond(facing) else 0.0, clampf(v.length(), 0.4, 1.0))


## Is his right hand on the far side of him?
func beyond(facing: String) -> bool:
	return not _pose.is_empty() and M.near(_pose[M.HAND_R] - _pose[M.PELVIS], M.FACINGS[facing]) < -0.6


## Where a point of him (as in GRIPS) is on the screen, px from his feet.
func spot(facing: String, at: Vector3) -> Vector2:
	return M.seen(_pose[M.PELVIS] + at, M.FACINGS[facing]) if not _pose.is_empty() else Vector2(0, -8)


# ------------------------------------------------------------------ the pieces

## The joints on the screen. Neck and hips go by whole px (his feet are in the middle of one): what is painted on him keeps its px while he breathes.
func _joints(look: Vector2) -> PackedVector2Array:
	var at := PackedVector2Array()
	for p in _pose:
		at.append(M.seen(p, look))
	var up := Vector2(roundf(at[M.NECK].x + 0.5) - 0.5, roundf(at[M.NECK].y + 0.1) + 0.2) - at[M.NECK]
	var low := Vector2(up.x, roundf(at[M.PELVIS].y) + 0.1 - at[M.PELVIS].y)
	for i: int in [M.NECK, M.HEAD, M.SHOULDER_R, M.ELBOW_R, M.HAND_R, M.SHOULDER_L, M.ELBOW_L, M.HAND_L]:
		at[i] += up
	for i: int in [M.PELVIS, M.HIP_R, M.HIP_L]:
		at[i] += low
	if folk: # stout or lean, tall or short: the same moves on longer or shorter bones
		var book := _book(worn[ItemData.Slot.CHEST])
		var broad := float(book.get("broad", 1.0))
		var tall := float(book.get("tall", 0))
		for i in at.size():
			at[i].x = at[M.NECK].x + (at[i].x - at[M.NECK].x) * (broad if i != M.HEAD else 1.0)
			at[i].y -= tall * (0.0 if i in [M.FOOT_R, M.FOOT_L, M.TOE_R, M.TOE_L] else 0.5 if i in [M.KNEE_R, M.KNEE_L] else 1.0)
	if not posed.is_empty() and float(posed[4]) != 0.0:
		for i in at.size():
			at[i].y += roundf(float(posed[4]))
	return at


func _hang(facing: String, delta: float) -> void:
	var look: Vector2 = M.FACINGS[facing]
	var view: String = VIEW[facing]
	var mirror := facing.ends_with("west")
	_at = _joints(look)
	var at := _at
	var far: String = FAR.get(facing, "")
	var upper := _turned(facing)
	var view_up: String = VIEW[upper]
	var mirror_up := upper.ends_with("west")
	var far_up: String = FAR.get(upper, "")
	_bones.clear()
	var arms := Color(String(_book(worn[ItemData.Slot.CHEST])["cloth"][0]))
	var legs := Color(String(_book(worn[ItemData.Slot.LEGS])["cloth"][1]))
	var middle := M.near((_pose[M.PELVIS] + _pose[M.NECK]) / 2.0, look)
	for s: String in LIMBS:
		var l: Array = LIMBS[s]
		var lit := 1.0 if s != far else (0.64 if view == "east" else 0.84)
		# what is nearer is drawn later: 0 the torso, the legs always under the skirt and the torso
		var leg := -30 + int(clampf((M.near(_pose[l[4]], look) + M.near(_pose[l[5]], look)) / 2.0 - middle, -4.0, 4.0) * 2.0)
		_put(view, "boot_" + s, mirror, at[l[5]], _boot_turn(l, look), leg, lit)
		_put(view, "shin_" + s, mirror, at[l[4]], at[l[5]] - at[l[4]], leg, lit)
		_put(view, "thigh_" + s, mirror, at[l[3]] + Vector2(0, -0.6), at[l[4]] - at[l[3]] + Vector2(0, 0.6), leg + 1, lit)
		var arm := M.near((_pose[l[1]] + _pose[l[2]]) / 2.0, look) - middle
		var order := 10 if arm > -0.6 else -12
		if s == far_up:
			order = 10 if arm > 2.2 else -12
		elif far_up != "":
			order = 10
		var up := at[l[1]] - at[l[0]]
		var over := FRAME * INNER if view_up.begins_with("north") else 0.0 # seen from behind his cape hangs under arms and shoulders
		# an arm raised on the near side goes before the helm: onto its picture
		var above := FRAME * INNER if order > 0 and at[l[2]].y < at[l[0]].y - 2.0 else 0.0
		if above > 0.0:
			order = 44
		elif over > 0.0:
			above = over
			order += 10
		lit = 1.0 if s != far_up else (0.64 if view_up == "east" else 0.84)
		_put(view_up, "upper_" + s, mirror_up, at[l[0]], up, order, lit, above)
		_put(view_up, "fore_" + s, mirror_up, at[l[1]], at[l[2]] - at[l[1]], order + 1, lit, above)
		_put(view_up, "plate_" + s, mirror_up, at[l[0]], Vector2(0, 3) + up * 0.35, 14 if s != far_up else -10, lit, over)
		_bones.append([at[l[0]], at[l[1]], at[l[2]], 1.9, arms])
		_bones.append([at[l[3]], at[l[4]], at[l[5]], 2.1, legs])
	_put(view_up, "torso", mirror_up, at[M.NECK] + Vector2(0, -0.4), at[M.PELVIS] - at[M.NECK] + Vector2(0, 0.4), 0, 1.0)
	_bones.append([at[M.NECK] + Vector2(0, 1), (at[M.NECK] + at[M.PELVIS]) / 2.0, at[M.PELVIS], 5.0, arms])
	# the cloth before his legs hangs down, is pushed by the knees and comes along late
	var knees := (at[M.KNEE_R] + at[M.KNEE_L]) / 2.0 - at[M.PELVIS]
	var go := Vector2.ZERO
	if _was != Vector2.INF and delta > 0.0:
		go = ((player.drawn_ground() - _was) / delta).limit_length(200.0) # (where he is drawn: his physics position stands still between two steps)
	_was = player.drawn_ground()
	_skirt = _skirt.lerp(Vector2(-go.x * 0.012 + knees.x * 0.4, -absf(go.x) * 0.006), 1.0 - exp(-delta * 9.0))
	_put(view, "tabard", mirror, at[M.PELVIS] + Vector2(0, -0.4), Vector2(0, 5.4) + _skirt, -8, 1.0)
	_sit(view, mirror, _chin(mirror, at, look))
	_under.queue_redraw()


## Where a cape hangs from him, px from his feet: it moves exactly as his torso does.
func neck() -> Vector2:
	return _at[M.NECK] if not _at.is_empty() else Vector2(0, -15)


## Where the scabbard hangs from: his left hip as he stands, moving only as his trunk does, not with every step.
func hip(facing: String) -> Vector2:
	if not _hips.has(facing):
		var stand := M.pose("idle", 0.0)
		_hips[facing] = M.seen(stand[M.HIP_L], M.FACINGS[facing]) - M.seen(stand[M.PELVIS], M.FACINGS[facing])
	return _at[M.PELVIS] + _hips[facing] if not _at.is_empty() else Vector2(0, -9)


var _hips: Dictionary = {}


## The side his upper body shows: the one he faces, or in TURNS the next one over once his shoulders have turned that far.
func _turned(facing: String) -> String:
	if _clip not in TURNS and not WeaponMoves.turns(_clip):
		return facing
	var line := _pose[M.SHOULDER_R] - _pose[M.SHOULDER_L]
	var yaw := rad_to_deg(atan2(line.y, line.x)) # + to his left
	return ROUND[posmod(ROUND.find(facing) + (1 if yaw > 27.0 else -1 if yaw < -27.0 else 0), 8)]


## Where his neck ends, in whole px: it goes with his head.
func _chin(mirror: bool, at: PackedVector2Array, look: Vector2) -> Vector2:
	var stand := M.pose("idle", 0.0)
	var at_rest := M.seen(stand[M.HEAD], look) - M.seen(stand[M.NECK], look)
	var p := at[M.HEAD] - at_rest
	return Vector2(roundf(p.x + 0.5) - (1.0 if mirror else 0.0), roundf(p.y))


## The head or helm: never turned, one px of its picture one of the world.
func _sit(view: String, mirror: bool, chin: Vector2) -> void:
	var s: Sprite2D = _pieces["helm"]
	var set_: String = _of["helm"]
	var key := set_ + "/" + view + "/helm"
	if not _pictures.has(key):
		_pictures[key] = load("res://assets/art/rig/%s/%s/helm.png" % [set_, view])
	s.texture = _pictures[key]
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.visible = true
	var seat: Array = _book(set_)["views"][view]["helm"]["a"]
	var fit: Dictionary = _fits[set_].get(view, {}).get("helm", {})
	var side := -1.0 if mirror else 1.0
	var out := Vector2(roundf(float(fit.get("x", 0.0))) * side, roundf(float(fit.get("y", 0.0))))
	s.transform = Transform2D(0.0, (ORIGIN + chin + out) * INNER + Vector2(0, FRAME * INNER)) * Transform2D().scaled(Vector2(INNER * side, INNER)) \
		* Transform2D(0.0, -Vector2(seat[0], seat[1]))
	s.z_index = 40
	_lowered["helm"] = true


## A boot points down its picture; it turns with the foot as far as that is seen from the side.
func _boot_turn(l: Array, look: Vector2) -> Vector2:
	var way: Vector3 = _pose[l[6]] - _pose[l[5]]
	var pitch := atan2(way.z, Vector2(way.x, way.y).length()) - atan2(-0.022, 0.062)
	return Vector2(0, 1.56).rotated(-pitch * look.x * 0.9)


## What there is to know of one piece from one side: [picture, where it hangs, its bone, size, turn, moved by] (looked up once: this runs for a whole town).
func _cut(view: String, from: String, set_: String) -> Array:
	var side: Dictionary = _cuts.get_or_add(view, {})
	var had: Array = side.get(from, [])
	if had.is_empty():
		var spot: Dictionary = _book(set_)["views"][view][from]
		var fit: Dictionary = _fits[set_].get(view, {}).get(from, {})
		var p := Vector2(spot["a"][0], spot["a"][1])
		had = [load("res://assets/art/rig/%s/%s/%s.png" % [set_, view, from]), p, Vector2(spot["b"][0], spot["b"][1]) - p, float(fit.get("size", 1.0)),
			deg_to_rad(float(fit.get("turn", 0.0))), Vector2(float(fit.get("x", 0.0)), float(fit.get("y", 0.0)))]
		side[from] = had
	return had


## One piece: from `a` along `line`, as wide as it is, a little shorter or longer to fit the bone.
func _put(view: String, piece: String, mirror: bool, a: Vector2, line: Vector2, order: int, lit: float, lower: float = 0.0) -> void:
	var s: Sprite2D = _pieces[piece]
	s.visible = _of.has(piece)
	if not s.visible:
		return
	var cut: Array = _cut(view, _other.get(piece, piece) if mirror else piece, _of[piece])
	if s.texture != cut[0]:
		s.texture = cut[0]
	var p: Vector2 = cut[1]
	var bone: Vector2 = cut[2]
	var size: float = cut[3]
	var twist: float = cut[4]
	var side := -1.0 if mirror else 1.0
	# a bone that points at the camera is a dot: it is taken to hang then, so that nothing spins
	line = line + Vector2(0, maxf(1.2 - line.length(), 0.0))
	var along := size
	if piece[0] != "b" and piece.left(5) != "plate":
		along = clampf(line.length() * INNER / bone.length(), size * 0.5, size * 1.3)
	if piece == "tabard": # (as long as it is drawn; shorter when it swings up)
		along = size * clampf(line.length() / 5.4, 0.7, 1.15)
	var out := Vector2((cut[5] as Vector2).x * side, (cut[5] as Vector2).y)
	bone.x *= side
	var t := Transform2D(line.angle() + twist * side, (ORIGIN + a + out) * INNER + Vector2(0, lower)) * Transform2D().scaled(Vector2(along, size)) \
		* Transform2D(-bone.angle(), Vector2.ZERO) * Transform2D().scaled(Vector2(side, 1.0)) * Transform2D(0.0, -p)
	s.transform = t
	if lower > 0.0:
		_lowered[piece] = true
	else:
		_lowered.erase(piece)
	s.z_index = order
	s.modulate = Color(lit, lit, lit * 1.04 if lit < 1.0 else 1.0)


func _draw_cloth() -> void:
	_under.z_index = -40
	for b in _bones:
		var points := PackedVector2Array()
		for i in 3:
			points.append((ORIGIN + (b[i] as Vector2)) * INNER)
		_under.draw_polyline(points, b[4], float(b[3]) * INNER, true)


# ------------------------------------------------------------------ for his rig

func _tell(facing: String) -> void:
	var view: String = VIEW[facing]
	var mirror := facing.ends_with("west")
	var at := _at
	var ears: Vector2 = EARS[view]
	var head := _chin(mirror, at, M.FACINGS[facing]) + Vector2(1.0 if mirror else 0.0, 0) + Vector2(-0.5, 0) + Vector2(-ears.x if mirror else ears.x, ears.y)
	joints = PackedVector2Array([head + Vector2(0, 2), at[M.NECK], at[M.SHOULDER_R], at[M.ELBOW_R], at[M.HAND_R], at[M.SHOULDER_L], at[M.ELBOW_L], at[M.HAND_L],
		at[M.HIP_R], at[M.KNEE_R], at[M.FOOT_R], at[M.HIP_L], at[M.KNEE_L], at[M.FOOT_L], head, head, head, head])
	if not quiet and player.rig.source == self:
		player.rig.refresh()


## Which way his shield arm points on the ground (x right, y toward the camera), as long as 1.
func reaching() -> Vector2:
	if _pose.is_empty():
		return Vector2.DOWN
	var look: Vector2 = M.FACINGS[SkeletonRig.facing_of(String(shown))]
	var p := _pose[M.HAND_L] - Vector3(_pose[M.PELVIS].x, _pose[M.PELVIS].y, 0)
	return Vector2(p.y * look.x - p.x * look.y, p.x * look.x + p.y * look.y).normalized()


## How far it is stretched out, 0..1 (the shield is held beyond the hand).
func reached() -> float:
	return smoothstep(0.16, 0.3, Vector2(_pose[M.HAND_L].x - _pose[M.PELVIS].x, _pose[M.HAND_L].y - _pose[M.PELVIS].y).length()) if not _pose.is_empty() else 0.0


## The same from where he looks: degrees, + to his right.
func reach_angle() -> float:
	var p := _pose[M.HAND_L] - _pose[M.PELVIS] if not _pose.is_empty() else Vector3(0, 1, 0)
	return rad_to_deg(atan2(p.x, p.y))


## His dark outline becomes lighter, toward `c` (`much` 0..1): BoonAura's shimmer.
func outline(c: Color, much: float) -> void:
	_look.set_shader_parameter(&"glow", Color(c, clampf(much, 0.0, 1.0)))


## A picture of him as he is now, for the ghosts of a dash.
func ghost() -> Node2D:
	var out := Node2D.new()
	var now := _outer.get_texture().get_image()
	if now == null or now.is_empty(): # (nothing is drawn: a headless game)
		return out
	var all := ImageTexture.create_from_image(now)
	for i in 2:
		var s := Sprite2D.new()
		s.texture = all
		s.region_enabled = true
		s.region_rect = Rect2(0, i * FRAME, FRAME, FRAME)
		s.centered = false
		s.position = -ORIGIN
		out.add_child(s)
	return out


## The tool or blade between two frames of its swing (as SkeletonFrames.held_pose).
func held(data: SkeletonFrames, animation: StringName) -> Vector3:
	var at := player.sprite.frame + player.sprite.frame_progress
	var n := (data.held[String(animation)] as PackedVector3Array).size()
	var a := data.held_pose(animation, mini(int(at), n - 1))
	var b := data.held_pose(animation, mini(int(at) + 1, n - 1))
	var k := at - floorf(at)
	return Vector3(rad_to_deg(lerp_angle(deg_to_rad(a.x), deg_to_rad(b.x), k)), a.y if k < 0.5 else b.y, lerpf(a.z, b.z, k))
