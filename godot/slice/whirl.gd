extends Node3D
## The whirlwind in front of a vacuum: from the moss down into the barrel. The moss
## that comes off rides it (pieces.gd asks `ride` where a piece is).

const RINGS := 36
const SIDES := 40

var power := 0.0                  # 0 still, 1 pulling moss
var far := 6.0
var wide := 2.0
var lip := 0.1
var open_end := false             # a staff has no barrel for it to run on into
var twist := 13.0                 # how far round it winds, in radians
var strands := 5.0
var outer := Color(0.95, 1.0, 0.94)
var inner := Color(0.95, 1.0, 0.94)
var busy := 0.0                   # 0 empty, 1 thick with moss
var _clock := 0.0
var _layers: Array[MeshInstance3D] = []
var _end := Vector3.ZERO

func _ready() -> void:
	top_level = true
	visible = false
	var grid := _grid()
	for k in 2:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://slice/whirl.gdshader")
		mat.set_shader_parameter("shell", 1.0 - k * 0.45)
		var layer := MeshInstance3D.new()
		layer.mesh = grid
		layer.material_override = mat
		layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		layer.custom_aabb = AABB(Vector3(-12, -12, -72), Vector3(24, 24, 76))
		add_child(layer)
		_layers.append(layer)

static func _grid() -> ArrayMesh:
	var tool_ := SurfaceTool.new()
	tool_.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in RINGS + 1:
		for side in SIDES + 1:
			tool_.set_uv(Vector2(float(side) / SIDES, lerpf(-0.03, 1.0, float(ring) / RINGS)))
			tool_.add_vertex(Vector3.ZERO)
	for ring in RINGS:
		for side in SIDES:
			var a := ring * (SIDES + 1) + side
			for i: int in [a, a + 1, a + SIDES + 1, a + 1, a + SIDES + 2, a + SIDES + 1]:
				tool_.add_index(i)
	return tool_.commit()

## `on`: the vacuum runs. `rich`: moss is coming. Over bare stone there is only a thin draught.
func blow(delta: float, on: bool, rich: bool, from: Vector3, to: Vector3, size: float) -> void:
	power = move_toward(power, (1.0 if rich else 0.5) if on else 0.0, delta * (6.0 if on else 3.5))
	if on:
		power = maxf(power, 0.02)
	visible = power > 0.01
	if not visible:
		return
	_clock += delta * lerpf(0.6, 1.0, power)
	_end = to if not on or _end.distance_to(to) > 12.0 else _end.lerp(to, 1.0 - exp(-16.0 * delta))
	if from.distance_to(_end) < 0.3:
		_end = from + (_end - from).normalized() * 0.3 if from != _end else from + Vector3.FORWARD * 0.3
	far = from.distance_to(_end)
	wide = lerpf(wide, minf(size, far * 0.42), 1.0 - exp(-10.0 * delta))
	var way := (_end - from) / far
	global_transform = Transform3D(Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.98 else Vector3.RIGHT), from)
	for k in _layers.size():
		var mat: ShaderMaterial = _layers[k].material_override
		mat.set_shader_parameter("lip", lip)
		mat.set_shader_parameter("wide", wide)
		mat.set_shader_parameter("far", far)
		mat.set_shader_parameter("clock", _clock + k * 1.7 if k == 0 else _clock * 1.3 + 1.7)
		mat.set_shader_parameter("power", power * (1.0 if k == 0 else 0.8))
		mat.set_shader_parameter("strands", maxf(strands - k * 2.0, 2.0))
		mat.set_shader_parameter("twist", twist)
		mat.set_shader_parameter("busy", busy)
		mat.set_shader_parameter("open_end", 1.0 if open_end else 0.0)
		var c := inner if k == 1 else outer
		mat.set_shader_parameter("colour", Vector3(c.r, c.g, c.b))

## Where a piece that started at `from` is, `f` of the way home (0..1).
func ride(from: Vector3, f: float) -> Vector3:
	var start: Vector3 = global_transform.affine_inverse() * from
	var t0 := clampf(-start.z / far, 0.2, 1.15)
	var t := t0 * (1.0 - f * (0.4 + 0.6 * f)) - 0.03 * f      # torn loose, then ever faster
	var in_ := 1.0 - t
	var in0 := 1.0 - t0
	# caught by the wind, it is drawn into the wall of the funnel and goes round with it
	var r := lerpf(Vector2(start.x, start.y).length(), lerpf(lip * 0.6, wide * 0.85, pow(maxf(t, 0.0), 1.7)), smoothstep(0.0, 0.45, f))
	var a := atan2(start.y, start.x) + twist * (in_ * in_ - in0 * in0) + f * 1.4
	var sway := far * 0.045 * t * (1.0 - t) * 4.0 * smoothstep(0.0, 0.45, f)
	return global_transform * Vector3(cos(a) * r + sin(t * 5.0 + _clock * 3.1) * sway, sin(a) * r + cos(t * 4.0 + _clock * 2.3) * sway, -t * far)
