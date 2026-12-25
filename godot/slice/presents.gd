extends RefCounted
## What the families give you when their house is clean: things for a home of your own.
## Each has its place in the cottage; after these come pots of flowers for its garden.

const Kit := preload("res://slice/kit.gd")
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
	var kit := Kit.new(n + 3)
	match what.id:
		"rug": _rug(kit)
		"teapot": _teapot(kit)
		"quilt": _quilt(kit)
		"candle":
			kit.turned([Vector2(0, 0), Vector2(0.09, 0), Vector2(0.09, 0.015), Vector2(0.02, 0.03), Vector2(0.018, 0.09), Vector2(0.035, 0.11), Vector2(0.03, 0.13)], 14, Transform3D(), GOLD)
			kit.turned([Vector2(0.02, 0.12), Vector2(0.02, 0.29), Vector2(0, 0.30)], 10, Transform3D(), CREAM)
			kit.ball(Vector3(0.012, 0.028, 0.012), Vector3(0, 0.33, 0), Color(1.0, 0.78, 0.35, 0.0), 8)
		"honey":
			kit.turned([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.105, 0.05), Vector2(0.10, 0.13), Vector2(0.075, 0.16), Vector2(0.085, 0.18)], 18, Transform3D(), Color("d99a3a"))
			kit.turned([Vector2(0.10, 0.165), Vector2(0.092, 0.19), Vector2(0.05, 0.20), Vector2(0, 0.205)], 14, Transform3D(), CREAM, Vector2.ONE, 0.05)
			kit.beam(Vector3(0.02, 0.2, 0), Vector3(0.09, 0.31, 0.02), 0.014, Houses.PALE)
		"chair": _chair(kit)
		"clock": _clock(kit)
		"vase":
			kit.turned([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.075, 0.07), Vector2(0.04, 0.15), Vector2(0.055, 0.18)], 16, Transform3D(), BLUE)
			for k in 11:
				var a := k * 2.4
				var top := Vector3(cos(a) * (0.03 + 0.011 * k), 0.40 - 0.012 * k, sin(a) * (0.03 + 0.011 * k))
				kit.beam(Vector3(0, 0.16, 0), top, 0.008, LEAF)
				_flower(kit, top, Houses.BLOOMS[k % Houses.BLOOMS.size()], 0.034)
		"turtle":
			var wood := Color("9a6b3e")
			kit.ball(Vector3(0.12, 0.075, 0.10), Vector3(0, 0.075, 0), wood.darkened(0.2), 14)
			kit.turned([Vector2(0.128, 0.05), Vector2(0.135, 0.065), Vector2(0.125, 0.08)], 16, Transform3D(), wood.lightened(0.15), Vector2(1.0, 0.84))
			kit.ball(Vector3(0.042, 0.036, 0.036), Vector3(0.16, 0.085, 0), wood.lightened(0.1), 10)
			for x in [-0.075, 0.08]:
				for z in [-0.075, 0.075]:
					kit.ball(Vector3(0.035, 0.032, 0.026), Vector3(x, 0.03, z), wood.lightened(0.05), 8)
			for z in [-0.018, 0.018]:
				kit.ball(Vector3.ONE * 0.007, Vector3(0.19, 0.098, z), Color("20160f"), 6)
		"books":
			for k in 5:
				var size := Vector3(0.27 - 0.018 * k, 0.045, 0.20 - 0.01 * k)
				var where := Kit.put(Vector3(0, 0.024 + k * 0.047, 0), Vector3(0, [0.1, -0.2, 0.05, 0.4, -0.1][k], 0))
				kit.box(size, where, [RED, BLUE, LEAF, Color("7f5a72"), GOLD][k], true)
				kit.box(size * Vector3(0.97, 0.7, 1.02), where * Kit.put(Vector3(0.012, 0, 0)), CREAM, true)
		"bread":
			kit.box(Vector3(0.44, 0.025, 0.24), Kit.put(Vector3(0, 0.0125, 0)), Houses.PALE, true)
			kit.ball(Vector3(0.115, 0.07, 0.075), Vector3(-0.08, 0.075, 0), Color("b9793a"), 14, 0.03)
			for k in 3:
				kit.box(Vector3(0.012, 0.012, 0.09), Kit.put(Vector3(-0.13 + k * 0.05, 0.142, 0), Vector3(0, 0.5, 0)), CREAM, true)
			var wedge := [Vector3(0.05, 0.025, -0.07), Vector3(0.05, 0.025, 0.07), Vector3(0.20, 0.025, 0.0)]
			var tall := Vector3(0, 0.085, 0)
			var gold := Color("f0c050")
			kit.triangle(wedge[0] + tall, wedge[1] + tall, wedge[2] + tall, gold)
			for k in 3:
				kit.quad(wedge[k], wedge[(k + 1) % 3], wedge[(k + 1) % 3] + tall, wedge[k] + tall, gold.lightened(0.12))
		"lute": _lute(kit)
		"bunting": _bunting(kit)
		"kettle":
			var copper := Color("c46f3a")
			kit.turned([Vector2(0, 0), Vector2(0.12, 0), Vector2(0.15, 0.05), Vector2(0.13, 0.14), Vector2(0.06, 0.18), Vector2(0.02, 0.19), Vector2(0.025, 0.215), Vector2(0, 0.225)], 20, Transform3D(), copper)
			kit.tube([Vector3(0.12, 0.07, 0), Vector3(0.19, 0.11, 0), Vector3(0.22, 0.18, 0)], [0.03, 0.022, 0.016], 8, copper)
			kit.tube([Vector3(-0.10, 0.15, 0), Vector3(-0.08, 0.28, 0), Vector3(0.08, 0.28, 0), Vector3(0.10, 0.15, 0)], [0.011, 0.012, 0.012, 0.011], 6, Houses.IRON)
		"basket":
			for k in 4:
				var ring := []
				for j in 19:
					var a := TAU * j / 18.0
					ring.append(Vector3(cos(a) * (0.29 + 0.016 * k), 0.045 + 0.052 * k, sin(a) * (0.24 + 0.016 * k)))
				kit.tube(ring, ring.map(func(_p): return 0.033), 6, Color("b98a4e").darkened(0.08 * (k % 2)))
			kit.ball(Vector3(0.27, 0.075, 0.22), Vector3(0, 0.085, 0), RED, 16, 0.02)
		"picture": _picture(kit)
		"herbs":
			for k in 6:
				var x := (k - 2.5) * 0.24
				kit.beam(Vector3(x, 0.10, 0), Vector3(x, -0.06, 0), 0.008, Houses.PALE)
				for j in 9:
					var a := j * 2.4
					var tip := Vector3(x + cos(a) * 0.055, -0.30 - 0.015 * (j % 4), sin(a) * 0.055)
					kit.beam(Vector3(x, -0.05, 0), tip, 0.012, [LEAF, Color("7d8f4a"), Color("8a6bd0")][k % 3].darkened(0.05 * (j % 3)))
					kit.ball(Vector3.ONE * 0.02, tip, [Color("8fae5a"), Color("e9d9a0"), Color("a88be0")][k % 3], 5)
		"mugs":
			for s in [-1.0, 1.0]:
				var where := Kit.put(Vector3(s * 0.08, 0, s * 0.03))
				var colour := RED if s > 0 else BLUE
				kit.turned([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.05, 0.10), Vector2(0.042, 0.10), Vector2(0.04, 0.015), Vector2(0, 0.015)], 16, where, colour)
				kit.tube([where * Vector3(0.046, 0.08, 0), where * Vector3(0.085, 0.07, 0), where * Vector3(0.08, 0.03, 0), where * Vector3(0.046, 0.025, 0)], [0.009, 0.01, 0.01, 0.009], 6, colour)
		"pot":
			kit.turned([Vector2(0, 0), Vector2(0.12, 0), Vector2(0.17, 0.24), Vector2(0.19, 0.24), Vector2(0.19, 0.29), Vector2(0.15, 0.29), Vector2(0.14, 0.26), Vector2(0, 0.26)], 14, Transform3D(), kit.vary(CLAY))
			for k in 16:
				var a := k * 2.4
				var out := 0.045 * sqrt(k)
				var top := Vector3(cos(a) * out, 0.50 - out * 0.7 + 0.03 * (k % 3), sin(a) * out)
				kit.beam(Vector3(cos(a) * out * 0.4, 0.26, sin(a) * out * 0.4), top, 0.010, LEAF)
				kit.ball(Vector3(0.05, 0.018, 0.05), top - Vector3(0, 0.08, 0), kit.vary(LEAF, 0.2), 5)
				_flower(kit, top, Houses.BLOOMS[what.bloom], 0.042)
	var out := Node3D.new()
	var node := MeshInstance3D.new()
	node.mesh = kit.mesh(Kit.cloth())
	out.add_child(node)
	return out

static func _flower(kit: Kit, at: Vector3, colour: Color, size: float) -> void:
	for n in 5:
		var a := TAU * n / 5.0
		kit.ball(Vector3(0.62, 0.30, 0.62) * size, at + Vector3(cos(a), 0, sin(a)) * size * 0.75, colour, 5)
	kit.ball(Vector3.ONE * size * 0.45, at + Vector3(0, size * 0.25, 0), Color("f3d34a"), 5)

static func _rug(kit: Kit) -> void:
	var tints := [RED, CREAM, BLUE, CREAM, GOLD, Color("8c3b32")]
	for n in 6:
		var r := 1.0 - n * 0.155
		kit.turned([Vector2(r, 0), Vector2(r, 0.012 + n * 0.0015), Vector2(0, 0.012 + n * 0.0015)], 36, Transform3D(), tints[n], Vector2(1.75, 1.15))

static func _teapot(kit: Kit) -> void:
	kit.turned([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.11, 0.05), Vector2(0.105, 0.11), Vector2(0.055, 0.15), Vector2(0.06, 0.16), Vector2(0.03, 0.18), Vector2(0, 0.185)], 20, Transform3D(), CREAM)
	kit.ball(Vector3.ONE * 0.017, Vector3(0, 0.198, 0), RED, 8)
	kit.tube([Vector3(0.09, 0.06, 0), Vector3(0.15, 0.09, 0), Vector3(0.18, 0.15, 0)], [0.026, 0.018, 0.012], 8, CREAM)
	kit.tube([Vector3(-0.09, 0.12, 0), Vector3(-0.17, 0.12, 0), Vector3(-0.17, 0.05, 0), Vector3(-0.10, 0.04, 0)], [0.010, 0.012, 0.012, 0.010], 6, CREAM)
	kit.turned([Vector2(0.108, 0.075), Vector2(0.1125, 0.08), Vector2(0.108, 0.085)], 20, Transform3D(), BLUE)

static func _quilt(kit: Kit) -> void:
	var tints := [RED, CREAM, BLUE, GOLD, Color("7f9a5a"), Color("c98aa0")]
	for x in 6:
		for z in 4:
			var at := Vector3((x - 2.5) * 0.24 - 0.05, 0, (z - 1.5) * 0.27)
			kit.ball(Vector3(0.150, 0.045, 0.165), at, tints[(x * 2 + z * 3) % tints.size()], 8)
	for x in 6:                                  # hanging down at the side
		kit.box(Vector3(0.235, 0.24, 0.03), Kit.put(Vector3((x - 2.5) * 0.24 - 0.05, -0.12, -0.56), Vector3(0.06, 0, 0)), tints[(x * 2 + 4) % tints.size()], true)

static func _chair(kit: Kit) -> void:
	var cloth := Color("a14f45")
	kit.box(Vector3(0.72, 0.20, 0.66), Kit.put(Vector3(0, 0.27, 0)), cloth.darkened(0.15), true)
	kit.ball(Vector3(0.33, 0.10, 0.32), Vector3(0, 0.40, 0.04), cloth.lightened(0.08), 14)
	kit.ball(Vector3(0.36, 0.46, 0.12), Vector3(0, 0.72, -0.30), cloth, 16)
	for s in [-1.0, 1.0]:
		kit.ball(Vector3(0.10, 0.10, 0.36), Vector3(s * 0.36, 0.52, 0.0), cloth, 12)
		kit.box(Vector3(0.12, 0.26, 0.6), Kit.put(Vector3(s * 0.36, 0.40, 0)), cloth.darkened(0.1), true)
		for z in [-0.26, 0.26]:
			kit.beam(Vector3(s * 0.3, 0.2, z), Vector3(s * 0.33, 0, z * 1.1), 0.05, Houses.WOOD)

static func _clock(kit: Kit) -> void:
	kit.box(Vector3(0.36, 0.52, 0.10), Kit.put(Vector3(0, 0, 0.05)), Houses.PALE, true)
	kit.box(Vector3(0.44, 0.06, 0.13), Kit.put(Vector3(0, 0.27, 0.055)), Houses.WOOD, true)
	for s in [-1.0, 1.0]:
		kit.beam(Vector3(s * 0.23, 0.28, 0.06), Vector3(0, 0.42, 0.06), 0.05, Houses.WOOD, 0.12)
	var face := Kit.put(Vector3(0, 0.08, 0.10), Vector3(PI * 0.5, 0, 0))
	kit.turned([Vector2(0.15, 0), Vector2(0.15, 0.015), Vector2(0, 0.015)], 24, face, CREAM)
	kit.turned([Vector2(0.142, 0.01), Vector2(0.16, 0.025), Vector2(0.142, 0.03)], 24, face, GOLD)
	for n in 12:
		kit.ball(Vector3(0.008, 0.008, 0.004), Vector3(sin(n * TAU / 12.0) * 0.12, 0.08 + cos(n * TAU / 12.0) * 0.12, 0.118), Color("3a281c"), 5)
	kit.beam(Vector3(0, 0.08, 0.122), Vector3(-0.055, 0.13, 0.122), 0.014, Color("3a281c"))
	kit.beam(Vector3(0, 0.08, 0.122), Vector3(0.05, 0.17, 0.122), 0.010, Color("3a281c"))
	kit.beam(Vector3(0, -0.20, 0.05), Vector3(0.05, -0.42, 0.05), 0.014, GOLD)
	kit.ball(Vector3(0.05, 0.05, 0.015), Vector3(0.052, -0.44, 0.05), GOLD, 14)

static func _lute(kit: Kit) -> void:
	var from := kit.base
	kit.base = Kit.put(Vector3(0, 0.30, 0), Vector3(-0.22, 0, 0.1))
	var wood := Color("b5763a")
	kit.ball(Vector3(0.20, 0.26, 0.11), Vector3.ZERO, wood.darkened(0.25), 18)
	kit.turned([Vector2(0.196, 0), Vector2(0.196, 0.012), Vector2(0, 0.012)], 24, Kit.put(Vector3(0, 0, 0.03), Vector3(PI * 0.5, 0, 0)), wood.lightened(0.25), Vector2(1.0, 1.28))
	kit.turned([Vector2(0.055, 0.0), Vector2(0.055, 0.005), Vector2(0, 0.005)], 16, Kit.put(Vector3(0, 0.04, 0.042), Vector3(PI * 0.5, 0, 0)), Color("2c1c12"))
	kit.box(Vector3(0.055, 0.50, 0.035), Kit.put(Vector3(0, 0.46, 0.03)), Houses.WOOD, true)
	kit.box(Vector3(0.07, 0.18, 0.03), Kit.put(Vector3(0, 0.76, -0.03), Vector3(-0.8, 0, 0)), Houses.WOOD, true)
	kit.box(Vector3(0.12, 0.02, 0.02), Kit.put(Vector3(0, -0.12, 0.05)), Houses.WOOD, true)
	for k in 4:
		var x := (k - 1.5) * 0.013
		kit.beam(Vector3(x * 1.6, -0.12, 0.062), Vector3(x, 0.70, 0.052), 0.0035, CREAM)
	kit.base = from

static func _bunting(kit: Kit) -> void:
	var tints := [RED, GOLD, BLUE, CREAM, LEAF]
	var spot := func(t: float) -> Vector3:
		return Vector3(lerpf(-3.9, 3.9, t), -0.05 - 0.30 * absf(sin(t * PI * 3.0)), 0)
	for n in 48:
		kit.beam(spot.call(n / 48.0), spot.call((n + 1) / 48.0), 0.012, CREAM)
	for n in 24:
		var a: Vector3 = spot.call((n + 0.18) / 24.0)
		var b: Vector3 = spot.call((n + 0.82) / 24.0)
		var c := (a + b) * 0.5 - Vector3(0, 0.24, 0)
		kit.triangle(a, c, b, tints[n % 5])
		kit.triangle(a, b, c, tints[n % 5])

static func _picture(kit: Kit) -> void:
	kit.box(Vector3(1.10, 0.76, 0.05), Kit.put(Vector3(0, 0, 0.03)), GOLD.darkened(0.15), true)
	kit.box(Vector3(0.98, 0.64, 0.02), Kit.put(Vector3(0, 0, 0.055)), Color("a9cfe0"), true)      # sky
	kit.ball(Vector3(0.05, 0.05, 0.004), Vector3(0.33, 0.20, 0.066), Color("fff0b0"), 14)
	for n in 4:
		var x := -0.36 + n * 0.24
		kit.triangle(Vector3(x - 0.13, -0.12, 0.067), Vector3(x + 0.13, -0.12, 0.067), Vector3(x, 0.10 + 0.05 * (n % 2), 0.067), Color("8fa3b8"))
	kit.box(Vector3(0.98, 0.22, 0.006), Kit.put(Vector3(0, -0.21, 0.068)), Color("7da04a"), true)
	var stone := Color("c9a878")
	kit.box(Vector3(0.20, 0.24, 0.02), Kit.put(Vector3(0, 0.0, 0.078)), stone, true)      # and there he stands, awake
	kit.ball(Vector3(0.075, 0.075, 0.02), Vector3(0, 0.18, 0.085), stone.lightened(0.08), 12)
	for s in [-1.0, 1.0]:
		kit.beam(Vector3(s * 0.11, 0.09, 0.08), Vector3(s * 0.20, -0.08, 0.08), 0.06, stone, 0.02)
		kit.beam(Vector3(s * 0.055, -0.11, 0.08), Vector3(s * 0.065, -0.26, 0.08), 0.07, stone, 0.02)
		kit.ball(Vector3(0.009, 0.009, 0.005), Vector3(s * 0.026, 0.19, 0.105), Color("ffcf4a"), 6)
	for n in 5:
		kit.box(Vector3(0.05, 0.05, 0.01), Kit.put(Vector3(-0.38 + n * 0.055, -0.20 - 0.02 * (n % 2), 0.08)), Color("f0dcc0"), true)
		kit.triangle(Vector3(-0.41 + n * 0.055, -0.175 - 0.02 * (n % 2), 0.088), Vector3(-0.35 + n * 0.055, -0.175 - 0.02 * (n % 2), 0.088), Vector3(-0.38 + n * 0.055, -0.135 - 0.02 * (n % 2), 0.088), RED)

static func key() -> Node3D:
	var kit := Kit.new(1)
	var iron := Color("b08a4a")
	var ring := []
	for n in 17:
		ring.append(Vector3(cos(TAU * n / 16.0) * 0.09, 0.22 + sin(TAU * n / 16.0) * 0.09, 0))
	kit.tube(ring, ring.map(func(_p): return 0.018), 8, iron)
	kit.tube([Vector3(0, 0.13, 0), Vector3(0, -0.22, 0)], [0.02, 0.017], 8, iron)
	for y in [-0.12, -0.19]:
		kit.box(Vector3(0.085, 0.032, 0.022), Kit.put(Vector3(0.05, y, 0)), iron, true)
	var out := Node3D.new()
	var node := MeshInstance3D.new()
	node.mesh = kit.mesh(Kit.cloth())
	out.add_child(node)
	return out

static func pie(kit: Kit, at: Vector3) -> void:
	kit.turned([Vector2(0, 0), Vector2(0.13, 0), Vector2(0.18, 0.06), Vector2(0.185, 0.06)], 20, Kit.put(at), CLAY)
	kit.turned([Vector2(0.19, 0.055), Vector2(0.195, 0.075), Vector2(0.165, 0.085)], 20, Kit.put(at), Color("d99a4e"), Vector2.ONE, 0.02)
	kit.turned([Vector2(0.17, 0.068), Vector2(0, 0.082)], 20, Kit.put(at), Color("5f1f45"))
	for n in 5:
		var z := (n - 2) * 0.065
		var half := sqrt(maxf(0.0289 - z * z, 0.001))
		kit.beam(at + Vector3(-half, 0.085, z), at + Vector3(half, 0.085, z), 0.026, Color("e0a85a"))
		kit.beam(at + Vector3(z, 0.092, -half), at + Vector3(z, 0.092, half), 0.026, Color("e0a85a"))
