extends Node3D
## A hen: scratches about near her own door, pecks, looks up, runs from your feet.

const Kit := preload("res://slice/kit.gd")
static var _meshes := {}

var game: Node
var home := Vector3.ZERO
var _head := MeshInstance3D.new()
var _body := MeshInstance3D.new()
var _to := Vector3.ZERO
var _wait := 0.0
var _time := randf() * 10.0

func hatch(n: int) -> void:
	var colour: Color = [Color("b5693a"), Color("e6ddcb"), Color("5a3a2a")][n % 3]
	if not _meshes.has(n % 3):
		var kit := Kit.new(n)
		kit.ball(Vector3(0.085, 0.085, 0.125), Vector3(0, 0.19, 0), colour, 12)
		kit.ball(Vector3(0.05, 0.07, 0.06), Vector3(0, 0.23, 0.085), colour, 10)
		for t in 5:                              # tail
			kit.tube([Vector3((t - 2) * 0.012, 0.21, -0.09), Vector3((t - 2) * 0.022, 0.30, -0.15), Vector3((t - 2) * 0.026, 0.33, -0.205)], [0.022, 0.024, 0.003], 6, colour.darkened(0.25), 0.5)
		for x in [-1.0, 1.0]:
			kit.ball(Vector3(0.022, 0.055, 0.085), Vector3(x * 0.078, 0.20, -0.012), colour.darkened(0.14), 10)
			kit.tube([Vector3(x * 0.035, 0.12, 0), Vector3(x * 0.035, 0.0, 0.01)], [0.008, 0.007], 5, Color("d79a3a"))
			kit.ball(Vector3(0.022, 0.006, 0.030), Vector3(x * 0.035, 0.006, 0.02), Color("d79a3a"), 6)
		var body := kit.mesh(Kit.cloth())
		kit = Kit.new(n)
		kit.tube([Vector3(0, 0, 0), Vector3(0, 0.07, 0.02), Vector3(0, 0.115, 0.03)], [0.040, 0.030, 0.026], 8, colour)
		kit.ball(Vector3(0.030, 0.032, 0.036), Vector3(0, 0.125, 0.035), colour, 9)
		kit.tube([Vector3(0, 0.122, 0.06), Vector3(0, 0.116, 0.098)], [0.011, 0.002], 6, Color("d79a3a"))
		for k in 3:
			kit.ball(Vector3(0.006, 0.015, 0.011), Vector3(0, 0.158, 0.012 + k * 0.018), Color("b8322a"), 6)
		kit.ball(Vector3(0.006, 0.015, 0.008), Vector3(0, 0.098, 0.066), Color("b8322a"), 6)
		for x in [-1.0, 1.0]:
			kit.ball(Vector3.ONE * 0.005, Vector3(x * 0.028, 0.132, 0.048), Color("15100e"), 5)
		_meshes[n % 3] = [body, kit.mesh(Kit.cloth())]
	_body.mesh = _meshes[n % 3][0]
	_head.mesh = _meshes[n % 3][1]
	_head.position = Vector3(0, 0.25, 0.10)
	for node: MeshInstance3D in [_body, _head]:
		node.visibility_range_end = 45.0
		add_child(node)

func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_squared_to(global_position) > 2100.0:
		return
	delta = minf(delta, 0.1)
	_time += delta
	_wait -= delta
	var pace := 0.45
	if game != null and game.player != null:
		var away: Vector3 = (position - game.player.global_position) * Vector3(1, 0, 1)
		if away.length() < 1.8:                  # out of the way, in a hurry
			_to = position + away.normalized() * 1.5
			_to = home + (_to - home).limit_length(3.4)
			_wait = 1.0
			pace = 2.4
	var step := (_to - position) * Vector3(1, 0, 1)
	if step.length() > 0.06:
		position += step.limit_length(pace * delta)
		rotation.y = lerp_angle(rotation.y, atan2(step.x, step.z), 1.0 - exp(-9.0 * delta))
		_body.rotation.z = sin(_time * 16.0) * 0.09
		_head.position.z = 0.10 + sin(_time * 16.0) * 0.018
		_head.rotation.x = 0.0
	else:
		_body.rotation.z = 0.0
		_head.rotation.x = maxf(sin(_time * 7.0), 0.0) * 1.7 if sin(_time * 0.8) > -0.2 else 0.0
		_head.rotation.y = 0.0 if sin(_time * 0.8) > -0.2 else sin(_time * 2.0) * 0.6
		if _wait <= 0.0:
			_wait = randf_range(2.5, 6.0)
			var a := randf() * TAU
			_to = home + Vector3(cos(a), 0, sin(a)) * randf_range(0.3, 1.5)
