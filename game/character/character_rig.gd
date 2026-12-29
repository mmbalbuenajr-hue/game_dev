class_name CharacterRig
extends Node
## The character put together out of pieces on one shared skeleton, while he moves (docs/character.md).
## His body and every gear that is made this way (ItemData.suit) is a set: a folder of pictures, one for each piece and side
## (assets/art/rig/<set>/<view>/<piece>.png), and data/rig/<set>.json: where each hangs on its joint. data/rig/<set>_fit.json (RigBench, F10)
## moves, turns and sizes them after that. A slot's gear takes the place of the body's pieces it covers (SLOTS), so sets mix freely. No piece
## knows any clip: CharacterMoves has the poses, this node turns the pieces to the bones.
## They are drawn on a picture of their own, twice as fine as it is shown, and brought down with an outline
## (rig_stage.gdshader); the ChestLayer and HeadLayer show that picture, so whatever is done to those layers (wet, sitting, riding,
## reflections) goes on working. SkeletonRig reads the joints from here too: hands, sword and sparks go along.
## While he wears anything that has no pieces, all of him goes back to the old frames (ItemData.layer_frames).
## CharacterRig.dress(player) puts it on or takes it off; of(player) = it, or null.

const INNER := 6.0 ## px of the inner picture for one of the world
const OUTER := 3.0
const FRAME := 72 ## px of the world, wide and high
const ORIGIN := Vector2(36, 48) ## his feet in it
const SUIT := Color("18192c") ## the cloth under the plates
## Clips that breathe in their own time, not the picture's: seconds for one round.
const SLOW := {"idle": 3.8, "combat_idle": 2.4, "block_hold": 2.6}
const BLEND := 0.09 ## s: from one move into the next
const VIEW := {"south": "south", "south_east": "south_east", "east": "east", "north_east": "north_east", "north": "north",
	"north_west": "north_east", "west": "east", "south_west": "south_east"}
const FAR := {"south_east": "l", "east": "l", "north_east": "l", "north_west": "r", "west": "r", "south_west": "r"}
const M := preload("res://game/character/character_moves.gd")
## The body's own set, and what each slot's gear brings instead of it.
const BODY := "knight_body"
const SLOTS := {ItemData.Slot.HEAD: ["helm"], ItemData.Slot.CHEST: ["torso", "plate_r", "plate_l", "upper_r", "upper_l", "fore_r", "fore_l"],
	ItemData.Slot.LEGS: ["tabard", "thigh_r", "thigh_l", "shin_r", "shin_l", "boot_r", "boot_l"]}
const LIMBS := {"r": [M.SHOULDER_R, M.ELBOW_R, M.HAND_R, M.HIP_R, M.KNEE_R, M.FOOT_R, M.TOE_R],
	"l": [M.SHOULDER_L, M.ELBOW_L, M.HAND_L, M.HIP_L, M.KNEE_L, M.FOOT_L, M.TOE_L]}
## Where his ears are from his chin (the halo hangs on them), by view.
const EARS := {"south": Vector2(0, -5.6), "south_east": Vector2(-1.6, -6.4), "east": Vector2(-2.1, -5.4), "north_east": Vector2(0.4, -4.8), "north": Vector2(0, -4.8)}

var player: Player
var worn: Dictionary = {} ## slot -> set ("": his own body)
## The joints as SkeletonRig wants them (data.names), px from his feet; and the tool in his hand (SkeletonFrames.held_pose).
var joints := PackedVector2Array()
## For RigBench: a clip and facing to show instead of his own, and how fast.
var show_clip: String = ""
var show_facing: String = "south"
var show_speed: float = 1.0
var _books: Dictionary = {} # set -> its json
var _fits: Dictionary = {}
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
var _skirt := Vector2.ZERO
var _was := Vector2.INF


static func of(who: Player) -> CharacterRig:
	return who.get_node_or_null(^"CharacterRig") as CharacterRig


## What he wears, slot by slot, if all of it is made of pieces; else {}.
static func sets_of(who: Player) -> Dictionary:
	var out := {}
	for slot: ItemData.Slot in SLOTS:
		var item := who.equipment.get_item(slot)
		if item and item.suit == "":
			return {}
		out[slot] = item.suit if item else ""
		if item == null and not FileAccess.file_exists("res://data/rig/%s.json" % BODY):
			return {}
	return out


static func dress(who: Player) -> void:
	var want := sets_of(who)
	var on := of(who)
	if want.is_empty():
		if on:
			on.name = "OldCharacterRig"
			on.queue_free()
			who.rig.source = null
			on._give_back()
		return
	if on == null:
		on = CharacterRig.new()
		on.name = "CharacterRig"
		on.player = who
		on.worn = want
		who.add_child(on)
	on.worn = want
	on._choose()
	on._take_layers()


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
	down.material = ShaderMaterial.new()
	(down.material as ShaderMaterial).shader = preload("res://game/character/rig_stage.gdshader")
	_outer.add_child(down)
	for i in 2:
		var part := AtlasTexture.new()
		part.atlas = _outer.get_texture()
		part.region = Rect2(0, i * FRAME * OUTER, FRAME * OUTER, FRAME * OUTER)
		var f := SpriteFrames.new()
		f.remove_animation(&"default")
		for clip in player.sprite.sprite_frames.get_animation_names():
			f.add_animation(clip)
			f.add_frame(clip, part)
		f.set_meta(&"fine", OUTER)
		f.set_meta(&"live", true)
		_frames.append(f)
	_choose()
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


## Which set every piece is from: the gear's, where he wears some; else his own body's; or none.
func _choose() -> void:
	_of.clear()
	for slot: ItemData.Slot in SLOTS:
		var set_: String = worn[slot] if worn[slot] != "" else BODY
		for piece: String in SLOTS[slot]:
			if _book(set_)["views"]["south"].has(piece):
				_of[piece] = set_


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


## Off again: the old frames.
func _give_back() -> void:
	for slot: ItemData.Slot in Player.LAYER_NODES:
		var layer := player.get_node(Player.LAYER_NODES[slot]) as AnimatedSprite2D
		var item := player.equipment.get_item(slot)
		layer.sprite_frames = item.layer_frames if item else null
		layer.visible = item != null and item.layer_frames != null
		Player.fit_layer(layer)
	player.rig.refresh()


func _exit_tree() -> void:
	if player and player.rig and player.rig.source == self:
		player.rig.source = null


func _process(delta: float) -> void:
	var on := player.is_visible_in_tree()
	var mode := SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if _inner.render_target_update_mode != mode:
		_inner.render_target_update_mode = mode
		_outer.render_target_update_mode = mode
	if on:
		pose_now(delta)


## How far into his clip he is, in frames.
func _moment(clip: String) -> float:
	if show_clip != "":
		return _t * show_speed * 10.0
	if SLOW.has(clip):
		return _t / float(SLOW[clip]) * M.length(clip)
	return player.sprite.frame + player.sprite.frame_progress


func pose_now(delta: float) -> void:
	_t += delta
	var facing := SkeletonRig.facing_of(String(player.sprite.animation))
	var clip := String(player.sprite.animation).trim_suffix("_" + facing)
	if show_clip != "":
		clip = show_clip
		facing = show_facing
	if clip != _clip:
		_from = _pose
		_blend = 1.0 if _pose.size() > 0 else 0.0
		_clip = clip
	_blend = maxf(_blend - delta / BLEND, 0.0)
	_pose = M.pose(clip, _moment(clip))
	if _blend > 0.0:
		for i in _pose.size():
			_pose[i] = _pose[i].lerp(_from[i], smoothstep(0.0, 1.0, _blend))
	_hang(facing, delta)
	_tell(facing)


# ------------------------------------------------------------------ the pieces

func _hang(facing: String, delta: float) -> void:
	var look: Vector2 = M.FACINGS[facing]
	var view: String = VIEW[facing]
	var mirror := facing.ends_with("west")
	var at := PackedVector2Array()
	for p in _pose:
		at.append(M.seen(p, look))
	var far: String = FAR.get(facing, "")
	_bones.clear()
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
		if s == far:
			order = 10 if arm > 2.2 else -12
		elif far != "":
			order = 10
		var up := at[l[1]] - at[l[0]]
		# an arm raised on the near side goes before the helm: onto its picture
		var above := FRAME * INNER if order > 0 and at[l[2]].y < at[l[0]].y - 2.0 else 0.0
		if above > 0.0:
			order = 44
		_put(view, "upper_" + s, mirror, at[l[0]], up, order, lit, above)
		_put(view, "fore_" + s, mirror, at[l[1]], at[l[2]] - at[l[1]], order + 1, lit, above)
		_put(view, "plate_" + s, mirror, at[l[0]], Vector2(0, 3) + up * 0.35, 14 if s != far else -10, lit)
		_bones.append([at[l[0]], at[l[1]], at[l[2]], 2.0])
		_bones.append([at[l[3]], at[l[4]], at[l[5]], 2.2])
	_put(view, "torso", mirror, at[M.NECK] + Vector2(0, -0.4), at[M.PELVIS] - at[M.NECK] + Vector2(0, 0.4), 0, 1.0)
	_bones.append([at[M.NECK] + Vector2(0, 1), (at[M.NECK] + at[M.PELVIS]) / 2.0, at[M.PELVIS], 4.0])
	# the cloth before his legs hangs down, is pushed by the knees and comes along late
	var knees := (at[M.KNEE_R] + at[M.KNEE_L]) / 2.0 - at[M.PELVIS]
	var go := Vector2.ZERO
	if _was != Vector2.INF and delta > 0.0:
		go = ((player.global_position - _was) / delta).limit_length(200.0)
	_was = player.global_position
	_skirt = _skirt.lerp(Vector2(-go.x * 0.012 + knees.x * 0.5, -absf(go.x) * 0.004), 1.0 - exp(-delta * 9.0))
	_put(view, "tabard", mirror, at[M.PELVIS] + Vector2(0, -0.4), Vector2(0, 5.8) + _skirt, -8, 1.0)
	# the helm sits on the head and nods with it
	var chin := _chin(view, mirror, at)
	var stand := M.pose("idle", 0.0)
	var up_now := at[M.HEAD] - at[M.NECK]
	var up_then := M.seen(stand[M.HEAD], look) - M.seen(stand[M.NECK], look)
	_put(view, "helm", mirror, chin, Vector2(0, -8).rotated(up_then.angle_to(up_now) * 0.6), 40, 1.0, FRAME * INNER)
	_under.queue_redraw()


func _chin(view: String, mirror: bool, at: PackedVector2Array) -> Vector2:
	var seat: Array = _book(_of.get("helm", BODY))["chin"][view]
	var stand := M.pose("idle", 0.0)
	var look: Vector2 = M.FACINGS[("south_west" if view == "south_east" else "west" if view == "east" else "north_west") if mirror else view]
	var rest := M.seen(stand[M.HEAD], look) - M.seen(stand[M.NECK], look)
	return at[M.HEAD] - rest + Vector2(-seat[0] if mirror else seat[0], seat[1])


## A boot points down its picture; it turns with the foot as far as that is seen from the side.
func _boot_turn(l: Array, look: Vector2) -> Vector2:
	var way: Vector3 = _pose[l[6]] - _pose[l[5]]
	var pitch := atan2(way.z, Vector2(way.x, way.y).length()) - atan2(-0.022, 0.062)
	return Vector2(0, 1.56).rotated(-pitch * look.x * 0.9)


## One piece: from `a` along `line`, as wide as it is, a little shorter or longer to fit the bone.
func _put(view: String, piece: String, mirror: bool, a: Vector2, line: Vector2, order: int, lit: float, lower: float = 0.0) -> void:
	var s: Sprite2D = _pieces[piece]
	s.visible = _of.has(piece)
	if not s.visible:
		return
	var set_: String = _of[piece]
	var from := piece
	if mirror and piece[-2] == "_":
		from = piece.left(-1) + ("l" if piece[-1] == "r" else "r")
	var key := set_ + "/" + view + "/" + from
	if not _pictures.has(key):
		_pictures[key] = load("res://assets/art/rig/%s/%s/%s.png" % [set_, view, from])
	s.texture = _pictures[key]
	var spot: Dictionary = _book(set_)["views"][view][from]
	var p := Vector2(spot["a"][0], spot["a"][1])
	var bone := Vector2(spot["b"][0], spot["b"][1]) - p
	var fit: Dictionary = _fits[set_].get(view, {}).get(from, {})
	var size := float(fit.get("size", 1.0))
	var twist := deg_to_rad(float(fit.get("turn", 0.0)))
	var side := -1.0 if mirror else 1.0
	# a bone that points at the camera is a dot: it is taken to hang then, so that nothing spins
	line = line + Vector2(0, maxf(1.2 - line.length(), 0.0)) * (1.0 if piece != "helm" else 0.0)
	var along := size
	if piece != "helm" and piece[0] != "b" and piece.left(5) != "plate":
		along = clampf(line.length() * INNER / bone.length(), size * 0.55, size * 1.3)
	var out := Vector2(float(fit.get("x", 0.0)) * side, float(fit.get("y", 0.0)))
	bone.x *= side
	var t := Transform2D(line.angle() + twist * side, (ORIGIN + a + out) * INNER + Vector2(0, lower)) * Transform2D().scaled(Vector2(along, size)) \
		* Transform2D(-bone.angle(), Vector2.ZERO) * Transform2D().scaled(Vector2(side, 1.0)) * Transform2D(0.0, -p)
	s.transform = t
	s.z_index = order
	s.modulate = Color(lit, lit, lit * 1.04 if lit < 1.0 else 1.0)


func _draw_cloth() -> void:
	_under.z_index = -40
	for b in _bones:
		var points := PackedVector2Array()
		for i in 3:
			points.append((ORIGIN + (b[i] as Vector2)) * INNER)
		_under.draw_polyline(points, SUIT, float(b[3]) * INNER, true)


# ------------------------------------------------------------------ for his rig

func _tell(facing: String) -> void:
	var look: Vector2 = M.FACINGS[facing]
	var view: String = VIEW[facing]
	var mirror := facing.ends_with("west")
	var at := PackedVector2Array()
	for p in _pose:
		at.append(M.seen(p, look))
	var ears: Vector2 = EARS[view]
	var head := _chin(view, mirror, at) + Vector2(-ears.x if mirror else ears.x, ears.y)
	joints = PackedVector2Array([head + Vector2(0, 2), at[M.NECK], at[M.SHOULDER_R], at[M.ELBOW_R], at[M.HAND_R], at[M.SHOULDER_L], at[M.ELBOW_L], at[M.HAND_L],
		at[M.HIP_R], at[M.KNEE_R], at[M.FOOT_R], at[M.HIP_L], at[M.KNEE_L], at[M.FOOT_L], head, head, head, head])
	if player.rig.source == self:
		player.rig.refresh()


## The tool or blade between two frames of its swing (as SkeletonFrames.held_pose).
func held(data: SkeletonFrames, animation: StringName) -> Vector3:
	var at := player.sprite.frame + player.sprite.frame_progress
	var n := (data.held[String(animation)] as PackedVector3Array).size()
	var a := data.held_pose(animation, mini(int(at), n - 1))
	var b := data.held_pose(animation, mini(int(at) + 1, n - 1))
	var k := at - floorf(at)
	return Vector3(rad_to_deg(lerp_angle(deg_to_rad(a.x), deg_to_rad(b.x), k)), a.y if k < 0.5 else b.y, lerpf(a.z, b.z, k))
