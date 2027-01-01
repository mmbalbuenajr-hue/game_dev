class_name GriffinRig
extends BeastRig
## The griffin: a beast like the others (BeastRig), painted twice, on the ground with its wings folded and in the air without any, and two painted wings
## that are bent in space by wing.gdshader and beat (`flap`). docs/mounts.md "The griffin"

const WING := preload("res://assets/art/mounts/beasts/griffin_wing.png")
const BENT := preload("res://game/mounts/wing.gdshader")
const SPAN := 54.0
const CHORD := 25.0
const EDGE_ON := 0.43 ## rad
const SHOULDER := Vector3(3.4, 7.5, 30.0) ## of its right wing: to the right, forward, up

var spread: float = 0.0 ## 0 folded .. 1 open
var arm: float = 0.0
var hand: float = 0.0
var back: float = 0.0
var fold: float = 0.0
var pitch: float = 0.0
var bend: float = 0.0

var _wings: Array[Node2D] = [] ## right, left, and the near (right) one once more before the rider
static var _net_: ArrayMesh


func _init() -> void:
	super(&"griffin")
	cell = Vector2i(136, 132)
	feet_at = Vector2(68, 100)


func _ready() -> void:
	super()
	if _net_ == null:
		_net_ = _cloth()
	for i in 3:
		var n := Node2D.new()
		n.name = ["Right", "Left", "Before"][i]
		n.position = (feet_at + Vector2(cell.x if i == 2 else 0, 0)) * FINE
		var m := ShaderMaterial.new()
		m.shader = BENT
		m.set_shader_parameter("side", -1.0 if i == 1 else 1.0)
		m.set_shader_parameter("span", SPAN)
		m.set_shader_parameter("chord", CHORD)
		m.set_shader_parameter("fine", FINE)
		n.material = m
		n.draw.connect(func() -> void: n.draw_mesh(_net_, WING))
		_inner.add_child(n)
		_wings.append(n)


static func _cloth() -> ArrayMesh:
	var wide := 26
	var deep := 6
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var tris := PackedInt32Array()
	for y in deep + 1:
		for x in wide + 1:
			uvs.append(Vector2(float(x) / wide, float(y) / deep))
			points.append((uvs[-1] - Vector2(0.5, 0.5)) * 300.0) # (only so that it counts as in the picture: the shader puts them)
	for x in wide: # from the shoulder out: the hand lies over the arm when it is drawn in
		for y in deep:
			var a := y * (wide + 1) + x
			tris.append_array([a, a + 1, a + wide + 2, a, a + wide + 2, a + wide + 1])
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = points
	all[Mesh.ARRAY_TEX_UV] = uvs
	all[Mesh.ARRAY_INDEX] = tris
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
	return m


## One beat: `turn` 0..1 (0 the wings are highest, 0.5 lowest), how strong, and about which height (rad) they beat. Down with the hand stretched and the tips
## bent up by the air, up with the wrist first and the hand drawn in.
func flap(turn: float, strong: float, about: float) -> void:
	var w := TAU * turn
	w += 0.32 * sin(w) # (down takes a little longer than up)
	var down := sin(w)
	arm = about + cos(w) * 0.92 * strong
	hand = (0.42 * maxf(down, 0.0) - 0.95 * maxf(-down, 0.0)) * strong + 0.10
	fold = (0.95 * maxf(-down, 0.0) + 0.06) * strong + 0.10
	back = (0.10 - 0.16 * cos(w)) * strong
	pitch = (-0.30 * maxf(down, 0.0) + 0.42 * maxf(-down, 0.0)) * strong
	bend = (7.0 * maxf(down, 0.0) - 2.5 * maxf(-down, 0.0)) * strong + 2.0 * (1.0 - strong)


func show_now(facing: StringName, _leaping: bool = false) -> void:
	super(facing, spread > 0.04)
	var open := smoothstep(0.0, 1.0, spread)
	var near := _way.x > 0.3
	for i in 3:
		var n := _wings[i]
		# raised, the near wing would hide the rider: it goes behind him just where it is seen edge-on, so nobody sees it change
		n.visible = spread > 0.04 and (i < 2 or (near and lerpf(0.55, arm, open) < EDGE_ON))
		if not n.visible:
			continue
		match i:
			0:
				n.z_index = 1 if near or _way.y < 0.0 else -1
			1:
				n.z_index = 1 if _way.y < -0.9 else -1
			2:
				n.z_index = -1 if _way.y > 0.3 else 1 # (seen from before its neck is nearer than the wing)
		var m := n.material as ShaderMaterial
		m.set_shader_parameter("way", _way)
		m.set_shader_parameter("root", Vector3(SHOULDER.x * (-1.0 if i == 1 else 1.0), SHOULDER.y, SHOULDER.z) + gait.chest)
		m.set_shader_parameter("arm", lerpf(0.55, arm, open))
		m.set_shader_parameter("hand", lerpf(-0.5, hand, open))
		m.set_shader_parameter("back", lerpf(0.9, back, open))
		m.set_shader_parameter("fold", lerpf(2.3, fold, open))
		m.set_shader_parameter("pitch", pitch * open * (1.0 - 0.75 * absf(_way.y)))
		m.set_shader_parameter("bend", bend * open)
		n.queue_redraw()
