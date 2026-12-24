extends Node3D
## A small bird: comes in on a curve, sits, hops, pecks and looks about, and is
## off again when you come close.

const Kit := preload("res://slice/kit.gd")
static var _meshes := {}

var alive: Node
var _perch: Array = []
var _mood := "come"              # come, sit, go
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _t := 0.0
var _long := 1.0
var _time := randf() * 9.0
var _stay := 10.0
var _hop := 0.0
var _hop_from := Vector3.ZERO
var _turn := 0.0
var _body := MeshInstance3D.new()
var _wings: Array = []           # spread, while it flies
var _shut := MeshInstance3D.new()

func hatch(n: int) -> void:
	if not _meshes.has(n):
		var back: Color = [Color("4f7fa8"), Color("8a5f3c"), Color("56606e")][n]
		var front: Color = [Color("e88a4c"), Color("e3d3b4"), Color("d9dcde")][n]
		var kit := Kit.new(n + 3)
		# one smooth pear of a body from tail to crown, breast painted on
		var line := [[Vector3(0, 0.110, -0.115), 0.012], [Vector3(0, 0.107, -0.085), 0.032], [Vector3(0, 0.100, -0.045), 0.052], [Vector3(0, 0.099, 0.0), 0.062],
			[Vector3(0, 0.108, 0.040), 0.060], [Vector3(0, 0.130, 0.062), 0.050], [Vector3(0, 0.155, 0.070), 0.045], [Vector3(0, 0.178, 0.071), 0.043], [Vector3(0, 0.200, 0.066), 0.032], [Vector3(0, 0.213, 0.060), 0.010]]
		kit.tube(line.map(func(p): return p[0]), line.map(func(p): return p[1]), 18, func(r: int, c: int) -> Color:
			var round_ := cos(TAU * c / 18.0)             # which way a ring starts is the same all along
			return front if r >= 2 and r <= 6 and absf(c - 9.0) < (6.5 if r > 3 else 5.0) and round_ < 0.45 else back)
		kit.tube([Vector3(0, 0.170, 0.106), Vector3(0, 0.166, 0.146)], [0.011, 0.001], 6, Color("d99a35"))
		kit.tube([Vector3(0, 0.115, -0.08), Vector3(0, 0.125, -0.15), Vector3(0, 0.120, -0.21)], [0.020, 0.030, 0.026], 6, back.darkened(0.3), 0.25)
		for x in [-1.0, 1.0]:
			kit.ball(Vector3.ONE * 0.008, Vector3(x * 0.034, 0.184, 0.096), Color("15100e"), 8)
			kit.ball(Vector3.ONE * 0.003, Vector3(x * 0.038, 0.188, 0.102), Color("ffffff"), 5)
			kit.tube([Vector3(x * 0.022, 0.055, 0.01), Vector3(x * 0.024, 0.0, 0.02)], [0.005, 0.004], 5, Color("8a6034"))
		var wing := Kit.new(n + 9)
		for f in 5:
			var t := f / 4.0
			wing.leaf(Vector3(0.01, 0, 0.05 - t * 0.07), Vector3(1.0, 0.0, -0.15 - t * 1.1), Vector3.UP, lerpf(0.23, 0.12, t), 0.075, back.darkened(0.05 + 0.25 * t))
		var shut := Kit.new(n + 12)                  # wings folded along its sides, the tips crossed over the tail
		for x in [-1.0, 1.0]:
			shut.ball(Vector3(0.016, 0.038, 0.070), Vector3(x * 0.054, 0.118, -0.008), back.darkened(0.12), 12)
			shut.ball(Vector3(0.013, 0.024, 0.075), Vector3(x * 0.046, 0.114, -0.062), back.darkened(0.34), 10)
		_meshes[n] = [kit.mesh(Kit.cloth()), wing.mesh(Kit.cloth()), shut.mesh(Kit.cloth())]
	_body.mesh = _meshes[n][0]
	add_child(_body)
	for x in [1.0, -1.0]:
		var wing := MeshInstance3D.new()
		wing.mesh = _meshes[n][1]
		wing.position = Vector3(x * 0.045, 0.135, 0.02)
		wing.set_meta("side", x)
		_body.add_child(wing)
		_wings.append(wing)
	_shut.mesh = _meshes[n][2]
	_body.add_child(_shut)
	for node: MeshInstance3D in [_body, _shut] + _wings:
		node.visibility_range_end = 80.0
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scale = Vector3.ONE * 1.9                    # a thrush, so it reads from the ground

func come(perch: Array) -> void:
	_perch = perch
	_to = alive.spot(perch)
	var a := randf() * TAU
	_from = _to + Vector3(cos(a) * 45.0, 24.0, sin(a) * 45.0) if _mood == "come" else global_position
	_t = 0.0
	_long = maxf(_from.distance_to(_to) / 11.0, 0.8)
	_mood = "come"
	global_position = _from

func leave() -> void:
	if _mood == "go":
		return
	_mood = "go"
	_t = 0.0
	_from = global_position
	var away: Vector3 = ((global_position - alive.game.player.global_position) * Vector3(1, 0, 1)).normalized()
	_to = _from + away.rotated(Vector3.UP, randf_range(-0.7, 0.7)) * 55.0 + Vector3(0, 28.0, 0)
	_long = 5.0

func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	_time += delta
	var player: Vector3 = alive.game.player.global_position
	if _mood == "sit":
		_sit(delta, player)
		return
	_t += delta / _long
	var f := clampf(_t, 0.0, 1.0)
	var last := global_position
	if _mood == "come":
		_to = alive.spot(_perch)
		f = 1.0 - pow(1.0 - f, 1.7)
	else:
		f = f * f * 0.6 + f * 0.4
	global_position = _from.lerp(_to, f) + Vector3(0, sin(f * PI) * (2.5 if _mood == "come" else -1.0) + sin(_time * 5.0) * 0.12 * (1.0 - f), 0)
	var way := global_position - last
	if way.length() > 0.001:
		_body.rotation = Vector3(clampf(-way.normalized().y, -0.7, 0.5) * 0.6, atan2(way.x, way.z), 0)
	_flap(sin(_time * 27.0) * 0.95)
	if _t >= 1.0:
		if _mood == "go":
			queue_free()
			return
		_mood = "sit"
		_stay = randf_range(12.0, 40.0)
		_turn = _body.rotation.y
		_body.rotation = Vector3(0, _turn, 0)
		_hop = -randf_range(0.6, 2.0)
	elif _mood == "come" and player.distance_to(_to) < 6.0:
		leave()

func _sit(delta: float, player: Vector3) -> void:
	_stay -= delta
	if global_position.distance_to(player) < 7.0 or alive._busy():
		leave()
		return
	if _stay <= 0.0:
		var next: Array = alive.find_perch()
		if next.is_empty() or randf() < 0.4:
			leave()
		else:
			come(next)
		return
	global_position = alive.spot(_perch)
	_shut.visible = true
	for w: Node3D in _wings:
		w.visible = false
	_hop += delta
	if _hop > 0.0:
		var h := minf(_hop / 0.22, 1.0)          # a hop on the spot, to face another way
		_body.position.y = sin(h * PI) * 0.07
		_body.rotation.y = lerp_angle(_body.rotation.y, _turn, h)
		if h >= 1.0:
			_hop = -randf_range(0.7, 3.2)
			_turn += randf_range(-1.6, 1.6)
	else:
		_body.position.y = 0.0
	# pecks now and then
	_body.rotation.x = maxf(sin(_time * 11.0), 0.0) * 0.8 if sin(_time * 0.9) > 0.72 else 0.0

func _flap(up: float) -> void:
	_shut.visible = false
	for w: Node3D in _wings:
		w.visible = true
		var x: float = w.get_meta("side")
		w.scale = Vector3(x, 1, 1)
		w.rotation = Vector3(0, 0, x * up)
