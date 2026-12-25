extends RefCounted
## What the ancient signs hold. A keeper's sign lets go of a thing when it is clean; the
## flame signs burn again in stone bowls, the breathing signs get their lips of worn
## stone, and the root signs lie in a knot of thorns until you wash them.

const Craft := preload("res://slice/craft.gd")
const STONE := Color("a89c86")
const IRON := Color("5b5e66")
const BRASS := Color("d9a441")
const OAK := Color("8a5a34")
const RED := Color("b8433a")
const CREAM := Color("efe2c4")
## What a perk is called on the card.
const PERKS := {"bite": "Tools bite harder", "bag": "A bigger bag", "walk": "You walk faster", "pixie": "Quicker pixies", "magic": "More magic"}

static func has(id: String) -> bool:
	return id in ["mark", "horse", "clapper", "chisel", "banner", "boot", "letter", "chain_of_office", "wand", "eagle", "anvil", "cart", "bell"]

## The thing behind a keeper's sign, about as big as it is; the card and the light fit it to size.
static func build(id: String) -> Node3D:
	var kit := Craft.new(hash(id) % 90)
	match id:
		"mark": _mark(kit)
		"horse": _horse(kit)
		"clapper": _clapper(kit)
		"chisel": _chisel(kit)
		"banner": _banner(kit)
		"boot": _boot(kit)
		"letter": _letter(kit)
		"chain_of_office": _office(kit)
		"wand": _wand(kit)
		"eagle": _nest(kit)
		"anvil": _hammer(kit)
		"cart": _cart(kit)
		"bell": _bell(kit)
	return kit.node()

## A ring lying down, then turned.
static func _flat(turn: Vector3) -> Vector3:
	return (Basis.from_euler(turn) * Basis(Vector3.RIGHT, PI / 2.0)).get_euler()

static func _mark(kit: Craft) -> void:           # a slab with his mason's mark, gilded
	kit.use("clay")
	kit.box(Vector3(0.44, 0.52, 0.10), Craft.put(Vector3(0, 0.26, 0), Vector3(-0.12, 0, 0.03)), STONE)
	kit.box(Vector3(0.56, 0.09, 0.26), Craft.put(Vector3(0, 0.03, 0)), STONE.darkened(0.15))
	kit.use("metal")
	var face := Craft.put(Vector3(0, 0.27, 0.055), Vector3(-0.12, 0, 0.03))
	for line: Array in [[Vector3(-0.12, -0.14, 0), Vector3(0, 0.16, 0)], [Vector3(0.12, -0.14, 0), Vector3(0, 0.16, 0)], [Vector3(-0.13, 0.03, 0), Vector3(0.13, 0.03, 0)], [Vector3(0, -0.16, 0), Vector3(0, 0.03, 0)]]:
		kit.beam(face * line[0], face * line[1], 0.026, BRASS)
	kit.ball(Vector3(0.03, 0.03, 0.02), face * Vector3(0, 0.18, 0), BRASS, 12)

static func _horse(kit: Craft) -> void:
	var body := Color("c98a4e")
	kit.use("wood")
	kit.tube([Vector3(-0.17, 0.27, 0), Vector3(-0.08, 0.285, 0), Vector3(0.06, 0.275, 0), Vector3(0.15, 0.29, 0)], [0.055, 0.078, 0.074, 0.062], 16, body)
	kit.tube([Vector3(0.12, 0.29, 0), Vector3(0.18, 0.38, 0), Vector3(0.20, 0.46, 0)], [0.066, 0.050, 0.044], 14, body)
	kit.tube([Vector3(0.175, 0.475, 0), Vector3(0.25, 0.445, 0), Vector3(0.305, 0.405, 0)], [0.048, 0.042, 0.032], 14, body)
	for z: float in [-1.0, 1.0]:
		for x: float in [-0.13, 0.12]:
			kit.tube([Vector3(x, 0.25, z * 0.045), Vector3(x + signf(x) * 0.035, 0.08, z * 0.075)], [0.030, 0.020], 10, body.darkened(0.08))
		kit.ball(Vector3(0.016, 0.035, 0.012), Vector3(0.165, 0.530, z * 0.026), body, 10)
		kit.use("paint")
		kit.ball(Vector3.ONE * 0.010, Vector3(0.235, 0.475, z * 0.040), Color("231812"), 10)
		kit.tube([Vector3(-0.25, 0.10, z * 0.085), Vector3(-0.13, 0.045, z * 0.085), Vector3(0.0, 0.030, z * 0.085), Vector3(0.14, 0.045, z * 0.085), Vector3(0.27, 0.105, z * 0.085)], [0.018, 0.020, 0.020, 0.020, 0.018], 10, RED)
		kit.use("wood")
	for x: float in [-0.17, 0.17]:
		kit.beam(Vector3(x, 0.066, -0.09), Vector3(x, 0.066, 0.09), 0.022, OAK)
	kit.use("paint")
	kit.ball(Vector3(0.075, 0.022, 0.075), Vector3(0.0, 0.350, 0), Color("4d7fa6"), 16)      # the saddle
	kit.ring(Vector3(0.0, 0.282, 0), 0.078, 0.010, Color("e8c25a"), _flat(Vector3(0, 0, PI / 2.0)))
	kit.ring(Vector3(0.262, 0.432, 0), 0.042, 0.007, Color("e8c25a"), _flat(Vector3(0, 0, 1.0)))
	kit.use("wool")
	for n in 7:                                  # the mane, and the tail
		var f := n / 6.0
		var at := Vector3(0.09, 0.36, 0).lerp(Vector3(0.175, 0.535, 0), f)
		kit.tube([at, at + Vector3(-0.045, 0.012, 0.02 * (n % 2)), at + Vector3(-0.065, -0.04, 0.03 * (n % 3 - 1))], [0.018, 0.016, 0.005], 7, CREAM.darkened(0.06 * (n % 2)))
	for n in 5:
		kit.tube([Vector3(-0.21, 0.29, 0), Vector3(-0.27, 0.27, 0.012 * (n - 2)), Vector3(-0.285, 0.14 + 0.012 * (n % 2), 0.02 * (n - 2))], [0.014, 0.018, 0.005], 7, CREAM.darkened(0.06 * (n % 2)))

static func _clapper(kit: Craft) -> void:
	kit.use("metal")
	kit.turned([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.045, 0.025), Vector2(0.095, 0.055), Vector2(0.115, 0.11), Vector2(0.095, 0.165), Vector2(0.042, 0.20), Vector2(0.030, 0.25), Vector2(0.026, 0.52), Vector2(0.032, 0.55), Vector2(0.0, 0.56)], 26, Craft.put(Vector3.ZERO, Vector3(0, 0, 0.35)), Color("b07a3c"))
	var top := Craft.put(Vector3.ZERO, Vector3(0, 0, 0.35))
	kit.ring(top * Vector3(0, 0.61, 0), 0.055, 0.016, Color("b07a3c").darkened(0.1), _flat(Vector3(PI / 2.0, 0, 0.35)))
	kit.ring(top * Vector3(0, 0.11, 0), 0.114, 0.008, BRASS, _flat(Vector3(0, 0, 0.35)))
	kit.use("leather")
	kit.tube([top * Vector3(0.02, 0.56, -0.03), top * Vector3(0.0, 0.625, 0.0), top * Vector3(0.03, 0.66, 0.03), top * Vector3(0.08, 0.60, 0.05), top * Vector3(0.10, 0.48, 0.05)], [0.012, 0.014, 0.016, 0.016, 0.010], 8, Color("6d4527"), 0.5)

static func _chisel(kit: Craft) -> void:
	var w := Craft.put(Vector3(0, 0.05, 0), Vector3(0, 0, -PI / 2.0 + 0.5))
	kit.use("metal")
	kit.turned([Vector2(0.030, 0.0), Vector2(0.026, 0.05), Vector2(0.026, 0.22), Vector2(0.034, 0.26), Vector2(0.0, 0.265)], 8, w, Color("9aa0aa"))
	kit.box(Vector3(0.074, 0.11, 0.016), w * Craft.put(Vector3(0, -0.045, 0)), Color("c3c9d2"))
	kit.turned([Vector2(0.040, 0.24), Vector2(0.040, 0.275), Vector2(0.036, 0.285)], 20, w, BRASS)
	kit.use("wood")
	kit.turned([Vector2(0.032, 0.27), Vector2(0.044, 0.31), Vector2(0.040, 0.38), Vector2(0.048, 0.45), Vector2(0.044, 0.475), Vector2(0.0, 0.485)], 22, w, Color("a8683a"))
	kit.use("leather")
	for n in 4:
		kit.ring(w * Vector3(0, 0.33 + n * 0.014, 0), 0.043, 0.007, Color("5d3a22"), _flat(Vector3(0, 0, -PI / 2.0 + 0.5)))
	kit.use("clay")                              # chips he struck off
	for n in 5:
		kit.ball(Vector3(0.024, 0.016, 0.020) * (0.7 + 0.13 * n), Vector3(-0.10 + n * 0.055, 0.005, 0.11 + 0.03 * (n % 2)), STONE.lightened(0.05 * (n % 3)), 6, 0.25)

static func _banner(kit: Craft) -> void:
	kit.use("wood")
	kit.tube([Vector3(-0.34, 0.60, 0), Vector3(0.34, 0.60, 0)], [0.017, 0.017], 10, OAK)
	kit.use("metal")
	for x: float in [-0.36, 0.36]:
		kit.ball(Vector3.ONE * 0.030, Vector3(x, 0.60, 0), BRASS, 14)
	kit.use("cloth")
	var rows := 14
	var cols := 12
	var at := func(u: int, v: int) -> Vector3:
		var x := (float(u) / cols - 0.5) * 0.58
		var f := float(v) / rows
		var tail := absf(absf(x) - 0.145) / 0.145     # two tails
		return Vector3(x * (1.0 - 0.04 * f), 0.585 - f * (0.60 - 0.13 * tail * f), 0.016 + 0.026 * sin(x * 16.0 + f * 2.2) * f + 0.03 * f)
	for v in rows:
		for u in cols:
			var edge := u in [0, cols - 1] or v >= rows - 1
			kit.quad(at.call(u, v + 1), at.call(u + 1, v + 1), at.call(u + 1, v), at.call(u, v), Color("e5b84f") if edge else RED if (u / 3) % 2 == 0 else Color("a33a34"))
	kit.use("metal")
	for n in 12:                                 # his sun
		var a := TAU * n / 12.0
		kit.beam(Vector3(cos(a) * 0.075, 0.36 + sin(a) * 0.075, 0.062), Vector3(cos(a) * (0.13 if n % 2 == 0 else 0.108), 0.36 + sin(a) * (0.13 if n % 2 == 0 else 0.108), 0.062), 0.014, BRASS)
	kit.ball(Vector3(0.062, 0.062, 0.018), Vector3(0, 0.36, 0.060), BRASS, 20)
	kit.use("cloth")
	kit.tube([Vector3(-0.30, 0.61, 0), Vector3(-0.14, 0.72, 0), Vector3(0.0, 0.775, 0), Vector3(0.14, 0.72, 0), Vector3(0.30, 0.61, 0)], [0.009, 0.009, 0.009, 0.009, 0.009], 8, CREAM)

static func _boot(kit: Craft) -> void:
	var hide := Color("8c5a34")
	kit.use("leather")
	kit.tube([Vector3(-0.055, 0.45, 0), Vector3(-0.058, 0.38, 0), Vector3(-0.050, 0.25, 0), Vector3(-0.045, 0.13, 0), Vector3(-0.030, 0.065, 0)], [0.092, 0.088, 0.074, 0.070, 0.066], 22, hide)
	kit.tube([Vector3(-0.07, 0.068, 0), Vector3(0.02, 0.078, 0), Vector3(0.10, 0.062, 0), Vector3(0.17, 0.052, 0)], [0.062, 0.072, 0.064, 0.046], 20, hide)
	kit.ring(Vector3(-0.055, 0.435, 0), 0.094, 0.020, hide.lightened(0.14), _flat(Vector3.ZERO))
	kit.use("wood")
	kit.tube([Vector3(-0.10, 0.012, 0), Vector3(0.02, 0.010, 0), Vector3(0.20, 0.012, 0)], [0.066, 0.070, 0.056], 16, Color("4b2f1c"), 0.35)
	kit.box(Vector3(0.085, 0.045, 0.105), Craft.put(Vector3(-0.080, 0.012, 0)), Color("4b2f1c"))
	kit.use("cloth")
	for n in 5:                                  # laces
		var y := 0.13 + n * 0.055
		kit.tube([Vector3(0.020, y, -0.034), Vector3(0.034, y + 0.026, 0), Vector3(0.016, y + 0.050, 0.034)], [0.006, 0.007, 0.006], 7, CREAM)
		kit.tube([Vector3(0.020, y, 0.034), Vector3(0.036, y + 0.026, 0), Vector3(0.016, y + 0.050, -0.034)], [0.006, 0.007, 0.006], 7, CREAM)
	kit.use("metal")
	kit.ring(Vector3(0.0, 0.10, 0), 0.070, 0.008, BRASS, _flat(Vector3(0, 0, 0.9)))
	kit.use("leaf")                              # it has been out here for a while
	for n in 6:
		kit.blade(Vector3(-0.055 + 0.03 * (n % 3), 0.44, 0.03 * (n % 2)), Vector3(cos(n * 1.1), 1.1, sin(n * 1.1)), Vector3.UP, 0.11 + 0.02 * (n % 3), 0.030, Color("6d9a45").lightened(0.05 * (n % 3)))
	kit.flower(Vector3(-0.04, 0.545, 0.015), Vector3(0.2, 1, 0.3), 0.045, Color("f6f0e2"), 8)

static func _letter(kit: Craft) -> void:
	kit.use("paper")
	var w := Craft.put(Vector3(0, 0.17, 0), Vector3(-0.22, 0, 0.09))
	kit.box(Vector3(0.50, 0.32, 0.016), w, CREAM)
	for x: float in [-1.0, 1.0]:                 # the folds of the flap
		kit.beam(w * Vector3(0.245 * x, 0.152, 0.012), w * Vector3(0, -0.012, 0.014), 0.007, CREAM.darkened(0.24))
		kit.beam(w * Vector3(0.245 * x, -0.152, 0.010), w * Vector3(0.05 * x, 0.01, 0.010), 0.005, CREAM.darkened(0.16))
	kit.use("glaze")
	kit.turned([Vector2(0.0, 0.0), Vector2(0.060, 0.0), Vector2(0.066, 0.009), Vector2(0.050, 0.018), Vector2(0.046, 0.013), Vector2(0.0, 0.013)], 20, w * Craft.put(Vector3(0, -0.012, 0.012), Vector3(PI / 2.0, 0, 0)), RED)
	for n in 8:                                  # a sun in the wax
		var a := TAU * n / 8.0
		kit.beam(w * Vector3(cos(a) * 0.012, -0.012 + sin(a) * 0.012, 0.027), w * Vector3(cos(a) * 0.036, -0.012 + sin(a) * 0.036, 0.027), 0.007, RED.lightened(0.16))
	kit.use("cloth")
	kit.tube([w * Vector3(-0.252, 0.05, 0.013), w * Vector3(0, 0.05, 0.016), w * Vector3(0.252, 0.05, 0.013)], [0.010, 0.010, 0.010], 8, Color("4d7fa6"), 0.4)
	for n in 2:
		kit.tube([w * Vector3(0.0, 0.05, 0.018), w * Vector3(0.04 - n * 0.09, -0.07, 0.030), w * Vector3(0.06 - n * 0.13, -0.17, 0.026)], [0.010, 0.012, 0.012], 8, Color("4d7fa6"), 0.4)

static func _office(kit: Craft) -> void:
	kit.use("metal")
	var path := []
	for n in 25:                                 # it hangs, over nothing at all
		var a := lerpf(-0.42 * PI, 1.42 * PI, n / 24.0)
		path.append(Vector3(cos(a) * 0.23, 0.42 + sin(a) * (0.27 if sin(a) < 0.0 else 0.23), 0.03 * sin(a)))
	for n in path.size():
		var next: Vector3 = path[mini(n + 1, path.size() - 1)] - path[maxi(n - 1, 0)]
		kit.ring(path[n], 0.026, 0.0075, BRASS if n % 2 == 0 else BRASS.darkened(0.12), Vector3(0, 0, atan2(next.y, next.x)) if n % 2 == 0 else Vector3(PI / 2.0, 0, atan2(next.y, next.x)), Vector2(1.35, 0.85))
	for x: float in [-1.0, 1.0]:
		kit.tube([Vector3(0.067 * x, 0.158, 0), Vector3(0.012 * x, 0.105, 0.008)], [0.009, 0.009], 8, BRASS)
	var disc := Craft.put(Vector3(0, 0.01, 0.0), Vector3(PI / 2.0, 0, 0))
	kit.turned([Vector2(0, -0.016), Vector2(0.105, -0.016), Vector2(0.118, 0.0), Vector2(0.105, 0.016), Vector2(0.088, 0.010), Vector2(0, 0.012)], 34, disc, BRASS)
	for n in 16:
		var a := TAU * n / 16.0
		kit.ball(Vector3.ONE * 0.011, Vector3(cos(a) * 0.100, 0.01 + sin(a) * 0.100, 0.016), BRASS.lightened(0.15), 8)
	kit.use("glaze")
	kit.ball(Vector3(0.040, 0.040, 0.026), Vector3(0, 0.01, 0.016), Color("2f8f6a"), 20)
	for n in 4:
		var a := TAU * n / 4.0 + PI / 4.0
		kit.ball(Vector3(0.013, 0.013, 0.010), Vector3(cos(a) * 0.066, 0.01 + sin(a) * 0.066, 0.016), RED, 10)

static func _wand(kit: Craft) -> void:           # broken off, and still smouldering
	kit.use("wood")
	var dark := Color("3b2a3f")
	kit.tube([Vector3(-0.27, 0.05, 0), Vector3(-0.12, 0.075, 0.012), Vector3(0.03, 0.10, -0.008), Vector3(0.16, 0.135, 0)], [0.020, 0.032, 0.027, 0.034], 14, dark)
	kit.use("metal")
	for x: float in [-0.20, -0.17]:
		kit.ring(Vector3(x, 0.062, 0.004), 0.030, 0.008, Color("8d8f9c"), _flat(Vector3(0, 0, PI / 2.0 + 0.17)))
	kit.use("wood")
	for n in 7:                                  # splinters
		var a := TAU * n / 7.0
		var from := Vector3(0.15, 0.133 + sin(a) * 0.022, cos(a) * 0.022)
		kit.tube([from, from + Vector3(0.05 + 0.016 * (n % 3), 0.018 + sin(a) * 0.012, cos(a) * 0.014)], [0.012, 0.002], 6, dark.lightened(0.22))
	kit.use("glow")
	kit.ball(Vector3(0.028, 0.034, 0.028), Vector3(0.195, 0.148, 0), Color("c86bff"), 14)
	for n in 5:                                  # the marks burnt into it
		var x := -0.11 + n * 0.055
		kit.ball(Vector3(0.006, 0.014, 0.005), Vector3(x, 0.082 + n * 0.0095, 0.030), Color("ff7be8"), 8)
	kit.use("glaze")
	kit.ball(Vector3(0.034, 0.034, 0.034), Vector3(-0.285, 0.047, 0), Color("5a2f86"), 16)

static func _nest(kit: Craft) -> void:
	kit.use("straw")
	for n in 80:
		var a := n * 2.4
		var r := 0.185 + 0.045 * sin(n * 1.7)
		var y := 0.03 + 0.095 * fposmod(n * 0.37, 1.0)
		var at := Vector3(cos(a) * r, y, sin(a) * r)
		var way := Vector3(-sin(a), 0.25 * sin(n * 3.1), cos(a)) * 0.10
		kit.tube([at - way, at + Vector3(cos(a), 0, sin(a)) * 0.015, at + way], [0.007, 0.009, 0.005], 5, Color("a27a45").darkened(0.10 * (n % 4)))
	kit.turned([Vector2(0.0, 0.03), Vector2(0.12, 0.035), Vector2(0.18, 0.09), Vector2(0.20, 0.10), Vector2(0.20, 0.02), Vector2(0.0, 0.0)], 26, Transform3D(), Color("7e5a30"))
	kit.use("metal")
	for n in 9:                                  # feathers of gold
		var a := n * 0.72 + 0.3
		var from := Vector3(cos(a) * 0.05, 0.05, sin(a) * 0.05)
		var way := Vector3(cos(a) * 0.55, 1.0, sin(a) * 0.55).normalized()
		var long := 0.30 + 0.05 * (n % 3)
		kit.blade(from, way, Vector3(-cos(a), 0.4, -sin(a)), long, 0.075, Color("f0bf4a").lightened(0.06 * (n % 3)), 0.4)

static func _hammer(kit: Craft) -> void:
	kit.use("metal")
	kit.box(Vector3(0.30, 0.135, 0.135), Craft.put(Vector3(0, 0.47, 0)), IRON.lightened(0.12))
	for x: float in [-1.0, 1.0]:
		kit.box(Vector3(0.045, 0.165, 0.165), Craft.put(Vector3(0.155 * x, 0.47, 0)), IRON)
	kit.box(Vector3(0.05, 0.145, 0.145), Craft.put(Vector3(0, 0.47, 0)), BRASS)
	for z: float in [-1.0, 1.0]:
		kit.ring(Vector3(0.082, 0.47, 0.070 * z), 0.032, 0.007, BRASS, _flat(Vector3(PI / 2.0, 0, 0)))
		kit.ring(Vector3(-0.082, 0.47, 0.070 * z), 0.032, 0.007, BRASS, _flat(Vector3(PI / 2.0, 0, 0)))
	kit.use("wood")
	kit.tube([Vector3(0, -0.10, 0), Vector3(0.004, 0.14, 0), Vector3(0, 0.40, 0)], [0.027, 0.023, 0.026], 14, OAK)
	kit.tube([Vector3(0, 0.53, 0), Vector3(0, 0.565, 0)], [0.026, 0.024], 12, OAK.lightened(0.1))
	kit.use("leather")
	for n in 9:
		kit.ring(Vector3(0, -0.06 + n * 0.019, 0), 0.027, 0.011, Color("6d3f28").lightened(0.05 * (n % 2)), _flat(Vector3(0.12, 0, 0)))
	kit.use("metal")
	kit.ball(Vector3(0.036, 0.024, 0.036), Vector3(0, -0.108, 0), BRASS, 16)

static func _cart(kit: Craft) -> void:
	kit.use("wood")
	kit.box(Vector3(0.50, 0.026, 0.27), Craft.put(Vector3(0, 0.17, 0)), OAK)
	for z: float in [-1.0, 1.0]:
		for n in 3:
			kit.box(Vector3(0.52, 0.036, 0.018), Craft.put(Vector3(0, 0.205 + n * 0.044, z * (0.138 + n * 0.008))), kit.vary(OAK.lightened(0.10), 0.1))
		kit.tube([Vector3(0.22, 0.165, z * 0.10), Vector3(0.40, 0.17, z * 0.09), Vector3(0.52, 0.12, z * 0.085)], [0.014, 0.014, 0.011], 8, OAK.darkened(0.12))
		for x: float in [-0.16]:                   # the wheel
			kit.ring(Vector3(x, 0.14, z * 0.185), 0.135, 0.020, OAK.darkened(0.12), _flat(Vector3(PI / 2.0, 0, 0)))
			for n in 8:
				var a := TAU * n / 8.0
				kit.beam(Vector3(x, 0.14, z * 0.185), Vector3(x + cos(a) * 0.13, 0.14 + sin(a) * 0.13, z * 0.185), 0.016, OAK.lightened(0.06))
			kit.use("metal")
			kit.ring(Vector3(x, 0.14, z * 0.185), 0.152, 0.007, IRON, _flat(Vector3(PI / 2.0, 0, 0)))
			kit.ball(Vector3(0.028, 0.028, 0.024), Vector3(x, 0.14, z * 0.195), BRASS, 14)
			kit.use("wood")
	for x: float in [-0.25, 0.25]:
		kit.box(Vector3(0.018, 0.12, 0.28), Craft.put(Vector3(x, 0.245, 0)), OAK.lightened(0.04))
	kit.use("cloth")                             # sacks, tied
	for one: Array in [[Vector3(-0.13, 0.25, 0.04), Color("c9ad7c"), 1.0], [Vector3(0.06, 0.25, -0.03), Color("a8b07a"), 1.1], [Vector3(0.17, 0.235, 0.06), Color("c98a6a"), 0.8]]:
		var w := Transform3D(Basis().scaled(Vector3.ONE * one[2]), one[0])
		kit.turned([Vector2(0.0, -0.07), Vector2(0.066, -0.066), Vector2(0.090, -0.02), Vector2(0.082, 0.04), Vector2(0.040, 0.088), Vector2(0.022, 0.100), Vector2(0.040, 0.128), Vector2(0.030, 0.130), Vector2(0.0, 0.110)], 18, w, one[1])
		kit.ring(w * Vector3(0, 0.100, 0), 0.026 * one[2], 0.007, RED, _flat(Vector3.ZERO))

static func _bell(kit: Craft) -> void:
	kit.use("metal")
	kit.turned([Vector2(0.150, 0.0), Vector2(0.158, 0.012), Vector2(0.138, 0.05), Vector2(0.112, 0.13), Vector2(0.096, 0.21), Vector2(0.062, 0.255), Vector2(0.0, 0.268)], 34, Craft.put(Vector3.ZERO, Vector3(0, 0, 0.10)), Color("c98f3e"))
	kit.turned([Vector2(0.142, 0.002), Vector2(0.124, 0.05), Vector2(0.100, 0.13), Vector2(0.084, 0.20), Vector2(0.0, 0.245)], 28, Craft.put(Vector3.ZERO, Vector3(0, 0, 0.10)), Color("7a5426"))
	kit.ring(Vector3(-0.006, 0.055, 0), 0.138, 0.007, Color("eab95a"), _flat(Vector3(0, 0, 0.10)))
	kit.ring(Vector3(-0.020, 0.200, 0), 0.099, 0.006, Color("eab95a"), _flat(Vector3(0, 0, 0.10)))
	kit.ball(Vector3(0.036, 0.036, 0.036), Vector3(0.012, 0.0, 0), IRON, 16)
	kit.ring(Vector3(-0.030, 0.295, 0), 0.036, 0.011, Color("c98f3e"), _flat(Vector3(PI / 2.0, 0, 0.10)))
	kit.use("leather")
	kit.tube([Vector3(-0.030, 0.310, 0.0), Vector3(-0.15, 0.40, 0.01), Vector3(-0.10, 0.56, 0.02), Vector3(0.05, 0.57, 0.01), Vector3(0.08, 0.41, 0.0), Vector3(-0.028, 0.312, 0.0)], [0.020, 0.023, 0.023, 0.023, 0.023, 0.020], 10, Color("8a4a30"), 0.35)
	kit.use("wool")
	kit.ball(Vector3(0.036, 0.040, 0.036), Vector3(0.085, 0.42, 0.03), RED, 12, 0.12)

# ---------- on the stone ----------

## A bowl of fire over a flame sign: a metre across, its foot in the stone.
static func bowl() -> Node3D:
	var kit := Craft.new(4)
	kit.use("clay")
	kit.turned([Vector2(0.0, -0.4), Vector2(0.46, -0.4), Vector2(0.42, 0.02), Vector2(0.30, 0.10), Vector2(0.22, 0.24), Vector2(0.25, 0.36), Vector2(0.50, 0.52), Vector2(0.66, 0.74), Vector2(0.70, 0.88), Vector2(0.60, 0.88), Vector2(0.52, 0.76), Vector2(0.0, 0.68)], 26, Transform3D(), STONE.lightened(0.08))
	for n in 8:
		var a := TAU * n / 8.0
		kit.ball(Vector3(0.085, 0.055, 0.085), Vector3(cos(a) * 0.40, 0.72, sin(a) * 0.40), Color("4a3a30"), 8, 0.2)
	kit.use("metal")
	kit.ring(Vector3(0, 0.88, 0), 0.655, 0.040, BRASS, _flat(Vector3.ZERO))
	kit.ring(Vector3(0, 0.25, 0), 0.235, 0.034, BRASS, _flat(Vector3.ZERO))
	for n in 6:
		var a := TAU * n / 6.0
		kit.ball(Vector3(0.055, 0.055, 0.055), Vector3(cos(a) * 0.655, 0.66, sin(a) * 0.655), BRASS, 12)
	kit.use("wood")
	for n in 5:
		var a := n * 1.3
		kit.tube([Vector3(cos(a) * 0.38, 0.74, sin(a) * 0.38), Vector3(-cos(a) * 0.10, 0.98, -sin(a) * 0.10)], [0.065, 0.050], 9, Color("5a3a24"))
	return kit.node()

## A worn stone lip round a breathing sign, open to the side where the wind comes out.
static func lip() -> Node3D:
	var kit := Craft.new(6)
	kit.use("clay")
	for n in 15:
		var a := TAU * n / 15.0
		var tall := 0.20 + 0.16 * absf(sin(n * 2.3))
		var at := Vector3(cos(a) * 1.52, tall * 0.18, sin(a) * 1.52)
		kit.box(Vector3(0.52 + 0.08 * sin(n * 1.9), tall, 0.30 + 0.10 * absf(cos(n * 1.3))), Craft.put(at, Vector3(0.10 * sin(n * 5.0), -a + PI / 2.0, 0.12 * cos(n * 3.0))), kit.vary(Color("8e6440"), 0.14))
	return kit.node()

## The thorns round a root sign. They lean in over it, and let go when it is clean.
static func thorns(n_: int) -> Node3D:
	var kit := Craft.new(n_)
	var bark := Color("4a2536")
	kit.use("wood")
	for n in 9:
		var a := TAU * n / 9.0 + 0.3 * sin(n * 4.0 + n_)
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a)) * (0.5 if n % 2 == 0 else -0.4)
		var path := [out * 2.25 + Vector3(0, -0.25, 0), out * 1.95 + Vector3(0, 0.22, 0) + side * 0.5, out * 1.55 + Vector3(0, 0.42 + 0.1 * (n % 3), 0) + side, out * 1.30 + Vector3(0, 0.30, 0) + side * 1.8, out * 1.36 + Vector3(0, -0.12, 0) + side * 2.5]
		kit.tube(path, [0.17, 0.14, 0.115, 0.085, 0.05], 9, kit.vary(bark, 0.2))
		for k in 5:                              # each with its thorns
			var f := k / 4.0 * 3.0
			var at: Vector3 = path[int(f)].lerp(path[mini(int(f) + 1, 4)], f - int(f))
			var way := (Vector3(sin(k * 2.0 + n), 1.2, cos(k * 2.6 + n))).normalized()
			kit.tube([at, at + way * 0.17, at + way * 0.30 + out * 0.05], [0.050, 0.026, 0.004], 6, Color("c23a52").darkened(0.12 * (k % 2)))
	return kit.node()
