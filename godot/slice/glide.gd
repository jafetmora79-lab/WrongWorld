extends Camera3D
## Carries the view from one place to another without a cut, over whatever stands
## between, and hands it to your own eyes at the end.

var going := false
var _from := Transform3D()
var _fov := 75.0
var _to: Camera3D
var _time := 0.0
var _long := 1.0
var _over := 0.0                 # how high it swings on the way

## Seconds a journey takes: near ones are quick, far ones never rush.
static func seconds(from: Vector3, to: Vector3) -> float:
	return clampf(1.2 + from.distance_to(to) / 60.0, 1.2, 2.6)

func start(from: Transform3D, from_fov: float, to: Camera3D) -> float:
	_from = from.orthonormalized()
	_fov = from_fov
	_to = to
	_time = 0.0
	var far := _from.origin.distance_to(to.global_position)
	_long = seconds(_from.origin, to.global_position)
	_over = 0.0 if far < 12.0 else minf(far * 0.3, 32.0)
	self.far = to.far
	cull_mask = to.cull_mask
	going = true
	_place(0.0)
	make_current()
	return _long

func _place(f: float) -> void:
	var eye := _to.global_transform.orthonormalized()
	global_transform = Transform3D(_from.basis.slerp(eye.basis, f), _from.origin.lerp(eye.origin, f) + Vector3(0, _over * sin(PI * f), 0))
	fov = lerpf(_fov, _to.fov, f)

func update(delta: float) -> void:
	if not going:
		return
	_time += delta
	var x := clampf(_time / _long, 0.0, 1.0)
	_place(x * x * x * (x * (x * 6.0 - 15.0) + 10.0))
	if x >= 1.0:
		going = false
		_to.make_current()
