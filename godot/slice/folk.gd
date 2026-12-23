extends Node3D
## One of the townsfolk: about as tall as you, made here, no two quite alike.
## They walk the road, stand and talk, and stop to look when you come near.

const Kit := preload("res://slice/kit.gd")
const SKINS := [Color("e2b08c"), Color("c98f68"), Color("a06a48"), Color("f0c8a8"), Color("875840")]
const CLOTH := [Color("a8483a"), Color("3f6796"), Color("c79a3c"), Color("5a7d48"), Color("7d5590"), Color("b8794a"), Color("4c7f82"), Color("8a6a4c")]
const HAIR := [Color("3a2618"), Color("7a4a24"), Color("c49a4e"), Color("1f1a1a"), Color("9a4a26"), Color("b9b4ac")]
const KINDS := 14                    # different people; the crowd repeats after that

static var _bodies := {}

var mood := "watch"                  # watch, walk, chat, cheer
var facing_spot := Vector3(0, 30, 0) # what they look at while they watch
var way: Curve3D                     # the road they walk
var along := 0.0
var aside := 0.0                     # to the left or right of the middle
var pace := 1.25
var game: Node

var _body := Node3D.new()
var _head := Node3D.new()
var _arms: Array = []
var _legs: Array = []
var _child := false
var _time := 0.0
var _step := 0.0
var _speed := 0.0
var _pause := 0.0
var _wave := 0.0
var _greeted := 0.0

func build(n: int) -> void:
	var k := n % KINDS
	if not _bodies.has(k):
		_bodies[k] = _make(k)
	var made: Dictionary = _bodies[k]
	_child = made.child
	_time = n * 1.37
	pace = made.pace * (0.9 + 0.02 * (n % 11))
	add_child(_body)
	_piece(made.body, _body, Vector3.ZERO)
	_head.position = Vector3(0, 1.38, 0)
	_body.add_child(_head)
	_piece(made.head, _head, Vector3.ZERO)
	for s in [-1.0, 1.0]:
		_arms.append(_piece(made.arm if s < 0.0 else made.arm2, _body, Vector3(s * 0.208, 1.225, 0)))
		_legs.append(_piece(made.leg, _body, Vector3(s * 0.1, 0.78, 0)))
	scale = Vector3.ONE * float(made.size) * (0.97 + 0.012 * (n % 6))

func _piece(mesh: Mesh, to: Node3D, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.visibility_range_end = 120.0
	if mesh.get_faces().size() < 1200:       # only the body throws a shadow
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(node)
	return node

# ---------- how they look ----------

static func _make(k: int) -> Dictionary:
	var kit := Kit.new(k + 40)
	var child := k % 7 == 5
	var old := k % 7 == 3
	var dress := k % 2 == 1
	var skin: Color = SKINS[(k * 3 + k / 5) % SKINS.size()]
	var top: Color = CLOTH[(k * 3) % CLOTH.size()]
	var low: Color = CLOTH[(k * 5 + 3) % CLOTH.size()].darkened(0.3)
	var hair: Color = HAIR[5] if old else HAIR[(k * 2 + 1) % 5]
	top = top.lerp(Color("9a8f80"), 0.28)
	low = low.lerp(Color("6a6058"), 0.3)
	var linen := Color("e6dcc4")
	var boots := Color("4a3020")
	var oval := Vector2(1.12, 0.82)
	var none := Transform3D()
	# ---- the body ----
	if dress:
		kit.turned([Vector2(0.33, 0.10), Vector2(0.35, 0.12), Vector2(0.29, 0.45), Vector2(0.22, 0.78), Vector2(0.165, 0.94)], 16, none, low if k % 4 == 1 else top, oval, 0.012)
		kit.turned([Vector2(0.165, 0.93), Vector2(0.19, 1.08), Vector2(0.205, 1.2), Vector2(0.17, 1.32), Vector2(0.07, 1.38)], 16, none, top, oval)
		if k % 4 == 1:                       # an apron, tied behind
			kit.box(Vector3(0.30, 0.62, 0.02), Kit.put(Vector3(0, 0.62, 0.232), Vector3(-0.17, 0, 0)), linen, true)
			kit.box(Vector3(0.22, 0.28, 0.02), Kit.put(Vector3(0, 1.07, 0.165), Vector3(0.08, 0, 0)), linen, true)
	elif old:
		kit.turned([Vector2(0.28, 0.08), Vector2(0.27, 0.4), Vector2(0.22, 0.85), Vector2(0.21, 1.15), Vector2(0.17, 1.31), Vector2(0.07, 1.38)], 16, none, top, oval, 0.01)
	else:
		kit.turned([Vector2(0.245, 0.62), Vector2(0.25, 0.64), Vector2(0.215, 0.80), Vector2(0.185, 0.93), Vector2(0.205, 1.12), Vector2(0.215, 1.22), Vector2(0.17, 1.33), Vector2(0.07, 1.38)], 16, none, top, oval)
		if k % 4 == 0:                       # a waistcoat
			for s in [-1.0, 1.0]:
				kit.turned([Vector2(0.2, 0.86), Vector2(0.215, 1.1), Vector2(0.222, 1.22), Vector2(0.19, 1.31)], 16, Kit.put(Vector3(s * 0.012, 0, -0.012)), low, oval)
	kit.turned([Vector2(0.19, 0.905), Vector2(0.2, 0.93), Vector2(0.19, 0.965)], 16, none, boots, oval)
	kit.box(Vector3(0.07, 0.07, 0.02), Kit.put(Vector3(0.0, 0.935, 0.165)), Color("cda545"), true)
	kit.turned([Vector2(0.11, 1.325), Vector2(0.095, 1.40)], 12, none, linen if k % 3 != 0 else top.lightened(0.15))   # collar
	kit.turned([Vector2(0.062, 1.32), Vector2(0.058, 1.46)], 10, none, skin)
	if k % 5 == 2:                           # a satchel
		kit.box(Vector3(0.09, 0.2, 0.24), Kit.put(Vector3(0.25, 0.80, 0)), PALE_LEATHER, true)
		kit.beam(Vector3(0.24, 0.88, 0.05), Vector3(-0.12, 1.33, 0.1), 0.035, PALE_LEATHER)
	var out := {"body": kit.mesh(Kit.material(0.0, 0.45)), "child": child, "size": 0.62 if child else 0.94 if old else 1.0, "pace": 2.1 if child else 0.75 if old else 1.25}
	# ---- the head: origin at the top of the neck ----
	kit = Kit.new(k + 90)
	var big := 1.18 if child else 1.0
	kit.base = Transform3D(Basis.from_scale(Vector3.ONE * big), Vector3.ZERO)
	kit.turned([Vector2(0.0, 0.015), Vector2(0.055, 0.02), Vector2(0.10, 0.065), Vector2(0.128, 0.13), Vector2(0.137, 0.20), Vector2(0.128, 0.265), Vector2(0.095, 0.32), Vector2(0.045, 0.35), Vector2(0, 0.355)], 16, none, skin, Vector2(0.96, 1.04))
	kit.ball(Vector3(0.02, 0.032, 0.03), Vector3(0, 0.155, 0.142), skin.darkened(0.06), 8)
	for s in [-1.0, 1.0]:
		kit.ball(Vector3(0.018, 0.034, 0.026), Vector3(s * 0.132, 0.17, 0.0), skin.darkened(0.06), 7)
		kit.ball(Vector3(0.021, 0.024, 0.012), Vector3(s * 0.05, 0.188, 0.126), Color("f4efe6"), 8)
		kit.ball(Vector3(0.012, 0.017, 0.009), Vector3(s * 0.048, 0.186, 0.135), Color("241a16"), 7)
		kit.box(Vector3(0.05, 0.012, 0.014), Kit.put(Vector3(s * 0.052, 0.226, 0.128), Vector3(-0.2, s * 0.3, -s * 0.1)), hair.darkened(0.15), true)
		kit.ball(Vector3(0.026, 0.02, 0.01), Vector3(s * 0.075, 0.12, 0.112), skin.lerp(Color("d8604a"), 0.25), 7)
	kit.box(Vector3(0.055, 0.010, 0.012), Kit.put(Vector3(0, 0.092, 0.122)), skin.lerp(Color("7a2a22"), 0.6), true)
	# hair: a cap set back on the skull, and what hangs from it
	kit.turned([Vector2(0.142, 0.17), Vector2(0.152, 0.23), Vector2(0.138, 0.30), Vector2(0.085, 0.36), Vector2(0, 0.38)], 14, Kit.put(Vector3(0, 0.012, -0.022), Vector3(-0.30, 0, 0)), hair, Vector2(0.99, 1.0), 0.02)
	if dress:
		kit.ball(Vector3(0.125, 0.15, 0.07), Vector3(0, 0.13, -0.10), hair, 12, 0.03)
		if k % 4 == 3:
			kit.ball(Vector3.ONE * 0.065, Vector3(0, 0.33, -0.12), hair, 10, 0.03)
	elif old or k % 4 == 2:                  # a beard
		var long := 0.17 if old else 0.09
		kit.ball(Vector3(0.10, long, 0.065), Vector3(0, 0.075 - long * 0.35, 0.085), hair, 12, 0.03)
		kit.ball(Vector3(0.05, 0.016, 0.02), Vector3(0, 0.115, 0.135), hair, 8)
	match k % 7:
		0, 4:                                # a straw hat
			kit.turned([Vector2(0.27, 0.262), Vector2(0.28, 0.268), Vector2(0.15, 0.285), Vector2(0.135, 0.37), Vector2(0.10, 0.40), Vector2(0, 0.405)], 18, Kit.put(Vector3(0, 0.012, -0.01), Vector3(-0.1, 0, 0)), Color("d2ae62"), Vector2.ONE, 0.012)
			kit.turned([Vector2(0.27, 0.258), Vector2(0.10, 0.262)], 18, Kit.put(Vector3(0, 0.012, -0.01), Vector3(-0.1, 0, 0)) * Transform3D(Basis.from_scale(Vector3(1, 1, 1)), Vector3.ZERO), Color("a8843f"))
			kit.turned([Vector2(0.151, 0.285), Vector2(0.144, 0.325)], 18, Kit.put(Vector3(0, 0.012, -0.01), Vector3(-0.1, 0, 0)), top.darkened(0.2))
		1:                                   # a bonnet
			kit.turned([Vector2(0.165, 0.19), Vector2(0.175, 0.24), Vector2(0.155, 0.32), Vector2(0.09, 0.385), Vector2(0, 0.40)], 14, Kit.put(Vector3(0, 0.0, -0.025), Vector3(-0.32, 0, 0)), linen, Vector2.ONE, 0.025)
		2:                                   # a felt cap
			kit.turned([Vector2(0.158, 0.25), Vector2(0.165, 0.28), Vector2(0.155, 0.33), Vector2(0.08, 0.37), Vector2(0, 0.375)], 14, Kit.put(Vector3(0.01, 0.0, 0.0), Vector3(-0.08, 0, -0.1)), low, Vector2.ONE, 0.03)
			kit.box(Vector3(0.17, 0.014, 0.09), Kit.put(Vector3(0, 0.272, 0.15), Vector3(0.15, 0, 0)), low.darkened(0.2), true)
		3:                                   # a hood thrown back
			kit.turned([Vector2(0.15, -0.03), Vector2(0.16, 0.03), Vector2(0.11, 0.06)], 14, none, top.darkened(0.15), Vector2(1.05, 0.95))
	out.head = kit.mesh(Kit.material(0.0, 0.3))
	# ---- arms hang from the shoulder, a little bent ----
	for s in 2:
		kit = Kit.new(k + 130)
		var elbow := Kit.put(Vector3(0, -0.27, 0), Vector3(-0.28, 0, 0))
		kit.turned([Vector2(0.058, -0.29), Vector2(0.06, -0.15), Vector2(0.066, -0.03), Vector2(0.05, 0.035), Vector2(0, 0.055)], 10, none, top)
		kit.turned([Vector2(0.05, -0.22), Vector2(0.062, -0.19), Vector2(0.058, 0.0), Vector2(0.03, 0.05)], 10, elbow, top if k % 3 != 1 else linen)
		kit.turned([Vector2(0.034, -0.27), Vector2(0.036, -0.2)], 8, elbow, skin)
		kit.ball(Vector3(0.036, 0.055, 0.045), elbow * Vector3(0, -0.30, 0.005), skin, 8)
		kit.ball(Vector3(0.014, 0.035, 0.014), elbow * Vector3(0.0, -0.285, 0.045), skin, 6)
		if s == 1 and k % 6 == 1:                # a basket on the arm
			var at := elbow * Vector3(0.03, -0.42, 0.02)
			kit.turned([Vector2(0.11, -0.08), Vector2(0.15, 0.06), Vector2(0.155, 0.07), Vector2(0.13, 0.05), Vector2(0, 0.045)], 12, Kit.put(at), Color("a37a42"), Vector2(0.8, 1.15))
			for b in 5:
				kit.ball(Vector3.ONE * 0.045, at + Vector3(sin(b * 1.3) * 0.06, 0.07, cos(b * 1.3) * 0.1), [Color("c8402e"), Color("d9a23a")][b % 2], 7)
			for b in 6:
				var a := PI * b / 6.0
				var c := PI * (b + 1) / 6.0
				kit.beam(at + Vector3(0, 0.05 + sin(a) * 0.14, cos(a) * 0.15), at + Vector3(0, 0.05 + sin(c) * 0.14, cos(c) * 0.15), 0.014, Color("7d5a2c"))
		if s == 1 and old:                       # a stick to lean on
			kit.beam(elbow * Vector3(0, -0.24, 0.05), elbow * Vector3(0, -0.24, 0.05) + Vector3(0, -0.72, 0.12), 0.03, Color("5d422a"))
		out["arm2" if s == 1 else "arm"] = kit.mesh(Kit.material(0.0, 0.45))
	# ---- a leg, from the hip ----
	kit = Kit.new(k + 170)
	kit.turned([Vector2(0.062, -0.55), Vector2(0.075, -0.4), Vector2(0.092, -0.1), Vector2(0.09, 0.05)], 10, none, low.darkened(0.1) if not dress else linen.darkened(0.2))
	kit.turned([Vector2(0.066, -0.74), Vector2(0.06, -0.62), Vector2(0.078, -0.47), Vector2(0.07, -0.46)], 10, none, boots)
	kit.ball(Vector3(0.062, 0.055, 0.125), Vector3(0, -0.735, 0.045), boots, 10)
	out.leg = kit.mesh(Kit.material(0.0, 0.45))
	return out

const PALE_LEATHER := Color("8a5f38")

# ---------- what they do ----------

func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_squared_to(global_position) > 130.0 * 130.0:
		return
	_time += delta
	_greeted -= delta
	_wave = maxf(_wave - delta, 0.0)
	var you: Vector3 = game.player.global_position - global_position if game != null and game.player != null else Vector3(0, 0, 99)
	var near := Vector2(you.x, you.z).length() < 5.5 and absf(you.y) < 3.0
	if near and _greeted <= 0.0 and mood != "cheer":
		_wave = 1.9
		_pause = maxf(_pause, 2.6)
		_greeted = 25.0
	if mood == "walk":
		_walk(delta, near)
	var look := facing_spot
	if near and _wave > 0.0 or mood == "walk" and _speed < 0.1 and near:
		look = game.player.camera.global_position
	if mood != "walk" or _wave > 0.0:
		_turn_to(look, delta)
	_pose(look, delta)

func _walk(delta: float, near: bool) -> void:
	_pause -= delta
	_speed = move_toward(_speed, 0.0 if _pause > 0.0 else absf(pace), delta * 3.0)
	if _speed <= 0.0:
		return
	var long := way.get_baked_length()
	along += signf(pace) * _speed * delta
	if along < 1.0 or along > long - 1.0:
		along = clampf(along, 1.0, long - 1.0)
		pace = -pace
		aside = -aside
		_pause = randf_range(2.0, 6.0)
	elif randf() < delta * 0.03:             # stops to look at him
		_pause = randf_range(2.0, 7.0)
	var ahead := way.sample_baked(clampf(along + signf(pace) * 0.6, 0.0, long)) - way.sample_baked(along)
	ahead.y = 0.0
	if ahead.length() < 0.01:
		return
	ahead = ahead.normalized()
	var want := way.sample_baked(along) + ahead.cross(Vector3.UP) * absf(aside)
	position = position.lerp(want, 1.0 - exp(-6.0 * delta)) if position.distance_to(want) < 4.0 else want
	if _wave <= 0.0:
		_turn_to(global_position + ahead * 5.0, delta)

func _turn_to(spot: Vector3, delta: float) -> void:
	var to := spot - global_position
	if Vector2(to.x, to.z).length() > 0.3:
		rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), 1.0 - exp(-5.0 * delta))

func _pose(look: Vector3, delta: float) -> void:
	_step += _speed * delta * (5.2 if not _child else 7.0) / maxf(scale.y, 0.4)
	var stride := clampf(_speed / 1.2, 0.0, 1.25)
	var swing := sin(_step)
	_legs[0].rotation.x = -swing * 0.55 * stride
	_legs[1].rotation.x = swing * 0.55 * stride
	var breath := sin(_time * 1.8)
	_body.position.y = absf(cos(_step)) * 0.035 * stride
	_body.rotation = Vector3(0.05 * stride, swing * 0.06 * stride, sin(_time * 0.7) * 0.015 * (1.0 - stride))
	var arms := [Vector3(swing * 0.5 * stride + breath * 0.02, 0, -0.09), Vector3(-swing * 0.5 * stride + breath * 0.02, 0, 0.09)]
	if mood == "chat":                       # talking with their hands, in turns
		var turn := maxf(sin(_time * 0.55), 0.0)
		arms[0] += Vector3(-0.75 - sin(_time * 3.7) * 0.25, 0, -0.15) * turn
		arms[1] += Vector3(-0.45 - sin(_time * 2.9 + 1.0) * 0.3, 0, 0.2) * turn
	elif mood == "cheer":
		_body.position.y += absf(sin(_time * 5.0)) * 0.12
		arms[0] = Vector3(0, 0, -2.6 - sin(_time * 9.0) * 0.25)
		arms[1] = Vector3(0, 0, 2.6 + sin(_time * 8.0) * 0.25)
	if _wave > 0.0:
		var up := smoothstep(0.0, 0.35, minf(_wave, 1.9 - _wave))
		arms[0] = (arms[0] as Vector3).lerp(Vector3(-0.25, 0, -2.45 - sin(_time * 11.0) * 0.28), up)
	for n in 2:
		_arms[n].rotation = arms[n]
	# the head follows what they look at, within reason
	var to: Vector3 = global_basis.orthonormalized().inverse() * (look - global_position - Vector3(0, 1.5 * scale.y, 0))
	var nod := clampf(-atan2(to.y, Vector2(to.x, to.z).length()), -0.6, 0.35)
	var side := clampf(atan2(to.x, to.z), -0.9, 0.9)
	if mood == "walk" and _wave <= 0.0:
		nod = 0.0
		side = sin(_time * 0.6) * 0.3
	elif mood == "chat":
		nod = 0.05 + sin(_time * 2.3) * 0.06
	_head.rotation = _head.rotation.lerp(Vector3(nod, side, sin(_time * 0.9) * 0.03), 1.0 - exp(-6.0 * delta))
