extends Node3D
## What a staff's spell looks like where it takes hold: a field gathering over the moss
## while you cast, and the wave that goes through it when you let go. Wind has a gust
## rolling across instead.

const LOOKS := {
	"wind_staff": {"colour": Color(0.72, 0.95, 1.0), "high": 0.45, "gust": true},
	"ancient_staff": {"colour": Color(0.25, 1.0, 0.72), "high": 0.75},
	"sun_staff": {"colour": Color(1.0, 0.72, 0.18), "high": 0.40},
}

var power := 0.0
var _clock := 0.0
var _front := 0.0
var _loose := false
var _look: Dictionary = LOOKS.ancient_staff
var _dome: MeshInstance3D
var _roller: MeshInstance3D
var _from := Transform3D()
var _way := Vector3.FORWARD
var _wide := 5.0

func _ready() -> void:
	top_level = true
	visible = false
	_dome = _part(_bowl())
	_roller = _part(_tube())
	_roller.material_override.set_shader_parameter("gust", 1.0)

func _part(mesh: Mesh) -> MeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://slice/spell.gdshader")
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

static func _sheet(across: int, down: int, place: Callable) -> ArrayMesh:
	var tool_ := SurfaceTool.new()
	tool_.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in down + 1:
		for x in across + 1:
			var uv := Vector2(float(x) / across, float(y) / down)
			var both: Array = place.call(uv)
			tool_.set_uv(uv)
			tool_.set_normal(both[1])
			tool_.add_vertex(both[0])
	for y in down:
		for x in across:
			var a := y * (across + 1) + x
			for i: int in [a, a + 1, a + across + 1, a + 1, a + across + 2, a + across + 1]:
				tool_.add_index(i)
	return tool_.commit()

static func _bowl() -> ArrayMesh:
	return _sheet(40, 12, func(uv: Vector2) -> Array:
		var a := uv.x * TAU
		var b := uv.y * PI * 0.54
		var p := Vector3(cos(a) * sin(b), cos(b), sin(a) * sin(b))
		return [p, p])

static func _tube() -> ArrayMesh:
	return _sheet(24, 12, func(uv: Vector2) -> Array:
		var a := uv.x * TAU
		var p := Vector3(0, cos(a), sin(a))
		return [p * (0.75 + 0.25 * sin(uv.y * PI)) + Vector3(uv.y * 2.0 - 1.0, 0, 0), p])

## While the staff is drawn back: `f` runs from 0 to 1 as it charges.
func gather(id: String, at: Vector3, up: Vector3, way: Vector3, reach: float, f: float) -> void:
	_look = LOOKS.get(id, LOOKS.ancient_staff)
	_loose = false
	_front = 0.0
	_wide = reach
	power = f
	var side := way.slide(up)
	side = side.normalized() if side.length() > 0.05 else up.cross(Vector3.RIGHT).normalized()
	_way = side
	_from = Transform3D(Basis(up.cross(side), up, side), at)
	var size := reach * lerpf(0.55, 1.0, f)
	_dome.global_transform = _from * Transform3D(Basis.from_scale(Vector3(size, size * _look.high, size)), Vector3.ZERO)
	_dome.visible = not _look.has("gust")
	_roller.visible = false

func let_go() -> void:
	_loose = true
	_front = 0.001
	power = 1.0
	_roller.visible = _look.has("gust")

func drop() -> void:
	if not _loose:
		power = 0.0

func update(delta: float) -> void:
	visible = power > 0.01
	if not visible:
		return
	_clock = fmod(_clock + delta, 200.0)
	if _loose:
		_front = minf(_front + delta * 2.6, 1.1)
		power = move_toward(power, 0.0, delta * (1.5 if _look.has("gust") else 1.25))
		var size := _wide * (1.0 + _front * 0.25)
		if _look.has("gust"):                        # it comes from your side and rolls away over the moss
			var round_ := 0.9 + _wide * 0.18
			_roller.global_transform = Transform3D(_from.basis * Basis.from_scale(Vector3(_wide, round_, round_)),
				_from.origin + _way * _wide * (_front * 2.6 - 1.1) + _from.basis.y * round_ * 0.55)
		else:
			_dome.global_transform = _from * Transform3D(Basis.from_scale(Vector3(size, size * _look.high, size)), Vector3.ZERO)
	for node: MeshInstance3D in [_dome, _roller]:
		var mat: ShaderMaterial = node.material_override
		mat.set_shader_parameter("colour", Vector3(_look.colour.r, _look.colour.g, _look.colour.b))
		mat.set_shader_parameter("power", power)
		mat.set_shader_parameter("front", _front)
		mat.set_shader_parameter("clock", _clock)
