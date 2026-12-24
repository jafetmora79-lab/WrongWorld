extends Node3D
## The evil wizard's dragon: one skin over a chain of bones, so the neck and
## tail bend and the wings beat like cloth. Faces +z, about 13 long and 14 across
## before it is scaled up. Whoever stages the scene moves it and sets the
## handful of wishes below; it does the rest itself.

const Kit := preload("res://slice/kit.gd")
const Figure := preload("res://slice/figure.gd")
const BACK := Color("571524")
const FLANK := Color("8c2430")
const BELLY := Color("d09a5c")
const HORN := Color("cdb994")
const DARK := Color("20141c")
const SKIN := Color("b23a24")
const EMBER := Color(1.0, 0.70, 0.16, 0.0)      # alpha 0 glows
const TAIL := 8
const NECK := 5
const HEAD_AT := 4.1

static var _mesh: ArrayMesh

var beat := 5.0                   # how fast the wings go
var much := 0.75                  # how far
var sweep := 0.0                  # 0 spread wide, 1 folded back
var jaw := 0.0                    # 0 shut, 1 wide open
var watch := Vector3.INF          # what it looks at
var limp := 0.0                   # knocked silly
var skeleton := Skeleton3D.new()
var _ids := {}
var _spots := {}                  # bone -> where it is at rest
var _time := 0.0
var _phase := 0.0
var _aim := Vector2.ZERO          # yaw and pitch of the neck

func _ready() -> void:
	_bone("Hips", "", Vector3(0, 0, -0.2))
	_bone("Chest", "Hips", Vector3(0, 0, -0.1))
	for n in TAIL:
		_bone("T%d" % n, "Hips" if n == 0 else "T%d" % (n - 1), Vector3(0, 0, -1.4 - n * 0.85))
	for n in NECK:
		_bone("N%d" % n, "Chest" if n == 0 else "N%d" % (n - 1), Vector3(0, 0, 1.4 + n * 0.54))
	_bone("Head", "N%d" % (NECK - 1), Vector3(0, 0, HEAD_AT))
	_bone("Jaw", "Head", Vector3(0, -0.10, HEAD_AT + 0.05))
	for side: String in ["L", "R"]:
		var x := 1.0 if side == "L" else -1.0
		_bone("W1" + side, "Chest", Vector3(x * 0.5, 0.42, 0.95))
		_bone("W2" + side, "W1" + side, Vector3(x * 2.1, 0.42, 0.70))
		_bone("W3" + side, "W2" + side, Vector3(x * 3.7, 0.42, 1.35))
		_bone("A1" + side, "Chest", Vector3(x * 0.52, -0.25, 0.95))
		_bone("A2" + side, "A1" + side, Vector3(x * 0.66, -0.95, 0.75))
		_bone("L1" + side, "Hips", Vector3(x * 0.46, -0.15, -1.05))
		_bone("L2" + side, "L1" + side, Vector3(x * 0.66, -0.98, -0.75))
	add_child(skeleton)
	if _mesh == null:
		_mesh = _eyes() if Figure.sculpted else _grow()
	if Figure.sculpted:                          # the sculpted one, on the same bones
		var made: Dictionary = Figure._sculpt("dragon")
		var skin_ := MeshInstance3D.new()
		skin_.mesh = made.mesh
		skin_.skin = made.skin
		skin_.extra_cull_margin = 8.0
		skeleton.add_child(skin_)
		skin_.skeleton = NodePath("..")
	var body := MeshInstance3D.new()
	body.mesh = _mesh
	skeleton.add_child(body)
	body.skin = skeleton.create_skin_from_rest_transforms()
	body.skeleton = NodePath("..")
	body.extra_cull_margin = 8.0

func _bone(name_: String, above: String, at: Vector3) -> void:
	var n := skeleton.add_bone(name_)
	_ids[name_] = n
	_spots[name_] = at
	if above != "":
		skeleton.set_bone_parent(n, _ids[above])
	skeleton.set_bone_rest(n, Transform3D(Basis(), at - (_spots[above] if above != "" else Vector3.ZERO)))
	skeleton.reset_bone_pose(n)

# ---------- what it is made of ----------

func _two(a: String, b: String, f: float) -> Array:
	return [PackedInt32Array([_ids[a], _ids[b], 0, 0]), PackedFloat32Array([1.0 - f, f, 0, 0])]

func _only(a: String) -> Callable:
	return func(_p: Vector3) -> Array: return _two(a, a, 0.0)

## Which two bones of the back hold a place, by how far along it is.
func _along(p: Vector3) -> Array:
	var order := []
	for n in range(TAIL - 1, -1, -1):
		order.append(["T%d" % n, -1.4 - n * 0.85 - 0.42])
	order.append(["Hips", -0.75])
	order.append(["Chest", 0.60])
	for n in NECK:
		order.append(["N%d" % n, 1.67 + n * 0.54])
	order.append(["Head", HEAD_AT + 0.10])
	if p.z <= order[0][1]:
		return _two(order[0][0], order[0][0], 0.0)
	for n in order.size() - 1:
		if p.z < order[n + 1][1]:
			return _two(order[n][0], order[n + 1][0], (p.z - order[n][1]) / (order[n + 1][1] - order[n][1]))
	return _two("Head", "Head", 0.0)

func _wing_bones(p: Vector3) -> Array:
	var side := "L" if p.x > 0.0 else "R"
	var x := absf(p.x)
	if x < 1.2:
		return _two("Chest", "W1" + side, smoothstep(0.38, 0.75, x))
	if x < 2.9:
		return _two("W1" + side, "W2" + side, smoothstep(1.8, 2.4, x))
	return _two("W2" + side, "W3" + side, smoothstep(3.4, 4.0, x))

## An oval hull along z: rows of [z, height of the middle, half width, half height].
func _hull(kit: Kit, rows: Array, sides: int, paint: Callable) -> void:
	var grid := []
	for row: Array in rows:
		var ring := PackedVector3Array()
		for s in sides + 1:
			var a := TAU * (s % sides) / sides
			ring.append(Vector3(-sin(a) * row[2], row[1] + cos(a) * row[3], row[0]))
		grid.append(ring)
	kit.surface(grid, paint)

## All that shines on the sculpted one.
func _eyes() -> ArrayMesh:
	var kit := Kit.new(66)
	kit.base = Kit.put(Vector3(0, 0, HEAD_AT))
	kit.skin = _only("Head")
	for x: float in [1.0, -1.0]:
		kit.ball(Vector3(0.060, 0.064, 0.104), Vector3(x * 0.300, 0.150, 0.46), EMBER, 14)
		kit.ball(Vector3(0.022, 0.054, 0.022), Vector3(x * 0.348, 0.152, 0.485), Color("150608"), 8)
	return kit.mesh(Kit.cloth())

func _grow() -> ArrayMesh:
	var kit := Kit.new(66)
	_grow_body(kit)
	_grow_head(kit)
	for x: float in [1.0, -1.0]:
		_grow_wing(kit, x)
		_grow_legs(kit, x)
	return kit.mesh(Kit.cloth())

func _thick(z: float) -> Vector2:                # half width and half height of the trunk
	var marks := [[-8.2, 0.02, 0.02], [-7.2, 0.07, 0.07], [-5.4, 0.15, 0.16], [-3.6, 0.27, 0.29], [-2.2, 0.43, 0.46], [-1.2, 0.60, 0.62], [-0.3, 0.58, 0.60],
		[0.6, 0.74, 0.78], [1.2, 0.66, 0.70], [1.8, 0.44, 0.50], [2.6, 0.31, 0.36], [3.4, 0.255, 0.29], [4.1, 0.25, 0.26]]
	for n in marks.size() - 1:
		if z <= marks[n + 1][0]:
			var f := smoothstep(marks[n][0], marks[n + 1][0], z)
			return Vector2(lerpf(marks[n][1], marks[n + 1][1], f), lerpf(marks[n][2], marks[n + 1][2], f))
	return Vector2(0.25, 0.26)

func _grow_body(kit: Kit) -> void:
	kit.skin = _along
	var rows := []
	for n in 74:
		var z := lerpf(-8.2, 4.12, n / 73.0)
		var t := _thick(z)
		var plate := 1.0 + (0.035 if n % 2 == 0 else -0.02)          # bands, like armour
		rows.append([z, 0.0, t.x * plate, t.y * plate])
	_hull(kit, rows, 22, func(r: int, c: int) -> Color:
		var low := -cos(TAU * c / 22.0)          # 1 under the belly
		if low > 0.72:
			return BELLY if r % 2 == 0 else Color(BELLY * 0.72, 1.0)
		var scale_ := 0.84 + 0.30 * float((r + c) % 2) * (0.6 + 0.4 * sin(r * 1.7 + c))
		return Color(BACK.lerp(FLANK, smoothstep(-0.7, 0.55, low)) * scale_, 1.0))
	for n in 34:                                 # blades down the whole back, tallest at the shoulders
		var z := 3.85 - n * 0.345
		var t := _thick(z)
		var tall := 0.17 + 0.26 * exp(-pow((z - 0.9) / 1.7, 2.0)) + 0.05 * exp(-pow((z - 3.2) / 0.7, 2.0))
		tall *= smoothstep(-8.2, -5.8, z)
		kit.tube([Vector3(0, t.y * 0.86, z + 0.05), Vector3(0, t.y + tall * 0.55, z - 0.07), Vector3(0, t.y + tall, z - 0.26)], [0.11 * (0.4 + tall), 0.10 * (0.4 + tall), 0.002], 6, func(r: int, _c: int) -> Color: return DARK.lerp(HORN, 0.10 + 0.32 * r), 0.42)
	for x: float in [1.0, -1.0]:                  # and the spade at the end of the tail
		kit.tube([Vector3(0, 0, -7.75), Vector3(x * 0.30, 0.0, -8.15), Vector3(x * 0.16, 0, -8.55), Vector3(0, 0, -8.95)], [0.04, 0.16, 0.10, 0.002], 7, DARK, 0.35)
		kit.ball(Vector3(0.34, 0.46, 0.55), Vector3(x * 0.42, 0.14, 0.85), FLANK, 14)        # shoulder
		kit.ball(Vector3(0.28, 0.44, 0.52), Vector3(x * 0.40, -0.05, -0.98), FLANK, 14)      # haunch

func _grow_head(kit: Kit) -> void:
	kit.base = Kit.put(Vector3(0, 0, HEAD_AT))
	kit.skin = _only("Head")
	_hull(kit, [[-0.30, 0.0, 0.23, 0.25], [0.0, 0.05, 0.32, 0.29], [0.22, 0.09, 0.37, 0.28], [0.42, 0.09, 0.34, 0.24], [0.62, 0.05, 0.265, 0.185], [0.85, 0.02, 0.225, 0.15], [1.08, 0.01, 0.21, 0.135], [1.24, 0.0, 0.18, 0.12], [1.36, -0.02, 0.10, 0.075], [1.40, -0.03, 0.005, 0.005]], 20,
		func(r: int, c: int) -> Color:
			var low := -cos(TAU * c / 20.0)
			return Color(BACK.lerp(FLANK, smoothstep(-0.9, 0.6, low)) * (0.86 + 0.26 * float((r + c) % 2)), 1.0) if low < 0.82 else Color("5c1016"))
	for x: float in [1.0, -1.0]:
		kit.ball(Vector3(0.075, 0.066, 0.105), Vector3(x * 0.292, 0.155, 0.46), EMBER, 14)
		kit.ball(Vector3(0.024, 0.060, 0.020), Vector3(x * 0.352, 0.157, 0.505), Color("150608"), 8)
		# a brow that makes it look as wicked as it is
		kit.tube([Vector3(x * 0.20, 0.17, 0.80), Vector3(x * 0.29, 0.235, 0.58), Vector3(x * 0.345, 0.285, 0.36), Vector3(x * 0.33, 0.33, 0.10), Vector3(x * 0.34, 0.42, -0.12)], [0.035, 0.066, 0.078, 0.066, 0.004], 9, Color(BACK * 0.75, 1.0))
		# horns
		kit.tube([Vector3(x * 0.19, 0.24, 0.10), Vector3(x * 0.31, 0.45, -0.18), Vector3(x * 0.42, 0.60, -0.55), Vector3(x * 0.44, 0.66, -0.95), Vector3(x * 0.36, 0.82, -1.35)], [0.115, 0.100, 0.074, 0.045, 0.003], 11, func(r: int, _c: int) -> Color: return HORN.lerp(DARK, 0.75 - r * 0.17))
		kit.tube([Vector3(x * 0.30, 0.02, 0.02), Vector3(x * 0.47, 0.05, -0.22), Vector3(x * 0.56, 0.10, -0.55)], [0.075, 0.052, 0.002], 8, HORN)
		kit.tube([Vector3(x * 0.30, -0.10, 0.04), Vector3(x * 0.42, -0.14, -0.14), Vector3(x * 0.47, -0.17, -0.36)], [0.055, 0.036, 0.002], 8, HORN)
		kit.tube([Vector3(x * 0.10, 0.11, 1.10), Vector3(x * 0.125, 0.145, 1.20), Vector3(x * 0.105, 0.115, 1.29)], [0.020, 0.036, 0.016], 8, FLANK)
		kit.ball(Vector3(0.020, 0.017, 0.024), Vector3(x * 0.128, 0.122, 1.258), Color("150608"), 8)
		for n in 9:                              # teeth
			var z := 1.27 - n * 0.095
			var out: float = [0.105, 0.155, 0.185, 0.198, 0.205, 0.213, 0.224, 0.236, 0.25][n]
			var long: float = [0.13, 0.20, 0.11, 0.09, 0.14, 0.10, 0.08, 0.07, 0.06][n]
			kit.tube([Vector3(x * out, -0.045, z), Vector3(x * out * 1.03, -0.07 - long * 0.5, z + 0.012), Vector3(x * out, -0.06 - long, z - 0.008)], [0.027, 0.020, 0.001], 6, Color("f0e4c6"))
	kit.tube([Vector3(0, 0.13, 1.20), Vector3(0, 0.24, 1.18), Vector3(0, 0.36, 1.08)], [0.055, 0.036, 0.002], 7, HORN)
	kit.skin = _only("Jaw")
	_hull(kit, [[-0.10, -0.12, 0.20, 0.12], [0.12, -0.17, 0.285, 0.115], [0.40, -0.19, 0.265, 0.095], [0.70, -0.185, 0.205, 0.075], [0.98, -0.175, 0.175, 0.066], [1.15, -0.17, 0.13, 0.055], [1.24, -0.165, 0.06, 0.03], [1.27, -0.16, 0.005, 0.005]], 18,
		func(r: int, c: int) -> Color:
			var up := cos(TAU * c / 18.0)
			return Color("7a1a1c") if up > 0.5 else (BELLY if up < -0.45 else FLANK) * (0.86 + 0.14 * float(r % 2)))
	kit.tube([Vector3(0, -0.10, 0.12), Vector3(0, -0.085, 0.50), Vector3(0, -0.08, 0.86), Vector3(0, -0.05, 1.05)], [0.07, 0.085, 0.055, 0.004], 8, Color("c2454a"), 0.4)
	for x: float in [1.0, -1.0]:
		for n in 7:
			var z := 1.17 - n * 0.115
			var out: float = [0.085, 0.140, 0.160, 0.172, 0.186, 0.205, 0.225][n]
			var long: float = [0.12, 0.17, 0.09, 0.08, 0.10, 0.08, 0.06][n]
			kit.tube([Vector3(x * out, -0.125, z), Vector3(x * out * 1.05, -0.115 + long, z + 0.01)], [0.024, 0.001], 6, Color("f0e4c6"))
		kit.tube([Vector3(x * 0.10, -0.24, 0.72), Vector3(x * 0.13, -0.36, 0.62), Vector3(x * 0.13, -0.46, 0.46)], [0.036, 0.024, 0.002], 6, HORN)
	kit.base = Transform3D()

func _grow_wing(kit: Kit, x: float) -> void:
	kit.skin = _wing_bones
	var s := Vector3(x * 0.42, 0.42, 0.95)
	var e := Vector3(x * 2.1, 0.46, 0.70)
	var w := Vector3(x * 3.7, 0.42, 1.35)
	var tips := [Vector3(x * 7.2, 0.34, 0.10), Vector3(x * 6.7, 0.28, -1.75), Vector3(x * 5.3, 0.26, -2.9), Vector3(x * 3.6, 0.26, -3.1)]
	var flank := Vector3(x * 0.40, 0.18, -1.75)
	var hide := func(u: float, v: float) -> Color:       # thin in the middle of a panel, where light comes through
		var vein := 0.5 + 0.5 * sin(v * 21.0 + u * 5.0)
		return SKIN.lerp(Color("5a1420"), clampf(0.75 - 0.75 * sin(PI * v) * (0.35 + u * 0.65) + vein * 0.10, 0.0, 1.0)).lerp(DARK, 0.55 * smoothstep(0.90, 1.0, u))
	for n in 3:                                  # between the fingers
		var grid := []
		for r in 11:
			var u := r / 10.0
			var row := PackedVector3Array()
			for c in 11:
				var v := c / 10.0
				var edge: Vector3 = (tips[n] as Vector3).lerp(tips[n + 1], v)
				var at := w.lerp(edge, u * (1.0 - 0.20 * sin(PI * v) * u))
				row.append(at - Vector3(0, 0.22 * sin(PI * v) * sin(PI * u * 0.75), 0))
			grid.append(row)
		kit.surface(grid, func(r: int, c: int) -> Color: return hide.call(r / 10.0, c / 10.0), false)
	var inner := []                              # from the arm back to the flank
	for r in 11:
		var u := r / 10.0
		var row := PackedVector3Array()
		for c in 15:
			var v := c / 14.0
			var front := s.lerp(e, v / 0.5) if v < 0.5 else e.lerp(w, (v - 0.5) / 0.5)
			var back: Vector3 = flank.lerp(tips[3], v)
			row.append(front.lerp(back, u * (1.0 - 0.24 * sin(PI * v) * u)) - Vector3(0, 0.26 * sin(PI * v) * sin(PI * u * 0.8), 0))
		inner.append(row)
	kit.surface(inner, func(r: int, c: int) -> Color: return hide.call(r / 10.0, c / 14.0), false)
	var bone := func(r: int, c: int) -> Color: return FLANK if (r + c) % 2 else Color(FLANK * 0.75, 1.0)
	kit.tube([s, s.lerp(e, 0.35) + Vector3(0, 0.05, 0), s.lerp(e, 0.7), e, e.lerp(w, 0.4) + Vector3(0, 0.03, 0), w], [0.24, 0.22, 0.15, 0.14, 0.125, 0.105], 12, bone)
	for n in 4:
		var tip: Vector3 = tips[n]
		var middle := w.lerp(tip, 0.5) + Vector3(0, 0.12, 0.10 if n == 0 else 0.0)
		kit.tube([w, w.lerp(middle, 0.5) + Vector3(0, 0.05, 0), middle, middle.lerp(tip, 0.5) + Vector3(0, 0.03, 0), tip], [0.085, 0.066, 0.054, 0.036, 0.004], 8, bone)
	kit.tube([w, w + Vector3(x * 0.03, 0.12, 0.22), w + Vector3(x * 0.10, 0.10, 0.50)], [0.085, 0.055, 0.002], 8, HORN)
	kit.tube([e, e + Vector3(0, 0.08, -0.14), e + Vector3(x * 0.03, 0.12, -0.36)], [0.08, 0.05, 0.002], 7, HORN)

func _grow_legs(kit: Kit, x: float) -> void:
	var side := "L" if x > 0.0 else "R"
	for back in [false, true]:
		var one := ("L1" if back else "A1") + side
		var two := ("L2" if back else "A2") + side
		var hip: Vector3 = _spots[one]
		var knee: Vector3 = _spots[two]
		var fat := 1.25 if back else 0.95
		var foot := knee + Vector3(x * 0.03, -0.80, -0.10 if back else 0.22)
		kit.skin = func(p: Vector3) -> Array: return _two(one, two, smoothstep(knee.y + 0.12, knee.y - 0.12, p.y))
		kit.tube([hip + Vector3(-x * 0.12, 0.18, 0), hip + Vector3(0, -0.12, 0), hip.lerp(knee, 0.55), knee, knee.lerp(foot, 0.5), foot], [0.24 * fat, 0.26 * fat, 0.185 * fat, 0.125 * fat, 0.095 * fat, 0.085 * fat], 11,
			func(r: int, c: int) -> Color: return FLANK if (r + c) % 2 else Color(FLANK * 0.78, 1.0))
		kit.skin = _only(two)
		for n in 4:
			var a: float = [-0.55, 0.0, 0.55, PI][n]
			var out := Vector3(sin(a), 0, cos(a))
			kit.tube([foot, foot + out * 0.17 + Vector3(0, -0.01, 0), foot + out * 0.29 + Vector3(0, -0.09, 0)], [0.075, 0.062, 0.045], 8, FLANK)
			kit.tube([foot + out * 0.27 + Vector3(0, -0.07, 0), foot + out * 0.40 + Vector3(0, -0.16, 0), foot + out * 0.40 + Vector3(0, -0.36, 0)], [0.048, 0.036, 0.001], 7, DARK)

# ---------- moving ----------

func _turn(name_: String, x: float, y := 0.0, z := 0.0) -> void:
	skeleton.set_bone_pose_rotation(_ids[name_], Quaternion.from_euler(Vector3(x, y, z)))

func update(delta: float) -> void:
	_time += delta
	_phase += delta * beat
	var up := sin(_phase)
	var on := 1.0 - limp
	# the wings: the outer parts trail behind, and close a little on the way up
	var lift := maxf(cos(_phase), 0.0)
	for side: String in ["L", "R"]:
		var x := 1.0 if side == "L" else -1.0
		var loose := sin(_time * 5.0 + x) * 0.5 * limp
		_turn("W1" + side, 0.10 * cos(_phase) * much, x * (0.55 * sweep + 0.30 * limp), x * (0.10 + up * much * 0.85 * on + 0.65 * limp + loose))
		_turn("W2" + side, 0.0, -x * (1.15 * sweep + 0.18 * lift * much), x * (-0.06 + sin(_phase - 0.7) * much * 0.50 * on + loose))
		_turn("W3" + side, 0.0, x * (1.75 * sweep + 0.30 * lift * much + 0.4 * limp), x * (-0.05 + sin(_phase - 1.35) * much * 0.55 * on - loose))
	# the body rides against the beat
	skeleton.position.y = -sin(_phase - 0.5) * 0.28 * much * on
	_turn("Hips", 0.04 * sin(_phase - 0.8) * much)
	_turn("Chest", -0.06 * sin(_phase - 0.3) * much)
	# the neck bends toward what it looks at, in an S
	var want := Vector2(0.0, 0.0)
	if watch != Vector3.INF and limp < 0.5:
		var to: Vector3 = (global_transform * _spots["N2"]).direction_to(watch)
		var here: Vector3 = global_basis.orthonormalized().inverse() * to
		want = Vector2(clampf(atan2(here.x, here.z), -1.9, 1.9), clampf(-atan2(here.y, Vector2(here.x, here.z).length()), -1.3, 1.6))
	_aim = _aim.lerp(want, 1.0 - exp(-4.0 * delta)) if delta > 0.0 else want
	for n in NECK:
		var s: float = [-0.34, -0.26, 0.0, 0.18, 0.22][n] * on
		var loll := sin(_time * 6.0 - n * 0.7) * 0.28 * limp
		_turn("N%d" % n, s + _aim.y / 6.0 + 0.03 * sin(_phase - 1.0 - n * 0.4) * much + loll, _aim.x / 6.0 + sin(_time * 1.1 - n * 0.5) * 0.03 + loll * 0.6)
	_turn("Head", 0.20 * on + _aim.y / 6.0 - jaw * 0.18, _aim.x / 6.0, sin(_time * 0.8) * 0.05)
	_turn("Jaw", jaw * 0.72 + 0.03)
	for n in TAIL:
		_turn("T%d" % n, 0.07 * sin(_phase - 1.2 - n * 0.45) * much + sin(_time * 5.0 - n) * 0.22 * limp - 0.02, sin(_time * 1.5 - n * 0.55) * (0.09 + 0.10 * limp))
	for side: String in ["L", "R"]:
		var x := 1.0 if side == "L" else -1.0
		var swing := sin(_time * 1.7 + x) * 0.06 + sin(_time * 7.0 + x * 2.0) * 0.5 * limp
		_turn("A1" + side, 0.75 + swing, 0.0, x * 0.12)
		_turn("A2" + side, -1.05 - swing)
		_turn("L1" + side, 0.95 + swing, 0.0, x * 0.10)
		_turn("L2" + side, 0.35 + swing)

## The middle of the open mouth, and which way it points.
func mouth() -> Transform3D:
	return skeleton.global_transform * skeleton.get_bone_global_pose(_ids.Head) * Transform3D(Basis(), Vector3(0, -0.12, 1.15))
