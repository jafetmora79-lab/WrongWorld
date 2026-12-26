extends Node3D
## A gargoyle: the evil wizard's stone, awake and up to no good. It flies through
## a list of orders and tells whoever listens what it has done. Faces +z.

signal did(what: String, spot: Vector3)

const Kit := preload("res://slice/kit.gd")
const Figure := preload("res://slice/figure.gd")
const Beast := preload("res://slice/beast.gd")
const STONE := Color("979aa4")
const DARK := Color("60626e")
const HIDE := Color("84475a")
const EMBER := Color(1.0, 0.42, 0.10, 0.0)      # alpha 0 glows

static var _mesh := {}

var home := Vector3.INF          # where it goes when it has had enough
var orders: Array = []            # {do, at or node, ...}, first one first
var velocity := Vector3.ZERO
var carrying: Node3D = null
var gone := false
var _pitch := Node3D.new()        # the body, tipped up when it sits
var _head := Node3D.new()
var _wings: Array = []            # [inner, outer] left and right
var _limbs: Array = []            # arms, then legs
var _tail := Node3D.new()
var _time := randf() * 9.0
var _beat := 0.0
var _sat := 0.0                   # 0 flying, 1 perched
var _on := 0.0                    # seconds on this order
var _tore := 0.0
var fright := 0.0                 # 1 and it has had enough
var scared := false
var _shock := 0.0                 # tumbling, just after
var _skin: Beast                  # the sculpted one, when there is one

func _ready() -> void:
	if _mesh.is_empty():
		_carve()
	add_child(_pitch)
	_add(_pitch, "body")
	_head.position = Vector3(0, 0.17, 0.56)
	_add(_head, "head")
	_pitch.add_child(_head)
	_tail.position = Vector3(0, 0.0, -0.46)
	_add(_tail, "tail")
	_pitch.add_child(_tail)
	for x: float in [1.0, -1.0]:
		var inner := Node3D.new()
		var outer := Node3D.new()
		inner.position = Vector3(x * 0.13, 0.20, 0.24)
		outer.position = Vector3(x * 1.0, 0, 0.12)
		_add(inner, "inner%d" % x)
		_add(outer, "outer%d" % x)
		inner.add_child(outer)
		_pitch.add_child(inner)
		_wings.append([inner, outer, x])
	for z: float in [1.0, -1.0]:
		for x: float in [1.0, -1.0]:
			var limb := Node3D.new()
			limb.position = Vector3(x * 0.20, -0.02, 0.32) if z > 0.0 else Vector3(x * 0.15, -0.06, -0.34)
			_add(limb, "arm" if z > 0.0 else "leg")
			_pitch.add_child(limb)
			_limbs.append(limb)
	if Figure.sculpted:
		_skin = Beast.new()
		add_child(_skin)
		_skin.dress("gargoyle", [["Body", "", _pitch], ["Head", "Body", _head], ["Tail", "Body", _tail], ["InnerL", "Body", _wings[0][0]], ["OuterL", "InnerL", _wings[0][1]], ["ArmL", "Body", _limbs[0]], ["LegL", "Body", _limbs[2]],
			["InnerR", "Body", _wings[1][0]], ["OuterR", "InnerR", _wings[1][1]], ["ArmR", "Body", _limbs[1]], ["LegR", "Body", _limbs[3]]])

func _add(to: Node3D, part: String) -> void:
	if Figure.sculpted:
		if not part in ["body", "head"]:
			return
		part += "_glow"
	var node := MeshInstance3D.new()
	node.mesh = _mesh[part]
	to.add_child(node)

static func _make(part: String, draw: Callable) -> void:
	var kit := Kit.new(hash(part) % 999)
	draw.call(kit)
	_mesh[part] = kit.mesh(Kit.cloth())

static func _rock(r: int, c: int) -> Color:
	return STONE.lerp(DARK, 0.5 + 0.5 * sin(c * 2.1 + r * 1.3) * sin(r * 2.7 - c * 0.9))

static func _claws(kit: Kit, at: Vector3) -> void:
	for n in 3:
		var x := (n - 1) * 0.038
		kit.tube([at + Vector3(x * 0.6, 0.01, 0.0), at + Vector3(x, 0.0, 0.07), at + Vector3(x * 1.2, -0.035, 0.115)], [0.026, 0.022, 0.014], 7, STONE)
		kit.tube([at + Vector3(x * 1.2, -0.028, 0.105), at + Vector3(x * 1.25, -0.055, 0.135), at + Vector3(x * 1.25, -0.105, 0.130)], [0.014, 0.011, 0.001], 6, Color("23222a"))

static func _carve() -> void:
	_make("head_glow", func(kit: Kit):           # all of the sculpted one that shines
		for x in [-1.0, 1.0]:
			kit.ball(Vector3(0.024, 0.014, 0.016), Vector3(x * 0.070, 0.062, 0.212), EMBER, 9))
	_make("body_glow", func(kit: Kit):
		for crack in [[Vector3(0.250, 0.238, 0.28), Vector3(0.272, 0.200, 0.21), Vector3(0.200, 0.205, 0.10)], [Vector3(-0.20, 0.270, 0.32), Vector3(-0.232, 0.244, 0.22), Vector3(-0.150, 0.222, 0.06)]]:
			kit.tube(crack, [0.006, 0.012, 0.004], 5, EMBER))
	_make("body", func(kit: Kit):
		kit.tube([Vector3(0, -0.02, -0.56), Vector3(0, 0.0, -0.46), Vector3(0, 0.02, -0.30), Vector3(0, 0.03, -0.12), Vector3(0, 0.06, 0.08), Vector3(0, 0.09, 0.26), Vector3(0, 0.12, 0.40), Vector3(0, 0.16, 0.52), Vector3(0, 0.18, 0.60)], [0.04, 0.12, 0.165, 0.150, 0.205, 0.245, 0.200, 0.125, 0.09], 16, _rock)
		for x in [-1.0, 1.0]:                    # chest and haunches
			kit.ball(Vector3(0.115, 0.085, 0.13), Vector3(x * 0.095, -0.045, 0.27), STONE, 12)
			kit.ball(Vector3(0.110, 0.115, 0.12), Vector3(x * 0.185, 0.10, 0.30), _rock(int(x), 2), 12)
			kit.ball(Vector3(0.090, 0.105, 0.14), Vector3(x * 0.125, -0.02, -0.34), _rock(3, int(x)), 12)
		for n in 9:                              # spikes down the back
			var z := 0.44 - n * 0.115
			var high := 0.075 + 0.05 * sin(PI * n / 8.0)
			var y: float = [0.30, 0.33, 0.29, 0.25, 0.20, 0.18, 0.185, 0.17, 0.11][n]
			kit.tube([Vector3(0, y - 0.05, z), Vector3(0, y + high * 0.5, z - 0.03), Vector3(0, y + high, z - 0.085)], [0.038, 0.022, 0.001], 6, DARK)
		for crack in [[Vector3(0.16, 0.23, 0.32), Vector3(0.20, 0.17, 0.18), Vector3(0.17, 0.16, 0.06)], [Vector3(-0.12, 0.27, 0.28), Vector3(-0.17, 0.20, 0.12), Vector3(-0.12, 0.18, -0.06)], [Vector3(0.08, -0.12, 0.33), Vector3(0.0, -0.135, 0.24), Vector3(0.06, -0.12, 0.15)]]:
			kit.tube(crack, [0.006, 0.010, 0.004], 5, EMBER))
	_make("head", func(kit: Kit):
		kit.ball(Vector3(0.130, 0.120, 0.140), Vector3(0, 0.05, 0.08), STONE, 14)
		kit.ball(Vector3(0.135, 0.045, 0.075), Vector3(0, 0.095, 0.165), DARK, 12)                   # the brow
		kit.tube([Vector3(0, 0.045, 0.12), Vector3(0, 0.020, 0.24), Vector3(0, 0.012, 0.315)], [0.095, 0.070, 0.045], 12, _rock, 0.8)
		kit.tube([Vector3(0, -0.035, 0.08), Vector3(0, -0.075, 0.20), Vector3(0, -0.070, 0.30)], [0.075, 0.055, 0.030], 12, DARK, 0.6)
		kit.ball(Vector3(0.052, 0.018, 0.09), Vector3(0, -0.035, 0.21), Color("3a0f12"), 10)
		for x in [-1.0, 1.0]:
			kit.ball(Vector3(0.026, 0.017, 0.018), Vector3(x * 0.060, 0.072, 0.200), EMBER, 9)
			kit.tube([Vector3(x * 0.085, 0.13, 0.08), Vector3(x * 0.155, 0.225, 0.05), Vector3(x * 0.185, 0.315, -0.03), Vector3(x * 0.150, 0.390, -0.12)], [0.042, 0.034, 0.021, 0.001], 9, func(r: int, c: int) -> Color: return Color("2e2c35") if (r + c) % 2 else Color("3d3a45"))
			kit.tube([Vector3(x * 0.115, 0.05, 0.05), Vector3(x * 0.215, 0.085, 0.0), Vector3(x * 0.285, 0.125, -0.06)], [0.042, 0.030, 0.001], 7, _rock, 0.4)
			kit.ball(Vector3(0.011, 0.009, 0.012), Vector3(x * 0.022, 0.034, 0.306), Color("23222a"), 6)
			for n in 3:                          # teeth, the front ones worst
				var long: float = [0.062, 0.034, 0.028][n]
				kit.tube([Vector3(x * (0.030 + n * 0.012), -0.012, 0.300 - n * 0.045), Vector3(x * (0.031 + n * 0.012), -0.012 - long, 0.306 - n * 0.045)], [0.011, 0.001], 6, Color("e6dcc2"))
			kit.tube([Vector3(x * 0.034, -0.055, 0.285), Vector3(x * 0.038, 0.008, 0.300)], [0.010, 0.001], 6, Color("e6dcc2")))
	_make("tail", func(kit: Kit):
		kit.tube([Vector3(0, 0, 0.08), Vector3(0, -0.02, -0.18), Vector3(0, -0.02, -0.42), Vector3(0, 0.05, -0.66), Vector3(0, 0.14, -0.84)], [0.085, 0.060, 0.042, 0.030, 0.022], 9, _rock)
		for x in [-1.0, 1.0]:
			kit.tube([Vector3(0, 0.13, -0.82), Vector3(x * 0.075, 0.17, -0.92), Vector3(0, 0.23, -1.06)], [0.012, 0.040, 0.001], 6, DARK, 0.4))
	_make("arm", func(kit: Kit):
		kit.tube([Vector3(0, 0.05, 0), Vector3(0, -0.08, -0.03), Vector3(0, -0.24, -0.06), Vector3(0, -0.36, 0.02), Vector3(0, -0.46, 0.08)], [0.075, 0.080, 0.050, 0.055, 0.035], 10, _rock)
		_claws(kit, Vector3(0, -0.47, 0.08)))
	_make("leg", func(kit: Kit):
		kit.tube([Vector3(0, 0.03, 0), Vector3(0, -0.10, 0.06), Vector3(0, -0.24, 0.05), Vector3(0, -0.34, -0.06), Vector3(0, -0.46, -0.02)], [0.095, 0.095, 0.058, 0.045, 0.036], 10, _rock)
		_claws(kit, Vector3(0, -0.47, -0.02)))
	for x: float in [1.0, -1.0]:
		for outer in [false, true]:
			_make(("outer%d" if outer else "inner%d") % x, func(kit: Kit):
				var long := 1.35 if outer else 1.0
				var grid := []
				for r in 7:
					var f := r / 6.0               # from the back edge to the front
					var row := PackedVector3Array()
					for c in 13:
						var u := c / 12.0
						var front := 0.12 * u if not outer else 0.06 * sin(PI * u) - 0.62 * u * u
						var back := -0.62 - 0.10 * u + 0.13 * absf(sin(PI * u * 2.0)) if not outer else -0.84 + 0.16 * absf(sin(PI * u * 3.0)) + 0.10 * u
						row.append(Vector3(x * u * long, -0.05 * sin(PI * f) * sin(PI * u), lerpf(minf(back, front - 0.002), front, f)))
					grid.append(row)
				kit.surface(grid, func(r: int, c: int) -> Color: return HIDE.lerp(DARK, 0.35 + 0.35 * sin(c * 1.6) * (1.0 - r / 6.0)), false)
				if outer:                        # finger bones
					for f in [0.334, 0.667, 1.0]:
						var tip := Vector3(x * f * long, 0, -0.84 + 0.10 * f)
						kit.tube([Vector3.ZERO, Vector3(x * f * long * 0.55, 0.045, tip.z * 0.30), tip], [0.026, 0.018, 0.004], 7, STONE)
				else:
					kit.tube([Vector3.ZERO, Vector3(x * 0.5, 0.03, 0.09), Vector3(x, 0, 0.12)], [0.052, 0.040, 0.034], 9, _rock)
					kit.tube([Vector3(x, 0, 0.10), Vector3(x * 1.01, 0.05, 0.19), Vector3(x * 0.98, 0.04, 0.29)], [0.028, 0.018, 0.001], 6, Color("23222a")))

# ---------- flying ----------

## Water in the face. True when that was the last straw.
func soak(much: float) -> bool:
	if scared:
		return false
	fright += much
	velocity += Vector3(randf_range(-1, 1), randf_range(-0.4, 1), randf_range(-1, 1)) * 30.0 * much
	return fright >= 1.0

## Off home, head over heels, and away from whoever did that.
func scare(from: Vector3) -> void:
	scared = true
	_shock = 1.0
	_sat = 0.0
	var away := ((global_position - from) * Vector3(1, 0, 1)).normalized()
	velocity = away * 24.0 + Vector3(0, 9, 0)
	orders = [{"do": "leave", "at": home if home != Vector3.INF else global_position + away * 190.0 + Vector3(0, 75, 0)}]
	_on = 0.0

func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	_time += delta
	_on += delta
	var sitting := false
	fright = maxf(fright - delta * 0.12, 0.0)
	_shock = move_toward(_shock, 0.0, delta * 0.8)
	if not orders.is_empty():
		var now: Dictionary = orders[0]
		var goal: Vector3 = now.get("at", Vector3.ZERO)
		if now.has("node") and is_instance_valid(now.node):
			goal = now.node.global_position + Vector3(0, now.get("up", 0.0), 0)
		match now.do:
			"circle":
				var a: float = _on * 14.0 / now.wide + now.get("from", 0.0)
				_steer(goal + Vector3(cos(a), 0, sin(a)) * now.wide + Vector3(0, sin(_time) * 1.5, 0), 14.0, delta)
				if _on > now.time:
					_next()
			"perch":
				var off := global_position.distance_to(goal)
				if off < 0.6 or _sat > 0.0:
					sitting = true
					global_position = global_position.lerp(goal, 1.0 - exp(-8.0 * delta))
					velocity = Vector3.ZERO
					rotation.y = lerp_angle(rotation.y, now.turn, 1.0 - exp(-6.0 * delta))
					_tore += delta
					if _tore > 1.3:
						_tore = 0.0
						did.emit("tear", goal)
					if _on > now.time + 6.0 or _sat >= 1.0 and _tore == 0.0 and _on > now.time:
						did.emit("left", goal)
						velocity = Vector3(0, 7, 0)
						sitting = false
						_sat = 0.0
						_next()
				else:
					_on = 0.0
					_steer(goal + Vector3(0, minf(off * 0.25, 8.0), 0), clampf(off * 1.6, 2.5, 15.0), delta)
			_:                                   # go, swoop, snatch, leave
				var flat := Vector2(goal.x - global_position.x, goal.z - global_position.z).length()
				var low: bool = now.do in ["swoop", "snatch"]
				_steer(goal + Vector3(0, minf(maxf(flat - 5.0, 0.0) * 0.45, 14.0) if low else 0.0, 0), 27.0 if scared else now.get("speed", 17.0), delta)
				if global_position.distance_to(goal) < (2.4 if low else 6.0) or _on > 14.0:
					if now.do == "snatch" and is_instance_valid(now.node) and global_position.distance_to(goal) < 2.5:
						carrying = now.node
					did.emit(now.do, goal)
					if now.do == "leave":
						gone = true
					velocity.y = maxf(velocity.y, 7.0) if low else velocity.y
					_next()
	_sat = move_toward(_sat, 1.0 if sitting else 0.0, delta * 2.5)
	_flap(delta)
	if carrying != null and is_instance_valid(carrying):
		carrying.global_position = _limbs[2].global_transform * Vector3(-0.1, -0.72, 0)

func _next() -> void:
	orders.pop_front()
	_on = 0.0

func _steer(to: Vector3, speed: float, delta: float) -> void:
	var want := (to - global_position).normalized() * speed
	velocity = velocity.lerp(want, 1.0 - exp(-2.6 * delta))
	global_position += velocity * delta
	var flat := Vector2(velocity.x, velocity.z)
	if flat.length() > 0.5:
		var way := atan2(velocity.x, velocity.z)
		var turn := wrapf(way - rotation.y, -PI, PI)
		rotation.y = lerp_angle(rotation.y, way, 1.0 - exp(-5.0 * delta))
		rotation.z = lerpf(rotation.z, clampf(-turn * 1.4, -0.9, 0.9), 1.0 - exp(-4.0 * delta))
		rotation.x = lerpf(rotation.x, clampf(-velocity.y / 14.0, -0.6, 0.8), 1.0 - exp(-5.0 * delta))

func _flap(delta: float) -> void:
	var climb := clampf(velocity.y / 7.0, -1.0, 1.0)
	_beat += delta * (lerpf(5.0, 10.5, clampf(0.5 + climb * 0.5, 0.0, 1.0)) + (6.0 if scared else 0.0) + fright * 5.0)
	var much := lerpf(0.22, 0.72, clampf(0.55 + climb * 0.6, 0.0, 1.0)) * (1.0 - _sat)
	var up := sin(_beat)
	if _sat > 0.0:
		rotation.x = lerpf(rotation.x, 0.0, _sat)
		rotation.z = lerpf(rotation.z, 0.0, _sat)
	var rip := sin(clampf(_tore / 0.5, 0.0, 1.0) * PI) * _sat         # both fists down into the roof
	_pitch.rotation.x = lerpf(-0.12, -0.85 + rip * 0.55, _sat)
	_pitch.rotation.z = _shock * _shock * TAU * 2.0          # twice round
	_pitch.position.y = -cos(_beat) * 0.10 * (1.0 - _sat) + 0.62 * _sat
	_head.rotation = Vector3(lerpf(0.10, 0.75 - rip * 0.2, _sat), sin(_time * 1.3) * 0.35 * (0.4 + _sat), 0)
	_tail.rotation = Vector3(sin(_beat - 1.2) * 0.12 + 0.5 * _sat, sin(_time * 2.1) * 0.35, 0)
	for wing: Array in _wings:
		var x: float = wing[2]
		wing[0].rotation = Vector3(0, x * 0.95 * _sat, x * (0.12 + up * much + 0.75 * _sat + sin(_time * 1.7) * 0.05 * _sat))
		wing[1].rotation = Vector3(0, x * 1.15 * _sat, x * (-0.10 + sin(_beat - 0.9) * much * 1.05 - 0.35 * _sat))
	for n in 4:
		var x := 1.0 if n % 2 == 0 else -1.0
		if n < 2:
			_limbs[n].rotation = Vector3(lerpf(0.75, -0.65 - sin(_time * 2.0 + n) * 0.1 + rip * 1.1, _sat), 0, x * 0.15)
		else:
			_limbs[n].rotation = Vector3(lerpf(0.95 + sin(_beat) * 0.08, 0.55, _sat), 0, x * 0.18)
	if _skin != null:
		_skin.follow()
