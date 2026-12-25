extends RefCounted
## What the tool in your hands does to the moss still growing round it: shaken, lifted,
## pressed flat, stretched toward a nozzle, dragged round. Each tool only says how much
## of each; stir.gdshaderinc moves the coat and the fronds.

var _at := Vector3.ZERO
var _to := Vector3.ZERO
var _side := Vector3.RIGHT
var _wide := 1.0
var _reach := 1.0
var _how := Vector4.ZERO          # shake, lift, press, swirl
var _pull := 0.0
var _want := Vector4.ZERO
var _want_pull := 0.0
var _worked := false
var _still := true

## Called every frame a tool works. Distances in metres.
func work(at: Vector3, reach: float, to: Vector3, pull: float, how: Vector4, side := Vector3.RIGHT, wide := 1.0) -> void:
	_at = at
	_reach = reach
	_to = to
	_side = side
	_wide = wide
	_want = how
	_want_pull = pull
	_worked = true

func update(delta: float) -> void:
	var ease_ := 1.0 - exp(-(16.0 if _worked else 9.0) * delta)
	_how = _how.lerp(_want if _worked else Vector4.ZERO, ease_)
	_pull = lerpf(_pull, _want_pull if _worked else 0.0, ease_)
	_worked = false
	var still := _how.length() + _pull < 0.004
	if still and _still:
		return
	_still = still
	RenderingServer.global_shader_parameter_set("stir_at", Vector4(_at.x, _at.y, _at.z, 0.0 if still else _reach))
	RenderingServer.global_shader_parameter_set("stir_to", Vector4(_to.x, _to.y, _to.z, _pull))
	RenderingServer.global_shader_parameter_set("stir_how", _how)
	RenderingServer.global_shader_parameter_set("stir_side", Vector4(_side.x, _side.y, _side.z, maxf(_wide, 1.0)))

func strength() -> float:
	return _how.length() + _pull
