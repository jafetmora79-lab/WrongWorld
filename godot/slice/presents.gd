extends RefCounted
## What the families give you when their house is clean: things for a home of your own.
## Each has its place in the cottage; after these come pots of flowers for its garden.

const Kit := preload("res://slice/kit.gd")
const Craft := preload("res://slice/craft.gd")
const Houses := preload("res://slice/houses.gd")
const CLAY := Color("b5653f")
const CREAM := Color("efe2c6")
const BLUE := Color("4f86a8")
const RED := Color("b8433a")
const GOLD := Color("d6a544")
const LEAF := Color("4f7f34")

## `at` and `turn` in the cottage (its floor is y = 0.05, its door looks along +z).
const THINGS := [
	{"id": "rug", "name": "A woven rug", "says": "Every thread is from somebody's old coat.", "at": Vector3(0, 0.055, -0.4), "turn": 0.0},
	{"id": "teapot", "name": "A teapot", "says": "It drips. You will get used to it.", "at": Vector3(-0.35, 0.80, -0.45), "turn": 0.5},
	{"id": "quilt", "name": "A patchwork quilt", "says": "We can see out of our windows again. Sleep well.", "at": Vector3(-3.25, 0.62, 2.35), "turn": 0.0},
	{"id": "candle", "name": "A brass candlestick", "says": "For the evenings.", "at": Vector3(2.45, 1.53, 2.50), "turn": 0.0},
	{"id": "honey", "name": "A crock of honey", "says": "The bees came back to the roof the very same day!", "at": Vector3(0.38, 0.80, -0.60), "turn": 0.0},
	{"id": "chair", "name": "An armchair", "says": "Grandfather's. He wants you to have a good sit.", "at": Vector3(3.15, 0.05, 1.15), "turn": 0.25},
	{"id": "clock", "name": "A wall clock", "says": "It is right twice a day, and very handsome all day.", "at": Vector3(3.0, 2.20, 2.63), "turn": PI},
	{"id": "vase", "name": "A vase of meadow flowers", "says": "Picked this morning.", "at": Vector3(0.02, 0.80, -0.30), "turn": 0.0},
	{"id": "turtle", "name": "A wooden turtle", "says": "The little one carved it. She says it is a real one, far away.", "at": Vector3(3.5, 1.53, 2.50), "turn": 2.6},
	{"id": "books", "name": "A pile of books", "says": "All about giants. None of them agree.", "at": Vector3(-1.75, 0.60, 2.72), "turn": 0.3},
	{"id": "bread", "name": "Bread and cheese", "says": "You must be hungry after all that roof.", "at": Vector3(0.05, 0.80, -0.82), "turn": 0.2},
	{"id": "lute", "name": "A lute", "says": "Nobody here can play it. Please take it.", "at": Vector3(4.08, 0.05, 2.80), "turn": -2.2},
	{"id": "bunting", "name": "A string of bunting", "says": "For feast days. Or for any day.", "at": Vector3(0, 2.85, 0.6), "turn": 0.0},
	{"id": "kettle", "name": "A copper kettle", "says": "Polished it myself.", "at": Vector3(2.98, 0.36, 2.82), "turn": 0.6},
	{"id": "basket", "name": "A cat's basket", "says": "One of them is sure to move in with you.", "at": Vector3(1.75, 0.05, 2.35), "turn": 0.0},
	{"id": "picture", "name": "A picture of him", "says": "How he was before. My mother painted it.", "at": Vector3(-1.42, 1.95, 3.14), "turn": PI},
	{"id": "herbs", "name": "Bunches of herbs", "says": "They keep the moths away, and gargoyles, they say.", "at": Vector3(-1.4, 2.85, 1.7), "turn": 0.0},
	{"id": "mugs", "name": "Two mugs", "says": "Two, because you should have company.", "at": Vector3(-0.62, 0.80, -0.75), "turn": 0.0},
]
const POTS := ["Geraniums", "Marigolds", "Pinks", "Daisies", "Bellflowers"]

static func of(n: int) -> Dictionary:
	if n < THINGS.size():
		return THINGS[n]
	var k := n - THINGS.size()
	return {"id": "pot", "name": "A pot of %s" % POTS[k % POTS.size()].to_lower(), "says": ["For your doorstep.", "They like the sun and a kind word.", "They grew on our roof, under the moss!"][k % 3],
		"at": Vector3((1.35 + (k / 2) * 0.44) * (1.0 if k % 2 == 0 else -1.0), 0.0, 3.72 + 0.10 * ((k / 2) % 2)), "turn": 0.0, "bloom": k % POTS.size()}

static func build(n: int) -> Node3D:
	var what := of(n)
	var kit := Craft.new(n + 3)
	match what.id:
		"rug": _rug(kit)
		"teapot": _teapot(kit)
		"quilt": _quilt(kit)
		"candle": _candle(kit)
		"honey": _honey(kit)
		"chair": _chair(kit)
		"clock": _clock(kit)
		"vase": _vase(kit)
		"turtle": _turtle(kit)
		"books": _books(kit)
		"bread": _bread(kit)
		"lute": _lute(kit)
		"bunting": _bunting(kit)
		"kettle": _kettle(kit)
		"basket": _basket(kit)
		"picture": _picture(kit)
		"herbs": _herbs(kit)
		"mugs":
			for s: float in [-1.0, 1.0]:
				_mug(kit, Kit.put(Vector3(s * 0.078, 0, s * 0.03), Vector3(0, 0.5 if s > 0 else 2.7, 0)), RED if s > 0 else BLUE)
		"pot": _pot(kit, what.bloom)
	var out: Node3D = kit.node()
	if what.id == "picture":
		var canvas := MeshInstance3D.new()
		var flat := QuadMesh.new()
		flat.size = Vector2(0.94, 0.60)
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = load("res://assets/finish/portrait.jpg")
		mat.roughness = 0.6
		flat.material = mat
		canvas.mesh = flat
		canvas.position.z = 0.043
		out.add_child(canvas)
	return out

## For a look at it close by: a piece of it will do, if it is as long as a room.
static func sample(n: int) -> Node3D:
	if of(n).id != "bunting":
		return build(n)
	var kit := Craft.new(n + 3)
	_bunting(kit, 5)
	return kit.node()

## Braided out of old coats, round and round, with a fringe.
static func _rug(kit: Craft) -> void:
	var tints := [RED, Color("8c3b32"), GOLD, CREAM, BLUE, Color("3d6680"), CREAM, GOLD, RED, Color("8c3b32"), CREAM, BLUE]
	kit.use("wool")
	kit.detail = 2
	for n in tints.size():
		var out := 1.0 - n / 12.0
		var wide := 1.0 / 12.0
		var light: Color = tints[n]
		kit.tint = func(_r: int, s: int, c: Color) -> Color: return c.darkened(0.20) if (s + n) % 3 == 0 else c.lightened(0.05)
		kit.turned([Vector2(out, 0.0 if n == 0 else 0.013), Vector2(out - wide * 0.22, 0.018), Vector2(out - wide * 0.78, 0.018), Vector2(maxf(out - wide, 0.0), 0.013)], 66, Transform3D(), light, Vector2(1.75, 1.15))
	kit.tint = Callable()
	for s: float in [-1.0, 1.0]:
		for n in 13:
			var a := (n - 6) * 0.085
			var from := Vector3(cos(a) * 1.73 * s, 0.008, sin(a) * 1.14)
			kit.tube([from, from + Vector3(s * 0.05, 0.004, sin(a) * 0.02), from + Vector3(s * 0.115, -0.003, sin(a) * 0.05 + 0.008 * (n % 3 - 1))], [0.012, 0.010, 0.013], 6, CREAM.darkened(0.06 * (n % 2)))

static func _teapot(kit: Craft) -> void:
	kit.use("glaze")
	kit.turned([Vector2(0, 0), Vector2(0.055, 0), Vector2(0.060, 0.008), Vector2(0.095, 0.035), Vector2(0.112, 0.075), Vector2(0.100, 0.115), Vector2(0.066, 0.142), Vector2(0.066, 0.150)], 32, Transform3D(), CREAM)
	kit.turned([Vector2(0.070, 0.148), Vector2(0.071, 0.153), Vector2(0.052, 0.166), Vector2(0.022, 0.176), Vector2(0.010, 0.182), Vector2(0.010, 0.186)], 28, Transform3D(), BLUE)
	kit.ball(Vector3(0.017, 0.015, 0.017), Vector3(0, 0.196, 0), GOLD, 14)
	kit.tube([Vector3(0.088, 0.052, 0), Vector3(0.130, 0.070, 0), Vector3(0.152, 0.112, 0), Vector3(0.186, 0.146, 0)], [0.030, 0.021, 0.015, 0.012], 14, CREAM)
	kit.tube([Vector3(0.183, 0.143, 0), Vector3(0.188, 0.148, 0)], [0.0145, 0.0145], 14, BLUE)
	kit.tube([Vector3(-0.088, 0.120, 0), Vector3(-0.140, 0.136, 0), Vector3(-0.174, 0.100, 0), Vector3(-0.150, 0.055, 0), Vector3(-0.098, 0.046, 0)], [0.010, 0.0115, 0.0125, 0.0105, 0.009], 12, BLUE)
	for y: Array in [[0.012, 0.0655, 0.004], [0.128, 0.0885, 0.004]]:
		kit.turned([Vector2(y[1], y[0] - y[2]), Vector2(y[1] + 0.003, y[0]), Vector2(y[1] - 0.002, y[0] + y[2])], 32, Transform3D(), BLUE)
	for side: float in [-1.0, 1.0]:              # a painted spray on each cheek
		for k in 5:
			var a := (k - 2) * 0.24
			var at := Vector3(sin(a) * 0.111, 0.074 + 0.012 * cos(k * 2.0), cos(a) * 0.111 * side)
			var out := Vector3(sin(a), 0, cos(a) * side)
			kit.flower(at, out, 0.015 if k == 2 else 0.0095, [BLUE, RED, RED, RED, BLUE][k], 5, GOLD)
			for w: float in [-1.0, 1.0]:
				kit.blade(at - out * 0.001, Vector3(w * 0.8, -0.6, 0), out, 0.024, 0.010, LEAF, 0.02)

## Puffed patches, each with a stitch round it, the edge hanging down over the side.
static func _quilt(kit: Craft) -> void:
	var tints := [RED, CREAM, BLUE, GOLD, Color("7f9a5a"), Color("c98aa0"), Color("5f7f8c")]
	kit.use("cloth")
	for x in 6:
		for z in 5:
			var hangs := z == 0
			var at := Vector3((x - 2.5) * 0.24 - 0.05, 0, (z - 2.5) * 0.27) if not hangs else Vector3((x - 2.5) * 0.24 - 0.05, -0.115, -0.545)
			var t := Kit.put(at, Vector3(-PI * 0.5 - 0.06 if hangs else 0.0, 0, 0))
			var colour: Color = tints[(x * 2 + z * 3) % tints.size()]
			var grid: Array = []
			for r in 9:
				var row := PackedVector3Array()
				for c in 9:
					var u := c / 4.0 - 1.0
					var v := 1.0 - r / 4.0
					var high := pow(maxf((1.0 - u * u) * (1.0 - v * v), 0.0), 0.42) * 0.040 + 0.004 * sin(u * 5.0 + x) * sin(v * 4.0 + z)
					row.append(t * Vector3(u * 0.121, high, v * (0.136 if not hangs else 0.125)))
				grid.append(row)
			kit.surface(grid, func(r: int, c: int) -> Color:
				var edge := maxi(absi(r - 4), absi(c - 4))
				return colour.darkened(0.30) if edge == 4 else colour.darkened(0.05) if (r + c + x) % 2 == 0 else colour, false)
			if (x + z) % 3 == 0:                     # a flower sewn on
				kit.flower(t * Vector3(0, 0.041, 0), t.basis.y, 0.052, CREAM if colour != CREAM else RED, 6, GOLD)
	for z in [-0.68, 0.545]:                     # and bound all round
		var hem: Array = []
		for n in 9:
			hem.append(Vector3(-0.77 + n * 0.18, -0.245 if z < 0 else 0.0, -0.553 if z < 0 else z))
		kit.tube(hem, hem.map(func(_p): return 0.014), 8, RED)

static func _candle(kit: Craft) -> void:
	kit.use("metal").turned([Vector2(0, 0.004), Vector2(0.030, 0.004), Vector2(0.080, 0.004), Vector2(0.094, 0.018), Vector2(0.090, 0.020), Vector2(0.074, 0.010), Vector2(0.026, 0.012), Vector2(0.013, 0.026), Vector2(0.024, 0.040), Vector2(0.013, 0.054), Vector2(0.012, 0.078), Vector2(0.026, 0.094), Vector2(0.036, 0.112), Vector2(0.032, 0.114), Vector2(0.022, 0.104)], 30, Transform3D(), GOLD)
	kit.ring(Vector3(0.112, 0.030, 0), 0.024, 0.0055, GOLD)
	kit.use("paint").turned([Vector2(0.0205, 0.100), Vector2(0.020, 0.270), Vector2(0.017, 0.284), Vector2(0.008, 0.281), Vector2(0, 0.279)], 18, Transform3D(), Color("f7ecd0"))
	for k in 5:                                  # it has been lit before
		var a := k * 1.35
		var low: float = [0.17, 0.215, 0.13, 0.235, 0.19][k]
		kit.tube([Vector3(cos(a) * 0.016, 0.281, sin(a) * 0.016), Vector3(cos(a) * 0.021, 0.262, sin(a) * 0.021), Vector3(cos(a) * 0.0212, low, sin(a) * 0.0212)], [0.004, 0.0045, 0.0062], 8, Color("fff6e2"))
	kit.tube([Vector3(0, 0.278, 0), Vector3(0.001, 0.296, 0)], [0.002, 0.0018], 6, Color("2b1d14"))
	kit.use("glow").turned([Vector2(0, 0.286), Vector2(0.010, 0.300), Vector2(0.0105, 0.315), Vector2(0.004, 0.342), Vector2(0, 0.352)], 14, Transform3D(), Color("ffb02e"))
	kit.turned([Vector2(0, 0.2855), Vector2(0.0106, 0.301), Vector2(0.0109, 0.311), Vector2(0.006, 0.324), Vector2(0, 0.332)], 14, Transform3D(), Color("fff2b0"))

static func _honey(kit: Craft) -> void:
	kit.use("glaze").turned([Vector2(0, 0), Vector2(0.070, 0), Vector2(0.078, 0.008), Vector2(0.104, 0.050), Vector2(0.106, 0.090), Vector2(0.092, 0.135), Vector2(0.076, 0.152), Vector2(0.084, 0.168), Vector2(0.080, 0.172)], 32, Transform3D(), Color("d08a34"))
	kit.turned([Vector2(0.1005, 0.108), Vector2(0.1025, 0.114), Vector2(0.095, 0.146), Vector2(0.078, 0.154)], 32, Transform3D(), Color("f3dfae"))
	for k in 6:                                  # the pale glaze has run
		var a := k * 1.05 + 0.3
		var low := 0.070 + 0.020 * sin(k * 2.3)
		kit.tube([Vector3(cos(a) * 0.0985, 0.116, sin(a) * 0.0985), Vector3(cos(a) * 0.1045, 0.092, sin(a) * 0.1045), Vector3(cos(a) * 0.1055, low, sin(a) * 0.1055)], [0.012, 0.0085, 0.0095], 10, Color("f3dfae"), 0.5)
	# a cloth tied over it
	kit.use("cloth")
	var cloth: Array = []
	var lid: Array = [[0.0, 0.186], [0.050, 0.186], [0.082, 0.178], [0.090, 0.162], [0.118, 0.142], [0.134, 0.128]]
	for r in lid.size():
		var row := PackedVector3Array()
		for s in 49:
			var a := TAU * (s % 48) / 48.0
			var loose := maxf(r - 3.0, 0.0) * 0.5
			var out: float = lid[r][0] * (1.0 + 0.07 * loose * sin(a * 8.0))
			row.append(Vector3(sin(a) * out, lid[r][1] + 0.010 * loose * sin(a * 8.0 + 1.0), cos(a) * out))
		cloth.push_front(row)
	kit.surface(cloth, func(r: int, s: int) -> Color: return (RED if (r + s / 4) % 2 == 0 else CREAM))
	kit.use("straw").ring(Vector3(0, 0.161, 0), 0.0915, 0.0045, Color("d9b26a"), Vector3(PI * 0.5, 0, 0))
	for s: float in [-1.0, 1.0]:
		kit.tube([Vector3(0, 0.161, 0.094), Vector3(s * 0.025, 0.170, 0.108), Vector3(s * 0.034, 0.158, 0.114), Vector3(0, 0.160, 0.098)], [0.0035, 0.0035, 0.0035, 0.0035], 6, Color("d9b26a"))
		kit.tube([Vector3(0, 0.161, 0.096), Vector3(s * 0.012, 0.145, 0.112), Vector3(s * 0.022, 0.118, 0.115)], [0.0035, 0.0033, 0.003], 6, Color("d9b26a"))
	kit.use("paper").box(Vector3(0.062, 0.040, 0.004), Kit.put(Vector3(0, 0.060, 0.1055), Vector3(0.0, 0, 0.05)), CREAM)
	_bee(kit, Vector3(0, 0.060, 0.110), 0.011)
	_bee(kit, Vector3(0.075, 0.150, 0.082), 0.013)
	# a dipper leaning on it
	kit.use("wood").tube([Vector3(0.150, 0.012, 0.075), Vector3(0.118, 0.205, 0.035)], [0.006, 0.005], 10, Houses.PALE)
	for n in 5:
		kit.turned([Vector2(0.008, 0.0), Vector2(0.017 - 0.002 * absi(n - 2), 0.003), Vector2(0.008, 0.007)], 16, Transform3D(Basis(Quaternion(Vector3.UP, Vector3(-0.032, 0.193, -0.040).normalized())), Vector3(0.150, 0.010, 0.075) + Vector3(-0.032, 0.193, -0.040).normalized() * n * 0.009), Houses.PALE.lightened(0.1))

static func _bee(kit: Craft, at: Vector3, big: float) -> void:
	kit.use("paint")
	for n in 5:
		kit.ball(Vector3(0.34, 0.55 - 0.06 * absf(n - 2.0), 0.50) * big, at + Vector3((n - 2) * big * 0.42, 0, 0), Color("ffc530") if n % 2 == 0 else Color("2a1a10"), 10)
	kit.use("leaf")
	for s: float in [-1.0, 1.0]:
		kit.blade(at + Vector3(0, big * 0.4, 0), Vector3(-0.25, 0.9, s * 0.7), Vector3(1, 0, 0), big * 1.3, big * 0.75, Color("eaf6ff"), 0.1, true)

## Deep, buttoned, on turned feet, with a cushion somebody has sat in for forty years.
static func _chair(kit: Craft) -> void:
	var cloth := Color("a14f45")
	kit.use("cloth")
	kit.box(Vector3(0.66, 0.17, 0.60), Kit.put(Vector3(0, 0.235, 0.0)), cloth.darkened(0.18))
	# the back: one padded shell, higher in the middle, dimpled where the buttons are
	var back: Array = []
	for r in 15:
		var row := PackedVector3Array()
		var v := r / 14.0
		for c in 19:
			var u := c / 9.0 - 1.0
			var tall := 0.80 - 0.10 * u * u
			var puff := pow(maxf(1.0 - pow(absf(u), 5.0), 0.0) * maxf(1.0 - pow(absf(v * 2.0 - 1.0), 7.0), 0.0), 0.5)
			var dimple := 0.0
			for b: Array in BUTTONS:
				dimple = maxf(dimple, exp(-(Vector2((u - b[0]) * 0.36, (v - b[1]) * 0.55).length_squared()) / 0.0009))
			row.append(Vector3(u * 0.36, 0.28 + v * tall * 0.86, -0.30 + 0.095 * puff - 0.035 * dimple + 0.05 * u * u - v * 0.09))
		back.append(row)
	kit.surface(back, cloth, false)
	var rear: Array = back.map(func(row: PackedVector3Array) -> PackedVector3Array:
		var out := PackedVector3Array()
		for c in row.size():
			var p := row[row.size() - 1 - c]
			out.append(Vector3(p.x, p.y, -0.35 - (p.y - 0.28) * 0.13 - 0.02 * (1.0 - pow(p.x / 0.36, 2.0))))
		return out)
	kit.surface(rear, cloth.darkened(0.15), false)
	var rim: Array = []                          # corded where they meet
	for r in 15: rim.append((back[r][0] + rear[r][18]) * 0.5)
	for c in range(1, 18): rim.append((back[14][c] + rear[14][18 - c]) * 0.5)
	for r in 15: rim.append((back[14 - r][18] + rear[14 - r][0]) * 0.5)
	kit.tube(rim, rim.map(func(_p): return 0.030), 10, cloth.darkened(0.08))
	for b: Array in BUTTONS:
		var z: float = -0.30 + 0.062 - b[1] * 0.09 + 0.05 * b[0] * b[0]
		kit.ball(Vector3(0.014, 0.014, 0.008), Vector3(b[0] * 0.36, 0.28 + b[1] * (0.80 - 0.10 * b[0] * b[0]) * 0.86, z), GOLD.darkened(0.15), 12)
	for s: float in [-1.0, 1.0]:                 # arms that roll outward
		kit.box(Vector3(0.10, 0.28, 0.58), Kit.put(Vector3(s * 0.345, 0.385, 0.0)), cloth.darkened(0.08))
		kit.tube([Vector3(s * 0.365, 0.545, -0.27), Vector3(s * 0.365, 0.550, 0.0), Vector3(s * 0.365, 0.545, 0.29)], [0.078, 0.082, 0.080], 20, cloth)
		kit.use("wood").turned([Vector2(0, 0), Vector2(0.066, 0.0), Vector2(0.060, 0.010), Vector2(0.034, 0.012), Vector2(0.026, 0.022), Vector2(0, 0.024)], 24, Kit.put(Vector3(s * 0.365, 0.545, 0.293), Vector3(PI * 0.5, 0, 0)), Houses.WOOD.lightened(0.12))
		for z: float in [-0.25, 0.25]:
			kit.turned([Vector2(0, 0), Vector2(0.016, 0.0), Vector2(0.026, 0.022), Vector2(0.018, 0.046), Vector2(0.034, 0.085), Vector2(0.030, 0.150), Vector2(0, 0.152)], 18, Kit.put(Vector3(s * 0.29, 0, z)), Houses.WOOD.lightened(0.10))
		kit.use("cloth")
	_cushion(kit, Kit.put(Vector3(0, 0.385, 0.045)), Vector3(0.285, 0.075, 0.275), cloth.lightened(0.10), cloth.darkened(0.25))
	_cushion(kit, Kit.put(Vector3(0.12, 0.560, -0.085), Vector3(1.22, 0.0, 0.30)), Vector3(0.150, 0.050, 0.150), GOLD, CREAM)

const BUTTONS := [[-0.45, 0.80], [0.0, 0.84], [0.45, 0.80], [-0.24, 0.60], [0.24, 0.60]]

static func _cushion(kit: Craft, t: Transform3D, half: Vector3, colour: Color, cord: Color) -> void:
	kit.use("cloth")
	for side: float in [1.0, -1.0]:
		var grid: Array = []
		for r in 11:
			var row := PackedVector3Array()
			for c in 11:
				var u := c / 5.0 - 1.0
				var v := (1.0 - r / 5.0) * side
				var pull := 1.0 - 0.07 * (1.0 - pow(absf(u * v), 0.5))      # the corners stick out
				row.append(t * Vector3(u * half.x * pull, side * half.y * pow(maxf((1.0 - u * u) * (1.0 - v * v), 0.0), 0.36), v * half.z * pull))
			grid.append(row)
		kit.surface(grid, colour, false)
	var rim: Array = []
	for n in 41:
		var k := (n % 40) / 10.0
		var f := fposmod(k, 1.0) * 2.0 - 1.0
		var p: Vector2 = [Vector2(f, 1), Vector2(1, -f), Vector2(-f, -1), Vector2(-1, f)][int(k)]
		var pull := 1.0 - 0.07 * (1.0 - pow(absf(p.x * p.y), 0.5))
		rim.append(t * Vector3(p.x * half.x * pull, 0, p.y * half.z * pull))
	kit.tube(rim, rim.map(func(_p): return 0.0085), 8, cord)

static func _clock(kit: Craft) -> void:
	var dark := Houses.WOOD.lightened(0.06)
	kit.use("wood").box(Vector3(0.34, 0.50, 0.09), Kit.put(Vector3(0, 0, 0.045)), Houses.PALE)
	kit.box(Vector3(0.42, 0.045, 0.125), Kit.put(Vector3(0, -0.262, 0.055)), dark)
	kit.box(Vector3(0.38, 0.030, 0.110), Kit.put(Vector3(0, -0.295, 0.050)), dark)
	for s: float in [-1.0, 1.0]:                 # a little house, shingled
		for k in 5:
			var t := (k + 0.5) / 5.0
			kit.box(Vector3(0.075, 0.016, 0.155), Kit.put(Vector3(s * lerpf(0.248, 0.022, t), lerpf(0.262, 0.418, t), 0.060), Vector3(0, 0, -s * (0.60 - 0.12))), kit.vary(Color("8a4a34"), 0.10))
		kit.turned([Vector2(0, -0.24), Vector2(0.016, -0.24), Vector2(0.020, -0.225), Vector2(0.012, -0.21), Vector2(0.015, 0.0), Vector2(0.012, 0.20), Vector2(0.020, 0.215), Vector2(0.018, 0.235), Vector2(0, 0.235)], 14, Kit.put(Vector3(s * 0.163, 0, 0.090)), dark)
	kit.ball(Vector3(0.022, 0.022, 0.022), Vector3(0, 0.440, 0.06), GOLD, 14)
	kit.use("wood").triangle(Vector3(-0.16, 0.245, 0.088), Vector3(0.16, 0.245, 0.088), Vector3(0, 0.375, 0.088), Houses.PALE.darkened(0.05))
	kit.use("paint").ball(Vector3(0.030, 0.030, 0.006), Vector3(0, 0.298, 0.089), Color("2a1a12"), 18)      # who lives here?
	kit.ball(Vector3(0.017, 0.016, 0.016), Vector3(0, 0.295, 0.100), Color("5f9ac4"), 14)
	kit.ball(Vector3(0.005, 0.004, 0.011), Vector3(0, 0.293, 0.119), Color("f0a030"), 8)
	for s: float in [-1.0, 1.0]:
		kit.ball(Vector3.ONE * 0.0028, Vector3(s * 0.008, 0.301, 0.113), Color("15100c"), 6)
	var face := Kit.put(Vector3(0, 0.055, 0.092), Vector3(PI * 0.5, 0, 0))
	kit.use("glaze").turned([Vector2(0.134, 0), Vector2(0.134, 0.008), Vector2(0, 0.010)], 40, face, CREAM.lightened(0.3))
	kit.use("metal").turned([Vector2(0.130, 0.004), Vector2(0.134, 0.018), Vector2(0.146, 0.020), Vector2(0.152, 0.008), Vector2(0.150, 0.0)], 40, face, GOLD)
	kit.use("paint")
	for n in 12:
		var a := n * TAU / 12.0
		kit.box(Vector3(0.007, 0.026 if n % 3 == 0 else 0.014, 0.003), Kit.put(Vector3(sin(a) * 0.110, 0.055 + cos(a) * 0.110, 0.1025), Vector3(0, 0, -a)), Color("3a281c"))
	for hand: Array in [[-0.95, 0.062, 0.010], [0.62, 0.092, 0.007]]:
		var way := Vector3(sin(hand[0]), cos(hand[0]), 0)
		var mid := Vector3(0, 0.055, 0.1055)
		kit.beam(mid - way * 0.016, mid + way * hand[1], hand[2], Color("2a1c14"))
		kit.ball(Vector3(hand[2], hand[2], 0.003), mid + way * hand[1] * 0.72, Color("2a1c14"), 12)
	kit.use("metal").ball(Vector3(0.010, 0.010, 0.006), Vector3(0, 0.055, 0.109), GOLD, 12)
	for k in 5:                                  # flowers painted under the dial
		kit.use("paint").flower(Vector3((k - 2) * 0.052, -0.165 - 0.012 * (k % 2), 0.0915), Vector3(0, 0, 1), 0.021, [RED, BLUE, RED, BLUE, RED][k], 6, GOLD)
		for w: float in [-1.0, 1.0]:
			kit.blade(Vector3((k - 2) * 0.052, -0.165, 0.0912), Vector3(w, -0.5, 0), Vector3(0, 0, 1), 0.030, 0.012, LEAF, 0.0)
	kit.use("metal").tube([Vector3(0, -0.30, 0.05), Vector3(0.030, -0.50, 0.05)], [0.0045, 0.0045], 8, GOLD)
	kit.turned([Vector2(0, -0.008), Vector2(0.040, -0.006), Vector2(0.046, 0.0), Vector2(0.040, 0.006), Vector2(0.020, 0.010), Vector2(0, 0.010)], 28, Kit.put(Vector3(0.034, -0.535, 0.05), Vector3(PI * 0.5, 0, 0)), GOLD)
	for s: float in [-1.0, 1.0]:                 # pine cones for weights
		var low := -0.44 if s > 0 else -0.52
		kit.tube([Vector3(s * 0.10, -0.30, 0.05), Vector3(s * 0.10, low, 0.05)], [0.0025, 0.0025], 6, GOLD)
		kit.turned([Vector2(0, low - 0.075), Vector2(0.014, low - 0.062), Vector2(0.019, low - 0.035), Vector2(0.012, low - 0.008), Vector2(0, low)], 14, Kit.put(Vector3(s * 0.10, 0, 0.05)), Color("6b4a2e"), Vector2.ONE, 0.04)

static func _vase(kit: Craft) -> void:
	kit.use("glaze").turned([Vector2(0, 0), Vector2(0.044, 0), Vector2(0.048, 0.006), Vector2(0.070, 0.040), Vector2(0.076, 0.072), Vector2(0.058, 0.118), Vector2(0.036, 0.146), Vector2(0.040, 0.166), Vector2(0.056, 0.182), Vector2(0.052, 0.183), Vector2(0.034, 0.165), Vector2(0.028, 0.140)], 32, Transform3D(), BLUE)
	for y: Array in [[0.032, 0.0665], [0.112, 0.0625]]:
		kit.turned([Vector2(y[1], y[0] - 0.004), Vector2(y[1] + 0.0025, y[0]), Vector2(y[1], y[0] + 0.004)], 32, Transform3D(), CREAM)
	for k in 9:
		var a := k * TAU / 9.0
		kit.blade(Vector3(cos(a) * 0.0745, 0.052, sin(a) * 0.0745), Vector3(cos(a) * 0.10, 1, sin(a) * 0.10), Vector3(cos(a), 0, sin(a)), 0.045, 0.020, CREAM, -0.05)
	var tints := [Color("f4f0e6"), Color("e8604c"), Color("f4c23c"), Color("7f6fd0"), Color("f09ab8")]
	for k in 13:
		var a := k * 2.4
		var out := 0.022 + 0.0085 * k
		var top := Vector3(cos(a) * out, 0.405 - 0.0125 * k + 0.02 * (k % 3), sin(a) * out)
		kit.use("leaf").tube([Vector3(cos(a) * 0.010, 0.13, sin(a) * 0.010), Vector3(cos(a) * out * 0.45, 0.27, sin(a) * out * 0.45), top], [0.0030, 0.0028, 0.0022], 6, LEAF.lightened(0.08))
		var up := Vector3(cos(a) * out * 5.0, 1.0, sin(a) * out * 5.0)
		if k % 4 == 3:                               # a spike of lavender among them
			for j in 9:
				kit.ball(Vector3(0.0075, 0.006, 0.0075), top + Vector3(cos(j * 2.4) * 0.006, 0.012 * j - 0.03, sin(j * 2.4) * 0.006), kit.vary(tints[3]), 7)
		else:
			kit.flower(top, up, 0.036 if k % 3 else 0.044, tints[[0, 1, 2, 4][k % 4]], 11 if k % 4 == 0 else 7)
		for j in 2:
			kit.blade(Vector3(cos(a) * out * 0.5, 0.20 + 0.05 * j, sin(a) * out * 0.5), Vector3(cos(a + j * 2.0), 0.7, sin(a + j * 2.0)), Vector3.UP, 0.085, 0.020, kit.vary(LEAF, 0.2), -0.25)

## Whittled: you can see every stroke of the knife.
static func _turtle(kit: Craft) -> void:
	var wood := Color("a8743f")
	kit.use("wood").turned([Vector2(0.0, 0.028), Vector2(0.105, 0.030), Vector2(0.132, 0.048), Vector2(0.134, 0.060), Vector2(0.118, 0.066)], 28, Transform3D(), wood.lightened(0.22), Vector2(1.0, 0.82))
	kit.turned([Vector2(0.122, 0.062), Vector2(0.108, 0.098), Vector2(0.072, 0.134), Vector2(0.034, 0.150), Vector2(0, 0.154)], 28, Transform3D(), wood.darkened(0.25), Vector2(1.0, 0.82))
	var plates: Array = [[Vector3(0, 1, 0), 0.046]]
	for n in 6:
		var a := n * TAU / 6.0
		plates.append([Vector3(cos(a) * 0.80, 0.62, sin(a) * 0.80), 0.042])
	for n in 10:
		var a := (n + 0.5) * TAU / 10.0
		plates.append([Vector3(cos(a), 0.20, sin(a)), 0.030])
	for one: Array in plates:                    # the plates of its shell, carved proud of it
		var out: Vector3 = one[0].normalized()
		var at := Vector3(out.x * 0.116, 0.052 + out.y * 0.100, out.z * 0.095)
		var six: Array = []
		var side := out.cross(Vector3.RIGHT if absf(out.x) < 0.8 else Vector3.BACK).normalized()
		var up := side.cross(out)
		for ring_: Array in [[1.0, 0.0], [0.86, 0.007], [0.45, 0.009], [0.0, 0.010]]:
			var row := PackedVector3Array()
			for s in 7:
				var a := (s % 6) * TAU / 6.0
				row.append(at + (side * sin(a) + up * cos(a)) * one[1] * ring_[0] + out * ring_[1])
			six.append(row)
		kit.surface(six, func(r: int, s: int) -> Color: return kit.vary(wood.lightened(0.05 + 0.07 * r), 0.05) if s < 6 else wood.lightened(0.05 + 0.07 * r))
	kit.tube([Vector3(0.105, 0.052, 0), Vector3(0.140, 0.064, 0), Vector3(0.170, 0.088, 0)], [0.026, 0.024, 0.026], 14, wood.lightened(0.18))
	kit.ball(Vector3(0.040, 0.031, 0.032), Vector3(0.186, 0.096, 0), wood.lightened(0.2), 18)
	kit.tube([Vector3(0.205, 0.084, 0.024), Vector3(0.224, 0.086, 0.0), Vector3(0.205, 0.084, -0.024)], [0.0016, 0.0018, 0.0016], 6, wood.darkened(0.55))
	for x: float in [-0.080, 0.082]:
		for z: float in [-0.075, 0.075]:
			kit.tube([Vector3(x * 0.85, 0.046, z * 0.8), Vector3(x * 1.15, 0.034, z * 1.25), Vector3(x * 1.22, 0.012, z * 1.38)], [0.026, 0.026, 0.024], 12, wood.lightened(0.15))
			for k in 3:
				kit.ball(Vector3(0.006, 0.005, 0.006), Vector3(x * 1.22 + 0.022, 0.006, z * 1.38 + (k - 1) * 0.012), CREAM, 8)
	kit.tube([Vector3(-0.115, 0.044, 0), Vector3(-0.140, 0.036, 0.006), Vector3(-0.158, 0.040, 0.0)], [0.013, 0.009, 0.003], 8, wood.lightened(0.15))
	for z: float in [-1.0, 1.0]:
		kit.use("paint").ball(Vector3(0.0065, 0.0075, 0.005), Vector3(0.203, 0.108, z * 0.023), Color("20160f"), 10)
		kit.ball(Vector3.ONE * 0.002, Vector3(0.207, 0.111, z * 0.0265), Color.WHITE, 6)

static func _books(kit: Craft) -> void:
	var tints := [RED, BLUE, Color("4d6b3a"), Color("7f5a72"), Color("b98a3a")]
	for k in 5:
		var size := Vector3(0.270 - 0.018 * k, [0.050, 0.036, 0.046, 0.032, 0.042][k], 0.200 - 0.010 * k)
		var low: float = [0.0, 0.051, 0.088, 0.135, 0.168][k]
		var t := Kit.put(Vector3([0.0, 0.012, -0.010, 0.006, -0.004][k], low + size.y * 0.5, 0), Vector3(0, [0.1, -0.2, 0.05, 0.4, -0.1][k], 0))
		kit.use("leather")
		for s: float in [-1.0, 1.0]:
			kit.box(Vector3(size.x, 0.005, size.z), t * Kit.put(Vector3(0, s * (size.y * 0.5 - 0.0025), 0)), tints[k])
		var spine: Array = []                        # rounded, with raised bands
		for r in 2:
			var row := PackedVector3Array()
			for c in 9:
				var a := -PI * 0.5 + c * PI / 8.0
				row.append(t * Vector3((r * 2 - 1) * size.x * 0.5, sin(a) * size.y * 0.5, size.z * 0.5 - 0.004 + cos(a) * 0.012))
			spine.append(row)
		kit.surface(spine, (tints[k] as Color).darkened(0.12), false)
		for band in 4:
			var x: float = (band - 1.5) * size.x * 0.24
			var arc: Array = []
			for c in 7:
				var a := -PI * 0.5 + c * PI / 6.0
				arc.append(t * Vector3(x, sin(a) * size.y * 0.49, size.z * 0.5 - 0.004 + cos(a) * 0.0125))
			kit.use("metal" if band in [0, 3] else "leather").tube(arc, arc.map(func(_p): return 0.0022), 6, GOLD if band in [0, 3] else (tints[k] as Color).darkened(0.25))
		kit.use("paper")
		var leaves := int(size.y / 0.0055)
		for n in leaves:                             # and you can count the pages, nearly
			kit.box(Vector3(size.x - 0.012 - 0.002 * (n % 2), 0.0046, size.z - 0.010), t * Kit.put(Vector3(0, -size.y * 0.5 + 0.0075 + n * (size.y - 0.013) / maxf(leaves - 1, 1), 0.001)), CREAM.darkened(0.05 * (n % 3)))
	var top := Kit.put(Vector3(-0.004, 0.2105, 0), Vector3(0, -0.1, 0))
	kit.use("metal").ring(top * Vector3(0, 0.0005, 0), 0.042, 0.0022, GOLD, Vector3(PI * 0.5, 0, 0))
	kit.ball(Vector3(0.017, 0.003, 0.020), top * Vector3(0, 0.001, 0.006), GOLD, 14)      # his head on the cover
	kit.ball(Vector3(0.026, 0.003, 0.012), top * Vector3(0, 0.001, -0.018), GOLD, 14)
	kit.use("cloth").tube([Vector3(0.06, 0.112, -0.08), Vector3(0.075, 0.100, -0.125), Vector3(0.07, 0.060, -0.135)], [0.005, 0.005, 0.006], 8, RED, 0.35)
	# spectacles, left behind
	kit.use("metal")
	for s: float in [-1.0, 1.0]:
		kit.ring(Vector3(0.055 + s * 0.022, 0.216, 0.052), 0.018, 0.0018, GOLD.lightened(0.1), Vector3(PI * 0.5 - 0.15, 0, 0))
		kit.tube([Vector3(0.055 + s * 0.040, 0.216, 0.052), Vector3(0.055 + s * 0.043, 0.215, 0.010), Vector3(0.055 + s * 0.036, 0.213, -0.012)], [0.0015, 0.0015, 0.0015], 6, GOLD)
	kit.tube([Vector3(0.050, 0.218, 0.050), Vector3(0.055, 0.221, 0.049), Vector3(0.060, 0.218, 0.050)], [0.0016, 0.0016, 0.0016], 6, GOLD)

static func _bread(kit: Craft) -> void:
	kit.use("wood").box(Vector3(0.40, 0.022, 0.23), Kit.put(Vector3(0, 0.011, 0)), Houses.PALE)
	kit.tube([Vector3(0.19, 0.011, 0), Vector3(0.23, 0.011, 0), Vector3(0.262, 0.011, 0)], [0.022, 0.017, 0.022], 12, Houses.PALE, 0.5)
	kit.use("crust")                             # a round loaf, slashed and floured
	kit.tint = func(r: int, _s: int, c: Color) -> Color: return c.darkened(0.22).lerp(c.lightened(0.10), clampf((r - 5) / 6.0, 0.0, 1.0))
	kit.ball(Vector3(0.112, 0.066, 0.078), Vector3(-0.075, 0.078, -0.012), Color("bd7a38"), 30, 0.012)
	kit.tint = Callable()
	for k in 4:
		var x := -0.142 + k * 0.045
		var high := 0.078 + 0.066 * sqrt(maxf(1.0 - pow((x + 0.075) / 0.112, 2.0), 0.0))
		kit.tube([Vector3(x - 0.012, high - 0.013, -0.052), Vector3(x + 0.004, high - 0.0015, -0.012), Vector3(x + 0.020, high - 0.013, 0.030)], [0.004, 0.0095, 0.004], 10, Color("f0d6a0"), 0.6)
	kit.use("paint")
	for k in 3:                                  # slices, leaning
		var t := Kit.put(Vector3(-0.060 + k * 0.024, 0.056 - k * 0.006, 0.082 + 0.003 * k), Vector3(0, 0.0, -0.10 - k * 0.12))
		kit.use("crust").turned([Vector2(0, -0.005), Vector2(0.044, -0.005), Vector2(0.044, 0.005), Vector2(0, 0.005)], 24, t * Kit.put(Vector3.ZERO, Vector3(0, 0, PI * 0.5)), Color("b5722f"), Vector2(0.72, 0.8))
		for s: float in [-1.0, 1.0]:
			kit.use("paint").turned([Vector2(0.040, 0.0045), Vector2(0.038, 0.0062), Vector2(0, 0.0062)], 24, t * Kit.put(Vector3.ZERO, Vector3(0, 0, s * PI * 0.5)), Color("f3deb0"), Vector2(0.72, 0.8))
	# a wedge of cheese, holes and all
	var gold := Color("f2bf45")
	var tip := Vector3(0.150, 0.022, -0.075)
	var a := Vector3(0.075, 0.022, 0.030)
	var b := Vector3(0.185, 0.022, 0.055)
	var up := Vector3(0, 0.080, 0)
	kit.use("paint")
	kit.triangle(tip + up, a + up, b + up, gold.lightened(0.12))
	kit.quad(tip, a, a + up, tip + up, gold.lightened(0.20))
	kit.quad(b, tip, tip + up, b + up, gold.lightened(0.20))
	kit.quad(a, b, b + up, a + up, Color("c8502e"))      # its red rind
	for p: Array in [[0.30, 0.030, 0.010], [0.62, 0.052, 0.013], [0.80, 0.022, 0.008], [0.45, 0.060, 0.006]]:
		kit.ball(Vector3(p[2] * 0.4, p[2], p[2]), tip.lerp(a, p[0]) + Vector3(0.001, p[1], 0), gold.darkened(0.28), 12)
		kit.ball(Vector3(p[2] * 0.4, p[2], p[2]), tip.lerp(b, 1.0 - p[0]) + Vector3(0, p[1], 0), gold.darkened(0.28), 12)
	for p: Vector3 in [Vector3(0.140, 0.102, 0.005), Vector3(0.150, 0.102, -0.035), Vector3(0.115, 0.102, 0.022)]:
		kit.ball(Vector3(0.010, 0.002, 0.009), p, gold.darkened(0.25), 12)
	kit.use("wood").tube([Vector3(0.030, 0.030, -0.095), Vector3(-0.050, 0.030, -0.100)], [0.0095, 0.0085], 12, Color("6a4028"))      # the knife
	kit.use("metal").box(Vector3(0.105, 0.022, 0.0025), Kit.put(Vector3(0.082, 0.032, -0.092), Vector3(0.4, -0.06, 0)), Color("d9e0e6"))
	for k in 5:                                  # grapes fill the corner
		kit.use("glaze").ball(Vector3.ONE * 0.0135, Vector3(0.030 + 0.019 * (k % 3), 0.035 + 0.017 * int(k / 3.0), 0.085 - 0.018 * (k % 2)), Color("6b3a78"), 14)

static func _kettle(kit: Craft) -> void:
	var copper := Color("d2793f")
	kit.use("metal").turned([Vector2(0, 0), Vector2(0.112, 0), Vector2(0.122, 0.006), Vector2(0.146, 0.040), Vector2(0.146, 0.080), Vector2(0.118, 0.135), Vector2(0.070, 0.158), Vector2(0.068, 0.166)], 36, Transform3D(), copper)
	kit.turned([Vector2(0.074, 0.163), Vector2(0.075, 0.169), Vector2(0.050, 0.182), Vector2(0.016, 0.192), Vector2(0.009, 0.198), Vector2(0.009, 0.202)], 30, Transform3D(), copper.lightened(0.10))
	kit.ball(Vector3(0.016, 0.014, 0.016), Vector3(0, 0.212, 0), GOLD, 16)
	kit.turned([Vector2(0.1455, 0.054), Vector2(0.1495, 0.060), Vector2(0.1475, 0.066)], 36, Transform3D(), GOLD)
	for n in 22:                                 # riveted all round
		var a := n * TAU / 22.0
		kit.ball(Vector3.ONE * 0.0038, Vector3(cos(a) * 0.1205, 0.0075, sin(a) * 0.1205), copper.darkened(0.25), 8)
	kit.tube([Vector3(0.116, 0.058, 0), Vector3(0.168, 0.078, 0), Vector3(0.188, 0.126, 0), Vector3(0.222, 0.166, 0)], [0.036, 0.025, 0.017, 0.013], 16, copper)
	kit.tube([Vector3(0.217, 0.161, 0), Vector3(0.224, 0.169, 0)], [0.0155, 0.0155], 16, GOLD)
	for s: float in [-1.0, 1.0]:
		kit.ball(Vector3(0.012, 0.016, 0.016), Vector3(s * 0.106, 0.146, 0), GOLD, 14)
		kit.tube([Vector3(s * 0.108, 0.146, 0), Vector3(s * 0.112, 0.215, 0), Vector3(s * 0.062, 0.268, 0)], [0.0055, 0.0055, 0.0055], 10, Houses.IRON)
	kit.use("wood").tube([Vector3(-0.066, 0.268, 0), Vector3(0, 0.277, 0), Vector3(0.066, 0.268, 0)], [0.0115, 0.0145, 0.0115], 14, Color("7a4a2c"))

static func _basket(kit: Craft) -> void:
	kit.use("straw")
	var straw := Color("c4975a")
	var side: Array = []                         # canes in and out of the stakes
	for k in 7:
		var row: Array = []
		var big := 0.255 + 0.075 * pow(k / 6.0, 0.7)
		for j in 73:
			var a := TAU * (j % 72) / 72.0
			var weave := 0.0085 * cos(a * 18.0 + PI * k)
			row.append(Vector3(cos(a) * (big + weave), 0.022 + 0.030 * k - (0.055 * smoothstep(0.55, 1.0, sin(a)) * k / 6.0), sin(a) * (big * 0.84 + weave)))
		side.append(row)
		var shade := straw.darkened(0.10 * (k % 2))
		kit.tube(row, row.map(func(_p): return 0.0165), 7, func(_r: int, _s: int) -> Color: return shade)
	for j in 36:
		var a := TAU * j / 36.0
		var dip := 0.055 * smoothstep(0.55, 1.0, sin(a))
		kit.tube([Vector3(cos(a) * 0.250, 0.010, sin(a) * 0.210), Vector3(cos(a) * 0.322, 0.215 - dip, sin(a) * 0.271)], [0.006, 0.006], 6, straw.darkened(0.25))
	for w in 2:                                  # its rim, plaited
		var rim: Array = []
		for j in 97:
			var a := TAU * (j % 96) / 96.0
			var twist := a * 14.0 + PI * w
			var dip := 0.055 * smoothstep(0.55, 1.0, sin(a))
			rim.append(Vector3(cos(a) * (0.330 + 0.011 * cos(twist)), 0.222 + 0.011 * sin(twist) - dip, sin(a) * (0.277 + 0.011 * cos(twist))))
		kit.tube(rim, rim.map(func(_p): return 0.0125), 8, straw.lightened(0.10 - 0.18 * w))
	kit.use("cloth").ball(Vector3(0.262, 0.062, 0.215), Vector3(0, 0.082, 0), RED, 30, 0.012)
	for n in 5:                                  # printed with little fish
		var at := Vector3((n % 3 - 1) * 0.105 + 0.05 * int(n / 3.0), 0.1405 - 0.006 * absi(n % 3 - 1), -0.05 + 0.10 * int(n / 3.0))
		kit.use("cloth").ball(Vector3(0.021, 0.004, 0.011), at, CREAM, 14)
		kit.blade(at + Vector3(-0.014, 0.001, 0), Vector3(-1, 0, 0), Vector3.UP, 0.020, 0.024, CREAM, 0.0, true)
	kit.ball(Vector3.ONE * 0.036, Vector3(0.165, 0.152, 0.085), BLUE, 18)      # and a ball of wool to begin with
	for n in 7:
		kit.ring(Vector3(0.165, 0.152, 0.085), 0.0355, 0.0032, BLUE.lightened(0.10 + 0.04 * (n % 2)), Vector3(n * 0.9, n * 1.7, 0))
	kit.tube([Vector3(0.195, 0.150, 0.100), Vector3(0.245, 0.165, 0.150), Vector3(0.270, 0.180, 0.200), Vector3(0.290, 0.090, 0.250), Vector3(0.250, 0.006, 0.300), Vector3(0.330, 0.004, 0.330)], [0.0032, 0.0032, 0.0032, 0.0032, 0.0032, 0.0032], 6, BLUE)

static func _herbs(kit: Craft) -> void:
	kit.use("wood").tube([Vector3(-0.72, 0.085, 0), Vector3(0.0, 0.092, 0.004), Vector3(0.72, 0.085, 0)], [0.013, 0.015, 0.012], 10, Color("8a6a48"))
	for k in 6:
		var x := (k - 2.5) * 0.24
		var kind := k % 3
		var green: Color = [LEAF, Color("7d8f4a"), Color("6f8a6a")][kind]
		kit.use("straw").ring(Vector3(x, 0.087, 0), 0.017, 0.0032, Color("d9b26a"), Vector3(0, PI * 0.5, 0))
		kit.tube([Vector3(x, 0.070, 0), Vector3(x + 0.004, -0.045, 0)], [0.003, 0.003], 6, Color("d9b26a"))
		for j in 3:
			kit.ring(Vector3(x, -0.052 - j * 0.0065, 0), 0.0165, 0.0036, Color("d9b26a"), Vector3(PI * 0.5, 0, 0))
		for j in 9:
			var a := j * 2.4
			var out := 0.010 + 0.0080 * j
			var tip := Vector3(x + cos(a) * out, -0.300 + 0.004 * j + 0.018 * (j % 3), sin(a) * out)
			var from := Vector3(x + cos(a) * 0.009, -0.020, sin(a) * 0.009)
			kit.use("leaf").tube([from, Vector3(x + cos(a) * 0.012, -0.07, sin(a) * 0.012), tip], [0.0024, 0.0024, 0.0018], 6, green.darkened(0.15))
			for m in 4:
				var t := 0.38 + m * 0.18
				var at := Vector3(x + cos(a) * 0.012, -0.07, sin(a) * 0.012).lerp(tip, t)
				kit.blade(at, Vector3(cos(a + m * 2.2), -0.75, sin(a + m * 2.2)), Vector3(cos(a), 0.3, sin(a)), 0.046 if kind != 2 else 0.036, 0.018 if kind == 0 else 0.009, kit.vary(green, 0.18), 0.1)
			if kind == 2:
				for m in 4:
					kit.ball(Vector3(0.0075, 0.007, 0.0075), tip + Vector3(cos(m * 2.4) * 0.004, 0.022 - m * 0.013, sin(m * 2.4) * 0.004), kit.vary(Color("9a80dc")), 7)
			elif kind == 1:
				kit.flower(tip, Vector3(cos(a), -0.6, sin(a)), 0.017, Color("f6f0dc"), 7)

static func _mug(kit: Craft, t: Transform3D, colour: Color) -> void:
	kit.use("glaze").turned([Vector2(0, 0), Vector2(0.040, 0), Vector2(0.045, 0.006), Vector2(0.050, 0.040), Vector2(0.047, 0.078), Vector2(0.050, 0.102), Vector2(0.0455, 0.103), Vector2(0.043, 0.080), Vector2(0.044, 0.030), Vector2(0.036, 0.012), Vector2(0, 0.012)], 30, t, colour)
	kit.turned([Vector2(0.0488, 0.084), Vector2(0.0515, 0.103), Vector2(0.0445, 0.1045), Vector2(0.0425, 0.084)], 30, t, CREAM)
	for k in 5:                                  # the pale glaze has run here too
		var a := 0.9 + k * 1.15
		kit.tube([t * Vector3(cos(a) * 0.0478, 0.086, sin(a) * 0.0478), t * Vector3(cos(a) * 0.0492, 0.064 - 0.010 * sin(k * 3.0), sin(a) * 0.0492)], [0.0072, 0.0060], 9, CREAM, 0.5)
	kit.tube([t * Vector3(0.044, 0.082, 0), t * Vector3(0.076, 0.082, 0), t * Vector3(0.084, 0.054, 0), t * Vector3(0.070, 0.028, 0), t * Vector3(0.045, 0.026, 0)], [0.0075, 0.0078, 0.0080, 0.0070, 0.0065], 12, colour)
	kit.turned([Vector2(0.043, 0.086), Vector2(0, 0.087)], 24, t, Color("5a3420"))      # cocoa, by the look of it

static func _pot(kit: Craft, bloom: int) -> void:
	var clay := kit.vary(CLAY)
	kit.use("clay").turned([Vector2(0, 0), Vector2(0.112, 0), Vector2(0.120, 0.008), Vector2(0.162, 0.215), Vector2(0.182, 0.218), Vector2(0.188, 0.275), Vector2(0.166, 0.276), Vector2(0.155, 0.250)], 28, Transform3D(), clay)
	kit.turned([Vector2(0.158, 0.252), Vector2(0.08, 0.262), Vector2(0, 0.266)], 20, Transform3D(), Color("4a3020"), Vector2.ONE, 0.01)
	for n in 9:                                  # a border scratched and painted round it
		var a := n * TAU / 9.0
		kit.use("paint").flower(Vector3(cos(a) * 0.1435, 0.115, sin(a) * 0.1435), Vector3(cos(a), -0.18, sin(a)), 0.021, CREAM, 5, GOLD)
	var colour: Color = Houses.BLOOMS[bloom]
	for k in 17:
		var a := k * 2.4
		var out := 0.046 * sqrt(k)
		var top := Vector3(cos(a) * out, 0.500 - out * 0.65 + 0.030 * (k % 3), sin(a) * out)
		kit.use("leaf").tube([Vector3(cos(a) * out * 0.4, 0.258, sin(a) * out * 0.4), Vector3(cos(a) * out * 0.65, 0.37, sin(a) * out * 0.65), top], [0.0050, 0.0044, 0.0036], 6, LEAF)
		for j in 3:
			var turn := a + j * 2.1
			kit.blade(Vector3(cos(a) * out * 0.7, 0.30 + 0.045 * j, sin(a) * out * 0.7), Vector3(cos(turn), 0.55, sin(turn)), Vector3.UP, 0.115, 0.055, kit.vary(LEAF, 0.22), -0.25)
		kit.flower(top, Vector3(cos(a) * out * 4.0, 1.0, sin(a) * out * 4.0), 0.054, colour, [6, 10, 5, 12, 5][bloom])

static func _lute(kit: Craft) -> void:
	var from := kit.base
	kit.base = Kit.put(Vector3(0, 0.30, 0), Vector3(-0.22, 0, 0.1))
	var wood := Color("b5763a")
	kit.use("wood")                              # a bowl made of ribs, light and dark by turns
	var grid: Array = []
	for r in 15:
		var row := PackedVector3Array()
		var up := PI * r / 14.0
		for c in 19:
			var a := PI * c / 18.0
			var wide := 0.196 * pow(sin(up), 0.72) * (1.0 - 0.16 * cos(PI - up))
			row.append(Vector3(cos(a) * wide, -cos(up) * 0.258, 0.028 - sin(a) * wide * 0.66))
		grid.append(row)
	kit.surface(grid, func(_r: int, c: int) -> Color: return wood.darkened(0.38) if (c / 2) % 2 == 0 else wood.darkened(0.06), false)
	var top: Array = []
	var edge: Array = []
	for r in 15:
		var up := PI * r / 14.0
		var wide := 0.196 * pow(sin(up), 0.72) * (1.0 - 0.16 * cos(PI - up))
		var row := PackedVector3Array()
		for c in 9:
			row.append(Vector3((c / 4.0 - 1.0) * wide, -cos(up) * 0.258, 0.029 + 0.004 * (1.0 - pow(c / 4.0 - 1.0, 2.0))))
		top.append(row)
		edge.append(row[8])
	for r in range(13, -1, -1):
		edge.append(top[r][0])
	kit.surface(top, Color("e6bd7c"), false)
	kit.tube(edge, edge.map(func(_p): return 0.0052), 8, Color("4a2c1a"))
	kit.use("paint").turned([Vector2(0.048, 0.0), Vector2(0.048, 0.002), Vector2(0, 0.002)], 28, Kit.put(Vector3(0, 0.045, 0.032), Vector3(PI * 0.5, 0, 0)), Color("24160e"))
	kit.use("wood").ring(Vector3(0, 0.045, 0.0345), 0.050, 0.0032, Color("6a3f22"))
	kit.ring(Vector3(0, 0.045, 0.0345), 0.058, 0.0020, Color("6a3f22"))
	for n in 6:                                  # the rose, cut out of the wood
		var a := n * TAU / 6.0
		kit.ring(Vector3(cos(a) * 0.024, 0.045 + sin(a) * 0.024, 0.0350), 0.0225, 0.0020, Color("d9a860"))
	kit.box(Vector3(0.050, 0.46, 0.028), Kit.put(Vector3(0, 0.44, 0.020)), Houses.WOOD.lightened(0.10))
	kit.box(Vector3(0.044, 0.50, 0.007), Kit.put(Vector3(0, 0.42, 0.037)), Color("2c1c14"))
	kit.box(Vector3(0.062, 0.20, 0.024), Kit.put(Vector3(0, 0.735, -0.052), Vector3(-0.95, 0, 0)), Houses.WOOD.lightened(0.10))
	kit.box(Vector3(0.130, 0.014, 0.012), Kit.put(Vector3(0, -0.125, 0.040)), Color("4a2c1a"))
	kit.use("metal")
	for n in 7:
		kit.box(Vector3(0.045, 0.0028, 0.0025), Kit.put(Vector3(0, 0.262 + 0.056 * n - 0.0022 * n * n, 0.0415)), GOLD)
	for k in 6:
		var x := (k - 2.5) * 0.0068
		kit.use("paper").tube([Vector3(x * 1.9, -0.125, 0.0475), Vector3(x, 0.665, 0.0445)], [0.0009, 0.0009], 5, Color("fbf1d6"))
		var side := 1.0 if k % 2 == 0 else -1.0
		var y := 0.690 + 0.024 * k
		kit.use("wood").tube([Vector3(side * 0.030, y * 0.6 + 0.265, -0.020 - 0.022 * k), Vector3(side * 0.062, y * 0.6 + 0.267, -0.020 - 0.022 * k)], [0.0045, 0.0065], 10, Color("3a2416"))
	kit.use("cloth").tube([Vector3(0.0, 0.66, 0.0), Vector3(0.055, 0.60, 0.03), Vector3(0.075, 0.47, 0.055), Vector3(0.060, 0.36, 0.060)], [0.007, 0.012, 0.012, 0.015], 8, RED, 0.3)
	kit.base = from

static func _bunting(kit: Craft, flags := 24) -> void:
	var tints := [RED, GOLD, BLUE, CREAM, Color("6b8f45")]
	var spot := func(t: float) -> Vector3:
		return Vector3(lerpf(-3.9, 3.9, t), -0.05 - 0.30 * absf(sin(t * PI * 3.0)), 0)
	var cord: Array = []
	for n in flags * 3 + 1:
		cord.append(spot.call(n / 72.0))
	kit.use("straw").tube(cord, cord.map(func(_p): return 0.007), 6, Color("e9dcb8"))
	kit.use("cloth")
	for n in flags:
		var a: Vector3 = spot.call((n + 0.14) / 24.0)
		var b: Vector3 = spot.call((n + 0.86) / 24.0)
		var c := (a + b) * 0.5 - Vector3(0, 0.27, 0)
		var colour: Color = tints[n % 5]
		var other: Color = CREAM if colour != CREAM else RED
		var grid: Array = []                         # each hangs in a wave of its own
		for r in 6:
			var row := PackedVector3Array()
			var t := r / 5.0
			for s in 7:
				var u := s / 6.0
				row.append(c.lerp(a, t).lerp(c.lerp(b, t), u) + Vector3(0, 0, 0.022 * sin(u * 5.0 + n) * t + 0.03 * sin(n * 2.1) * (1.0 - t)))
			grid.append(row)
		kit.surface(grid, func(r: int, s: int) -> Color: return other if n % 2 == 0 and (r + s) % 3 == 0 and r > 0 else colour.darkened(0.25) if s in [0, 6] else colour, false)
		kit.ball(Vector3.ONE * 0.013, c + Vector3(0, -0.008, 0.03 * sin(n * 2.1)), other, 9)

## Him, before: painted in oils, in a frame far too good for it.
static func _picture(kit: Craft) -> void:
	kit.use("wood").box(Vector3(1.02, 0.68, 0.03), Kit.put(Vector3(0, 0, 0.018)), Houses.WOOD)
	kit.use("metal")
	var gold := GOLD.darkened(0.06)
	for ring_: Array in [[0.500, 0.330, 0.030, 0.050], [0.545, 0.375, 0.022, 0.040], [0.474, 0.304, 0.010, 0.048]]:
		var x: float = ring_[0]
		var y: float = ring_[1]
		for s: float in [-1.0, 1.0]:
			kit.tube([Vector3(-x, s * y, ring_[3]), Vector3(x, s * y, ring_[3])], [ring_[2], ring_[2]], 12, gold)
			kit.tube([Vector3(s * x, -y, ring_[3]), Vector3(s * x, y, ring_[3])], [ring_[2], ring_[2]], 12, gold)
	for sx: float in [-1.0, 1.0]:                # carved leaves at the corners
		for sy: float in [-1.0, 1.0]:
			var at := Vector3(sx * 0.523, sy * 0.353, 0.075)
			for k in 5:
				var a := (k - 2) * 0.62
				var way := Vector3(-sx, -sy, 0).normalized().rotated(Vector3(0, 0, 1), a + PI)
				kit.blade(at, way, Vector3(0, 0, 1), 0.085, 0.045, gold.lightened(0.08), 0.18)
			kit.ball(Vector3(0.022, 0.022, 0.014), at + Vector3(0, 0, 0.006), gold.lightened(0.12), 14)
	kit.box(Vector3(0.24, 0.052, 0.012), Kit.put(Vector3(0, -0.352, 0.086)), gold.lightened(0.1))
	kit.use("paint").box(Vector3(0.17, 0.008, 0.002), Kit.put(Vector3(0, -0.352, 0.0925)), Color("5a3a1c"))

static func key() -> Node3D:
	var kit := Craft.new(1)
	var brass := Color("d8a94f")
	kit.use("metal")
	for n in 3:                                  # a clover of rings to hold it by
		var a := PI * 0.5 + (n - 1) * 1.45
		kit.ring(Vector3(cos(a) * 0.052, 0.200 + sin(a) * 0.052, 0), 0.040, 0.0115, brass)
	kit.ball(Vector3(0.020, 0.020, 0.014), Vector3(0, 0.200, 0), brass, 16)
	kit.turned([Vector2(0, -0.225), Vector2(0.012, -0.225), Vector2(0.018, -0.212), Vector2(0.015, -0.195), Vector2(0.015, 0.105), Vector2(0.027, 0.115), Vector2(0.027, 0.125), Vector2(0.017, 0.135), Vector2(0.028, 0.147), Vector2(0.024, 0.162), Vector2(0.013, 0.170), Vector2(0, 0.172)], 22, Transform3D(), brass)
	kit.box(Vector3(0.072, 0.105, 0.014), Kit.put(Vector3(0.045, -0.150, 0)), brass)
	for y: float in [-0.185, -0.140]:
		kit.box(Vector3(0.030, 0.018, 0.016), Kit.put(Vector3(0.090, y, 0)), brass)
	kit.use("paper").box(Vector3(0.095, 0.130, 0.004), Kit.put(Vector3(-0.115, 0.020, 0.018), Vector3(0, 0.15, -0.28)), CREAM)      # "O. P."
	kit.use("paint")
	for k in 3:
		kit.box(Vector3(0.055 - 0.012 * k, 0.005, 0.002), Kit.put(Vector3(-0.113 - 0.007 * k, 0.030 - 0.022 * k, 0.0208), Vector3(0, 0.15, -0.28)), Color("4a3222"))
	kit.use("straw").tube([Vector3(-0.098, 0.080, 0.018), Vector3(-0.075, 0.130, 0.024), Vector3(-0.045, 0.170, 0.012), Vector3(-0.072, 0.140, -0.010), Vector3(-0.099, 0.084, 0.015)], [0.0035, 0.0035, 0.0035, 0.0035, 0.0035], 6, RED)
	return kit.node()

const PAPERS := [Color("c8503f"), Color("4f86a8"), Color("6b8f45"), Color("8a6aa8"), Color("d89a3a")]

## As they hand it to you: done up in paper, with a bow. About a third of a metre.
static func parcel(n: int) -> Node3D:
	var kit := Craft.new(n + 1)
	var paper: Color = PAPERS[n % PAPERS.size()]
	var band: Color = [Color("f6d77a"), Color("f6ead0"), Color("e8604c"), Color("f6d77a"), Color("f6ead0")][n % 5]
	kit.use("paint").box(Vector3(0.32, 0.22, 0.24), Kit.put(Vector3(0, 0.11, 0)), paper)
	kit.box(Vector3(0.34, 0.05, 0.26), Kit.put(Vector3(0, 0.215, 0)), paper.lightened(0.08))
	for k in 26:                                 # spots
		var side := k % 3
		var u := fmod(k * 0.618, 1.0) - 0.5
		var v := fmod(k * 0.377, 1.0) * 0.17 + 0.02
		var at := Vector3(u * 0.29, v, 0.120) if side == 0 else Vector3(0.160 * (1 if k % 2 else -1), v, u * 0.21) if side == 1 else Vector3(u * 0.31, 0.240, (v / 0.19 - 0.5) * 0.22)
		kit.ball(Vector3(0.010, 0.010, 0.002) if side == 0 else Vector3(0.002, 0.010, 0.010) if side == 1 else Vector3(0.010, 0.002, 0.010), at, band, 10)
	kit.use("cloth")
	kit.box(Vector3(0.040, 0.244, 0.264), Kit.put(Vector3(0, 0.121, 0)), band)
	kit.box(Vector3(0.344, 0.244, 0.040), Kit.put(Vector3(0, 0.121, 0)), band)
	for k in 4:                                  # the bow
		var a := k * PI * 0.5 + PI * 0.25
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x)
		var loop: Array = []
		for r in 13:
			var t := TAU * r / 12.0
			var at := Vector3(0, 0.245, 0) + out * (0.050 - 0.050 * cos(t)) + Vector3(0, 0.030 * (1.0 - cos(t)) * 0.7 + 0.024 * sin(t), 0)
			loop.append(PackedVector3Array([at - side * 0.019, at, at + side * 0.019]))
		kit.surface(loop, band.lightened(0.05), false)
	for s: float in [-1.0, 1.0]:
		var tail: Array = []
		for r in 5:
			var t := r / 4.0
			var at := Vector3(s * (0.015 + 0.080 * t), 0.247 + 0.010 * sin(t * 6.0), 0.030 + 0.085 * t)
			tail.append(PackedVector3Array([at + Vector3(-0.012, 0, 0.012 * s), at, at + Vector3(0.012, 0, -0.012 * s)]))
		kit.surface(tail, band, false)
	kit.ball(Vector3(0.018, 0.015, 0.018), Vector3(0, 0.258, 0), band.lightened(0.1), 14)
	return kit.node()

static func pie(kit: Craft, at: Vector3) -> void:
	kit.use("clay").turned([Vector2(0, 0), Vector2(0.125, 0), Vector2(0.132, 0.006), Vector2(0.180, 0.056), Vector2(0.186, 0.057), Vector2(0.176, 0.058)], 32, Kit.put(at), CLAY)
	kit.use("glaze").turned([Vector2(0.174, 0.066), Vector2(0.1, 0.076), Vector2(0, 0.080)], 28, Kit.put(at), Color("5f1f45"))
	kit.use("crust")
	for n in 5:                                  # over and under
		var z := (n - 2.0) * 0.066
		var half := sqrt(maxf(0.0296 - z * z, 0.001))
		var one: Array = []
		var two: Array = []
		for k in 9:
			var u := k / 4.0 - 1.0
			var wave := 0.0045 * cos(u * half / 0.066 * PI + PI * n)
			one.append(at + Vector3(u * half, 0.0835 + wave - 0.006 * u * u, z))
			two.append(at + Vector3(z, 0.0835 - wave - 0.006 * u * u, u * half))
		kit.tube(one, one.map(func(_p): return 0.0125), 10, Color("eebb70"), 0.42)
		kit.tube(two, two.map(func(_p): return 0.0125), 10, Color("cf9040"), 0.42)
	for n in 26:                                 # pinched all round by a thumb
		var a := n * TAU / 26.0
		kit.ball(Vector3(0.020, 0.015, 0.024), at + Vector3(cos(a) * 0.181, 0.068, sin(a) * 0.181), kit.vary(Color("dd9f50"), 0.08), 12)
	for n in 3:
		var a := n * TAU / 3.0
		kit.blade(at + Vector3(0, 0.094, 0), Vector3(cos(a), 0.12, sin(a)), Vector3.UP, 0.062, 0.036, Color("d6954a"), 0.1)
