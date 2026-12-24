extends RefCounted
## The town's carpentry: every building and every bit of street furniture,
## drawn into a Kit. Fronts look along +z, and the ground is y = 0.

const Kit := preload("res://slice/kit.gd")

const PLASTER := [Color("f6e6c2"), Color("f0cf9c"), Color("f2d9c4"), Color("e9dfb8"), Color("ecc3a2"), Color("dfe3d2")]
const ROOFS := [Color("bd5a38"), Color("a34a40"), Color("5f7590"), Color("ad7238"), Color("7f5a72"), Color("6f8350")]
const THATCH := Color("bfa877")
const PAINT := [Color("3f6d7d"), Color("8c3b32"), Color("4f7043"), Color("c08a35"), Color("5b4a7a"), Color("d9cfb8")]
const WOOD := Color("573a26")
const TIMBER := Color("8a5c3a")        # the frames of houses: honey brown, so they read in the shade
const PALE := Color("8f6b47")
const STONE := Color("8b8378")
const CURTAINS := [Color("f0e6d2"), Color("d9726a"), Color("8fb0c9"), Color("e9c25f"), Color("a9c08a")]
const IRON := Color("33353b")
const GLOW := Color(1.0, 0.80, 0.46, 0.0)
const BLOOMS := [Color("d8433a"), Color("f0c040"), Color("e88fb0"), Color("f2ead8"), Color("8a6bd0")]

# ---------- pieces ----------

## Planks side by side, standing up, in the plane z = 0 of `where`.
static func boards(kit: Kit, wide: float, tall: float, where: Transform3D, colour: Color, each := 0.2) -> void:
	if kit.plain:
		kit.box(Vector3(wide, tall, 0.05), where * Kit.put(Vector3(0, tall * 0.5, 0)), colour)
		return
	var count := maxi(int(wide / each), 1)
	var w := wide / count
	for n in count:
		kit.box(Vector3(w * 0.94, tall, 0.05), where * Kit.put(Vector3(-wide * 0.5 + (n + 0.5) * w, tall * 0.5, kit.rng.randf() * 0.012)), kit.vary(colour, 0.16))

## A low wall of fitted stones, filling a box.
static func stones(kit: Kit, size: Vector3, where: Transform3D, colour := STONE, each := 0.5) -> void:
	if kit.plain:
		kit.box(size, where * Kit.put(Vector3(0, size.y * 0.5, 0)), colour)
		return
	kit.block(size + Vector3(0.04, 0, 0.1), where * Kit.put(Vector3(0, size.y * 0.5, 0)))
	kit.box(size * Vector3(0.96, 0.98, 0.9), where * Kit.put(Vector3(0, size.y * 0.49, 0)), colour.darkened(0.45))
	var rows := maxi(roundi(size.y / 0.3), 1)
	var h := size.y / rows
	for r in rows:
		var x := -size.x * 0.5
		while x < size.x * 0.5 - 0.05:
			var w := minf(each * kit.rng.randf_range(0.6, 1.4), size.x * 0.5 - x)
			kit.box(Vector3(w * 0.94, h * 0.93, size.z * kit.rng.randf_range(0.98, 1.12)), where * Kit.put(Vector3(x + w * 0.5, (r + 0.5) * h, 0), Vector3(0, kit.rng.randf_range(-0.03, 0.03), 0)), kit.vary(colour, 0.2))
			x += w

static func window(kit: Kit, where: Transform3D, wide: float, tall: float, paint: Color, shutters := true, box := false, lit := true) -> void:
	var z := 0.05
	kit.box(Vector3(wide, tall, 0.06), where, GLOW if lit else Color("3d4a5c"))
	if kit.plain:
		return
	var drape: Color = kit.vary(CURTAINS[kit.rng.randi() % CURTAINS.size()], 0.08)
	for s in [-1.0, 1.0]:                    # curtains, held back
		var top := [Vector3(s * wide * 0.5, tall * 0.5, 0.035), Vector3(s * wide * 0.10, tall * 0.5, 0.035)]
		var low := [Vector3(s * wide * 0.36, -tall * 0.12, 0.035), Vector3(s * wide * 0.5, -tall * 0.5, 0.035)]
		var ring := [top[0], top[1], low[0], low[1]]
		if s > 0.0:
			kit.quad(where * ring[0], where * ring[1], where * ring[2], where * ring[3], drape)
		else:
			kit.quad(where * ring[3], where * ring[2], where * ring[1], where * ring[0], drape)
	for s in [-1.0, 1.0]:
		kit.box(Vector3(0.09, tall + 0.16, 0.14), where * Kit.put(Vector3(s * (wide * 0.5 + 0.03), 0, z)), kit.vary(TIMBER))
		kit.box(Vector3(wide + 0.24, 0.09, 0.16), where * Kit.put(Vector3(0, s * (tall * 0.5 + 0.03), z)), kit.vary(TIMBER))
	kit.box(Vector3(0.045, tall, 0.09), where * Kit.put(Vector3(0, 0, z * 0.6)), TIMBER)
	kit.box(Vector3(wide, 0.045, 0.09), where * Kit.put(Vector3(0, tall * 0.12, z * 0.6)), TIMBER)
	if shutters:
		kit.block(Vector3(wide * 2.2, tall + 0.1, 0.5), where * Kit.put(Vector3(0, 0, 0.1)))
		for s in [-1.0, 1.0]:
			var hung: float = kit.rng.randf_range(0.05, 0.45)
			var at := where * Kit.put(Vector3(s * (wide * 0.5 + 0.09), -tall * 0.5, 0.09), Vector3(0, -s * hung, 0))
			boards(kit, wide * 0.52, tall, at * Kit.put(Vector3(s * wide * 0.27, 0, 0)), paint, 0.16)
			for y in [0.2, 0.8]:
				kit.box(Vector3(wide * 0.5, 0.07, 0.04), at * Kit.put(Vector3(s * wide * 0.27, tall * y, 0.04)), paint.darkened(0.3))
	if box:
		var at := where * Kit.put(Vector3(0, -tall * 0.5 - 0.16, 0.22))
		kit.box(Vector3(wide + 0.2, 0.2, 0.26), at, kit.vary(PALE), true)
		kit.block(Vector3(wide + 0.3, 0.6, 0.5), at)
		for n in 9:
			var bloom: Color = BLOOMS[kit.rng.randi() % BLOOMS.size()]
			var spot := Vector3(lerpf(-wide, wide, (n + 0.5) / 9.0) * 0.55, 0.16, kit.rng.randf_range(-0.07, 0.1))
			kit.ball(Vector3(0.1, 0.09, 0.1), (at * Kit.put(spot)).origin, kit.vary(Color("4c6b2c"), 0.25), 5)
			kit.ball(Vector3.ONE * 0.05, (at * Kit.put(spot + Vector3(0.02, 0.1, 0.03))).origin, bloom, 5)

static func door(kit: Kit, where: Transform3D, paint: Color, hood := true) -> void:
	kit.box(Vector3(1.22, 2.12, 0.1), where * Kit.put(Vector3(0, 1.06, 0)), TIMBER.darkened(0.2))
	boards(kit, 0.94, 1.95, where * Kit.put(Vector3(0, 0, 0.07)), paint, 0.19)
	for y in [0.35, 1.0]:
		kit.box(Vector3(0.85, 0.07, 0.03), where * Kit.put(Vector3(0, y, 0.12)), IRON)
	kit.ball(Vector3.ONE * 0.045, (where * Kit.put(Vector3(0.36, 1.0, 0.14))).origin, Color("d0a040"), 6)
	kit.box(Vector3(1.5, 0.2, 0.7), where * Kit.put(Vector3(0, -0.06, 0.4)), kit.vary(STONE))
	kit.box(Vector3(1.7, 0.16, 0.5), where * Kit.put(Vector3(0.04, -0.2, 0.8)), kit.vary(STONE))
	kit.box(Vector3(0.36, 0.36, 0.03), where * Kit.put(Vector3(0, 1.48, 0.105), Vector3(0, 0, PI * 0.25)), paint.darkened(0.3))
	kit.box(Vector3(0.27, 0.27, 0.03), where * Kit.put(Vector3(0, 1.48, 0.12), Vector3(0, 0, PI * 0.25)), GLOW)
	for lean in [-0.785, 0.785]:
		kit.box(Vector3(0.025, 0.28, 0.02), where * Kit.put(Vector3(0, 1.48, 0.14), Vector3(0, 0, lean)), IRON)
	if not kit.plain:                        # a lamp beside it, and pots on the step
		kit.block(Vector3(0.36, 0.55, 0.5), where * Kit.put(Vector3(0.86, 1.86, 0.2)))
		kit.beam(where * Vector3(0.86, 1.98, 0.02), where * Vector3(0.86, 1.98, 0.26), 0.05, IRON)
		kit.box(Vector3(0.15, 0.2, 0.15), where * Kit.put(Vector3(0.86, 1.82, 0.24)), GLOW, true)
		kit.box(Vector3(0.2, 0.04, 0.2), where * Kit.put(Vector3(0.86, 1.94, 0.24)), IRON, true)
		for s in [-1.0, 1.0]:
			var at := where * Vector3(s * 0.82, -0.1, 0.42)
			kit.turned([Vector2(0.12, 0), Vector2(0.18, 0.28), Vector2(0.15, 0.3)], 9, Kit.put(at), kit.vary(Color("b5653f")))
			kit.ball(Vector3(0.21, 0.2, 0.21), at + Vector3(0, 0.42, 0), kit.vary(Color("5c8a3a")), 8, 0.08)
			for n in 5:
				kit.ball(Vector3.ONE * 0.05, at + Vector3(cos(n * 1.26) * 0.17, 0.48 + 0.05 * (n % 2), sin(n * 1.26) * 0.17), BLOOMS[(n + int(s)) % BLOOMS.size()], 5)
	if hood:
		kit.block(Vector3(2.1, 1.05, 1.3), where * Kit.put(Vector3(0, 2.3, 0.45)))
		for s in [-1.0, 1.0]:
			kit.beam(where * Vector3(s * 0.72, 1.7, 0.04), where * Vector3(s * 0.72, 2.25, 0.7), 0.09, TIMBER)
		for s in [-1.0, 1.0]:                # its own little gable
			for n in 4:
				kit.box(Vector3(0.92, 0.07, 0.25), where * Kit.put(Vector3(s * 0.40, 2.44, 0.10 + n * 0.235), Vector3(0, 0, -s * 0.62)), kit.vary(PALE.darkened(0.12), 0.2), true)
			kit.beam(where * Vector3(s * 0.74, 2.16, 0.92), where * Vector3(0, 2.72, 0.92), 0.08, TIMBER)
		kit.beam(where * Vector3(-0.68, 2.22, 0.90), where * Vector3(0.68, 2.22, 0.90), 0.08, TIMBER)

## How high a roof hangs over its walls, 0..1, from the ridge (0) to the wall (1).
static func hang(u: float) -> float:
	return 1.0 - u - 0.085 * sin(PI * minf(absf(u), 1.0))

## A pitched roof of overlapping shingles, its ridge along x, sitting on walls
## `wide` by `deep`. It sags with age and some shingles have slipped.
static func roof(kit: Kit, wide: float, deep: float, base_y: float, rise: float, colour: Color, wall: Color, over := 0.45, sag := 0.16, thatch := false) -> void:
	var half := deep * 0.5
	var slope := rise / half
	var long := wide + over * 2.0
	var solid := PackedVector3Array()
	for x: float in [-long * 0.5 - 0.24, long * 0.5 + 0.24]:
		for z in [-1.0, 1.0]:
			solid.append(Vector3(x, base_y - over * slope - 0.38, (half + over + 0.26) * z))
		solid.append(Vector3(x, base_y + rise + 0.12, 0))
	kit.hull(solid)
	var drop := func(x: float, z := 0.0) -> float:     # the ridge sinks, the eaves are held by the walls
		var u := x / (long * 0.5)
		return -sag * (1.0 - u * u) * (1.0 - minf(z / half, 1.0))
	for s in [-1.0, 1.0]:                    # the gable ends, boarded and beamed
		var x: float = s * wide * 0.5
		var out: float = s * 0.06
		var bends := [1.0, 0.75, 0.5, 0.25, 0.0]
		for n in 4:
			var low := Vector3(x, base_y + rise * hang(bends[n]) - 0.04, half * bends[n])
			var high := Vector3(x, base_y + rise * hang(bends[n + 1]) - 0.04, half * bends[n + 1])
			var turn := Vector3(1, 1, -1)
			if s > 0.0:
				kit.quad(low, low * turn, high * turn, high, wall)
			else:
				kit.quad(low * turn, low, high, high * turn, wall)
			for t in [-1.0, 1.0]:            # the barge boards bend with it
				var ox: float = s * (long * 0.5 + 0.02)
				kit.beam(Vector3(ox, low.y + 0.02, low.z * t), Vector3(ox, high.y + 0.02, high.z * t), 0.09, kit.vary(TIMBER), 0.24)
		for t in [-1.0, 1.0]:
			var ox: float = s * (long * 0.5 + 0.02)
			kit.beam(Vector3(ox, base_y - over * slope * 0.62, (half + over) * t), Vector3(ox, base_y, half * t), 0.09, kit.vary(TIMBER), 0.24)
			kit.beam(Vector3(x + out, base_y + 0.1, half * 0.45 * t), Vector3(x + out, base_y + rise * 0.48, half * 0.05 * t), 0.12, kit.vary(TIMBER))
		kit.beam(Vector3(x + out, base_y + 0.05, -half), Vector3(x + out, base_y + 0.05, half), 0.16, kit.vary(TIMBER))
		kit.beam(Vector3(x + out, base_y, 0), Vector3(x + out, base_y + rise - 0.1, 0), 0.15, kit.vary(TIMBER))
	var tile := 0.46
	var courses := 4 if kit.plain else 5 if thatch else maxi(int((half + over) * sqrt(1.0 + slope * slope) / tile), 4)
	var each := 4 if kit.plain else maxi(int(long / (0.125 if thatch else tile)), 6)
	var thick := 0.12 if thatch else 0.075
	# the slope is a curve: steep at the ridge, easy at the eaves
	var fall := func(z: float) -> float:
		return base_y + rise * hang(z / half) if z < half else base_y - (z - half) * slope * 0.62
	for side in [-1.0, 1.0]:
		for c in courses:
			var t0 := float(c) / courses             # 0 at the eaves, 1 at the ridge
			var t1 := minf((c + 1.25) / courses, 1.0)
			var z0 := (half + over) * (1.0 - t0)
			var z1 := (half + over) * (1.0 - t1)
			var y0: float = fall.call(z0)
			var y1: float = fall.call(z1)
			for n in each:
				var x0 := -long * 0.5 + long * (n + 0.02 + (0.5 if c % 2 == 1 else 0.0) * 0.5) / each
				var x1 := minf(x0 + long / each * (1.0 if thatch else 0.95), long * 0.5)
				var slip := kit.rng.randf_range(0.0, 0.16 if thatch else 0.05) + (0.12 if kit.rng.randf() < 0.03 else 0.0)
				var lift := (0.13 if thatch else 0.05) + kit.rng.randf_range(0.0, 0.035)
				var tone := kit.vary(colour, 0.11 if thatch else 0.17)
				var a := Vector3(x0, y0 + lift + drop.call(x0, z0) - slip * slope, (z0 + slip) * side)
				var b := Vector3(x1, y0 + lift + drop.call(x1, z0) - slip * slope, (z0 + slip) * side)
				var e := Vector3(x1, y1 + drop.call(x1, z1), z1 * side)
				var d := Vector3(x0, y1 + drop.call(x0, z1), z1 * side)
				var down := Vector3(0, -thick, -0.02 * side)
				if c < 3 and not kit.plain:          # the eaves are seen from below as well
					var wide_ := Vector3(long / each - (x1 - x0), 0, 0) if n < each - 1 else Vector3.ZERO
					if side > 0.0:
						kit.quad(d + down, e + down + wide_, b + down + wide_, a + down, TIMBER.darkened(0.3))
					else:
						kit.quad(e + down + wide_, d + down, a + down, b + down + wide_, TIMBER.darkened(0.3))
				if thatch or kit.plain:
					if side > 0.0:
						kit.quad(a, b, e, d, tone)
						kit.quad(a + down, b + down, b, a, tone.darkened(0.28 if thatch else 0.45))
					else:
						kit.quad(b, a, d, e, tone)
						kit.quad(b + down, a + down, a, b, tone.darkened(0.28 if thatch else 0.45))
				else:                                # a tile with a rounded foot
					var a1 := a.lerp(d, 0.26)
					var b1 := b.lerp(e, 0.26)
					var a2 := a.lerp(b, 0.24)
					var b2 := a.lerp(b, 0.76)
					if side > 0.0:
						kit.quad(a1, b1, e, d, tone)
						kit.quad(a2, b2, b1, a1, tone)
						kit.quad(a2 + down, b2 + down, b2, a2, tone.darkened(0.45))
					else:
						kit.quad(b1, a1, d, e, tone)
						kit.quad(b2, a2, a1, b1, tone)
						kit.quad(b2 + down, a2 + down, a2, b2, tone.darkened(0.45))
		# the boards beneath, so no sky shows between shingles or under the eaves
		var parts := 2 if kit.plain else 4
		var reach := [half + over, half, half * 0.62, half * 0.3, 0.0]
		for n in parts:
			var x0 := lerpf(-long * 0.5, long * 0.5, float(n) / parts)
			var x1 := lerpf(-long * 0.5, long * 0.5, (n + 1.0) / parts)
			for r in 4:
				var a := Vector3(x0, fall.call(reach[r]) - 0.07 + drop.call(x0, reach[r]), reach[r] * side)
				var b := Vector3(x1, fall.call(reach[r]) - 0.07 + drop.call(x1, reach[r]), reach[r] * side)
				var e := Vector3(x1, fall.call(reach[r + 1]) - 0.07 + drop.call(x1, reach[r + 1]), reach[r + 1] * side)
				var d := Vector3(x0, fall.call(reach[r + 1]) - 0.07 + drop.call(x0, reach[r + 1]), reach[r + 1] * side)
				var k := Vector3(0, -0.05 - thick * 0.6, 0)
				if side > 0.0:
					kit.quad(a, b, e, d, colour.darkened(0.55))
					kit.quad(d + k, e + k, b + k, a + k, TIMBER.darkened(0.25))
				else:
					kit.quad(b, a, d, e, colour.darkened(0.55))
					kit.quad(e + k, d + k, a + k, b + k, TIMBER.darkened(0.25))
	if thatch:                               # a thick roll along the top, pegged with hazel
		var path := []
		var fat := []
		for n in 9:
			var x := lerpf(-long * 0.5 - 0.04, long * 0.5 + 0.04, n / 8.0)
			path.append(Vector3(x, base_y + rise + drop.call(x) + 0.05, 0))
			fat.append(0.26)
		kit.tube(path, fat, 7, colour.darkened(0.14))
		if not kit.plain:
			for n in int(long / 0.5):
				var x := -long * 0.5 + 0.25 + n * 0.5
				for t in [-1.0, 1.0]:
					kit.beam(Vector3(x - 0.2, base_y + rise + drop.call(x) + 0.22, 0.2 * t), Vector3(x + 0.2, base_y + rise + drop.call(x) + 0.02, 0.33 * t), 0.045, TIMBER.darkened(0.2))
		return
	for n in each:                           # ridge caps
		var x := -long * 0.5 + long * (n + 0.5) / each
		kit.box(Vector3(long / each * 1.05, 0.1, 0.3), Kit.put(Vector3(x, base_y + rise + drop.call(x) + 0.06, 0), Vector3(0, 0, kit.rng.randf_range(-0.04, 0.04))), kit.vary(colour.darkened(0.2), 0.15))

static func chimney(kit: Kit, at: Vector3, tall: float, wide := 0.7) -> void:
	stones(kit, Vector3(wide, tall * 0.62, wide), Kit.put(at), Color("a08c7c"), 0.36)
	stones(kit, Vector3(wide * 0.84, tall * 0.38, wide * 0.84), Kit.put(at + Vector3(0, tall * 0.62, 0), Vector3(0.02, 0.05, -0.03)), Color("a58a76"), 0.32)
	kit.box(Vector3(wide * 0.84 + 0.22, 0.14, wide * 0.84 + 0.22), Kit.put(at + Vector3(0, tall + 0.05, 0), Vector3(0.02, 0.05, -0.03)), STONE, true)
	for s in ([-0.16, 0.17] if wide > 0.6 else [0.0]):
		kit.turned([Vector2(0.14, 0), Vector2(0.11, 0.36), Vector2(0.15, 0.44), Vector2(0.09, 0.45)], 8, Kit.put(at + Vector3(s, tall + 0.1, s * 0.4), Vector3(0, 0, -s * 0.3)), kit.vary(Color("b5653f")))

## Timbered walls round a storey `wide` by `deep`, from `y` up `tall`.
static func storey(kit: Kit, wide: float, deep: float, y: float, tall: float, wall: Color) -> void:
	kit.box(Vector3(wide, tall, deep), Kit.put(Vector3(0, y + tall * 0.5, 0)), wall, true)
	kit.block(Vector3(wide + 0.3, tall + y if y < 1.0 else tall + 0.35, deep + 0.3), Kit.put(Vector3(0, (y + tall) * 0.5 if y < 1.0 else y + tall * 0.5 - 0.175, 0)))
	for turn in 4:
		var long := wide if turn % 2 == 0 else deep
		var off := (deep if turn % 2 == 0 else wide) * 0.5
		var t := Kit.put(Vector3.ZERO, Vector3(0, PI * 0.5 * turn, 0))
		for h in [y + 0.09, y + tall - 0.09]:
			kit.box(Vector3(long + 0.1, 0.18, 0.12), t * Kit.put(Vector3(0, h, off + 0.02)), kit.vary(TIMBER))
		var studs := maxi(roundi(long / 1.35), 2)
		for n in studs + 1:
			var x := lerpf(-long * 0.5 + 0.03, long * 0.5 - 0.03, float(n) / studs)
			kit.box(Vector3(0.17 if n == 0 or n == studs else 0.12, tall, 0.1), t * Kit.put(Vector3(x, y + tall * 0.5, off + 0.02)), kit.vary(TIMBER))
		for s in [-1.0, 1.0]:                # braces at the corners
			var x: float = s * (long * 0.5 - 0.05)
			kit.beam(t * Vector3(x, y + tall * 0.25, off + 0.015), t * Vector3(x - s * long / studs * 0.92, y + tall * 0.94, off + 0.015), 0.11, kit.vary(TIMBER), 0.08)

# ---------- whole buildings ----------

## What makes each design itself. `wing`: a gable standing out at the front, at that
## share of the width. `tower`: a round stair turret on that side. `dormers`: windows in the roof.
const SHAPES := [
	{"thatch": true, "dormers": [0.29]},
	{"wing": 0.28},
	{"tower": 1.0},
	{"thatch": true, "wing": -0.27},
	{"stone": true, "dormers": [-0.24]},
	{"dormers": [-0.27, 0.27]},
	{"stone": true, "tower": -1.0},
	{"thatch": true, "dormers": [-0.25, 0.25]},
	{},
	{"dormers": [-0.3, 0.3]},
]

## A home. `leafy` gets the ivy. Returns where the smoke comes out.
static func home(kit: Kit, leafy: Kit, wide: float, deep: float, floors: int, look: int, worn := 1.0) -> Vector3:
	var rng := kit.rng
	var shape: Dictionary = SHAPES[look % SHAPES.size()]
	var wall: Color = PLASTER[look % PLASTER.size()]
	var tiles: Color = THATCH if shape.has("thatch") else ROOFS[(look * 2 + look / 3) % ROOFS.size()]
	var thatch: bool = shape.has("thatch")
	var paint: Color = PAINT[(look * 5 + 1) % PAINT.size()]
	var first := kit.points.size()
	for t in [[wide, deep, 0.0], [deep, wide, PI * 0.5]]:
		for s in [0.0, PI]:
			stones(kit, Vector3(t[0] + 0.24, 0.5, 0.3), Kit.put(Vector3.ZERO, Vector3(0, t[2] + s, 0)) * Kit.put(Vector3(0, 0, t[1] * 0.5 - 0.05)))
	var y := 0.45
	if shape.has("stone"):                   # the ground floor in fieldstone
		kit.block(Vector3(wide + 0.3, 2.9, deep + 0.3), Kit.put(Vector3(0, 1.45, 0)))
		var solid := kit.blocks.size()
		for t in [[wide, deep, 0.0], [deep, wide, PI * 0.5]]:
			for s in [0.0, PI]:
				stones(kit, Vector3(t[0], 2.45, 0.24), Kit.put(Vector3(0, y, 0), Vector3(0, t[2] + s, 0)) * Kit.put(Vector3(0, 0, t[1] * 0.5 - 0.11)), Color("b3a692"), 0.62)
		kit.blocks.resize(solid)
	else:
		storey(kit, wide, deep, y, 2.45, wall)
	var slots := maxi(roundi(wide / 1.7), 2)
	var way := look % slots
	var out_x: float = shape.get("wing", 0.0) * wide
	if shape.has("wing"):                    # the door keeps clear of the gable
		way = 0 if out_x > 0.0 else slots - 1
	for n in slots:
		var x := lerpf(-wide * 0.5, wide * 0.5, (n + 0.5) / slots)
		if n == way:
			door(kit, Kit.put(Vector3(x, y, deep * 0.5 + 0.03)), paint, floors == 1)
		elif not (shape.has("wing") and absf(x - out_x) < 1.9) and not (shape.has("tower") and x * shape.tower > wide * 0.5 - 1.5):
			window(kit, Kit.put(Vector3(x, y + 1.35, deep * 0.5 + 0.03)), 0.78, 0.96, paint, true, rng.randf() < 0.85, rng.randf() < 0.8)
	for s in [-1.0, 1.0]:
		if rng.randf() < 0.8:
			window(kit, Kit.put(Vector3(s * (wide * 0.5 + 0.03), y + 1.35, rng.randf_range(-0.2, 0.0) * deep), Vector3(0, s * PI * 0.5, 0)), 0.7, 0.85, paint, true, false, rng.randf() < 0.6)
	window(kit, Kit.put(Vector3(0, y + 1.35, -deep * 0.5 - 0.03), Vector3(0, PI, 0)), 0.7, 0.85, paint)
	var w := wide
	var d := deep
	y += 2.45
	if floors > 1:                           # the upper floor leans out over the street
		w += 0.5
		d += 0.6
		for n in int(w / 0.6):
			kit.box(Vector3(0.13, 0.16, d + 0.16), Kit.put(Vector3(-w * 0.5 + 0.3 + n * 0.6, y + 0.06, 0)), kit.vary(TIMBER), true)
		y += 0.12
		storey(kit, w, d, y, 2.15, PLASTER[(look + 1) % PLASTER.size()])
		for n in slots:
			var x := lerpf(-w * 0.5, w * 0.5, (n + 0.5) / slots)
			if not (shape.has("wing") and absf(x - out_x) < 1.9) and not (shape.has("tower") and x * shape.tower > wide * 0.5 - 1.5):
				window(kit, Kit.put(Vector3(x, y + 1.12, d * 0.5 + 0.03)), 0.72, 0.9, paint, true, rng.randf() < 0.7, rng.randf() < 0.7)
		for s in [-1.0, 1.0]:
			window(kit, Kit.put(Vector3(s * (w * 0.5 + 0.03), y + 1.12, -0.3), Vector3(0, s * PI * 0.5, 0)), 0.66, 0.8, paint, true, false, rng.randf() < 0.5)
		y += 2.15
	var rise := d * (rng.randf_range(0.70, 0.84) if worn > 0.0 else 0.62)
	y += 0.14                                # clear of the beams on top of the walls
	roof(kit, w, d, y, rise, tiles, wall, 0.62 if thatch else 0.5, 0.24 * worn, thatch)
	if shape.has("wing"):
		_wing(kit, Vector3(out_x, 0, d * 0.5), y, d, rise, wall if floors == 1 else PLASTER[(look + 1) % PLASTER.size()], tiles, paint, thatch, floors)
	if shape.has("tower"):
		_tower(kit, Vector3(shape.tower * (wide * 0.5 - 0.35), 0, deep * 0.5 - 0.35), y, wall, tiles, paint)
	for u: float in shape.get("dormers", []):
		_dormer(kit, Vector3(u * w, y, 0), d, rise, wall, tiles, paint, thatch)
	kit.set_meta("roof", [y, d, rise])
	kit.set_meta("door", lerpf(-wide * 0.5, wide * 0.5, (way + 0.5) / slots))
	kit.set_meta("front", [out_x - 1.7, out_x + 1.7, 1.0] if shape.has("wing") else [shape.tower * wide * 0.5 - 1.6, shape.tower * wide * 0.5 + 1.6, 0.9] if shape.has("tower") else [0.0, 0.0, 0.0])
	var side := 1.0 if look % 2 == 0 else -1.0
	if shape.has("wing"):
		side = -signf(out_x)
	var stack := Vector3(side * w * 0.29, y + rise * 0.25, -d * 0.16)
	chimney(kit, stack, rise * 0.75 + 1.0, 0.82)
	if leafy != null and worn > 0.5:
		var from := -side
		leafy.ivy(Vector3(from * wide * 0.5, 0, -0.2), Vector3.BACK, Vector3(from, 0, 0), deep * 0.8, y * 0.95, 120)
		if look % 3 != 1 and not shape.has("tower"):
			leafy.ivy(Vector3(from * (wide * 0.5 - 0.5), 0, deep * 0.5), Vector3.RIGHT, Vector3.BACK, 1.3, y * 0.9, 60, BLOOMS[[2, 0, 4][look % 3]])
		for n in 9:                          # weeds along the footing
			var a := rng.randf_range(-0.5, 0.5)
			var at := Vector3(a * wide, 0, (deep * 0.5 + 0.3) * (1 if n % 2 == 0 else -1))
			if absf(at.x - lerpf(-wide * 0.5, wide * 0.5, (way + 0.5) / slots)) > 1.0 or n % 2 == 1:
				leafy.fern(at, rng.randf_range(0.35, 0.6), 6, Color(0.17, 0.30, 0.07))
		_settle(leafy, 0, look, worn)
	_settle(kit, first, look, worn)
	return stack + Vector3(0, rise * 0.75 + 1.6, 0)

## Old houses lean a little, and spread as they go up. No two the same way.
static func _settle(kit: Kit, first: int, look: int, worn: float) -> void:
	var lean := (0.022 if look % 2 == 0 else -0.018) * worn
	for i in range(first, kit.points.size()):
		var p := kit.points[i]
		var up := maxf(p.y - 0.5, 0.0)
		kit.points[i] = Vector3(p.x * (1.0 + 0.008 * up * worn) + lean * up + 0.035 * worn * sin(p.y * 1.4 + look), p.y + 0.028 * worn * sin(p.x * 1.1 + look * 2.0) * minf(up, 1.0), p.z * (1.0 + 0.006 * up * worn) + 0.03 * worn * sin(p.y * 1.1 + look * 1.7))

## A gabled bay at the front, its ridge running back into the roof.
static func _wing(kit: Kit, at: Vector3, y: float, deep: float, rise: float, wall: Color, tiles: Color, paint: Color, thatch: bool, floors: int) -> void:
	var wide := 2.7
	var out := 0.95
	var top := y + (0.15 if floors == 1 else 0.0)
	var long := out + 1.2
	var middle := at + Vector3(0, 0, out - long * 0.5)
	kit.block(Vector3(wide + 0.4, top, long + 0.25), Kit.put(middle + Vector3(0, top * 0.5, 0.12)))
	for s in [-1.0, 1.0]:
		stones(kit, Vector3(long, 0.95, 0.24), Kit.put(middle + Vector3(s * wide * 0.5, 0, 0), Vector3(0, PI * 0.5, 0)), Color("b3a692"), 0.5)
	stones(kit, Vector3(wide + 0.2, 0.95, 0.24), Kit.put(at + Vector3(0, 0, out - 0.02)), Color("b3a692"), 0.5)
	kit.box(Vector3(wide, top - 0.9, long), Kit.put(middle + Vector3(0, 0.9 + (top - 0.9) * 0.5, 0)), wall, true)
	for h in ([0.98, top - 0.08] if floors == 1 else [0.98, 2.95, top - 0.08]):
		kit.box(Vector3(wide + 0.1, 0.17, 0.14), Kit.put(at + Vector3(0, h, out + 0.02)), kit.vary(TIMBER))
		for s in [-1.0, 1.0]:
			kit.box(Vector3(0.12, 0.17, long), Kit.put(middle + Vector3(s * (wide * 0.5 + 0.01), h, 0)), kit.vary(TIMBER))
	for x in [-wide * 0.5 + 0.04, wide * 0.5 - 0.04]:
		kit.box(Vector3(0.18, top - 0.9, 0.18), Kit.put(at + Vector3(x, 0.9 + (top - 0.9) * 0.5, out - 0.03)), kit.vary(TIMBER))
	window(kit, Kit.put(at + Vector3(0, 1.85, out + 0.03)), 1.35, 1.15, paint, false, true)
	if floors > 1:
		window(kit, Kit.put(at + Vector3(0, 4.1, out + 0.03)), 0.9, 1.0, paint, true, true)
	# the roof: the same carpentry, turned a quarter
	var high := minf(wide * 0.5 * rise / (deep * 0.5) * 1.12, rise * 0.86)
	var back := deep * 0.5 * (high / rise) + 0.35
	var from := kit.base
	kit.base = from * Kit.put(Vector3(at.x, 0, at.z + (out - back) * 0.5), Vector3(0, -PI * 0.5, 0))
	roof(kit, out + back, wide + 0.1, top + 0.1, high, tiles, wall, 0.38, 0.05, thatch)
	kit.base = from
	window(kit, Kit.put(at + Vector3(0, top + high * 0.36, out + 0.05)), 0.42, 0.5, paint, false)

## A round stair tower with a witch's hat.
static func _tower(kit: Kit, at: Vector3, y: float, wall: Color, tiles: Color, paint: Color) -> void:
	var r := 1.18
	var tall := y + 1.25
	kit.round_block(r + 0.1, tall + 1.4, at)
	kit.turned([Vector2(r + 0.16, 0), Vector2(r + 0.08, 1.1), Vector2(r, 1.15)], 14, Kit.put(at), Color("b3a692"), Vector2.ONE, 0.006)
	kit.turned([Vector2(r, 1.1), Vector2(r - 0.05, tall * 0.6), Vector2(r + 0.06, tall)], 14, Kit.put(at), wall)
	for h in [1.15, tall * 0.62, tall - 0.12]:
		kit.turned([Vector2(r - 0.02, h - 0.09), Vector2(r + 0.08, h), Vector2(r - 0.02, h + 0.09)], 14, Kit.put(at), TIMBER)
	for n in 9:
		var a := TAU * n / 9.0
		var out := Vector3(sin(a), 0, cos(a))
		kit.beam(at + out * (r - 0.01) + Vector3(0, tall * 0.62, 0), at + out * (r + 0.05) + Vector3(0, tall, 0), 0.12, kit.vary(TIMBER))
	for spot in [[0.35 * signf(at.x), 2.2], [0.0, tall - 0.95], [1.25 * signf(at.x), tall - 0.95]]:
		var out := Vector3(sin(spot[0]), 0, cos(spot[0]))
		window(kit, Kit.put(at + out * (r + 0.01) + Vector3(0, spot[1], 0), Vector3(0, spot[0], 0)), 0.5, 0.72, paint, false)
	var hat := 3.5
	var rows := 4 if kit.plain else 9
	for c in rows:                           # tiles, course by course, up to a bent tip
		var t0 := float(c) / rows
		var t1 := minf((c + 1.2) / rows, 1.0)
		var many := 8 if kit.plain else maxi(int(18.0 * (1.0 - t0 * 0.72)), 6)
		for n in many:
			var a0 := TAU * (n + 0.5 * (c % 2)) / many
			var a1 := a0 + TAU / many * 0.97
			var ring := func(a: float, t: float, lift: float) -> Vector3:
				var wide := (r + 0.5) * pow(1.0 - t, 1.25) + lift
				return at + Vector3(sin(a) * wide + 0.35 * t * t * signf(at.x), tall - 0.22 + hat * t, cos(a) * wide)
			var low_a: Vector3 = ring.call(a0, t0, 0.06)
			var low_b: Vector3 = ring.call(a1, t0, 0.06)
			var tone := kit.vary(tiles, 0.17)
			kit.quad(low_a, low_b, ring.call(a1, t1, 0.0), ring.call(a0, t1, 0.0), tone)
			kit.quad(low_a - Vector3(0, 0.08, 0), low_b - Vector3(0, 0.08, 0), low_b, low_a, tone.darkened(0.45))
			if c == 0:
				kit.quad(at + Vector3(0, tall - 0.15, 0), at + Vector3(0, tall - 0.15, 0), low_b - Vector3(0, 0.08, 0), low_a - Vector3(0, 0.08, 0), TIMBER.darkened(0.3))
	var tip := at + Vector3(0.35 * signf(at.x), tall - 0.25 + hat, 0)
	kit.ball(Vector3.ONE * 0.13, tip, Color("d0a040"), 7)
	kit.beam(tip, tip + Vector3(0.05, 0.7, 0), 0.045, IRON)
	kit.triangle(tip + Vector3(0.05, 0.68, 0), tip + Vector3(0.05, 0.42, 0), tip + Vector3(0.55, 0.55, 0), paint)
	kit.triangle(tip + Vector3(0.05, 0.42, 0), tip + Vector3(0.05, 0.68, 0), tip + Vector3(0.55, 0.55, 0), paint)

## A small gabled window standing up out of the front slope.
static func _dormer(kit: Kit, at: Vector3, deep: float, rise: float, wall: Color, tiles: Color, paint: Color, thatch: bool) -> void:
	var half := deep * 0.5
	var z := half * 0.70                      # where its face stands
	var foot := at.y + rise * hang(0.70) - 0.05
	var tall := 0.95
	var wide := 1.15
	var head := foot + tall
	var back := z
	while back > 0.1 and at.y + rise * hang(back / half) < head + 0.55:
		back -= 0.1
	var long := z - back
	kit.box(Vector3(wide, tall + 0.3, long), Kit.put(Vector3(at.x, foot + tall * 0.5 - 0.15, z - long * 0.5)), wall, true)
	for s in [-1.0, 1.0]:
		kit.box(Vector3(0.13, tall + 0.3, 0.13), Kit.put(Vector3(at.x + s * wide * 0.5, foot + tall * 0.5 - 0.15, z)), kit.vary(TIMBER))
	window(kit, Kit.put(Vector3(at.x, foot + 0.50, z + 0.03)), 0.62, 0.66, paint, false, not thatch)
	var solid := kit.blocks.size()
	var from := kit.base
	kit.base = from * Kit.put(Vector3(at.x, 0, z - long * 0.5), Vector3(0, -PI * 0.5, 0))
	roof(kit, long, wide, head, 0.62, tiles, wall, 0.24, 0.0, thatch)
	kit.base = from
	kit.blocks.resize(solid)

# ---------- street furniture ----------

static func fence(kit: Kit, from: Vector3, to: Vector3, broken := 0.08) -> void:
	var way := (to - from).normalized()
	var long := from.distance_to(to)
	var face := Vector3(0, atan2(-way.z, way.x), 0)
	var posts := maxi(int(long / 2.0), 1)
	kit.block(Vector3(long + 0.1, 1.0, 0.2), Kit.put(from.lerp(to, 0.5) + Vector3(0, 0.5, 0), face))
	for n in posts + 1:
		var at := from.lerp(to, float(n) / posts)
		kit.box(Vector3(0.13, 1.15, 0.13), Kit.put(at + Vector3(0, 0.56, 0), face + Vector3(kit.rng.randf_range(-0.07, 0.07), 0, kit.rng.randf_range(-0.07, 0.07))), kit.vary(PALE.darkened(0.25)))
	for n in posts:
		var a := from.lerp(to, float(n) / posts)
		var b := from.lerp(to, (n + 1.0) / posts)
		for h in [0.42, 0.86]:
			var lost := kit.rng.randf() < broken
			kit.beam(a + Vector3(0, h, 0), b + Vector3(0, 0.05 if lost else h + kit.rng.randf_range(-0.05, 0.05), 0), 0.08, kit.vary(PALE.darkened(0.15), 0.2), 0.05)
		for k in 6:
			if kit.rng.randf() > broken * 1.5:
				var tall := kit.rng.randf_range(0.85, 1.05)
				kit.box(Vector3(0.12, tall, 0.035), Kit.put(a.lerp(b, (k + 0.6) / 6.5) + Vector3(0, tall * 0.5 + 0.08, 0), face + Vector3(0, 0, kit.rng.randf_range(-0.07, 0.07))) * Kit.put(Vector3(0, 0, 0.06)), kit.vary(PALE, 0.2))

static func barrel(kit: Kit, at: Vector3, size := 1.0) -> void:
	var t := Transform3D(Basis.from_euler(Vector3(0, kit.rng.randf() * 6.0, 0)).scaled(Vector3.ONE * size), at)
	kit.round_block(0.37 * size, 0.92 * size, at)
	kit.turned([Vector2(0.28, 0), Vector2(0.35, 0.25), Vector2(0.37, 0.45), Vector2(0.35, 0.65), Vector2(0.28, 0.9), Vector2(0.25, 0.9), Vector2(0.25, 0.84), Vector2(0, 0.84)], 12, t, kit.vary(PALE.darkened(0.1)))
	for y in [0.17, 0.7]:
		kit.turned([Vector2(0.345, y - 0.035), Vector2(0.36, y), Vector2(0.355, y + 0.04)], 12, t, IRON)

static func crate(kit: Kit, at: Vector3, size := 0.6, full := Color(0, 0, 0, 0)) -> void:
	var t := Kit.put(at, Vector3(0, kit.rng.randf_range(-0.5, 0.5), 0))
	kit.box(Vector3.ONE * size * 0.92, t * Kit.put(Vector3(0, size * 0.46, 0)), PALE.darkened(0.45))
	kit.block(Vector3.ONE * size, t * Kit.put(Vector3(0, size * 0.5, 0)))
	for turn in 4:
		var side := t * Kit.put(Vector3.ZERO, Vector3(0, PI * 0.5 * turn, 0))
		for y in 3:
			kit.box(Vector3(size, size * 0.28, 0.04), side * Kit.put(Vector3(0, size * (0.17 + y * 0.33), size * 0.48)), kit.vary(PALE, 0.18))
	if full.a > 0.0:
		for n in 9:
			kit.ball(Vector3.ONE * size * 0.16, t * Vector3((n % 3 - 1) * size * 0.28, size * 0.98, (n / 3 - 1) * size * 0.28), kit.vary(full, 0.2), 7)

## Split logs, stacked against something behind them.
static func logs(kit: Kit, where: Transform3D, wide: float) -> void:
	kit.block(Vector3(wide, 0.95, 0.72), where * Kit.put(Vector3(0, 0.47, 0)))
	for row in 4:
		for n in int(wide / 0.24) - row % 2:
			var at := where * Kit.put(Vector3(-wide * 0.5 + 0.14 + n * 0.24 + (row % 2) * 0.12, 0.13 + row * 0.21, 0), Vector3(PI * 0.5, 0, 0))
			var r := kit.rng.randf_range(0.1, 0.13)
			kit.turned([Vector2(r, -0.35), Vector2(r, 0.35)], 7, at, kit.vary(Color("5e4632")))
			kit.turned([Vector2(r, 0.35), Vector2(0, 0.36)], 7, at, kit.vary(Color("c49a68"), 0.1))

static func lantern(kit: Kit, at: Vector3, turn: float) -> void:
	var t := Kit.put(at, Vector3(0.02, turn, 0.03))
	stones(kit, Vector3(0.5, 0.3, 0.5), t, STONE, 0.3)
	kit.box(Vector3(0.14, 2.9, 0.14), t * Kit.put(Vector3(0, 1.6, 0)), kit.vary(WOOD))
	kit.block(Vector3(0.2, 3.0, 0.2), t * Kit.put(Vector3(0, 1.5, 0)))
	kit.block(Vector3(0.35, 0.9, 0.95), t * Kit.put(Vector3(0, 2.6, 0.4)))
	kit.beam(t * Vector3(0, 2.85, 0), t * Vector3(0, 2.95, 0.75), 0.1, WOOD)
	kit.beam(t * Vector3(0, 2.4, 0), t * Vector3(0, 2.86, 0.42), 0.07, WOOD)
	kit.box(Vector3(0.2, 0.28, 0.2), t * Kit.put(Vector3(0, 2.6, 0.66)), GLOW, true)
	for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		kit.box(Vector3(0.035, 0.32, 0.035), t * Kit.put(Vector3(s.x * 0.11, 2.6, 0.66 + s.y * 0.11)), IRON)
	kit.turned([Vector2(0.2, 2.75), Vector2(0.03, 2.9)], 4, t * Kit.put(Vector3(0, 0, 0.66), Vector3(0, PI * 0.25, 0)), IRON)
	kit.box(Vector3(0.28, 0.04, 0.28), t * Kit.put(Vector3(0, 2.44, 0.66)), IRON, true)

static func wheel(kit: Kit, where: Transform3D, r: float) -> void:
	var before := Vector3(0, r, 0)
	for n in range(1, 13):
		var a := TAU * n / 12.0
		var here := Vector3(0, cos(a) * r, sin(a) * r)
		kit.beam(where * before, where * here, 0.1, kit.vary(WOOD), 0.08)
		if n % 2 == 0:
			kit.beam(where.origin, where * (here * 0.95), 0.055, kit.vary(PALE))
		before = here
	kit.turned([Vector2(0.1, -0.12), Vector2(0.1, 0.12), Vector2(0, 0.12)], 8, where * Kit.put(Vector3.ZERO, Vector3(0, 0, PI * 0.5)), IRON)

## A hand cart. A `wrecked` one has lost a wheel and lies on its axle.
static func cart(kit: Kit, where: Transform3D, wrecked := false) -> void:
	var t := where * (Kit.put(Vector3(0, -0.12, 0), Vector3(0.1, 0, 0.36)) if wrecked else Kit.put(Vector3.ZERO, Vector3(0.14, 0, 0)))
	kit.block(Vector3(1.7, 1.15, 2.1), t * Kit.put(Vector3(0, 0.6, 0)))
	for n in 5:
		if not wrecked or n != 3:
			kit.box(Vector3(0.23, 0.06, 2.1), t * Kit.put(Vector3((n - 2) * 0.25, 0.7, 0)), kit.vary(PALE, 0.2), true)
	for s in [-1.0, 1.0]:
		for h in 2:
			if not wrecked or s < 0.0 or h == 0:
				kit.box(Vector3(0.05, 0.19, 2.1), t * Kit.put(Vector3(s * 0.65, 0.84 + h * 0.22, 0)), kit.vary(PALE, 0.2), true)
		kit.beam(t * Vector3(s * 0.45, 0.66, 0.9), t * Vector3(s * 0.4, 0.62, 2.6), 0.08, kit.vary(WOOD))
		if not wrecked or s < 0.0:
			wheel(kit, t * Kit.put(Vector3(s * 0.8, 0.55, -0.1)), 0.55)
	if wrecked:
		wheel(kit, where * Kit.put(Vector3(1.9, 0.1, 0.6), Vector3(0.1, 0.4, 1.45)), 0.55)

static func seat(kit: Kit, where: Transform3D) -> void:
	kit.block(Vector3(1.6, 0.5, 0.44), where * Kit.put(Vector3(0, 0.25, 0)))
	for x in [-0.6, 0.6]:
		kit.box(Vector3(0.12, 0.42, 0.4), where * Kit.put(Vector3(x, 0.21, 0)), kit.vary(STONE))
	for z in [-0.11, 0.11]:
		kit.box(Vector3(1.6, 0.07, 0.2), where * Kit.put(Vector3(0, 0.46, z)), kit.vary(PALE), true)

static func hay(kit: Kit, at: Vector3, size := 1.0) -> void:
	kit.round_block(1.12 * size, 1.1 * size, at)
	kit.round_block(0.72 * size, 1.75 * size, at)
	kit.turned([Vector2(1.0, 0), Vector2(1.12, 0.5), Vector2(0.95, 1.1), Vector2(0.5, 1.65), Vector2(0, 1.9)], 14, Transform3D(Basis.from_scale(Vector3.ONE * size), at), Color("b8984e"), Vector2.ONE, 0.05)

## Rows of vegetables in dug earth.
static func plot(kit: Kit, leafy: Kit, where: Transform3D, wide: float, deep: float) -> void:
	var rows := int(deep / 0.75)
	for r in rows:
		var z := -deep * 0.5 + (r + 0.5) * 0.75
		kit.box(Vector3(wide, 0.16, 0.42), where * Kit.put(Vector3(0, 0.06, z)), kit.vary(Color("4a3322"), 0.1))
		for n in int(wide / 0.5):
			var at := where * Vector3(-wide * 0.5 + 0.25 + n * 0.5, 0.13, z)
			if r % 3 == 0:                       # cabbages
				kit.ball(Vector3(0.15, 0.13, 0.15), at + Vector3(0, 0.06, 0), kit.vary(Color("86a35a")), 7)
				leafy.fern(at, 0.2, 5, Color(0.28, 0.42, 0.16))
			elif r % 3 == 1:
				leafy.fern(at, 0.36, 5, Color(0.2, 0.38, 0.07))
			elif n % 3 == 0:                     # pumpkins
				kit.ball(Vector3(0.22, 0.16, 0.22), at + Vector3(0, 0.1, 0), kit.vary(Color("d87a24")), 10)
				leafy.fern(at + Vector3(0.2, 0, 0), 0.3, 5, Color(0.18, 0.32, 0.06))

static func washing(kit: Kit, from: Vector3, to: Vector3) -> void:
	for p: Vector3 in [from, to]:
		kit.beam(p, p + Vector3(0, 2.1, 0), 0.1, kit.vary(WOOD))
		kit.round_block(0.1, 2.1, p)
	kit.beam(from + Vector3(0, 2.0, 0), to + Vector3(0, 2.0, 0), 0.02, Color("cfc4a8"))
	var way := (to - from).normalized()
	var turn := Vector3(0, atan2(-way.z, way.x), 0)
	kit.block(Vector3(from.distance_to(to), 1.2, 0.12), Kit.put(from.lerp(to, 0.5) + Vector3(0, 1.45, 0), turn))
	var count := int(from.distance_to(to) / 0.85)
	for n in count:
		var tall := kit.rng.randf_range(0.6, 1.1)
		var cloth: Color = [Color("e9e2cf"), Color("7f9bb0"), Color("b5533c"), Color("e9e2cf"), Color("c9a55a")][n % 5]
		kit.box(Vector3(0.62, tall, 0.03), Kit.put(from.lerp(to, (n + 0.6) / count) + Vector3(0, 1.98 - tall * 0.5, 0), turn + Vector3(kit.rng.randf_range(-0.1, 0.1), 0, 0)), cloth, true)

static func signpost(kit: Kit, at: Vector3, ways: Array) -> void:
	kit.beam(at, at + Vector3(0.05, 2.5, 0), 0.14, WOOD)
	kit.round_block(0.12, 2.5, at)
	for n in ways.size():
		var way: Vector3 = ways[n].normalized()
		var from := at + Vector3(0.04, 2.25 - n * 0.36, 0)
		kit.beam(from - way * 0.25, from + way * 0.95, 0.24, kit.vary(PALE), 0.05)
